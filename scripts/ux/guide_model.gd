extends RefCounted
## Modèle de progression, d'objectifs dynamiques et de tutoriel.
##
## Toutes les valeurs viennent de l'état réel `ShipState` et des règles
## `ProgressRules` : aucun niveau, coût ou récompense n'est inventé.

const TROPHY_ORDER := ["KILL3BOSS", "SAVE20", "BUILD45", "UPGRADE20", "WINNER"]
const TUTORIAL_DASHBOARD_COUNT := 4
const FLEET_TARGET := 6
const FARM_WAVE_TARGET := 5
const LAB_ENGINEERS := 4


static func _completed_count(state: ShipState) -> int:
	var count := 0
	for key in state.completed_levels.keys():
		if bool(state.completed_levels[key]):
			count += 1
	return count


static func _has_crafted_module(state: ShipState) -> bool:
	for module in state.modules.values():
		if module is ShipModule and (module as ShipModule).type_id == 50:
			return true
	return false


static func _non_premium_types(state: ShipState) -> Array:
	var result: Array = []
	if state == null or state.catalog == null:
		return result
	for value in state.catalog.type_order:
		var type_id := int(value)
		if not ProgressRules.is_premium_type(type_id):
			result.append(type_id)
	return result


static func _module_title(type_id: int) -> String:
	var data := DataStore.get_module(type_id)
	var key := str(data.get("nameKey", str(type_id)))
	var title := DataStore.get_text(key, "default")
	return title if not title.is_empty() else key


