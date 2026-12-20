extends CanvasLayer

signal dialogue_closed
@onready var mission_title: Label = $Interface/Top/MissionTitle
@onready var objective: Label = $Interface/Top/Objective
@onready var prompt: Label = $Interface/Prompt
@onready var dialogue: Panel = $Interface/Dialogue
@onready var speaker: Label = $Interface/Dialogue/Speaker
@onready var body: Label = $Interface/Dialogue/Body
@onready var progress: Label = $Interface/Dialogue/Progress
var lines: Array = []
var index := 0

func update_mission(stage: int, text: String) -> void:
	mission_title.text = "EXPLORACIÓN" if stage == GameState.Stage.NOT_STARTED else "EL CUADERNO PERDIDO"
	objective.text = text
	objective.modulate = Color("#a8e2a4") if stage == GameState.Stage.COMPLETED else Color.WHITE

func set_prompt(text: String) -> void:
	prompt.text = text
	prompt.visible = not text.is_empty() and not is_dialogue_open()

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
