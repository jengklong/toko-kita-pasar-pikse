extends Node2D

const TILE_SIZE: int = 16
const MAP_COLS: int = 20 # 320px lebar (pas di dalam viewport 360px dengan margin)
const MAP_ROWS: int = 28 # 448px tinggi

# Palet warna hangat placeholder (maks 32 warna)
const COLOR_FLOOR_A := Color("#f4e4c1")
const COLOR_FLOOR_B := Color("#ecd8b0")
const COLOR_WALL := Color("#8c5a3c")
const COLOR_DOOR := Color("#5c9ead")
const COLOR_SHELF := Color("#c87d55")
const COLOR_CASHIER := Color("#4a7c59")
const COLOR_WAREHOUSE := Color("#7a6c5d")

@onready var floor_layer: Node2D = $FloorLayer
@onready var wall_layer: Node2D = $WallLayer
@onready var furniture_layer: Node2D = $FurnitureLayer

func _ready() -> void:
	position = Vector2(20, 64) # Posisikan peta di tengah antara TopBar & BottomBar
	_build_placeholder_map()

func _build_placeholder_map() -> void:
	var tex_floor_a := _make_tile_texture(COLOR_FLOOR_A)
	var tex_floor_b := _make_tile_texture(COLOR_FLOOR_B)
	var tex_wall := _make_tile_texture(COLOR_WALL)
	var tex_door := _make_tile_texture(COLOR_DOOR)
	var tex_shelf := _make_tile_texture(COLOR_SHELF)
	var tex_cashier := _make_tile_texture(COLOR_CASHIER)
	var tex_warehouse := _make_tile_texture(COLOR_WAREHOUSE)

	# 1. Lantai checkerboard 16x16
	for y in range(MAP_ROWS):
		for x in range(MAP_COLS):
			var tile := Sprite2D.new()
			tile.centered = false
			tile.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			tile.texture = tex_floor_a if (x + y) % 2 == 0 else tex_floor_b
			floor_layer.add_child(tile)

	# 2. Dinding keliling + Pintu masuk di bawah tengah
	for y in range(MAP_ROWS):
		for x in range(MAP_COLS):
			var is_border := (x == 0 or x == MAP_COLS - 1 or y == 0 or y == MAP_ROWS - 1)
			if not is_border:
				continue
			var is_door := (y == MAP_ROWS - 1 and (x == 9 or x == 10))
			var tile := Sprite2D.new()
			tile.centered = false
			tile.position = Vector2(x * TILE_SIZE, y * TILE_SIZE)
			tile.texture = tex_door if is_door else tex_wall
			wall_layer.add_child(tile)

	# 3. Area Gudang (pojok kiri atas)
	_place_block(2, 2, 4, 3, tex_warehouse, "Gudang")

	# 4. Rak Barang (3 baris rak placeholder)
	for row_idx in range(3):
		var ry := 8 + row_idx * 4
		_place_block(4, ry, 4, 2, tex_shelf, "Rak %dA" % (row_idx + 1))
		_place_block(12, ry, 4, 2, tex_shelf, "Rak %dB" % (row_idx + 1))

	# 5. Meja Kasir (dekat pintu masuk sebelah kanan)
	_place_block(13, 22, 4, 2, tex_cashier, "Kasir 1")

func _place_block(gx: int, gy: int, w: int, h: int, tex: Texture2D, label_text: String) -> void:
	for dy in range(h):
		for dx in range(w):
			var s := Sprite2D.new()
			s.centered = false
			s.position = Vector2((gx + dx) * TILE_SIZE, (gy + dy) * TILE_SIZE)
			s.texture = tex
			furniture_layer.add_child(s)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = Vector2(gx * TILE_SIZE + 2, gy * TILE_SIZE + 2)
	lbl.add_theme_font_size_override("font_size", 8)
	furniture_layer.add_child(lbl)

func _make_tile_texture(color: Color) -> ImageTexture:
	var img := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	img.fill(color)
	# Beri border tipis 1px agar grid 16x16 terlihat jelas
	var border_color := color.darkened(0.15)
	for i in range(TILE_SIZE):
		img.set_pixel(i, 0, border_color)
		img.set_pixel(0, i, border_color)
	return ImageTexture.create_from_image(img)
