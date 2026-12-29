class_name SaveManager
extends RefCounted

const PATH := "user://savegame.json"
const VERSION := 5
const LEGACY_MISSIONS := ["cuaderno", "pendrive", "credencial"]
const MAX_BYTES := 256 * 1024

static func _supplies(campus: Node) -> Dictionary:
	var result := {}
	for node in campus.get_tree().get_nodes_in_group("supplies"):
		if campus.is_ancestor_of(node):
			if node.pickup_id == &"" or result.has(str(node.pickup_id)):
				return {}
			result[str(node.pickup_id)] = node
	return result

static func capture(campus: Node) -> Dictionary:
	var missions := {}
	for id in GameState.stages:
		missions[str(id)] = int(GameState.stages[id])
	var decisions := {}
	for id in GameState.decisions:
		decisions[str(id)] = str(GameState.decisions[id])
	var collected: Array[String] = []
	var supplies := _supplies(campus)
	for id in supplies:
		if not supplies[id].visible:
			collected.append(id)
	var position: Vector2 = campus.player.global_position
	return {
		"version": VERSION, "scene": "campus",
		"position": [position.x, position.y],
		"missions": missions, "tracked_mission": str(GameState.tracked_id),
		"experience": GameState.experience, "credits": GameState.credits,
		"energy": GameState.energy, "purchases": GameState.purchases.duplicate(true), "sales": GameState.sales.duplicate(true),
		"attributes": GameState.character.snapshot(), "decisions": decisions,
		"inventory": GameState.inventory.snapshot(), "collected_supplies": collected
	}

