class_name CafeCatalog
extends RefCounted

# Buy and sell values are fixed in this release to keep saved accounting exact.
const PRODUCTS := {
	"cafe": {"name": "Café", "price": 5, "sell": 2, "energy": 15, "icon": "coffee", "description": "Recupera 15 de energía."},
	"sandwich": {"name": "Sándwich", "price": 8, "sell": 4, "energy": 30, "icon": "sandwich", "description": "Recupera 30 de energía."},
	"jugo": {"name": "Jugo", "price": 4, "sell": 2, "energy": 10, "icon": "juice", "description": "Recupera 10 de energía."},
	"lapiz": {"name": "Lápiz", "price": 3, "sell": 1, "energy": 0, "icon": "pencil", "description": "Material de estudio."},
	"cuaderno_estudio": {"name": "Cuaderno", "price": 12, "sell": 6, "energy": 0, "icon": "notebook", "description": "Material de estudio (no es un objeto de misión)."},
	"snack": {"name": "Colación", "price": 0, "sell": 2, "energy": 20, "icon": "snack", "description": "Recupera 20 de energía."}
}
