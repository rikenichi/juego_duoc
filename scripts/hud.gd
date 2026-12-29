extends CanvasLayer

signal dialogue_closed
signal choice_selected(choice_id: StringName)
@onready var cafe_panel = $Interface/CafeShop
@onready var inventory_panel = $Interface/Inventory
@onready var journal_panel = $Interface/Journal
@onready var relationships_panel = $Interface/Relationships
@onready var character_panel = $Interface/Character
@onready var mission_title: Label = $Interface/Top/MissionTitle
@onready var objective: Label = $Interface/Top/Objective
@onready var prompt: Label = $Interface/Prompt
@onready var dialogue: Panel = $Interface/Dialogue
@onready var speaker: Label = $Interface/Dialogue/Speaker
@onready var body: Label = $Interface/Dialogue/Body
@onready var progress: Label = $Interface/Dialogue/Progress
@onready var choice_scroll: ScrollContainer = $Interface/Dialogue/ChoiceScroll
@onready var choice_list: VBoxContainer = $Interface/Dialogue/ChoiceScroll/ChoiceList
var choices: Array[DialogueChoice] = []
var choice_buttons: Array[Button] = []
var choice_index := 0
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
	$Interface/Top/Energy.text = "Energía %d/%d   ·   %d créditos" % [GameState.energy, GameState.max_energy(), GameState.credits]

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
	prompt.visible = not text.is_empty() and not is_dialogue_open() and not inventory_panel.visible and not journal_panel.visible and not character_panel.visible and not relationships_panel.visible and not cafe_panel.visible

func is_dialogue_open() -> bool:
	return dialogue.visible

func show_dialogue(who: String, messages: Array, options: Array[DialogueChoice] = []) -> void:
	if messages.is_empty():
		return
	lines = messages.duplicate()
	choices = options.duplicate()
	_reset_choice_view()
	index = 0
	speaker.text = who
	dialogue.show()
	prompt.hide()
	_render_line()

func advance() -> void:
	if choice_scroll.visible:
		return
	index += 1
	if index >= lines.size():
		if not choices.is_empty():
			_show_choices()
		else:
			close_dialogue()
	else:
		_render_line()

func is_choice_open() -> bool:
	return dialogue.visible and choice_scroll.visible

func _reset_choice_view() -> void:
	choice_scroll.hide()
	for child in choice_list.get_children():
		choice_list.remove_child(child)
		child.queue_free()
	choice_buttons.clear()
	dialogue.offset_top = 449.0
	progress.position.y = 122.0

func _show_choices() -> void:
	var extra := maxi(0, choices.size() - 4) * 44
	dialogue.offset_top = maxf(175.0, 260.0 - extra)
	var height_extra := 260.0 - dialogue.offset_top
	choice_scroll.offset_bottom = 303.0 + height_extra
	progress.position.y = 310.0 + height_extra
	progress.text = "↑ / ↓: seleccionar  ·  Enter o clic: elegir  ·  Esc: cancelar"
	choice_index = 0
	for i in range(choices.size()):
		var button := Button.new()
		button.custom_minimum_size.y = 38
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 17)
		button.disabled = not choices[i].available(GameState.character)
		button.pressed.connect(select_choice.bind(i))
		choice_list.add_child(button)
		choice_buttons.append(button)
	choice_scroll.show()
	_refresh_choice_selection()

func _refresh_choice_selection() -> void:
	for i in range(choice_buttons.size()):
		var option := choices[i]
		var gate := option.requirement_text()
		var suffix := ""
		if not gate.is_empty():
			suffix = "  [" + gate + ("]" if option.available(GameState.character) else " · Bloqueada]")
		choice_buttons[i].text = ("▶ " if i == choice_index else "    ") + option.label + suffix
		choice_buttons[i].modulate = Color("#e4c77b") if i == choice_index and not choice_buttons[i].disabled else Color.WHITE
	if choice_index >= 0 and choice_index < choice_buttons.size():
		choice_scroll.ensure_control_visible(choice_buttons[choice_index])

func navigate_choice(direction: int) -> void:
	choice_index = clampi(choice_index + direction, 0, choices.size() - 1)
	_refresh_choice_selection()

func select_choice(i: int) -> void:
	if not is_choice_open() or i < 0 or i >= choices.size():
		return
	if not choices[i].available(GameState.character):
		return
	var id := choices[i].id
	choices.clear()
	_reset_choice_view()
	choice_selected.emit(id)

func _render_line() -> void:
	body.text = str(lines[index])
	progress.text = "%d/%d   ·   E / Espacio para continuar" % [index + 1, lines.size()]

func close_dialogue() -> void:
	choices.clear()
	_reset_choice_view()
	dialogue.hide()
	dialogue_closed.emit()
