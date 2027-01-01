extends Node2D
class_name Shelf

## Shelf: Rak barang yang dapat di-tap untuk diisi ulang dari gudang.

signal restocked(shelf: Shelf)

var item_id: String = "beras_5kg"
var item_name: String = "Beras Pulen"
var sell_price: int = 65
var capacity: int = 10
var current_stock: int = 5

func setup(data: Dictionary) -> void:
	item_id = data.get("id", "beras_5kg")
	item_name = data.get("name_id", "Barang")
	sell_price = data.get("sell_price", 10)
	capacity = data.get("shelf_capacity", 10)
	current_stock = capacity
	queue_redraw()

func has_stock() -> bool:
	return current_stock > 0

func take_item() -> bool:
	if current_stock > 0:
		current_stock -= 1
		queue_redraw()
		return true
	return false

func restock_from_warehouse(amount: int) -> int:
	var needed := capacity - current_stock
	var added := mini(needed, amount)
	current_stock += added
	queue_redraw()
	if added > 0:
		restocked.emit(self)
	return added

func _draw() -> void:
	# Gambar kotak rak 16x16 placeholder
	var bg_col := Color("#d9822b") if current_stock > 0 else Color("#8c5828")
	draw_rect(Rect2(Vector2(-7, -7), Vector2(14, 14)), bg_col)
	draw_rect(Rect2(Vector2(-7, -7), Vector2(14, 4)), Color("#f2a65a"))

	# Indikator stok (bar kecil di bawah rak)
	var ratio := float(current_stock) / maxf(1.0, float(capacity))
	var bar_col := Color("#2ecc71") if ratio > 0.3 else Color("#e74c3c")
	draw_rect(Rect2(Vector2(-6, 4), Vector2(12, 2)), Color("#2c3e50"))
	draw_rect(Rect2(Vector2(-6, 4), Vector2(12.0 * ratio, 2)), bar_col)
