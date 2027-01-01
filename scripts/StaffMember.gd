extends Node2D
class_name StaffMember

## StaffMember: Staf otomatis (16x24 placeholder) yang bekerja sesuai peran & level.

var staff_id: String = ""
var role: String = "cashier"
var level: int = 1
var store_map: Node2D = null
var _timer: Timer

func setup(id: String, p_role: String, p_level: int, map_ref: Node2D) -> void:
	staff_id = id
	role = p_role
	level = p_level
	store_map = map_ref
	_setup_timer()
	queue_redraw()

func update_level(new_level: int) -> void:
	level = new_level
	if is_instance_valid(_timer):
		_timer.wait_time = _get_interval()

func _get_interval() -> float:
	match role:
		"cashier":
			return maxf(0.6, 2.5 - level * 0.18)
		"assistant":
			return maxf(1.5, 5.0 - level * 0.3)
		"courier":
			return maxf(4.0, 10.0 - level * 0.5)
		"cleaner":
			return maxf(3.0, 8.0 - level * 0.4)
	return 3.0

func _setup_timer() -> void:
	_timer = Timer.new()
	_timer.wait_time = _get_interval()
	_timer.autostart = true
	_timer.timeout.connect(_on_work_tick)
	add_child(_timer)

func _on_work_tick() -> void:
	if not is_instance_valid(store_map):
		return
	match role:
		"cashier":
			if is_instance_valid(store_map.cashier):
				store_map.cashier.serve_next()
		"assistant":
			for s in store_map.shelves:
				if is_instance_valid(s) and s.current_stock < s.capacity:
					var taken := GameManager.take_from_warehouse(s.item_id, mini(3 + level, s.capacity - s.current_stock))
					if taken > 0:
						s.restock_from_warehouse(taken)
						break
		"courier":
			for item in GameManager.items_data:
				if GameManager.get_warehouse_stock(item["id"]) < 5:
					if GameManager.order_item(item["id"], 10, 3.0):
						break
		"cleaner":
			GameManager.store_rating += 0.02

func _draw() -> void:
	var uniform_col := Color("#2980b9")
	match role:
		"assistant": uniform_col = Color("#27ae60")
		"courier": uniform_col = Color("#d35400")
		"cleaner": uniform_col = Color("#8e44ad")
	draw_rect(Rect2(Vector2(-5, -18), Vector2(10, 10)), Color("#f5cba7"))
	draw_rect(Rect2(Vector2(-6, -8), Vector2(12, 12)), uniform_col)