static func progression_summary(state: ShipState) -> Dictionary:
	var summary := {
		"campaign_done": 0,
		"campaign_total": ProgressRules.FINAL_LEVEL + 1,
		"campaign_ratio": 0.0,
		"next_planet": 1,
		"current_planet": 1,
		"ship_level": 1,
		"ship_max": ShipState.MAX_SHIP_LEVEL,
		"ship_ratio": 0.0,
		"ship_next_cost": 0,
		"ship_affordable": false,
		"ship_maxed": false,
		"trophies_done": 0,
		"trophies_total": TROPHY_ORDER.size(),
		"trophies_ratio": 0.0,
		"trophy_next": {},
		"trophies": [],
		"tech": [],
		"tech_unlocked": 0,
		"tech_total": 0,
		"tech_ratio": 0.0,
		"milestones": [],
		"milestones_done": 0,
		"milestones_total": 8,
		"modules_total": 0,
		"modules_ship": 0,
		"modules_store": 0,
		"port_size": 0,
		"port_max": ProgressRules.MAX_PORT_SIZE,
		"engineers": 0,
		"containers": 0,
		"crystals": 0,
		"crystals_r": 0,
		"crystals_g": 0,
		"crystals_b": 0,
		"has_crafted": false,
		"can_craft": false,
		"affordable_shop": false,
		"farm_best_wave": 0,
		"farm_runs": 0,
		"farm_best_combo": 0,
		"farm_total_crystals": 0,
		"score": 0,
		"tries": 0,
		"pending_reward": false,
		"objectives_done": 0,
		"objectives_total": 0,
	}
	if state == null:
		return summary
	var completed := _completed_count(state)
	var total_levels := ProgressRules.FINAL_LEVEL + 1
	summary["campaign_done"] = completed
	summary["campaign_total"] = total_levels
	summary["campaign_ratio"] = clampf(float(completed) / float(maxi(1, total_levels)), 0.0, 1.0)
	var next_index := clampi(state.max_completed_level, 0, ProgressRules.FINAL_LEVEL)
	if state.is_level_completed(next_index, 0) and next_index < ProgressRules.FINAL_LEVEL:
		next_index += 1
	summary["next_planet"] = next_index + 1
	summary["current_planet"] = state.current_level.x + 1
	summary["ship_level"] = state.ship_level
	summary["ship_max"] = ShipState.MAX_SHIP_LEVEL
	summary["ship_ratio"] = clampf(float(state.ship_level) / float(ShipState.MAX_SHIP_LEVEL), 0.0, 1.0)
	summary["ship_maxed"] = state.ship_level >= ShipState.MAX_SHIP_LEVEL
	var next_cost := 0
	if not bool(summary["ship_maxed"]):
		next_cost = state.ship_upgrade_cost(state.ship_level + 1)
	summary["ship_next_cost"] = next_cost
	summary["ship_affordable"] = next_cost > 0 and state.crystals >= next_cost
	summary["modules_total"] = state.modules.size()
	summary["modules_ship"] = state.get_ship_modules().size()
	summary["modules_store"] = state.get_store_modules().size()
	summary["port_size"] = state.port_size
	summary["engineers"] = state.engineers
	summary["containers"] = state.containers.size()
	summary["crystals"] = state.crystals
	summary["crystals_r"] = state.crystals_r
	summary["crystals_g"] = state.crystals_g
	summary["crystals_b"] = state.crystals_b
	summary["has_crafted"] = _has_crafted_module(state)
	summary["can_craft"] = state.engineers >= LAB_ENGINEERS and state.crystals_r >= 1 \
		and state.crystals_g >= 1 and state.crystals_b >= 1
	summary["farm_best_wave"] = state.farm_best_wave
	summary["farm_runs"] = state.farm_runs
	summary["farm_best_combo"] = state.farm_best_combo
	summary["farm_total_crystals"] = state.farm_total_crystals
	summary["score"] = state.score
	summary["tries"] = state.tries
	summary["pending_reward"] = not state.pending_reward.is_empty()
	# Trophées réels : noms et cibles de ShipState.
	var trophies: Array = []
	var trophies_done := 0
	var trophy_next: Dictionary = {}
	for name in TROPHY_ORDER:
		var target := state.achievement_target(name)
		var progress := state.achievement_progress(name)
		var done := bool(state.achievements.get(name, false))
		if done:
			trophies_done += 1
		var entry := {
			"name": name,
			"title": DataStore.get_text("A_" + name, "default"),
			"desc": DataStore.get_text("AN_" + name, "default"),
			"progress": progress,
			"target": target,
			"ratio": clampf(float(progress) / float(maxi(1, target)), 0.0, 1.0),
			"done": done,
		}
		trophies.append(entry)
		if not done and trophy_next.is_empty():
			trophy_next = entry
	summary["trophies"] = trophies
	summary["trophies_done"] = trophies_done
	summary["trophies_total"] = TROPHY_ORDER.size()
	summary["trophies_ratio"] = clampf(float(trophies_done) / float(TROPHY_ORDER.size()), 0.0, 1.0)
	summary["trophy_next"] = trophy_next
	# Technologies réelles : types non premium du catalogue et niveau débloqué.
	var tech: Array = []
	var unlocked_types := 0
	var types := _non_premium_types(state)
	for value in types:
		var type_id := int(value)
		var level := ProgressRules.max_unlocked(state, type_id)
		var unlocked := level > 0
		if unlocked:
			unlocked_types += 1
		var max_level := 10
		if state.catalog != null:
			max_level = state.catalog.max_level_for(type_id)
		tech.append({
			"type_id": type_id,
			"name": _module_title(type_id),
			"level": level,
			"max_level": max_level,
			"unlocked": unlocked,
		})
	summary["tech"] = tech
	summary["tech_unlocked"] = unlocked_types
	summary["tech_total"] = types.size()
	summary["tech_ratio"] = clampf(float(unlocked_types) / float(maxi(1, types.size())), 0.0, 1.0)
	# Achat abordable à la boutique : un module débloqué non premium dont le
	# prix réel du catalogue tient dans les cristaux disponibles.
	var affordable := false
	for pair_value in state.unlocked_modules:
		if typeof(pair_value) != TYPE_ARRAY or (pair_value as Array).size() < 2:
			continue
		var pair := pair_value as Array
		var type_id := int(pair[0])
		var level := int(pair[1])
		if ProgressRules.is_premium_type(type_id):
			continue
		if state.catalog == null:
			continue
		var price := int(state.catalog.stats_for(type_id, level).get("price", -1))
		if price >= 0 and price <= state.crystals:
			affordable = true
			break
	summary["affordable_shop"] = affordable
	# Étapes clés, toutes adossées à un compteur réel.
	var milestones: Array = [
		{"id": "first", "title_key": "UX_PROG_STEP_FIRST", "done": completed >= 1, "progress": mini(completed, 1), "target": 1},
		{"id": "ship5", "title_key": "UX_PROG_STEP_SHIP5", "done": state.ship_level >= 5, "progress": mini(state.ship_level, 5), "target": 5},
		{"id": "ship10", "title_key": "UX_PROG_STEP_SHIP10", "done": state.ship_level >= 10, "progress": mini(state.ship_level, 10), "target": 10},
		{"id": "lab", "title_key": "UX_PROG_STEP_LAB", "done": state.engineers >= LAB_ENGINEERS, "progress": mini(state.engineers, LAB_ENGINEERS), "target": LAB_ENGINEERS},
		{"id": "craft", "title_key": "UX_PROG_STEP_CRAFT", "done": bool(summary["has_crafted"]), "progress": 1 if bool(summary["has_crafted"]) else 0, "target": 1},
		{"id": "farm", "title_key": "UX_PROG_STEP_FARM", "done": state.farm_best_wave >= FARM_WAVE_TARGET, "progress": mini(state.farm_best_wave, FARM_WAVE_TARGET), "target": FARM_WAVE_TARGET},
		{"id": "port", "title_key": "UX_PROG_STEP_PORT", "done": state.port_size >= ProgressRules.MAX_PORT_SIZE, "progress": mini(state.port_size, ProgressRules.MAX_PORT_SIZE), "target": ProgressRules.MAX_PORT_SIZE},
		{"id": "win", "title_key": "UX_PROG_STEP_WIN", "done": completed >= total_levels, "progress": completed, "target": total_levels},
	]
	var milestones_done := 0
	for entry_value in milestones:
		if bool((entry_value as Dictionary)["done"]):
			milestones_done += 1
	summary["milestones"] = milestones
	summary["milestones_done"] = milestones_done
	summary["milestones_total"] = milestones.size()
	var objective_list := _objectives_with_summary(state, summary)
	var done_count := 0
	for objective in objective_list:
		if bool(objective["done"]):
			done_count += 1
	summary["objectives_done"] = done_count
	summary["objectives_total"] = objective_list.size()
	return summary


