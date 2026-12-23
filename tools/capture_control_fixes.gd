extends Node
## Captures de contrôle des cinq correctifs visuels de l'audit du 23 décembre 2026.
##
## Lancer avec le binaire Godot du projet, sans `--headless` :
##   godot --path . res://tools/capture_control_fixes.tscn
##
## Écrit les PNG 820 x 480 et `capture-report.json` dans docs/renders/control/.
## Chaque capture vérifie aussi la règle corrigée (centre du bandeau, solde
## sous CLOSE, textes FR/RU distincts, jauge absente en Faille, boutons de la
## carte alignés sur l'overlay).

const STAGE_LAYOUT := preload("res://scripts/ui/stage_layout.gd")
const SHIP_STATE := preload("res://scripts/ship/ship_state.gd")
const MODULE_CATALOG := preload("res://scripts/ship/module_catalog.gd")
const GAME_SCREEN := preload("res://scripts/game/game_screen.gd")
const RECORDS_SCREEN := preload("res://scripts/menu/records_screen.gd")
const RECORDS_GEOMETRY := preload("res://scripts/menu/records_geometry.gd")
const HUD_GEOMETRY := preload("res://scripts/game/game_hud_geometry.gd")
const HUD_SKIN := preload("res://scripts/game/game_hud_skin.gd")
const MAP_SCENE := "res://scenes/map.tscn"
const OUT_DIR := "res://docs/renders/control/"
const SAVE_PATH := "user://control_fixes_capture.json"
const SIZE := Vector2i(820, 480)

var _captures: Array = []
var _checks := {}
var _failures: Array = []


func _ready() -> void:
	_run.call_deferred()


func _check(name: String, condition: bool, detail: String = "") -> void:
	_checks[name] = condition
	if not condition:
		_failures.append("%s : %s" % [name, detail])
		push_error("[ControlCapture] %s : %s" % [name, detail])


func _clean_save() -> void:
	for suffix in ["", ".tmp", ".bak", ".bak.tmp", ".prev"]:
		var absolute := ProjectSettings.globalize_path(SAVE_PATH + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)


func _new_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.transparent_bg = false
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	return viewport


func _save(viewport: SubViewport, file_name: String, description: String) -> Image:
	for _index in range(5):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_failures.append("image vide : %s" % file_name)
		push_error("[ControlCapture] image vide : %s" % file_name)
		return null
	var output := ProjectSettings.globalize_path(OUT_DIR + file_name)
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	var save_error := image.save_png(output)
	if save_error != OK:
		_failures.append("écriture impossible : %s (%s)" % [file_name, error_string(save_error)])
		push_error("[ControlCapture] écriture impossible : %s" % file_name)
		return null
	_captures.append({
		"name": file_name.get_basename(),
		"file": file_name,
		"description": description,
		"image": [image.get_width(), image.get_height()],
	})
	print("[ControlCapture] %s -> %s" % [file_name, output])
	return image


func _close(viewport: SubViewport, screen: Node) -> void:
	viewport.remove_child(screen)
	screen.free()
	viewport.free()
	await get_tree().process_frame


