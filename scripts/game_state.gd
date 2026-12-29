extends Node

signal mission_changed
signal progress_changed
signal inventory_changed
signal session_reset
var inventory := InventoryModel.new()
var character := CharacterProgress.new()
var experience: int = 0
var credits: int = 0
var energy: int = 100
var purchases: Dictionary = {}
var sales: Dictionary = {}
const QUIZ_ENERGY_COST := 20
enum Stage { NOT_STARTED, SEARCHING, RETURNING, COMPLETED }
var definitions: Dictionary = {}
var stages: Dictionary = {}
var decisions: Dictionary = {}
# Static NPC profiles; affinity is derived from saved mission milestones.
var contacts: Dictionary = {}
var tracked_id: StringName = &""

func register_mission(definition: MissionDefinition) -> bool:
	if definition == null or definition.id == &"" or definition.giver_id == &"" or (definition.kind == "search" and definition.item_id == &""):
		push_error("Invalid mission definition")
		return false
	if definition.kind == "quiz" and (definition.answers.size() != 3 or definition.question.is_empty() or definition.correct_answer < 0 or definition.correct_answer >= definition.answers.size() or definition.prerequisite_id == &"" or not definitions.has(definition.prerequisite_id) or definitions[definition.prerequisite_id].giver_id != definition.giver_id):
		push_error("Invalid academic challenge")
		return false
	var option_ids := {}
	for option in definition.choices():
		if option.id == &"" or option_ids.has(option.id) or (option.required_attribute != "none" and not CharacterProgress.ATTRIBUTE_NAMES.has(option.required_attribute)):
			push_error("Invalid dialogue option in mission: " + str(definition.id))
			return false
		option_ids[option.id] = true
	if definitions.has(definition.id):
		if definitions[definition.id] != definition:
			push_error("Duplicate mission ID: " + str(definition.id))
			return false
		return true
	definitions[definition.id] = definition
	stages[definition.id] = Stage.NOT_STARTED
	return true

func register_contact(id: StringName, name_text: String, profile: String, location: String, color: Color) -> void:
	if id == &"":
		return
	contacts[id] = {"name": name_text, "profile": profile, "location": location, "color": color}

func affinity_for(npc_id: StringName) -> int:
	var total := 0
	for id in definitions:
		var definition: MissionDefinition = definitions[id]
		if definition.giver_id != npc_id or stage_for(id) == Stage.NOT_STARTED:
			continue
		total += affinity_contribution(definition, stage_for(id), decisions.get(id, &"accept"))
	return clampi(total, 0, 100)

static func affinity_contribution(definition: MissionDefinition, stage: int, choice_id: StringName) -> int:
	if stage == Stage.NOT_STARTED:
		return 0
	var choice := definition.choice_for(choice_id)
	return maxi(0, definition.affinity_accept + (choice.affinity_modifier if choice != null else 0)) + (definition.affinity_complete if stage == Stage.COMPLETED else 0)

func can_start_mission(id: StringName) -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.NOT_STARTED:
		return false
	var definition: MissionDefinition = definitions[id]
	if definition.prerequisite_id == &"":
		return definition.required_affinity == 0
	var previous: MissionDefinition = definitions.get(definition.prerequisite_id)
	return previous != null and stage_for(previous.id) == Stage.COMPLETED and affinity_contribution(previous, Stage.COMPLETED, decisions.get(previous.id, &"accept")) >= definition.required_affinity

static func relationship_rank(affinity: int) -> String:
	if affinity >= 80:
		return "Confidente"
	if affinity >= 60:
		return "Amigo cercano"
	if affinity >= 40:
		return "Amigo"
	if affinity >= 20:
		return "Conocido"
	return "Desconocido"

func completed_for(npc_id: StringName) -> int:
	var total := 0
	for id in definitions:
		if definitions[id].giver_id == npc_id and stage_for(id) == Stage.COMPLETED:
			total += 1
	return total

func stage_for(id: StringName) -> Stage:
	return stages.get(id, Stage.NOT_STARTED)

func start_mission(id: StringName, giver_id: StringName, choice_id: StringName = &"accept") -> bool:
	if not can_start_mission(id):
		return false
	if definitions[id].giver_id != giver_id:
		return false
	var choice: DialogueChoice = definitions[id].choice_for(choice_id)
	if choice == null or not choice.accepts_mission or not choice.available(character):
		return false
	decisions[id] = choice_id
	return _transition(id, Stage.SEARCHING)

func collect_item(id: StringName, item_id: StringName, icon: String = "notebook") -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.SEARCHING:
		return false
	if definitions[id].kind != "search" or definitions[id].item_id != item_id:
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
	if definitions[id].kind != "search" or definitions[id].giver_id != giver_id:
		return false
	var definition: MissionDefinition = definitions[id]
	if not inventory.take_quest(id, definition.item_id):
		return false
	_finish_mission(id)
	inventory_changed.emit()
	return true

func max_energy() -> int:
	return 50 + 10 * character.value("energy")

func owned_normal(id: String) -> int:
	var count := 0
	for slot in inventory.snapshot():
		if not slot.is_empty() and slot["mission_id"] == &"" and str(slot["id"]) == id:
			count += int(slot["quantity"])
	return count

