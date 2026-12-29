class_name InventorySlot
extends Button

var entry: Dictionary = {}
var selected := false

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(124, 83)

func display(data: Dictionary, is_selected: bool) -> void:
	entry = data
	selected = is_selected
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#344b54") if not entry.is_empty() else Color("#22343d")
	normal.border_color = Color("#e4c77b") if selected else Color("#47616b")
	normal.set_border_width_all(2 if selected else 1)
	normal.set_corner_radius_all(5)
	add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#405b63")
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", hover)
	queue_redraw()

func _draw() -> void:
	if entry.is_empty():
		return
	var center := Vector2(size.x / 2.0, 29)
	draw_set_transform(center, 0, Vector2(1.6, 1.6))
	match entry.get("icon", ""):
		"usb":
			draw_rect(Rect2(-10, -5, 18, 10), Color("#7895a3"))
			draw_rect(Rect2(8, -3, 5, 6), Color("#c3d0d4"))
			draw_rect(Rect2(-7, -3, 4, 3), Color("#71b7bc"))
		"card":
			draw_rect(Rect2(-12, -8, 24, 16), Color("#40566c"))
			draw_rect(Rect2(-10, -6, 20, 12), Color("#eee3cb"))
			draw_rect(Rect2(-8, -4, 6, 8), Color("#67999d"))
			draw_line(Vector2(1, -2), Vector2(8, -2), Color("#42566a"), 2)
			draw_line(Vector2(1, 2), Vector2(8, 2), Color("#42566a"), 2)
		"pencil":
			draw_line(Vector2(-9, 7), Vector2(8, -8), Color("#e4b34e"), 5)
			draw_line(Vector2(6, -6), Vector2(10, -10), Color("#cf7b72"), 5)
		"coffee":
			draw_rect(Rect2(-7, -7, 14, 16), Color("#e3d7bd"))
			draw_rect(Rect2(-6, -5, 12, 4), Color("#734b35"))
			draw_arc(Vector2(8, 1), 5, -PI / 2, PI / 2, 8, Color("#e3d7bd"), 2)
		"sandwich":
			draw_rect(Rect2(-11, -8, 22, 5), Color("#dfb76b"))
			draw_rect(Rect2(-11, -3, 22, 4), Color("#72945e"))
			draw_rect(Rect2(-11, 1, 22, 3), Color("#c96954"))
			draw_rect(Rect2(-11, 4, 22, 5), Color("#dfb76b"))
		"juice":
			draw_rect(Rect2(-8, -9, 16, 19), Color("#e4ab59"))
			draw_rect(Rect2(-5, -3, 10, 8), Color("#f5e1b4"))
			draw_line(Vector2(2, -9), Vector2(8, -14), Color("#dfe6d8"), 2)
		"snack":
			draw_rect(Rect2(-10, -7, 20, 14), Color("#a18bb2"))
			draw_rect(Rect2(-6, -5, 12, 10), Color("#e9bb70"))
		_:
			draw_rect(Rect2(-10, -9, 20, 17), Color("#3b555d"))
			draw_rect(Rect2(-9, -10, 18, 15), Color("#ba674e"))
			draw_rect(Rect2(-6, -6, 11, 4), Color("#f9e1af"))
			draw_line(Vector2(-7, -9), Vector2(-7, 5), Color("#703e3a"), 2)
	draw_set_transform(Vector2.ZERO)
	var font := ThemeDB.fallback_font
	var name_text: String = entry["name"]
	draw_string(font, Vector2(5, 67), name_text, HORIZONTAL_ALIGNMENT_CENTER, size.x - 10, 14, Color("#f1ead9"))
	if entry["mission_id"] != &"":
		draw_string(font, Vector2(8, 16), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e4c77b"))
	elif int(entry["quantity"]) > 1:
		draw_string(font, Vector2(5, 16), "×" + str(entry["quantity"]), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 13, 14, Color("#e4c77b"))
