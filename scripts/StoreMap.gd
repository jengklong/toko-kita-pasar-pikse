extends Node2D

## StoreMap: Peta toko top-down 3/4 dengan tile 16x16 dan aset placeholder prosedural.
## Mendukung kontrol satu tangan (geser/pan dan tap).

const TILE_SIZE := 16
const MAP_COLS := 20
const MAP_ROWS := 26

# Palet warna hangat & cerah (bagian dari palet <= 32 warna)
const COL_FLOOR_A := Color("#f5e6c8")
const COL_FLOOR_B := Color("#edd8b4")
const COL_WALL := Color("#5d4037")
const COL_WALL_TOP := Color("#8d6e63")
const COL_SHELF := Color("#d9822b")
const COL_SHELF_TOP := Color("#f2a65a")
const COL_CASHIER := Color("#2b7a78")
const COL_CASHIER_TOP := Color("#3aafa9")
const COL_DOOR := Color("#4a90e2")
const COL_WAREHOUSE := Color("#7f8c8d")

enum TileType { FLOOR, WALL, SHELF, CASHIER, DOOR, WAREHOUSE }

var grid: Array = []
var shelves: Array[Shelf] = []
var active_staff: Dictionary = {}
var cashier: Cashier = null
var door_local_pos: Vector2 = Vector2(10 * TILE_SIZE, (MAP_ROWS - 2) * TILE_SIZE)
var spawn_timer: Timer

func _ready() -> void:
	_init_map()
	_spawn_interactables()
	_setup_spawner()
	GameManager.upgrade_purchased.connect(_on_upgrade_purchased)
	GameManager.staff_updated.connect(_on_staff_updated)
	queue_redraw()

func _init_map() -> void:
	grid.clear()
	for y in range(MAP_ROWS):
		var row: Array = []
		for x in range(MAP_COLS):
			if y == 0 or y == MAP_ROWS - 1 or x == 0 or x == MAP_COLS - 1:
				row.append(TileType.WALL)
			else:
				row.append(TileType.FLOOR)
		grid.append(row)

	# Pintu masuk pelanggan di bagian bawah tengah
	grid[MAP_ROWS - 1][9] = TileType.DOOR
	grid[MAP_ROWS - 1][10] = TileType.DOOR

	# Pintu gudang di bagian atas kanan
	grid[0][16] = TileType.WAREHOUSE
	grid[0][17] = TileType.WAREHOUSE

	# Meja kasir di kiri bawah
	for x in range(3, 6):
		grid[20][x] = TileType.CASHIER

	# Rak barang awal (4 rak)
	for y in range(6, 10):
		grid[y][5] = TileType.SHELF
		grid[y][9] = TileType.SHELF
		grid[y][13] = TileType.SHELF
		grid[y][16] = TileType.SHELF

func _draw() -> void:
	for y in range(MAP_ROWS):
		for x in range(MAP_COLS):
			var pos := Vector2(x * TILE_SIZE, y * TILE_SIZE)
			var rect := Rect2(pos, Vector2(TILE_SIZE, TILE_SIZE))
			var tile: int = grid[y][x]

			# Lantai papan catur hangat
			var floor_col := COL_FLOOR_A if (x + y) % 2 == 0 else COL_FLOOR_B
			draw_rect(rect, floor_col)

			match tile:
				TileType.WALL:
					draw_rect(rect, COL_WALL)
					draw_rect(Rect2(pos, Vector2(TILE_SIZE, 6)), COL_WALL_TOP)
				TileType.SHELF:
					draw_rect(Rect2(pos + Vector2(1, 2), Vector2(TILE_SIZE - 2, TILE_SIZE - 3)), COL_SHELF)
					draw_rect(Rect2(pos + Vector2(1, 2), Vector2(TILE_SIZE - 2, 5)), COL_SHELF_TOP)
				TileType.CASHIER:
					draw_rect(Rect2(pos + Vector2(0, 2), Vector2(TILE_SIZE, TILE_SIZE - 2)), COL_CASHIER)
					draw_rect(Rect2(pos, Vector2(TILE_SIZE, 6)), COL_CASHIER_TOP)
				TileType.DOOR:
					draw_rect(rect, COL_DOOR)
				TileType.WAREHOUSE:
					draw_rect(rect, COL_WAREHOUSE)

