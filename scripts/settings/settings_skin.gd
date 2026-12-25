## Dessin de l'écran `settings` (aucun état, aucune entrée).
##
## Toutes les méthodes sont statiques et reçoivent le `Control` à dessiner :
## le skin ne garde rien d'une exécution à l'autre, donc un rendu est
## reproductible et testable sans instancier l'écran. La géométrie vient de
## `settings_geometry.gd`, elle-même adossée à `Data/ui/settings.json`.
##
## Pas de `class_name` (même raison que `settings_geometry.gd`).

const GEOMETRY := preload("res://scripts/settings/settings_geometry.gd")


static func draw(overlay, hover_key: String, pressed_key: String,
		pulse_time: float, show_confirm: bool, language_label: String,
		layout: Dictionary = {}, status_message: String = "",
		status_ok: bool = true, confirm_import: bool = false) -> void:
	## Point d'entrée unique appelé par `SettingsOverlay._draw()`.
	var stage: Rect2 = layout.get("confirm_scrim", GEOMETRY.CONFIRM_SCRIM)
	overlay.draw_rect(stage, Color("040d2090"))
	var panel := Rect2(stage.get_center() - Vector2(304, 185), Vector2(608, 332))
	overlay.draw_rect(panel, Color("071629e6"))
	overlay.draw_rect(panel, Color("345976"), false, 1.0)
	overlay.draw_rect(Rect2(panel.position, Vector2(panel.size.x, 2)), Color("66e5ff"))
	var rule := Rect2(panel.position + Vector2(32, 75), Vector2(544, 1))
	overlay.draw_rect(rule, Color("284663"))
	overlay.draw_rect(Rect2(rule.position + Vector2(252, -1), Vector2(40, 3)), Color("ffb950"))
	_draw_title(overlay, layout)
	_draw_button(overlay, "music",
		layout.get("music_rect", GEOMETRY.music_rect()),
		layout.get("music_position", GEOMETRY.music_position()),
		GEOMETRY.MUSIC_TEXTURE, GEOMETRY.music_frame(), hover_key, pressed_key, pulse_time)
	_draw_button(overlay, "fx",
		layout.get("fx_rect", GEOMETRY.fx_rect()),
		layout.get("fx_position", GEOMETRY.fx_position()),
		GEOMETRY.FX_TEXTURE, GEOMETRY.fx_frame(), hover_key, pressed_key, pulse_time)
	_draw_button(overlay, "home",
		layout.get("home_rect", GEOMETRY.home_rect()),
		layout.get("home_position", GEOMETRY.home_position()),
		GEOMETRY.HOME_TEXTURE, 0, hover_key, pressed_key, pulse_time)
	_draw_button(overlay, "reset",
		layout.get("reset_rect", GEOMETRY.reset_rect()),
		layout.get("reset_position", GEOMETRY.reset_position()),
		GEOMETRY.RESET_TEXTURE, 0, hover_key, pressed_key, pulse_time)
	_draw_button(overlay, "continue",
		layout.get("continue_rect", GEOMETRY.continue_rect()),
		layout.get("continue_position", GEOMETRY.continue_position()),
		GEOMETRY.CONT_TEXTURE, 0, hover_key, pressed_key, pulse_time)
	_draw_lang_button(overlay, hover_key, pressed_key, pulse_time, language_label, layout)
	_draw_text_button(overlay, "export",
		layout.get("export_rect", GEOMETRY.export_rect()),
		DataStore.get_text("UI_SETTINGS_EXPORT", "default"), hover_key, pressed_key,
		Color(0.32, 0.78, 0.92))
	_draw_text_button(overlay, "import",
		layout.get("import_rect", GEOMETRY.import_rect()),
		DataStore.get_text("UI_SETTINGS_IMPORT", "default"), hover_key, pressed_key,
		Color(0.95, 0.68, 0.32))
	if not status_message.is_empty() and not show_confirm:
		_draw_status(overlay, status_message, status_ok, layout)
	if show_confirm:
		_draw_confirm(overlay, hover_key, layout, confirm_import)


