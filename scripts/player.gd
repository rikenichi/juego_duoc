extends CharacterBody2D

@export var speed: float = 180.0
var movement_locked := false
var facing := Vector2.DOWN
var walk_time := 0.0

func _physics_process(delta: float) -> void:
	var direction := Vector2.ZERO
	if not movement_locked:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()
	if direction != Vector2.ZERO:
		facing = direction
		walk_time += delta * 12.0
	else:
		walk_time = 0.0
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(0, 4), 13, Color("#17283188"))
	var step := sin(walk_time) * 3.0
	draw_rect(Rect2(-8, 0, 7, 10 + step), Color("#24394e"))
	draw_rect(Rect2(1, 0, 7, 10 - step), Color("#24394e"))
	draw_rect(Rect2(-10, -13, 20, 17), Color("#e3a849"))
	draw_rect(Rect2(-7, -27, 14, 15), Color("#e8b890"))
	draw_rect(Rect2(-9, -29, 18, 6), Color("#342a2d"))
	draw_rect(Rect2(-9, -25, 4, 9), Color("#342a2d"))
	if facing.y >= 0:
		draw_rect(Rect2(-4, -21, 2, 3), Color("#252c3b"))
		draw_rect(Rect2(3, -21, 2, 3), Color("#252c3b"))
	draw_rect(Rect2(-12, -10, 4, 11), Color("#bd773f"))
