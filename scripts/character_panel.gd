extends Control

@onready var rank_label: Label = $Panel/Rank
@onready var xp_label: Label = $Panel/XP
@onready var xp_bar: ProgressBar = $Panel/XPBar
@onready var points: Label = $Panel/Points
@onready var credits: Label = $Panel/Credits
@onready var rows: VBoxContainer = $Panel/Attributes
var selected := 0
var ids: Array = CharacterProgress.ATTRIBUTE_NAMES.keys()
var labels: Array[Label] = []
var values: Array[Label] = []
var buttons: Array[Button] = []

func _ready() -> void:
	for i in range(ids.size()):
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 36
		rows.add_child(row)
		var name_label := Label.new()
		name_label.text = CharacterProgress.ATTRIBUTE_NAMES[ids[i]]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 18)
		row.add_child(name_label)
		labels.append(name_label)
		var value_label := Label.new()
		value_label.custom_minimum_size.x = 64
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.add_theme_font_size_override("font_size", 18)
		row.add_child(value_label)
		values.append(value_label)
		var button := Button.new()
		button.text = "+1"
		button.custom_minimum_size.x = 64
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(invest_index.bind(i))
		row.add_child(button)
		buttons.append(button)
	GameState.progress_changed.connect(refresh)
	refresh()

func navigate(direction: int) -> void:
	selected = clampi(selected + direction, 0, ids.size() - 1)
	refresh()

func invest_index(index: int) -> void:
	selected = index
	GameState.invest_attribute(ids[index])
	refresh()

func invest_selected() -> void:
	invest_index(selected)

func refresh() -> void:
	var info := CharacterProgress.info(GameState.experience)
	rank_label.text = "Nivel %d  ·  %s" % [info["level"], "Novato" if info["level"] == 1 else "Estudiante"]
	xp_label.text = "%d / %d XP  ·  %d XP totales" % [info["current"], info["target"], GameState.experience]
	xp_bar.max_value = info["target"]
	xp_bar.value = info["current"]
	var available := GameState.character.available(GameState.experience)
	points.text = "Puntos disponibles: %d" % available
	points.modulate = Color("#a8e2a4") if available > 0 else Color("#aebdc0")
	credits.text = "%d créditos" % GameState.credits
	$Panel/Energy.text = "Energía %d/%d" % [GameState.energy, GameState.max_energy()]
	for i in range(ids.size()):
		labels[i].text = ("▶ " if selected == i else "    ") + CharacterProgress.ATTRIBUTE_NAMES[ids[i]]
		labels[i].modulate = Color("#e4c77b") if selected == i else Color("#f1ead9")
		values[i].text = str(GameState.character.value(ids[i]))
		buttons[i].disabled = available <= 0
