extends RefCounted
## Modèle des badges du hangar et du tutoriel guidé.
##
## Toutes les valeurs viennent de l'état réel `ShipState` et des règles
## `ProgressRules` : aucun niveau, coût ou récompense n'est inventé.

const LAB_ENGINEERS := 4


static func hangar_badges(state: ShipState, shop_seen: Array = []) -> Dictionary:
	## `shop_seen` contient les clés « type-niveau » déjà vues dans la boutique :
	## la pastille boutique ne signale que les modules débloqués non vus et
	## abordables, comme ShopItem.alertNeed dans l'original.
	var badges := {}
	if state == null:
		return badges
	var next_cost := 0
	if state.ship_level < ShipState.MAX_SHIP_LEVEL:
		next_cost = state.ship_upgrade_cost(state.ship_level + 1)
	if next_cost > 0 and state.crystals >= next_cost:
		badges["ship_upgrade"] = "!"
	var new_affordable := false
	if state.catalog != null:
		for pair_value in state.unlocked_modules:
			if typeof(pair_value) != TYPE_ARRAY or (pair_value as Array).size() < 2:
				continue
			var pair := pair_value as Array
			var type_id := int(pair[0])
			var level := int(pair[1])
			if ProgressRules.is_premium_type(type_id):
				continue
			var price := int(state.catalog.stats_for(type_id, level).get("price", -1))
			var unseen := not shop_seen.has("%d-%d" % [type_id, level])
			if price >= 0 and price <= state.crystals and unseen:
				new_affordable = true
				break
	if new_affordable:
		badges["shop"] = "!"
	if state.engineers >= LAB_ENGINEERS and state.crystals_r >= 1 \
			and state.crystals_g >= 1 and state.crystals_b >= 1:
		badges["craft"] = "!"
	if state.farm_runs == 0:
		badges["farm"] = "!"
	return badges


static func tutorial_steps(stage: String, lab_visible: bool) -> Array:
	if stage == "hangar":
		var steps: Array = [
			{"id": "hangar_module", "screen": "hangar", "title_key": "UX_TUT_HANGAR_MODULE_TITLE", "text_key": "UX_TUT_HANGAR_MODULE_TEXT", "rect": "store", "icon": "crew"},
			{"id": "hangar_upgrade", "screen": "hangar", "title_key": "UX_TUT_HANGAR_UPGRADE_TITLE", "text_key": "UX_TUT_HANGAR_UPGRADE_TEXT", "rect": "ship_upgrade", "icon": "rocket"},
			{"id": "hangar_map", "screen": "hangar", "title_key": "UX_TUT_HANGAR_MAP_TITLE", "text_key": "UX_TUT_HANGAR_MAP_TEXT", "rect": "map", "icon": "map"},
			{"id": "hangar_shop", "screen": "hangar", "title_key": "UX_TUT_HANGAR_SHOP_TITLE", "text_key": "UX_TUT_HANGAR_SHOP_TEXT", "rect": "shop", "icon": "shop"},
			{"id": "hangar_farm", "screen": "hangar", "title_key": "UX_TUT_HANGAR_FARM_TITLE", "text_key": "UX_TUT_HANGAR_FARM_TEXT", "rect": "farm", "icon": "rift"},
			{"id": "hangar_launch", "screen": "hangar", "title_key": "UX_TUT_HANGAR_LAUNCH_TITLE", "text_key": "UX_TUT_HANGAR_LAUNCH_TEXT", "rect": "launch", "icon": "rocket"},
		]
		if lab_visible:
			steps.append({"id": "hangar_craft", "screen": "hangar", "title_key": "UX_TUT_HANGAR_CRAFT_TITLE", "text_key": "UX_TUT_HANGAR_CRAFT_TEXT", "rect": "craft", "icon": "craft"})
		steps.append({"id": "hangar_ready", "screen": "hangar", "title_key": "UX_TUT_HANGAR_READY_TITLE", "text_key": "UX_TUT_HANGAR_READY_TEXT", "rect": "", "icon": "map", "final_key": "UX_TUT_OPEN_MAP"})
		return steps
	return []


static func tooltip_keys() -> Array:
	return [
		"continue", "trophies", "settings", "records",
		"map", "shop", "craft", "farm", "launch", "fuel", "capacity",
		"modules", "crystals", "ship_upgrade", "ship_level", "containers", "sell",
	]
