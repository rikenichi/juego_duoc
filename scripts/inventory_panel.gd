extends Control

var selected := 0
var buttons: Array[InventorySlot] = []
@onready var count_label: Label = $Panel/Count
@onready var detail: Label = $Panel/Detail
@onready var item_title: Label = $Panel/ItemTitle
@onready var discard: Button = $Panel/Discard
@onready var consume: Button = $Panel/Consume
@onready var energy_label: Label = $Panel/Energy

func _ready() -> void:
	for index in range(InventoryModel.CAPACITY):
		var slot := InventorySlot.new()
		$Panel/Grid.add_child(slot)
		slot.pressed.connect(select_slot.bind(index))
		buttons.append(slot)
	discard.pressed.connect(discard_selected)
	discard.focus_mode = Control.FOCUS_NONE
	consume.focus_mode = Control.FOCUS_NONE
	consume.pressed.connect(consume_selected)
	GameState.progress_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	refresh()

func select_slot(index: int) -> void:
	selected = clampi(index, 0, InventoryModel.CAPACITY - 1)
	refresh()

func navigate(direction: int) -> void:
	select_slot(selected + direction)

func discard_selected() -> void:
	GameState.discard_supply(selected)

func consume_selected() -> void:
	var before := GameState.energy
	var error := GameState.consume_supply(selected)
	if not error.is_empty():
		detail.text = error
	else:
		detail.text = "Energía recuperada: +%d." % (GameState.energy - before)

func refresh() -> void:
	energy_label.text = "Energía: %d/%d" % [GameState.energy, GameState.max_energy()]
	var slots := GameState.inventory.snapshot()
	count_label.text = "%d / %d espacios" % [GameState.inventory.occupied(), InventoryModel.CAPACITY]
	for index in range(buttons.size()):
		buttons[index].display(slots[index], selected == index)
	var item := slots[selected]
	if item.is_empty():
		item_title.text = "Espacio vacío"
		detail.text = "Recoge objetos con E durante la exploración."
		discard.disabled = true
		consume.disabled = true
	else:
		var quest: bool = item["mission_id"] != &""
		item_title.text = "%s  ·  %s" % [item["name"], "Objeto de misión" if quest else "Objeto común"]
		var product: Dictionary = CafeCatalog.PRODUCTS.get(str(item["id"]), {})
		var description: String = product.get("description", item["description"]) if not quest else item["description"]
		detail.text = description + (" No se puede descartar." if quest else " Cantidad: " + str(item["quantity"]))
		discard.disabled = quest
		consume.disabled = quest or int(product.get("energy", 0)) <= 0
