extends RefCounted
## Analyse d'une configuration de vaisseau et synergies de placement.
##
## Une seule source pour le hangar (aperçu avant/après) et le combat
## (`ShipController.recalc_stats`) : les bonus affichés sont exactement ceux
## appliqués aux modules en jeu. Les entrées sont des dictionnaires simples
## `{id, type_id, level, cell, stats}` pour accepter aussi bien un `ShipModule`
## sauvegardé qu'un module runtime ou un aperçu de déplacement.
##
## Modèle de DPS aligné sur le combat réel (`WeaponSystem`, `GameShipModule`) :
## - recharge entre salves plafonnée au minimum historique de 10 images ;
## - balles d'une même salve espacées de 10 images (VOLLEY_DELAY) ;
## - dégâts de synergie arrondis à l'entier comme sur le module runtime ;
## - remise Feu concentré appliquée après le plancher de 10 images ;
## - bonus de cadence CABIN_1 (improve_firerate : -25 % par cabine) ;
## - Laser chargé : faisceau de 18 à 102 images (niveaux 6 à 20), ticks de
##   6 images et recharge après le faisceau.
##
## Synergies (orthogonales, une case = 50 px) :
## - Feu concentré : deux armes du même type adjacentes, +10 % dégâts et
##   -10 % délai pour chacune ;
## - Liaison réacteur : une arme adjacente à un réservoir, +15 % de portée ;
## - Bouclier en réseau : deux modules de bouclier adjacents, +15 % PV de
##   bouclier (les deux modules).
## Les configurations de démonstration et de départ ne déclenchent aucune
## synergie : les valeurs historiques restent inchangées.

const SHOOTER_TYPES := [10, 15, 30, 35, 36, 50, 60, 61, 62]
const SHIELD_TYPES := [20, 40]
const FUEL_TYPES := [5]
const CHARGED_LASER_MIN_LEVEL := 6
const CHARGED_LASER_CHARGE_FRAMES := 36
const CHARGED_LASER_BEAM_BASE_FRAMES := 18
const CHARGED_LASER_BEAM_STEP_FRAMES := 6
const CHARGED_LASER_MAX_STEP := 14
const CHARGED_LASER_TICK_FRAMES := 6
const VOLLEY_DELAY_FRAMES := 10.0
const MIN_COOLDOWN_FRAMES := 10.0
const ENGINE_BURN_PER_SECOND := (0.005 + 0.0015) * 60.0
const NEIGHBORS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]

const SYNERGIES := [
	{"id": "focused_fire", "nameKey": "UI_SYNERGY_FOCUSED_FIRE", "descKey": "UI_SYNERGY_FOCUSED_FIRE_DESC"},
	{"id": "reactor_link", "nameKey": "UI_SYNERGY_REACTOR_LINK", "descKey": "UI_SYNERGY_REACTOR_LINK_DESC"},
	{"id": "shield_net", "nameKey": "UI_SYNERGY_SHIELD_NET", "descKey": "UI_SYNERGY_SHIELD_NET_DESC"},
]


static func _type_of(entry: Dictionary) -> int:
	return int(entry.get("type_id", entry.get("type", -1)))


static func _cell_of(entry: Dictionary) -> Vector2i:
	var raw: Variant = entry.get("cell", Vector2i(-1, -1))
	if raw is Vector2i:
		return raw
	if typeof(raw) == TYPE_ARRAY and (raw as Array).size() >= 2:
		return Vector2i(int(raw[0]), int(raw[1]))
	return Vector2i(-1, -1)


static func _is_alive(entry: Dictionary) -> bool:
	return bool(entry.get("alive", true))


static func synergy_meta(synergy_id: String) -> Dictionary:
	for entry in SYNERGIES:
		if str(entry["id"]) == synergy_id:
			return entry
	return {}


static func synergy_name(synergy_id: String) -> String:
	var meta := synergy_meta(synergy_id)
	if meta.is_empty():
		return synergy_id
	return DataStore.get_text(str(meta["nameKey"]), "default")


