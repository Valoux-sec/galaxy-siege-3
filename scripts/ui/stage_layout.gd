class_name StageLayout
extends RefCounted
## Cadrage commun des écrans jouables.
##
## Le stage de référence fait 820 x 480. Sur un écran plus large que ce
## rapport (16:9, fenêtre maximisée 1920 x 1111), le centrer uniformément
## laisse de fines bandes sur les côtés. On remplit alors toute la fenêtre en
## étirant très légèrement l'axe horizontal (au plus 8 %), sans jamais rogner
## le haut ni le bas. Sur un écran plus étroit (16:10, 4:3), la largeur est
## déjà remplie par la mise à l'échelle uniforme ; on garde donc les
## proportions et les éventuelles bandes en haut et en bas. Au-delà de 8 % d'écart
## (ultra-large), on revient aussi aux proportions.

const MAX_HORIZONTAL_STRETCH := 1.08


static func apply(stage: Control, available: Vector2) -> void:
	if stage == null or available.x <= 0.0 or available.y <= 0.0:
		return
	var stage_size := Vector2(App.STAGE_SIZE)
	var scale_x := available.x / stage_size.x
	var scale_y := available.y / stage_size.y
	var stage_aspect := stage_size.x / stage_size.y
	var window_aspect := available.x / available.y
	var scale: Vector2
	if window_aspect > stage_aspect \
			and window_aspect / stage_aspect <= MAX_HORIZONTAL_STRETCH:
		# Plus large que le stage : largeur et hauteur remplies, avec un
		# étirement horizontal de quelques pour cent seulement.
		scale = Vector2(scale_x, scale_y)
	else:
		# Plus étroit ou ultra-large : proportions conservées.
		var fit := minf(scale_x, scale_y)
		scale = Vector2(fit, fit)
	scale.x = maxf(0.1, scale.x)
	scale.y = maxf(0.1, scale.y)
	stage.scale = scale
	# Les textes du HUD sont dessinés dans l'espace 820 x 480 (6 à 13 px), puis
	# ce stage est agrandi jusqu'à 2,4x sur un écran 1080p. Par défaut Godot
	# rasterise les glyphes à leur taille nominale et étire l'atlas : le texte
	# paraît flou. Ce mode demande au renderer de les rasteriser à l'échelle
	# réelle du noeud (les enfants héritent du réglage).
	stage.oversampling_with_scale = CanvasItem.OVERSAMPLING_WITH_SCALE_ENABLED
	# `floor` peut donner -1 quand le stage remplit exactement la fenêtre à
	# cause des flottants ; on borne le centrage à zéro.
	stage.position = Vector2(
		maxf(0.0, floorf((available.x - stage_size.x * scale.x) / 2.0)),
		maxf(0.0, floorf((available.y - stage_size.y * scale.y) / 2.0)))
