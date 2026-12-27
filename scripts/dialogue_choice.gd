class_name DialogueChoice
extends Resource

@export var id: StringName
@export var label: String
@export var accepts_mission := true
@export_enum("none", "intelligence", "charisma", "energy", "discipline", "creativity") var required_attribute: String = "none"
@export_range(0, 99) var minimum: int = 0
@export_range(0, 10000) var bonus_xp: int = 0
@export_range(0, 10000) var bonus_credits: int = 0
@export_range(-100, 100) var affinity_modifier: int = 0
@export var response: Array[String] = []

func available(character: CharacterProgress) -> bool:
	return required_attribute == "none" or (CharacterProgress.ATTRIBUTE_NAMES.has(required_attribute) and character.value(required_attribute) >= minimum)

func requirement_text() -> String:
	if required_attribute == "none":
		return ""
	return "%s ≥ %d" % [CharacterProgress.ATTRIBUTE_NAMES.get(required_attribute, required_attribute), minimum]
