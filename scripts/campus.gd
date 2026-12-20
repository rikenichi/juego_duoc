extends Node2D

const INTERACTION_RANGE := 53.0

@onready var player = $Player
@onready var npc = $Sofia
@onready var notebook = $Notebook
@onready var hud = $HUD
var nearby := ""

func _ready() -> void:
	_register_inputs()
	GameState.mission_changed.connect(_refresh_mission)
	_refresh_mission()
	hud.dialogue_closed.connect(_on_dialogue_closed)

func _register_inputs() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E], "advance_dialogue": [KEY_SPACE, KEY_ENTER]
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _process(_delta: float) -> void:
	nearby = ""
	if player.global_position.distance_to(npc.global_position) <= INTERACTION_RANGE:
		nearby = "npc"
	elif notebook.visible and player.global_position.distance_to(notebook.global_position) <= INTERACTION_RANGE:
		nearby = "notebook"
	hud.set_prompt("E  ·  Hablar con Sofía" if nearby == "npc" else ("E  ·  Recoger cuaderno" if nearby == "notebook" else ""))
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("advance_dialogue"):
		if hud.is_dialogue_open():
			hud.advance()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact"):
			interact()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and hud.is_dialogue_open():
		hud.close_dialogue()
		get_viewport().set_input_as_handled()

func interact() -> void:
	if hud.is_dialogue_open():
		return
	if nearby == "npc":
		match GameState.stage:
			GameState.Stage.NOT_STARTED:
				GameState.start_mission()
				_say("Sofía", ["¡Hola! ¿Tienes un momento?", "Dejé mi cuaderno en la sala de estudio. ¿Podrías buscarlo?", "Está cerca de los escritorios. ¡Muchas gracias!"])
			GameState.Stage.SEARCHING:
				_say("Sofía", ["La sala de estudio queda a la derecha del patio.", "Creo que dejé el cuaderno junto a las mesas."])
			GameState.Stage.RETURNING:
				GameState.deliver_notebook()
				_say("Sofía", ["¡Mi cuaderno! Justo lo que necesitaba.", "Gracias por ayudarme. ¡Nos vemos en clases!"])
			GameState.Stage.COMPLETED:
				_say("Sofía", ["¡Gracias de nuevo! Ahora sí puedo estudiar."])
	elif nearby == "notebook" and GameState.stage == GameState.Stage.SEARCHING:
		GameState.collect_notebook()
		_say("Tú", ["Este debe ser el cuaderno de Sofía.", "Será mejor devolvérselo."])

func _say(speaker: String, lines: Array) -> void:
	player.movement_locked = true
	hud.show_dialogue(speaker, lines)

func _on_dialogue_closed() -> void:
	player.movement_locked = false

func _refresh_mission() -> void:
	notebook.visible = GameState.stage == GameState.Stage.SEARCHING
	hud.update_mission(GameState.stage, GameState.objective())

func _draw() -> void:
	# Architectural backdrop and original placeholder art.
	draw_rect(Rect2(0, 0, 960, 640), Color("#182b32"))
	draw_rect(Rect2(24, 110, 912, 506), Color("#c0c2a3"))
	for x in range(24, 936, 32):
		draw_line(Vector2(x, 110), Vector2(x, 616), Color("#aeb49b"), 1)
	for y in range(110, 616, 32):
		draw_line(Vector2(24, y), Vector2(936, y), Color("#aeb49b"), 1)
	draw_rect(Rect2(38, 124, 378, 478), Color("#88a68b"))
	for x in range(48, 410, 24):
		for y in range(134, 598, 24):
			draw_rect(Rect2(x, y, 2, 3), Color("#75957d"))
	draw_rect(Rect2(108, 150, 236, 420), Color("#b9c4b1"))
	draw_rect(Rect2(24, 323, 420, 82), Color("#c3c6ad"))
	draw_rect(Rect2(466, 126, 452, 473), Color("#e4d6b6"))
	for x in range(470, 918, 40):
		draw_line(Vector2(x, 126), Vector2(x, 599), Color("#d4c6a9"), 1)
	# Walls plus a wide doorway.
	for wall in [Rect2(24, 110, 912, 16), Rect2(24, 600, 912, 16), Rect2(24, 110, 14, 506), Rect2(922, 110, 14, 506), Rect2(448, 110, 18, 207), Rect2(448, 413, 18, 203)]:
		draw_rect(wall, Color("#49636b"))
		draw_rect(Rect2(wall.position, Vector2(wall.size.x, minf(5, wall.size.y))), Color("#789197"))
	# Tables, planters and shelving follow the collision shapes.
	for table in [Rect2(555, 204, 132, 48), Rect2(754, 204, 132, 48), Rect2(555, 468, 132, 48), Rect2(754, 468, 132, 48)]:
		draw_rect(Rect2(table.position + Vector2(0, 7), table.size), Color("#8b694d"))
		draw_rect(table, Color("#ad8258"))
		draw_rect(table.grow(-5), Color("#c5a373"))
		for dx in [28, 96]:
			draw_rect(Rect2(table.position + Vector2(dx, -17), Vector2(17, 12)), Color("#567b79"))
			draw_rect(Rect2(table.position + Vector2(dx, 54), Vector2(17, 12)), Color("#567b79"))
	for p in [Vector2(66, 162), Vector2(383, 162), Vector2(66, 552), Vector2(383, 552)]:
		draw_circle(p + Vector2(0, 6), 20, Color("#526e65"))
		draw_circle(p, 19, Color("#416e56"))
		draw_circle(p + Vector2(-7, -6), 11, Color("#709b69"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(143, 148), "PATIO CENTRAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#364e47"))
	draw_string(font, Vector2(602, 155), "SALA DE ESTUDIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#6c5d49"))
	draw_string(font, npc.position + Vector2(-19, -44), "Sofía", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#243c42"))
	if GameState.stage == GameState.Stage.NOT_STARTED or GameState.stage == GameState.Stage.RETURNING:
		draw_circle(npc.position + Vector2(0, -57), 9, Color("#e0a947"))
		draw_string(font, npc.position + Vector2(-2, -53), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#1e3039"))
