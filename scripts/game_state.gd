extends Node

signal mission_changed
signal progress_changed
signal inventory_changed
signal session_reset
var inventory := InventoryModel.new()
var character := CharacterProgress.new()
var experience: int = 0
var credits: int = 0
enum Stage { NOT_STARTED, SEARCHING, RETURNING, COMPLETED }
var definitions: Dictionary = {}
var stages: Dictionary = {}
var tracked_id: StringName = &""

func register_mission(definition: MissionDefinition) -> bool:
	if definition == null or definition.id == &"" or definition.giver_id == &"" or definition.item_id == &"":
		push_error("Invalid mission definition")
		return false
	if definitions.has(definition.id):
		if definitions[definition.id] != definition:
			push_error("Duplicate mission ID: " + str(definition.id))
			return false
		return true
	definitions[definition.id] = definition
	stages[definition.id] = Stage.NOT_STARTED
	return true

func stage_for(id: StringName) -> Stage:
	return stages.get(id, Stage.NOT_STARTED)

func start_mission(id: StringName, giver_id: StringName) -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.NOT_STARTED:
		return false
	if definitions[id].giver_id != giver_id:
		return false
	return _transition(id, Stage.SEARCHING)

func collect_item(id: StringName, item_id: StringName, icon: String = "notebook") -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.SEARCHING:
		return false
	if definitions[id].item_id != item_id:
		return false
	var definition: MissionDefinition = definitions[id]
	if not inventory.add_quest(id, item_id, definition.item_name.capitalize(), "Devuelve este objeto a " + definition.giver_name + ".", icon):
		return false
	_transition(id, Stage.RETURNING)
	inventory_changed.emit()
	return true

func deliver_item(id: StringName, giver_id: StringName) -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.RETURNING:
		return false
	if definitions[id].giver_id != giver_id:
		return false
	var definition: MissionDefinition = definitions[id]
	if not inventory.take_quest(id, definition.item_id):
		return false
	# Grant exactly once, before notifying observers of the completed state.
	experience += maxi(0, definition.reward_xp)
	credits += maxi(0, definition.reward_credits)
	_transition(id, Stage.COMPLETED)
	inventory_changed.emit()
	progress_changed.emit()
	return true

func _transition(id: StringName, stage: Stage) -> bool:
	stages[id] = stage
	tracked_id = id
	mission_changed.emit()
	return true

func active_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in stages:
		if stage_for(id) == Stage.SEARCHING or stage_for(id) == Stage.RETURNING:
			result.append(id)
	return result

func completed_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for id in stages:
		if stage_for(id) == Stage.COMPLETED:
			result.append(id)
	return result

func track_mission(id: StringName) -> bool:
	if not active_ids().has(id):
		return false
	tracked_id = id
	mission_changed.emit()
	return true

func reward_text(id: StringName) -> String:
	if not definitions.has(id):
		return ""
	var definition: MissionDefinition = definitions[id]
	return "+%d XP  ·  +%d créditos" % [maxi(0, definition.reward_xp), maxi(0, definition.reward_credits)]

func completed_count() -> int:
	var count := 0
	for id in stages:
		if stage_for(id) == Stage.COMPLETED:
			count += 1
	return count

func cycle_tracking() -> void:
	var active := active_ids()
	if active.is_empty():
		return
	var index := active.find(tracked_id)
	tracked_id = active[(index + 1) % active.size()]
	mission_changed.emit()

func objective(id: StringName) -> String:
	if not definitions.has(id):
		return "Habla con estudiantes marcados con !."
	var definition: MissionDefinition = definitions[id]
	match stage_for(id):
		Stage.SEARCHING: return definition.search_objective
		Stage.RETURNING: return definition.return_objective
		Stage.COMPLETED: return "Misión completada."
	return "Habla con " + definition.giver_name + "."

func add_supply(id: StringName, title: String, description: String, icon: String, amount: int = 1) -> bool:
	if not inventory.add_normal(id, title, description, icon, amount):
		return false
	inventory_changed.emit()
	return true

func discard_supply(index: int) -> bool:
	if not inventory.discard_normal(index):
		return false
	inventory_changed.emit()
	return true

func invest_attribute(id: String) -> bool:
	if not character.invest(id, experience):
		return false
	progress_changed.emit()
	return true

func reset() -> void:
	for id in stages:
		stages[id] = Stage.NOT_STARTED
	tracked_id = &""
	inventory.clear()
	experience = 0
	credits = 0
	character.reset()
	mission_changed.emit()
	inventory_changed.emit()
	progress_changed.emit()
	session_reset.emit()

# SaveManager validates the complete snapshot before applying it.
func restore_validated(data: Dictionary) -> void:
	for id in definitions:
		stages[id] = int(data["missions"][str(id)])
	tracked_id = StringName(data["tracked_mission"])
	experience = int(data["experience"])
	credits = int(data["credits"])
	inventory.restore_validated(data["inventory"])
	character.restore_validated(data["attributes"])
	mission_changed.emit()
	inventory_changed.emit()
	progress_changed.emit()
