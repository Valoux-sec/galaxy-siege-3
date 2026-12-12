extends RefCounted
## Géométrie du panneau de victoire (`LevelCongrats` / `win_panel`, objet 133).
##
## Le panneau est dessiné par `game_hud_skin.gd`. Ses positions viennent
## normalement du JSON `Data/ui/gameHud.json` (via `game_hud_geometry.gd`).
## Quand la scène `scenes/game_win_panel.tscn` est présente dans l'arbre (route
## `game`), ce conteneur est rempli à partir de ses nœuds marqueurs : les
## valeurs deviennent alors modifiables dans l'éditeur, et le dessin suit.
##
## Chaque champ garde la valeur du JSON quand son marqueur manque : les tests
## et `--render-game` (écran construit en code, sans scène) dessinent donc
## exactement la même chose qu'avant. Les couleurs, tailles de police,
## textures et vitesses d'animation restent dans `game_hud_geometry.gd` : la
## scène ne déplace que des positions et des cadres.
##
## Aucun preload vers `hangar_assets.gd` : ce script est chargé tôt par
## `game_ui.gd`, or cette chaîne finit par atteindre l'autoload `App`, qui
## n'existe pas encore à la compilation. La taille du panneau par défaut vient
## donc du layout (`game_win_panel_layout.gd`), seul endroit qui charge les
## textures, et le dessin la reçoit déjà calculée.
##
## Les méthodes statiques construisent une instance de `Layout` (classe interne,
## seul moyen en GDScript d'instancier depuis une fonction statique). Ailleurs
## dans le code, le type importe peu : le skin lit `geom.scrim`, `geom.panel`
## etc. comme des propriétés.
##
## Pas de `class_name` : une classe globale n'est enregistrée que dans le cache
## de l'éditeur, absent d'un export PCK.

const GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")

## Le conteneur lui-même (une instance = la géométrie courante du panneau).
class Layout extends RefCounted:
	var scrim: Rect2
	var panel: Rect2
	var title: Vector2
	var sector: Rect2
	var lines: Rect2
	var pick: Rect2
	var error: Rect2
	var ok: Rect2
	## Cartes de récompense : module, arrow, highlight (points), button, name, level.
	var slots: Array = []


## Marqueurs lus dans la scène, sous la forme « clé du conteneur : nom du nœud ».
## Les cadres de texte utilisent `position` comme origine du `draw_string` et
## `size.x` comme largeur, exactement comme les constantes `END_*_POSITION` et
## `END_*_WIDTH` du JSON.
const MARKERS := {
	"scrim": "SCRIM",
	"panel": "PANEL_RECT",
	"title": "TITLE_POS",
	"sector": "SECTOR_TEXT",
	"lines": "LINES_TEXT",
	"pick": "PICK_TEXT",
	"error": "ERROR_TEXT",
	"ok": "OK_RECT",
}
## Deux cartes de récompense, dans l'ordre d'affichage (gauche, droite).
const SLOTS := ["SLOT_LEFT", "SLOT_RIGHT"]
## Marqueurs d'une carte : trois points (module, flèche, halo), un cadre de
## bouton et deux cadres de texte (nom, niveau).
const SLOT_POINTS := {
	"module": "MODULE_POS",
	"arrow": "ARROW_POS",
	"highlight": "HIGHLIGHT_POS",
}
const SLOT_RECTS := {
	"button": "BUTTON_RECT",
	"name": "NAME_TEXT",
	"level": "LEVEL_TEXT",
}
## Taille logique du stage (820 x 480) et boîte du panneau 9-slice, relevées
## une fois pour toutes : le dessin les retrouve à l'identique depuis le JSON.
const STAGE_SIZE := Vector2(820, 480)
const PANEL_RECT := Rect2(127, 72.5, 496, 315)


static func defaults() -> Layout:
	## Valeurs du JSON ; identiques à ce que dessinait le HUD avant la scène.
	return _build(json_defaults())


static func from_layout(node: Node) -> Layout:
	## Lit les marqueurs de `node` (layout de la scène). Un marqueur absent
	## laisse la valeur du JSON : rien ne casse, même sans scène.
	var data: Dictionary = json_defaults()
	if node != null:
		# Assignations explicites : une variable typée dans une boucle ferait
		# inférer un type unique à toutes les valeurs du dictionnaire.
		data["scrim"] = _child_rect(node, MARKERS["scrim"], data["scrim"])
		data["panel"] = _child_rect(node, MARKERS["panel"], data["panel"])
		data["sector"] = _child_rect(node, MARKERS["sector"], data["sector"])
		data["lines"] = _child_rect(node, MARKERS["lines"], data["lines"])
		data["pick"] = _child_rect(node, MARKERS["pick"], data["pick"])
		data["error"] = _child_rect(node, MARKERS["error"], data["error"])
		data["ok"] = _child_rect(node, MARKERS["ok"], data["ok"])
		data["title"] = _child_center(node, MARKERS["title"], data["title"])
		var slots: Array = data["slots"]
		for index in range(slots.size()):
			slots[index] = _slot_from_node(node, SLOTS[index], slots[index])
		data["slots"] = slots
	return _build(data)


