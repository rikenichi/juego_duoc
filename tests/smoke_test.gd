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
		await press("advance_dialogue")

func approach(player, target: Node2D) -> void:
	player.position = target.position + Vector2(0, 30)
	await frames()

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var player = campus.player
	var hud = campus.hud
	var sofia = campus.get_node("Sofia")
	var martin = campus.get_node("Martin")
	var valentina = campus.get_node("Valentina")
	var notebook = campus.get_node("Notebook")
	var usb = campus.get_node("USB")
	var card = campus.get_node("Card")
	var inv = hud.inventory_panel
	check(GameState.inventory.occupied() == 0 and inv.buttons.size() == 12, "Empty inventory has twelve slots")
	await press("inventory")
	check(inv.visible and player.movement_locked, "I opens inventory and locks movement")
	var before: Vector2 = player.position
	Input.action_press("move_right")
	await frames(12)
	Input.action_release("move_right")
	check(player.position.distance_to(before) < 0.1, "Inventory prevents movement")
	await press("ui_right")
	check(inv.selected == 1, "Arrow selects next slot")
	await press("ui_cancel")
	check(not inv.visible and not player.movement_locked, "Esc closes inventory and unlocks movement")
	await approach(player, campus.get_node("PencilA"))
	await press("interact")
	await close_dialogue(hud)
	check(GameState.inventory.occupied() == 1 and not campus.get_node("PencilA").visible, "Common world pickup enters inventory")
	await approach(player, campus.get_node("PencilB"))
	await press("interact")
	await close_dialogue(hud)
	check(GameState.inventory.snapshot()[0]["quantity"] == 2 and GameState.inventory.occupied() == 1, "Identical normal items stack")
	await press("inventory")
	inv.select_slot(0)
	check(not inv.discard.disabled and inv.item_title.text.contains("Lápiz"), "Normal item details and discard enabled")
	inv.discard_selected()
	check(GameState.inventory.snapshot()[0]["quantity"] == 1, "Discard one normal item")
	inv.discard_selected()
	check(GameState.inventory.occupied() == 0 and inv.discard.disabled, "Discard last item frees slot")
	await press("inventory")
	check(not inv.visible and not player.movement_locked, "I toggles inventory closed")
	check(GameState.add_supply(&"test", "Test", "Test", "pencil", 108), "Normal items can fill all 12 slots")
	check(GameState.inventory.occupied() == 12, "Full inventory respects slot cap")
	check(not GameState.add_supply(&"test", "Test", "Test", "pencil", 1), "Overflow rejected without mutation")
	check(GameState.inventory.snapshot()[11]["quantity"] == 9, "Stack limit respected")
	check(GameState.start_mission(&"cuaderno", &"sofia"), "Quest can begin with full inventory")
	await approach(player, notebook)
	await press("interact")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.SEARCHING and notebook.visible, "Full inventory blocks pickup without losing quest object")
	await close_dialogue(hud)
	for i in range(9):
		GameState.discard_supply(0)
	check(GameState.inventory.occupied() == 11, "Discarding full stack frees one slot")
	await press("interact")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.RETURNING and not notebook.visible and GameState.inventory.occupied() == 12, "Previously blocked quest can be picked up after freeing a slot")
	await close_dialogue(hud)
	GameState.reset()
	check(GameState.inventory.occupied() == 0 and campus.get_node("PencilA").visible, "Reset clears inventory and restores supply")
	player.position = Vector2(216, 440)
	await frames()
	check(GameState.definitions.size() == 3, "Three resource-based quests registered")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.NOT_STARTED, "Initial mission state")
	check(not notebook.visible and not usb.visible and not card.visible, "Items hidden until their own quests start")
	check(not GameState.deliver_item(&"cuaderno", &"sofia") and not GameState.collect_item(&"cuaderno", &"cuaderno"), "Invalid initial transitions rejected")
	check(not GameState.start_mission(&"missing", &"sofia"), "Unknown quest rejected")
	check(not GameState.start_mission(&"cuaderno", &"martin"), "Wrong NPC cannot start quest")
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
	await approach(player, sofia)
	check(campus.nearby == sofia, "NPC proximity detected")
	await press("interact")
	check(hud.is_dialogue_open(), "E opens NPC dialogue")
	await press("inventory")
	check(not inv.visible and hud.is_dialogue_open(), "Inventory does not interrupt dialogue")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.SEARCHING, "Notebook quest accepted")
	check(notebook.visible and not usb.visible and not card.visible, "Only notebook appears")
	start = player.position
	Input.action_press("move_down")
	await frames(12)
	Input.action_release("move_down")
	check(player.position.distance_to(start) < 0.1, "Movement blocked during dialogue")
	await close_dialogue(hud)
	check(not hud.is_dialogue_open() and not player.movement_locked, "Dialogue advances and unlocks player")
	check(hud.objective.text.contains("Encuentra"), "Search objective displayed")

	await approach(player, martin)
	await press("interact")
	await close_dialogue(hud)
	check(GameState.stage_for(&"pendrive") == GameState.Stage.SEARCHING and usb.visible, "Martín quest accepted")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.SEARCHING and notebook.visible, "Notebook quest remains active")
	await approach(player, valentina)
	await press("interact")
	await close_dialogue(hud)
	check(GameState.stage_for(&"credencial") == GameState.Stage.SEARCHING and card.visible, "Valentina quest accepted")
	check(GameState.active_ids().size() == 3 and hud.mission_title.text.contains("3 activas"), "Three simultaneous quests displayed")
	check(GameState.tracked_id == &"credencial", "Newly accepted quest tracked")
	await press("cycle_mission")
	check(GameState.tracked_id == &"cuaderno" and hud.objective.text.contains("cuaderno"), "Tab cycles to notebook")
	await press("cycle_mission")
	check(GameState.tracked_id == &"pendrive" and hud.objective.text.contains("pendrive"), "Tab cycles to USB")
	await press("cycle_mission")
	check(GameState.tracked_id == &"credencial", "Tab cycles back")
	check(not GameState.collect_item(&"cuaderno", &"pendrive"), "Wrong quest item rejected")
	check(not GameState.deliver_item(&"pendrive", &"martin"), "Cannot deliver before pickup")

	await approach(player, notebook)
	await press("interact")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.RETURNING, "Notebook collected")
	check(not notebook.visible and usb.visible and card.visible, "Only collected item disappears")
	check(hud.objective.text.contains("Vuelve"), "Return objective displayed")
	check(GameState.inventory.has_quest(&"cuaderno", &"cuaderno"), "Notebook is carried in protected inventory")
	check(not GameState.discard_supply(0), "Quest item cannot be discarded")
	check(not GameState.collect_item(&"cuaderno", &"cuaderno"), "Duplicate pickup rejected")
	check(not GameState.deliver_item(&"cuaderno", &"valentina"), "Wrong NPC cannot complete quest")
	await close_dialogue(hud)

	await press("inventory")
	inv.select_slot(0)
	check(inv.discard.disabled and inv.item_title.text.contains("Objeto de misión"), "Quest item protection visible in inventory")
	await press("interact")
	check(inv.visible and not hud.is_dialogue_open(), "E cannot interact while inventory open")
	await press("inventory")
	await approach(player, usb)
	await press("interact")
	await close_dialogue(hud)
	check(GameState.stage_for(&"pendrive") == GameState.Stage.RETURNING and not usb.visible, "USB collected separately")
	await approach(player, card)
	await press("interact")
	await close_dialogue(hud)
	check(GameState.stage_for(&"credencial") == GameState.Stage.RETURNING and not card.visible, "Card collected separately")

	check(GameState.inventory.occupied() == 3, "All three quest objects can be carried simultaneously")
	await approach(player, martin)
	await press("interact")
	check(not GameState.inventory.has_quest(&"pendrive", &"pendrive") and GameState.inventory.occupied() == 2, "Delivering USB removes only USB")
	check(GameState.stage_for(&"pendrive") == GameState.Stage.COMPLETED, "USB delivered to Martín")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.RETURNING and GameState.stage_for(&"credencial") == GameState.Stage.RETURNING, "Other quests remain incomplete")
	await close_dialogue(hud)
	await press("cycle_mission")
	check(GameState.tracked_id == &"cuaderno", "Completed quest excluded from active cycle")
	await approach(player, sofia)
	await press("interact")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.COMPLETED and hud.objective.text == "Misión completada.", "Notebook delivered and completion displayed")
	await close_dialogue(hud)
	await press("interact")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.COMPLETED, "Repeated interaction does not reset mission")
	await close_dialogue(hud)
	await approach(player, valentina)
	await press("interact")
	await close_dialogue(hud)
	check(GameState.stage_for(&"credencial") == GameState.Stage.COMPLETED, "Card delivered")
	check(GameState.completed_count() == 3 and GameState.active_ids().is_empty(), "All three quests completed")
	check(GameState.inventory.occupied() == 0, "Every delivered mission item removed from inventory")
	check(not notebook.visible and not usb.visible and not card.visible, "All delivered items stay hidden")
	await press("cycle_mission")
	check(GameState.tracked_id == &"credencial", "Tab safe with no active quests")
	check(not GameState.deliver_item(&"credencial", &"valentina"), "Duplicate delivery rejected")
	GameState.reset()
	check(GameState.completed_count() == 0 and GameState.tracked_id == &"", "Reset clears all quest progress")
	check(not notebook.visible and not usb.visible and not card.visible, "Reset hides all items")
	print("RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