func _capture_wave_banner() -> void:
	Localizer.select_language("default", false)
	var catalog := MODULE_CATALOG.new()
	var state = SHIP_STATE.create_demo(catalog)
	var viewport := _new_viewport()
	var screen = GAME_SCREEN.new()
	screen.size = Vector2(SIZE)
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.setup({"state": state, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	screen.controller.debug_place_ship(screen.controller.level.lair_position() + Vector2(0, 250))
	screen.advance_frames(30)
	screen.controller.enemies.wave_banner = DataStore.get_text("UI_HUD_WAVE", "default") % 2
	screen.controller.enemies.wave_banner_frames = 120
	screen.view.queue_redraw()
	screen.ui.queue_redraw()
	var image := await _save(viewport, "wave-banner.png",
		"Bandeau de vague centré (WAVE 2) sur le niveau 1, distance d'objectif au-dessus")
	var min_x := 100000
	var max_x := -1
	if image != null:
		for y in range(int(HUD_GEOMETRY.WAVE_CAMPAIGN_Y) - 18,
				int(HUD_GEOMETRY.WAVE_CAMPAIGN_Y) + 12):
			for x in range(250, 570):
				var color := image.get_pixel(x, y)
				if color.r >= 0.98 and absf(color.g - 0.62) <= 0.015 \
						and absf(color.b - 0.5) <= 0.015:
					min_x = mini(min_x, x)
					max_x = maxi(max_x, x)
	var center := (min_x + max_x) * 0.5 if max_x >= 0 else -1.0
	_check("waveBannerCentered", max_x >= 0 and absf(center - 410.0) <= 2.0,
		"pixels x %d..%d, centre %.1f" % [min_x, max_x, center])
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["waveCenterX"] = center
		(_captures.back() as Dictionary)["wavePosition"] = [
			HUD_GEOMETRY.WAVE_POSITION.x, HUD_GEOMETRY.WAVE_CAMPAIGN_Y]
	await _close(viewport, screen)


func _capture_records_history() -> void:
	Localizer.select_language("default", false)
	_clean_save()
	var catalog := MODULE_CATALOG.new()
	var state = SHIP_STATE.create_default(catalog)
	state.crystals = 327
	state.economy_history = [
		{"kind": "farm", "currency": "crystal", "amount": 48, "balance": 1048, "detail": {"wave": 5}},
		{"kind": "buy", "currency": "crystal", "amount": -250, "balance": 798, "detail": {"type": 10, "level": 2}},
		{"kind": "sell", "currency": "crystal", "amount": 90, "balance": 888, "detail": {"type": 15, "level": 3}},
		{"kind": "reward", "currency": "crystal", "amount": 30, "balance": 918, "detail": {"level": 12}},
		{"kind": "upgrade", "currency": "crystal", "amount": -180, "balance": 738, "detail": {"level": 4}},
		{"kind": "daily", "currency": "crystal", "amount": 60, "balance": 798, "detail": {"wave": 3}},
		{"kind": "craft", "currency": "crystal", "amount": -120, "balance": 678, "detail": {"level": 5}},
		{"kind": "farm", "currency": "crystal", "amount": 24, "balance": 702, "detail": {"wave": 2}},
		{"kind": "buy", "currency": "crystal", "amount": -400, "balance": 302, "detail": {"type": 20, "level": 1}},
		{"kind": "reward", "currency": "crystal", "amount": 25, "balance": 327, "detail": {"level": 8}},
	]
	var viewport := _new_viewport()
	var screen = RECORDS_SCREEN.new()
	screen.size = Vector2(SIZE)
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.setup({"state": state, "savePath": SAVE_PATH, "renderMode": true})
	await get_tree().process_frame
	await get_tree().process_frame
	var overlay: Node = screen.overlay
	overlay.call("_open_history")
	await get_tree().process_frame
	await _save(viewport, "records-history.png",
		"Historique des cristaux : solde sous le bouton CLOSE, sans chevauchement")
	var panel: Rect2 = RECORDS_GEOMETRY.history_panel_rect()
	var close_rect: Rect2 = RECORDS_GEOMETRY.history_close_rect()
	var font := HangarAssets.font()
	var totals_top := panel.position.y + RECORDS_GEOMETRY.HISTORY_TOTALS_OFFSET \
		- font.get_ascent(RECORDS_GEOMETRY.HISTORY_ROW_SIZE)
	var balance_below := totals_top >= close_rect.end.y + 4.0
	_check("recordsBalanceBelowClose", balance_below,
		"CLOSE bas %.1f, solde haut %.1f" % [close_rect.end.y, totals_top])
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["closeBottom"] = close_rect.end.y
		(_captures.back() as Dictionary)["balanceTop"] = totals_top
	await _close(viewport, screen)
	_clean_save()


func _make_farm_screen(language: String) -> Array:
	Localizer.select_language(language, false)
	_clean_save()
	var catalog := MODULE_CATALOG.new()
	var state = SHIP_STATE.create_default(catalog)
	state.crystals = 0
	var viewport := _new_viewport()
	var screen = GAME_SCREEN.new()
	screen.size = Vector2(SIZE)
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.setup({"state": state, "savePath": SAVE_PATH, "farm": true,
		"farmSeed": 12345, "renderMode": true})
	screen.set_process(false)
	await get_tree().process_frame
	screen.advance_frames(170)
	var farm = screen.controller.enemies.farm
	farm.pending_crystals = 48
	farm.risk_bonus = 17
	farm.combo = 4
	farm.banner = ""
	farm.banner_frames = 0
	screen.controller.enemies.wave_banner = ""
	screen.controller.enemies.wave_banner_frames = 0
	screen.view.queue_redraw()
	screen.ui.queue_redraw()
	return [viewport, screen]


func _capture_farm() -> void:
	var pair = await _make_farm_screen("fr")
	var viewport: SubViewport = pair[0]
	var screen = pair[1]
	await _save(viewport, "farm-hud-fr.png",
		"Faille active en français : jauge de carburant de campagne masquée")
	_check("farmFuelGaugeHidden", not HUD_SKIN.shows_fuel_gauge(screen.controller),
		"jauge encore dessinée en Faille")
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["fuelGaugeShown"] = HUD_SKIN.shows_fuel_gauge(screen.controller)
	screen.call("_toggle_farm_extract")
	screen.view.queue_redraw()
	screen.ui.queue_redraw()
	await get_tree().process_frame
	var confirm_fr := DataStore.get_text("UI_FARM_CONFIRM")
	var again_fr := DataStore.get_text("UI_FARM_CLICK_AGAIN")
	await _save(viewport, "farm-extract-confirm-fr.png",
		"Confirmation d'extraction en français : libellés distincts et jauge masquée")
	var fr_ok := bool(screen.ui.farm_confirm) and not confirm_fr.is_empty() \
		and not again_fr.is_empty() and confirm_fr != again_fr
	_check("farmConfirmTextsDistinctFR", fr_ok,
		"« %s » / « %s »" % [confirm_fr, again_fr])
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["confirmText"] = confirm_fr
		(_captures.back() as Dictionary)["hintText"] = again_fr
		(_captures.back() as Dictionary)["fuelGaugeShown"] = HUD_SKIN.shows_fuel_gauge(screen.controller)
	await _close(viewport, screen)
	_clean_save()
	Localizer.select_language("default", false)

	pair = await _make_farm_screen("ru")
	viewport = pair[0]
	screen = pair[1]
	screen.call("_toggle_farm_extract")
	screen.view.queue_redraw()
	screen.ui.queue_redraw()
	await get_tree().process_frame
	var confirm_ru := DataStore.get_text("UI_FARM_CONFIRM")
	var again_ru := DataStore.get_text("UI_FARM_CLICK_AGAIN")
	await _save(viewport, "farm-extract-confirm-ru.png",
		"Confirmation d'extraction en russe : libellés distincts et jauge masquée")
	var ru_ok := bool(screen.ui.farm_confirm) and not confirm_ru.is_empty() \
		and not again_ru.is_empty() and confirm_ru != again_ru
	_check("farmConfirmTextsDistinctRU", ru_ok,
		"« %s » / « %s »" % [confirm_ru, again_ru])
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["confirmText"] = confirm_ru
		(_captures.back() as Dictionary)["hintText"] = again_ru
		(_captures.back() as Dictionary)["fuelGaugeShown"] = HUD_SKIN.shows_fuel_gauge(screen.controller)
	await _close(viewport, screen)
	_clean_save()
	Localizer.select_language("default", false)


func _capture_map() -> void:
	Localizer.select_language("default", false)
	STAGE_LAYOUT.force_fill_width = false
	var catalog := MODULE_CATALOG.new()
	var state = SHIP_STATE.create_default(catalog)
	for level_x in range(128):
		var level_y := MapModel.level_center_y(level_x)
		state.complete_level(level_x, level_y)
		if level_x == 127:
			state.completed_level = Vector2i(level_x, level_y)
	state.max_completed_level = 127
	state.current_level = Vector2i(127, MapModel.level_center_y(127))
	var packed := load(MAP_SCENE) as PackedScene
	var viewport := _new_viewport()
	var screen := packed.instantiate() as Control
	viewport.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	screen.call("setup", {"renderMode": true})
	screen.call("set_preview_state", state)
	screen.call("set_preview_shift", 127.0)
	screen.call("set_preview_grid_shift", Vector2.ZERO)
	await get_tree().process_frame
	await get_tree().process_frame
	var overlay: MapOverlay = screen.get("overlay")
	var home_visibility: Dictionary = overlay.button_visibility()
	await _save(viewport, "map-final.png",
		"Carte finale terminée au point de départ : aucun bouton Annuler")
	_check("mapCancelHiddenAtHome", not bool(home_visibility.get("cancel", true)),
		str(home_visibility))
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["buttonVisibility"] = home_visibility
	overlay.view_offset.x -= 48.0
	overlay.call("_clamp_view")
	overlay.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var panned_visibility: Dictionary = overlay.button_visibility()
	await _save(viewport, "map-panned.png",
		"Même carte finale après déplacement : le bouton Annuler réapparaît")
	_check("mapCancelShownAfterPan", bool(panned_visibility.get("cancel", false)),
		str(panned_visibility))
	if not _captures.is_empty():
		(_captures.back() as Dictionary)["buttonVisibility"] = panned_visibility
	await _close(viewport, screen)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	await _capture_wave_banner()
	await _capture_records_history()
	await _capture_farm()
	await _capture_map()
	STAGE_LAYOUT.force_fill_width = false
	Localizer.select_language("default", false)
	_clean_save()
	Audio.stop_music(false)
	Audio.stop_all_sfx()
	var report := {
		"ok": _failures.is_empty(),
		"version": App.VERSION,
		"viewport": [SIZE.x, SIZE.y],
		"captures": _captures,
		"checks": _checks,
		"failures": _failures,
	}
	var path := ProjectSettings.globalize_path(OUT_DIR + "capture-report.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  ", false) + "\n")
		file.close()
	print("CONTROL_CAPTURE_REPORT " + JSON.stringify(report))
	await get_tree().process_frame
	get_tree().quit(0 if _failures.is_empty() else 1)
