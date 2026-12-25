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


static var _mounted := {}