static func synergy_bonuses(entries: Array) -> Dictionary:
	## Retourne les multiplicateurs par module et la liste des synergies
	## actives : `{"byId": {id: {damage, delay, range, hp}}, "active": [...]}`.
	var by_id: Dictionary = {}
	var active: Dictionary = {}
	var by_cell: Dictionary = {}
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		if not _is_alive(entry):
			continue
		var id := str(entry.get("id", ""))
		if id.is_empty():
			continue
		_by_id_default(by_id, id)
		var cell := _cell_of(entry)
		if cell.x >= 0 and cell.y >= 0:
			by_cell[cell] = entry
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = value
		if not _is_alive(entry):
			continue
		var id := str(entry.get("id", ""))
		if id.is_empty():
			continue
		var type_id := _type_of(entry)
		var cell := _cell_of(entry)
		if cell.x < 0 or cell.y < 0:
			continue
		if type_id in SHOOTER_TYPES:
			var same_partner := false
			var fuel_partner := false
			for offset in NEIGHBORS:
				var neighbor: Variant = by_cell.get(cell + offset, null)
				if typeof(neighbor) != TYPE_DICTIONARY:
					continue
				var other: Dictionary = neighbor
				var other_type := _type_of(other)
				if other_type == type_id:
					same_partner = true
					_collect_synergy(active, "focused_fire", id)
					_collect_synergy(active, "focused_fire", str(other.get("id", "")))
				if other_type in FUEL_TYPES:
					fuel_partner = true
					_collect_synergy(active, "reactor_link", id)
					_collect_synergy(active, "reactor_link", str(other.get("id", "")))
			if same_partner:
				by_id[id]["damage"] = float(by_id[id]["damage"]) * 1.10
				by_id[id]["delay"] = float(by_id[id]["delay"]) * 0.90
			if fuel_partner:
				by_id[id]["range"] = float(by_id[id]["range"]) * 1.15
		elif type_id in SHIELD_TYPES:
			var shield_partner := false
			for offset in NEIGHBORS:
				var neighbor: Variant = by_cell.get(cell + offset, null)
				if typeof(neighbor) != TYPE_DICTIONARY:
					continue
				var other: Dictionary = neighbor
				if _type_of(other) in SHIELD_TYPES:
					shield_partner = true
					_collect_synergy(active, "shield_net", id)
					_collect_synergy(active, "shield_net", str(other.get("id", "")))
			if shield_partner:
				by_id[id]["hp"] = float(by_id[id]["hp"]) * 1.15
	return {"byId": by_id, "active": _active_list(active)}


static func _by_id_default(by_id: Dictionary, id: String) -> void:
	if id.is_empty() or by_id.has(id):
		return
	by_id[id] = {"damage": 1.0, "delay": 1.0, "range": 1.0, "hp": 1.0}


static func _collect_synergy(active: Dictionary, synergy_id: String, module_id: String) -> void:
	if module_id.is_empty():
		return
	if not active.has(synergy_id):
		active[synergy_id] = {}
	(active[synergy_id] as Dictionary)[module_id] = true


static func _active_list(active: Dictionary) -> Array:
	var result: Array = []
	for meta in SYNERGIES:
		var synergy_id := str(meta["id"])
		if not active.has(synergy_id):
			continue
		var modules: Array = (active[synergy_id] as Dictionary).keys()
		modules.sort()
		result.append({
			"id": synergy_id,
			"nameKey": str(meta["nameKey"]),
			"descKey": str(meta["descKey"]),
			"modules": modules,
		})
	return result


static func entry_for_module(module: ShipModule) -> Dictionary:
	if module == null:
		return {}
	return {
		"id": module.id,
		"type_id": module.type_id,
		"level": module.level,
		"cell": module.cell,
		"stats": module.stats,
		"alive": true,
	}


static func entries_for_ship(state: ShipState) -> Array:
	var result: Array = []
	if state == null:
		return result
	for module in state.get_ship_modules():
		var entry := entry_for_module(module)
		if not entry.is_empty():
			result.append(entry)
	return result


static func _resolve_stats(entry: Dictionary, catalog: ModuleCatalog) -> Dictionary:
	var raw: Variant = entry.get("stats", null)
	if typeof(raw) == TYPE_DICTIONARY and not (raw as Dictionary).is_empty():
		return raw
	if catalog != null:
		return catalog.stats_for(_type_of(entry), int(entry.get("level", 1)),
			entry.get("crafted", {}))
	return {}


