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

func interact() -> Array[String]:
	if mission == null:
		return ["¡Hola! Nos vemos en clases."]
	match GameState.stage_for(mission.id):
		GameState.Stage.NOT_STARTED:
			return mission.introduction
		GameState.Stage.SEARCHING:
			return mission.reminder
		GameState.Stage.RETURNING:
			var old_affinity := GameState.affinity_for(npc_id)
			var old_level: int = CharacterProgress.info(GameState.experience)["level"]
			if GameState.deliver_item(mission.id, npc_id):
				var lines: Array[String] = mission.delivery.duplicate()
				var gain := GameState.affinity_for(npc_id) - old_affinity
				if gain > 0:
					lines.append("Afinidad con %s: +%d (R para consultar)." % [display_name, gain])
				lines.append("Recompensa recibida: " + GameState.reward_text(mission.id))
				var new_level: int = CharacterProgress.info(GameState.experience)["level"]
				if new_level > old_level:
					lines.append("¡Subiste al nivel %d! Ganaste %d puntos de atributos. Abre la ficha con C." % [new_level, (new_level - old_level) * CharacterProgress.POINTS_PER_LEVEL])
				return lines
		GameState.Stage.COMPLETED:
			return mission.after_completion
	return ["Nos vemos."]

func pending_choices() -> Array[DialogueChoice]:
	if mission != null and GameState.stage_for(mission.id) == GameState.Stage.NOT_STARTED:
		return mission.choices()
	return []

func choose(choice_id: StringName) -> Array[String]:
	if mission == null or GameState.stage_for(mission.id) != GameState.Stage.NOT_STARTED:
		return ["La misión ya no está disponible para esta decisión."]
	var choice := mission.choice_for(choice_id)
	if choice == null or not choice.available(GameState.character):
		return ["Todavía no cumples el requisito de esa opción."]
	var old_affinity := GameState.affinity_for(npc_id)
	if choice.accepts_mission and not GameState.start_mission(mission.id, npc_id, choice_id):
		return ["No se pudo aceptar la misión."]
	var response: Array[String] = choice.response.duplicate() if not choice.response.is_empty() else ["De acuerdo."]
	var gain := GameState.affinity_for(npc_id) - old_affinity
	if gain > 0:
		response.append("Afinidad con %s: +%d (R para consultar)." % [display_name, gain])
	return response

func _ready() -> void:
	GameState.register_contact(npc_id, display_name, profile_description, profile_location, shirt_color)
	if mission != null:
		GameState.register_mission(mission)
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
	if mission == null:
		return
	var stage := GameState.stage_for(mission.id)
	if stage == GameState.Stage.NOT_STARTED or stage == GameState.Stage.RETURNING:
		draw_circle(Vector2(0, -54), 9, Color("#e0a947") if stage == GameState.Stage.NOT_STARTED else Color("#a8e2a4"))
		draw_string(font, Vector2(-2, -50), "!" if stage == GameState.Stage.NOT_STARTED else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#1e3039"))
