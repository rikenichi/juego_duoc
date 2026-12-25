class_name CampusQuestItem
extends Node2D

@export var mission: MissionDefinition
@export var item_id: StringName
@export_enum("notebook", "usb", "card") var appearance: String = "notebook"

func _ready() -> void:
	if mission != null:
		GameState.register_mission(mission)
	GameState.mission_changed.connect(refresh)
	refresh()

func refresh() -> void:
	visible = mission != null and GameState.stage_for(mission.id) == GameState.Stage.SEARCHING

func interaction_text() -> String:
	return "E  ·  Recoger " + mission.item_name if mission != null else ""

func interact() -> Array[String]:
	if mission != null and visible:
		if GameState.collect_item(mission.id, item_id, appearance):
			return mission.pickup
		if GameState.inventory.occupied() == InventoryModel.CAPACITY:
			return ["Mi inventario está lleno. Necesito liberar un espacio."]
	return []

func _draw() -> void:
	draw_circle(Vector2.ZERO, 17, Color("#efcc7966"))
	match appearance:
		"usb":
			draw_rect(Rect2(-10, -5, 18, 10), Color("#354459"))
			draw_rect(Rect2(8, -3, 5, 6), Color("#b4c4c8"))
			draw_rect(Rect2(-7, -3, 4, 3), Color("#71b7bc"))
		"card":
			draw_rect(Rect2(-12, -8, 24, 16), Color("#40566c"))
			draw_rect(Rect2(-10, -6, 20, 12), Color("#eee3cb"))
			draw_rect(Rect2(-8, -4, 6, 8), Color("#67999d"))
			draw_line(Vector2(1, -2), Vector2(8, -2), Color("#42566a"), 2)
			draw_line(Vector2(1, 2), Vector2(8, 2), Color("#42566a"), 2)
		_:
			draw_rect(Rect2(-10, -9, 20, 17), Color("#3b555d"))
			draw_rect(Rect2(-9, -10, 18, 15), Color("#ba674e"))
			draw_rect(Rect2(-6, -6, 11, 4), Color("#f9e1af"))
			draw_line(Vector2(-7, -9), Vector2(-7, 5), Color("#703e3a"), 2)
