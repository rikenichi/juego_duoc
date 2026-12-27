extends Control

@onready var items: ItemList = $Panel/Contacts
@onready var count: Label = $Panel/Count
@onready var title: Label = $Panel/Details/Name
@onready var rank_label: Label = $Panel/Details/Rank
@onready var affinity_label: Label = $Panel/Details/Affinity
@onready var bar: ProgressBar = $Panel/Details/Bar
@onready var next_rank: Label = $Panel/Details/NextRank
@onready var location_label: Label = $Panel/Details/Location
@onready var profile: Label = $Panel/Details/Profile
@onready var missions: Label = $Panel/Details/Missions
@onready var challenge_status: Label = $Panel/Details/ChallengeStatus
var contact_ids: Array[StringName] = []
var selected_id: StringName = &""

func _ready() -> void:
	items.focus_mode = Control.FOCUS_NONE
	items.item_selected.connect(select_index)
	GameState.mission_changed.connect(refresh)
	refresh()

func refresh() -> void:
	contact_ids.clear()
	for id in GameState.contacts:
		contact_ids.append(id)
	items.clear()
	for id in contact_ids:
		var contact: Dictionary = GameState.contacts[id]
		var affinity := GameState.affinity_for(id)
		items.add_item("%s   ·   %d/100" % [contact["name"], affinity])
		items.set_item_custom_fg_color(items.item_count - 1, Color("#a8e2a4") if affinity >= 20 else Color("#f1ead9"))
	count.text = "%d %s" % [contact_ids.size(), "personaje" if contact_ids.size() == 1 else "personajes"]
	if not contact_ids.has(selected_id):
		selected_id = contact_ids[0] if not contact_ids.is_empty() else &""
	if selected_id != &"":
		items.select(contact_ids.find(selected_id))
		items.ensure_current_is_visible()
	_render_details()

func select_index(index: int) -> void:
	if index < 0 or index >= contact_ids.size():
		return
	selected_id = contact_ids[index]
	items.select(index)
	items.ensure_current_is_visible()
	_render_details()

func navigate(direction: int) -> void:
	if not contact_ids.is_empty():
		select_index(clampi(contact_ids.find(selected_id) + direction, 0, contact_ids.size() - 1))

func _render_details() -> void:
	var exists := GameState.contacts.has(selected_id)
	$Panel/Details.visible = exists
	if not exists:
		return
	var contact: Dictionary = GameState.contacts[selected_id]
	var affinity := GameState.affinity_for(selected_id)
	title.text = contact["name"]
	rank_label.text = GameState.relationship_rank(affinity)
	affinity_label.text = "%d / 100" % affinity
	bar.value = affinity
	if affinity >= 80:
		next_rank.text = "Máximo nivel de relación alcanzado."
	else:
		var threshold := (floori(affinity / 20.0) + 1) * 20
		next_rank.text = "Siguiente: %s · Faltan %d puntos" % [GameState.relationship_rank(threshold), threshold - affinity]
	location_label.text = "Ubicación: " + str(contact["location"])
	profile.text = contact["profile"]
	missions.text = "Misiones completadas con este personaje: %d" % GameState.completed_for(selected_id)
	challenge_status.text = ""
	for id in GameState.definitions:
		var definition: MissionDefinition = GameState.definitions[id]
		if definition.giver_id != selected_id or definition.kind != "quiz":
			continue
		match GameState.stage_for(id):
			GameState.Stage.COMPLETED:
				challenge_status.text = "Desafío académico completado"
			GameState.Stage.SEARCHING:
				challenge_status.text = "Desafío académico en curso"
			_:
				challenge_status.text = "¡Desafío disponible! Habla con " + str(contact["name"]) if GameState.can_start_mission(id) else "Desafío: misión inicial + %d afinidad" % definition.required_affinity
		break