static func _cooldown_frames(base_delay: float, delay_scale: float, firerate: int) -> float:
	## Recharge entre salves telle que `GameShipModule.effective_cooldown_frames`
	## puis `_shoot` l'appliquent : plancher de 10 images, remise de synergie
	## après le plancher, puis bonus de cadence CABIN_1.
	var cooldown := maxf(MIN_COOLDOWN_FRAMES, base_delay)
	if delay_scale < 0.999:
		cooldown = maxf(1.0, floorf(cooldown * delay_scale))
	if firerate > 0:
		cooldown = maxf(1.0, float(int(cooldown - cooldown / 4.0 * float(firerate))))
	return cooldown


static func _volley_interval_frames(delay_scale: float, firerate: int) -> float:
	## Espacement entre deux balles d'une même salve (VOLLEY_DELAY = 10).
	var interval := VOLLEY_DELAY_FRAMES
	if delay_scale < 0.999:
		interval = maxf(1.0, floorf(interval * delay_scale))
	if firerate > 0:
		interval = maxf(1.0, float(int(interval - interval / 4.0 * float(firerate))))
	return interval


static func evaluate(entries: Array, catalog: ModuleCatalog = null) -> Dictionary:
	## Évalue une configuration : DPS soutenu, DPS multi-cibles, salve, PV,
	## bouclier, résistance, vitesse, autonomie de carburant et synergies.
	var normalized: Array = []
	for value in entries:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (value as Dictionary).duplicate(false)
		if not _is_alive(entry):
			continue
		var stats := _resolve_stats(entry, catalog)
		if stats.is_empty():
			continue
		entry["stats"] = stats
		if not entry.has("id") or str(entry.get("id", "")).is_empty():
			entry["id"] = "m%d" % normalized.size()
		normalized.append(entry)
	var bonus_result := synergy_bonuses(normalized)
	var by_id: Dictionary = bonus_result["byId"]
	var result := {
		"modules": 0,
		"weapons": 0,
		"cabins": 0,
		"fuel": 0,
		"capacity": 0,
		"hull": 0,
		"shield": 0,
		"shieldCount": 0,
		"shieldRange": 0.0,
		"shieldReduction": 0,
		"resistance": 0,
		"speed": 1.0,
		"speedPercent": 100,
		"fuelRate": ENGINE_BURN_PER_SECOND,
		"fuelEndurance": 0.0,
		"dps": 0.0,
		"multiDps": 0.0,
		"burst": 0.0,
		"power": 0,
		"range": 0.0,
		"synergies": bonus_result["active"],
		"bonuses": by_id,
	}
	var dps := 0.0
	var multi_dps := 0.0
	var burst := 0.0
	var range_max := 0.0
	var hull := 0.0
	var shield_hp := 0.0
	var fuel_units := 0.0
	var speed_mult := 1.0
	var shield_reduction := 0.0
	var firerate := 0
	for value in normalized:
		if _type_of(value as Dictionary) == 1:
			firerate += 1
	for value in normalized:
		var entry: Dictionary = value
		var type_id := _type_of(entry)
		var id := str(entry.get("id", ""))
		var stats: Dictionary = entry["stats"]
		var bonus: Dictionary = by_id.get(id, {})
		var hp_scale := float(bonus.get("hp", 1.0))
		var hp := int(ceil(float(stats.get("HP", 0)) * hp_scale))
		result["modules"] = int(result["modules"]) + 1
		hull += float(hp)
		if type_id in SHIELD_TYPES:
			shield_hp += float(hp)
			result["shieldCount"] = int(result["shieldCount"]) + 1
			range_max = maxf(range_max, float(stats.get("range", 0.0)) * float(bonus.get("range", 1.0)))
		if type_id == 1:
			pass
		elif type_id == 2:
			shield_reduction += 0.25
		elif type_id == 3:
			speed_mult *= 1.3
		result["cabins"] = int(result["cabins"]) + int(stats.get("control", 0))
		fuel_units += float(stats.get("fuel", 0))
		result["capacity"] = int(result["capacity"]) + int(stats.get("capacity", 0))
		if type_id in SHOOTER_TYPES:
			var base_damage := float(stats.get("damage", 0))
			if base_damage <= 0.0:
				continue
			result["weapons"] = int(result["weapons"]) + 1
			var damage_scale := float(bonus.get("damage", 1.0))
			# GameShipModule.apply_synergies arrondit les dégâts à l'entier.
			var damage_value := maxf(1.0, roundf(base_damage * damage_scale))
			var delay_scale := float(bonus.get("delay", 1.0))
			var base_delay := float(stats.get("delay", 90))
			var range_value := float(stats.get("range", 0.0)) * float(bonus.get("range", 1.0))
			range_max = maxf(range_max, range_value)
			var bullets := maxi(1, int(stats.get("bulletsCount", 1)))
			var pellets := maxi(1, int(stats.get("pellets", 1)))
			var chain := maxi(1, int(stats.get("chain", 1)))
			var cooldown := _cooldown_frames(base_delay, delay_scale, firerate)
			if type_id == 15 and int(entry.get("level", 1)) >= CHARGED_LASER_MIN_LEVEL:
				var level_value := int(entry.get("level", 1))
				var step := clampi(level_value - CHARGED_LASER_MIN_LEVEL, 0, CHARGED_LASER_MAX_STEP)
				var beam_frames := CHARGED_LASER_BEAM_BASE_FRAMES + step * CHARGED_LASER_BEAM_STEP_FRAMES
				var ticks := int(ceil(float(beam_frames) / float(CHARGED_LASER_TICK_FRAMES)))
				var beam_damage := maxf(1.0, roundf(damage_value * 0.5))
				var cycle := (float(CHARGED_LASER_CHARGE_FRAMES) + float(beam_frames) + cooldown) / 60.0
				var beam_dps := (beam_damage * float(ticks)) / maxf(cycle, 0.01)
				dps += beam_dps
				multi_dps += beam_dps
				burst += beam_damage * float(ticks)
				continue
			var interval := _volley_interval_frames(delay_scale, firerate)
			var cycle_frames := cooldown + float(bullets - 1) * interval
			var volley := damage_value * float(bullets * pellets)
			var weapon_dps := volley / maxf(cycle_frames / 60.0, 0.001)
			dps += weapon_dps
			multi_dps += weapon_dps * (float(chain) if type_id == 62 else 1.0)
			burst += volley
	shield_reduction = minf(0.75, shield_reduction)
	result["hull"] = int(round(hull))
	result["shield"] = int(round(shield_hp))
	result["shieldRange"] = range_max if int(result["shieldCount"]) > 0 else 0.0
	result["shieldReduction"] = int(round(shield_reduction * 100.0))
	# Les PV des boucliers sont déjà compris dans `hull` (chaque module
	# ajoute ses PV) : ne pas les additionner une seconde fois.
	result["resistance"] = int(round(hull))
	result["fuel"] = int(round(fuel_units))
	result["speed"] = speed_mult
	result["speedPercent"] = int(round(speed_mult * 100.0))
	result["dps"] = dps
	result["multiDps"] = multi_dps
	result["burst"] = burst
	result["range"] = range_max
	result["fuelEndurance"] = fuel_units / ENGINE_BURN_PER_SECOND if fuel_units > 0.0 else 0.0
	result["power"] = int(round(dps * 10.0 + burst * 2.0))
	return result


