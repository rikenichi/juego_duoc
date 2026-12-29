class_name CampusNPC
extends StaticBody2D

@export var npc_id: StringName
@export var display_name: String = "Estudiante"
@export_multiline var profile_description: String = "Estudiante del campus."
@export var profile_location: String = "Campus"
@export var mission: MissionDefinition
@export var shirt_color: Color = Color("#5e999c")
@export var hair_color: Color = Color("#473735")

func interaction_text() -> String:
	return "E  ·  Hablar con " + display_name

@export var secondary_missions: Array[MissionDefinition] = []
var dialogue_mission: MissionDefinition
var offer_choices := false

func current_mission() -> MissionDefinition:
	if mission == null:
		return null
	if GameState.stage_for(mission.id) != GameState.Stage.COMPLETED:
		return mission
	var last := mission
	for secondary in secondary_missions:
		if secondary == null:
			continue
		var stage := GameState.stage_for(secondary.id)
		if stage == GameState.Stage.COMPLETED:
			last = secondary
		elif stage != GameState.Stage.NOT_STARTED or GameState.can_start_mission(secondary.id):
			return secondary
	return last

func interact() -> Array[String]:
	dialogue_mission = current_mission()
	offer_choices = false
	var active := dialogue_mission
	if active == null:
		return ["¡Hola! Nos vemos en clases."]
	match GameState.stage_for(active.id):
		GameState.Stage.NOT_STARTED:
			offer_choices = GameState.can_start_mission(active.id)
			return active.introduction
		GameState.Stage.SEARCHING:
			if active.kind == "quiz":
				offer_choices = true
				return [active.question]
			return active.reminder
		GameState.Stage.RETURNING:
			var old_affinity := GameState.affinity_for(npc_id)
			var old_level: int = CharacterProgress.info(GameState.experience)["level"]
			if GameState.deliver_item(active.id, npc_id):
				return _completion_lines(active, old_affinity, old_level)
		GameState.Stage.COMPLETED:
			return active.after_completion
	return ["Nos vemos."]

func pending_choices() -> Array[DialogueChoice]:
	if not offer_choices or dialogue_mission == null:
		return []
	var active := dialogue_mission
	if GameState.stage_for(active.id) == GameState.Stage.NOT_STARTED and GameState.can_start_mission(active.id):
		return active.choices()
	if active.kind == "quiz" and GameState.stage_for(active.id) == GameState.Stage.SEARCHING:
		return active.quiz_choices()
	return []

func choose(choice_id: StringName) -> Array[String]:
	var active := dialogue_mission
	offer_choices = false
	if active == null:
		return ["La misión ya no está disponible."]
	if active.kind == "quiz" and GameState.stage_for(active.id) == GameState.Stage.SEARCHING:
		return _choose_quiz(active, choice_id)
	if GameState.stage_for(active.id) != GameState.Stage.NOT_STARTED:
		return ["La misión ya no está disponible para esta decisión."]
	var choice := active.choice_for(choice_id)
	if choice == null or not choice.available(GameState.character):
		return ["Todavía no cumples el requisito de esa opción."]
	var old_affinity := GameState.affinity_for(npc_id)
	if choice.accepts_mission and not GameState.start_mission(active.id, npc_id, choice_id):
		return ["No se pudo aceptar la misión."]
	var response: Array[String] = choice.response.duplicate() if not choice.response.is_empty() else ["De acuerdo."]
	var gain := GameState.affinity_for(npc_id) - old_affinity
	if gain > 0:
		response.append("Afinidad con %s: +%d (R para consultar)." % [display_name, gain])
	# The academic challenge opens immediately after acceptance.
	if choice.accepts_mission and active.kind == "quiz":
		response.append(active.question)
		offer_choices = true
	return response

func _choose_quiz(active: MissionDefinition, choice_id: StringName) -> Array[String]:
	var choice: DialogueChoice = null
	for option in active.quiz_choices():
		if option.id == choice_id:
			choice = option
			break
	if choice == null or not choice.available(GameState.character):
		offer_choices = true
		return ["Esa opción todavía no está disponible.", active.question]
	if choice_id == &"later":
		return ["Está bien. Regresa cuando quieras continuar."]
	if choice_id == &"hint":
		offer_choices = true
		return [active.hint, active.question]
	var answer := int(str(choice_id).trim_prefix("answer_"))
	if answer == active.correct_answer and GameState.energy < GameState.QUIZ_ENERGY_COST:
		return ["Necesitas %d de energía para completar el desafío. Puedes recuperarla con consumibles." % GameState.QUIZ_ENERGY_COST]
	var old_affinity := GameState.affinity_for(npc_id)
	var old_level: int = CharacterProgress.info(GameState.experience)["level"]
	if GameState.answer_quiz(active.id, npc_id, answer):
		return _completion_lines(active, old_affinity, old_level)
	offer_choices = true
	return ["No es la respuesta correcta. Piénsalo e inténtalo de nuevo.", active.question]

func _completion_lines(active: MissionDefinition, old_affinity: int, old_level: int) -> Array[String]:
	var lines: Array[String] = active.delivery.duplicate()
	if active.kind == "quiz":
		lines.append("Actividad completada: -%d energía." % GameState.QUIZ_ENERGY_COST)
		if not active.explanation.is_empty():
			lines.append(active.explanation)
	var gain := GameState.affinity_for(npc_id) - old_affinity
	if gain > 0:
		lines.append("Afinidad con %s: +%d (R para consultar)." % [display_name, gain])
	lines.append("Recompensa recibida: " + GameState.reward_text(active.id))
	var new_level: int = CharacterProgress.info(GameState.experience)["level"]
	if new_level > old_level:
		lines.append("¡Subiste al nivel %d! Ganaste %d puntos de atributos. Abre la ficha con C." % [new_level, (new_level - old_level) * CharacterProgress.POINTS_PER_LEVEL])
	return lines

func _ready() -> void:
	GameState.register_contact(npc_id, display_name, profile_description, profile_location, shirt_color)
	if mission != null:
		GameState.register_mission(mission)
	for secondary in secondary_missions:
		GameState.register_mission(secondary)
	GameState.mission_changed.connect(queue_redraw)

func _draw() -> void:
	draw_circle(Vector2(0, 4), 13, Color("#17283188"))
	draw_rect(Rect2(-8, 0, 7, 10), Color("#354459"))
	draw_rect(Rect2(1, 0, 7, 10), Color("#354459"))
	draw_rect(Rect2(-10, -13, 20, 17), shirt_color)
	draw_rect(Rect2(-10, -28, 20, 17), hair_color)
	draw_rect(Rect2(-6, -24, 12, 13), Color("#dbac91"))
	draw_rect(Rect2(-4, -20, 2, 3), Color("#26333b"))
	draw_rect(Rect2(3, -20, 2, 3), Color("#26333b"))
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2(-width / 2, -38), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#243c42"))
	var active := current_mission()
	if active == null:
		return
	var stage := GameState.stage_for(active.id)
	if stage == GameState.Stage.NOT_STARTED or stage == GameState.Stage.RETURNING or (active.kind == "quiz" and stage == GameState.Stage.SEARCHING):
		draw_circle(Vector2(0, -54), 9, Color("#e0a947") if stage == GameState.Stage.NOT_STARTED else Color("#a8e2a4"))
		draw_string(font, Vector2(-2, -50), "!" if stage == GameState.Stage.NOT_STARTED else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#1e3039"))
