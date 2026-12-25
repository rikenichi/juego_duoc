extends Node2D

@export var pickup_id: StringName
@export var item_id: StringName = &"lapiz"
@export var item_name: String = "Lápiz"
@export var description: String = "Material de estudio. Se puede acumular y descartar."
@export_enum("pencil", "snack") var appearance: String = "pencil"
@export_range(1, 9) var amount: int = 1

func _ready() -> void:
	GameState.session_reset.connect(show)

func interaction_text() -> String:
	return "E  ·  Recoger " + item_name

func interact() -> Array[String]:
	if not visible:
		return []
	if not GameState.add_supply(item_id, item_name, description, appearance, amount):
		return ["Mi inventario está lleno. Necesito liberar espacio."]
	hide()
	return ["He guardado " + item_name + " en el inventario."]

func _draw() -> void:
	draw_circle(Vector2.ZERO, 14, Color("#efcc7955"))
	if appearance == "pencil":
		draw_line(Vector2(-9, 7), Vector2(8, -8), Color("#e4b34e"), 5)
		draw_line(Vector2(6, -6), Vector2(10, -10), Color("#cf7b72"), 5)
		draw_circle(Vector2(-10, 8), 2, Color("#3e4145"))
	else:
		draw_rect(Rect2(-10, -7, 20, 14), Color("#7b638e"))
		draw_rect(Rect2(-6, -5, 12, 10), Color("#e9bb70"))
