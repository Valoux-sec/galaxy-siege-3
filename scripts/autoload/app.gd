@tool
extends Node
## Constantes globales et options de ligne de commande.
##
## Le viewport de référence du jeu est 820 x 480 (comme le SWF d'origine).
## Les rendus de contrôle utilisent un SubViewport de cette taille exacte.

const STAGE_SIZE := Vector2i(820, 480)
const SPRITE_DIR := "res://assets/sprites/decompiled"
const VERSION := "0.10.1"
const DEFAULT_LANGUAGE := "default"
## Ancien nom de projet, donc ancien dossier `user://` par défaut de Godot.
## Le renommage « Galaxy Siege: Reborn » ne doit pas rendre les profils
## existants invisibles : ils sont copiés une fois au démarrage.
const LEGACY_USER_DIR_NAME := "Galaxy Siege 3"

## Vrai pendant les suites --verify-* : les écrans ne doivent jamais écrire
## dans le profil réel du joueur (`user://galaxy_siege_ship.json`).
var test_mode := false
## Modes déterministes (tests et rendus) : la langue reste l'anglais par
## défaut, sans dépendre de la locale système ni du fichier de langue.
var fixed_language := false
var verify_mode := false
## Racine des rapports des suites --verify-* (dossier ignoré par Git).
## `GS3_REPORT_DIR` ou `--report-dir=` la remplacent.
var report_dir := "build/reports"
var viewer := false
var render_all := false
var render_output := "docs/renders/godot"
var capture_ui := ""
var capture_language := ""
var capture_delay := 0.34
var startup_scene := ""
var generator_lab := false
var module_lab := false
var render_modules := false
var verify_modules := false
var verify_map_nav := false
var verify_crystal_return := false
var verify_reward_recovery := false
var verify_user_path := false
var module_output := "docs/renders/modules"
var render_generators := false
var generator_output := "docs/renders/generators"
var verify_generators := false
var audit_levels := false
var balance_sim := false
var hangar := false
var hangar_demo := false
var verify_ship := false
var verify_hangar_ui := false
var render_hangar := false
## Rendu de tous les ecrans interactifs, avec comparaison pixel aux references
## quand --verify-screens-compare est aussi passe.
var render_screens := false
var hangar_output := "docs/renders/hangar"
var game := false
var game_demo := false
var game_level := 0
var verify_game := false
var farm := false
var farm_run := false
var verify_farm := false
## Banc de performance de la Faille (voir docs/TECHNICAL.md §4.3).
var bench_farm := false
var bench_farm_selftest := false
var bench_enemies := "37,42"
var bench_seconds := 5.0
var bench_burst_seconds := 4.0
var bench_boss_seconds := 4.0
var bench_warmup := 2.0
var bench_seed := 12345
var bench_size := Vector2i(1920, 1200)
var bench_output := ""
var render_game := false
var render_game_worker := false
var game_output := "docs/renders/game"
## Comparaison pixel des captures à `docs/renders/game/baseline` : 0,2 % de
## pixels différents par défaut, seuil réglable et désactivable en CLI.
var game_compare := true
var game_compare_threshold := 0.002
var verify_enemies := false
var render_enemies := false
var enemy_output := "docs/renders/enemies"
var map := false
var shop := false
var craft := false
var verify_progress := false
var render_progress := false
var settings := false
var verify_audio := false
var progress_output := "docs/renders/progress"
var language_select := false
var loading := false
var main_menu := false
var trophies := false
var winroom := false
var details := false
var records := false
var verify_screens := false
var verify_ui_geometry := false
## Premier drapeau de développement refusé hors build debug (vide sinon).
var development_flag_refused := ""


func _ready() -> void:
	_parse_args(OS.get_cmdline_user_args())
	if not development_flag_refused.is_empty():
		get_tree().quit(1)
		return
	if not test_mode:
		_migrate_legacy_user_data()
	_apply_saved_fps_cap()
	print("[App] Galaxy Siege: Reborn — Godot %s" % Engine.get_version_info()["string"])
	if verify_mode:
		print("[App] mode vérification des données")
	if render_all:
		print("[App] mode rendu de référence -> %s" % render_output)
	if bench_farm:
		print("[App] banc de performance de la Faille")