static func _integer(value: Variant, minimum: int, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= minimum and value <= maximum and float(value) == floor(float(value))

static func _is_text(value: Variant, maximum: int) -> bool:
	return (value is String or value is StringName) and str(value).length() <= maximum

static func _position_valid(campus: Node, values: Array) -> bool:
	if values.size() != 2:
		return false
	for value in values:
		if not (value is int or value is float) or not is_finite(float(value)):
			return false
	var point := Vector2(float(values[0]), float(values[1]))
	if not Rect2(48, 136, 864, 454).has_point(point):
		# Include the right/bottom boundary for a body touching the wall.
		if point.x < 47.0 or point.x > 913.0 or point.y < 135.0 or point.y > 591.0:
			return false
	var query := PhysicsShapeQueryParameters2D.new()
	var shape := CircleShape2D.new()
	# Slightly smaller than player collider to allow contact with walls.
	shape.radius = 9.0
	query.shape = shape
	query.transform = Transform2D(0.0, point)
	query.exclude = [campus.player.get_rid()]
	query.collision_mask = campus.player.collision_mask
	return campus.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

static func validate(campus: Node, data: Variant) -> String:
	if not data is Dictionary:
		return "El archivo no contiene una partida válida."
	if not _integer(data.get("version"), 1, VERSION) or data.get("scene") != "campus":
		return "Versión o escenario de guardado no compatible."
	var pos = data.get("position")
	if not pos is Array or not _position_valid(campus, pos):
		return "La posición guardada no es válida."
	var missions = data.get("missions")
	var saved_version := int(data["version"])
	if not missions is Dictionary:
		return "El registro de misiones no coincide con esta versión."
	if saved_version < 4:
		if missions.size() != LEGACY_MISSIONS.size():
			return "El registro de misiones antiguo no coincide."
		for id in LEGACY_MISSIONS:
			if not missions.has(id):
				return "Falta una misión antigua."
		missions = missions.duplicate()
		for id in GameState.definitions:
			if not missions.has(str(id)):
				missions[str(id)] = GameState.Stage.NOT_STARTED
	elif missions.size() != GameState.definitions.size():
		return "El registro de misiones no coincide con esta versión."
	var saved_decisions = data.get("decisions") if saved_version >= 3 else {}
	if not saved_decisions is Dictionary:
		return "Registro de decisiones inválido."
	var expected_xp := 0
	var expected_credits := 0
	var discovered := 0
	for id in GameState.definitions:
		var key := str(id)
		if not _integer(missions.get(key), 0, 3):
			return "Estado de misión incorrecto."
		var stage: int = int(missions[key])
		var mission: MissionDefinition = GameState.definitions[id]
		if mission.kind == "quiz" and stage == GameState.Stage.RETURNING:
			return "Etapa no válida para un desafío académico."
		if stage != GameState.Stage.NOT_STARTED:
			discovered += 1
			var choice_id = saved_decisions.get(key) if saved_version >= 3 else "accept"
			if not _is_text(choice_id, 128):
				return "Falta una decisión de misión."
			var option := mission.choice_for(StringName(choice_id))
			if option == null or not option.accepts_mission:
				return "Decisión de misión desconocida o incompatible."
			if mission.prerequisite_id != &"":
				var prior := str(mission.prerequisite_id)
				if not _integer(missions.get(prior), GameState.Stage.COMPLETED, GameState.Stage.COMPLETED):
					return "Una misión secundaria no cumple el requisito previo."
				var previous: MissionDefinition = GameState.definitions.get(mission.prerequisite_id)
				var prior_choice = saved_decisions.get(prior) if saved_version >= 3 else "accept"
				if previous == null or not _is_text(prior_choice, 128) or GameState.affinity_contribution(previous, GameState.Stage.COMPLETED, StringName(prior_choice)) < mission.required_affinity:
					return "Una misión secundaria no cumple la afinidad requerida."
			elif mission.required_affinity > 0:
				return "Requisito de misión incompatible."
			if stage == GameState.Stage.COMPLETED:
				var rewards := GameState.reward_for_choice(mission, option.id)
				expected_xp += rewards.x
				expected_credits += rewards.y
		elif saved_decisions.has(key):
			return "Hay una decisión para una misión no iniciada."
	if saved_version >= 3 and saved_decisions.size() != discovered:
		return "El registro de decisiones no coincide con las misiones."
	if not _integer(data.get("experience"), expected_xp, expected_xp) or (saved_version < 5 and not _integer(data.get("credits"), expected_credits, expected_credits)):
		return "Los totales de recompensas no coinciden con las misiones."
	if saved_version >= 2:
		var attributes = data.get("attributes")
		if not attributes is Dictionary or attributes.size() != CharacterProgress.ATTRIBUTE_NAMES.size():
			return "Los atributos guardados no son válidos."
		var budget := CharacterProgress.earned_points(expected_xp)
		var spent := 0
		for id in CharacterProgress.ATTRIBUTE_NAMES:
			if not _integer(attributes.get(id), 0, budget):
				return "Asignación de atributos inválida."
			spent += int(attributes[id])
		if spent > budget:
			return "Los puntos de atributos exceden los obtenidos."
		if saved_version >= 3:
			var restored_character := CharacterProgress.new()
			restored_character.restore_validated(attributes)
			for id in saved_decisions:
				var option: DialogueChoice = GameState.definitions[StringName(id)].choice_for(StringName(saved_decisions[id]))
				if not option.available(restored_character):
					return "Una decisión no cumple los requisitos del personaje."
	var tracked = data.get("tracked_mission")
	if not _is_text(tracked, 128):
		return "Misión rastreada inválida."
	if str(tracked).is_empty():
		if discovered != 0:
			return "Falta la misión rastreada."
	elif not missions.has(str(tracked)) or int(missions[str(tracked)]) == GameState.Stage.NOT_STARTED:
		return "Misión rastreada no disponible."
	var slots = data.get("inventory")
	if not slots is Array or slots.size() != InventoryModel.CAPACITY:
		return "Tamaño de inventario inválido."
	var quest_items := {}
	var normal_items := {}
	for slot in slots:
		if not slot is Dictionary:
			return "Espacio de inventario inválido."
		if slot.is_empty():
			continue
		for key in ["id", "name", "description", "icon", "mission_id"]:
			if not _is_text(slot.get(key), 512):
				return "Datos de objeto inválidos."
		if str(slot["id"]).is_empty() or not _integer(slot.get("quantity"), 1, InventoryModel.STACK_LIMIT):
			return "Cantidad o identificador inválido."
		var quest := str(slot["mission_id"])
		if not quest.is_empty():
			if not missions.has(quest) or int(missions[quest]) != GameState.Stage.RETURNING or quest_items.has(quest):
				return "Objeto de misión duplicado o incompatible."
			var definition: MissionDefinition = GameState.definitions[StringName(quest)]
			if str(slot["id"]) != str(definition.item_id) or int(slot["quantity"]) != 1:
				return "Objeto de misión incorrecto."
			quest_items[quest] = true
		else:
			var id := str(slot["id"])
			normal_items[id] = int(normal_items.get(id, 0)) + int(slot["quantity"])
	for id in missions:
		if int(missions[id]) == GameState.Stage.RETURNING and not quest_items.has(id):
			return "Falta un objeto necesario para completar una misión."
	var collected = data.get("collected_supplies")
	var supplies := _supplies(campus)
	var supply_count := 0
	for node in campus.get_tree().get_nodes_in_group("supplies"):
		if campus.is_ancestor_of(node):
			supply_count += 1
	if supplies.size() != supply_count:
		return "Hay objetos del mapa sin ID único de guardado."
	if not collected is Array or collected.size() > supplies.size():
		return "Registro de objetos recogidos inválido."
	var seen := {}
	var found_items := {}
	for id in collected:
		if not _is_text(id, 128) or not supplies.has(str(id)) or seen.has(str(id)):
			return "Objeto del mapa desconocido o duplicado."
		seen[str(id)] = true
		var supply = supplies[str(id)]
		var item_id := str(supply.item_id)
		found_items[item_id] = int(found_items.get(item_id, 0)) + int(supply.amount)
	if saved_version >= 5:
		var max_energy := 50 + 10 * (CharacterProgress.BASE + int(data["attributes"]["energy"]))
		if not _integer(data.get("energy"), 0, max_energy):
			return "Energía guardada inválida."
		var purchases = data.get("purchases")
		var sales = data.get("sales")
		if not purchases is Dictionary or not sales is Dictionary:
			return "Registro comercial inválido."
		for id in purchases:
			if not CafeCatalog.PRODUCTS.has(id) or not _integer(purchases[id], 1, 1000000) or int(CafeCatalog.PRODUCTS[id]["price"]) <= 0:
				return "Compra guardada inválida."
		for id in sales:
			if not CafeCatalog.PRODUCTS.has(id) or not _integer(sales[id], 1, 1000000):
				return "Venta guardada inválida."
		for id in CafeCatalog.PRODUCTS:
			var product: Dictionary = CafeCatalog.PRODUCTS[id]
			var bought := int(purchases.get(id, 0))
			var sold := int(sales.get(id, 0))
			var acquired := bought + int(found_items.get(id, 0))
			if sold + int(normal_items.get(id, 0)) > acquired:
				return "Los artículos comerciales no coinciden con las compras y recogidas."
			expected_credits += sold * int(product["sell"]) - bought * int(product["price"])
		if expected_credits < 0 or not _integer(data.get("credits"), expected_credits, expected_credits):
			return "Saldo comercial incompatible."
	return ""

static func write(campus: Node, path: String = PATH) -> String:
	var data := capture(campus)
	var problem := validate(campus, data)
	if not problem.is_empty():
		return problem
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return "No fue posible escribir la partida."
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var io_error := file.get_error()
	file.close()
	if io_error != OK:
		DirAccess.remove_absolute(temporary)
		return "Error al escribir la partida."
	# Rename within the same directory; do not delete the previous file first.
	var error := DirAccess.rename_absolute(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return "No se pudo reemplazar el guardado anterior."
	return ""

static func read_and_apply(campus: Node, path: String = PATH) -> String:
	if not FileAccess.file_exists(path):
		return "No existe una partida guardada."
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "No fue posible abrir la partida."
	if file.get_length() > MAX_BYTES:
		file.close()
		return "El archivo de guardado es demasiado grande."
	var raw := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return "La partida está dañada o no contiene JSON válido."
	var data = parser.data
	var problem := validate(campus, data)
	if not problem.is_empty():
		return problem
	# No state is mutated until the full snapshot passes validation.
	if int(data["version"]) < 4:
		for id in GameState.definitions:
			if not data["missions"].has(str(id)):
				data["missions"][str(id)] = GameState.Stage.NOT_STARTED
	if int(data["version"]) == 1:
		# v0.5.0 saved XP but did not have attributes. Preserve earned points unspent.
		data["attributes"] = CharacterProgress.initial_allocation()
	if int(data["version"]) < 3:
		var migrated_decisions := {}
		for id in data["missions"]:
			if int(data["missions"][id]) != GameState.Stage.NOT_STARTED:
				migrated_decisions[id] = "accept"
		data["decisions"] = migrated_decisions
	if int(data["version"]) < 5:
		data["energy"] = 50 + 10 * (CharacterProgress.BASE + int(data["attributes"]["energy"]))
		data["purchases"] = {}
		data["sales"] = {}
	var collected: Array = data["collected_supplies"]
	var supplies := _supplies(campus)
	for id in supplies:
		supplies[id].visible = not collected.has(id)
	campus.player.global_position = Vector2(float(data["position"][0]), float(data["position"][1]))
	campus.player.velocity = Vector2.ZERO
	GameState.restore_validated(data)
	return ""
