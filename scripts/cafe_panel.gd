extends Control

signal close_requested
@onready var items: ItemList = $Panel/Items
@onready var balance: Label = $Panel/Balance
@onready var buy_tab: Button = $Panel/BuyTab
@onready var sell_tab: Button = $Panel/SellTab
@onready var product_name: Label = $Panel/Details/Title
@onready var description: Label = $Panel/Details/Description
@onready var owned: Label = $Panel/Details/Owned
@onready var cost: Label = $Panel/Details/Cost
@onready var action: Button = $Panel/Details/Action
@onready var message: Label = $Panel/Details/Message
var selling := false
var ids: Array[String] = []
var selected := 0

func _ready() -> void:
	items.focus_mode = Control.FOCUS_NONE
	for button in [buy_tab, sell_tab, action, $Panel/Close]:
		button.focus_mode = Control.FOCUS_NONE
	buy_tab.pressed.connect(set_mode.bind(false))
	sell_tab.pressed.connect(set_mode.bind(true))
	action.pressed.connect(transact)
	$Panel/Close.pressed.connect(func(): close_requested.emit())
	items.item_selected.connect(select_index)
	GameState.progress_changed.connect(refresh)
	GameState.inventory_changed.connect(refresh)
	refresh()

func open_shop() -> void:
	selling = false
	selected = 0
	message.text = "¡Bienvenido! ¿Qué necesitas?"
	message.modulate = Color.WHITE
	refresh()

func set_mode(value: bool) -> void:
	if selling == value:
		refresh()
		return
	selling = value
	selected = 0
	message.text = ""
	refresh()

func refresh() -> void:
	balance.text = "%d créditos  ·  Energía %d/%d" % [GameState.credits, GameState.energy, GameState.max_energy()]
	buy_tab.button_pressed = not selling
	sell_tab.button_pressed = selling
	var previous := ids[selected] if selected >= 0 and selected < ids.size() else ""
	ids.clear()
	items.clear()
	for id in CafeCatalog.PRODUCTS:
		var p: Dictionary = CafeCatalog.PRODUCTS[id]
		var quantity := GameState.owned_normal(id)
		if (selling and quantity == 0) or (not selling and p["price"] <= 0):
			continue
		ids.append(id)
		var price: int = p["sell"] if selling else p["price"]
		items.add_item("%s  ·  %d cr%s" % [p["name"], price, "  ×%d" % quantity if selling else ""])
	selected = ids.find(previous) if ids.has(previous) else clampi(selected, 0, maxi(0, ids.size() - 1))
	if not ids.is_empty():
		items.select(selected)
		items.ensure_current_is_visible()
	_render_details()

func select_index(index: int) -> void:
	if index < 0 or index >= ids.size():
		return
	selected = index
	items.select(index)
	items.ensure_current_is_visible()
	message.text = ""
	_render_details()

func navigate(direction: int) -> void:
	if not ids.is_empty():
		select_index(clampi(selected + direction, 0, ids.size() - 1))

func _render_details() -> void:
	if ids.is_empty():
		product_name.text = "No tienes artículos para vender"
		description.text = "Los objetos de misión nunca se comercian."
		owned.text = ""
		cost.text = ""
		action.disabled = true
		action.text = "Vender 1"
		return
	var id := ids[selected]
	var p: Dictionary = CafeCatalog.PRODUCTS[id]
	product_name.text = p["name"]
	description.text = p["description"]
	owned.text = "En tu inventario: %d" % GameState.owned_normal(id)
	cost.text = "%s: %d créditos" % ["Recibes" if selling else "Precio", p["sell"] if selling else p["price"]]
	action.text = "Vender 1" if selling else "Comprar 1"
	# Keep actionable even when funds are insufficient so feedback explains why.
	action.disabled = false

func transact() -> void:
	if ids.is_empty():
		return
	var id := ids[selected]
	var product: Dictionary = CafeCatalog.PRODUCTS[id]
	var error := GameState.sell_product(id) if selling else GameState.buy_product(id)
	message.text = ("%s: %s" % ["Venta realizada" if selling else "Compra realizada", product["name"]]) if error.is_empty() else error
	message.modulate = Color("#a8e2a4") if error.is_empty() else Color("#f1ba89")
	refresh()