func _migrate_legacy_user_data() -> void:
	## `user://` dépend du nom du projet. Au premier lancement de Reborn, les
	## fichiers de l'ancien dossier sont copiés s'ils manquent dans le nouveau.
	## Aucun fichier existant n'est écrasé et l'ancien dossier reste intact.
	var target_dir := OS.get_user_data_dir()
	var legacy_dir := target_dir.get_base_dir().path_join(LEGACY_USER_DIR_NAME)
	var summary := migrate_legacy_user_data(legacy_dir, target_dir)
	if int(summary.get("copied", 0)) > 0:
		print("[App] %d fichier(s) de sauvegarde copié(s) depuis l'ancien dossier utilisateur."
			% int(summary.get("copied", 0)))


func migrate_legacy_user_data(legacy_dir: String, target_dir: String) -> Dictionary:
	## Copie les fichiers racine absents du dossier cible. Ne supprime ni ne
	## remplace rien ; un second appel ne copie donc plus aucun fichier.
	var result := {"copied": 0, "skipped": 0, "failed": 0}
	if legacy_dir.strip_edges().is_empty() or target_dir.strip_edges().is_empty():
		return result
	if legacy_dir.begins_with("user://") or legacy_dir.begins_with("res://"):
		legacy_dir = ProjectSettings.globalize_path(legacy_dir)
	if target_dir.begins_with("user://") or target_dir.begins_with("res://"):
		target_dir = ProjectSettings.globalize_path(target_dir)
	if legacy_dir.simplify_path() == target_dir.simplify_path():
		return result
	if not DirAccess.dir_exists_absolute(legacy_dir):
		return result
	if DirAccess.make_dir_recursive_absolute(target_dir) != OK:
		result["failed"] = 1
		return result
	var legacy := DirAccess.open(legacy_dir)
	if legacy == null:
		result["failed"] = 1
		return result
	legacy.list_dir_begin()
	var entry := legacy.get_next()
	while not entry.is_empty():
		if not legacy.current_is_dir() and not entry.begins_with("."):
			var source := legacy_dir.path_join(entry)
			var destination := target_dir.path_join(entry)
			if FileAccess.file_exists(destination):
				result["skipped"] = int(result["skipped"]) + 1
			elif DirAccess.copy_absolute(source, destination) == OK:
				result["copied"] = int(result["copied"]) + 1
			else:
				result["failed"] = int(result["failed"]) + 1
		entry = legacy.get_next()
	legacy.list_dir_end()
	return result


func _apply_saved_fps_cap() -> void:
	## La limite 30/60 FPS est une préférence globale : elle s'applique dès le
	## démarrage (menu, carte, hangar, tutoriel) et pas seulement en partie.
	## Les tests, rendus et captures gardent la cadence d'origine.
	if test_mode or fixed_language:
		return
	var path := "user://galaxy_siege_ship.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = parse_saved_json(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var accessibility: Variant = (parsed as Dictionary).get("accessibility", {})
	if typeof(accessibility) != TYPE_DICTIONARY:
		return
	Engine.max_fps = 30 if saved_number(accessibility.get("fpsCap"), 60) == 30 else 60


static func is_development_flag(arg: String) -> bool:
	## Drapeaux de test, rendu, capture, audit, laboratoires et bancs : réservés
	## aux builds de développement (les scripts associés sont exclus en release).
	if arg.begins_with("--verify-") or arg.begins_with("--render-") \
			or arg.begins_with("--capture-") or arg.begins_with("--bench-"):
		return true
	if arg.begins_with("--report-dir=") \
			or arg.begins_with("--game-compare-threshold="):
		return true
	return arg in ["--audit-levels", "--balance-sim", "--generator-lab",
		"--module-lab", "--fill-width", "--no-game-compare",
		"--hangar-demo", "--game-demo"]


static func development_flag_message(arg: String, debug_build: bool) -> String:
	if debug_build or not is_development_flag(arg):
		return ""
	return "[App] option de développement refusée dans cette version release : %s" % arg