static func preview_placement(state: ShipState, module_id: String, cell: Vector2i) -> Array:
	## Construit les entrées du vaisseau après un déplacement ou une
	## installation à `cell`, sans modifier l'état. Un module du stock qui
	## remplace un module installé envoie ce dernier au stock ; deux modules
	## installés échangent leurs cases. Retourne un tableau vide si le
	## placement n'est pas autorisé (`_can_preview` du hangar fait le même
	## contrôle avant d'appeler cette fonction).
	if state == null:
		return []
	var module := state.get_module(module_id)
	if module == null:
		return []
	var occupant := state.find_ship_module_at(cell)
	var entries: Array = []
	var module_placed := false
	for value in state.get_ship_modules():
		var other := value as ShipModule
		if other == null:
			continue
		if other.id == module_id:
			var moved := entry_for_module(module).duplicate(true)
			moved["cell"] = cell
			entries.append(moved)
			module_placed = true
			continue
		if occupant != null and other.id == occupant.id:
			if module.location == "ship":
				var swapped := entry_for_module(other).duplicate(true)
				swapped["cell"] = module.cell
				entries.append(swapped)
			# Sinon le module installé remplacé repart au stock : il quitte le vaisseau.
			continue
		entries.append(entry_for_module(other))
	if not module_placed:
		# Module du stock installé dans une case libre (ou en remplacement).
		var installed := entry_for_module(module).duplicate(true)
		installed["cell"] = cell
		entries.append(installed)
	return entries


