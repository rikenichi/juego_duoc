extends Node

var failures := 0
var checks := 0
var path := "user://test_save_%d.json" % Time.get_ticks_usec()
var bad_path := path + ".bad"

func check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", message)
	else:
		failures += 1
		push_error("FAIL: " + message)

func frames() -> void:
	await get_tree().physics_frame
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

func write_raw(content: String, target: String) -> void:
	var file := FileAccess.open(target, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func check_rejected(campus: Node, data: Dictionary, message: String) -> void:
	var before := SaveManager.capture(campus)
	write_raw(JSON.stringify(data), bad_path)
	check(not SaveManager.read_and_apply(campus, bad_path).is_empty() and SaveManager.capture(campus) == before, message)

func _ready() -> void:
	GameState.reset()
	var campus = load("res://scenes/campus.tscn").instantiate()
	add_child(campus)
	campus.save_path = path
	await frames()
	var player = campus.player
	var hud = campus.hud
	var pencil = campus.get_node("PencilA")
	var snack = campus.get_node("Snack")
	check(not FileAccess.file_exists(path), "Isolated test starts without save")
	await press("manual_load")
	check(hud.save_notice.text.contains("No existe"), "F9 missing save gives feedback")
	check(InputMap.action_get_events("manual_save").size() == 2 and InputMap.action_get_events("manual_load").size() == 2, "F5/K and F9/L bindings registered")
	check(GameState.start_mission(&"cuaderno", &"sofia") and GameState.collect_item(&"cuaderno", &"cuaderno", "notebook") and GameState.deliver_item(&"cuaderno", &"sofia"), "Complete notebook before save")
	check(GameState.start_mission(&"pendrive", &"martin") and GameState.collect_item(&"pendrive", &"pendrive", "usb"), "USB mission awaiting delivery")
	check(GameState.start_mission(&"credencial", &"valentina"), "Card mission still searching")
	pencil.interact()
	snack.interact()
	check(not pencil.visible and not snack.visible and GameState.inventory.occupied() == 3, "Supplies and quest item collected")
	player.position = Vector2(225, 365)
	await frames()
	await press("manual_save")
	check(FileAccess.file_exists(path) and hud.save_notice.text == "Partida guardada.", "F5 writes valid JSON and reports success")
	if not FileAccess.file_exists(path):
		get_tree().quit(1)
		return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(saved["version"] == 5 and saved["scene"] == "campus", "Versioned JSON structure")
	check(saved["experience"] == 25 and saved["credits"] == 10, "Saved rewards")
	check(saved["tracked_mission"] == "credencial", "Saved tracked quest")
	check(saved["inventory"].size() == 12 and saved["collected_supplies"].size() == 2, "Saved inventory and persistent world pickups")
	var original_json := FileAccess.get_file_as_string(path)
	await press("journal")
	await press("manual_save")
	await press("manual_load")
	check(hud.journal_panel.visible and hud.save_notice.text.contains("Cierra") and FileAccess.get_file_as_string(path) == original_json, "Save/load blocked while menu open")
	await press("journal")
	GameState.reset()
	player.position = Vector2(500, 365)
	await frames()
	check(pencil.visible and snack.visible and GameState.experience == 0, "Live session changed before quickload")
	await press("manual_load")
	check(hud.save_notice.text == "Partida cargada." and player.position.distance_to(Vector2(225, 365)) < 0.1, "F9 restores exact player position")
	check(GameState.stage_for(&"cuaderno") == GameState.Stage.COMPLETED and GameState.stage_for(&"pendrive") == GameState.Stage.RETURNING and GameState.stage_for(&"credencial") == GameState.Stage.SEARCHING, "All mission stages restored")
	check(GameState.tracked_id == &"credencial" and hud.objective.text.contains("credencial"), "Tracked mission and HUD restored")
	check(GameState.experience == 25 and GameState.credits == 10, "Restored XP and credits")
	check(GameState.inventory.has_quest(&"pendrive", &"pendrive") and GameState.inventory.occupied() == 3, "Quest and ordinary inventory restored")
	check(not pencil.visible and not snack.visible and campus.get_node("PencilB").visible, "Only saved pickups remain hidden")
	check(not campus.get_node("Notebook").visible and not campus.get_node("USB").visible and campus.get_node("Card").visible, "Quest map visibility restored")
	check(not GameState.deliver_item(&"cuaderno", &"sofia") and GameState.experience == 25, "Reload does not permit duplicate reward")
	check(GameState.deliver_item(&"pendrive", &"martin") and GameState.experience == 65 and GameState.credits == 25, "Restored quest can be delivered once")
	check(GameState.invest_attribute("intelligence") and GameState.invest_attribute("charisma"), "Invest two earned points before saving")
	# Corrupt data must never overwrite the live state.
	var before := SaveManager.capture(campus)
	write_raw("{broken", bad_path)
	check(not SaveManager.read_and_apply(campus, bad_path).is_empty() and SaveManager.capture(campus) == before, "Malformed JSON leaves session untouched")
	var bad: Dictionary = saved.duplicate(true)
	bad["version"] = 999
	check_rejected(campus, bad, "Unsupported format rejected")
	bad = saved.duplicate(true)
	bad["position"] = [457, 200]
	check_rejected(campus, bad, "Position inside wall rejected")
	bad = saved.duplicate(true)
	bad["missions"]["cuaderno"] = 8
	check_rejected(campus, bad, "Invalid quest stage rejected")
	bad = saved.duplicate(true)
	bad["experience"] = 999
	check_rejected(campus, bad, "Invalid reward totals rejected")
	bad = saved.duplicate(true)
	bad["attributes"]["intelligence"] = 4
	check_rejected(campus, bad, "Unfunded attribute points rejected")
	bad = saved.duplicate(true)
	bad["attributes"].erase("energy")
	check_rejected(campus, bad, "Missing attribute rejected")
	bad = saved.duplicate(true)
	bad["tracked_mission"] = "unknown"
	check_rejected(campus, bad, "Unknown tracked quest rejected")
	bad = saved.duplicate(true)
	for i in range(bad["inventory"].size()):
		if bad["inventory"][i].get("mission_id", "") == "pendrive":
			bad["inventory"][i] = {}
	check_rejected(campus, bad, "Missing required quest item rejected")
	bad = saved.duplicate(true)
	bad["inventory"][0]["quantity"] = 99
	check_rejected(campus, bad, "Invalid stack rejected")
	bad = saved.duplicate(true)
	bad["collected_supplies"].append("unknown")
	check_rejected(campus, bad, "Unknown map pickup rejected")
	check(FileAccess.get_file_as_string(path) == original_json, "Rejected loads never alter valid save")
	var safe_position: Vector2 = player.position
	player.position = Vector2(457, 200)
	check(not SaveManager.write(campus, path).is_empty() and FileAccess.get_file_as_string(path) == original_json, "Invalid live snapshot cannot overwrite valid save")
	player.position = safe_position
	check(SaveManager.write(campus, "user://nonexistent_save_dir/game.json") != "", "Failed path gives error")
	# Overwrite existing slot, then recreate the campus as a new play session.
	player.position = Vector2(510, 363)
	await frames()
	await press("manual_save")
	check(hud.save_notice.text == "Partida guardada." and FileAccess.get_file_as_string(path) != original_json, "Manual save safely replaces existing slot")
	campus.queue_free()
	await get_tree().process_frame
	GameState.reset()
	var fresh = load("res://scenes/campus.tscn").instantiate()
	add_child(fresh)
	fresh.save_path = path
	await frames()
	check(SaveManager.read_and_apply(fresh, path).is_empty(), "Saved JSON loads into newly instantiated scene")
	check(fresh.player.position.distance_to(Vector2(510, 363)) < 0.1 and GameState.experience == 65 and GameState.credits == 25, "New session restores overwritten save")
	check(not fresh.get_node("PencilA").visible and not fresh.get_node("Snack").visible and GameState.inventory.occupied() == 2, "New scene restores ordinary inventory and pickups")
	check(GameState.character.value("intelligence") == 6 and GameState.character.value("charisma") == 6 and GameState.character.available(65) == 1, "Saved allocation and remaining point restored")
	var old_save: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for id in ["evaluacion", "depuracion", "laboratorio"]:
		old_save["missions"].erase(id)
	old_save["version"] = 2
	old_save.erase("decisions")
	write_raw(JSON.stringify(old_save), bad_path)
	check(SaveManager.read_and_apply(fresh, bad_path).is_empty(), "Version 2 save loads without decisions")
	check(GameState.decisions.get(&"cuaderno") == &"accept" and GameState.character.value("intelligence") == 6, "Version 2 migrates to standard approach and retains attributes")
	old_save["version"] = 1
	old_save.erase("attributes")
	write_raw(JSON.stringify(old_save), bad_path)
	check(SaveManager.read_and_apply(fresh, bad_path).is_empty(), "Version 1 save loads without attributes")
	check(GameState.experience == 65 and GameState.character.value("intelligence") == 5 and GameState.character.available(65) == 3, "Migration keeps XP and grants all earned points unspent")
	check(SaveManager.write(fresh, bad_path).is_empty() and JSON.parse_string(FileAccess.get_file_as_string(bad_path))["version"] == 5, "Migrated save writes version 5")
	bad = JSON.parse_string(FileAccess.get_file_as_string(path))
	bad["attributes"]["intelligence"] = 2
	bad["attributes"]["charisma"] = 2
	check_rejected(fresh, bad, "Combined overspending rejected")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(bad_path)
	print("SAVE RESULT: %d/%d passed" % [checks - failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
