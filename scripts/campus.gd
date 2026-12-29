extends Node2D

const INTERACTION_RANGE := 53.0

@onready var player = $Player
@onready var hud = $HUD
var nearby: Node2D
var pending_npc: CampusNPC
var save_path: String = SaveManager.PATH

func _ready() -> void:
	_register_inputs()
	GameState.mission_changed.connect(_refresh_mission)
	GameState.progress_changed.connect(hud.update_progress)
	hud.update_progress()
	_refresh_mission()
	hud.dialogue_closed.connect(_on_dialogue_closed)
	hud.choice_selected.connect(_on_choice_selected)
	hud.cafe_panel.close_requested.connect(_set_cafe_open.bind(false))

func _register_inputs() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E], "advance_dialogue": [KEY_SPACE, KEY_ENTER],
		"cycle_mission": [KEY_TAB], "inventory": [KEY_I], "journal": [KEY_J], "character": [KEY_C], "relationships": [KEY_R],
		"manual_save": [KEY_F5, KEY_K], "manual_load": [KEY_F9, KEY_L]
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)

func _closest_interactable() -> Node2D:
	var closest: Node2D = null
	var best := INTERACTION_RANGE
	for candidate in get_tree().get_nodes_in_group("interactables"):
		if not is_ancestor_of(candidate) or not candidate.is_visible_in_tree():
			continue
		var distance: float = player.global_position.distance_to(candidate.global_position)
		if distance <= best:
			closest = candidate
			best = distance
	return closest

func _process(_delta: float) -> void:
	nearby = _closest_interactable()
	hud.set_prompt(nearby.interaction_text() if nearby != null else "")

func _input(event: InputEvent) -> void:
	if hud.cafe_panel.visible:
		if event.is_action_pressed("manual_save") or event.is_action_pressed("manual_load"):
			hud.show_save_notice("Cierra la cafetería antes de guardar o cargar.", false)
		elif event.is_action_pressed("ui_cancel"):
			_set_cafe_open(false)
		elif event.is_action_pressed("ui_up"):
			hud.cafe_panel.navigate(-1)
		elif event.is_action_pressed("ui_down"):
			hud.cafe_panel.navigate(1)
		elif event.is_action_pressed("ui_left"):
			hud.cafe_panel.set_mode(false)
		elif event.is_action_pressed("ui_right"):
			hud.cafe_panel.set_mode(true)
		elif event.is_action_pressed("ui_accept"):
			hud.cafe_panel.transact()
		elif event is not InputEventKey and event is not InputEventAction:
			return
		get_viewport().set_input_as_handled()
		return
	if hud.is_choice_open():
		if event.is_action_pressed("manual_save") or event.is_action_pressed("manual_load"):
			hud.show_save_notice("Cierra el diálogo o menú antes de guardar o cargar.", false)
		elif event.is_action_pressed("ui_cancel"):
			hud.close_dialogue()
		elif event.is_action_pressed("ui_up"):
			hud.navigate_choice(-1)
		elif event.is_action_pressed("ui_down"):
			hud.navigate_choice(1)
		elif event.is_action_pressed("ui_accept"):
			hud.select_choice(hud.choice_index)
		elif event is not InputEventKey and event is not InputEventAction:
			return
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("manual_save") or event.is_action_pressed("manual_load"):
		if hud.is_dialogue_open() or hud.inventory_panel.visible or hud.journal_panel.visible or hud.character_panel.visible or hud.relationships_panel.visible:
			hud.show_save_notice("Cierra el diálogo o menú antes de guardar o cargar.", false)
		elif event.is_action_pressed("manual_save"):
			var problem := SaveManager.write(self, save_path)
			hud.show_save_notice("Partida guardada." if problem.is_empty() else problem, problem.is_empty())
		else:
			var problem := SaveManager.read_and_apply(self, save_path)
			hud.show_save_notice("Partida cargada." if problem.is_empty() else problem, problem.is_empty())
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("inventory"):
		if not hud.is_dialogue_open() and not hud.journal_panel.visible and not hud.character_panel.visible and not hud.relationships_panel.visible:
			_set_inventory_open(not hud.inventory_panel.visible)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("journal"):
		if not hud.is_dialogue_open() and not hud.inventory_panel.visible and not hud.character_panel.visible and not hud.relationships_panel.visible:
			_set_journal_open(not hud.journal_panel.visible)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("character"):
		if not hud.is_dialogue_open() and not hud.inventory_panel.visible and not hud.journal_panel.visible and not hud.relationships_panel.visible:
			_set_character_open(not hud.character_panel.visible)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("relationships"):
		if not hud.is_dialogue_open() and not hud.inventory_panel.visible and not hud.journal_panel.visible and not hud.character_panel.visible:
			_set_relationships_open(not hud.relationships_panel.visible)
		get_viewport().set_input_as_handled()
		return
	if hud.relationships_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_set_relationships_open(false)
		elif event.is_action_pressed("ui_up"):
			hud.relationships_panel.navigate(-1)
		elif event.is_action_pressed("ui_down"):
			hud.relationships_panel.navigate(1)
		elif event is not InputEventKey and event is not InputEventAction:
			return
		get_viewport().set_input_as_handled()
		return
	if hud.character_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_set_character_open(false)
		elif event.is_action_pressed("ui_up"):
			hud.character_panel.navigate(-1)
		elif event.is_action_pressed("ui_down"):
			hud.character_panel.navigate(1)
		elif event.is_action_pressed("ui_accept"):
			hud.character_panel.invest_selected()
		elif event is not InputEventKey and event is not InputEventAction:
			return
		get_viewport().set_input_as_handled()
		return
	if hud.journal_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_set_journal_open(false)
		elif event.is_action_pressed("ui_up"):
			hud.journal_panel.navigate(-1)
		elif event.is_action_pressed("ui_down"):
			hud.journal_panel.navigate(1)
		elif event.is_action_pressed("ui_accept"):
			hud.journal_panel.track_selected()
		elif event is not InputEventKey and event is not InputEventAction:
			return
		get_viewport().set_input_as_handled()
		return
	if not hud.inventory_panel.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_set_inventory_open(false)
	elif event.is_action_pressed("ui_left"):
		hud.inventory_panel.navigate(-1)
	elif event.is_action_pressed("ui_right"):
		hud.inventory_panel.navigate(1)
	elif event.is_action_pressed("ui_up"):
		hud.inventory_panel.navigate(-4)
	elif event.is_action_pressed("ui_down"):
		hud.inventory_panel.navigate(4)
	elif event.is_action_pressed("ui_accept"):
		hud.inventory_panel.consume_selected()
	elif event is not InputEventKey and event is not InputEventAction:
		return # Let mouse clicks reach inventory controls.
	get_viewport().set_input_as_handled()

