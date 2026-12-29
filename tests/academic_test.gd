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

func open_choices(player, hud, npc) -> void:
	await approach(player, npc)
	await press("interact")
	await advance_to_choices(hud)

func advance_to_choices(hud) -> void:
	for i in range(10):
		if hud.is_choice_open() or not hud.is_dialogue_open():
			return
		await press("advance_dialogue")

func complete_search(id: StringName, npc: StringName) -> bool:
	return GameState.start_mission(id, npc) and GameState.collect_item(id, id) and GameState.deliver_item(id, npc)

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var player = campus.player
	var hud = campus.hud
	var martin = campus.get_node("Martin")
	var sofia = campus.get_node("Sofia")
	var valentina = campus.get_node("Valentina")
	var path := "user://academic_test_%d.json" % Time.get_ticks_usec()
	check(GameState.definitions.size() == 6 and not GameState.can_start_mission(&"depuracion"), "Secondary quests initially locked")
	check(not GameState.start_mission(&"depuracion", &"martin") and not GameState.answer_quiz(&"depuracion", &"martin", 2), "Cannot bypass prerequisite")
	check(GameState.start_mission(&"pendrive", &"martin") and not GameState.can_start_mission(&"depuracion"), "Acceptance affinity alone cannot unlock challenge")
	check(GameState.collect_item(&"pendrive", &"pendrive") and GameState.deliver_item(&"pendrive", &"martin") and GameState.can_start_mission(&"depuracion"), "Completing primary quest unlocks Martín challenge")
	check(not GameState.can_start_mission(&"evaluacion"), "Unlock independent per NPC")
	hud.relationships_panel.select_index(hud.relationships_panel.contact_ids.find(&"martin"))
	check(hud.relationships_panel.challenge_status.text.contains("disponible"), "Relationship profile indicates available challenge")
	# Real legacy v3 snapshot: only the three original mission keys.
	player.position = Vector2(510, 363)
	await frames()
	var old := SaveManager.capture(campus)
	old["version"] = 3
	for id in ["evaluacion", "depuracion", "laboratorio"]:
		old["missions"].erase(id)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.experience == 40 and GameState.can_start_mission(&"depuracion"), "Legacy v3 loads and unlocks new challenge")
	await open_choices(player, hud, martin)
	check(hud.is_choice_open() and hud.choices.size() == 2 and GameState.stage_for(&"depuracion") == GameState.Stage.NOT_STARTED, "New mission offered without automatic acceptance")
	await press("ui_accept")
	await advance_to_choices(hud)
	check(hud.is_choice_open() and hud.choices.size() == 5 and hud.body.text.contains("bucle"), "Accept opens question and five options")
	check(hud.choice_buttons[3].disabled and hud.choice_buttons[3].text.contains("Inteligencia"), "Hint locked when intelligence is five")
	check(GameState.stage_for(&"depuracion") == GameState.Stage.SEARCHING and GameState.affinity_for(&"martin") == 30 and GameState.experience == 40, "Only acceptance affinity granted")
	check(not GameState.collect_item(&"depuracion", &"") and not GameState.deliver_item(&"depuracion", &"martin"), "Quiz cannot use object delivery")
	check(not GameState.answer_quiz(&"depuracion", &"sofia", 2), "Wrong NPC rejected")
	hud.select_choice(3)
	check(hud.is_choice_open(), "Locked hint cannot be chosen")
	hud.select_choice(0)
	check(hud.lines[0].contains("No es la respuesta") and GameState.experience == 40, "Incorrect answer gives retry without reward")
	await advance_to_choices(hud)
	check(hud.is_choice_open() and hud.body.text.contains("bucle"), "Retry restores question")
	hud.select_choice(4)
	await close_dialogue(hud)
	check(not hud.is_dialogue_open() and not player.movement_locked and GameState.stage_for(&"depuracion") == GameState.Stage.SEARCHING, "Later leaves challenge active")
	await press("journal")
	hud.journal_panel.select_index(hud.journal_panel.mission_ids.find(&"depuracion"))
	check(hud.journal_panel.status.text == "ACTIVA · DESAFÍO" and hud.journal_panel.rewards.text.contains("+60 XP"), "Journal shows academic mission and forecast")
	await press("journal")
	player.position = Vector2(510, 363)
	await frames()
	check(SaveManager.write(campus, path).is_empty(), "Active quiz saves")
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.stage_for(&"depuracion") == GameState.Stage.SEARCHING and GameState.affinity_for(&"martin") == 30, "Active quiz resumes after load")
	check(complete_search(&"cuaderno", &"sofia") and GameState.invest_attribute("intelligence"), "Earn level and unlock hint")
	await open_choices(player, hud, martin)
	check(hud.is_choice_open() and not hud.choice_buttons[3].disabled, "Hint becomes available after investing intelligence")
	hud.select_choice(3)
	check(hud.lines[0].contains("valores de i") and GameState.experience == 65, "Hint shown without bonus or completion")
	await advance_to_choices(hud)
	hud.select_choice(2)
	check(GameState.stage_for(&"depuracion") == GameState.Stage.COMPLETED and GameState.experience == 125 and GameState.credits == 45 and GameState.affinity_for(&"martin") == 55, "Correct answer grants XP, credits and affinity exactly once")
	check(hud.lines.has(GameState.definitions[&"depuracion"].explanation) and not GameState.answer_quiz(&"depuracion", &"martin", 2), "Explanation and anti-repeat rewards")
	check(hud.relationships_panel.challenge_status.text.contains("completado"), "Relationship profile reflects completion")
	await close_dialogue(hud)
	await approach(player, martin)
	await press("interact")
	check(hud.choices.is_empty() and GameState.experience == 125, "Finished quiz cannot be offered again")
	await close_dialogue(hud)
	check(GameState.start_mission(&"evaluacion", &"sofia") and GameState.answer_quiz(&"evaluacion", &"sofia", 1), "Sofía academic challenge")
	check(complete_search(&"credencial", &"valentina") and GameState.start_mission(&"laboratorio", &"valentina") and GameState.answer_quiz(&"laboratorio", &"valentina", 0), "Valentina academic challenge")
	check(GameState.completed_count() == 6 and GameState.experience == 250 and GameState.credits == 90 and GameState.inventory.occupied() == 0 and GameState.affinity_for(&"sofia") == 55 and GameState.affinity_for(&"valentina") == 55, "All six missions complete with correct totals and no quiz items")
	player.position = Vector2(510, 363)
	await frames()
	check(SaveManager.write(campus, path).is_empty(), "Completed quiz saves")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(saved["version"] == 5 and saved["missions"].size() == 6, "New save format stores six missions")
	var bad := saved.duplicate(true)
	bad["missions"]["depuracion"] = GameState.Stage.RETURNING
	check(not SaveManager.validate(campus, bad).is_empty(), "Impossible quiz stage rejected")
	bad = saved.duplicate(true)
	bad["missions"]["pendrive"] = GameState.Stage.NOT_STARTED
	bad["decisions"].erase("pendrive")
	bad["experience"] -= 40
	bad["credits"] -= 15
	check(not SaveManager.validate(campus, bad).is_empty(), "Forged secondary without prerequisite rejected even with corrected totals")
	bad = saved.duplicate(true)
	bad["missions"].erase("evaluacion")
	check(not SaveManager.validate(campus, bad).is_empty(), "Missing current mission rejected")
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.completed_count() == 6 and GameState.affinity_for(&"martin") == 55, "All completed quizzes persist")
	DirAccess.remove_absolute(path)
	print("ACADEMIC RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
