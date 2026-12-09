class_name ProgressRules
extends RefCounted
## Règles de progression et d'économie reprises de l'APK.
##
## Sources :
## - LevelSelector.as : disponibilité = !terminé && maxCompleted >= niveau - 1 ;
## - AwardRecord.as / LevelCongrats.as : deux améliorations proposées, une seule
##   choisie après la victoire ;
## - ShopItem.as : prix du module, achat avec les cristaux, pas d'achat premium
##   sans IAP ;
## - Acceptor.as : revente à floor(prix / 2 + 0,6) ;
## - Hangar.as / Resource.as : port, ingénieurs, conteneurs et cristaux R/G/B.
##
## Le catalogue Godot contient les niveaux 1 à 20 des armes 10/15/30, plafond
## d'AwardRecord.as, et les niveaux 1 à 10 des autres types. Les statistiques
## des niveaux 11 à 20 sont calculées avec le même modèle de croissance AS3
## (variante B) ; ce sont des valeurs calculées, pas observées.

const FINAL_LEVEL := 127
const MAX_PORT_SIZE := 45
const CATALOG_MAX_LEVEL := 20
const GRABBER_MAX_LEVEL := 10
const SELL_COEFFICIENT := 0.5

## Équilibrage de progression (écarts volontaires, pas des valeurs de l'APK) :
## grappin proposé dès la première victoire, jusqu'au niveau 10 du catalogue,
## une victoire sur deux ; récompense de victoire environ ×1,6.
const GRABBER_TYPE := 25
const GRABBER_FORTUNE := 0.5
const GRABBER_EVERY := 2
const REWARD_BASE := 16
const REWARD_SPREAD := 8
## Arme alien (ALIENGUN). Elle est possédée dès le profil de départ mais ne
## compte PAS comme débloquée : ni une caisse qui la donnerait, ni la
## proposition de fin de niveau ne doivent la traiter comme acquise.
const ALIENGUN_TYPE := 35

## AwardRecord.as, dans l'ordre exact du tableau `all`, avec un équilibrage
## volontaire du grappin : le catalogue contient ses niveaux 1 à 10 et, à la
## première victoire d'un niveau sur deux, `auto_unlock_grabber` débloque le
## niveau suivant sans consommer une des deux propositions aléatoires.
const AWARDS := [
	{"type": 5, "maxLevel": 10, "minLimit": 0, "fortune": 0.5},
	{"type": GRABBER_TYPE, "maxLevel": GRABBER_MAX_LEVEL, "minLimit": 0,
		"fortune": GRABBER_FORTUNE},
	{"type": 15, "maxLevel": 20, "minLimit": -2, "fortune": 1.0},
	{"type": 10, "maxLevel": 20, "minLimit": -2, "fortune": 1.0},
	{"type": 30, "maxLevel": 20, "minLimit": -2, "fortune": 1.0},
	{"type": 20, "maxLevel": 10, "minLimit": -2, "fortune": 1.0},
	{"type": 40, "maxLevel": 10, "minLimit": 40, "fortune": 0.3},
	{"type": 55, "maxLevel": 2, "minLimit": 9, "fortune": 0.1},
	{"type": 57, "maxLevel": 3, "minLimit": 7, "fortune": 0.1},
	{"type": 56, "maxLevel": 1, "minLimit": 11, "fortune": 0.1},
]


static func starting_unlocked() -> Array:
	## Hangar.initModules() puis unlockPremiumModules(). Les modules premium
	## figurent dans la liste mais restent liés à un achat IAP.
	return [
		[5, 1], [10, 1], [15, 1], [25, 1],
		[1, 5], [2, 5], [3, 5], [36, 1], [36, 3], [36, 5], [36, 10],
	]


static func is_level_available(state, level_x: int, level_y: int = 0) -> bool:
	if state == null or level_x < 0 or level_x > FINAL_LEVEL:
		return false
	if state.is_level_completed(level_x, level_y):
		return false
	return state.max_completed_level >= level_x - 1


static func sell_price(price: int) -> int:
	if price <= 0:
		return 0
	return int(floor(float(price) / 2.0 + 0.6))


