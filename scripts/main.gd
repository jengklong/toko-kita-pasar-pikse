extends Control

## Main: Mengelola HUD atas/bawah, navigasi tab, dan interaksi dasar peta toko.

@onready var lbl_coins: Label = $TopBar/HBox/CoinsLabel
@onready var lbl_level: Label = $TopBar/HBox/LevelLabel
@onready var lbl_rating: Label = $TopBar/HBox/RatingLabel
@onready var lbl_status: Label = $StatusBanner
@onready var store_map: Node2D = $MapContainer/StoreMap
@onready var tab_panel: PanelContainer = $TabPanel
@onready var tab_title: Label = $TabPanel/VBox/Header/Title
@onready var tab_list: VBoxContainer = $TabPanel/VBox/Scroll/List

var _dragging: bool = false
var _drag_moved: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_drag_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	GameManager.coins_changed.connect(_update_hud)
	GameManager.level_changed.connect(_update_hud)
	GameManager.rating_changed.connect(_update_hud)
	GameManager.warehouse_changed.connect(func(_id, _s): if tab_panel.visible and tab_title.text == "Gudang & Pesan Stok": _populate_stok())
	GameManager.offline_earnings_ready.connect(_show_offline_popup)
	$TabPanel/VBox/Header/CloseBtn.pressed.connect(func(): tab_panel.visible = false)
	_update_hud()
	_connect_bottom_nav()

func _update_hud(_val = null) -> void:
	lbl_coins.text = "Koin: %d" % GameManager.coins
	lbl_level.text = "Lv.%d" % GameManager.store_level
	lbl_rating.text = "★ %.1f" % GameManager.store_rating

func _connect_bottom_nav() -> void:
	for btn in $BottomNav/HBox.get_children():
		if btn is Button:
			btn.pressed.connect(_on_nav_pressed.bind(btn.name))

func _on_nav_pressed(tab_name: String) -> void:
	if tab_name == "Toko":
		tab_panel.visible = false
		lbl_status.text = "Mode Toko aktif"
	elif tab_name == "Stok":
		_populate_stok()
		tab_panel.visible = true
	elif tab_name == "Upgrade":
		_populate_upgrade()
		tab_panel.visible = true
	elif tab_name == "Staf":
		_populate_staf()
		tab_panel.visible = true
	elif tab_name == "Misi":
		_populate_misi()
		tab_panel.visible = true
	else:
		tab_panel.visible = false
		lbl_status.text = "Tab %s akan hadir di tahap selanjutnya" % tab_name

func _clear_tab_list() -> void:
	for c in tab_list.get_children():
		c.queue_free()

func _populate_stok() -> void:
	tab_title.text = "Gudang & Pesan Stok"
	_clear_tab_list()
	for item in GameManager.items_data:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var stock := GameManager.get_warehouse_stock(item["id"])
		lbl.text = "%s (Gudang: %d)" % [item["name_id"], stock]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		var cost: int = int(item["buy_price"]) * 10
		btn.text = "Pesan +10 (%d)" % cost
		btn.pressed.connect(func():
			if GameManager.order_item(item["id"], 10, 4.0):
				lbl_status.text = "Memesan %s +10 (tiba 4 dtk)" % item["name_id"]
			else:
				lbl_status.text = "Koin tidak cukup!"
		)
		row.add_child(lbl)
		row.add_child(btn)
		tab_list.add_child(row)

func _populate_misi() -> void:
	tab_title.text = "Misi & Pengaturan" if GameManager.language == "id" else "Missions & Settings"
	_clear_tab_list()

	# Misi Harian
	var m_lbl := Label.new()
	m_lbl.text = "Bintang: ★ %d | Pelanggan: %d" % [GameManager.stars, GameManager.customers_served_total]
	tab_list.add_child(m_lbl)

	# Tombol Bahasa
	var lang_btn := Button.new()
	lang_btn.custom_minimum_size = Vector2(0, 48)
	lang_btn.text = "Bahasa: Indonesia (Ganti ke EN)" if GameManager.language == "id" else "Language: English (Switch to ID)"
	lang_btn.pressed.connect(func():
		GameManager.language = "en" if GameManager.language == "id" else "id"
		_populate_misi()
	)
	tab_list.add_child(lang_btn)

	# Tombol Simpan Manual
	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(0, 48)
	save_btn.text = "Simpan Game Sekarang" if GameManager.language == "id" else "Save Game Now"
	save_btn.pressed.connect(func():
		GameManager.save_game()
		lbl_status.text = "Game tersimpan!"
	)
	tab_list.add_child(save_btn)