static func _build(data: Dictionary) -> Layout:
	var value := Layout.new()
	value.scrim = data["scrim"]
	value.panel = data["panel"]
	value.title = data["title"]
	value.sector = data["sector"]
	value.lines = data["lines"]
	value.pick = data["pick"]
	value.error = data["error"]
	value.ok = data["ok"]
	value.slots = data["slots"]
	return value


## --- Lecture des marqueurs ---------------------------------------------------

static func _child_rect(node: Node, name: String, fallback: Rect2) -> Rect2:
	var marker := node.get_node_or_null(name) as Control
	if marker == null:
		return fallback
	return Rect2(marker.position, marker.size)


static func _child_center(node: Node, name: String, fallback: Vector2) -> Vector2:
	var marker := node.get_node_or_null(name) as Control
	if marker == null:
		return fallback
	return marker.position + marker.size / 2.0


static func _slot_from_node(node: Node, slot_name: String,
		fallback: Dictionary) -> Dictionary:
	var container := node.get_node_or_null(slot_name) as Control
	if container == null:
		return fallback
	# Les marqueurs d'une carte sont enfants de la carte : leur position est
	# relative, il faut la ramener à l'origine du stage.
	var origin: Vector2 = container.position
	var result := {}
	for key in SLOT_POINTS:
		var point_rect := _child_rect(container, SLOT_POINTS[key], _no_rect())
		result[key] = point_rect.get_center() + origin if _has_rect(point_rect) \
			else fallback[key]
	for key in SLOT_RECTS:
		var rect := _child_rect(container, SLOT_RECTS[key], _no_rect())
		result[key] = Rect2(rect.position + origin, rect.size) if _has_rect(rect) \
			else fallback[key]
	return result


## `Rect2.ZERO` n'existe pas : un rectangle vide signale « marqueur absent ».
static func _no_rect() -> Rect2:
	return Rect2(0, 0, 0, 0)


static func _has_rect(rect: Rect2) -> bool:
	return rect.size.x > 0.0 and rect.size.y > 0.0


## --- Valeurs du JSON ---------------------------------------------------------

static func json_defaults() -> Dictionary:
	## Toutes les valeurs par défaut, lues dans le JSON de `gameHud`.
	var slots := []
	for index in range(2):
		slots.append(_slot_from_json(index))
	return {
		"scrim": Rect2(Vector2.ZERO, STAGE_SIZE),
		"panel": PANEL_RECT,
		"title": GEOMETRY.win_title_pos(),
		"sector": Rect2(GEOMETRY.END_SECTOR_POSITION,
			Vector2(GEOMETRY.END_SECTOR_WIDTH, 16)),
		"lines": Rect2(GEOMETRY.END_LINES_POSITION,
			Vector2(GEOMETRY.END_LINES_WIDTH, 100)),
		"pick": Rect2(GEOMETRY.END_PICK_POSITION,
			Vector2(GEOMETRY.END_PICK_WIDTH, 16)),
		"error": Rect2(GEOMETRY.END_ERROR_POSITION,
			Vector2(GEOMETRY.END_ERROR_WIDTH, 16)),
		"ok": GEOMETRY.win_ok_rect(),
		"slots": slots,
	}


static func _slot_from_json(index: int) -> Dictionary:
	var slot: Dictionary = GEOMETRY.win_slot(index)
	if slot.is_empty():
		return {}
	var button: Vector2 = slot["button"]
	var name_x: float = button.x + GEOMETRY.WIN_NAME_OFFSET.x
	var level_x: float = button.x + GEOMETRY.WIN_LEVEL_OFFSET.x
	return {
		"module": slot["module"],
		"arrow": slot["arrow"],
		"highlight": slot["highlight"],
		"button": GEOMETRY.reward_btn_rect(button),
		"name": Rect2(name_x, button.y + GEOMETRY.WIN_NAME_OFFSET.y,
			GEOMETRY.WIN_NAME_WIDTH, 16),
		"level": Rect2(level_x, button.y + GEOMETRY.WIN_LEVEL_OFFSET.y,
			GEOMETRY.WIN_NAME_WIDTH, 16),
	}