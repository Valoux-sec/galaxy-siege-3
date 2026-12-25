extends "res://scripts/menu/menu_records_tests.gd"


func _localization_pattern(value: String) -> String:
	var out := "(?s)"
	var index := 0
	var length := value.length()
	while index < length:
		var ch := value[index]
		if ch == "%":
			if index + 1 < length and value[index + 1] == "%":
				out += "%"
				index += 2
				continue
			var probe := index + 1
			while probe < length and ((value[probe] >= "0" and value[probe] <= "9") or value[probe] == "."):
				probe += 1
			if probe < length and (value[probe] == "d" or value[probe] == "s" or value[probe] == "f"):
				out += ".+"
				index = probe + 1
				continue
		if (String.chr(92) + "^$.|?*+()[]{}").contains(ch):
			out += String.chr(92) + ch
		else:
			out += ch
		index += 1
	return out


func _is_word_char(ch: String) -> bool:
	if ch.is_empty():
		return false
	var code := ch.unicode_at(0)
	if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122):
		return true
	if code >= 0xC0 and code <= 0x24F and code != 0xD7 and code != 0xF7:
		return true
	return code >= 0x400 and code <= 0x4FF


func _text_boundaries_ok(item: String, start: int, end: int) -> bool:
	if start < 0 or end <= start or end > item.length():
		return false
	if start > 0 and _is_word_char(item[start - 1]) and _is_word_char(item[start]):
		return false
	if end < item.length() and _is_word_char(item[end - 1]) and _is_word_char(item[end]):
		return false
	return true


func _contains_bounded_text(item: String, value: String) -> bool:
	if value.is_empty():
		return true
	var start := item.find(value)
	while start >= 0:
		if _text_boundaries_ok(item, start, start + value.length()):
			return true
		start = item.find(value, start + 1)
	return false


func _regex_match_bounded(item: String, regex: RegEx) -> bool:
	var offset := 0
	while offset <= item.length():
		var match := regex.search(item, offset)
		if match == null:
			return false
		var start := match.get_start()
		var end := match.get_end()
		if _text_boundaries_ok(item, start, end):
			return true
		offset = maxi(start + 1, offset + 1)
	return false


func _audit_missing_keys(result: Dictionary) -> Array:
	var unique := {}
	for screen_name in AUDIT_SCREENS:
		var entry: Dictionary = result.get(screen_name, {})
		for item in entry.get("texts", []):
			unique[str(item)] = true
	var missing: Array = []
	for key_value in DataStore.ui_text_keys():
		var key := str(key_value)
		var value := DataStore.get_text(key, "default")
		if value.is_empty():
			continue
		var found := false
		if not value.contains("%"):
			for item in unique.keys():
				if _contains_bounded_text(str(item), value):
					found = true
					break
		else:
			var regex := RegEx.new()
			regex.compile(_localization_pattern(value))
			for item in unique.keys():
				if _regex_match_bounded(str(item), regex):
					found = true
					break
		if not found:
			missing.append(key)
	return missing


func _audit_record(result: Dictionary, screen_name: String, canvas) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	canvas.finalize()
	for error in canvas.errors:
		entry["errors"].append(str(error))
	for text in canvas.texts:
		entry["texts"].append(str(text))
	result[screen_name] = entry


func _audit_fail(result: Dictionary, screen_name: String, message: String) -> void:
	var entry: Dictionary = result.get(screen_name, {"errors": [], "texts": []})
	entry["errors"].append(message)
	result[screen_name] = entry


func _audit_base_pending(options: Array, include_grabber: bool = true) -> Dictionary:
	var pending := {
		"levelX": 0, "levelY": 0, "returnRoute": "hangar",
		"crystals": 25, "baseCrystals": 18, "performanceBonus": 5,
		"bossBonus": 2, "bossStages": 3, "crystalsBefore": 1200,
		"lootCrystals": 4, "modulesAlive": 4, "modulesTotal": 5,
		"stored": 12, "options": options.duplicate(true),
	}
	pending["grabber"] = 2 if include_grabber else 0
	return pending