func _parse_args(args: PackedStringArray) -> void:
	_parse_args_for_build(args, OS.is_debug_build())


func _parse_args_for_build(args: PackedStringArray, debug_build: bool) -> void:
	development_flag_refused = ""
	for arg in args:
		var refusal := development_flag_message(arg, debug_build)
		if not refusal.is_empty():
			development_flag_refused = arg
			printerr(refusal)
			return
	var env_report_dir := OS.get_environment("GS3_REPORT_DIR").strip_edges()
	if not env_report_dir.is_empty():
		report_dir = env_report_dir
	for arg in args:
		if arg.begins_with("--report-dir="):
			var report_value := arg.substr("--report-dir=".length()).strip_edges()
			if not report_value.is_empty():
				report_dir = report_value
		elif arg == "--fill-width":
			## Aperçu et captures sur bureau : simule le cadrage mobile.
			StageLayout.force_fill_width = true
		elif arg == "--verify-data":
			verify_mode = true
		elif arg == "--viewer":
			viewer = true
		elif arg.begins_with("--render-all"):
			render_all = true
			var parts := arg.split("=", true, 1)
			if parts.size() == 2 and not parts[1].is_empty():
				render_output = parts[1]
		elif arg.begins_with("--scene="):
			startup_scene = arg.substr("--scene=".length())
		elif arg.begins_with("--capture-ui="):
			capture_ui = arg.substr("--capture-ui=".length())
		elif arg.begins_with("--capture-language="):
			capture_language = arg.trim_prefix("--capture-language=")
		elif arg.begins_with("--capture-delay="):
			capture_delay = maxf(0.34, arg.substr("--capture-delay=".length()).to_float())
		elif arg == "--generator-lab":
			generator_lab = true
		elif arg == "--module-lab":
			module_lab = true
		elif arg.begins_with("--render-modules"):
			render_modules = true
			var module_parts := arg.split("=", true, 1)
			if module_parts.size() == 2 and not module_parts[1].is_empty():
				module_output = module_parts[1]
		elif arg == "--verify-generators":
			verify_generators = true
		elif arg == "--audit-levels":
			audit_levels = true
		elif arg == "--balance-sim":
			balance_sim = true
		elif arg.begins_with("--render-generators"):
			render_generators = true
			var parts := arg.split("=", true, 1)
			if parts.size() == 2 and not parts[1].is_empty():
				generator_output = parts[1]
		elif arg == "--hangar":
			hangar = true
		elif arg == "--hangar-demo":
			hangar = true
			hangar_demo = true
		elif arg == "--verify-ship":
			verify_ship = true
		elif arg == "--verify-hangar-ui":
			verify_hangar_ui = true
		elif arg.begins_with("--render-hangar"):
			render_hangar = true
			var hangar_parts := arg.split("=", true, 1)
			if hangar_parts.size() == 2 and not hangar_parts[1].is_empty():
				hangar_output = hangar_parts[1]
		elif arg.begins_with("--render-screens"):
			render_screens = true
		elif arg == "--game":
			game = true
		elif arg == "--game-demo":
			game = true
			game_demo = true
		elif arg.begins_with("--game-level="):
			game = true
			game_level = clampi(int(arg.substr("--game-level=".length())), 0, 127)
		elif arg == "--verify-game":
			verify_game = true
		elif arg == "--farm":
			farm = true
		elif arg == "--farm-run":
			farm_run = true
		elif arg == "--verify-farm":
			verify_farm = true
		elif arg == "--bench-farm":
			bench_farm = true
		elif arg == "--bench-farm-selftest":
			bench_farm = true
			bench_farm_selftest = true
		elif arg.begins_with("--bench-enemies="):
			bench_enemies = arg.substr("--bench-enemies=".length())
		elif arg.begins_with("--bench-seconds="):
			bench_seconds = clampf(arg.substr("--bench-seconds=".length()).to_float(), 1.0, 30.0)
		elif arg.begins_with("--bench-burst-seconds="):
			bench_burst_seconds = clampf(
				arg.substr("--bench-burst-seconds=".length()).to_float(), 1.0, 30.0)
		elif arg.begins_with("--bench-boss-seconds="):
			bench_boss_seconds = clampf(
				arg.substr("--bench-boss-seconds=".length()).to_float(), 1.0, 30.0)
		elif arg.begins_with("--bench-warmup="):
			bench_warmup = clampf(arg.substr("--bench-warmup=".length()).to_float(), 0.5, 10.0)
		elif arg.begins_with("--bench-seed="):
			bench_seed = int(arg.substr("--bench-seed=".length()))
		elif arg.begins_with("--bench-size="):
			var size_text := arg.substr("--bench-size=".length())
			var separator := size_text.find("x")
			if separator > 0:
				var width_value := int(size_text.substr(0, separator))
				var height_value := int(size_text.substr(separator + 1))
				if width_value >= 320 and height_value >= 240 \
						and width_value <= 7680 and height_value <= 4320:
					bench_size = Vector2i(width_value, height_value)
		elif arg.begins_with("--bench-output="):
			bench_output = arg.substr("--bench-output=".length())
		elif arg == "--no-game-compare":
			game_compare = false
		elif arg.begins_with("--game-compare-threshold="):
			game_compare_threshold = clampf(
				arg.substr("--game-compare-threshold=".length()).to_float(), 0.0, 1.0)
		elif arg.begins_with("--render-game-worker="):
			## Interne au lanceur `--render-game` : le parent seul lit le journal
			## et décide du code de sortie. Ne pas lancer ce drapeau à la main.
			render_game = true
			render_game_worker = true
			game_output = arg.substr("--render-game-worker=".length())
		elif arg.begins_with("--render-game"):
			render_game = true
			var game_parts := arg.split("=", true, 1)
			if game_parts.size() == 2 and not game_parts[1].is_empty():
				game_output = game_parts[1]
		elif arg == "--map":
			map = true
		elif arg == "--shop":
			shop = true
		elif arg == "--craft":
			craft = true
		elif arg == "--verify-progress":
			verify_progress = true
		elif arg == "--settings":
			settings = true
		elif arg == "--language-select":
			language_select = true
		elif arg == "--loading":
			loading = true
		elif arg == "--main-menu":
			main_menu = true
		elif arg == "--trophies":
			trophies = true
		elif arg == "--winroom":
			winroom = true
		elif arg == "--details":
			details = true
		elif arg == "--records":
			records = true
		elif arg == "--verify-screens":
			verify_screens = true
		elif arg == "--verify-ui-geometry":
			verify_ui_geometry = true
		elif arg == "--verify-modules":
			verify_modules = true
		elif arg == "--verify-map-nav":
			verify_map_nav = true
		elif arg == "--verify-crystal-return":
			verify_crystal_return = true
		elif arg == "--verify-reward-recovery":
			verify_reward_recovery = true
		elif arg == "--verify-user-path":
			verify_user_path = true
		elif arg == "--verify-audio":
			verify_audio = true
		elif arg.begins_with("--render-progress"):
			render_progress = true
			var progress_parts := arg.split("=", true, 1)
			if progress_parts.size() == 2 and not progress_parts[1].is_empty():
				progress_output = progress_parts[1]
		elif arg == "--verify-enemies":
			verify_enemies = true
		elif arg.begins_with("--render-enemies"):
			render_enemies = true
			var enemy_parts := arg.split("=", true, 1)
			if enemy_parts.size() == 2 and not enemy_parts[1].is_empty():
				enemy_output = enemy_parts[1]

	# Le mode test coupe l'audio et protege la sauvegarde du joueur
	# (`user://galaxy_siege_ship.json`) : il ne doit s'activer que pour un
	# drapeau de vérification RÉELLEMENT demandé. Avant, n'importe quel
	# `--verify-*` l'activait, faute de frappe comprise : le jeu démarrait
	# alors sans son et sans toucher à la sauvegarde, sans le moindre message.
	test_mode = (verify_mode or verify_generators or verify_ship
		or verify_hangar_ui or verify_map_nav or verify_crystal_return
		or verify_reward_recovery or verify_user_path or verify_game or verify_enemies
		or verify_progress or verify_audio or verify_screens or verify_farm
		or verify_modules or verify_ui_geometry or audit_levels or balance_sim or bench_farm
		or render_all or render_hangar or render_screens or render_game
		or render_modules or render_generators or render_enemies or render_progress
		or not capture_ui.is_empty())
	fixed_language = test_mode or generator_lab or module_lab or hangar_demo or game_demo