static func is_premium_type(type_id: int) -> bool:
	## Module.as : PLASMA et les cabines payantes.
	return type_id == 36 or type_id == 1 or type_id == 2 or type_id == 3


static func module_name(type_id: int, level: int) -> String:
	var data := DataStore.get_module(type_id)
	var key := str(data.get("nameKey", str(type_id)))
	var title := DataStore.get_text(key, "default")
	if title.is_empty():
		title = key
	if level > 0:
		title += " " + DataStore.get_text("LEVEL_D", "default").replace("%", str(level))
	return title


static func level_reward(seed_value: int, level_x: int) -> int:
	# Galaxy.genarateAward : 10 + Random.g() % 7 + niveau / 2 + niveau / 10.
	# Équilibrage volontaire : environ 1,6× l'original, pour que le joueur
	# puisse acheter les améliorations débloquées sans attendre plusieurs
	# victoires (16 + g%8 + niveau + niveau/10).
	var rng := AS3Random.new(seed_value)
	return REWARD_BASE + rng.g() % REWARD_SPREAD + level_x + int(level_x / 10.0)


static func max_unlocked(state, type_id: int) -> int:
	if state == null:
		return 0
	var result := 0
	for pair in state.unlocked_modules:
		if typeof(pair) != TYPE_ARRAY or pair.size() < 2:
			continue
		if int(pair[0]) == type_id:
			result = maxi(result, int(pair[1]))
	return result


static func max_owned(state, type_id: int) -> int:
	## Niveau le plus élevé POSSÉDÉ (stock ou vaisseau) pour un type, sans
	## regarder les déblocages. Un module obtenu par une caisse est possédé :
	## sans ce calcul, la proposition de fin de niveau reproposait le même
	## niveau (« déjà débloqué » pour le joueur, inconnu du tableau des
	## déblocages). Les armes aliens sont exclues : elles suivent leur propre
	## règle et ne doivent jamais être considérées comme acquises.
	if state == null or type_id == ALIENGUN_TYPE:
		return 0
	var result := 0
	for module in state.modules.values():
		if module != null and module.type_id == type_id:
			result = maxi(result, module.level)
	return result


static func effective_level(state, type_id: int) -> int:
	## Niveau connu du joueur pour un type : le plus haut entre le déblocage et
	## la possession. C'est ce niveau que la proposition de fin de niveau doit
	## dépasser.
	return maxi(max_unlocked(state, type_id), max_owned(state, type_id))


static func is_unlocked(state, type_id: int, level: int) -> bool:
	if state == null:
		return false
	for pair in state.unlocked_modules:
		if typeof(pair) == TYPE_ARRAY and pair.size() >= 2 \
				and int(pair[0]) == type_id and int(pair[1]) == level:
			return true
	return false


static func unlock_module(state, type_id: int, level: int) -> bool:
	## Réplique Hangar.unlockModule sans la branche IAP : si un niveau plus
	## ancien laisse un trou, il est remplacé par le nouveau ; sinon la paire
	## est ajoutée (les niveaux PLASMA restent indépendants).
	if state == null or level < 1:
		return false
	if is_unlocked(state, type_id, level):
		return false
	var replaced := false
	if type_id != 36:
		for index in range(state.unlocked_modules.size()):
			var pair: Array = state.unlocked_modules[index]
			if int(pair[0]) == type_id and int(pair[1]) < level - 1:
				pair[1] = level
				state.unlocked_modules[index] = pair
				replaced = true
	if not replaced:
		state.unlocked_modules.append([type_id, level])
	state.unlocked_modules.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) == int(b[0]):
			return int(a[1]) < int(b[1])
		return int(a[0]) < int(b[0]))
	return true


