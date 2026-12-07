class_name UIGeometryTests
extends RefCounted
## Vérification déterministe de la géométrie d'écran (`Data/ui/*.json`).
##
## Lancer :
##   godot --headless --path . -- --verify-ui-geometry
##
## Ce que ce test attrape et que les autres suites ne peuvent pas voir :
##   - une zone cliquable qui sort du scène 820 × 480 (donc inatteignable) ;
##   - deux zones cliquables qui se recouvrent : le clic va alors au premier
##     testé, pas à celui que le joueur vise (c'est le bug hangar
##     `SHIP_LEVEL_RECT` / `SHIP_UPGRADE_RECT`, 44 × 28 px de recouvrement) ;
##   - une valeur mal formée, un écran vide, un fichier absent.
##
## Les paires à contrôler sont déclarées dans le JSON lui-même, clé
## `noOverlap` : `[["SHIP_LEVEL_CLICK_RECT", "SHIP_UPGRADE_RECT"]]`. Tout
## recouvrement non déclaré n'est pas signalé, parce qu'un panneau peut
## légitimement contenir ses boutons.

const Geometry := preload("res://scripts/ui/ui_geometry.gd")

const MIN_SIDE := 4.0

var checks: Array = []
var failures: Array = []
var cases: Array = []
var _case := ""
var _case_checks := 0
var _case_failed := 0


func run() -> Dictionary:
	_test_inventory()
	_test_screens()
	_test_bounds()
	_test_no_overlap()
	return _report()


func _start(name: String) -> void:
	_case = name
	_case_checks = 0
	_case_failed = 0


func _end() -> void:
	cases.append({"case": _case, "checks": _case_checks, "ok": _case_failed == 0})


func _check(label: String, condition: bool, detail: String = "") -> void:
	_case_checks += 1
	var entry := {"case": _case, "label": label, "ok": condition}
	if not detail.is_empty():
		entry["detail"] = detail
	checks.append(entry)
	if not condition:
		_case_failed += 1
		failures.append(entry)


func _test_inventory() -> void:
	_start("inventaire")
	var screens := Geometry.known_screens()
	_check("11 écrans de géométrie déclarés", screens.size() == 11,
		"reçu : %d (%s)" % [screens.size(), ", ".join(screens)])
	for screen_name in screens:
		var keys: Array = Geometry.keys(screen_name)
		_check("%s a au moins une zone" % screen_name, keys.size() > 0,
			"clés : %d" % keys.size())
	_end()


func _test_screens() -> void:
	_start("format")
	for screen_name in Geometry.known_screens():
		var data := Geometry.screen(screen_name)
		var stage: Vector2 = Geometry.stage_size(screen_name)
		_check("%s : scène 820 × 480" % screen_name,
			is_equal_approx(stage.x, 820.0) and is_equal_approx(stage.y, 480.0),
			"reçu : %s" % stage)
		var rects: Dictionary = data.get("rects", {})
		var malformed := []
		var too_small := []
		for key in rects.keys():
			var raw: Variant = rects[key]
			if not (raw is Array) or (raw as Array).size() != 4:
				malformed.append(key)
				continue
			var a: Array = raw
			if float(a[2]) < MIN_SIDE or float(a[3]) < MIN_SIDE:
				too_small.append(key)
		_check("%s : pas de rectangle mal formé" % screen_name, malformed.is_empty(),
			", ".join(malformed))
		_check("%s : pas de zone plus petite que %d px" % [screen_name, int(MIN_SIDE)],
			too_small.is_empty(), ", ".join(too_small))
	_end()


func _test_bounds() -> void:
	_start("bornes")
	for screen_name in Geometry.known_screens():
		var stage: Vector2 = Geometry.stage_size(screen_name)
		var rects: Dictionary = Geometry.screen(screen_name).get("rects", {})
		var outside: Array = []
		for key in rects.keys():
			var r: Rect2 = Geometry.rect(screen_name, key)
			if r.position.x < 0.0 or r.position.y < 0.0 \
					or r.position.x + r.size.x > stage.x \
					or r.position.y + r.size.y > stage.y:
				outside.append("%s=%s" % [key, r])
		_check("%s : toutes les zones dans le scène" % screen_name, outside.is_empty(),
			", ".join(outside))

		# Les positions de dessin doivent aussi rester dans le scène : une
		# position hors cadre dessine dans le vide.
		var vectors: Dictionary = Geometry.screen(screen_name).get("vectors", {})
		var off := []
		for key in vectors.keys():
			var v: Vector2 = Geometry.vector(screen_name, key)
			if v.x < -40.0 or v.y < -40.0 or v.x > stage.x + 40.0 or v.y > stage.y + 40.0:
				off.append("%s=%s" % [key, v])
		_check("%s : positions de dessin dans le scène" % screen_name, off.is_empty(),
			", ".join(off))
	_end()


func _test_no_overlap() -> void:
	_start("recouvrements")
	var declared := 0
	for screen_name in Geometry.known_screens():
		var pairs: Array = Geometry.no_overlap(screen_name)
		for pair in pairs:
			if not (pair is Array) or (pair as Array).size() != 2:
				_check("%s : paire noOverlap mal formée" % screen_name, false,
					"%s" % pair)
				continue
			var a: Rect2 = Geometry.rect(screen_name, str((pair as Array)[0]))
			var b: Rect2 = Geometry.rect(screen_name, str((pair as Array)[1]))
			var inter := a.intersection(b)
			declared += 1
			_check("%s : %s et %s ne se recouvrent pas" % [screen_name, a, b],
				inter.get_area() <= 0.0,
				"recouvrement %s" % inter)
	_check("au moins une paire noOverlap déclarée", declared > 0,
		"paires : %d" % declared)
	_end()


func _report() -> Dictionary:
	return {
		"ok": failures.is_empty(),
		"step": "ui-geometry",
		"checks": checks.size(),
		"failures": failures.size(),
		"cases": cases,
		"failed": failures,
	}