static func _objective(id: String, title_key: String, desc_key: String, next_key: String,
		icon: String, route: String, action_key: String, progress: int, target: int,
		done: bool, priority: int, next_args: Array = []) -> Dictionary:
	var safe_target := maxi(1, target)
	var safe_progress := clampi(progress, 0, safe_target)
	return {
		"id": id,
		"title_key": title_key,
		"desc_key": desc_key,
		"next_key": next_key,
		"next_args": next_args,
		"icon": icon,
		"route": route,
		"action_key": action_key,
		"progress": safe_progress,
		"target": safe_target,
		"ratio": clampf(float(safe_progress) / float(safe_target), 0.0, 1.0),
		"done": done,
		"priority": priority,
	}


static func objectives(state: ShipState) -> Array:
	## Objectifs recommandés, recalculés depuis l'état réel. Les actifs sont
	## triés par priorité ; les accomplis restent visibles dans leur section.
	if state == null:
		return []
	return _objectives_with_summary(state, progression_summary(state))


static func _objectives_with_summary(state: ShipState, summary: Dictionary) -> Array:
	var active: Array = []
	var done_list: Array = []
	if state == null:
		return active
	var completed := int(summary["campaign_done"])
	if not state.pending_reward.is_empty():
		active.append(_objective("reward", "UX_OBJ_REWARD_TITLE", "UX_OBJ_REWARD_DESC",
			"UX_OBJ_REWARD_NEXT", "star", "game", "UX_OBJ_GO_GAME", 0, 1, false, 0))
	var first_done := completed > 0
	var first := _objective("first_planet", "UX_OBJ_FIRST_TITLE", "UX_OBJ_FIRST_DESC",
		"UX_OBJ_FIRST_NEXT", "rocket", "hangar", "UX_OBJ_GO_HANGAR",
		1 if first_done else 0, 1, first_done, 1)
	if first_done:
		done_list.append(first)
	else:
		active.append(first)
	if state.containers.size() > 0:
		active.append(_objective("container", "UX_OBJ_CONTAINER_TITLE", "UX_OBJ_CONTAINER_DESC",
			"UX_OBJ_CONTAINER_NEXT", "capacity", "hangar", "UX_OBJ_GO_HANGAR", 0, 1, false, 1))
	var campaign_done := completed >= ProgressRules.FINAL_LEVEL + 1
	var campaign := _objective("campaign", "UX_OBJ_CAMPAIGN_TITLE", "UX_OBJ_CAMPAIGN_DESC",
		"UX_OBJ_CAMPAIGN_NEXT", "map", "map", "UX_OBJ_GO_MAP", completed,
		ProgressRules.FINAL_LEVEL + 1, campaign_done, 2)
	if campaign_done:
		done_list.append(campaign)
	else:
		active.append(campaign)
	var ship_maxed := state.ship_level >= ShipState.MAX_SHIP_LEVEL
	var ship_next_key := "UX_OBJ_SHIP_MAX_NEXT" if ship_maxed else "UX_OBJ_SHIP_NEXT"
	var ship_args: Array = [] if ship_maxed else [int(summary["ship_next_cost"])]
	var ship := _objective("ship", "UX_OBJ_SHIP_TITLE", "UX_OBJ_SHIP_DESC", ship_next_key,
		"rocket", "hangar", "UX_OBJ_GO_HANGAR", state.ship_level, ShipState.MAX_SHIP_LEVEL,
		ship_maxed, 3, ship_args)
	if ship_maxed:
		done_list.append(ship)
	else:
		active.append(ship)
	var fleet_done := int(summary["modules_total"]) >= FLEET_TARGET
	var fleet := _objective("fleet", "UX_OBJ_FLEET_TITLE", "UX_OBJ_FLEET_DESC",
		"UX_OBJ_FLEET_NEXT", "shop", "shop", "UX_OBJ_GO_SHOP", int(summary["modules_total"]),
		FLEET_TARGET, fleet_done, 4)
	if fleet_done:
		done_list.append(fleet)
	else:
		active.append(fleet)
	if state.engineers < LAB_ENGINEERS:
		active.append(_objective("lab", "UX_OBJ_LAB_TITLE", "UX_OBJ_LAB_DESC",
			"UX_OBJ_LAB_NEXT", "crew", "hangar", "UX_OBJ_GO_HANGAR", state.engineers,
			LAB_ENGINEERS, false, 2))
	else:
		var colors := 0
		if state.crystals_r >= 1:
			colors += 1
		if state.crystals_g >= 1:
			colors += 1
		if state.crystals_b >= 1:
			colors += 1
		var crafted := bool(summary["has_crafted"])
		var craft := _objective("craft", "UX_OBJ_CRAFT_TITLE", "UX_OBJ_CRAFT_DESC",
			"UX_OBJ_CRAFT_NEXT", "craft", "craft", "UX_OBJ_GO_CRAFT",
			3 if crafted else colors, 3, crafted, 3)
		if crafted:
			done_list.append(craft)
		else:
			active.append(craft)
	var farm_done := state.farm_best_wave >= FARM_WAVE_TARGET
	var farm := _objective("farm", "UX_OBJ_FARM_TITLE", "UX_OBJ_FARM_DESC",
		"UX_OBJ_FARM_NEXT", "rift", "farm", "UX_OBJ_GO_FARM", state.farm_best_wave,
		FARM_WAVE_TARGET, farm_done, 5)
	if farm_done:
		done_list.append(farm)
	else:
		active.append(farm)
	var trophy_next: Dictionary = summary["trophy_next"]
	var trophy_done := trophy_next.is_empty()
	var trophy_progress := 5
	var trophy_target := 5
	if not trophy_done:
		trophy_progress = int(trophy_next["progress"])
		trophy_target = int(trophy_next["target"])
	var trophy := _objective("trophy", "UX_OBJ_TROPHY_TITLE", "UX_OBJ_TROPHY_DESC",
		"UX_OBJ_TROPHY_NEXT", "star", "progress", "UX_OBJ_GO_PROGRESS",
		trophy_progress, trophy_target, trophy_done, 6)
	if trophy_done:
		done_list.append(trophy)
	else:
		active.append(trophy)
	var tech_total := int(summary["tech_total"])
	var tech_unlocked := int(summary["tech_unlocked"])
	var tech_done := tech_total > 0 and tech_unlocked >= tech_total
	var tech := _objective("tech", "UX_OBJ_TECH_TITLE", "UX_OBJ_TECH_DESC",
		"UX_OBJ_TECH_NEXT", "craft", "progress", "UX_OBJ_GO_PROGRESS",
		tech_unlocked, maxi(1, tech_total), tech_done, 7)
	if tech_done:
		done_list.append(tech)
	else:
		active.append(tech)
	var port_done := state.port_size >= ProgressRules.MAX_PORT_SIZE
	var port := _objective("port", "UX_OBJ_PORT_TITLE", "UX_OBJ_PORT_DESC",
		"UX_OBJ_PORT_NEXT", "capacity", "hangar", "UX_OBJ_GO_HANGAR",
		state.port_size, ProgressRules.MAX_PORT_SIZE, port_done, 8)
	if port_done:
		done_list.append(port)
	else:
		active.append(port)
	active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["priority"]) == int(b["priority"]):
			return str(a["id"]) < str(b["id"])
		return int(a["priority"]) < int(b["priority"]))
	done_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["priority"]) < int(b["priority"]))
	var result: Array = []
	result.append_array(active)
	result.append_array(done_list)
	return result


