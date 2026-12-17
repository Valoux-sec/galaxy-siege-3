extends RefCounted
## Catalogue des infobulles : chaque clé explique à quoi sert la fonctionnalité,
## quand l'utiliser et quel avantage elle apporte. Les textes sont dans
## Data/ux_texts.json (EN/FR/RU).

const UX_TEXTS := preload("res://scripts/ux/ux_texts.gd")
const GUIDE_MODEL := preload("res://scripts/ux/guide_model.gd")


static func keys() -> Array:
	return GUIDE_MODEL.tooltip_keys()


static func has(key: String) -> bool:
	return GUIDE_MODEL.tooltip_keys().has(key)


static func get_tip(key: String) -> Dictionary:
	if not has(key):
		return {}
	var upper := key.to_upper()
	return {
		"key": key,
		"title": UX_TEXTS.t("UX_TIP_%s_TITLE" % upper),
		"use": UX_TEXTS.t("UX_TIP_%s_USE" % upper),
		"when": UX_TEXTS.t("UX_TIP_%s_WHEN" % upper),
		"gain": UX_TEXTS.t("UX_TIP_%s_GAIN" % upper),
	}


static func tooltip_key_for_route(route: String) -> String:
	if route == "game":
		return "continue"
	if route == "progress":
		return "progress"
	if route == "hangar" or route == "map" or route == "shop" or route == "craft" or route == "farm":
		return route
	return "objectives"