func _set_cafe_open(open: bool) -> void:
	hud.cafe_panel.visible = open
	player.movement_locked = open
	if open:
		hud.cafe_panel.open_shop()

func _set_relationships_open(open: bool) -> void:
	hud.relationships_panel.visible = open
	player.movement_locked = open or hud.is_dialogue_open()
	if open:
		hud.relationships_panel.refresh()

func _set_inventory_open(open: bool) -> void:
	hud.inventory_panel.visible = open
	player.movement_locked = open or hud.is_dialogue_open()
	if open:
		hud.inventory_panel.refresh()

func _set_journal_open(open: bool) -> void:
	hud.journal_panel.visible = open
	player.movement_locked = open or hud.is_dialogue_open()
	if open:
		hud.journal_panel.refresh()

func _set_character_open(open: bool) -> void:
	hud.character_panel.visible = open
	player.movement_locked = open or hud.is_dialogue_open()
	if open:
		hud.character_panel.refresh()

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
	elif event.is_action_pressed("cycle_mission") and not hud.is_dialogue_open():
		GameState.cycle_tracking()
		get_viewport().set_input_as_handled()

func interact() -> void:
	if hud.cafe_panel.visible or hud.is_dialogue_open() or hud.inventory_panel.visible or hud.journal_panel.visible or hud.character_panel.visible or hud.relationships_panel.visible:
		return
	nearby = _closest_interactable()
	if nearby == null:
		return
	if nearby is CafeVendor:
		_set_cafe_open(true)
		return
	var lines: Array[String] = nearby.interact()
	if lines.is_empty():
		return
	var speaker: String = nearby.display_name if nearby is CampusNPC else "Tú"
	player.movement_locked = true
	var options: Array[DialogueChoice] = []
	if nearby is CampusNPC:
		options = nearby.pending_choices()
	pending_npc = nearby if not options.is_empty() else null
	hud.show_dialogue(speaker, lines, options)

func _on_choice_selected(choice_id: StringName) -> void:
	if not is_instance_valid(pending_npc):
		hud.close_dialogue()
		return
	var npc := pending_npc
	pending_npc = null
	var lines := npc.choose(choice_id)
	var options := npc.pending_choices()
	pending_npc = npc if not options.is_empty() else null
	hud.show_dialogue(npc.display_name, lines, options)

func _on_dialogue_closed() -> void:
	pending_npc = null
	player.movement_locked = false

func _refresh_mission() -> void:
	hud.update_mission()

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
