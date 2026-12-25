class_name HangarAssets
extends RefCounted
## Chargement et composition des visuels du hangar.
##
## Toutes les vues partagent la composition des modules. Les parties
## articulées et le niveau de carburant sont animés séparément en vol.

const TG := preload("res://scripts/generators/texture_generator.gd")
## Kit de calques des tourelles 60/61/62 : progression par niveau (pièces
## secondaires débloquées à leur `min_level`, énergies qui grandissent jusqu'à
## 1,0 au niveau 20). Sans kit utilisable, l'ancien composite PNG reste utilisé.
const TURRET_KIT := preload("res://scripts/game/turret_kit.gd")
## Version complète OFL de Days (350 glyphes, accents français) : l'extrait
## de l'APK n'avait que 155 glyphes, sans é, è, à, ç ni guillemets.
const FONT_PATH := "res://assets/fonts/DaysOne-Regular.ttf"
# Coques générées à partir des tracés de module_art.gd.
const ART := preload("res://scripts/hangar/module_art.gd")
const EQUIPMENT := preload("res://scripts/hangar/equipment.gd")
const BASE_OVERRIDE_PATH := "res://assets/sprites/reborn_hull_01.png"
const BASE_LEVEL_PATH := "res://assets/sprites/reborn_hull_%02d.png"
const BASE_LEVEL_MIN := 2
const BASE_LEVEL_MAX := 10
const BASE_TEXTURE_SIZE := Vector2i(52, 50)
# Les dix coques sont réduites à trois fois leur empreinte de 52 × 50.
const BASE_LEVEL_TEXTURE_SIZE := Vector2i(156, 150)
# Coque alien. Le PNG 1024×1024 remplace le sprite FFDec
# Module_alienBase 53×53. Comme les châssis 44, elle est gardée à 3×
# (159×159) avec mipmaps et dessinée à 53×53.
const ALIEN_BASE_OVERRIDE_PATH := "res://assets/sprites/reborn_hull_00.png"
const ALIEN_BASE_TEXTURE_SIZE := Vector2i(53, 53)
const ALIEN_BASE_CACHE_SIZE := ALIEN_BASE_TEXTURE_SIZE * 3
# Module détruit personnalisé : le grand PNG du dépôt remplace le sprite FFDec
# Module_dead (53 x 50). L'art fourni est la première image de la séquence.
const DEAD_OVERRIDE_PATH := "res://assets/sprites/dead.png"
const DEAD_TEXTURE_SIZE := Vector2i(53, 50)
# Cabine personnalisée : le PNG du dépôt est droit, alors que le sprite FFDec est
# tourné de -90° par Module.getNew ; on compense et on le ramène à la zone
# utile du sprite (54 x 53 dans une cellule de 63 x 61).
const CABIN_OVERRIDE_PATH := "res://assets/sprites/cockpit.png"
const CABIN_TEXTURE_SIZE := Vector2i(54, 53)
const CABIN_ART_ROTATION := PI / 2.0
# Roquettes fournies : le châssis de base reste celui des modules ; le boîtier
# (berceau blindé à rails) se pose dessus ; la roquette chargée garde l'art
# complet du projectile, à l'échelle du module, comme Module_rock (64 x 32) sur
# ModuleT_rocket (64 x 64) dans l'original. Les 20 niveaux ont chacun leur PNG
# HD (outils : tools/build_rocket_launcher_kit.py), recadré sur ses pixels
# opaques sans réduction ni mipmaps (comme les autres sprites 2D du hangar).
const ROCKET_BASE_OVERRIDE_PATH := "res://assets/sprites/roquette_base.png"
# Boîtiers HD des niveaux 2 à 20 : rails blindés à mâchoires avant, bloc arrière,
# fentes, cellules et jauges de palier progressives (orange 1-7, cyan 8-14, or
# 15-20). Le boîtier est un sur-module : il tourne avec la roquette chargée.
const ROCKET_BASE_LEVEL_PATH := "res://assets/sprites/roquette_base%d.png"
# Le boîtier est réduit à 32 x 30 (10 px de marge de chaque côté) pour rester
# dans le châssis 52 x 50 : ses rails encadrent le canal central où se loge la
# roquette chargée.
const ROCKET_BASE_INSET := 10
const ROCKET_BASE_TEXTURE_SIZE := Vector2i(
	BASE_TEXTURE_SIZE.x - ROCKET_BASE_INSET * 2,
	BASE_TEXTURE_SIZE.y - ROCKET_BASE_INSET * 2)
const ROCKET_LEVEL_PATH := "res://assets/sprites/roquette_niveau%d.png"
const ROCKET_LEVEL_MIN := 1
const ROCKET_LEVEL_MAX := 20
# Flamme HD des roquettes en vol (niveaux 2 à 20) : calque séparé, car les
# PNG fournis remplissent leur cadre et le niveau 1 n'a pas de flamme.
const ROCKET_FLAME_PATH := "res://assets/sprites/roquette_flamme.png"
## Longueur de la flamme et chevauchement sur la tuyère, en fraction de la
## largeur dessinée de la roquette (64 px de référence).
const ROCKET_FLAME_LENGTH_RATIO := 0.375
## Positions mesurées de la sortie de tuyère dans les PNG HD recadrés (pixels
## source depuis le bord gauche). Les 20 roquettes du kit ont une tuyère unique
## centrée, alignée à 3 px du bord gauche recadré (contour compris) : la table
## reste fixe, sans analyse d'image au premier tir.
const ROCKET_TAIL_ANCHORS := [
	3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0,
	3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0,
]
const ROCKET_FLAME_OVERLAP_RATIO := 0.0625
# Sur le module, la roquette chargée est l'image complète du projectile
# (sans feu), réduite pour tenir dans le canal du boîtier : dans l'original,
# Module_rock (20 px de long) est plus court que ModuleT_rocket (24 px), soit
# 20/24. Ici le boîtier fait 32 px de long et la roquette 30 px (30/32), pour
# qu'elle reste bien visible entre les rails sans les dépasser : 30 x 7 à
# 30 x 10 selon le PNG HD, 30 x 15 pour le repli généré 64 x 32. Le projectile,
# lui, garde l'image complète, à l'échelle de vol 64 px de large.
const ROCKET_MODULE_LENGTH_RATIO := 30.0 / 32.0
## Part minimale de la largeur du boîtier occupée par la roquette chargée :
## les contrôles refusent une roquette redevenue trop petite.
const ROCKET_MODULE_MIN_WIDTH_RATIO := 0.9
## Largeur de référence d'un projectile-roquette, celle sur laquelle
## l'échelle de vol est calibrée : la texture est maintenant HD.
const ROCKET_PROJECTILE_REFERENCE_WIDTH := 64.0
# Réservoirs fournis pour les niveaux 1 à 10 : l'image remplace le contenu du
# réservoir, sur le châssis de module habituel. Le verre du tube est
# transparent ; un fond sombre et un liquide ambré masqués sur le verre sont
# dessinés derrière l'image, et le niveau du liquide suit le carburant restant.
const FUEL_TANK_LEVEL_MAX := 10
const FUEL_TANK_PATH := "res://assets/sprites/fuellevel%d.png"
# Taille visible du réservoir dans la cellule 52 x 50 (1 px de marge). L'art
# source garde sa résolution ; la couche de dessin le réduit à cette taille.
const FUEL_TANK_DRAW_SIZE := Vector2(50.0, 48.0)
# Les masques du verre sont des aplats : 256 px au plus suffisent pour un
# réservoir dessiné sur ~50 px. Seul l'art source garde sa résolution 1024.
const FUEL_TANK_MASK_MAX_SIZE := 256
const FUEL_TANK_ART_ROTATION := PI / 2.0
const FUEL_TANK_LIQUID_COLOR := Color("ea8724")
const FUEL_TANK_INTERIOR_COLOR := Color(0.035, 0.05, 0.075, 0.93)
# Fenêtre de verre du tube, en coordonnées normalisées de l'art recadré. Les
# bords restent à l'intérieur du métal pour que le liquide ne déborde jamais.
const FUEL_TANK_GLASS_X_MIN := 0.14
const FUEL_TANK_GLASS_X_MAX := 0.86
const FUEL_TANK_GLASS_Y_MIN := 0.31
const FUEL_TANK_GLASS_Y_MAX := 0.80
# Boucliers fournis : le SHIELD (type 20) utilise shield1..10.png et le
# PROTOSHIELD (type 40) protoshield1..10.png, tous deux aux niveaux 1 à 10.
# Les niveaux sans PNG gardent le contenu généré. Les deux familles ne
# partagent jamais leurs textures.
const SHIELD_LEVEL_MAX := 10
const SHIELD_PATH := "res://assets/sprites/shield%d.png"
# Diamètre visible du bouclier, du même ordre que les 60 px des tourelles HD.
const SHIELD_DRAW_SIZE := 50.0
# L'art fourni est droit, alors que tous les modules subissent
# MODULE_ART_ROTATION (-90°) : cette rotation le remet droit à l'écran.
const SHIELD_ART_ROTATION := PI / 2.0
const PROTOSHIELD_LEVEL_MAX := 10
const PROTOSHIELD_PATH := "res://assets/sprites/protoshield%d.png"
const PROTOSHIELD_DRAW_SIZE := 50.0
const PROTOSHIELD_ART_ROTATION := PI / 2.0
# Pince fournie du GRABBER (type 25). Les deux PNG font 886 x 1152 et
# regardent vers la droite ; l'art source reste intact et la couche de dessin
# le réduit à 50 px de haut. Le fil fourni est une texture métallique de
# 1152 x 864, étirée sur la longueur du câble.
const GRABBER_CLOSED_PATH := "res://assets/sprites/grabberferme.png"
const GRABBER_OPEN_PATH := "res://assets/sprites/grabberouvert.png"
const GRABBER_WIRE_PATH := "res://assets/sprites/filgrabber.png"
const GRABBER_DRAW_HEIGHT := 50.0
const GRABBER_WIRE_WIDTH := 8.0
## Drones HD des GRABBER niveaux 2 et 3 : un drone au niveau 2, deux au
## niveau 3 (mêmes offsets que Taker2). Ils remplacent la petite animation
## 107 (Ship_droid_1, 33 x 33) ; leur flamme n'est dessinée qu'en vol.
const GRABBER_DRONE_PATH := "res://assets/sprites/grabber%d.png"
const GRABBER_DRONE_LEVEL_MIN := 2
const GRABBER_DRONE_LEVEL_MAX := 3
const GRABBER_DRONE_TEXTURE_SIZE := Vector2i(33, 33)
## Flamme HD des drones, pointée vers la gauche, buse au bord droit. Sa
## longueur varie selon une timeline déterministe, ancrée sur la tuyère.
const GRABBER_FLAME_PATH := "res://assets/sprites/grabber_flamme.png"
const GRABBER_FLAME_DRAW_SIZE := Vector2(24.0, 12.0)
const GRABBER_FLAME_NOZZLE_X := 15.0
const GRABBER_FLAME_CYCLE := 24.0
## Décalage de phase par drone du niveau 3 et léger balancement de la flamme.
const GRABBER_FLAME_PHASE_STEP := 0.37
const GRABBER_FLAME_SWAY := 0.06
const GRABBER_FLAME_SWAY_SPEED := 0.42
const GRABBER_FLAME_KEYS := [
	Vector2(0.0, 1.0), Vector2(4.0, 0.66), Vector2(8.0, 1.08),
	Vector2(13.0, 0.54), Vector2(18.0, 0.94), Vector2(24.0, 1.0),
]
## Pointe visible des mâchoires dans le PNG recadré (860 x 1107) : 402 px de
## l'axe. C'est la mesure qui fixe la tenue de la ressource au niveau 1.
const GRABBER_JAW_TIP_X := 402.0
## Aimants fournis pour les GRABBER de niveau 4 à 10 : un PNG par niveau
## (magnet4.png à magnet10.png). Ils remplacent l'aimant `Ship_magnet`
## (animation 132) de ces niveaux.
##
## À la différence de la pince du niveau 1 (qui sort puis revient) et des
## drones des niveaux 2-3 (qui se détachent entièrement), l'aimant reste
## toujours fixe sur le module : il ne sort pas, ne pivote pas et n'est jamais
## redessiné au bout d'une tige. Son rayon d'action attire les ressources.
const MAGNET_OVERRIDES := {
	4: "res://assets/sprites/magnet4.png",
	5: "res://assets/sprites/magnet5.png",
	6: "res://assets/sprites/magnet6.png",
	7: "res://assets/sprites/magnet7.png",
	8: "res://assets/sprites/magnet8.png",
	9: "res://assets/sprites/magnet9.png",
	10: "res://assets/sprites/magnet10.png",
}
## Les aimants se dessinent à 80 % de la cellule du module (52 x 50) : à
## 26 px, soit la moitié, ils se lisaient comme des pastilles perdues dans le
## hangar et dans le stock. Le rapport remplace la taille en dur, donc suivre
## `BASE_TEXTURE_SIZE` suffit à garder la proportion.
const MAGNET_CELL_RATIO := 0.8
const MAGNET_TEXTURE_SIZE := Vector2i(
	int(round(float(BASE_TEXTURE_SIZE.x) * MAGNET_CELL_RATIO)),
	int(round(float(BASE_TEXTURE_SIZE.y) * MAGNET_CELL_RATIO)))