static func award_candidates(state, level_number: int) -> Array:
	## Reproduit AwardRecord.getRandomTypeAndLevel en conservant les tirages
	## `Random.rnd()` de `getCurentLevel()` et le tri numérique croissant de
	## `currentFortuneNum`.
	var rng: AS3Random = state.award_rng if state != null else AS3Random.new(0)
	var candidates: Array = []
	for award in AWARDS:
		var type_id := int(award["type"])
		var max_level := int(award["maxLevel"])
		if is_premium_type(type_id):
			continue
		if level_number < int(award["minLimit"]):
			continue
		var current := max_unlocked(state, type_id)
		if current >= mini(max_level, CATALOG_MAX_LEVEL):
			continue
		# Un niveau déjà possédé (caisse, sauvegarde, profil de départ) est
		# « déjà débloqué » pour le joueur : proposer le niveau suivant, jamais
		# celui qu'il a déjà en main.
		var owned := max_owned(state, type_id)
		var known := maxi(current, owned)
		if known >= mini(max_level, CATALOG_MAX_LEVEL):
			continue
		var fortune := float(award["fortune"])
		var value := float(maxi(1, known)) / float(mini(10, max_level))
		value += rng.rnd() * 0.0001
		value /= fortune
		candidates.append({
			"type": type_id,
			"level": known + 1,
			"fortune": value,
			"maxLevel": max_level,
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["fortune"]) < float(b["fortune"]))
	return candidates


static func roll_award(state, level_number: int, exclude_type: int = -1) -> Dictionary:
	## Tirage original : index = round((g % n / n)^2 * n), puis retrait.
	## L'original peut produire un index hors tableau après arrondi ; on borne
	## l'index au dernier élément au lieu de fabriquer un troisième recours.
	var rng: AS3Random = state.award_rng
	# AwardRecord construit et trie la liste une seule fois ; la boucle
	# d'exclusion retire seulement l'élément déjà tiré.
	var candidates := award_candidates(state, level_number)
	while not candidates.is_empty():
		var count := candidates.size()
		var value := float(rng.g() % count) / float(count)
		value *= value
		var index := clampi(int(round(value * count)), 0, count - 1)
		var award: Dictionary = candidates[index]
		candidates.remove_at(index)
		if int(award["type"]) != exclude_type:
			award.erase("fortune")
			return award
	return {}


static func award_choices(state, level_number: int, seed_value: int,
		count: int = 2) -> Array:
	## LevelCongrats.showRewardModules : Random.seed(Galaxy.SEED), puis deux
	## tirages, le second excluant le type du premier.
	if state == null:
		return []
	state.award_rng = AS3Random.new(seed_value)
	var result: Array = []
	var excluded := -1
	for _index in range(count):
		var award := roll_award(state, level_number, excluded)
		if award.is_empty():
			break
		result.append(award)
		excluded = int(award["type"])
	return result


static func auto_unlock_grabber(state, first_clear: bool = true) -> int:
	## Équilibrage : à la première victoire d'un niveau sur deux, le prochain
	## niveau du grappin est débloqué (il reste à acheter). Le déblocage ne
	## prend aucune des deux propositions aléatoires, donc les autres types
	## gardent leur rythme d'origine. Rejouer un niveau déjà terminé ne
	## redébloque rien.
	if state == null or not first_clear:
		return 0
	if state.completed_levels.size() % GRABBER_EVERY == 0:
		return 0
	var current := max_unlocked(state, GRABBER_TYPE)
	if current >= GRABBER_MAX_LEVEL:
		return 0
	var level := current + 1
	return level if unlock_module(state, GRABBER_TYPE, level) else 0


static func map_label(level_x: int, y: int) -> String:
	return "%d:%d" % [level_x + 143, y + 157]


static func snapshot(state) -> Dictionary:
	if state == null:
		return {}
	return {
		"crystals": state.crystals,
		"crystalsR": state.crystals_r,
		"crystalsG": state.crystals_g,
		"crystalsB": state.crystals_b,
		"engineers": state.engineers,
		"portSize": state.port_size,
		"currentLevel": [state.current_level.x, state.current_level.y],
		"completedLevel": [state.completed_level.x, state.completed_level.y],
		"maxCompleted": state.max_completed_level,
		"completedCount": state.completed_levels.size(),
		"unlocked": state.unlocked_modules.duplicate(true),
		"containers": state.containers.duplicate(),
		"tries": state.tries,
		"score": state.score,
	}