func absolute_path(path: String) -> String:
	## Convertit un chemin projet (res://, relatif) en chemin disque.
	## Ne pas utiliser pour charger les assets d'un export : le contenu d'un
	## PCK n'existe pas sur le disque. Utiliser `load_texture` pour cela.
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	if path.is_absolute_path():
		return path
	return ProjectSettings.globalize_path("res://" + path)


func report_path(relative: String) -> String:
	## Chemin disque d'un rapport de suite sous `report_dir`.
	var base := report_dir.strip_edges()
	if base.is_absolute_path():
		return base.path_join(relative)
	return absolute_path(base.path_join(relative))


static func saved_number(value: Variant, fallback: float = 0.0) -> float:
	# JSON peut contenir un tableau ou null dans une préférence numérique.
	if value is String and value.is_valid_float():
		value = value.to_float()
	if (value is int or value is float) and is_finite(float(value)):
		return float(value)
	return fallback


static func saved_flag(value: Variant, fallback: bool = false) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	return fallback


func parse_saved_json(text: String) -> Variant:
	# La corruption d'une copie est récupérable. JSON.parse_string logue une
	# erreur moteur même quand la lecture du secours réussit ensuite.
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null


func read_preferences(path: String) -> Variant:
	if path.is_empty():
		return null
	# Le remplacement atomique peut avoir été interrompu entre deux renommages.
	# La cible publiée prime. La logique du profil reste dans ShipState.
	for suffix in ["", ".tmp", ".bak"]:
		var candidate := path + str(suffix)
		if not FileAccess.file_exists(candidate):
			continue
		var value: Variant = parse_saved_json(FileAccess.get_file_as_string(candidate))
		if value is Dictionary:
			return value
	return null


