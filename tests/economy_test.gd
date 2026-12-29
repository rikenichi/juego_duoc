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

func complete_search(id: StringName, npc: StringName) -> bool:
	return GameState.start_mission(id, npc) and GameState.collect_item(id, id) and GameState.deliver_item(id, npc)

func find_slot(id: String) -> int:
	var slots := GameState.inventory.snapshot()
	for i in range(slots.size()):
		if str(slots[i].get("id", "")) == id and slots[i].get("mission_id", &"") == &"":
			return i
	return -1

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	await frames()
	var hud = campus.hud
	var shop = hud.cafe_panel
	var player = campus.player
	var path := "user://economy_test_%d.json" % Time.get_ticks_usec()
	check(GameState.energy == 100 and GameState.max_energy() == 100 and GameState.credits == 0, "Initial economy and energy")
	player.position = Vector2(220, 530)
	await frames()
	check(campus.nearby == campus.get_node("Cafe"), "Cafeteria accessible on map")
	await press("interact")
	check(shop.visible and player.movement_locked and shop.ids.size() == 5 and shop.balance.text.contains("0 créditos"), "E opens cafeteria with five purchasable products")
	await press("ui_accept")
	check(shop.message.text.contains("insuficientes") and GameState.inventory.occupied() == 0 and GameState.credits == 0, "Insufficient funds fail without mutation")
	await press("inventory")
	await press("journal")
	await press("character")
	await press("relationships")
	check(shop.visible and not hud.inventory_panel.visible and not hud.journal_panel.visible and not hud.character_panel.visible and not hud.relationships_panel.visible, "Shop excludes other menus")
	await press("manual_save")
	check(hud.save_notice.text.contains("cafetería"), "Save blocked in shop")
	await press("ui_cancel")
	check(not shop.visible and not player.movement_locked, "Escape closes shop")
	check(complete_search(&"pendrive", &"martin") and GameState.credits == 15, "Mission provides credits")
	await press("interact")
	check(shop.visible and shop.balance.text.contains("15 créditos"), "Updated shop balance")
	await press("ui_accept")
	check(GameState.credits == 10 and GameState.owned_normal("cafe") == 1 and GameState.purchases.get("cafe") == 1, "Buy by keyboard, accounting and inventory")
	await press("ui_down")
	await press("ui_accept")
	check(GameState.credits == 2 and GameState.owned_normal("sandwich") == 1, "Buy second product")
	await press("ui_right")
	check(shop.selling and shop.ids.size() == 2, "Sell tab lists only owned market items")
	shop.select_index(shop.ids.find("cafe"))
	await press("ui_accept")
	check(GameState.credits == 4 and GameState.owned_normal("cafe") == 0 and GameState.sales.get("cafe") == 1, "Sell cafe at reduced price")
	check(not GameState.sell_product("cafe").is_empty() and GameState.credits == 4, "Cannot resell missing product")
	await press("ui_left")
	shop.select_index(shop.ids.find("jugo"))
	shop.action.pressed.emit()
	check(GameState.credits == 0 and GameState.owned_normal("jugo") == 1, "Buy juice via button")
	await press("ui_cancel")
	check(GameState.start_mission(&"cuaderno", &"sofia") and GameState.collect_item(&"cuaderno", &"cuaderno"), "Protected item in inventory")
	check(not GameState.sell_product("cuaderno").is_empty() and GameState.inventory.has_quest(&"cuaderno", &"cuaderno"), "Quest object cannot be sold")
	check(not GameState.consume_supply(find_slot("sandwich")).is_empty() and GameState.owned_normal("sandwich") == 1, "Full energy does not waste food")
	check(GameState.start_mission(&"depuracion", &"martin") and not GameState.answer_quiz(&"depuracion", &"martin", 0) and GameState.energy == 100, "Wrong answer consumes no energy")
	check(GameState.answer_quiz(&"depuracion", &"martin", 2) and GameState.energy == 80 and GameState.credits == 20, "Correct academic activity costs twenty energy")
	await press("inventory")
	hud.inventory_panel.select_slot(find_slot("sandwich"))
	check(not hud.inventory_panel.consume.disabled and hud.inventory_panel.energy_label.text.contains("80/100"), "Inventory offers consumable and energy")
	await press("ui_accept")
	check(GameState.energy == 100 and GameState.owned_normal("sandwich") == 0, "Consume clamps energy and removes exactly one")
	await press("inventory")
	check(GameState.deliver_item(&"cuaderno", &"sofia") and GameState.invest_attribute("energy") and GameState.max_energy() == 110 and GameState.energy == 110, "Investing Energy increases maximum by ten")
	check(GameState.start_mission(&"evaluacion", &"sofia") and GameState.answer_quiz(&"evaluacion", &"sofia", 1) and GameState.energy == 90, "Second quiz drains energy")
	campus.get_node("Snack").interact()
	check(GameState.consume_supply(find_slot("snack")).is_empty() and GameState.energy == 110 and GameState.owned_normal("snack") == 0, "Map snack restores energy")
	campus.get_node("PencilA").interact()
	check(GameState.sell_product("lapiz").is_empty() and GameState.sales.get("lapiz") == 1, "Sell collected pencil once")
	check(not GameState.sell_product("lapiz").is_empty(), "No duplicate map supply sale")
	check(GameState.buy_product("cuaderno_estudio").is_empty() and GameState.owned_normal("cuaderno_estudio") == 1 and not GameState.consume_supply(find_slot("cuaderno_estudio")).is_empty(), "Study notebook is ordinary, distinct and non-consumable")
	check(GameState.start_mission(&"credencial", &"valentina") and GameState.collect_item(&"credencial", &"credencial") and GameState.deliver_item(&"credencial", &"valentina") and GameState.start_mission(&"laboratorio", &"valentina"), "Third challenge available")
	# Verify low energy rejection without changing wallet or stage.
	var old_energy := GameState.energy
	GameState.energy = 19
	check(not GameState.answer_quiz(&"laboratorio", &"valentina", 0) and GameState.stage_for(&"laboratorio") == GameState.Stage.SEARCHING, "Insufficient energy blocks completion")
	GameState.energy = old_energy
	check(GameState.answer_quiz(&"laboratorio", &"valentina", 0) and GameState.energy == 90, "Third completion drains energy")
	player.position = Vector2(510, 363)
	await frames()
	var saved_credits := GameState.credits
	var snapshot := SaveManager.capture(campus)
	check(SaveManager.write(campus, path).is_empty(), "Save economy, remaining consumable and energy")
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.energy == 90 and GameState.max_energy() == 110 and GameState.credits == saved_credits and GameState.owned_normal("jugo") == 1 and GameState.sales.get("lapiz") == 1, "Restore balances, ledger, energy and inventory")
	var bad := snapshot.duplicate(true)
	bad["credits"] += 1
	check(not SaveManager.validate(campus, bad).is_empty(), "Reject forged credits")
	bad = snapshot.duplicate(true)
	bad["energy"] = 111
	check(not SaveManager.validate(campus, bad).is_empty(), "Reject energy above maximum")
	bad = snapshot.duplicate(true)
	bad["sales"]["lapiz"] = 3
	bad["credits"] += 2
	check(not SaveManager.validate(campus, bad).is_empty(), "Reject sale without acquisition")
	bad = snapshot.duplicate(true)
	bad["purchases"]["snack"] = 1
	check(not SaveManager.validate(campus, bad).is_empty(), "Reject purchases of map-only goods")
	# Real v4 shape: legacy session had no purchases; full current energy on migration.
	GameState.reset()
	check(complete_search(&"pendrive", &"martin"), "Legacy session created")
	var legacy := SaveManager.capture(campus)
	legacy["version"] = 4
	for key in ["energy", "purchases", "sales"]:
		legacy.erase(key)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	GameState.reset()
	check(SaveManager.read_and_apply(campus, path).is_empty() and GameState.credits == 15 and GameState.energy == 100 and GameState.purchases.is_empty(), "Legacy v4 migrates with full energy and empty ledger")
	# Full backpack: failure must not charge. Synthetic items used only for this capacity test.
	check(GameState.add_supply(&"capacity_test", "Test", "Test", "pencil", 108), "Fill backpack for atomicity test")
	check(GameState.buy_product("cafe") == "Inventario lleno." and GameState.credits == 15 and GameState.purchases.is_empty(), "Full inventory does not charge")
	DirAccess.remove_absolute(path)
	print("ECONOMY RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