static func active_objectives(state: ShipState) -> Array:
	var result: Array = []
	for objective in objectives(state):
		if not bool(objective["done"]):
			result.append(objective)
	return result


static func done_objectives(state: ShipState) -> Array:
	var result: Array = []
	for objective in objectives(state):
		if bool(objective["done"]):
			result.append(objective)
	return result


static func top_objective(state: ShipState) -> Dictionary:
	var active := active_objectives(state)
	if active.is_empty():
		return {}
	return active[0]


static func alerts(state: ShipState) -> Array:
	## Événements et occasions immédiates, dans l'ordre d'utilité.
	var result: Array = []
	if state == null:
		return result
	var summary := progression_summary(state)
	if not state.pending_reward.is_empty():
		result.append({"key": "reward", "icon": "star", "text_key": "UX_DASH_ALERT_REWARD", "args": [], "route": "game"})
	if bool(summary["ship_affordable"]):
		result.append({"key": "upgrade", "icon": "rocket", "text_key": "UX_DASH_ALERT_UPGRADE", "args": [int(summary["ship_next_cost"])], "route": "hangar"})
	if state.containers.size() > 0:
		result.append({"key": "containers", "icon": "capacity", "text_key": "UX_DASH_ALERT_CONTAINER", "args": [state.containers.size()], "route": "hangar"})
	if bool(summary["affordable_shop"]):
		result.append({"key": "shop", "icon": "shop", "text_key": "UX_DASH_ALERT_SHOP", "args": [], "route": "shop"})
	if bool(summary["can_craft"]):
		result.append({"key": "craft", "icon": "craft", "text_key": "UX_DASH_ALERT_CRAFT", "args": [], "route": "craft"})
	if state.farm_best_wave > 0:
		result.append({"key": "farm", "icon": "rift", "text_key": "UX_DASH_ALERT_FARM", "args": [state.farm_best_wave], "route": "farm"})
	if state.engineers < LAB_ENGINEERS:
		result.append({"key": "lab", "icon": "crew", "text_key": "UX_DASH_ALERT_LAB", "args": [state.engineers], "route": "hangar"})
	return result


