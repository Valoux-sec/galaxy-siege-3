class_name ShipModule
extends RefCounted
## Une instance de module du hangar.
##
## Les champs sont volontairement séparés des données du catalogue : le même
## type peut exister à plusieurs niveaux, dans le stock ou sur le vaisseau.
## `cell` et `footprint` sont exprimés dans la grille 9 x 5, origine en haut à
## gauche. Tous les modules du jeu original ont une empreinte 1 x 1.

var id := ""
var type_id := 0
var level := 1
var location := "store"  # "store" ou "ship"
var cell := Vector2i(-1, -1)
var rotation := 0
var footprint := Vector2i.ONE
var allowed_rotations: Array = [0]
var stats: Dictionary = {}
var price := 0
## Prix réellement payé (ou valeur d'origine) : la synchronisation du vaisseau
## peut augmenter `price`, mais la revente reste plafonnée à cette valeur pour
## ne pas créer de cristaux gratuits.
var paid_price := 0
var name_key := ""
var premium := false
var crafted: Dictionary = {}
var visual: Dictionary = {}
var seed := 0


func duplicate_instance() -> ShipModule:
	var copy := ShipModule.new()
	copy.id = id
	copy.type_id = type_id
	copy.level = level
	copy.location = location
	copy.cell = cell
	copy.rotation = rotation
	copy.footprint = footprint
	copy.allowed_rotations = allowed_rotations.duplicate()
	copy.stats = stats.duplicate(true)
	copy.price = price
	copy.paid_price = paid_price
	copy.name_key = name_key
	copy.premium = premium
	copy.crafted = crafted.duplicate(true)
	copy.visual = visual.duplicate(true)
	copy.seed = seed
	return copy


func stat(key: String, fallback: Variant = 0) -> Variant:
	return stats.get(key, fallback)


func is_on_ship() -> bool:
	return location == "ship"


func to_dict() -> Dictionary:
	return {
		"id": id,
		"type": type_id,
		"level": level,
		"location": location,
		"cell": [cell.x, cell.y],
		"rotation": rotation,
		"footprint": [footprint.x, footprint.y],
		"stats": stats.duplicate(true),
		"price": price,
		"paidPrice": paid_price,
		"nameKey": name_key,
		"premium": premium,
		"crafted": crafted.duplicate(true),
	}
