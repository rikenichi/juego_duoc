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

func close_dialogue(hud) -> void:
	for i in range(8):
		if not hud.is_dialogue_open():
			return
		await press("ui_accept" if hud.is_choice_open() else "advance_dialogue")

func approach(player, target: Node2D) -> void:
	player.position = target.position + Vector2(0, 30)
	await frames()

func show_options(player, hud, npc) -> void:
	await approach(player, npc)
	await press("interact")
	for i in range(8):
		if hud.is_choice_open():
			return
		await press("advance_dialogue")

func earn_points() -> void:
	for pair in [[&"cuaderno", &"sofia"], [&"credencial", &"valentina"]]:
		check(GameState.start_mission(pair[0], pair[1]) and GameState.collect_item(pair[0], pair[0]) and GameState.deliver_item(pair[0], pair[1]), "Complete preliminary mission")

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var player = campus.player
	var hud = campus.hud
	var martin = campus.get_node("Martin")
	var usb = campus.get_node("USB")
	var journal = hud.journal_panel
	var path := "user://dialogue_test.json"
	await show_options(player, hud, martin)
	check(hud.is_choice_open() and hud.choice_buttons.size() == 4, "Four dialogue options displayed")
	check(GameState.stage_for(&"pendrive") == GameState.Stage.NOT_STARTED and not usb.visible and player.movement_locked, "Introduction is not acceptance")
	check(hud.choice_buttons[1].disabled and hud.choice_buttons[2].disabled, "Both attribute options locked at level one")
	await press("ui_down")
	await press("ui_accept")
	check(hud.is_choice_open() and GameState.stage_for(&"pendrive") == GameState.Stage.NOT_STARTED, "Enter cannot select locked option")
	check(not GameState.start_mission(&"pendrive", &"martin", &"technical"), "Backend cannot bypass requirement")
	await press("interact")
	check(hud.is_choice_open(), "E cannot accidentally accept an option")
	await press("ui_down")
	await press("ui_down")
	await press("ui_accept")
	await close_dialogue(hud)
	check(not hud.is_dialogue_open() and GameState.decisions.is_empty() and not usb.visible, "Decline leaves quest available")
	await show_options(player, hud, martin)
	await press("ui_cancel")
	check(not hud.is_dialogue_open() and not player.movement_locked and GameState.decisions.is_empty(), "Escape cancels without accepting")
	earn_points()
	check(GameState.experience == 55 and GameState.character.available(55) == 3, "Level two grants points before Martín")
	check(GameState.invest_attribute("intelligence") and GameState.invest_attribute("charisma") and GameState.invest_attribute("charisma"), "Invest points to unlock both paths")
	await show_options(player, hud, martin)
	check(not hud.choice_buttons[1].disabled and not hud.choice_buttons[2].disabled, "Both options unlocked")
	await press("ui_down")
	await press("ui_accept")
	check(GameState.decisions.get(&"pendrive") == &"technical" and usb.visible, "Technical choice accepted with keyboard")
	check(GameState.experience == 55 and GameState.reward_for(&"pendrive") == Vector2i(50, 15), "Technical reward forecast only")
	await close_dialogue(hud)
	await press("journal")
	journal.select_index(journal.mission_ids.find(&"pendrive"))
	check(journal.summary.text.contains("Proponer un plan técnico"), "Journal retains chosen approach")
	await press("journal")
	player.position = Vector2(510, 363)
	await frames()
	check(SaveManager.write(campus, path).is_empty(), "Active branch can be saved")
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.decisions.get(&"pendrive") == &"technical" and usb.visible, "Active branch restored")
	check(GameState.collect_item(&"pendrive", &"pendrive"), "Collect technical mission item")
	await approach(player, martin)
	await press("interact")
	check(GameState.experience == 105 and GameState.credits == 37 and hud.lines.back().contains("+50 XP"), "Technical completion reward and dialogue")
	await close_dialogue(hud)
	check(not GameState.deliver_item(&"pendrive", &"martin") and GameState.experience == 105, "No duplicate branch reward")
	player.position = Vector2(510, 363)
	await frames()
	check(SaveManager.write(campus, path).is_empty(), "Completed branch saved")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var bad := saved.duplicate(true)
	bad["decisions"]["pendrive"] = "unknown"
	check(not SaveManager.validate(campus, bad).is_empty(), "Unknown branch rejected")
	bad = saved.duplicate(true)
	bad["decisions"]["pendrive"] = "accept"
	check(not SaveManager.validate(campus, bad).is_empty(), "Branch reward mismatch rejected")
	bad = saved.duplicate(true)
	bad["attributes"]["intelligence"] = 0
	check(not SaveManager.validate(campus, bad).is_empty(), "Unsatisfied restored requirement rejected")
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.experience == 105 and GameState.decisions.get(&"pendrive") == &"technical", "Completed branch and bonus restored")
	GameState.reset()
	earn_points()
	check(GameState.invest_attribute("charisma") and GameState.invest_attribute("charisma"), "Unlock negotiation only")
	await show_options(player, hud, martin)
	check(hud.choice_buttons[1].disabled and not hud.choice_buttons[2].disabled, "Requirements independent")
	hud.choice_buttons[2].pressed.emit()
	await close_dialogue(hud)
	check(GameState.decisions.get(&"pendrive") == &"negotiate" and GameState.reward_for(&"pendrive") == Vector2i(40, 20), "Negotiation button selects alternate reward")
	check(GameState.collect_item(&"pendrive", &"pendrive") and GameState.deliver_item(&"pendrive", &"martin") and GameState.experience == 95 and GameState.credits == 42, "Negotiation bonus granted exactly")
	DirAccess.remove_absolute(path)
	print("DIALOGUE RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