static func dashboard_badges(state: ShipState) -> Dictionary:
	var badges := {}
	if state == null:
		return badges
	var summary := progression_summary(state)
	if bool(summary["ship_affordable"]) or state.containers.size() > 0 or not state.pending_reward.is_empty():
		badges["hangar"] = "!"
	if bool(summary["affordable_shop"]):
		badges["shop"] = "!"
	if bool(summary["can_craft"]):
		badges["craft"] = "!"
	if state.farm_runs == 0:
		badges["farm"] = "!"
	var active := active_objectives(state)
	if not active.is_empty():
		badges["objectives"] = str(mini(active.size(), 9))
	return badges


static func hangar_badges(state: ShipState) -> Dictionary:
	var badges := {}
	if state == null:
		return badges
	var summary := progression_summary(state)
	if bool(summary["ship_affordable"]):
		badges["ship_upgrade"] = "!"
	if bool(summary["affordable_shop"]):
		badges["shop"] = "!"
	if bool(summary["can_craft"]):
		badges["craft"] = "!"
	if state.farm_runs == 0:
		badges["farm"] = "!"
	return badges


static func tutorial_steps(stage: String, lab_visible: bool) -> Array:
	if stage == "dashboard":
		return [
			{"id": "dash_goal", "screen": "dashboard", "title_key": "UX_TUT_DASH_GOAL_TITLE", "text_key": "UX_TUT_DASH_GOAL_TEXT", "rect": "hangar", "icon": "rocket"},
			{"id": "dash_objectives", "screen": "dashboard", "title_key": "UX_TUT_DASH_OBJ_TITLE", "text_key": "UX_TUT_DASH_OBJ_TEXT", "rect": "objectives", "icon": "star"},
			{"id": "dash_progress", "screen": "dashboard", "title_key": "UX_TUT_DASH_PROG_TITLE", "text_key": "UX_TUT_DASH_PROG_TEXT", "rect": "progress", "icon": "map"},
			{"id": "dash_ready", "screen": "dashboard", "title_key": "UX_TUT_DASH_READY_TITLE", "text_key": "UX_TUT_DASH_READY_TEXT", "rect": "", "icon": "rocket", "final_key": "UX_TUT_OPEN_HANGAR"},
		]
	if stage == "hangar":
		var steps: Array = [
			{"id": "hangar_module", "screen": "hangar", "title_key": "UX_TUT_HANGAR_MODULE_TITLE", "text_key": "UX_TUT_HANGAR_MODULE_TEXT", "rect": "grid", "icon": "crew"},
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
		"continue", "trophies", "settings", "records", "lang", "info",
		"hangar", "map", "shop", "craft", "farm", "launch", "progress",
		"objectives", "tutorial", "menu", "ship_upgrade", "ship_level",
		"containers", "sell", "dash_goal", "back",
	]
