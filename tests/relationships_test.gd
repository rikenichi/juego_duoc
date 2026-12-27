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

func complete(id: StringName, npc: StringName, choice: StringName = &"accept") -> bool:
	return GameState.start_mission(id, npc, choice) and GameState.collect_item(id, id) and GameState.deliver_item(id, npc)

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var player = campus.player
	var hud = campus.hud
	var panel = hud.relationships_panel
	var sofia = campus.get_node("Sofia")
	var martin = campus.get_node("Martin")
	check(GameState.contacts.size() == 3 and GameState.affinity_for(&"sofia") == 0, "Initial contact registry with no affinity")
	await press("relationships")
	check(panel.visible and player.movement_locked and panel.contact_ids.size() == 3, "R opens relationship menu with three profiles")
	check(panel.rank_label.text == "Desconocido" and panel.bar.value == 0, "Initial rank and progress bar")
	await press("ui_down")
	check(panel.selected_id == &"martin" and panel.title.text == "Martín", "Keyboard selects Martín")
	panel.items.item_selected.emit(2)
	check(panel.selected_id == &"valentina" and panel.location_label.text.contains("Patio"), "List click selects Valentina")
	await press("inventory")
	await press("character")
	await press("journal")
	await press("interact")
	check(panel.visible and not hud.inventory_panel.visible and not hud.character_panel.visible and not hud.journal_panel.visible and not hud.is_dialogue_open(), "Relationship menu excludes other modals")
	var position_before: Vector2 = player.position
	Input.action_press("move_right")
	await frames(10)
	Input.action_release("move_right")
	check(player.position.distance_to(position_before) < 0.1 and not hud.prompt.visible, "Movement and prompt blocked")
	await press("manual_save")
	check(hud.save_notice.text.contains("Cierra"), "Saving blocked during menu")
	await press("ui_cancel")
	check(not panel.visible and not player.movement_locked, "Escape closes relationship menu")
	await press("relationships")
	await press("relationships")
	check(not panel.visible and not player.movement_locked, "R toggles menu")
	await press("inventory")
	await press("relationships")
	check(hud.inventory_panel.visible and not panel.visible, "R cannot interrupt inventory")
	await press("inventory")
	await approach(player, sofia)
	await press("interact")
	await press("relationships")
	check(hud.is_dialogue_open() and not panel.visible, "R cannot interrupt dialogue")
	for i in range(8):
		if hud.is_choice_open():
			break
		await press("advance_dialogue")
	await press("ui_down")
	await press("ui_accept")
	await close_dialogue(hud)
	check(GameState.affinity_for(&"sofia") == 0, "Decline never changes affinity")
	check(GameState.start_mission(&"cuaderno", &"sofia") and GameState.affinity_for(&"sofia") == 5, "Acceptance grants only five affinity")
	check(not GameState.start_mission(&"cuaderno", &"sofia") and GameState.affinity_for(&"sofia") == 5, "No repeat acceptance affinity")
	check(GameState.collect_item(&"cuaderno", &"cuaderno") and GameState.affinity_for(&"sofia") == 5, "Collection does not grant extra affinity")
	check(GameState.deliver_item(&"cuaderno", &"sofia") and GameState.affinity_for(&"sofia") == 25 and GameState.completed_for(&"sofia") == 1, "Delivery grants twenty affinity")
	check(not GameState.deliver_item(&"cuaderno", &"sofia") and GameState.affinity_for(&"sofia") == 25, "No repeat delivery affinity")
	check(complete(&"credencial", &"valentina") and GameState.affinity_for(&"valentina") == 25 and GameState.affinity_for(&"martin") == 0, "Affinity independent per NPC")
	check(GameState.invest_attribute("intelligence") and GameState.start_mission(&"pendrive", &"martin", &"technical") and GameState.affinity_for(&"martin") == 15, "Technical option adds ten affinity")
	await press("relationships")
	panel.select_index(panel.contact_ids.find(&"martin"))
	check(panel.affinity_label.text == "15 / 100" and panel.bar.value == 15 and panel.next_rank.text.contains("5 puntos"), "UI displays score and next tier")
	await press("relationships")
	check(GameState.collect_item(&"pendrive", &"pendrive") and GameState.deliver_item(&"pendrive", &"martin") and GameState.affinity_for(&"martin") == 35, "Technical completion yields 35")
	check(panel.affinity_label.text == "35 / 100" and panel.rank_label.text == "Conocido" and panel.missions.text.ends_with("1"), "Open or closed panel refreshes after completion")
	var path := "user://relationship_test.json"
	player.position = Vector2(510, 363)
	await frames()
	check(SaveManager.write(campus, path).is_empty(), "Existing save format records source milestones")
	GameState.reset()
	check(GameState.affinity_for(&"martin") == 0 and GameState.contacts.size() == 3, "Reset clears affinity but not static profiles")
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.affinity_for(&"martin") == 35 and GameState.affinity_for(&"sofia") == 25, "Save/load recovers affinity from saved stage and choice")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id in ["evaluacion", "depuracion", "laboratorio"]:
		legacy["missions"].erase(id)
	legacy["version"] = 2
	legacy.erase("decisions")
	legacy["experience"] = 95
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.affinity_for(&"martin") == 25, "Legacy v2 save recovers ordinary affinity")
	GameState.reset()
	check(complete(&"cuaderno", &"sofia") and complete(&"credencial", &"valentina"), "Earn points for negotiation")
	check(GameState.invest_attribute("charisma") and GameState.invest_attribute("charisma") and GameState.start_mission(&"pendrive", &"martin", &"negotiate") and GameState.affinity_for(&"martin") == 0, "Negotiation has no acceptance affinity")
	check(GameState.collect_item(&"pendrive", &"pendrive") and GameState.deliver_item(&"pendrive", &"martin") and GameState.affinity_for(&"martin") == 20, "Negotiation yields twenty affinity on delivery")
	check(GameState.relationship_rank(0) == "Desconocido" and GameState.relationship_rank(19) == "Desconocido" and GameState.relationship_rank(20) == "Conocido" and GameState.relationship_rank(39) == "Conocido", "First tier boundaries")
	check(GameState.relationship_rank(40) == "Amigo" and GameState.relationship_rank(60) == "Amigo cercano" and GameState.relationship_rank(80) == "Confidente" and GameState.relationship_rank(100) == "Confidente", "Higher tier boundaries")
	DirAccess.remove_absolute(path)
	print("RELATIONSHIPS RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