static func _draw_title(overlay, layout: Dictionary = {}) -> void:
	overlay.draw_string(HangarAssets.font(),
		layout.get("title_position", GEOMETRY.TITLE_POSITION),
		DataStore.get_text("SETTINGS", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.TITLE_WIDTH, GEOMETRY.TITLE_SIZE,
		Color(0.86, 0.9, 1.0, 0.98))


static func _draw_button(overlay, key: String, rect: Rect2, at: Vector2,
		texture_id: int, frame: int, hover_key: String, pressed_key: String,
		pulse_time: float) -> void:
	var hovered := hover_key == key
	var pressed := pressed_key == key
	var scale_value := GEOMETRY.SCALE_HOVER if hovered else 1.0
	if pressed:
		scale_value = GEOMETRY.SCALE_PRESSED
	var tint := Color(1, 1, 1, 1.0 if hovered else GEOMETRY.ALPHA_IDLE)
	if hovered:
		_pulse(overlay, at, scale_value, pulse_time)
	var texture := HangarAssets.texture(texture_id, frame)
	if texture == null:
		# Repli vectoriel : un bouton sans art doit rester visible et cliquable
		# (les autres overlays du projet font de même).
		overlay.draw_rect(rect, Color(0.16, 0.24, 0.3, 0.9), true)
		overlay.draw_rect(rect, Color(0.4, 0.9, 0.78, 0.55), false, 1.0)
		return
	var natural := HangarAssets.display_size(texture)
	# Les textures HD (reset, continuer) sont plus grandes que leur bouton :
	# les ajuster au rectangle, sinon elles débordent sur tout l'écran.
	var fit := minf(rect.size.x / maxf(natural.x, 1.0),
		rect.size.y / maxf(natural.y, 1.0))
	var drawn := natural * fit
	overlay.draw_set_transform(at, 0.0, Vector2.ONE * scale_value)
	overlay.draw_texture_rect(texture, Rect2(-drawn / 2.0, drawn), false, tint)
	overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _draw_lang_button(overlay, hover_key: String,
		pressed_key: String, pulse_time: float, language_label: String,
		layout: Dictionary = {}) -> void:
	## Bouton langue encadré, dans le même style carré que les autres boutons
	## de l'écran : le libellé « FR »/« EN »/« RU » n'est plus un texte nu.
	var rect: Rect2 = layout.get("lang_rect", GEOMETRY.lang_rect())
	var hovered := hover_key == "lang"
	var pressed := pressed_key == "lang"
	var scale_value := GEOMETRY.SCALE_HOVER if hovered else 1.0
	if pressed:
		scale_value = GEOMETRY.SCALE_PRESSED
	if hovered:
		_pulse(overlay, layout.get("lang_pulse_center", rect.get_center()),
			scale_value, pulse_time)
	overlay.draw_rect(rect, Color("12334c") if not pressed else Color("245270"), true)
	overlay.draw_rect(rect,
		Color("b0f5ff") if hovered else Color("66e5ff"),
		false, 1.5)
	var font := HangarAssets.font()
	var size := 16
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	overlay.draw_string(font, Vector2(rect.position.x, baseline), language_label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size,
		Color("ecfcff"))


static func _draw_text_button(overlay, key: String, rect: Rect2,
		label: String, hover_key: String, pressed_key: String, color: Color) -> void:
	var hovered := hover_key == key
	var pressed := pressed_key == key
	var alpha_fill := 0.24 if pressed else (0.16 if hovered else 0.09)
	var border_alpha := 0.98 if (hovered or pressed) else 0.62
	overlay.draw_rect(rect, Color(0.04, 0.08, 0.13, 0.86), true)
	overlay.draw_rect(rect, Color(color.r, color.g, color.b, alpha_fill), true)
	overlay.draw_rect(rect, Color(color.r, color.g, color.b, border_alpha), false, 1.4)
	var font := HangarAssets.font()
	var size := GEOMETRY.EXPORT_IMPORT_LABEL_SIZE
	var baseline := rect.position.y + rect.size.y * 0.5 \
		+ (font.get_ascent(size) - font.get_descent(size)) * 0.5
	overlay.draw_string(font, Vector2(rect.position.x, baseline), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, size,
		Color(0.94, 0.98, 1.0, 1.0 if (hovered or pressed) else 0.92))


static func _draw_status(overlay, message: String, ok: bool,
		layout: Dictionary = {}) -> void:
	var at: Vector2 = layout.get("status_position", GEOMETRY.status_position())
	overlay.draw_string(HangarAssets.font(), at, message,
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.STATUS_WIDTH, GEOMETRY.STATUS_SIZE,
		GEOMETRY.STATUS_OK_COLOR if ok else GEOMETRY.STATUS_ERROR_COLOR)


static func _pulse(overlay, at: Vector2, scale_value: float,
		pulse_time: float) -> void:
	var pulse := GEOMETRY.PULSE_BASE + GEOMETRY.PULSE_AMPLITUDE * sin(pulse_time * GEOMETRY.PULSE_SPEED)
	overlay.draw_circle(at, GEOMETRY.PULSE_RADIUS * scale_value,
		Color(0.3, 0.92, 0.72, pulse))


static func _draw_confirm(overlay, hover_key: String,
		layout: Dictionary = {}, confirm_import: bool = false) -> void:
	var panel: Rect2 = layout.get("confirm_panel", GEOMETRY.CONFIRM_PANEL)
	overlay.draw_rect(layout.get("confirm_scrim", GEOMETRY.CONFIRM_SCRIM),
		Color(0.01, 0.02, 0.04, 0.82))
	overlay.draw_rect(panel, Color(0.05, 0.08, 0.12, 0.99))
	overlay.draw_rect(panel, Color(0.4, 0.82, 0.7, 0.55), false, 1.5)
	var font := HangarAssets.font()
	overlay.draw_string(font,
		layout.get("confirm_title_position", GEOMETRY.CONFIRM_TITLE_POSITION),
		DataStore.get_text("UI_SETTINGS_IMPORT" if confirm_import else "SUREENEW_TITLE", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.CONFIRM_TITLE_WIDTH,
		GEOMETRY.CONFIRM_TITLE_SIZE, Color(0.9, 0.84, 1.0, 0.98))
	overlay.draw_string(font,
		layout.get("confirm_text_position", GEOMETRY.CONFIRM_TEXT_POSITION),
		DataStore.get_text("UI_SETTINGS_IMPORT_CONFIRM" if confirm_import else "SUREENEW_TEXT", "default"),
		HORIZONTAL_ALIGNMENT_CENTER, GEOMETRY.CONFIRM_TITLE_WIDTH,
		GEOMETRY.CONFIRM_TEXT_SIZE, Color(0.76, 0.86, 0.92, 0.9))
	_draw_confirm_button(overlay,
		layout.get("confirm_yes_rect", GEOMETRY.confirm_yes_rect()),
		DataStore.get_text("YES", "default"), "yes", hover_key, Color(0.28, 0.9, 0.58))
	_draw_confirm_button(overlay,
		layout.get("confirm_no_rect", GEOMETRY.confirm_no_rect()),
		DataStore.get_text("NO", "default"), "no", hover_key, Color(1.0, 0.45, 0.38))


static func _draw_confirm_button(overlay, rect: Rect2, label: String,
		key: String, hover_key: String, color: Color) -> void:
	var hovered := hover_key == key
	overlay.draw_rect(rect, Color(color.r, color.g, color.b, 0.18 if hovered else 0.08), true)
	overlay.draw_rect(rect, Color(color.r, color.g, color.b, 0.9 if hovered else 0.55), false, 1.0)
	overlay.draw_string(HangarAssets.font(),
		rect.position + Vector2(0, GEOMETRY.CONFIRM_LABEL_DY), label,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, GEOMETRY.CONFIRM_LABEL_SIZE,
		Color(0.92, 0.98, 1.0, 0.96))