func write_text_atomic(path: String, text: String) -> bool:
	## Écrit un fichier texte sans laisser la cible à moitié écrite : le contenu
	## complet part dans `.tmp`, l'ancienne cible est déplacée en `.bak`, puis
	## `.tmp` est renommé sur la cible. En cas d'échec du renommage, l'ancienne
	## cible est remise en place et le `.tmp` est supprimé. Le `.bak` reste en
	## place comme secours de la version précédente.
	if path.is_empty():
		return false
	var absolute := absolute_path(path)
	var directory := absolute.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var temporary := absolute + ".tmp"
	if FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(text)
	file.flush()
	var write_failed := not written or file.get_error() != OK \
		or file.get_position() != text.to_utf8_buffer().size()
	file.close()
	if write_failed:
		DirAccess.remove_absolute(temporary)
		return false
	var backup := absolute + ".bak"
	var had_previous := FileAccess.file_exists(absolute)
	if had_previous:
		if FileAccess.file_exists(backup):
			DirAccess.remove_absolute(backup)
		var backup_error := DirAccess.rename_absolute(absolute, backup)
		if backup_error != OK:
			DirAccess.remove_absolute(temporary)
			return false
	var rename_error := DirAccess.rename_absolute(temporary, absolute)
	if rename_error != OK:
		if had_previous:
			DirAccess.rename_absolute(backup, absolute)
		DirAccess.remove_absolute(temporary)
		return false
	return true


## Cache des textures déjà chargées : `load()` sur une grande texture importée
## (fond du hangar, fond d'accueil) recrée une ImageTexture à chaque appel, ce
## qui fige un changement d'écran. Le cache garde la texture prête.
var _texture_cache: Dictionary = {}
## Le générateur d'apparences peut charger des images sur son thread pendant
## que le rendu principal utilise ce cache : toute lecture/écriture passe par
## ce verrou (les chargements eux-mêmes restent hors verrou).
var _texture_cache_mutex := Mutex.new()


