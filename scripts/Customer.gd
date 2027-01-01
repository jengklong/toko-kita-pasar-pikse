extends Node2D
class_name Customer

## Customer: Pelanggan 16x24 placeholder dengan daftar belanja, kesabaran, dan emoji mood.

enum State { WALK_TO_SHELF, PICKING, WALK_TO_CASHIER, QUEUEING, EXITING }

const SPEED := 48.0
const MAX_PATIENCE := 25.0

var state: int = State.WALK_TO_SHELF
var target_pos: Vector2 = Vector2.ZERO
var exit_pos: Vector2 = Vector2.ZERO
var target_shelf: Shelf = null
var cashier: Cashier = null

var patience: float = MAX_PATIENCE
var basket_value: int = 0
var body_color: Color = Color("#e67e22")
var mood_label: Label

func _ready() -> void:
	# Variasi warna pelanggan (8+ variasi)
	var palette := [
		Color("#e67e22"), Color("#3498db"), Color("#9b59b6"), Color("#1abc9c"),
		Color("#e74c3c"), Color("#f1c40f"), Color("#2ecc71"), Color("#e84393")
	]
	body_color = palette[randi() % palette.size()]

	mood_label = Label.new()
	mood_label.text = "😊"
	mood_label.position = Vector2(-10, -28)
	mood_label.add_theme_font_size_override("font_size", 10)
	add_child(mood_label)

func setup(shelf: Shelf, target_cashier: Cashier, door_pos: Vector2) -> void:
	target_shelf = shelf
	cashier = target_cashier
	exit_pos = door_pos
	if is_instance_valid(target_shelf):
		target_pos = target_shelf.global_position + Vector2(0, 14)
		state = State.WALK_TO_SHELF
	else:
		state = State.EXITING
		target_pos = exit_pos

func _process(delta: float) -> void:
	match state:
		State.WALK_TO_SHELF:
			_move_toward_target(delta)
			if global_position.distance_to(target_pos) < 4.0:
				_try_pick_item()
		State.WALK_TO_CASHIER:
			_move_toward_target(delta)
			if global_position.distance_to(target_pos) < 4.0:
				state = State.QUEUEING
				if is_instance_valid(cashier):
					target_pos = cashier.join_queue(self)
		State.QUEUEING:
			_move_toward_target(delta)
			patience -= delta
			_update_mood()
			if patience <= 0.0:
				_leave_angry()
		State.EXITING:
			_move_toward_target(delta)
			if global_position.distance_to(exit_pos) < 4.0:
				queue_free()

func _move_toward_target(delta: float) -> void:
	var dir := (target_pos - global_position)
	if dir.length() > 1.0:
		global_position += dir.normalized() * SPEED * delta

func _try_pick_item() -> void:
	if is_instance_valid(target_shelf) and target_shelf.take_item():
		basket_value += target_shelf.sell_price
		state = State.WALK_TO_CASHIER
		if is_instance_valid(cashier):
			target_pos = cashier.get_queue_slot_position(cashier.queue.size())
	else:
		# Barang habis -> kesabaran turun drastis & pergi marah
		_leave_angry()

func set_queue_target(pos: Vector2) -> void:
	target_pos = pos

func complete_checkout() -> int:
	mood_label.text = "💸"
	state = State.EXITING
	target_pos = exit_pos
	GameManager.store_rating += 0.02
	return basket_value

func _leave_angry() -> void:
	if is_instance_valid(cashier):
		cashier.leave_queue(self)
	mood_label.text = "😠"
	GameManager.store_rating -= 0.08
	state = State.EXITING
	target_pos = exit_pos

func _update_mood() -> void:
	var ratio := patience / MAX_PATIENCE
	if ratio > 0.6:
		mood_label.text = "😊"
	elif ratio > 0.3:
		mood_label.text = "😐"
	else:
		mood_label.text = "😠"

func _draw() -> void:
	# Karakter 16x24 placeholder (kepala + badan)
	draw_rect(Rect2(Vector2(-5, -18), Vector2(10, 10)), Color("#f5cba7"))
	draw_rect(Rect2(Vector2(-6, -8), Vector2(12, 12)), body_color)
