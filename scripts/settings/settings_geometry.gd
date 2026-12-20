## Géométrie de l'écran `settings`.
##
## Séparation en trois fichiers, même motif pour tous les écrans :
##   `*_geometry.gd` : les nombres (ici : identifiants de textures du SWF et
##                     métriques de dessin). Les Rect2/Vector2, eux, vivent
##                     dans `Data/ui/<écran>.json`, relu par UIGeometry.
##   `*_skin.gd`     : tout le dessin, sans état ni entrée.
##   `*_overlay.gd`  : état, souris/tactile/clavier, actions.
##
## Pas de `class_name` volontairement : une classe globale est enregistrée par
## le cache de l'éditeur (`.godot/global_script_class_cache.cfg`), qui n'existe
## pas dans un export. Les fichiers qui ont besoin de ce module le déclarent en
## `const Geometry := preload(...)`.

const UIGeometry := preload("res://scripts/ui/ui_geometry.gd")

## Identifiants de textures du SWF d'origine (MStage.as : boutons 9, 7, 175,
## 11, 174). Ils restent dans le code car ils indexent un atlas, pas une forme.
const MUSIC_TEXTURE := 9
const FX_TEXTURE := 7
const HOME_TEXTURE := 175
const RESET_TEXTURE := 11
const CONT_TEXTURE := 174

## Métriques de dessin qui ne sont pas des positions (donc pas dans le JSON).
const TITLE_POSITION := Vector2(310, 101)
const TITLE_WIDTH := 200.0
const TITLE_SIZE := 24
const LANG_PULSE_CENTER := Vector2(662, 220)
const PULSE_RADIUS := 37.0
const PULSE_SPEED := 7.0
const PULSE_BASE := 0.28
const PULSE_AMPLITUDE := 0.12
const SCALE_HOVER := 1.08
const SCALE_PRESSED := 0.94
const ALPHA_IDLE := 0.88

## Panneau de confirmation de remise à zéro (rectangles pleins de dessin).
const CONFIRM_SCRIM := Rect2(0, 0, 820, 480)
const CONFIRM_PANEL := Rect2(210, 190, 400, 160)
const CONFIRM_TITLE_POSITION := Vector2(230, 228)
const CONFIRM_TEXT_POSITION := Vector2(230, 254)
const CONFIRM_TITLE_WIDTH := 360.0
const CONFIRM_TITLE_SIZE := 18
const CONFIRM_TEXT_SIZE := 11
const CONFIRM_LABEL_DY := 21
const CONFIRM_LABEL_SIZE := 11
## Export/import de sauvegarde : deux boutons discrets sous la rangée
## d'origine et une ligne de statut au-dessus de Continuer.
const EXPORT_IMPORT_LABEL_SIZE := 11
const STATUS_WIDTH := 500.0
const STATUS_SIZE := 10
const STATUS_OK_COLOR := Color(0.55, 0.96, 0.72, 0.96)
const STATUS_ERROR_COLOR := Color(1.0, 0.58, 0.44, 0.96)


# --- Accès à la géométrie (JSON) -------------------------------------------------

static func music_rect() -> Rect2:
	return UIGeometry.rect("settings", "MUSIC_RECT")


static func fx_rect() -> Rect2:
	return UIGeometry.rect("settings", "FX_RECT")


static func home_rect() -> Rect2:
	return UIGeometry.rect("settings", "HOME_RECT")


static func reset_rect() -> Rect2:
	return UIGeometry.rect("settings", "RESET_RECT")


static func continue_rect() -> Rect2:
	return UIGeometry.rect("settings", "CONT_RECT")


static func lang_rect() -> Rect2:
	return UIGeometry.rect("settings", "LANG_RECT")


static func export_rect() -> Rect2:
	return UIGeometry.rect("settings", "EXPORT_RECT")


static func import_rect() -> Rect2:
	return UIGeometry.rect("settings", "IMPORT_RECT")


static func status_position() -> Vector2:
	return UIGeometry.vector("settings", "STATUS_POSITION")


static func music_position() -> Vector2:
	return UIGeometry.vector("settings", "MUSIC_POSITION")


static func fx_position() -> Vector2:
	return UIGeometry.vector("settings", "FX_POSITION")


static func home_position() -> Vector2:
	return UIGeometry.vector("settings", "HOME_POSITION")


static func reset_position() -> Vector2:
	return UIGeometry.vector("settings", "RESET_POSITION")


static func continue_position() -> Vector2:
	return UIGeometry.vector("settings", "CONT_POSITION")


static func confirm_yes_rect() -> Rect2:
	return UIGeometry.rect("settings", "CONFIRM_YES_RECT")


static func confirm_no_rect() -> Rect2:
	return UIGeometry.rect("settings", "CONFIRM_NO_RECT")


## Cadre des volumes : 0 = coupé, 1..3 = volumes croissants.
static func music_frame() -> int:
	## Audio n'est pas un autoload @tool : l'aperçu éditeur reste au cadre 0.
	if Engine.is_editor_hint():
		return 0
	return AudioCatalog.volume_frame(Audio.music_volume) if Audio.music_enabled else 0


static func fx_frame() -> int:
	if Engine.is_editor_hint():
		return 0
	return AudioCatalog.volume_frame(Audio.fx_volume) if Audio.fx_enabled else 0