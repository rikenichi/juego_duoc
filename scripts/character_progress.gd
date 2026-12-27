class_name CharacterProgress
extends RefCounted

const BASE := 5
const POINTS_PER_LEVEL := 3
const ATTRIBUTE_NAMES := {
	"intelligence": "Inteligencia", "charisma": "Carisma", "energy": "Energía",
	"discipline": "Disciplina", "creativity": "Creatividad"
}
var _allocation: Dictionary = initial_allocation()

static func initial_allocation() -> Dictionary:
	var result := {}
	for id in ATTRIBUTE_NAMES:
		result[id] = 0
	return result

static func info(experience: int) -> Dictionary:
	var remaining := maxi(0, experience)
	var level := 1
	while remaining >= 50 * level:
		remaining -= 50 * level
		level += 1
	return {"level": level, "current": remaining, "target": 50 * level}

static func earned_points(experience: int) -> int:
	return (int(info(experience)["level"]) - 1) * POINTS_PER_LEVEL

func available(experience: int) -> int:
	var spent := 0
	for id in _allocation:
		spent += int(_allocation[id])
	return earned_points(experience) - spent

func value(id: String) -> int:
	return BASE + int(_allocation.get(id, 0))

func invest(id: String, experience: int) -> bool:
	if not _allocation.has(id) or available(experience) <= 0:
		return false
	_allocation[id] += 1
	return true

func snapshot() -> Dictionary:
	return _allocation.duplicate(true)

func reset() -> void:
	_allocation = initial_allocation()

func restore_validated(data: Dictionary) -> void:
	_allocation = initial_allocation()
	for id in _allocation:
		_allocation[id] = int(data[id])
