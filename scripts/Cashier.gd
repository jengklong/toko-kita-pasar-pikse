extends Node2D
class_name Cashier

## Cashier: Meja kasir dengan antrean pelanggan. Tap untuk melayani pelanggan terdepan.

signal customer_served(earned_coins: int)

var queue: Array = []

func join_queue(customer: Node2D) -> Vector2:
	if not queue.has(customer):
		queue.append(customer)
	return get_queue_slot_position(queue.size() - 1)

func leave_queue(customer: Node2D) -> void:
	queue.erase(customer)
	_update_queue_positions()

func get_queue_slot_position(index: int) -> Vector2:
	return global_position + Vector2(0, 18 + index * 18)

func _update_queue_positions() -> void:
	for i in range(queue.size()):
		var cust = queue[i]
		if is_instance_valid(cust) and cust.has_method("set_queue_target"):
			cust.set_queue_target(get_queue_slot_position(i))

func serve_next() -> bool:
	if queue.is_empty():
		return false
	var front_customer = queue.pop_front()
	_update_queue_positions()
	if is_instance_valid(front_customer) and front_customer.has_method("complete_checkout"):
		var earned: int = front_customer.complete_checkout()
		GameManager.coins += earned
		customer_served.emit(earned)
		queue_redraw()
		return true
	return false

func _draw() -> void:
	# Meja kasir 48x16 placeholder
	draw_rect(Rect2(Vector2(-22, -7), Vector2(44, 14)), Color("#2b7a78"))
	draw_rect(Rect2(Vector2(-22, -7), Vector2(44, 5)), Color("#3aafa9"))
	# Mesin kasir kecil
	draw_rect(Rect2(Vector2(-6, -10), Vector2(12, 8)), Color("#ecf0f1"))
	# Indikator antrean
	if not queue.is_empty():
		draw_circle(Vector2(16, -8), 4.0, Color("#f1c40f"))