func _audit_restore_report_telemetry(state: GameState) -> void:
	state.time_frames = 3000
	state.damage_dealt = 86
	state.damage_received = 14
	state.shots_fired = 12
	state.shots_hit = 8
	state.enemies_destroyed = 4
	state.damage_by_weapon = {
		"10": {"damage": 54, "hits": 6}, "15": {"damage": 32, "hits": 2},
	}
	state.battle_report = {}


func _premultiplied_delta(data: PackedByteArray, a: int, b: int) -> float:
	var alpha_a := float(data[a + 3])
	var alpha_b := float(data[b + 3])
	var total := absf(alpha_a - alpha_b)
	for channel in range(3):
		total += absf(float(data[a + channel]) * alpha_a
			- float(data[b + channel]) * alpha_b) / 255.0
	return total


func _image_wrap_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var band := maxi(1, int(round(height * 0.06)))
	var lr_total := 0.0
	var lr_center_total := 0.0
	var lr_center_count := 0
	for y in range(height):
		var lr_delta := _premultiplied_delta(data, y * width * 4,
			(y * width + width - 1) * 4)
		lr_total += lr_delta
		if absi(y - (height >> 1)) <= band:
			lr_center_total += lr_delta
			lr_center_count += 1
	band = maxi(1, int(round(width * 0.06)))
	var tb_total := 0.0
	var tb_center_total := 0.0
	var tb_center_count := 0
	for x in range(width):
		var tb_delta := _premultiplied_delta(data, x * 4,
			((height - 1) * width + x) * 4)
		tb_total += tb_delta
		if absi(x - (width >> 1)) <= band:
			tb_center_total += tb_delta
			tb_center_count += 1
	return {
		"lr": lr_total / float(height * 4),
		"tb": tb_total / float(width * 4),
		"lr_center": lr_center_total / float(maxi(1, lr_center_count) * 4),
		"tb_center": tb_center_total / float(maxi(1, tb_center_count) * 4),
	}


func _image_inner_means(image: Image) -> Dictionary:
	var width := image.get_width()
	var height := image.get_height()
	var data := image.get_data()
	var lr_total := 0.0
	var lr_count := 0
	for y in range(0, height, 16):
		for x in range(0, width - 1, 16):
			var offset := (y * width + x) * 4
			lr_total += _premultiplied_delta(data, offset, offset + 4)
			lr_count += 1
	var tb_total := 0.0
	var tb_count := 0
	for y in range(0, height - 1, 16):
		for x in range(0, width, 16):
			var offset := (y * width + x) * 4
			tb_total += _premultiplied_delta(data, offset, offset + width * 4)
			tb_count += 1
	return {
		"lr": lr_total / float(maxi(1, lr_count) * 4),
		"tb": tb_total / float(maxi(1, tb_count) * 4),
	}


func _tile_regions_area(regions: Array) -> float:
	var total := 0.0
	for region_value in regions:
		var region := region_value as Dictionary
		total += (region["dest"] as Rect2).get_area()
	return total


func _tile_regions_inside(regions: Array, frame: Rect2, texture_size: Vector2) -> bool:
	for region_value in regions:
		var region := region_value as Dictionary
		var dest: Rect2 = region["dest"]
		var src: Rect2 = region["src"]
		if dest.size.x <= 0.0 or dest.size.y <= 0.0:
			return false
		if dest.position.x < frame.position.x - 0.01 \
				or dest.position.y < frame.position.y - 0.01 \
				or dest.end.x > frame.end.x + 0.01 \
				or dest.end.y > frame.end.y + 0.01:
			return false
		if src.position.x < -0.01 or src.position.y < -0.01 \
				or src.end.x > texture_size.x + 0.01 \
				or src.end.y > texture_size.y + 0.01:
			return false
	return true