# Tourelles HD fournies par le joueur, par type d'arme puis par niveau.
# Le Riffle (type 10) utilise riffle1.png à riffle5.png ; le Laser (type 15)
# garde newmodelelaserniveau1hd.png, laserniveau2..5.png puis laser6..10.png ;
# l'ALIENGUN (type 35) reprend aliengun1..5.png. Ces trois armes à tir direct
# partagent la même empreinte : 60 px visibles, bouche ~46 px, arrière ~-14 px.
# Chaque PNG regarde vers la droite, comme les canons générés. Le pivot est le
# centre de masse du carter, pas le centre de l'image : chaque niveau garde
# donc un pivot explicite, mesuré sur l'art (Riffle, Laser) ou déduit de son
# empreinte (ALIENGUN et Laser 6 à 10), afin que la rotation, le recul et le
# point de sortie restent solidaires du châssis. L'art du Riffle touche les
# deux bords du PNG 1024 x 1024 : son pivot est à 239 px, ce qui redonne
# exactement la bouche et l'arrière du Laser. Les PNG laser des niveaux 2 à 5
# font 1440 x 720 ou 1376 x 768 (le niveau 1 est le même dessin en 746 x 373) ;
# les cinq nouveaux PNG font 1344 x 756. Le Riffle et l'ALIENGUN gardent l'art
# généré à partir du niveau 6.
const HD_TURRET_OVERRIDES := {
	10: {
		1: {
			"path": "res://assets/sprites/riffle1.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		2: {
			"path": "res://assets/sprites/riffle2.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		3: {
			"path": "res://assets/sprites/riffle3.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		4: {
			"path": "res://assets/sprites/riffle4.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
		5: {
			"path": "res://assets/sprites/riffle5.png",
			"visibleWidth": 60.0,
			"pivotX": 239.0,
			"dense": false,
		},
	},
	15: {
		1: {
			"path": "res://assets/sprites/newmodelelaserniveau1hd.png",
			"visibleWidth": 60.0,
			"pivotX": 196.0,
			"dense": false,
		},
		2: {
			"path": "res://assets/sprites/laserniveau2.png",
			"visibleWidth": 60.0,
			"pivotX": 378.0,
			"dense": true,
		},
		3: {
			"path": "res://assets/sprites/laserniveau3.png",
			"visibleWidth": 60.0,
			"pivotX": 397.0,
			"dense": true,
		},
		4: {
			"path": "res://assets/sprites/laserniveau4.png",
			"visibleWidth": 60.0,
			"pivotX": 365.0,
			"dense": true,
		},
		5: {
			"path": "res://assets/sprites/laserniveau5.png",
			"visibleWidth": 60.0,
			"pivotX": 366.0,
			"dense": true,
		},
		# Niveaux 6 à 10 fournis : même empreinte de 60 px et même bouche que
		# les niveaux précédents. Le pivot est déduit de l'empreinte opaque
		# pour que la bouche reste exactement à 46 px du pivot, comme le canon
		# longue portée des niveaux 2 à 5.
		6: {
			"path": "res://assets/sprites/laser6.png",
			"visibleWidth": 60.0,
			"dense": true,
		},
		7: {
			"path": "res://assets/sprites/laser7.png",
			"visibleWidth": 60.0,
			"dense": true,
		},
		8: {
			"path": "res://assets/sprites/laser8.png",
			"visibleWidth": 60.0,
			"dense": true,
		},
		9: {
			"path": "res://assets/sprites/laser9.png",
			"visibleWidth": 60.0,
			"dense": true,
		},
		10: {
			"path": "res://assets/sprites/laser10.png",
			"visibleWidth": 60.0,
			"dense": true,
		},
	},
	35: {
		# Sans `pivotX`, la bouche de la famille (46 px) déduit le pivot de
		# l'empreinte de chaque PNG : 235 px pour le niveau 1 (1007 px utiles),
		# 239 px pour les niveaux 2 à 5 (1024 px utiles).
		1: {"path": "res://assets/sprites/aliengun1.png"},
		2: {"path": "res://assets/sprites/aliengun2.png"},
		3: {"path": "res://assets/sprites/aliengun3.png"},
		4: {"path": "res://assets/sprites/aliengun4.png"},
		5: {"path": "res://assets/sprites/aliengun5.png"},
	},
}
## Nombre minimal de pixels opaques pour retenir une colonne ou une ligne de
## l'art fourni : écarte les reflets et pixels isolés du bord du PNG.
const HD_TURRET_DENSE_MIN_PIXELS := 8
## Empreinte et bouche communes aux tourelles HD fournies : l'art est
## dessiné à 60 px de large, bouche à 46 px du pivot. Une entrée sans
## `pivotX` déduit le pivot pour retrouver exactement ces deux valeurs.
const HD_TURRET_VISIBLE_WIDTH := 60.0
const HD_TURRET_MUZZLE := 46.0
## Nouvelles armes 60/61/62 : trois paliers d'art HD (niveaux 1-7, 8-14,
## 15-20) générés en vue de dessus (Gemini, 20 décembre 2026), fond vert
## détouré et largeur 512 px. Le chemin est déduit du préfixe ; le pivot reste
## calculé depuis l'empreinte pour garder la bouche à `HD_TURRET_MUZZLE`.
const NEW_TURRET_SPECS := {
	60: {"prefix": "railgun", "base": 37, "seed": 6100},
	61: {"prefix": "scatter", "base": 37, "seed": 6101},
	62: {"prefix": "tesla", "base": 37, "seed": 6102},
}
## Module.getNew fixe `r = 4.71238898` sur chaque module : le hangar doit
## tourner l'art exactement comme le jeu (GameView.MODULE_ART_ROTATION).
const MODULE_ART_ROTATION := -PI / 2.0
## Ship.addEngine : plaque 79 à midX -27, flamme 119 à midX -43. Le port
## remonte les deux de 3 px : le réacteur pendait sous la coque.
## La plaque `Ship_engine` (8 x 32) fait 4 px le long de l'axe de poussée, et
## l'art visible de la flamme `Module_eng_fire` occupe 24 des 25 colonnes de
## sa texture : son bord visible (dernière colonne alpha > 0,05) est à 11,5 px
## du centre. L'original compensait la rétraction avec `midX` (-43 -> -38) pour
## garder la flamme collée à la buse ; on cale directement ce bord sur celui
## de la plaque, ce qui donne le contact à toutes les frames.
const FLAME_PLATE_HALF := 4.0
const FLAME_ART_HALF := 11.5
const ENGINE_PLATE_OFFSET := Vector2(-24, 0)
## Timeline de la flamme (`Data/objects.json`, objet `engine`, enfant `f`) :
## sept keyframes linéaires sur 59 frames, puis bouclage. La pulsation est
## asymétrique (deux creux par cycle, 0,8 puis 0,58).
const FLAME_CYCLE := 59.0
const FLAME_SCALE_KEYS := [
	Vector2(0.0, 0.99), Vector2(10.0, 0.8), Vector2(20.0, 0.99),
	Vector2(29.0, 0.58), Vector2(38.0, 0.99), Vector2(49.0, 0.8),
	Vector2(59.0, 0.99),
]


static var _textures: Dictionary = {}

## Nébuleuses fournies. Elles remplacent l'ancien fond étoilé teinté par le
## seed : chaque niveau utilise UNE SEULE nébuleuse, choisie par son numéro, et
## la vue la copie en grille - les textures sont seamless, donc aucun raccord
## ne se voit. La taille d'affichage est unique pour que les 4096 px et les
## 1024 px couvrent la même surface à l'écran.
const NEBULA_PATHS := [
	"res://assets/sprites/nebula2.png",
	"res://assets/sprites/nebula3.png",
	"res://assets/sprites/nebula5.png",
	"res://assets/sprites/nebula6.png",
	"res://assets/sprites/nebula7.png",
	"res://assets/sprites/nebula8.png",
	"res://assets/sprites/nebula9.png",
	"res://assets/sprites/Nebula Aqua-Pink.png",
	"res://assets/sprites/Nebula Blue.png",
	"res://assets/sprites/Nebula Red.png",
]
## 512 px affichés : trois colonnes et trois lignes couvrent les 820 x 480.
const NEBULA_TILE_SIZE := 512.0
static var _nebula_textures: Dictionary = {}
static var _generated: Dictionary = {}
static var _gun_geometry: Dictionary = {}
# Player.recreateTextures : dix roquettes générées à la suite avec Random.seed(7).
static var _rocket_art: Array = []
static var _font: FontFile = null
static var _font_attempted := false
static var _base_override: Texture2D = null
static var _base_override_attempted := false
static var _level_bases: Dictionary = {}
static var _alien_base_override: Texture2D = null
static var _alien_base_attempted := false
static var _dead_override: Texture2D = null
static var _dead_override_attempted := false
static var _cabin_override: Texture2D = null
static var _cabin_override_attempted := false
static var _hd_turret_textures: Dictionary = {}
static var _hd_turret_texture_attempted: Dictionary = {}
static var _hd_turret_metrics_cache: Dictionary = {}
static var _hd_sprite_textures: Dictionary = {}
static var _hd_button_textures: Dictionary = {}
static var _fuel_tanks: Dictionary = {}
static var _shield_textures: Dictionary = {}
static var _shield_texture_attempted: Dictionary = {}
static var _protoshield_textures: Dictionary = {}
static var _protoshield_texture_attempted: Dictionary = {}
static var _grabber_textures: Dictionary = {}
static var _hd_enemy_textures: Dictionary = {}


static func flame_scale_x(frame: float) -> float:
	return _flame_key(FLAME_SCALE_KEYS, frame)


static func flame_offset(scale_x: float) -> float:
	## Distance entre le centre de la plaque et celui de la flamme pour que le
	## bord visible de la flamme touche la plaque : plus elle se rétracte, plus
	## elle se rapproche de la buse au lieu de rétrécir sur place.
	return FLAME_PLATE_HALF + FLAME_ART_HALF * scale_x


static func flame_center_x(scale_x: float) -> float:
	## Centre de la flamme sur l'axe de poussée, par rapport au centre du
	## module : son bord visible reste collé à la plaque à toutes les frames.
	return ENGINE_PLATE_OFFSET.x - flame_offset(scale_x)


static func _flame_key(keys: Array, frame: float) -> float:
	var phase := fposmod(frame, FLAME_CYCLE)
	for index in range(keys.size() - 1):
		var current: Vector2 = keys[index]
		var next: Vector2 = keys[index + 1]
		if phase < next.x:
			return lerpf(current.y, next.y, (phase - current.x) / (next.x - current.x))
	return float((keys[keys.size() - 1] as Vector2).y)


static func is_button_art(texture_name: String) -> bool:
	## Tous les PNG de boutons de l'APK partagent ces conventions de nom.
	var lower := texture_name.to_lower()
	return lower.begins_with("btn_") or lower.contains("_btn") \
		or lower.ends_with("btn") or lower.contains("ui_resume") \
		or lower.contains("pic_button") or lower.contains("ui_cryg") \
		or lower.contains("ui_cryr") or lower.contains("ui_cryy") \
		or lower.contains("ui_m_settings") or lower.contains("ui_mm_info") \
		or lower.contains("pic_add")


static func display_size(texture: Texture2D) -> Vector2:
	## Les PNG HD rapportent leur taille logique (celle de l'APK) pour que les
	## écrans continuent de dessiner les boutons à leur taille d'origine.
	if texture != null and texture.has_meta("logical_size"):
		return texture.get_meta("logical_size")
	return texture.get_size() if texture != null else Vector2.ZERO


static func _make_hd_texture(image: Image, logical_size: Vector2) -> Texture2D:
	## Prépare une image HD (mipmaps, décompression) et lui attache sa taille
	## logique. Point unique pour les corps et les sprites ré-exportés.
	var prepared := image.duplicate()
	if prepared.is_compressed():
		prepared.decompress()
	if not prepared.has_mipmaps():
		prepared.generate_mipmaps()
	var result := ImageTexture.create_from_image(prepared)
	result.set_meta("logical_size", logical_size)
	return result


static func hd_enemy_texture(animation_id: int) -> Texture2D:
	## Texture HD 8x du corps, avec l'empreinte logique de la petite frame.
	## Mipmaps activés : les aliens sont souvent dessinés en dessous de la
	## résolution source (8x), ce qui évite le scintillement en mouvement.
	if not GeneratorAssets.has_hd_enemy(animation_id):
		return null
	var logical_size := GeneratorAssets.enemy_logical_size(animation_id)
	if logical_size == Vector2.ZERO:
		return null
	var key := "%d" % animation_id
	if _hd_enemy_textures.has(key):
		return _hd_enemy_textures[key] as Texture2D
	var image := GeneratorAssets.hd_enemy_image(animation_id)
	if image == null:
		return null
	var result := _make_hd_texture(image, logical_size)
	_hd_enemy_textures[key] = result
	return result


static func hd_button_path(sprite_dir: String, frame: int) -> String:
	return "res://assets/sprites/hd_buttons/%s/%d.png" % [sprite_dir, frame + 1]


static func hd_sprite_path(sprite_dir: String, frame: int) -> String:
	## Images ré-exportées en HD (aliens, planètes, membres) : même
	## arborescence de sprite que les frames FFDec d'origine.
	return "res://assets/sprites/hd/%s/%d.png" % [sprite_dir, frame + 1]


static func hd_sprite_texture(sprite_dir: String, frame: int,
		logical_size: Vector2) -> Texture2D:
	## Texture HD avec son empreinte logique. Retourne null si ce sprite n'a
	## pas de version HD : l'appelant garde alors la frame FFDec 1x.
	## Seul propriétaire des textures HD des scènes, bordures de décor
	## comprises (étoiles, grille et ligne de carte) : `SceneView` n'a
	## aucune exception par scène.
	if sprite_dir.is_empty():
		return null
	var key := "%s:%d" % [sprite_dir, frame]
	if _hd_sprite_textures.has(key):
		return _hd_sprite_textures[key] as Texture2D
	var path := hd_sprite_path(sprite_dir, frame)
	if not ResourceLoader.exists(path):
		_hd_sprite_textures[key] = null
		return null
	var source := App.load_texture(path)
	if source == null:
		_hd_sprite_textures[key] = null
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		_hd_sprite_textures[key] = null
		return null
	var result := _make_hd_texture(image, logical_size)
	_hd_sprite_textures[key] = result
	return result


static func nebula_index(key: int) -> int:
	## Une nébuleuse par clé de décor, sans trou : la vue de jeu passe le
	## numéro de niveau, la fiche de planète la graine du niveau. La clé fait
	## le tour de la table, donc une même clé retrouve toujours la même image.
	if key < 0 or NEBULA_PATHS.is_empty():
		return 0
	return key % NEBULA_PATHS.size()


static func nebula_path(key: int) -> String:
	return NEBULA_PATHS[nebula_index(key)]


static func nebula_art(key: int) -> Texture2D:
	## Texture de la nébuleuse de cette clé, telle quelle. La réduction à la
	## taille de tuile est faite une fois par la vue, pas ici : `nebula_art`
	## renvoie la source.
	var index := nebula_index(key)
	if _nebula_textures.has(index):
		return _nebula_textures[index] as Texture2D
	var loaded := App.load_texture(nebula_path(key))
	_nebula_textures[index] = loaded
	return loaded


static func hd_button_texture(sprite_dir: String, frame: int,
		logical_size: Vector2) -> Texture2D:
	## Cache statique : sans lui, chaque nouvel écran relisait le PNG, le
	## décompressait, générait ses mipmaps et recréait une ImageTexture (donc
	## un envoi GPU) pour chaque bouton à chaque bascule.
	if not is_button_art(sprite_dir):
		return null
	var key := "%s:%d:%.2fx%.2f" % [sprite_dir, frame, logical_size.x, logical_size.y]
	if _hd_button_textures.has(key):
		return _hd_button_textures[key] as Texture2D
	var path := hd_button_path(sprite_dir, frame)
	if not ResourceLoader.exists(path):
		_hd_button_textures[key] = null
		return null
	var source := App.load_texture(path)
	if source == null:
		_hd_button_textures[key] = null
		return null
	var image := source.get_image()
	if image == null or image.is_empty():
		_hd_button_textures[key] = null
		return null
	var result := _make_hd_texture(image, logical_size)
	_hd_button_textures[key] = result
	return result


static func texture(animation_id: int, frame: int = 0) -> Texture2D:
	# Clé entière (sans allocation) pour le cas courant ; repli sur la clé
	# chaîne historique si la frame sort de la plage encodée.
	var key: Variant = animation_id * 4096 + frame \
		if frame >= 0 and frame < 4096 else "%d:%d" % [animation_id, frame]
	if _textures.has(key):
		return _textures[key] as Texture2D
	if frame == 0 and animation_id in [26,31,35,43]:
		var family := [26,31,35,43].find(animation_id)
		var filename := "res://assets/sprites/terrain/strata_%d.png" % family
		if ResourceLoader.exists(filename):
			var terrain := load(filename) as Texture2D
			if terrain != null:
				var hd := _make_hd_texture(terrain.get_image(),Vector2(512,768))
				hd.set_meta("terrain_banks",6)
				_textures[key] = hd
				return hd
	if GeneratorAssets.has_hd_enemy(animation_id):
		var hd_enemy := hd_enemy_texture(animation_id)
		if hd_enemy != null:
			_textures[key] = hd_enemy
			return hd_enemy
	if animation_id == 44 and frame == 0:
		var base_override := _base_override_texture()
		if base_override != null:
			_textures[key] = base_override
			return base_override
	if animation_id == 55 and frame == 0:
		var alien_base_override := _alien_base_override_texture()
		if alien_base_override != null:
			_textures[key] = alien_base_override
			return alien_base_override
	if animation_id == 182 and frame == 0:
		var cabin_override := _cabin_override_texture()
		if cabin_override != null:
			_textures[key] = cabin_override
			return cabin_override
	# Module_dead n'a qu'une image upscalée : elle sert pour les quatre images
	# de la séquence de destruction.
	if animation_id == 81:
		var dead_override := _dead_override_texture()
		if dead_override != null:
			_textures[key] = dead_override
			return dead_override
	var data := DataStore.get_texture(animation_id)
	var sprite := _dict(data.get("sprite", {}))
	if sprite.is_empty() or int(sprite.get("frames", 0)) <= 0:
		_textures[key] = null
		return null
	var sprite_size := _array_from(sprite.get("size", []))
	var logical_size := Vector2(
		float(sprite_size[0]) if sprite_size.size() > 0 else 0.0,
		float(sprite_size[1]) if sprite_size.size() > 1 else 0.0)
	var hd_sprite := hd_sprite_texture(str(sprite.get("dir", "")), frame,
		logical_size)
	if hd_sprite != null:
		_textures[key] = hd_sprite
		return hd_sprite
	var hd_button := hd_button_texture(str(sprite.get("dir", "")), frame, logical_size)
	if hd_button != null:
		_textures[key] = hd_button
		return hd_button
	var index := clampi(frame, 0, int(sprite["frames"]) - 1) + 1
	var path := "%s/%s/%d.png" % [App.SPRITE_DIR, str(sprite["dir"]), index]
	var image_texture := App.load_texture(path)
	if image_texture == null:
		_textures[key] = null
		return null
	_textures[key] = image_texture
	return image_texture


static func _base_override_texture() -> Texture2D:
	## Niveau 1 : même traitement que les châssis 2 à 10, source 312×312
	## réduite à 156×150 (3× l'empreinte FFDec) avec mipmaps.
	if _base_override_attempted:
		return _base_override
	_base_override_attempted = true
	# Pas de mipmaps sur la source 312×312 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la texture à sa taille finale.
	var image := _override_image(BASE_OVERRIDE_PATH, false, false)
	if image != null:
		if image.get_size() != BASE_LEVEL_TEXTURE_SIZE:
			image.resize(BASE_LEVEL_TEXTURE_SIZE.x, BASE_LEVEL_TEXTURE_SIZE.y,
				Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_base_override = ImageTexture.create_from_image(image)
	return _base_override


static func _alien_base_override_texture() -> Texture2D:
	if _alien_base_attempted:
		return _alien_base_override
	_alien_base_attempted = true
	# Pas de mipmaps sur la source 1024×1024 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la coque à sa taille finale.
	var image := _override_image(ALIEN_BASE_OVERRIDE_PATH, false, false)
	if image != null:
		if image.get_size() != ALIEN_BASE_CACHE_SIZE:
			image.resize(ALIEN_BASE_CACHE_SIZE.x, ALIEN_BASE_CACHE_SIZE.y,
				Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_alien_base_override = ImageTexture.create_from_image(image)
	return _alien_base_override


static func _level_base_texture(level: int) -> Texture2D:
	## Châssis modulaire de niveau 1 à 10.
	## Les modules fabriqués (type 50) montent au niveau 38 : faute d'art
	## au-delà de 10, ils gardent le châssis du niveau 10.
	if level < BASE_LEVEL_MIN:
		return _base_override_texture()
	var index := clampi(level, BASE_LEVEL_MIN, BASE_LEVEL_MAX)
	if _level_bases.has(index):
		return _level_bases[index] as Texture2D
	# Pas de mipmaps sur la source 312×312 : elles seraient jetées par le
	# redimensionnement. On les génère une fois la texture à sa taille finale.
	var image := _override_image(BASE_LEVEL_PATH % index, false, false)
	var base: Texture2D = null
	if image != null:
		if image.get_size() != BASE_LEVEL_TEXTURE_SIZE:
			image.resize(BASE_LEVEL_TEXTURE_SIZE.x, BASE_LEVEL_TEXTURE_SIZE.y,
				Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		base = ImageTexture.create_from_image(image)
	_level_bases[index] = base
	return base


static func _dead_override_texture() -> Texture2D:
	if _dead_override_attempted:
		return _dead_override
	_dead_override_attempted = true
	var image := _override_image(DEAD_OVERRIDE_PATH)
	if image != null:
		_dead_override = ImageTexture.create_from_image(image)
	return _dead_override


static func _cabin_override_texture() -> Texture2D:
	if _cabin_override_attempted:
		return _cabin_override
	_cabin_override_attempted = true
	var image := _override_image(CABIN_OVERRIDE_PATH, true)
	if image != null:
		_cabin_override = ImageTexture.create_from_image(image)
	return _cabin_override


static func _hd_turret_spec(type_id: int, level: int) -> Dictionary:
	## Entrée complétée avec les valeurs de la famille : largeur visible,
	## mode dense et pivot. Un `pivotX` absent vaut -1 et sera déduit de
	## l'empreinte du PNG pour retrouver la bouche de `HD_TURRET_MUZZLE`.
	var by_level: Variant = HD_TURRET_OVERRIDES.get(type_id, {})
	if typeof(by_level) != TYPE_DICTIONARY or (by_level as Dictionary).is_empty():
		return _new_turret_spec(type_id, level)
	var value: Variant = (by_level as Dictionary).get(level, {})
	if typeof(value) != TYPE_DICTIONARY:
		return _new_turret_spec(type_id, level)
	var spec := (value as Dictionary).duplicate()
	if not spec.has("path"):
		return _new_turret_spec(type_id, level)
	if not spec.has("visibleWidth"):
		spec["visibleWidth"] = HD_TURRET_VISIBLE_WIDTH
	if not spec.has("dense"):
		spec["dense"] = false
	if not spec.has("pivotX"):
		spec["pivotX"] = -1.0
	return spec


static func _new_turret_spec(type_id: int, level: int) -> Dictionary:
	## Art des nouvelles armes : un PNG par palier (1-7, 8-14, 15-20).
	if not NEW_TURRET_SPECS.has(type_id) or level < 1 or level > 20:
		return {}
	var info: Dictionary = NEW_TURRET_SPECS[type_id]
	var tier: int = TURRET_KIT.tier_for_level(level)
	return {
		"path": "res://assets/sprites/%s_tier%d.png" % [str(info["prefix"]), tier],
		"visibleWidth": HD_TURRET_VISIBLE_WIDTH,
		"dense": true,
		"pivotX": -1.0,
	}


static func hd_turret_art_path(type_id: int, level: int) -> String:
	## Chemin du PNG fourni pour une arme et un niveau (vide si aucun).
	return str(_hd_turret_spec(type_id, level).get("path", ""))


static func hd_turret_art_texture(type_id: int, level: int) -> Texture2D:
	## Art fourni d'un niveau pour une arme. Le chargement direct du PNG évite
	## de dépendre du cache .ctex en développement ; l'export retombe sur la
	## texture importée, comme pour la base et la cabine personnalisées.
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_textures.has(key):
		return _hd_turret_textures[key] as Texture2D
	if _hd_turret_texture_attempted.has(key):
		return null
	_hd_turret_texture_attempted[key] = true
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return null
	var image := _override_image(str(spec["path"]))
	var texture: Texture2D = null
	if image != null:
		texture = ImageTexture.create_from_image(image)
	_hd_turret_textures[key] = texture
	return texture


static func hd_turret_art_metrics(type_id: int, level: int) -> Dictionary:
	var key := "%d:%d" % [type_id, level]
	if _hd_turret_metrics_cache.has(key):
		return (_hd_turret_metrics_cache[key] as Dictionary).duplicate()
	var spec := _hd_turret_spec(type_id, level)
	if spec.is_empty():
		return {}
	var metrics := _hd_turret_metrics(hd_turret_art_texture(type_id, level),
		float(spec["visibleWidth"]), float(spec["pivotX"]), bool(spec["dense"]))
	if not metrics.is_empty():
		_hd_turret_metrics_cache[key] = metrics
	return metrics.duplicate()


static func _hd_turret_metrics(texture: Texture2D, visible_width: float,
		pivot_x: float, dense: bool) -> Dictionary:
	## Géométrie d'une tourelle fournie, exprimée dans le repère du canon
	## orienté vers la droite : `layerOffset` place le pivot sur le module,
	## `muzzle` donne la distance du bout du canon et `rear` l'arrière de la
	## coque. Les valeurs sont déduites des pixels opaques du PNG, pas d'une
	## constante qui pourrait diverger de l'image livrée. `dense` écarte les
	## colonnes et lignes isolées que `get_used_rect` conserverait. Un
	## `pivot_x` négatif cale la bouche sur `HD_TURRET_MUZZLE`.
	if texture == null:
		return {}
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {}
	var used := _dense_used_rect(image) if dense else image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return {}
	var scale_value := visible_width / float(used.size.x)
	var pivot := Vector2(pivot_x, used.get_center().y)
	if pivot_x < 0.0:
		# `pivotX` absent : la bouche de la famille fixe le pivot.
		pivot.x = float(used.end.x) - HD_TURRET_MUZZLE / scale_value
	var center := Vector2(texture.get_width(), texture.get_height()) * 0.5
	return {
		"texture": texture,
		"used": used,
		"pivot": pivot,
		"scale": scale_value,
		"layerOffset": (center - pivot) * scale_value,
		"muzzle": (used.end.x - pivot.x) * scale_value,
		"rear": (used.position.x - pivot.x) * scale_value,
		"visibleWidth": float(used.size.x) * scale_value,
		"visibleHeight": float(used.size.y) * scale_value,
	}


static func _dense_used_rect(image: Image,
		min_pixels: int = HD_TURRET_DENSE_MIN_PIXELS) -> Rect2i:
	## Rectangle des pixels opaques en écartant les colonnes et les lignes qui
	## n'en portent pas au moins `min_pixels` : un reflet isolé ne doit pas
	## déplacer la bouche ni l'échelle de l'art.
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return Rect2i()
	var source := image
	if source.get_format() != Image.FORMAT_RGBA8:
		source = image.duplicate()
		source.convert(Image.FORMAT_RGBA8)
	var data := source.get_data()
	if data.size() < width * height * 4:
		return image.get_used_rect()
	var columns := PackedInt32Array()
	columns.resize(width)
	var rows := PackedInt32Array()
	rows.resize(height)
	for y in range(height):
		var row_offset := y * width * 4
		for x in range(width):
			if data[row_offset + x * 4 + 3] > 12:
				columns[x] += 1
				rows[y] += 1
	var min_x := -1
	var max_x := -1
	for x in range(width):
		if columns[x] >= min_pixels:
			if min_x < 0:
				min_x = x
			max_x = x
	var min_y := -1
	var max_y := -1
	for y in range(height):
		if rows[y] >= min_pixels:
			if min_y < 0:
				min_y = y
			max_y = y
	if min_x < 0 or max_x < min_x or min_y < 0 or max_y < min_y:
		return image.get_used_rect()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


static func uses_hd_turret_art(module: ShipModule) -> bool:
	## Vrai quand `HD_TURRET_OVERRIDES` (armes d'origine) ou `NEW_TURRET_SPECS`
	## (armes 60/61/62, paliers 1-7/8-14/15-20) fournit un PNG pour ce niveau.
	return module != null and not _hd_turret_spec(module.type_id, module.level).is_empty()


static func hd_turret_override_metrics(module: ShipModule) -> Dictionary:
	## Géométrie de l'art fourni pour ce niveau ; vide si aucun PNG n'est
	## déclaré dans `HD_TURRET_OVERRIDES`.
	if not uses_hd_turret_art(module):
		return {}
	return hd_turret_art_metrics(module.type_id, module.level)


static func _override_image(path: String, trim := false, mipmaps := true) -> Image:
	var image: Image = null
	# En développement, lire le PNG source évite de dépendre du cache .ctex
	# s'il n'a pas encore été réimporté. Dans un export, le fichier source
	# n'est pas dans le PCK : on retombe sur la texture importée.
	var absolute := App.absolute_path(path)
	if FileAccess.file_exists(absolute):
		image = Image.load_from_file(absolute)
	if image == null or image.is_empty():
		var imported := App.load_texture(path)
		if imported != null:
			image = imported.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	# Le PNG de la cabine garde une marge transparente : on ne garde que la
	# zone utile pour la caler sur celle du sprite FFDec.
	if trim:
		var used := image.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			image = image.get_region(used)
	# La texture reste en haute résolution ; c'est la couche de dessin qui
	# l'échelle à la taille du sprite. Les mipmaps évitent l'aliasing ; les
	# châssis par niveau, réduits après chargement, les demandent plus tard.
	if mipmaps and not image.has_mipmaps():
		image.generate_mipmaps()
	return image


static func _base_scale_for(base_texture: Texture2D) -> Vector2:
	return _texture_scale(base_texture, BASE_TEXTURE_SIZE)


static func base_draw_scale() -> Vector2:
	return _base_scale_for(texture(44, 0))


static func cabin_draw_scale() -> Vector2:
	return _texture_scale(texture(182, 0), CABIN_TEXTURE_SIZE)


static func dead_draw_scale() -> Vector2:
	return _texture_scale(texture(81, 0), DEAD_TEXTURE_SIZE)


static func _texture_scale(value: Texture2D, target: Vector2i) -> Vector2:
	if value == null:
		return Vector2.ONE
	var size := value.get_size()
	if size.x <= 0.0 or size.y <= 0.0:
		return Vector2.ONE
	return Vector2(float(target.x), float(target.y)) / size


static func layer_pose(offset: Vector2, rotation: float) -> Dictionary:
	## Position et rotation d'une couche dans le repère du module tourné.
	return {
		"offset": offset.rotated(MODULE_ART_ROTATION),
		"rotation": MODULE_ART_ROTATION + rotation,
	}


static func draw_thumbnail(canvas, center: Vector2, layers: Array, max_scale: float,
		side: float, alpha: float = 1.0) -> void:
	# Le pivot de tir n'est pas le centre visuel. Calculer le rectangle de
	# toutes les couches après rotation pour cadrer aussi les canons longs.
	var bounds := Rect2()
	for layer in layers:
		var texture: Texture2D = layer.get("texture")
		if texture == null:
			continue
		var pose := layer_pose(layer.get("offset", Vector2.ZERO), layer.get("rotation", 0.0))
		var transform := Transform2D(pose.rotation, layer.get("scale", Vector2.ONE), 0.0, pose.offset)
		var size := display_size(texture)
		var rect := transform * Rect2(-size * 0.5, size)
		bounds = bounds.merge(rect) if bounds.has_area() else rect
	if bounds.has_area():
		var factor := minf(max_scale, side / maxf(bounds.size.x, bounds.size.y))
		draw_layers(canvas, center - bounds.get_center() * factor, layers, factor, alpha)


static func draw_layers(canvas, center: Vector2, layers: Array,
		factor: float = 1.0, alpha: float = 1.0, stowed: bool = false) -> void:
	## Dessine les couches d'un module autour de `center` à l'échelle `factor`
	## (offsets compris), même règle que Module.getNew : rotation -90° puis
	## décalage de couche tourné. Utilisé par le hangar, l'atelier de craft, la
	## boutique et l'atelier d'inspection, pour qu'ils ne puissent pas diverger.
	## Les couches sont statiques : les drones des grappins 2-3 n'ont aucune
	## flamme au repos, la flamme n'existe qu'en vol (`GameView`).
	for value in layers:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var layer: Dictionary = value
		var texture: Texture2D = layer.get("texture", null)
		if texture == null:
			continue
		var offset: Vector2 = layer.get("offset", Vector2.ZERO)
		var scale_value: Vector2 = layer.get("scale", Vector2.ONE) * factor
		# Au garage, le fût est rentré si une autre pièce occupe la case avant.
		# Son pivot est conservé. Le plan partagé reste inchangé.
		if stowed and layer.get("barrel", false) and offset.x>12.0:
			scale_value.x *= 12.0 / offset.x
			offset.x = 12.0
		var pose := layer_pose(offset, float(layer.get("rotation", 0.0)))
		var size := display_size(texture)
		canvas.draw_set_transform(center + (pose["offset"] as Vector2) * factor,
			float(pose["rotation"]), scale_value)
		canvas.draw_texture_rect(texture, Rect2(-size / 2.0, size), false,
			Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func draw_fuel_fill(canvas: CanvasItem, center: Vector2, layer: Dictionary,
		factor: float = 1.0, alpha: float = 1.0, ratio: float = 1.0) -> void:
	## Dessine le liquide d'un réservoir. La texture est déjà masquée sur le
	## verre ; on n'en dessine que la tranche comprise entre le fond du tube et
	## le niveau courant, donc le liquide ne peut ni déborder ni monter au-delà
	## du verre. `ratio` vaut 1 pour un réservoir plein et 0 pour un vide.
	var texture: Texture2D = layer.get("texture", null)
	if texture == null:
		return
	var texture_height := float(texture.get_height())
	var tube_top := float(layer.get("tubeTop", 0))
	var tube_bottom := float(layer.get("tubeBottom", texture_height))
	if tube_bottom <= tube_top or texture_height <= 0.0:
		return
	var cutoff := lerpf(tube_bottom, tube_top, clampf(ratio, 0.0, 1.0))
	if cutoff >= texture_height - 0.001:
		return
	cutoff = clampf(cutoff, 0.0, texture_height)
	var size: Vector2 = texture.get_size()
	var local_scale: float = size.y / texture_height
	var offset: Vector2 = layer.get("offset", Vector2.ZERO)
	var scale_value: Vector2 = layer.get("scale", Vector2.ONE) * factor
	var pose := layer_pose(offset, float(layer.get("rotation", 0.0)))
	var source := Rect2(0.0, cutoff, float(texture.get_width()),
		texture_height - cutoff)
	var destination := Rect2(-size.x / 2.0,
		-size.y / 2.0 + cutoff * local_scale, size.x, size.y - cutoff * local_scale)
	canvas.draw_set_transform(center + (pose["offset"] as Vector2) * factor,
		float(pose["rotation"]), scale_value)
	canvas.draw_texture_rect_region(texture, destination, source,
		Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func rocket_art(level: int, with_fire: bool) -> Texture2D:
	## Rocket.frame = (niveau - 1) * 2 + 1 pour le projectile (avec feu) ; le
	## module du hangar utilise l'image paire, sans feu. Les 20 niveaux
	## utilisent leur PNG HD fourni ; au-delà, le niveau 20 est réutilisé
	## (l'original ne génère que dix trames). La flamme des niveaux 2 à 20 est
	## un calque séparé (`rocket_flame_art`) dessiné par GameView.
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	var custom := rocket_level_art(art_level)
	if custom != null:
		return custom
	var frames := _rocket_frames()
	if frames.is_empty():
		return null
	var key := "rocket:%d:%s" % [level, with_fire]
	if _textures.has(key):
		return _textures[key] as Texture2D
	var entry: Dictionary = frames[clampi(level - 1, 0, frames.size() - 1)]
	var image: Image = entry.get("image" if with_fire else "baseImage", null)
	if image == null:
		return null
	var result := ImageTexture.create_from_image(image)
	_textures[key] = result
	return result


static func _rocket_frames() -> Array:
	if not _rocket_art.is_empty():
		return _rocket_art
	var rng := AS3Random.new(7)
	for index in range(10):
		var generated := TG.generate_rocket(index, 7, true, rng)
		if generated.is_empty():
			break
		_rocket_art.append(generated)
	return _rocket_art


static func rocket_base_art(level: int = 1) -> Texture2D:
	## Boîtier du lance-roquettes : 20 variantes HD progressives (niveau 1 =
	## roquette_base.png, niveaux 2 à 20 = roquette_base2..20.png).
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	if art_level == 1:
		return _rocket_override("rocket_base", ROCKET_BASE_OVERRIDE_PATH,
			ROCKET_BASE_TEXTURE_SIZE)
	return _rocket_override("rocket_base%d" % art_level,
		ROCKET_BASE_LEVEL_PATH % art_level, ROCKET_BASE_TEXTURE_SIZE)


static func rocket_level_art(level: int) -> Texture2D:
	## Roquette HD fournie pour ce niveau (1 à 20) ; null hors de cette plage
	## ou si le PNG manque.
	if level < ROCKET_LEVEL_MIN or level > ROCKET_LEVEL_MAX:
		return null
	return _rocket_override("rocket_level%d" % level,
		ROCKET_LEVEL_PATH % level, Vector2i.ZERO)


static func rocket_flame_art() -> Texture2D:
	## Flamme HD du projectile, dessinée derrière la roquette par GameView.
	return _rocket_override("rocket_flame", ROCKET_FLAME_PATH, Vector2i.ZERO)


static func rocket_uses_hd_art(level: int) -> bool:
	## Vrai quand le PNG HD du niveau est disponible ; le repli généré
	## contient déjà sa propre flamme dans `with_fire`.
	return rocket_level_art(clampi(level, ROCKET_LEVEL_MIN,
		ROCKET_LEVEL_MAX)) != null


static func rocket_has_flame(level: int) -> bool:
	## Le PNG du niveau 1 n'a pas de flamme ; les niveaux 2 à 20 en ont une.
	## Le calque séparé n'est dessiné que pour l'art HD et si sa texture existe.
	return level > 1 and rocket_uses_hd_art(level) and rocket_flame_art() != null


static func rocket_tail_anchor(level: int) -> float:
	## Position de la sortie de tuyère dans la texture recadrée (pixels source
	## depuis le bord gauche). Table mesurée sur les 20 PNG HD du kit.
	var art_level := clampi(level, ROCKET_LEVEL_MIN, ROCKET_LEVEL_MAX)
	return float(ROCKET_TAIL_ANCHORS[art_level - 1])


static func rocket_module_width() -> int:
	## Largeur dessinée de la roquette chargée : 30/32 de la longueur du
	## boîtier (30 px sur 32 px), pour rester bien visible entre les rails.
	return int(round(float(ROCKET_BASE_TEXTURE_SIZE.x) * ROCKET_MODULE_LENGTH_RATIO))


static func rocket_module_size(level: int) -> Vector2:
	## Empreinte cible de l'enfant `rocket` : même image que le projectile
	## (sans feu), réduite pour tenir dans le canal du boîtier. Dans l'original,
	## Module_rock (20 px) est plus court que ModuleT_rocket (24 px) ; ici le
	## boîtier fait 32 px de long, donc la roquette fait 30 x 7 à 30 x 10 selon
	## le PNG HD (30 x 7 au niveau 1, 30 x 15 pour le repli généré).
	var full := rocket_art(level, false)
	if full == null:
		return Vector2.ZERO
	var source_size := full.get_size()
	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return source_size
	var target_width := rocket_module_width()
	var target_height := maxi(1, int(round(
		float(target_width) * source_size.y / source_size.x)))
	return Vector2(target_width, target_height)


static func rocket_module_source_size(level: int) -> Vector2:
	## Taille réelle de la texture source, haute résolution comprise.
	var full := rocket_art(level, false)
	if full == null:
		return Vector2.ZERO
	return full.get_size()


static func rocket_module_draw_scale(level: int) -> Vector2:
	## Échelle qui ramène la texture HAUTE RÉSOLUTION à la largeur du module :
	## le dessin garde le détail du PNG au lieu d'une image déjà réduite.
	var source_size := rocket_module_source_size(level)
	if source_size.x <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (float(rocket_module_width()) / source_size.x)


static func rocket_hd_factor(level: int) -> float:
	## Facteur de conversion pour le projectile en vol : son échelle est
## calibrée sur la largeur de référence, or la texture est maintenant en
	## haute résolution. Sans ce facteur, une roquette HD mesurerait 996 px.
	var source_size := rocket_module_source_size(level)
	if source_size.x <= 0.0:
		return 1.0
	return float(ROCKET_PROJECTILE_REFERENCE_WIDTH) / source_size.x


static func rocket_module_art(level: int) -> Texture2D:
	## Enfant `rocket` du module : la texture source, HAUTE RÉSOLUTION. La
	## taille à l'écran est donnée par `rocket_module_draw_scale`, jamais
	## par un resize destructif au chargement.
	return rocket_art(level, false)


static func _rocket_override(key: String, path: String, target: Vector2i) -> Texture2D:
	var cache_key := "custom:" + key
	if _textures.has(cache_key):
		return _textures[cache_key] as Texture2D
	var image := _override_image(path, true, false)
	if image == null:
		_textures[cache_key] = null
		return null
	# target == Vector2i.ZERO : pas de réduction, on garde la haute résolution.
	if target != Vector2i.ZERO and image.get_size() != target:
		image.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(image)
	_textures[cache_key] = texture
	return texture


static func font() -> Font:
	if not _font_attempted:
		_font_attempted = true
		var loaded := load(FONT_PATH)
		if loaded is FontFile:
			_font = loaded as FontFile
	if _font != null:
		return _font
	return ThemeDB.fallback_font


static var _mounted := {}


static func mounted_layers(module: ShipModule, base_level: int) -> Array:
	## Composition commune en vol, dans les menus et dans le laboratoire.
	## Les planches sont partagées. Le plan retourné est en lecture seule.
	if module == null:
		return []
	var k := module.type_id
	var lv := module.level
	var key := _generated_key(module,base_level)
	if _mounted.has(key):
		return _mounted[key]
	var front := EQUIPMENT.texture(k,lv)
	if front == null:
		return module_layers(module,base_level)
	var layers := []
	_add_module_base(layers,base_level,55 if k==35 else 44)
	var upright := PI/2.0
	_add(layers,front,Vector2.ZERO,upright)
	var top: Dictionary = layers.back()
	top["kind"]="mount"
	if k>=5:
		var moving := EQUIPMENT.texture(k,lv,1)
		match k:
			5:
				# Même rectangle et même taille logique pour la jauge et le verre.
				_add_fuel_fill(layers,{"fill":moving,"scale":Vector2.ONE/3.0,"top":39,"bottom":117})
				_add(layers,EQUIPMENT.texture(k,lv,2),Vector2.ZERO,upright)
			20,40:
				_add(layers,moving,Vector2.ZERO,upright)
				layers.back()["rotor"]=true
			25:
				if lv<=3:
					var offsets := grabber_claw_offsets(lv)
					for i in range(offsets.size()):
						_add(layers,moving,offsets[i],0.0,Vector2.ONE,false,true,false,false,i)
				else:
					_add(layers,moving,Vector2.ZERO,upright)
					layers.back()["rotor"]=true
			30:
				_add(layers,moving,Vector2.ZERO,0.0,Vector2.ONE,true)
				_add_rocket_child(layers,EQUIPMENT.texture(k,lv,2))
			55,56,57:
				_add(layers,moving,Vector2.ZERO,upright,Vector2.ONE,false,false,false,true)
			_:
				var muzzle := float(gun_metrics(module).get("shootPoint",GameGun.SHOOT_POINT))
				_add(layers,moving,Vector2(muzzle*0.5,0),0.0,Vector2(muzzle/42.0,1.0),true)
				layers.back()["barrel"]=true
				_add(layers,EQUIPMENT.texture(k,lv,2),Vector2.ZERO,0.0,Vector2.ONE,true)
				layers.back()["pivot"]=true
	_mounted[key]=layers
	return layers


static func module_layers(module: ShipModule, base_level: int) -> Array:
	## Composition de secours des installations sans planches, et contrôle des sources.
	## `base_level` est toujours fourni explicitement : niveau global du vaisseau
	## pour les écrans de jeu, le hangar, la boutique, l'atelier de craft et
	## l'atelier des modules. Le châssis (baseniveau2..10.png) suit ce niveau de
	## base et jamais le niveau du module : améliorer le vaisseau ne monte ni ne
	## rétrograde les modules.
	if module == null:
		return []
	var generated_key := _generated_key(module, base_level)
	if _generated.has(generated_key):
		return (_generated[generated_key] as Array).duplicate()
	var layers: Array = []
	match module.type_id:
		0:
			# Cabine personnalisée : art droit, réduit à la zone utile du sprite.
			_add(layers, texture(182, 0), Vector2.ZERO, CABIN_ART_ROTATION,
				cabin_draw_scale())
		1, 2, 3:
			var cabin_level := clampi(module.level, 1, 20)
			var slot := DataStore.find_texture_id("cabin%d_l%d" % [module.type_id, cabin_level])
			var cabin := texture(slot) if slot >= 0 else null
			_add(layers, cabin if cabin != null else texture(195 + module.type_id))
		5, 20, 40:
			var fuel: Dictionary = {}
			if module.type_id == 5:
				fuel = fuel_tank_art(module.level)
				if fuel.is_empty():
					fuel = ART.tank(module.level)
			# Chaque famille de bouclier reçoit ses propres PNG fournis :
			# SHIELD 1-10, PROTOSHIELD 1-5. Le type 40 ne reprend jamais
			# l'art du type 20, et inversement.
			var shield_texture: Texture2D = shield_art(module.level) \
				if module.type_id == 20 else null
			var protoshield_texture: Texture2D = protoshield_art(module.level) \
				if module.type_id == 40 else null
			if not fuel.is_empty():
				# Le réservoir fourni est transparent : le châssis reste derrière,
				# puis un fond sombre et le liquide ambré masqués sur le verre,
				# et enfin l'image du réservoir. Le tout est tourné de +90° pour
				# rester debout après la rotation -90° des modules.
				_add_module_base(layers, base_level)
				var fuel_scale: Vector2 = fuel.get("scale", Vector2.ONE)
				var fuel_mask_scale: Vector2 = fuel.get("mask_scale", fuel_scale)
				_add(layers, fuel["backdrop"], Vector2.ZERO,
					FUEL_TANK_ART_ROTATION, fuel_mask_scale)
				_add_fuel_fill(layers, fuel)
				_add(layers, fuel["art"], Vector2.ZERO, FUEL_TANK_ART_ROTATION, fuel_scale)
			elif shield_texture != null:
				# Bouclier fourni : même châssis que les autres modules, contenu HD
				# du niveau à la place du ModuleT_shield généré.
				_add_module_base(layers, base_level)
				_add(layers, shield_texture, Vector2.ZERO, SHIELD_ART_ROTATION,
					shield_draw_scale(module.level))
			elif protoshield_texture != null:
				# Protobouclier fourni : même principe, avec son propre art.
				_add_module_base(layers, base_level)
				_add(layers, protoshield_texture, Vector2.ZERO,
					PROTOSHIELD_ART_ROTATION, protoshield_draw_scale(module.level))
			else:
				# Émetteurs avancés à six ou quatre pôles, selon la famille.
				_add_module_base(layers, base_level)
				_add(layers, ART.field(module.type_id, module.level), Vector2.ZERO, PI / 2.0)
		25:
			_add_module_base(layers, base_level)
			_add_grabber(layers, module)
		35:
			# Module.updateView : animation = 55 (Module_alienBase).
			_add_module_base(layers, base_level, 55)
			_add_gun(layers, module)
		30:
			# Le châssis de base reste en place ; le boîtier-berceau (rails de
			# lancement) se pose dessus et sert de sur-module : c'est lui qui
			# tourne avec la roquette, avec la même logique que les canons.
			var rocket_base := rocket_base_art(module.level)
			if rocket_base != null:
				_add_module_base(layers, base_level)
				_add(layers, rocket_base, Vector2.ZERO, 0.0, Vector2.ONE, true)
				var rocket := rocket_module_art(module.level)
				if rocket != null:
					_add_rocket_child(layers, rocket, rocket_module_draw_scale(module.level))
			else:
				# Sans le boîtier fourni, on garde le châssis et la roquette, sans
				# réintroduire une tourelle générée.
				_add_module_base(layers, base_level)
				var fallback_rocket := rocket_module_art(module.level)
				if fallback_rocket != null:
					_add_rocket_child(layers, fallback_rocket,
						rocket_module_draw_scale(module.level))
		10, 15, 36, 60, 61, 62:
			_add_module_base(layers, base_level)
			_add_gun(layers, module)
		50:
			# Le canon fabriqué peut atteindre le niveau 38. Seule la couronne
			# de son socle plafonne au niveau 20, le canon conserve ses stats,
			# son pivot et son orientation dynamique.
			_add_module_base(layers, base_level)
			var crown_slot := DataStore.find_texture_id("gun50_l%d" % clampi(module.level, 1, 20))
			if crown_slot >= 0:
				_add(layers, texture(crown_slot))
			_add_gun(layers, module)
		55, 56, 57:
			_add_module_base(layers, base_level)
			_add(layers, ART.ability(module.type_id, module.level), Vector2.ZERO, PI / 2.0,
				Vector2.ONE, false, false, false, true)
		_:
			_add_module_base(layers, base_level)
	# Les panneaux et les diodes de niveau appartiennent à la coque. Ils
	# restent sous le canon orientable et ne reculent pas lors du tir.
	var trim := {"texture": ART.trim(module.type_id, module.level), "kind": "trim",
		"offset": Vector2.ZERO, "rotation": PI / 2.0, "scale": Vector2.ONE, "weapon": false}
	var index := -1
	# Les glissières du berceau encadrent la roquette par-dessus.
	if module.type_id != 30:
		index = layers.find_custom(func(layer): return layer.get("weapon", false))
	layers.insert(index if index >= 0 else layers.size(), trim)
	_generated[generated_key] = layers.duplicate()
	return layers


static func shield_art(level: int) -> Texture2D:
	## Art fourni du SHIELD (type 20). Vide hors niveaux 1 à 10 ou si le PNG
	## manque : le contenu généré reprend alors. Le PROTOSHIELD (type 40) a
	## son propre art et n'utilise jamais ces textures.
	var path := shield_art_path(level)
	if path.is_empty():
		return null
	if _shield_textures.has(level):
		return _shield_textures[level] as Texture2D
	if _shield_texture_attempted.has(level):
		return null
	_shield_texture_attempted[level] = true
	var image := _override_image(path)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_shield_textures[level] = texture
	return texture


static func shield_art_path(level: int) -> String:
	if level < 1 or level > SHIELD_LEVEL_MAX:
		return ""
	return SHIELD_PATH % level


static func shield_draw_scale(level: int) -> Vector2:
	## Le PNG fait 1024 x 1024 : on le réduit pour que le bouclier visible
	## fasse SHIELD_DRAW_SIZE pixels, sans dépendre de la taille du fichier.
	var texture := shield_art(level)
	if texture == null or texture.get_width() <= 0:
		return Vector2.ONE
	return Vector2.ONE * (SHIELD_DRAW_SIZE / float(texture.get_width()))


static func protoshield_art(level: int) -> Texture2D:
	## Art fourni du PROTOSHIELD (type 40), niveaux 1 à 10. Vide au-delà ou si
	## le PNG manque : l'art généré du type 40 reprend. Le SHIELD (type 20)
	## n'utilise jamais ces textures.
	var path := protoshield_art_path(level)
	if path.is_empty():
		return null
	if _protoshield_textures.has(level):
		return _protoshield_textures[level] as Texture2D
	if _protoshield_texture_attempted.has(level):
		return null
	_protoshield_texture_attempted[level] = true
	var image := _override_image(path)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_protoshield_textures[level] = texture
	return texture


static func protoshield_art_path(level: int) -> String:
	if level < 1 or level > PROTOSHIELD_LEVEL_MAX:
		return ""
	return PROTOSHIELD_PATH % level


static func protoshield_draw_scale(level: int) -> Vector2:
	## Le PNG fait 1024 x 1024 : on le réduit pour que le protobouclier
	## visible fasse PROTOSHIELD_DRAW_SIZE pixels.
	var texture := protoshield_art(level)
	if texture == null or texture.get_width() <= 0:
		return Vector2.ONE
	return Vector2.ONE * (PROTOSHIELD_DRAW_SIZE / float(texture.get_width()))


static func grabber_art(closed: bool) -> Texture2D:
	## Pince fournie du GRABBER. Le PNG 886 x 1152 est recadré sur son alpha
	## et garde sa haute résolution ; la couche de dessin l'échelle à
	## GRABBER_DRAW_HEIGHT. La pince ouverte sert pendant la sortie, la pince
	## fermée au repos, pendant la prise et pendant le retour.
	## La pointe visible des mâchoires tombe à 402 px du centre du PNG recadré
	## (860 x 1107), soit 9,08 px une fois dessinée à 25 px de haut.
	var key := "closed" if closed else "open"
	if _grabber_textures.has(key):
		return _grabber_textures[key] as Texture2D
	var path := GRABBER_CLOSED_PATH if closed else GRABBER_OPEN_PATH
	var image := _override_image(path, true, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_grabber_textures[key] = texture
	return texture


static func grabber_wire() -> Texture2D:
	## Fil fourni du Taker niveau 1. La texture est un dégradé métallique :
	## la largeur du câble est fixée au dessin, la longueur suit la distance.
	if _grabber_textures.has("wire"):
		return _grabber_textures["wire"] as Texture2D
	var image := _override_image(GRABBER_WIRE_PATH, false, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
	_grabber_textures["wire"] = texture
	return texture


static func grabber_drone_art(level: int) -> Texture2D:
	## Drone HD du GRABBER (niveaux 2-3), en cache. La taille logique reste
	## 33 x 33 px pour que le hangar et le vol gardent les mêmes offsets et
	## la même tenue de ressource que l'ancien Ship_droid_1.
	if level < GRABBER_DRONE_LEVEL_MIN or level > GRABBER_DRONE_LEVEL_MAX:
		return null
	var key := "drone:%d" % level
	if _grabber_textures.has(key):
		return _grabber_textures[key] as Texture2D
	var image := _override_image(GRABBER_DRONE_PATH % level, false, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
		texture.set_meta("logical_size", Vector2(GRABBER_DRONE_TEXTURE_SIZE))
	_grabber_textures[key] = texture
	return texture


static func grabber_flame_art() -> Texture2D:
	## Flamme HD unique des drones 2-3. Le PNG est recadré sur son alpha :
	## le bord droit est la buse, le bord gauche la pointe.
	if _grabber_textures.has("flame"):
		return _grabber_textures["flame"] as Texture2D
	var image := _override_image(GRABBER_FLAME_PATH, true, true)
	var texture: Texture2D = null
	if image != null and not image.is_empty():
		texture = ImageTexture.create_from_image(image)
		texture.set_meta("logical_size", GRABBER_FLAME_DRAW_SIZE)
	_grabber_textures["flame"] = texture
	return texture


static func grabber_uses_drone(level: int) -> bool:
	## Vrai pour les GRABBER 2-3 : le drone se détache et vole avec sa flamme.
	return level >= GRABBER_DRONE_LEVEL_MIN and level <= GRABBER_DRONE_LEVEL_MAX


static func grabber_flame_scale_x(frame: float, phase: float = 0.0) -> float:
	## Facteur de longueur de la flamme : cycle court et déterministe, décalé
	## par `phase` (0..1) pour que deux drones du niveau 3 ne battent pas
	## exactement en phase. Piloté par `state.time_frames`, jamais par l'horloge.
	var local := fposmod(frame + phase * GRABBER_FLAME_CYCLE, GRABBER_FLAME_CYCLE)
	for index in range(GRABBER_FLAME_KEYS.size() - 1):
		var current: Vector2 = GRABBER_FLAME_KEYS[index]
		var next: Vector2 = GRABBER_FLAME_KEYS[index + 1]
		if local < next.x:
			return lerpf(current.y, next.y, (local - current.x) / (next.x - current.x))
	return float((GRABBER_FLAME_KEYS[GRABBER_FLAME_KEYS.size() - 1] as Vector2).y)


static func grabber_flame_phase(slot: int) -> float:
	## Décalage de phase d'un drone : le second drone du niveau 3 ne bat pas
	## en même temps que le premier.
	return float(slot) * GRABBER_FLAME_PHASE_STEP


static func grabber_flame_pose(body_center: Vector2, heading: float,
		frame: float, slot: int) -> Dictionary:
	## Pose complète de la flamme d'un drone en vol : centre, rotation
	## (léger balancement), échelle, ancre sur la tuyère et direction. Le
	## centre du corps est celui du drone redessiné par `GameView` ; un drone
	## au repos n'a pas de flamme.
	var phase := grabber_flame_phase(slot)
	var scale_x := grabber_flame_scale_x(frame, phase)
	var direction := Vector2.RIGHT.rotated(heading)
	var anchor := body_center - direction * GRABBER_FLAME_NOZZLE_X
	var center := anchor - direction * (GRABBER_FLAME_DRAW_SIZE.x * scale_x * 0.5)
	var sway := sin(frame * GRABBER_FLAME_SWAY_SPEED + phase * TAU) * GRABBER_FLAME_SWAY
	return {"center": center, "rotation": heading + sway,
		"scale": Vector2(scale_x, 1.0), "anchor": anchor,
		"scale_x": scale_x, "direction": direction}


static func grabber_draw_scale() -> Vector2:
	## Hauteur visible de la pince : 50 px, comme la cellule du module. La
	## pince ouverte et la pince fermée partagent cette échelle.
	var art := grabber_art(true)
	if art == null or art.get_height() <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (GRABBER_DRAW_HEIGHT / float(art.get_height()))


static func grabber_claw_scale(level: int) -> Vector2:
	## Échelle de l'art de la pince, identique au hangar et en jeu : la pince
	## fournie du niveau 1 est réduite de moitié dans les deux vues. Les drones
	## HD 2-3 ont déjà une taille logique de 33 px : échelle 1. Ils étaient
	## auparavant réduits par l'échelle de la pince (≈ 0,045), ce qui les
	## rendait quasi invisibles en vol et pendant la prise d'un cristal.
	if level == 1:
		return grabber_draw_scale() * 0.5
	if grabber_uses_drone(level):
		return Vector2.ONE
	return grabber_draw_scale()


static func magnet_art(level: int) -> Texture2D:
	## Aimant fourni du GRABBER de ce niveau : `MAGNET_OVERRIDES` couvre 4 à
	## 10 ; les niveaux 11 à 20 réutilisent l'aimant du niveau 10.
	var art_level := clampi(level, 4, 10)
	var key := "magnet:%d" % art_level
	if _grabber_textures.has(key):
		return _grabber_textures[key] as Texture2D
	var path: Variant = MAGNET_OVERRIDES.get(art_level, "")
	var texture: Texture2D = null
	if typeof(path) == TYPE_STRING and not str(path).is_empty():
		var image := _override_image(str(path), true, false)
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	_grabber_textures[key] = texture
	return texture


static func magnet_draw_scale(level: int) -> Vector2:
	## L'aimant garde son empreinte d'origine : 26 x 26 dans une cellule de
	## 52 x 50, comme l'animation 132 du SWF.
	var art := magnet_art(level)
	if art == null or art.get_width() <= 0.0:
		return Vector2.ONE
	return Vector2.ONE * (MAGNET_TEXTURE_SIZE.x / float(art.get_width()))


static func grabber_hold_offset(level: int) -> float:
	## Distance du centre de la pince à la ressource tenue. Taker.as plaçait
	## la cible à x = 15 pour l'art d'origine. Ici, la pince fournie du niveau 1
	## ferme ses mâchoires à 9,08 px du centre : à 15 px le cristal restait
	## ~6 px devant elles. On le tient donc à hauteur des pointes, pour qu'il
	## reste visible entre les mâchoires. C'est un choix de rendu assumé.
	if level == 1:
		var art := grabber_art(true)
		if art != null and art.get_height() > 0.0:
			# Moitié de la hauteur de dessin (25 px), fois le rapport de la
			# pointe dans le PNG (402 / 1107).
			return GRABBER_DRAW_HEIGHT * 0.5 \
				* (GRABBER_JAW_TIP_X / art.get_height())
	return 15.0


static func grabber_claw_offsets(level: int) -> Array:
	## Taker2 niveau 3 : deux pinces à (-6, 9) et (6, -9).
	if level == 3:
		return [Vector2(-6, 9), Vector2(6, -9)]
	return [Vector2.ZERO]



static func uses_magnet(level: int) -> bool:
	## Niveaux 4 et plus : l'aimant reste au module et attire les ressources.
	return level >= 4


static func grabber_extends(level: int) -> bool:
	## Niveaux 1-3 : la pince sort du module (fil au niveau 1, drones en 2-3).
	## Les niveaux 4+ n'ont pas d'entrée de sortie : l'aimant ne se détache pas.
	return level >= 1 and level <= 3


static func grabber_uses_wire(level: int) -> bool:
	## Enfant `l` du taker niveau 1 : le fil n'existe qu'à ce niveau.
	return level == 1



static func fuel_tank_art(level: int) -> Dictionary:
	## Prépare l'art du réservoir fourni (niveaux 1 à 10) et ses deux calques
	## masqués : un fond sombre pour que le verre vide reste lisible, puis le
	## liquide ambré. Le masque est déduit de l'alpha du verre et reste à
	## l'intérieur du tube. Si un PNG manque, le réservoir généré reprend.
	if level < 1 or level > FUEL_TANK_LEVEL_MAX:
		return {}
	if _fuel_tanks.has(level):
		return _fuel_tanks[level] as Dictionary
	# L'art est dessiné à taille fixe (50 x 48) : les mipmaps mélangent le
	# métal fin aux marges transparentes et le rendent invisible à cette
	# échelle. On charge donc l'art sans mipmaps ; les masques du verre en
	# génèrent plus bas.
	var image := _override_image(FUEL_TANK_PATH % level, false, false)
	if image == null or image.is_empty():
		_fuel_tanks[level] = {}
		return {}
	image = image.duplicate()
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	var used := _alpha_used_rect(image)
	if used.size.x > 0 and used.size.y > 0:
		image = image.get_region(used)
	if image.get_width() <= 0 or image.get_height() <= 0:
		_fuel_tanks[level] = {}
		return {}
	# L'art reste à la résolution du PNG source ; seule la couche de dessin
	# l'ajuste à FUEL_TANK_DRAW_SIZE, comme les boucliers. Les masques du
	# verre sont des aplats : 256 px au plus suffisent pour le dessin à 50 px.
	var art_width := image.get_width()
	var art_height := image.get_height()
	# Échelle UNIFORME, comme les boucliers et les protoboucliers : un PNG
	# haut et étroit (les niveaux 1 à 5 ont une bbox de 382 x 866 à 484 x 861)
	# ne doit PAS être étiré pour remplir la case - le métal du réservoir se
	# déformait. L'art garde ses proportions et tient dans 50 x 48.
	var draw_scale := Vector2.ONE * minf(
		FUEL_TANK_DRAW_SIZE.x / float(art_width),
		FUEL_TANK_DRAW_SIZE.y / float(art_height))
	var mask_factor := minf(1.0,
		float(FUEL_TANK_MASK_MAX_SIZE) / float(maxi(art_width, art_height)))
	var mask_width := maxi(1, int(round(float(art_width) * mask_factor)))
	var mask_height := maxi(1, int(round(float(art_height) * mask_factor)))
	# Le masque est l'image d'origine réduite à 256 px au plus. Son échelle est
	# calculée depuis la taille réelle APRÈS arrondi de mask_width/mask_height :
	# sans ça, l'arrondi laisse un écart de quelques centièmes de pixel entre le
	# liquide et le métal qu'il doit couvrir.
	var drawn_size := Vector2(art_width, art_height) * draw_scale
	var mask_scale := Vector2(
		drawn_size.x / float(mask_width),
		drawn_size.y / float(mask_height))
	var mask_source: Image = image.duplicate() as Image
	mask_source.resize(mask_width, mask_height, Image.INTERPOLATE_BILINEAR)
	var source_data: PackedByteArray = mask_source.get_data()
	var fill_data := PackedByteArray()
	fill_data.resize(mask_width * mask_height * 4)
	var backdrop_data := PackedByteArray()
	backdrop_data.resize(mask_width * mask_height * 4)
	var liquid_r := int(round(FUEL_TANK_LIQUID_COLOR.r * 255.0))
	var liquid_g := int(round(FUEL_TANK_LIQUID_COLOR.g * 255.0))
	var liquid_b := int(round(FUEL_TANK_LIQUID_COLOR.b * 255.0))
	var liquid_a := int(round(FUEL_TANK_LIQUID_COLOR.a * 255.0))
	var interior_r := int(round(FUEL_TANK_INTERIOR_COLOR.r * 255.0))
	var interior_g := int(round(FUEL_TANK_INTERIOR_COLOR.g * 255.0))
	var interior_b := int(round(FUEL_TANK_INTERIOR_COLOR.b * 255.0))
	var interior_a := int(round(FUEL_TANK_INTERIOR_COLOR.a * 255.0))
	var top := mask_height
	var bottom := 0
	var count := 0
	for y in range(mask_height):
		var row := y * mask_width
		for x in range(mask_width):
			var index := (row + x) * 4
			var alpha_value := int(source_data[index + 3])
			# Le verre est semi-transparent ; le métal opaque et le fond
			# transparent sont exclus. La fenêtre coupe aussi les chapeaux
			# haut et bas pour ne jamais remplir le métal.
			if alpha_value <= 20 or alpha_value >= 250:
				continue
			var normalized_x := (float(x) + 0.5) / float(mask_width)
			var normalized_y := (float(y) + 0.5) / float(mask_height)
			if normalized_x <= FUEL_TANK_GLASS_X_MIN \
					or normalized_x >= FUEL_TANK_GLASS_X_MAX \
					or normalized_y <= FUEL_TANK_GLASS_Y_MIN \
					or normalized_y >= FUEL_TANK_GLASS_Y_MAX:
				continue
			fill_data[index] = liquid_r
			fill_data[index + 1] = liquid_g
			fill_data[index + 2] = liquid_b
			fill_data[index + 3] = liquid_a
			backdrop_data[index] = interior_r
			backdrop_data[index + 1] = interior_g
			backdrop_data[index + 2] = interior_b
			backdrop_data[index + 3] = interior_a
			top = mini(top, y)
			bottom = maxi(bottom, y + 1)
			count += 1
	if count <= 0 or bottom <= top:
		_fuel_tanks[level] = {}
		return {}
	# Au niveau 10, les deux canisters du haut sont du métal peint : seules
	# les deux fenêtres du bas laissent voir le carburant. On limite la jauge
	# à cette paire basse pour que le niveau baisse visiblement dans le verre.
	var fill_top := top
	if level == FUEL_TANK_LEVEL_MAX:
		fill_top = bottom - maxi(1, int(round(float(bottom - top) * 0.28)))
		fill_top = clampi(fill_top, top, bottom - 1)
		for clear_y in range(top, fill_top):
			var clear_index := clear_y * mask_width * 4
			for clear_x in range(mask_width):
				var index := clear_index + clear_x * 4
				fill_data[index] = 0
				fill_data[index + 1] = 0
				fill_data[index + 2] = 0
				fill_data[index + 3] = 0
	var fill := Image.create_from_data(mask_width, mask_height, false,
		Image.FORMAT_RGBA8, fill_data)
	var backdrop := Image.create_from_data(mask_width, mask_height, false,
		Image.FORMAT_RGBA8, backdrop_data)
	fill.generate_mipmaps()
	backdrop.generate_mipmaps()
	var entry := {
		"art": ImageTexture.create_from_image(image),
		"backdrop": ImageTexture.create_from_image(backdrop),
		"fill": ImageTexture.create_from_image(fill),
		"scale": draw_scale,
		"mask_scale": mask_scale,
		"top": fill_top,
		"bottom": bottom,
	}
	_fuel_tanks[level] = entry
	return entry


static func fuel_tank_draw_scale(level: int) -> Vector2:
	## Échelle de la couche d'art pour que le PNG source tienne dans
	## FUEL_TANK_DRAW_SIZE (50 x 48), comme les boucliers.
	return (fuel_tank_art(level).get("scale", Vector2.ONE) as Vector2)


static func _alpha_used_rect(image: Image, threshold: int = 8) -> Rect2i:
	## Rectangle des pixels visibles, calculé sur une vignette pour rester
	## rapide malgré les PNG 1024 x 1024. Les marges transparentes des images
	## de réservoir ne doivent pas réduire le réservoir à quelques pixels.
	if image == null or image.get_width() <= 0 or image.get_height() <= 0:
		return Rect2i()
	var probe := image.duplicate()
	var probe_width := mini(128, image.get_width())
	var probe_height := mini(128, image.get_height())
	probe.resize(maxi(1, probe_width), maxi(1, probe_height), Image.INTERPOLATE_BILINEAR)
	if probe.get_format() != Image.FORMAT_RGBA8:
		probe.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = probe.get_data()
	var min_x: int = probe.get_width()
	var min_y: int = probe.get_height()
	var max_x: int = -1
	var max_y: int = -1
	for y in range(probe.get_height()):
		for x in range(probe.get_width()):
			if int(data[(y * probe.get_width() + x) * 4 + 3]) > threshold:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return image.get_used_rect()
	var inverse_x: float = float(image.get_width()) / float(probe.get_width())
	var inverse_y: float = float(image.get_height()) / float(probe.get_height())
	var margin := 2
	var start := Vector2i(maxi(0, int(floor(float(min_x) * inverse_x)) - margin),
		maxi(0, int(floor(float(min_y) * inverse_y)) - margin))
	var end := Vector2i(mini(image.get_width(),
		int(ceil(float(max_x + 1) * inverse_x)) + margin),
		mini(image.get_height(), int(ceil(float(max_y + 1) * inverse_y)) + margin))
	return Rect2i(start, Vector2i(maxi(1, end.x - start.x), maxi(1, end.y - start.y)))


static func _add_fuel_fill(layers: Array, fuel: Dictionary) -> void:
	var texture: Texture2D = fuel.get("fill", null)
	if texture == null:
		return
	layers.append({
		"texture": texture,
		"offset": Vector2.ZERO,
		"rotation": FUEL_TANK_ART_ROTATION,
		"scale": fuel.get("mask_scale", fuel.get("scale", Vector2.ONE)) as Vector2,
		"weapon": false,
		"kind": "fuel_fill",
		"tubeTop": int(fuel.get("top", 0)),
		"tubeBottom": int(fuel.get("bottom", texture.get_height())),
	})


static func _add_module_base(layers: Array, level: int = 1, base_id: int = 44) -> void:
	var base_texture: Texture2D = null
	var draw_scale := Vector2.ONE
	if base_id == 44:
		base_texture = _level_base_texture(level)
		if base_texture == null:
			base_texture = texture(44, 0)
		draw_scale = _base_scale_for(base_texture)
	elif base_id == 55:
		base_texture = texture(55, 0)
		draw_scale = _texture_scale(base_texture, ALIEN_BASE_TEXTURE_SIZE)
	else:
		base_texture = texture(base_id, 0)
	if base_texture == null:
		return
	# Les châssis 44 sont réduits à 156×150 puis ramenés à 52×50 ; la coque
	# alien 55 est réduite à 159×159 puis ramenée à 53×53. Les autres bases
	# gardent le format du sprite d'origine.
	_add(layers, base_texture, Vector2.ZERO, 0.0, draw_scale)
	# Le viewer peut reconnaître le châssis sans deviner son index : le
	# libellé d'aperçu décrit alors l'art du module, pas la base.
	if not layers.is_empty():
		(layers[layers.size() - 1] as Dictionary)["base"] = true


static func gun_metrics(module: ShipModule) -> Dictionary:
	# La bouche est mesurée sur la silhouette avant le choix des détails
	# (y compris les recettes). Les niveaux gardent leur portée exacte.
	if module != null and module.type_id != 30:
		var point := EQUIPMENT.metric(module.type_id, module.level)
		if point.size()==2:
			return {"midPoint":float(point[0]),"shootPoint":float(point[1])}
	return source_gun_metrics(module)


static func source_gun_metrics(module: ShipModule) -> Dictionary:
	## Valeurs de Gun.updtaeView : `midX` décale le centre de la texture du
	## canon, et `shootPoint` inclut ce même décalage. Les deux sont exprimés
	## dans le repère local du canon, orienté vers la droite.
	if uses_hd_turret_art(module):
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			return {
				"midPoint": (hd_metrics["layerOffset"] as Vector2).x,
				"shootPoint": float(hd_metrics["muzzle"]),
			}
	var spec := _gun_spec(module)
	if spec.is_empty():
		return {}
	var key := Vector3i(int(spec["base"]), int(spec["seed"]), module.level)
	if _gun_geometry.has(key):
		return (_gun_geometry[key] as Dictionary).duplicate()
	var result := TG.generate_gun(key.x, key.y, key.z)
	if result.is_empty():
		return {}
	var mid_point := float(result.get("midPoint", 0.0))
	var metrics := {
		"midPoint": mid_point,
		"shootPoint": float(result.get("shootPoint", 0.0)) + mid_point,
	}
	_gun_geometry[key] = metrics
	return metrics.duplicate()


static func _gun_spec(module: ShipModule) -> Dictionary:
	if module == null:
		return {}
	var base_id := 37
	var seed := 53
	match module.type_id:
		15:
			base_id = 39
			seed = 7960
		30:
			base_id = 34
			seed = 0
		35:
			base_id = 41
			seed = 8099 + module.level * 7
		36:
			base_id = 163
			seed = 92173
		50:
			base_id = 45
			seed = int(module.stat("range", 0)) + int(module.stat("damage", 0)) * 107 \
				+ int(module.stat("bulletsCount", 0)) * 10009
		10:
			base_id = 37
			seed = 2221 if module.level == 2 else 53
		60, 61, 62:
			var info: Dictionary = NEW_TURRET_SPECS.get(module.type_id, {})
			base_id = int(info.get("base", 37))
			seed = int(info.get("seed", 53))
	return {"base": base_id, "seed": seed}


static func _add_gun(layers: Array, module: ShipModule) -> void:
	if uses_hd_turret_art(module):
		# Tourelles 60/61/62 : calques du kit visibles au niveau du module
		# (socle, canons et noyaux débloqués progressivement, énergies à leur
		# échelle de croissance). Le composite PNG du palier reste le repli.
		if TURRET_KIT.has_kit(module.type_id):
			var kit_layers := TURRET_KIT.static_layers(module.type_id, module.level)
			if not kit_layers.is_empty():
				layers.append_array(kit_layers)
				return
		var hd_metrics := hd_turret_override_metrics(module)
		if not hd_metrics.is_empty():
			# Le pivot du PNG est déjà placé sur le module par `layerOffset` ;
			# le dessin garde la rotation de visée du canon en vol.
			var hd_scale := Vector2.ONE * float(hd_metrics["scale"])
			_add(layers, hd_metrics["texture"], hd_metrics["layerOffset"],
				0.0, hd_scale, true)
			return
	var spec := _gun_spec(module)
	if spec.is_empty():
		return
	var metrics := gun_metrics(module)
	if metrics.is_empty():
		return
	var mid := float(metrics["midPoint"])
	var muzzle := float(metrics["shootPoint"])
	var weapon := ART.gun(module.type_id, module.level, mid, muzzle, int(spec["seed"]))
	_add(layers, weapon, Vector2(mid, 0), 0.0, Vector2.ONE, true)


static func _add_rocket_child(layers: Array, rocket: Texture2D,
		art_scale: Vector2 = Vector2.ONE) -> void:
	## Enfant `rocket` du lance-roquettes : couche `weapon` marquée `rocket` pour
	## que GameView ne lui applique pas le recul du canon. La texture est en
	## haute résolution : `art_scale` la ramène à la largeur du boîtier (30/32).
	_add(layers, rocket, Vector2.ZERO, 0.0, art_scale, true, false, true)


static func _add_grabber(layers: Array, module: ShipModule) -> void:
	# Les niveaux 1 à 3 sortent du module : GameView masque leurs couches
	# statiques et les redessine à leur extrémité (câble + pince au niveau 1,
	# pince sans câble aux niveaux 2-3). L'aimant des niveaux 4 à 20 reste
	# toujours fixe sur le module : sa couche statique n'est jamais masquée.
	# Le joueur n'a fourni que la pince DU NIVEAU 1 (grabberferme.png et sa
	# variante ouverte) : elle ne doit remplacer que ce niveau. Les niveaux
	# 2-3 utilisent leurs drones HD `grabber2.png` et `grabber3.png`, et les
	# niveaux 4 à 20 leur aimant fourni (magnet4.png à magnet10.png, aimant
	# du niveau 10 réutilisé jusqu'au niveau 20).
	if module.level != 1:
		if uses_magnet(module.level):
			var magnet := magnet_art(module.level)
			if magnet != null:
				_add(layers, magnet, Vector2.ZERO, 0.0, magnet_draw_scale(module.level),
					false, true)
			return
		# Taker2 niveaux 2-3 : un drone HD au niveau 2, deux au niveau 3.
		# Les drones au repos n'ont aucune flamme : ni dans les couches
		# statiques (hangar, boutique, atelier, lab), ni en jeu quand ils
		# sont sur le module. `GameView` ne dessine la flamme que lorsque le
		# drone sort, transporte ou revient.
		var drone := grabber_drone_art(module.level)
		if drone == null:
			return
		var offsets := grabber_claw_offsets(module.level)
		for slot in range(offsets.size()):
			_add(layers, drone, offsets[slot] as Vector2, 0.0, Vector2.ONE,
				false, true, false, false, slot)
		return
	var art := grabber_art(true)
	if art == null:
		return
	# Niveau 1 : la pince fournie, réduite de moitié. Comme toutes les autres
	# couches (drones des niveaux 2-3, aimants 4+, châssis), elle ne porte
	# AUCUNE rotation propre : `draw_layers` et `GameView` lui appliquent déjà
	# MODULE_ART_ROTATION, la même rotation que dans Module.getNew. Le -90°
	# qu'elle portait en plus la faisait ouvrir à 90° du mauvais côté : le PNG
	# ouvre vers +x, exactement comme le sprite d'origine `Ship_zahvat`, et la
	# pince visait en haut à gauche au lieu de suivre l'axe du module.
	var scale := grabber_claw_scale(1)
	for offset in grabber_claw_offsets(1):
		_add(layers, art, offset, 0.0, scale, false, true)


static func _add(layers: Array, value: Texture2D, offset: Vector2 = Vector2.ZERO,
		rotation: float = 0.0, scale: Vector2 = Vector2.ONE,
		weapon: bool = false, grabber: bool = false,
		rocket: bool = false, button: bool = false,
		grabber_slot: int = -1) -> void:
	if value == null:
		return
	# L'échelle reste celle des données ; les renderers appliquent
	# `display_size()` pour les boutons HD.
	var layer := {"texture": value, "offset": offset, "rotation": rotation,
		"scale": scale, "weapon": weapon}
	if grabber:
		layer["grabber"] = true
	if rocket:
		layer["rocket"] = true
	if button:
		layer["button"] = true
	if grabber_slot >= 0:
		layer["grabber_slot"] = grabber_slot
	layers.append(layer)


static func _generated_key(module: ShipModule, base_level: int) -> String:
	## `base_level` fait partie de la clé : deux modules identiques montés sur
	## des vaisseaux de niveaux différents ont des châssis différents.
	return "%d:%d:%d:%d:%d:%d" % [
		module.type_id, module.level, int(module.stat("damage", 0)),
		int(module.stat("range", 0)), int(module.stat("bulletsCount", 0)),
		base_level,
	]


static func _dict(value: Variant) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}


static func _array_from(value: Variant) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
