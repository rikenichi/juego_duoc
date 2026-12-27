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
@export_enum("search", "quiz") var kind: String = "search"
@export var prerequisite_id: StringName
@export_range(0, 100) var required_affinity: int = 0
@export_multiline var question: String = ""
@export var answers: Array[String] = []
@export_range(0, 2) var correct_answer: int = 0
@export_multiline var hint: String = ""
@export_range(0, 99) var hint_intelligence: int = 6
@export_multiline var explanation: String = ""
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

func quiz_choices() -> Array[DialogueChoice]:
	var result: Array[DialogueChoice] = []
	for i in range(answers.size()):
		var option := DialogueChoice.new()
		option.id = StringName("answer_%d" % i)
		option.label = answers[i]
		option.accepts_mission = false
		result.append(option)
	if not hint.is_empty():
		var clue := DialogueChoice.new()
		clue.id = &"hint"
		clue.label = "Pedir una pista"
		clue.required_attribute = "intelligence"
		clue.minimum = hint_intelligence
		clue.accepts_mission = false
		result.append(clue)
	var leave := DialogueChoice.new()
	leave.id = &"later"
	leave.label = "Intentar más tarde"
	leave.accepts_mission = false
	result.append(leave)
	return result
