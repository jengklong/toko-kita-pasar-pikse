extends Node

## GameManager: Mengelola state global game, ekonomi dasar, dan konfigurasi.
## Tahap 1: Menyediakan data dasar untuk HUD dan inisialisasi toko.

signal coins_changed(new_amount: int)
signal stars_changed(new_amount: int)
signal level_changed(new_level: int)
signal rating_changed(new_rating: float)
signal warehouse_changed(item_id: String, new_stock: int)
signal upgrade_purchased(upgrade_id: String, new_level: int)
signal staff_updated(staff_id: String, new_level: int)
signal offline_earnings_ready(amount: int)

const SAVE_PATH := "user://save_data.json"

var coins: int = 500:
	set(value):
		coins = max(0, value)
		coins_changed.emit(coins)

var stars: int = 0:
	set(value):
		stars = max(0, value)
		stars_changed.emit(stars)

var store_level: int = 1:
	set(value):
		store_level = clamp(value, 1, 30)
		level_changed.emit(store_level)

var store_rating: float = 4.5:
	set(value):
		store_rating = clamp(value, 1.0, 5.0)
		rating_changed.emit(store_rating)

var items_data: Array = []
var staff_data: Array = []
var upgrades_data: Array = []

var warehouse_stock: Dictionary = {}
var upgrade_levels: Dictionary = {}
var staff_levels: Dictionary = {}

var language: String = "id"
var sfx_volume: float = 1.0
var bgm_volume: float = 0.8
var customers_served_total: int = 0
var _autosave_timer: Timer

func _ready() -> void:
	_load_json_data()
	_init_warehouse_and_upgrades()
	load_game()
	_setup_autosave()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()

func _load_json_data() -> void:
	items_data = _read_json("res://data/items.json")
	staff_data = _read_json("res://data/staff.json")
	upgrades_data = _read_json("res://data/upgrades.json")

func _read_json(path: String) -> Array:
	if not FileAccess.file_exists(path):
		push_warning("File JSON tidak ditemukan: " + path)
		return []
	var file := FileAccess.open(path, FileAccess.READ)
	var content := file.get_as_text()
	var parsed = JSON.parse_string(content)
	if typeof(parsed) == TYPE_ARRAY:
		return parsed
	return []

func _init_warehouse_and_upgrades() -> void:
	for item in items_data:
		warehouse_stock[item["id"]] = 15
	for upg in upgrades_data:
		upgrade_levels[upg["id"]] = 0
	for st in staff_data:
		staff_levels[st["id"]] = 0

func get_item_data(item_id: String) -> Dictionary:
	for item in items_data:
		if item["id"] == item_id:
			return item
	return {}

func get_warehouse_stock(item_id: String) -> int:
	return warehouse_stock.get(item_id, 0)

func take_from_warehouse(item_id: String, amount: int) -> int:
	var avail: int = warehouse_stock.get(item_id, 0)
	var taken := mini(avail, amount)
	if taken > 0:
		warehouse_stock[item_id] = avail - taken
		warehouse_changed.emit(item_id, warehouse_stock[item_id])
	return taken

func order_item(item_id: String, qty: int = 10, delivery_sec: float = 4.0) -> bool:
	var data := get_item_data(item_id)
	if data.is_empty():
		return false
	var total_cost: int = int(data["buy_price"]) * qty
	if coins < total_cost:
		return false
	coins -= total_cost
	var t := get_tree().create_timer(delivery_sec)
	t.timeout.connect(func():
		warehouse_stock[item_id] = warehouse_stock.get(item_id, 0) + qty
		warehouse_changed.emit(item_id, warehouse_stock[item_id])
	)
	return true

func get_upgrade_cost(upgrade_id: String) -> int:
	for upg in upgrades_data:
		if upg["id"] == upgrade_id:
			var lvl: int = upgrade_levels.get(upgrade_id, 0)
			var base: float = float(upg["base_cost"])
			var mult: float = float(upg.get("multiplier", 1.15))
			return int(round(base * pow(mult, lvl)))
	return 999999

func buy_upgrade(upgrade_id: String) -> bool:
	for upg in upgrades_data:
		if upg["id"] == upgrade_id:
			var lvl: int = upgrade_levels.get(upgrade_id, 0)
			if lvl >= int(upg["max_level"]):
				return false
			var cost := get_upgrade_cost(upgrade_id)
			if coins < cost:
				return false
			coins -= cost
			upgrade_levels[upgrade_id] = lvl + 1
			upgrade_purchased.emit(upgrade_id, lvl + 1)
			return true
	return false

func get_staff_cost(staff_id: String) -> int:
	for st in staff_data:
		if st["id"] == staff_id:
			var lvl: int = staff_levels.get(staff_id, 0)
			var base: float = float(st["hire_cost"])
			return int(round(base * pow(1.15, lvl)))
	return 999999

func hire_or_train_staff(staff_id: String) -> bool:
	for st in staff_data:
		if st["id"] == staff_id:
			var lvl: int = staff_levels.get(staff_id, 0)
			if lvl >= 10:
				return false
			var cost := get_staff_cost(staff_id)
			if coins < cost:
				return false
			coins -= cost
			staff_levels[staff_id] = lvl + 1
			staff_updated.emit(staff_id, lvl + 1)
			return true
	return false

func calculate_offline_earnings(elapsed_seconds: float) -> int:
	var capped_sec := clampf(elapsed_seconds, 0.0, 8.0 * 3600.0)
	var total_staff_lvl := 0
	for lvl in staff_levels.values():
		total_staff_lvl += int(lvl)
	if total_staff_lvl == 0:
		return 0
	var coins_per_min := float(total_staff_lvl) * 6.0
	return int(round((capped_sec / 60.0) * coins_per_min))

func _setup_autosave() -> void:
	_autosave_timer = Timer.new()
	_autosave_timer.wait_time = 15.0
	_autosave_timer.autostart = true
	_autosave_timer.timeout.connect(save_game)
	add_child(_autosave_timer)

func save_game() -> void:
	var data := {
		"coins": coins,
		"stars": stars,
		"store_level": store_level,
		"store_rating": store_rating,
		"warehouse_stock": warehouse_stock,
		"upgrade_levels": upgrade_levels,
		"staff_levels": staff_levels,
		"language": language,
		"customers_served_total": customers_served_total,
		"last_save_unix": Time.get_unix_time_from_system()
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	coins = int(parsed.get("coins", coins))
	stars = int(parsed.get("stars", stars))
	store_level = int(parsed.get("store_level", store_level))
	store_rating = float(parsed.get("store_rating", store_rating))
	warehouse_stock = parsed.get("warehouse_stock", warehouse_stock)
	upgrade_levels = parsed.get("upgrade_levels", upgrade_levels)
	staff_levels = parsed.get("staff_levels", staff_levels)
	language = str(parsed.get("language", "id"))
	customers_served_total = int(parsed.get("customers_served_total", 0))

	var now := Time.get_unix_time_from_system()
	var last := float(parsed.get("last_save_unix", now))
	# Cegah eksploit ubah jam perangkat (waktu mundur = 0)
	var elapsed := maxf(0.0, now - last)
	var offline_coins := calculate_offline_earnings(elapsed)
	if offline_coins > 0:
		offline_earnings_ready.emit(offline_coins)