func buy_product(id: String) -> String:
	if not CafeCatalog.PRODUCTS.has(id):
		return "Producto desconocido."
	var product: Dictionary = CafeCatalog.PRODUCTS[id]
	var price: int = product["price"]
	if price <= 0:
		return "Este producto no está a la venta."
	if credits < price:
		return "Créditos insuficientes."
	if not inventory.add_normal(StringName(id), product["name"], product["description"], product["icon"]):
		return "Inventario lleno."
	credits -= price
	purchases[id] = int(purchases.get(id, 0)) + 1
	inventory_changed.emit()
	progress_changed.emit()
	return ""

func sell_product(id: String) -> String:
	if not CafeCatalog.PRODUCTS.has(id):
		return "Producto no comercializable."
	var slots := inventory.snapshot()
	for i in range(slots.size()):
		var slot: Dictionary = slots[i]
		if not slot.is_empty() and slot["mission_id"] == &"" and str(slot["id"]) == id:
			if inventory.discard_normal(i):
				credits += int(CafeCatalog.PRODUCTS[id]["sell"])
				sales[id] = int(sales.get(id, 0)) + 1
				inventory_changed.emit()
				progress_changed.emit()
				return ""
	return "No tienes este objeto para vender."

func consume_supply(index: int) -> String:
	var slots := inventory.snapshot()
	if index < 0 or index >= slots.size() or slots[index].is_empty():
		return "Selecciona un consumible."
	var slot: Dictionary = slots[index]
	var id := str(slot["id"])
	if slot["mission_id"] != &"" or not CafeCatalog.PRODUCTS.has(id) or int(CafeCatalog.PRODUCTS[id]["energy"]) <= 0:
		return "Este objeto no es consumible."
	if energy >= max_energy():
		return "Ya tienes la energía al máximo."
	if not inventory.discard_normal(index):
		return "No puedes utilizar este objeto."
	energy = mini(max_energy(), energy + int(CafeCatalog.PRODUCTS[id]["energy"]))
	inventory_changed.emit()
	progress_changed.emit()
	return ""

func answer_quiz(id: StringName, giver_id: StringName, answer: int) -> bool:
	if not definitions.has(id) or stage_for(id) != Stage.SEARCHING:
		return false
	var definition: MissionDefinition = definitions[id]
	if definition.kind != "quiz" or definition.giver_id != giver_id or answer != definition.correct_answer or energy < QUIZ_ENERGY_COST:
		return false
	energy -= QUIZ_ENERGY_COST
	_finish_mission(id)
	return true

func _finish_mission(id: StringName) -> void:
	# Grant exactly once, before notifying observers of the completed state.
	var rewards := reward_for(id)
	experience += rewards.x
	credits += rewards.y
	_transition(id, Stage.COMPLETED)
	progress_changed.emit()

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

func reward_for(id: StringName) -> Vector2i:
	if not definitions.has(id):
		return Vector2i.ZERO
	return reward_for_choice(definitions[id], decisions.get(id, &"accept"))

static func reward_for_choice(definition: MissionDefinition, choice_id: StringName) -> Vector2i:
	var option := definition.choice_for(choice_id)
	return Vector2i(maxi(0, definition.reward_xp) + (maxi(0, option.bonus_xp) if option != null else 0), maxi(0, definition.reward_credits) + (maxi(0, option.bonus_credits) if option != null else 0))

func reward_text(id: StringName) -> String:
	var rewards := reward_for(id)
	return "+%d XP  ·  +%d créditos" % [rewards.x, rewards.y]

func decision_text(id: StringName) -> String:
	if not decisions.has(id) or not definitions.has(id):
		return ""
	var choice: DialogueChoice = definitions[id].choice_for(decisions[id])
	return choice.label if choice != null else ""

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
	if id == "energy":
		energy = mini(max_energy(), energy + 10)
	progress_changed.emit()
	return true

func reset() -> void:
	for id in stages:
		stages[id] = Stage.NOT_STARTED
	tracked_id = &""
	decisions.clear()
	inventory.clear()
	experience = 0
	credits = 0
	character.reset()
	energy = max_energy()
	purchases.clear()
	sales.clear()
	mission_changed.emit()
	inventory_changed.emit()
	progress_changed.emit()
	session_reset.emit()

# SaveManager validates the complete snapshot before applying it.
func restore_validated(data: Dictionary) -> void:
	for id in definitions:
		stages[id] = int(data["missions"][str(id)])
	decisions.clear()
	for id in data["decisions"]:
		decisions[StringName(id)] = StringName(data["decisions"][id])
	tracked_id = StringName(data["tracked_mission"])
	experience = int(data["experience"])
	credits = int(data["credits"])
	inventory.restore_validated(data["inventory"])
	character.restore_validated(data["attributes"])
	energy = int(data.get("energy", max_energy()))
	purchases = data.get("purchases", {}).duplicate(true)
	sales = data.get("sales", {}).duplicate(true)
	mission_changed.emit()
	inventory_changed.emit()
	progress_changed.emit()
