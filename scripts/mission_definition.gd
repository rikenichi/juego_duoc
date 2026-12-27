class_name MissionDefinition
extends Resource
@export var id: StringName
@export var title: String
@export var giver_id: StringName
@export var giver_name: String
@export var item_id: StringName
@export var item_name: String
@export var search_objective: String
@export var return_objective: String
@export var introduction: Array[String] = []
@export var reminder: Array[String] = []
@export var pickup: Array[String] = []
@export var delivery: Array[String] = []
@export var after_completion: Array[String] = []
@export_multiline var summary: String = ""
@export_range(0, 10000) var reward_xp: int = 0
@export_range(0, 10000) var reward_credits: int = 0
@export_range(0, 100) var affinity_accept: int = 5
@export_range(0, 100) var affinity_complete: int = 20
@export var special_choices: Array[DialogueChoice] = []

func choices() -> Array[DialogueChoice]:
	var accept := DialogueChoice.new()
	accept.id = &"accept"
	accept.label = "Aceptar la misión"
	accept.response = ["¡Gracias! Puedes revisar el objetivo en tu diario."]
	var decline := DialogueChoice.new()
	decline.id = &"decline"
	decline.label = "Ahora no"
	decline.accepts_mission = false
	decline.response = ["No hay problema. Hablamos después."]
	var result: Array[DialogueChoice] = [accept]
	for option in special_choices:
		if option != null:
			result.append(option)
	result.append(decline)
	return result

func choice_for(choice_id: StringName) -> DialogueChoice:
	for option in choices():
		if option.id == choice_id:
			return option
	return null
