class_name CafeVendor
extends Node2D

func interaction_text() -> String:
	return "E  ·  Cafetería de Camila"

func _draw() -> void:
	draw_rect(Rect2(-56, -15, 112, 38), Color("#916b4e"))
	draw_rect(Rect2(-56, -20, 112, 20), Color("#d5b685"))
	draw_rect(Rect2(-50, -17, 100, 12), Color("#c9a572"))
	draw_rect(Rect2(-11, -43, 22, 23), Color("#795269"))
	draw_rect(Rect2(-9, -57, 18, 17), Color("#624238"))
	draw_rect(Rect2(-6, -53, 12, 11), Color("#e8b890"))
	draw_rect(Rect2(-4, -50, 2, 3), Color("#25343a"))
	draw_rect(Rect2(3, -50, 2, 3), Color("#25343a"))
	draw_rect(Rect2(-37, -16, 16, 12), Color("#edf0cf"))
	draw_rect(Rect2(23, -16, 19, 12), Color("#48676d"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(-56, -66), "CAFETERÍA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#263d41"))
