extends Camera2D

# Kontrol satu tangan: geser vertikal untuk melihat area toko jika peta diperluas
@export var min_y: float = 200.0
@export var max_y: float = 440.0

var _dragging: bool = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_dragging = event.pressed
	elif event is InputEventScreenDrag and _dragging:
		position.y = clampf(position.y - event.relative.y, min_y, max_y)
