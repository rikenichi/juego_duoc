extends Node

var failures: int = 0
var checks: int = 0

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func frames(count: int = 2) -> void:
	for i in range(count):
		await get_tree().physics_frame
	await get_tree().process_frame

func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().process_frame

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var player = campus.player
	var hud = campus.hud
	check(GameState.stage == GameState.Stage.NOT_STARTED, "Initial mission state")
	check(not campus.notebook.visible, "Notebook hidden until mission starts")
	GameState.deliver_notebook()
	GameState.collect_notebook()
	check(GameState.stage == GameState.Stage.NOT_STARTED, "Invalid transitions rejected")
	var start: Vector2 = player.position
	Input.action_press("move_up")
	await frames(12)
	Input.action_release("move_up")
	check(player.position.y < start.y - 10, "Player moves using input")
	player.position = Vector2(55, 290)
	Input.action_press("move_left")
	await frames(24)
	Input.action_release("move_left")
	check(player.position.x >= 47.0, "Player collides with west wall")
	player.position = Vector2(220, 305)
	await frames()
	check(campus.nearby == "npc", "NPC proximity detected")
	await press("interact")
	check(hud.is_dialogue_open(), "E opens NPC dialogue")
	check(GameState.stage == GameState.Stage.SEARCHING, "Mission accepted")
	check(campus.notebook.visible, "Notebook is now visible")
	start = player.position
	Input.action_press("move_down")
	await frames(12)
	Input.action_release("move_down")
	check(player.position.distance_to(start) < 0.1, "Movement blocked during dialogue")
	await press("advance_dialogue")
	await press("interact")
	await press("advance_dialogue")
	check(not hud.is_dialogue_open() and not player.movement_locked, "Dialogue advances and unlocks player")
	check(hud.objective.text.contains("Encuentra"), "Search objective")
	player.position = campus.notebook.position + Vector2(0, 30)
	await frames()
	await press("interact")
	check(GameState.stage == GameState.Stage.RETURNING, "Notebook collected")
	check(not campus.notebook.visible, "Collected notebook disappears")
	check(hud.objective.text.contains("Vuelve"), "Return objective")
	await press("advance_dialogue")
	await press("advance_dialogue")
	player.position = Vector2(220, 305)
	await frames()
	await press("interact")
	check(GameState.stage == GameState.Stage.COMPLETED, "Notebook delivered")
	check(hud.objective.text == "Misión completada.", "Completion displayed")
	await press("advance_dialogue")
	await press("advance_dialogue")
	await press("interact")
	check(GameState.stage == GameState.Stage.COMPLETED, "Repeated interaction does not reset mission")
	check(not campus.notebook.visible, "Notebook stays collected")
	print("RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
