extends Node2D
@export_enum("npc", "notebook") var kind: String = "npc"

func _draw() -> void:
	if kind == "npc":
		draw_circle(Vector2(0, 4), 13, Color("#17283188"))
		draw_rect(Rect2(-8, 0, 7, 10), Color("#354459"))
		draw_rect(Rect2(1, 0, 7, 10), Color("#354459"))
		draw_rect(Rect2(-10, -13, 20, 17), Color("#5e999c"))
		draw_rect(Rect2(-10, -28, 20, 17), Color("#473735"))
		draw_rect(Rect2(-6, -24, 12, 13), Color("#dbac91"))
		draw_rect(Rect2(-4, -20, 2, 3), Color("#26333b"))
		draw_rect(Rect2(3, -20, 2, 3), Color("#26333b"))
	else:
		draw_circle(Vector2.ZERO, 17, Color("#efcc7955"))
		draw_rect(Rect2(-10, -9, 20, 17), Color("#3b555d"))
		draw_rect(Rect2(-9, -10, 18, 15), Color("#ba674e"))
		draw_rect(Rect2(-6, -6, 11, 4), Color("#f9e1af"))
		draw_line(Vector2(-7, -9), Vector2(-7, 5), Color("#703e3a"), 2)
