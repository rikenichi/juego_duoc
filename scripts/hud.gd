extends CanvasLayer

signal dialogue_closed
@onready var inventory_panel = $Interface/Inventory
@onready var journal_panel = $Interface/Journal
@onready var mission_title: Label = $Interface/Top/MissionTitle
@onready var objective: Label = $Interface/Top/Objective
@onready var prompt: Label = $Interface/Prompt
@onready var dialogue: Panel = $Interface/Dialogue
@onready var speaker: Label = $Interface/Dialogue/Speaker
@onready var body: Label = $Interface/Dialogue/Body
@onready var progress: Label = $Interface/Dialogue/Progress
var lines: Array = []
var index := 0

func update_mission() -> void:
	var id := GameState.tracked_id
	var stage := GameState.stage_for(id)
	var definition: MissionDefinition = GameState.definitions.get(id)
	var active := GameState.active_ids().size()
	var completed := GameState.completed_count()
	var title := "EXPLORACIÓN" if definition == null else definition.title.to_upper()
	mission_title.text = "%s  ·  %d activas / %d hechas" % [title, active, completed]
	objective.text = GameState.objective(id)
	objective.modulate = Color("#a8e2a4") if stage == GameState.Stage.COMPLETED else Color.WHITE

func set_prompt(text: String) -> void:
	prompt.text = text
	prompt.visible = not text.is_empty() and not is_dialogue_open() and not inventory_panel.visible and not journal_panel.visible

func is_dialogue_open() -> bool:
	return dialogue.visible

func show_dialogue(who: String, messages: Array) -> void:
	if messages.is_empty():
		return
	lines = messages.duplicate()
	index = 0
	speaker.text = who
	dialogue.show()
	prompt.hide()
	_render_line()

func advance() -> void:
	index += 1
	if index >= lines.size():
		close_dialogue()
	else:
		_render_line()

func _render_line() -> void:
	body.text = str(lines[index])
	progress.text = "%d/%d   ·   E / Espacio para continuar" % [index + 1, lines.size()]

func close_dialogue() -> void:
	dialogue.hide()
	dialogue_closed.emit()