static func format_delta(before: Dictionary, after: Dictionary, max_parts: int = 3) -> String:
	## Texte compact de comparaison avant/après pour la ligne basse du hangar.
	## Seules les valeurs qui changent sont affichées, dans l'ordre d'importance,
	## avec au plus `max_parts` segments pour rester lisible sur une ligne.
	var parts: Array = []
	_append_delta_part(parts, before, after, "dps", "UI_HANGAR_STAT_DPS", true, max_parts)
	_append_delta_part(parts, before, after, "resistance", "UI_HANGAR_STAT_RESIST", false, max_parts)
	_append_delta_part(parts, before, after, "shield", "UI_HANGAR_STAT_SHIELD", false, max_parts)
	_append_delta_part(parts, before, after, "power", "UI_HANGAR_STAT_POWER", false, max_parts)
	if parts.size() < max_parts \
			and int(after.get("speedPercent", 100)) != int(before.get("speedPercent", 100)):
		parts.append("%s %d%% → %d%%" % [DataStore.get_text("UI_HANGAR_STAT_SPEED", "default"),
			int(before.get("speedPercent", 100)), int(after.get("speedPercent", 100))])
	if parts.size() < max_parts \
			and int(after.get("fuel", 0)) != int(before.get("fuel", 0)):
		parts.append("%s %d → %d" % [DataStore.get_text("UI_HANGAR_FUEL", "default"),
			int(before.get("fuel", 0)), int(after.get("fuel", 0))])
	return " · ".join(parts)


static func _append_delta_part(parts: Array, before: Dictionary, after: Dictionary,
		key: String, label_key: String, decimals: bool, max_parts: int) -> void:
	if parts.size() >= max_parts:
		return
	var old_value := float(before.get(key, 0.0))
	var new_value := float(after.get(key, 0.0))
	var changed := absf(new_value - old_value) >= (0.05 if decimals else 0.5)
	if not changed:
		return
	var label := DataStore.get_text(label_key, "default")
	if decimals:
		parts.append("%s %.1f → %.1f (%+.1f)" % [label, old_value, new_value,
			new_value - old_value])
	else:
		parts.append("%s %d → %d (%+d)" % [label, int(round(old_value)),
			int(round(new_value)), int(round(new_value - old_value))])


const RECOMMENDATION_RULES := [
	{"id": "no_weapon", "key": "UI_ADVICE_NO_WEAPON"},
	{"id": "low_dps", "key": "UI_ADVICE_LOW_DPS"},
	{"id": "no_shield", "key": "UI_ADVICE_NO_SHIELD"},
	{"id": "low_fuel", "key": "UI_ADVICE_LOW_FUEL"},
	{"id": "synergy", "key": "UI_ADVICE_SYNERGY"},
]


static func recommendations(stats: Dictionary) -> Array:
	## Conseils de construction calculés depuis les statistiques réelles du
	## vaisseau (mêmes règles que le combat). Chaque conseil pointe un manque
	## précis sans imposer un style : le joueur reste libre de l'ignorer.
	var result: Array = []
	if stats.is_empty():
		return result
	var weapons := int(stats.get("weapons", 0))
	if weapons == 0:
		result.append(_recommendation("no_weapon"))
	elif float(stats.get("dps", 0.0)) < 4.0:
		result.append(_recommendation("low_dps"))
	if int(stats.get("shieldCount", 0)) == 0:
		result.append(_recommendation("no_shield"))
	if float(stats.get("fuelEndurance", 0.0)) < 45.0:
		result.append(_recommendation("low_fuel"))
	if weapons > 0 and (stats.get("synergies", []) as Array).is_empty():
		result.append(_recommendation("synergy"))
	return result


static func recommendation(stats: Dictionary) -> Dictionary:
	var all := recommendations(stats)
	return all[0] if not all.is_empty() else {}


static func _recommendation(id: String) -> Dictionary:
	for rule in RECOMMENDATION_RULES:
		if str(rule["id"]) == id:
			return {"id": id, "key": str(rule["key"])}
	return {}


static func active_for_module(stats: Dictionary, module_id: String) -> Array:
	var result: Array = []
	for value in stats.get("synergies", []):
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var synergy: Dictionary = value
		if (synergy.get("modules", []) as Array).has(module_id):
			result.append(synergy)
	return result


static func synergy_bonus_for(stats: Dictionary, module_id: String) -> Dictionary:
	var bonuses: Dictionary = stats.get("bonuses", {})
	return bonuses.get(module_id, {"damage": 1.0, "delay": 1.0, "range": 1.0, "hp": 1.0})