func _show_offline_popup(amount: int) -> void:
	tab_title.text = "Penghasilan Offline!"
	_clear_tab_list()
	var lbl := Label.new()
	lbl.text = "Selama kamu pergi, staf menghasilkan %d Koin!" % amount
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tab_list.add_child(lbl)

	var btn_claim := Button.new()
	btn_claim.custom_minimum_size = Vector2(0, 48)
	btn_claim.text = "Klaim %d Koin" % amount
	btn_claim.pressed.connect(func():
		GameManager.coins += amount
		tab_panel.visible = false
	)
	tab_list.add_child(btn_claim)

	var btn_2x := Button.new()
	btn_2x.custom_minimum_size = Vector2(0, 48)
	btn_2x.text = "Klaim 2x (%d Koin - Iklan)" % (amount * 2)
	btn_2x.pressed.connect(func():
		GameManager.coins += amount * 2
		tab_panel.visible = false
	)
	tab_list.add_child(btn_2x)
	tab_panel.visible = true

func _populate_staf() -> void:
	tab_title.text = "Staf & Pelatihan"
	_clear_tab_list()
	for st in GameManager.staff_data:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl: int = GameManager.staff_levels.get(st["id"], 0)
		lbl.text = "%s (Lv.%d/10)" % [st["name_id"], lvl] if lvl > 0 else st["name_id"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		var cost := GameManager.get_staff_cost(st["id"])
		if lvl == 0:
			btn.text = "Rekrut (%d)" % cost
		elif lvl < 10:
			btn.text = "Latih (%d)" % cost
		else:
			btn.text = "Maks"
			btn.disabled = true
		btn.pressed.connect(func():
			if GameManager.hire_or_train_staff(st["id"]):
				lbl_status.text = "%s sekarang Lv.%d!" % [st["name_id"], GameManager.staff_levels[st["id"]]]
				_populate_staf()
			else:
				lbl_status.text = "Koin tidak cukup!"
		)
		row.add_child(lbl)
		row.add_child(btn)
		tab_list.add_child(row)

func _populate_misi() -> void:
	tab_title.text = "Misi & Pengaturan" if GameManager.language == "id" else "Missions & Settings"
	_clear_tab_list()

	# Misi Harian
	var m_lbl := Label.new()
	m_lbl.text = "Bintang: ★ %d | Pelanggan: %d" % [GameManager.stars, GameManager.customers_served_total]
	tab_list.add_child(m_lbl)

	# Tombol Bahasa
	var lang_btn := Button.new()
	lang_btn.custom_minimum_size = Vector2(0, 48)
	lang_btn.text = "Bahasa: Indonesia (Ganti ke EN)" if GameManager.language == "id" else "Language: English (Switch to ID)"
	lang_btn.pressed.connect(func():
		GameManager.language = "en" if GameManager.language == "id" else "id"
		_populate_misi()
	)
	tab_list.add_child(lang_btn)

	# Tombol Simpan Manual
	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(0, 48)
	save_btn.text = "Simpan Game Sekarang" if GameManager.language == "id" else "Save Game Now"
	save_btn.pressed.connect(func():
		GameManager.save_game()
		lbl_status.text = "Game tersimpan!"
	)
	tab_list.add_child(save_btn)

func _show_offline_popup(amount: int) -> void:
	tab_title.text = "Penghasilan Offline!"
	_clear_tab_list()
	var lbl := Label.new()
	lbl.text = "Selama kamu pergi, staf menghasilkan %d Koin!" % amount
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tab_list.add_child(lbl)

	var btn_claim := Button.new()
	btn_claim.custom_minimum_size = Vector2(0, 48)
	btn_claim.text = "Klaim %d Koin" % amount
	btn_claim.pressed.connect(func():
		GameManager.coins += amount
		tab_panel.visible = false
	)
	tab_list.add_child(btn_claim)

	var btn_2x := Button.new()
	btn_2x.custom_minimum_size = Vector2(0, 48)
	btn_2x.text = "Klaim 2x (%d Koin - Iklan)" % (amount * 2)
	btn_2x.pressed.connect(func():
		GameManager.coins += amount * 2
		tab_panel.visible = false
	)
	tab_list.add_child(btn_2x)
	tab_panel.visible = true

func _populate_upgrade() -> void:
	tab_title.text = "Upgrade Toko"
	_clear_tab_list()
	for upg in GameManager.upgrades_data:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl: int = GameManager.upgrade_levels.get(upg["id"], 0)
		lbl.text = "%s (Lv.%d/%d)" % [upg["name_id"], lvl, int(upg["max_level"])]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		var cost := GameManager.get_upgrade_cost(upg["id"])
		btn.text = "Beli (%d)" % cost if lvl < int(upg["max_level"]) else "Maks"
		btn.disabled = lvl >= int(upg["max_level"])
		btn.pressed.connect(func():
			if GameManager.buy_upgrade(upg["id"]):
				lbl_status.text = "%s naik ke Lv.%d!" % [upg["name_id"], GameManager.upgrade_levels[upg["id"]]]
				_populate_upgrade()
			else:
				lbl_status.text = "Koin tidak cukup!"
		)
		row.add_child(lbl)
		row.add_child(btn)
		tab_list.add_child(row)

func _populate_misi() -> void:
	tab_title.text = "Misi & Pengaturan" if GameManager.language == "id" else "Missions & Settings"
	_clear_tab_list()

	# Misi Harian
	var m_lbl := Label.new()
	m_lbl.text = "Bintang: ★ %d | Pelanggan: %d" % [GameManager.stars, GameManager.customers_served_total]
	tab_list.add_child(m_lbl)

	# Tombol Bahasa
	var lang_btn := Button.new()
	lang_btn.custom_minimum_size = Vector2(0, 48)
	lang_btn.text = "Bahasa: Indonesia (Ganti ke EN)" if GameManager.language == "id" else "Language: English (Switch to ID)"
	lang_btn.pressed.connect(func():
		GameManager.language = "en" if GameManager.language == "id" else "id"
		_populate_misi()
	)
	tab_list.add_child(lang_btn)

	# Tombol Simpan Manual
	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(0, 48)
	save_btn.text = "Simpan Game Sekarang" if GameManager.language == "id" else "Save Game Now"
	save_btn.pressed.connect(func():
		GameManager.save_game()
		lbl_status.text = "Game tersimpan!"
	)
	tab_list.add_child(save_btn)

func _show_offline_popup(amount: int) -> void:
	tab_title.text = "Penghasilan Offline!"
	_clear_tab_list()
	var lbl := Label.new()
	lbl.text = "Selama kamu pergi, staf menghasilkan %d Koin!" % amount
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tab_list.add_child(lbl)

	var btn_claim := Button.new()
	btn_claim.custom_minimum_size = Vector2(0, 48)
	btn_claim.text = "Klaim %d Koin" % amount
	btn_claim.pressed.connect(func():
		GameManager.coins += amount
		tab_panel.visible = false
	)
	tab_list.add_child(btn_claim)

	var btn_2x := Button.new()
	btn_2x.custom_minimum_size = Vector2(0, 48)
	btn_2x.text = "Klaim 2x (%d Koin - Iklan)" % (amount * 2)
	btn_2x.pressed.connect(func():
		GameManager.coins += amount * 2
		tab_panel.visible = false
	)
	tab_list.add_child(btn_2x)
	tab_panel.visible = true

func _populate_staf() -> void:
	tab_title.text = "Staf & Pelatihan"
	_clear_tab_list()
	for st in GameManager.staff_data:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl: int = GameManager.staff_levels.get(st["id"], 0)
		lbl.text = "%s (Lv.%d/10)" % [st["name_id"], lvl] if lvl > 0 else st["name_id"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		var cost := GameManager.get_staff_cost(st["id"])
		if lvl == 0:
			btn.text = "Rekrut (%d)" % cost
		elif lvl < 10:
			btn.text = "Latih (%d)" % cost
		else:
			btn.text = "Maks"
			btn.disabled = true
		btn.pressed.connect(func():
			if GameManager.hire_or_train_staff(st["id"]):
				lbl_status.text = "%s sekarang Lv.%d!" % [st["name_id"], GameManager.staff_levels[st["id"]]]
				_populate_staf()
			else:
				lbl_status.text = "Koin tidak cukup!"
		)
		row.add_child(lbl)
		row.add_child(btn)
		tab_list.add_child(row)

func _populate_misi() -> void:
	tab_title.text = "Misi & Pengaturan" if GameManager.language == "id" else "Missions & Settings"
	_clear_tab_list()

	# Misi Harian
	var m_lbl := Label.new()
	m_lbl.text = "Bintang: ★ %d | Pelanggan: %d" % [GameManager.stars, GameManager.customers_served_total]
	tab_list.add_child(m_lbl)

	# Tombol Bahasa
	var lang_btn := Button.new()
	lang_btn.custom_minimum_size = Vector2(0, 48)
	lang_btn.text = "Bahasa: Indonesia (Ganti ke EN)" if GameManager.language == "id" else "Language: English (Switch to ID)"
	lang_btn.pressed.connect(func():
		GameManager.language = "en" if GameManager.language == "id" else "id"
		_populate_misi()
	)
	tab_list.add_child(lang_btn)

	# Tombol Simpan Manual
	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(0, 48)
	save_btn.text = "Simpan Game Sekarang" if GameManager.language == "id" else "Save Game Now"
	save_btn.pressed.connect(func():
		GameManager.save_game()
		lbl_status.text = "Game tersimpan!"
	)
	tab_list.add_child(save_btn)

func _show_offline_popup(amount: int) -> void:
	tab_title.text = "Penghasilan Offline!"
	_clear_tab_list()
	var lbl := Label.new()
	lbl.text = "Selama kamu pergi, staf menghasilkan %d Koin!" % amount
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tab_list.add_child(lbl)

	var btn_claim := Button.new()
	btn_claim.custom_minimum_size = Vector2(0, 48)
	btn_claim.text = "Klaim %d Koin" % amount
	btn_claim.pressed.connect(func():
		GameManager.coins += amount
		tab_panel.visible = false
	)
	tab_list.add_child(btn_claim)

	var btn_2x := Button.new()
	btn_2x.custom_minimum_size = Vector2(0, 48)
	btn_2x.text = "Klaim 2x (%d Koin - Iklan)" % (amount * 2)
	btn_2x.pressed.connect(func():
		GameManager.coins += amount * 2
		tab_panel.visible = false
	)
	tab_list.add_child(btn_2x)
	tab_panel.visible = true

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_drag_moved = false
			_press_pos = event.position
			_last_drag_pos = event.position
		else:
			if _dragging and not _drag_moved:
				var msg: String = store_map.handle_tap(event.position)
				if msg != "":
					lbl_status.text = msg
			_dragging = false
	elif event is InputEventScreenDrag and _dragging:
		if event.position.distance_to(_press_pos) > 8.0:
			_drag_moved = true
		var delta: Vector2 = event.position - _last_drag_pos
		_last_drag_pos = event.position
		store_map.position += delta
		store_map.position.x = clamp(store_map.position.x, -40.0, 40.0)
		store_map.position.y = clamp(store_map.position.y, -60.0, 80.0)