func load_texture(path: String) -> Texture2D:
	## Charge une texture importée, y compris depuis un PCK/APK. Le chemin
	## source est remappé vers la texture importée par Godot. Les appels
	## suivants réutilisent la texture du cache.
	_texture_cache_mutex.lock()
	if _texture_cache.has(path):
		var cached := _texture_cache[path] as Texture2D
		_texture_cache_mutex.unlock()
		return cached
	_texture_cache_mutex.unlock()
	if not ResourceLoader.exists(path):
		return null
	var texture := load(path) as Texture2D
	if texture != null:
		_texture_cache_mutex.lock()
		if _texture_cache.has(path):
			texture = _texture_cache[path] as Texture2D
		else:
			_texture_cache[path] = texture
		_texture_cache_mutex.unlock()
	return texture


## Cache LRU des grands fonds mipmappés. Sur bureau, deux entrées gardent
## l'accueil et le hangar/Faille prêts pour les allers-retours : sans cela,
## chaque retour recalculait 90 à 130 ms de mipmaps et d'envoi GPU. Sur mobile,
## une seule entrée suffit et borne la VRAM (~100 Mo pour deux textures 4K).
## La texture reste aussi référencée par l'écran tant qu'il vit.
const MIPMAPPED_CACHE_LIMIT_DESKTOP := 2
const MIPMAPPED_CACHE_LIMIT_MOBILE := 1
var _mipmapped_cache: Dictionary = {}


func mipmapped_cache_limit() -> int:
	return MIPMAPPED_CACHE_LIMIT_DESKTOP if OS.has_feature("pc") \
		else MIPMAPPED_CACHE_LIMIT_MOBILE


func load_mipmapped_texture(path: String) -> Texture2D:
	## Texture HD avec mipmaps générées sans dépendre du réglage d'import (non
	## versionné) : les grands fonds réduits en 1080p/4K restent nets et sans
	## scintillement. Le cache est un LRU : une entrée retrouvée repasse en fin
	## d'ordre, et la plus ancienne sort au-delà de la limite.
	if _mipmapped_cache.has(path):
		var cached := _mipmapped_cache[path] as Texture2D
		_mipmapped_cache.erase(path)
		_mipmapped_cache[path] = cached
		return cached
	var image: Image = null
	# En développement, décoder directement le WebP/PNG source évite le
	# détour par la texture importée (138 ms mesurés sur le fond 4K contre
	# 80 ms). Dans un export, le fichier source n'est pas dans le PCK et on
	# retombe sur la texture importée.
	var absolute := absolute_path(path)
	if FileAccess.file_exists(absolute):
		image = Image.load_from_file(absolute)
	if image == null or image.is_empty():
		if not ResourceLoader.exists(path):
			return null
		var source := load(path) as Texture2D
		if source == null:
			return null
		image = source.get_image()
	if image == null or image.is_empty():
		return load(path) as Texture2D if ResourceLoader.exists(path) else null
	if image.is_compressed():
		image.decompress()
	if not image.has_mipmaps():
		image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	var limit := mipmapped_cache_limit()
	while _mipmapped_cache.size() >= limit:
		var oldest: Variant = _mipmapped_cache.keys()[0]
		_mipmapped_cache.erase(oldest)
	_mipmapped_cache[path] = texture
	return texture


func backdrop_source(base_path: String, hd_path: String, display_scale: float,
		min_scale: float = 1.5) -> Dictionary:
	## Choix unique d'un grand fond : version HD mipmappée dès que l'échelle
	## d'affichage atteint `min_scale`, sinon source d'origine. `hd` indique à
	## l'appelant s'il doit activer le filtre LINEAR_WITH_MIPMAPS.
	var texture: Texture2D = null
	var use_hd := display_scale >= min_scale and ResourceLoader.exists(hd_path)
	if use_hd:
		texture = load_mipmapped_texture(hd_path)
		if texture == null:
			use_hd = false
	if texture == null:
		texture = load_texture(base_path)
	return {"texture": texture, "hd": use_hd}


func load_image(path: String) -> Image:
	## Variante Image pour les générateurs qui manipulent les pixels.
	var texture := load_texture(path)
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	image = image.duplicate()
	if image.is_compressed():
		image.decompress()
	return image
