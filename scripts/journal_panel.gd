extends Control

@onready var items: ItemList = $Panel/Missions
@onready var totals: Label = $Panel/Totals
@onready var count: Label = $Panel/Count
@onready var title: Label = $Panel/Details/Title
@onready var status: Label = $Panel/Details/Status
@onready var giver: Label = $Panel/Details/Giver
@onready var summary: Label = $Panel/Details/Summary
@onready var objective: Label = $Panel/Details/Objective
@onready var rewards: Label = $Panel/Details/Rewards
@onready var track: Button = $Panel/Details/Track
var selected_id: StringName = &""
var mission_ids: Array[StringName] = []

func _ready() -> void:
	items.focus_mode = Control.FOCUS_NONE
	track.focus_mode = Control.FOCUS_NONE
	items.item_selected.connect(select_index)
	track.pressed.connect(track_selected)
	GameState.mission_changed.connect(refresh)
	GameState.progress_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var active := GameState.active_ids()
	var completed := GameState.completed_ids()
	totals.text = "%d XP  ·  %d créditos" % [GameState.experience, GameState.credits]
	count.text = "%d %s  /  %d %s" % [active.size(), "activa" if active.size() == 1 else "activas", completed.size(), "completada" if completed.size() == 1 else "completadas"]
	mission_ids.clear()
	mission_ids.append_array(active)
	mission_ids.append_array(completed)
	items.clear()
	for id in mission_ids:
		var definition: MissionDefinition = GameState.definitions[id]
		var done := GameState.stage_for(id) == GameState.Stage.COMPLETED
		var marker := "✓ " if done else ("▶ " if id == GameState.tracked_id else "• ")
		items.add_item(marker + definition.title)
		items.set_item_custom_fg_color(items.item_count - 1, Color("#a8e2a4") if done else Color("#f1ead9"))
	if not mission_ids.has(selected_id):
		selected_id = GameState.tracked_id if mission_ids.has(GameState.tracked_id) else (mission_ids[0] if not mission_ids.is_empty() else &"")
	if selected_id != &"":
		items.select(mission_ids.find(selected_id))
		items.ensure_current_is_visible()
	_render_details()

func select_index(index: int) -> void:
	if index < 0 or index >= mission_ids.size():
		return
	selected_id = mission_ids[index]
	items.select(index)
	items.ensure_current_is_visible()
	_render_details()

func navigate(direction: int) -> void:
	if mission_ids.is_empty():
		return
	select_index(clampi(mission_ids.find(selected_id) + direction, 0, mission_ids.size() - 1))

func track_selected() -> void:
	GameState.track_mission(selected_id)

func _render_details() -> void:
	if selected_id == &"" or not GameState.definitions.has(selected_id):
		title.text = "Sin misiones registradas"
		status.text = ""
		giver.text = ""
		summary.text = "Habla con los estudiantes marcados con ! para comenzar una misión."
		objective.text = ""
		rewards.text = ""
		track.text = "Seguir misión"
		track.disabled = true
		return
	var definition: MissionDefinition = GameState.definitions[selected_id]
	var stage := GameState.stage_for(selected_id)
	var done := stage == GameState.Stage.COMPLETED
	title.text = definition.title
	status.text = "COMPLETADA" if done else ("ACTIVA · ENTREGA" if stage == GameState.Stage.RETURNING else ("ACTIVA · DESAFÍO" if definition.kind == "quiz" else "ACTIVA · BÚSQUEDA"))
	status.modulate = Color("#a8e2a4") if done else Color("#e4c77b")
	giver.text = "Encargada por: " + definition.giver_name
	summary.text = definition.summary
	if GameState.decisions.get(selected_id, &"accept") != &"accept":
		summary.text += "\nDecisión: " + GameState.decision_text(selected_id)
	objective.text = "Objetivo: " + GameState.objective(selected_id)
	rewards.text = ("Recompensa recibida: " if done else "Recompensa prevista: ") + GameState.reward_text(selected_id)
	track.disabled = done or selected_id == GameState.tracked_id
	track.text = "Misión completada" if done else ("Siguiendo misión" if selected_id == GameState.tracked_id else "Seguir misión")
