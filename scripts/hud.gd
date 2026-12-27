extends CanvasLayer

signal dialogue_closed
@onready var inventory_panel = $Interface/Inventory
@onready var journal_panel = $Interface/Journal
@onready var character_panel = $Interface/Character
@onready var mission_title: Label = $Interface/Top/MissionTitle
@onready var objective: Label = $Interface/Top/Objective
@onready var prompt: Label = $Interface/Prompt
@onready var dialogue: Panel = $Interface/Dialogue
@onready var speaker: Label = $Interface/Dialogue/Speaker
@onready var body: Label = $Interface/Dialogue/Body
@onready var progress: Label = $Interface/Dialogue/Progress
var lines: Array = []
var index := 0
@onready var save_notice: Label = $Interface/SaveNotice
var notice_seconds := 0.0

func show_save_notice(message: String, success: bool) -> void:
	save_notice.text = message
	save_notice.modulate = Color.WHITE
	save_notice.add_theme_color_override("font_color", Color("#a8e2a4") if success else Color("#f1ba89"))
	save_notice.show()
	notice_seconds = 3.5

func _process(delta: float) -> void:
	if notice_seconds > 0:
		notice_seconds -= delta
		if notice_seconds <= 0:
			save_notice.hide()

func update_progress() -> void:
	var level: int = CharacterProgress.info(GameState.experience)["level"]
	$Interface/Top/GameTitle.text = "JUEGO DUOC  ·  NV %d" % level

func update_mission() -> void:
	var id := GameState.tracked_id
	var stage := GameState.stage_for(id)
	var definition: MissionDefinition = GameState.definitions.get(id)
	var active := GameState.active_ids().size()
	var completed := GameState.completed_count()
	var title := "EXPLORACIÓN" if definition == null else definition.title.to_upper()
	mission_title.text = "%s  ·  %d %s / %d %s" % [title, active, "activa" if active == 1 else "activas", completed, "hecha" if completed == 1 else "hechas"]
	objective.text = GameState.objective(id)
	objective.modulate = Color("#a8e2a4") if stage == GameState.Stage.COMPLETED else Color.WHITE

func set_prompt(text: String) -> void:
	prompt.text = text
	prompt.visible = not text.is_empty() and not is_dialogue_open() and not inventory_panel.visible and not journal_panel.visible and not character_panel.visible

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