func _spawn_interactables() -> void:
	# Kasir di kiri bawah (kolom 4, baris 20)
	cashier = Cashier.new()
	cashier.position = Vector2(4 * TILE_SIZE + 8, 20 * TILE_SIZE + 8)
	add_child(cashier)

	# 4 Rak barang awal
	var shelf_cols := [5, 9, 13, 16]
	for i in range(shelf_cols.size()):
		var s := Shelf.new()
		s.position = Vector2(shelf_cols[i] * TILE_SIZE + 8, 8 * TILE_SIZE + 8)
		add_child(s)
		if i < GameManager.items_data.size():
			s.setup(GameManager.items_data[i])
		shelves.append(s)

func _setup_spawner() -> void:
	spawn_timer = Timer.new()
	spawn_timer.wait_time = 3.5
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(_spawn_customer)
	add_child(spawn_timer)

func _spawn_customer() -> void:
	if shelves.is_empty() or not is_instance_valid(cashier):
		return
	var cust := Customer.new()
	add_child(cust)
	cust.position = door_local_pos
	var random_shelf: Shelf = shelves[randi() % shelves.size()]
	cust.setup(random_shelf, cashier, to_global(door_local_pos))

func handle_tap(tap_global_pos: Vector2) -> String:
	if is_instance_valid(cashier) and tap_global_pos.distance_to(cashier.global_position) < 28.0:
		if cashier.serve_next():
			return "Kasir melayani 1 pelanggan!"
		return "Antrean kasir kosong."

	for s in shelves:
		if is_instance_valid(s) and tap_global_pos.distance_to(s.global_position) < 20.0:
			var needed: int = s.capacity - s.current_stock
			if needed <= 0:
				return "Rak %s sudah penuh." % s.item_name
			var to_take := mini(5, needed)
			var taken := GameManager.take_from_warehouse(s.item_id, to_take)
			if taken > 0:
				s.restock_from_warehouse(taken)
				return "Rak %s diisi +%d (Gudang: %d)" % [s.item_name, taken, GameManager.get_warehouse_stock(s.item_id)]
			return "Stok gudang %s habis! Pesan di menu Stok." % s.item_name
	return ""

func _on_upgrade_purchased(upgrade_id: String, new_level: int) -> void:
	if upgrade_id == "extra_shelf":
		var s := Shelf.new()
		var col := 5 + ((new_level - 1) % 4) * 4
		var row := 12 + int((new_level - 1) / 4) * 3
		s.position = Vector2(col * TILE_SIZE + 8, row * TILE_SIZE + 8)
		add_child(s)
		if not GameManager.items_data.is_empty():
			s.setup(GameManager.items_data[new_level % GameManager.items_data.size()])
		shelves.append(s)
	elif upgrade_id == "second_cashier":
		var c2 := Cashier.new()
		c2.position = Vector2(14 * TILE_SIZE + 8, 20 * TILE_SIZE + 8)
		add_child(c2)

func _on_staff_updated(staff_id: String, new_level: int) -> void:
	if active_staff.has(staff_id):
		active_staff[staff_id].update_level(new_level)
		return
	for st in GameManager.staff_data:
		if st["id"] == staff_id:
			var member := StaffMember.new()
			var role: String = st["role"]
			var pos := Vector2(4 * TILE_SIZE + 8, 19 * TILE_SIZE)
			if role == "assistant": pos = Vector2(10 * TILE_SIZE, 11 * TILE_SIZE)
			elif role == "courier": pos = Vector2(16 * TILE_SIZE, 2 * TILE_SIZE)
			elif role == "cleaner": pos = Vector2(10 * TILE_SIZE, 15 * TILE_SIZE)
			member.position = pos
			add_child(member)
			member.setup(staff_id, role, new_level, self)
			active_staff[staff_id] = member
			break
