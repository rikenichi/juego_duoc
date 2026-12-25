class_name InventoryModel
extends RefCounted

const CAPACITY := 12
const STACK_LIMIT := 9
var _slots: Array[Dictionary] = []

func _init() -> void:
	clear()

func clear() -> void:
	_slots.clear()
	for i in range(CAPACITY):
		_slots.append({})

func snapshot() -> Array[Dictionary]:
	return _slots.duplicate(true)

func occupied() -> int:
	var count := 0
	for slot in _slots:
		if not slot.is_empty():
			count += 1
	return count

func has_quest(mission_id: StringName, item_id: StringName) -> bool:
	for slot in _slots:
		if slot.get("mission_id", &"") == mission_id and slot.get("id", &"") == item_id and mission_id != &"":
			return true
	return false

func add_quest(mission_id: StringName, item_id: StringName, title: String, description: String, icon: String) -> bool:
	if mission_id == &"" or item_id == &"" or has_quest(mission_id, item_id):
		return false
	for i in range(CAPACITY):
		if _slots[i].is_empty():
			_slots[i] = {"id": item_id, "name": title, "description": description, "icon": icon, "mission_id": mission_id, "quantity": 1}
			return true
	return false

func take_quest(mission_id: StringName, item_id: StringName) -> bool:
	if mission_id == &"":
		return false
	for i in range(CAPACITY):
		if _slots[i].get("mission_id", &"") == mission_id and _slots[i].get("id", &"") == item_id:
			_slots[i] = {}
			return true
	return false

func add_normal(item_id: StringName, title: String, description: String, icon: String, amount: int = 1) -> bool:
	if item_id == &"" or amount <= 0:
		return false
	# Preflight all capacity before changing anything.
	var space := 0
	for slot in _slots:
		if slot.is_empty():
			space += STACK_LIMIT
		elif slot.get("mission_id", &"") == &"" and slot["id"] == item_id:
			space += STACK_LIMIT - int(slot["quantity"])
	if amount > space:
		return false
	var remaining := amount
	for slot in _slots:
		if not slot.is_empty() and slot.get("mission_id", &"") == &"" and slot["id"] == item_id:
			var moved := mini(remaining, STACK_LIMIT - int(slot["quantity"]))
			slot["quantity"] += moved
			remaining -= moved
	for i in range(CAPACITY):
		if remaining == 0:
			break
		if _slots[i].is_empty():
			var moved := mini(remaining, STACK_LIMIT)
			_slots[i] = {"id": item_id, "name": title, "description": description, "icon": icon, "mission_id": &"", "quantity": moved}
			remaining -= moved
	return true

func discard_normal(index: int) -> bool:
	if index < 0 or index >= CAPACITY:
		return false
	var slot := _slots[index]
	if slot.is_empty() or slot["mission_id"] != &"":
		return false
	slot["quantity"] -= 1
	if slot["quantity"] == 0:
		_slots[index] = {}
	return true

# Only called after SaveManager validates every entry and quest relationship.
func restore_validated(slots: Array) -> void:
	_slots.clear()
	for raw in slots:
		if raw.is_empty():
			_slots.append({})
		else:
			var item: Dictionary = raw.duplicate(true)
			item["id"] = StringName(item["id"])
			item["mission_id"] = StringName(item["mission_id"])
			item["quantity"] = int(item["quantity"])
			_slots.append(item)
