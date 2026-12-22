#!/usr/bin/env python3
"""Génère les annexes CSV de la comparaison APK / reconstruction Godot.

Le script ne modifie aucune donnée du jeu : il lit `Data/*.json`, les sources
AS3 décompilées et l'arborescence `assets/`, puis écrit `docs/comparison/*.csv`.
Les colonnes `statut` sont éditoriales : elles décrivent ce qui est réellement
porté dans la reconstruction à la date d'exécution, pas une intention.
"""
from __future__ import annotations

import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "Data"
OUT = ROOT / "docs" / "comparison"
AS3_ROOT = ROOT / "apk-work" / "decompiled" / "scripts" / "scripts"
SPRITES = ROOT / "assets" / "sprites" / "decompiled"


def load_json(name: str):
    return json.loads((DATA / name).read_text(encoding="utf-8-sig"))


def write_csv(name: str, header: list[str], rows: list[list]) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    with (OUT / name).open("w", encoding="utf-8", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(header)
        writer.writerows(rows)


TEXTS = load_json("texts.json")["languages"]
# Le français est maintenu séparément du fichier généré depuis l'APK.
TEXTS["fr"] = load_json("texts_fr.json")


def text(key: str, language: str = "default") -> str:
    return str(TEXTS.get(language, {}).get(key, ""))


# ---------------------------------------------------------------------------
# 427 classes AS3
# ---------------------------------------------------------------------------
# Les classes de logique sont nommées une par une. Les classes d'assets
# (symboles FFDec) sont regroupées par préfixe, avec le même statut de rendu.
# Une seule description pour la scène carte : CORE_CLASSES et SCENES la
# partagent, sinon les deux copies divergent à la première évolution.
MAP_SCENE_NOTE = ("128 niveaux, étoiles, verrous, liens, navigation et parallaxe de grille ; "
                  "bouton info ouvrant la fiche `details` de la planète.")
CORE_CLASSES = {
    # gameObjects/scenes
    "CraftRoom": ("Scène", "partiel", "CraftScreen / CraftOverlay",
                  "Répartition R/G/B, limite ingénieurs, fabrication et retrait des cristaux ; animation de 200 frames non rejouée."),
    "GameplayScene": ("Scène", "porté", "GameController / GameScreen",
                      "Boucle de niveau, ressources, vagues, boss, récompenses et sauvegarde ; HUD reconstruit, pas la timeline AS3."),
    "Hangar": ("Scène", "partiel", "HangarScreen / HangarOverlay / ShipState",
               "Grille 9×5, glisser-déposer, achat/vente, conteneurs, port et ingénieurs ; tutoriels et animations de décor absents."),
    "MainMenu": ("Scène", "partiel", "MainMenuScreen / MainMenuOverlay",
                 "Continuer, trophées, réglages, classement Google Play (indisponible) ; logo animé non rejoué."),
    "MapScene": ("Scène", "partiel", "MapScreen / MapOverlay / MapModel",
                 MAP_SCENE_NOTE),
    "PlanetDetails": ("Scène", "porté (lecture)", "DetailsScreen / PlanetDetails",
                      "Fiche de planète : nom généré, danger, vidéo archivée, ennemis présents (PV, dégâts, rôle), pilotes et ingénieurs ; musique 41. Décor HD reconstruit, nébuleuse seedée."),
    "SettingsScene": ("Scène", "porté", "SettingsScreen / SettingsOverlay",
                      "Volume musique/FX, sélecteur EN/FR/RU persistant, retour, confirmation de remise à zéro."),
    "WinRoom": ("Scène", "porté", "WinRoomScreen / WinRoomOverlay",
                "Écran final et trophée WINNER ; `GameplayScene.reset()` est appliqué, le profil neuf est sauvegardé et les trophées sont conservés."),
    # gameObjects
    "Acceptor": ("Hangar", "porté", "HangarOverlay / ShipGrid / ShipState",
                 "Dépôt, déplacement, refus et revente à floor(prix/2+0,6) ; effet `Coin.spawn()` non repris."),
    "AlieBaseTaker": ("Boss", "porté", "BossController / BossTaker",
                      "Bras alien, accroche et destruction ; effets de débris `LosedDetail` simplifiés."),
    "Alien": ("Ennemis", "porté", "EnemyAlien / EnemySystem",
              "Trois tailles, parenté, tirs, kamikazes, modificateurs et mort ; rendu par textures d'origine."),
    "AlienBaseItem": ("Boss", "porté", "BossPart",
                      "Blocs de la base, PV et destruction ; débris non simulés comme `LosedDetail`."),
    "AlienBaseRay": ("Boss", "porté", "BossController",
                     "Rayon de la base alien et collisions ; son 28."),
    "AlienBaseUnit": ("Boss", "porté", "BossPart",
                      "Unité statique de la base ; partie du réseau de cibles."),
    "AlienBeamer": ("Boss", "porté", "BossController / BossPart",
                    "Faisceau et impact au corps à corps ; sons 29–31."),
    "AlienEgg": ("Boss", "porté", "BossController",
                 "Œufs et éclosions ; état de partie et dégâts."),
    "AlienHeart": ("Boss", "porté", "BossController / ObjectiveTarget",
                   "Cœur, phases, musique d'intro, mort et trophée KILL3BOSS ; couches décoratives partielles."),
    "AlienPart": ("Boss", "partiel", "BossRenderer",
                  "Bras/mains décoratifs et certaines animations ; toutes les pièces ne sont pas reconstruites."),
    "AlienShootLair": ("Boss", "porté", "BossController",
                       "Tourelles de la base et tirs ; ciblage et PV."),
    "AlienSpy": ("Ennemis", "porté", "EnemySpy",
                 "Espion, vol, accroche et mort ; texture du crâne 188."),
    "Background": ("Décor", "partiel", "GameView / Background",
                   "Planètes, étoiles et sol générés ; les timelines de la scène d'origine ne sont pas rejouées."),
    "Bubble": ("Tutoriel/UI", "absent", "aucun",
               "Bulle d'aide de l'original ; les tutoriels du hangar sont masqués (`dragHelp`, `launchHelp`)."),
    "Bullet": ("Combat", "porté", "GameProjectile",
               "Balles standard, laser, plasma, roquettes et autoguidage."),
    "Coin": ("Effets/UI", "partiel", "GameEffect",
             "Gerbe de pièces après achat/vente : non reprise ; les ressources ont leur propre effet de collecte."),
    "ColorPicker": ("Rendu", "partiel", "TextureGenerator",
                    "Couleurs aléatoires des vaisseaux amis/ennemis ; la matrice de couleur AS3 n'est pas reproduite à l'identique."),
    "DescriptionFrame": ("UI", "partiel", "HangarOverlay / GameUI",
                         "Panneau et portrait dessinés ; textes ajoutés en TTF, pas avec les MTextField d'origine."),
    "Flash": ("Transition", "partiel", "Router",
              "Fondu de transition reconstruit ; timings et masques d'origine non rejoués."),
    "Generator": ("Génération", "remplacé", "TextureGenerator / GeneratorAssets",
                  "Génération procédurale des modules/aliens ; algorithme et rendu réécrits."),
    "Gun": ("Combat", "porté", "GameGun / WeaponSystem",
            "Cadence, portée, projectiles, recul et sons par type."),
    "LevelBar": ("HUD", "porté", "GameUI",
                 "Barres de carburant/PV et clignotement bas ; dessin custom, pas le clip AS3."),
    "LevelCongrats": ("Progression", "partiel", "GameUI / RewardRecovery",
                      "Deux choix de récompense, exclusion du premier type, achat ultérieur ; panneau et animation non identiques."),
    "LevelSelector": ("Carte", "porté", "MapOverlay / MapModel",
                      "Disponibilité `!terminé && maxCompleted >= niveau-1`, étoiles et verrous."),
    "LogoAligner": ("UI", "partiel", "MainMenuScreen",
                    "Logo statique ; alignement/animation de l'original non rejoué."),
    "LookAt": ("Rendu", "partiel", "BossRenderer / HangarAssets",
               "Orientation de pièces ; certaines utilisations décoratives ne sont pas reprises."),
    "LosedDetail": ("Effets", "partiel", "GameEffect",
                    "Explosions et débris simplifiés ; les morceaux qui tombent de l'original ne sont pas tous simulés."),
    "MMovieClipDelayed": ("Moteur", "remplacé", "Godot AnimationPlayer/Tween",
                          "Helper de clip retardé du moteur Flash ; remplacé par le rendu Godot."),
    "MapStar": ("Carte", "porté", "MapOverlay",
                "Étoiles de progression et animation de sélection."),
    "Module": ("Vaisseau", "porté", "ShipModule / GameShipModule",
               "17 types, stats par niveau, achats, dégâts, boutons 55/56/57 et art généré."),
    "NuclearExplode": ("Modules", "porté", "NuclearBlast",
                       "Explosion nucléaire, dégâts, terrain creusé et son 26 ; anneau dessiné, textures 124/125."),
    "Resource": ("Ressources", "porté", "ResourceNode / EnvironmentController",
                 "R/G/B, carburant, conteneurs, aust/ingénieur et application au profil."),
    "Resurce2": ("Ressources", "porté", "ResourceNode / GameView",
                 "Variante visuelle des ressources ; collecte et attraction."),
    "Rocket": ("Combat", "porté", "GameProjectile",
               "Roquette, explosion, dégâts de zone et sons 43–46."),
    "Ship": ("Vaisseau", "porté", "ShipController / ShipState",
             "Modules, moteurs, carburant, vitesse, dégâts et validation du vaisseau."),
    "ShipWave": ("Modules", "porté", "RepairWave",
                 "Vague de réparation du module 56, soin et son 38."),
    "ShopItem": ("Boutique", "partiel", "ShopScreen / ShopOverlay",
                 "Groupes, prix cristaux et achat ; IAP premium et packs de cristaux absents, `Coin.spawn` non repris."),
    "StaticUnit": ("Boss", "porté", "BossPart",
                   "Bloc statique de la base ; cible et destruction."),
    "Taker": ("Ressources", "porté", "EnvironmentController",
              "Grappin/attraction des ressources ; portée et capacité."),
    "Taker2": ("Ressources", "porté", "EnvironmentController",
               "Variante du grappin ; collecte et liens."),
    "TakerMagnet": ("Ressources", "porté", "EnvironmentController",
                    "Aimant de ressources ; rayon et attraction."),
    "TargetPointer": ("HUD", "porté", "GameUI",
                      "Pointeurs bon/mauvais et ciblage ; dessin custom."),
    # generators
    "AlienBaseGenerator": ("Boss", "porté", "BossController",
                           "Assemblage de la base alien, cœurs, tourelles, œufs et takers."),
    "MapGenerator": ("Génération", "partiel", "LevelManager / TerrainGenerator",
                     "128 niveaux et terrain ; bruit fBm Godot au lieu du Perlin Flash, RNG AS3 variante B non validée."),
    # root logic
    "AlienSettings": ("Ennemis", "porté", "EnemyLevelConfig / EnemyDatabase",
                      "Paramètres de difficulté et modificateurs par niveau."),
    "AwardRecord": ("Progression", "porté", "ProgressRules",
                    "Table des récompenses, fortunes, tirages et exclusion du premier type."),
    "Galaxy": ("Jeu", "partiel", "LevelManager / EnemySystem / EnvironmentController / GameView",
               "Monde, vagues, terrain, caméra et ressources répartis dans plusieurs scripts ; certains effets de scène restent approximés."),
    "Node": ("Moteur", "remplacé", "Godot Node",
             "Nœud de base du moteur Flash ; remplacé par l'arbre Godot."),
    "ParameterRange": ("Données", "porté", "tools/compute_module_stats.py / Data/ship_modules.json",
                       "Calcul des statistiques hors runtime, données validées."),
    "ParametersSet": ("Données", "porté", "tools/compute_module_stats.py / Data/ship_modules.json",
                      "Agrégation des paramètres de module hors runtime."),
    "Player": ("Rendu", "partiel", "TextureGenerator / HangarAssets",
               "Art du vaisseau, modules et couleurs ; génération réécrite, pas le rendu vectoriel Flash."),
    "Random": ("Moteur", "porté", "AS3Random",
               "RNG compatible AS3 (variante B) ; validée sur les cas de test mais pas contre toutes les sorties Flash."),
    "Unit": ("Combat", "partiel", "EnemyBase / CombatTarget / GameShipModule",
             "Base commune des unités découpée entre plusieurs classes ; certaines propriétés décoratives ne sont pas reprises."),
    "Wave": ("Vagues", "porté", "WaveManager",
             "Vagues locales/globale, seeds, composition et plafond d'ennemis."),
    "Shop_price_crystal": ("Boutique", "porté", "ShopOverlay",
                           "Prix en cristaux et affichage ; IAP hors périmètre."),
    "TileGridProcessor": ("Génération", "porté", "TerrainGenerator",
                          "Découpe du terrain en cellules et collisions ; bruit différent."),
    "Main_exec": ("Point d'entrée", "porté", "main.gd / App",
                  "Lancement, CLI, écrans et suites de vérification."),
    "Star": ("Décor", "partiel", "GameView",
             "Étoiles de fond ; animation de particules de l'original non toutes rejouées."),
    # engine special cases
    "Music": ("Audio", "porté", "Audio",
              "Musique d'intro/boucle, volume et changement de scène."),
    "Sounder": ("Audio", "porté", "Audio",
                "Canaux d'effets, volume et son par identifiant."),
    "SoundVols": ("Audio/options", "porté", "Audio",
                  "Volumes et activation musique/FX persistés."),
    "Settings": ("Sauvegarde/options", "remplacé", "ShipState / Audio / Localizer",
                 "SharedObject remplacé par un JSON transactionnel ; clés d'origine converties."),
    "MLocale": ("Texte", "partiel", "DataStore / Localizer",
                "Tables EN/FR/RU chargées ; écran de choix de langue au premier lancement, sélecteur dans les réglages et le tutoriel, tous les écrans localisés."),
    "MFont": ("Texte", "partiel", "HangarAssets.font",
              "Police Days utilisée en TTF ; Walibi0615 non copiée."),
    "MTextField": ("Texte", "absent", "draw_string",
                   "Les champs texte bitmap de l'original ne sont pas dessinés par SceneView."),
    "TextureCreator": ("Rendu", "remplacé", "TextureGenerator",
                       "Création de textures réécrite en GDScript."),
    "MTexture": ("Rendu", "remplacé", "TextureGenerator",
                 "Texture procédurale Flash remplacée par Image/ImageTexture."),
    "MT": ("Rendu", "remplacé", "TextureGenerator",
           "Utilitaires de texture Flash remplacés."),
    "MButton": ("UI", "remplacé", "Overlays / Control",
                "Boutons reconstruits par rectangles et dessin custom."),
    "MSprite": ("Moteur", "remplacé", "Node2D / Control / GameEffect",
                "Sprite Flash remplacé par le rendu Godot."),
    "MMovieClip": ("Moteur", "partiel", "SceneView / AnimationPlayer",
                   "Première frame des scènes dessinée ; timelines non évaluées."),
    "MEngine": ("Moteur", "remplacé", "App / main.gd",
                "Boucle, scène et services Flash remplacés."),
    "MStage": ("Moteur", "remplacé", "Router / App",
               "Changement de scène et transitions remplacés."),
    "MScene": ("Moteur", "remplacé", "Control / Screens",
               "Scènes Flash remplacées par des scènes Godot."),
    "MDisplayObject": ("Moteur", "remplacé", "CanvasItem",
                       "Affichage Flash remplacé par CanvasItem."),
    "MDisplayObjectContainer": ("Moteur", "remplacé", "Node",
                                "Conteneur Flash remplacé par Node."),
    "MFillSprite": ("Moteur", "remplacé", "SceneView",
                    "Remplissage répété pris en charge par SceneView."),
    "MSlice9": ("Moteur", "partiel", "SceneView / overlays",
                "Découpe 9 zones non généralisée ; les panneaux sont dessinés autrement."),
    "MTile8x8": ("Moteur", "remplacé", "TerrainGenerator",
                 "Tuiles de terrain générées en Godot."),
    "MTileGrid": ("Moteur", "remplacé", "TerrainGenerator",
                  "Grille de tuiles remplacée."),
    "SoftwareR": ("Moteur", "remplacé", "RenderingServer / draw_*",
                  "Rendu logiciel Flash remplacé par le rendu Godot."),
    "Lib": ("Moteur", "remplacé", "DataStore / SceneView",
            "Chargement des scènes/objets remplacé par les JSON et SceneView."),
    "MReference": ("Moteur", "remplacé", "SceneView",
                   "Références d'objets résolues par `libReference`."),
    "Reests": ("Moteur", "remplacé", "DataStore",
               "Registre de scènes remplacé par DataStore."),
    "GreestRecord": ("Moteur", "remplacé", "DataStore",
                     "Enregistrement de scène remplacé."),
    "Reest": ("Moteur", "remplacé", "DataStore",
              "Enregistrement de scène remplacé."),
    "TouchPoint": ("Entrées", "porté", "GameScreen",
                   "Touches/pointeurs et glisser-déposer."),
    "Keys": ("Entrées", "porté", "GameScreen / overlays",
             "Clavier, clic, échappement et suppression."),
    "MJoystick": ("Entrées", "partiel", "GameScreen",
                  "Joystick tactile reconstruit ; sensibilité/zone morte à vérifier sur appareil."),
    "FlyText": ("UI", "partiel", "GameUI / GameEffect",
                "Textes flottants de dégâts/ressources ; rendu simplifié."),
    "Notify": ("UI", "partiel", "TrophyOverlay / Notify",
               "Notification animée de trophée livrée ; popup Android système non testé."),
    "TrophyRoom": ("Succès", "porté", "TrophyScreen / TrophyOverlay",
                   "Cinq trophées, compteurs, textes et défilement ; notification animée livrée ; records/soumission Google Play absents."),
    "AchievementButton": ("Succès", "porté", "ShipState / TrophyOverlay",
                          "Compteurs, seuils et validation ; envoi Google Play absent."),
    "RecordsRoom": ("Records", "partiel", "RecordsScreen",
                    "Records locaux livrés ; classement et soumission Google Play absents."),
    "SubmitDialogue": ("Records", "absent", "aucun",
                       "Dialogue de soumission du pseudo/score absent."),
    "DescriptionPane": ("Succès/UI", "partiel", "TrophyOverlay",
                        "Panneau de description dessiné ; MTextField et animations non repris."),
    "MScrollLayer": ("Succès/UI", "porté", "TrophyOverlay",
                     "Défilement horizontal des trophées."),
    "MSelectionHighlighter": ("Succès/UI", "porté", "TrophyOverlay",
                              "Sélection et surbrillance des cartes."),
}

# Préfixes de classes d'assets FFDec. Le statut décrit le rendu actuel, pas la
# simple présence du PNG : une animation d'origine peut n'être que statique.
ASSET_GROUPS = [
    ("Snd_", "Audio", "importé", "AudioCatalog / Audio",
     "MP3 extrait et importé ; lecture selon les identifiants du catalogue."),
    ("Mus_", "Audio", "importé", "AudioCatalog / Audio",
     "Musique extraite et importée ; intro/boucle."),
    ("ModuleT_", "Asset généré", "porté (généré)", "TextureGenerator",
     "Texture de module générée depuis les calques d'origine."),
    ("Module_base", "Asset généré", "porté (généré)", "TextureGenerator / HangarAssets",
     "Base de module générée."),
    ("Module_btn_", "Asset UI", "asset importé", "HangarOverlay / GameUI",
     "Bouton de module ; zone cliquable reconstruite."),
    ("Module_dead", "Asset généré", "partiel", "GameEffect",
     "Module détruit ; explosion simplifiée."),
    ("Module_eng_fire", "Asset généré", "partiel", "GameEffect",
     "Flamme de module ; effet simplifié."),
    ("Module_gun", "Asset généré", "porté (généré)", "TextureGenerator",
     "Canon de module généré."),
    ("Module_rock", "Asset", "asset importé", "HangarAssets",
     "Roquette chargée du lance-roquettes : PNG HD du niveau 1 à 10 et flamme séparée en vol."),
    ("Module_shield_f", "Asset généré", "porté (généré)", "GameEffect",
     "Arc de bouclier 111 ; animation courte reconstruite."),
    ("Ship_", "Asset généré", "porté (généré)", "TextureGenerator / HangarAssets",
     "Pièces de vaisseau générées (cabine, moteur, aimant, grappin)."),
    ("Lair_", "Asset boss", "porté (partiel)", "BossRenderer",
     "Pièces de la base alien rendues ; certaines animations décoratives manquent."),
    ("_Lair", "Asset boss", "porté (partiel)", "BossRenderer",
     "Pièces internes du boss."),
    ("_enemy", "Asset ennemi", "porté (généré)", "EnemyRenderer / TextureGenerator",
     "Membres et détails d'alien générés."),
    ("Enemy_", "Asset ennemi", "porté (généré)", "EnemyRenderer",
     "Corps d'alien ; textures d'origine."),
    ("Alien_spy_head", "Asset ennemi", "porté (généré)", "EnemySpy",
     "Tête de l'espion (texture 188)."),
    ("Bullet_", "Asset combat", "asset importé", "GameProjectile / GameEffect",
     "Balles et flash de tir."),
    ("Exposion_big_g", "Asset effet", "porté (partiel)", "GameEffect",
     "Grande explosion ; animation d'origine simplifiée."),
    ("_alien", "Asset généré", "porté (généré)", "TextureGenerator",
     "Détails d'alien."),
    ("_module", "Asset généré", "porté (généré)", "TextureGenerator",
     "Détails de module."),
    ("_ship", "Asset généré", "porté (généré)", "HangarAssets",
     "Détail du vaisseau."),
    ("_rocket", "Asset généré", "porté (généré)", "TextureGenerator",
     "Détails de roquette."),
    ("_bg", "Asset décor", "partiel", "GameView",
     "Sol/décor généré ; répétition d'origine non identique."),
    ("_pic", "Asset UI", "asset importé", "HangarAssets",
     "Image d'interface."),
    ("Pic_", "Asset UI", "asset importé", "SceneView / overlays",
     "Image d'interface ; les animations de clip ne sont pas toutes rejouées."),
    ("UI_", "Asset UI", "asset importé", "SceneView / overlays",
     "Élément d'interface ; texte souvent redessiné en TTF."),
    ("Btn_", "Asset UI", "asset importé", "overlays",
     "Bouton de scène ; zone cliquable reconstruite."),
    ("Letter_", "Asset UI", "partiel", "MainMenuScreen",
     "Lettres du logo ; animation d'apparition non rejouée."),
    ("Help_", "Asset UI", "asset importé", "overlays",
     "Aides visuelles ; tutoriels non reconstruits."),
    ("GA_", "Asset UI", "asset importé", "HangarOverlay / CraftScreen",
     "Cellules, bruit et panneaux de grille."),
    ("Font_clip", "Asset UI", "asset importé", "HangarAssets.font",
     "Clip de police ; texte rendu en TTF."),
    ("Space_", "Asset décor", "asset importé", "GameView",
     "Fond spatial ; parallaxe d'origine non identique."),
    ("BG", "Asset décor", "asset importé", "SceneView / GameView",
     "Fond de scène."),
    ("BGG_", "Asset décor", "asset importé", "SceneView / GameView",
     "Fond de scène."),
    ("Tiles_", "Asset décor", "asset importé", "TerrainGenerator / GameView",
     "Tuiles de sol ; découpe et rendu propres à Godot."),
    ("Friend_", "Asset généré", "porté (généré)", "TextureGenerator",
     "Pièces du vaisseau ami."),
    ("Res_", "Asset ressource", "asset importé", "ResourceNode / GameView",
     "Visuel de ressource ; collecte fonctionnelle."),
    ("A_", "Asset ennemi", "asset importé", "EnemyRenderer",
     "Variantes de difficulté/visuel d'alien."),
    ("Star", "Asset effet", "partiel", "GameView",
     "Étoile de fond ; particules non toutes rejouées."),
    ("Splash", "Asset UI", "absent", "aucun",
     "Écran de démarrage/splash non reconstruit."),
]

ROOT_ASSET_DEFAULT = ("Asset", "asset importé", "SceneView / overlays",
                      "Symbole FFDec extrait ; usage graphique selon la scène qui le référence.")

DATA_CLASSES = {
    "objects_xml", "scenes_xml", "sounds_xml", "text_txt", "greest_xml",
    "classes_xml", "fonts_xml", "reflections_xml",
}


def class_status(rel: str, pkg: str, cls: str) -> tuple[str, str, str, str]:
    if cls in CORE_CLASSES:
        return CORE_CLASSES[cls]
    if pkg == "gameObjects.scenes" or pkg.startswith("gameObjects.scenes."):
        return ("Scène", "partiel", "screens Godot",
                "Scène de jeu ; état à préciser dans le tableau des scènes.")
    if pkg == "gameObjects":
        return ("Gameplay", "partiel", "scripts Godot",
                "Classe de gameplay ; comportement réparti dans la reconstruction.")
    if pkg == "generators":
        return ("Génération", "partiel", "générateurs Godot",
                "Générateur procédural reconstruit.")
    if pkg == "engine.ads":
        return ("Plateforme/publicité", "hors périmètre", "aucun",
                "AdMob, IAP, Google Play, analytics, Facebook : services absents ou non reproductibles.")
    if pkg == "engine.achievements":
        return ("Succès/trophées", "partiel", "TrophyScreen / TrophyOverlay / ShipState",
                "Trophées locaux ; records et soumission Google Play absents.")
    if pkg == "engine.sound":
        return ("Audio", "porté", "Audio",
                "Musique, effets et volumes.")
    if pkg == "engine.reest":
        return ("Données de scène", "remplacé", "DataStore / SceneView",
                "Registre de scènes Flash remplacé par les JSON.")
    if pkg == "engine.tween":
        return ("Timelines AS3", "partiel", "SceneView / overlays",
                "Timelines non évaluées ; quelques animations ciblées reconstruites à la main.")
    if pkg == "engine.triggers":
        return ("Timelines AS3", "partiel", "SceneView / overlays",
                "Triggers de scène non simulés ; animations statiques ou ciblées.")
    if pkg.startswith("engine.system.text"):
        return ("Texte/police", "partiel", "DataStore / Localizer / HangarAssets.font",
                "Texte bitmap d'origine non rendu ; TTF et textes ajoutés par les overlays.")
    if pkg == "engine.system":
        return ("Moteur AS3", "remplacé", "scripts Godot",
                "Utilitaires du moteur Flash remplacés ou réimplémentés.")
    if pkg.startswith("engine.com.") or pkg.startswith("engine.uk.") or pkg == "mx.core":
        return ("Tiers/plateforme", "remplacé", "aucun",
                "Bibliothèque tierce du runtime Flash ; sans équivalent direct.")
    if pkg.startswith("engine"):
        return ("Moteur AS3", "remplacé", "Godot 4",
                "Runtime Flash remplacé ; le comportement utile est reproduit dans les scripts Godot.")
    base = cls
    if base in DATA_CLASSES or base.startswith("objects_xml") or base.startswith("scenes_xml") \
            or base.startswith("text_txt") or base.startswith("reflections_xml"):
        return ("Données", "converti", "Data/*.json",
                "Blob de données extrait ; les HISTORY ne sont pas du contenu de jeu.")
    for prefix, category, status, equivalent, note in ASSET_GROUPS:
        if base.startswith(prefix):
            return (category, status, equivalent, note)
    if base == "GameObjectsSWC":
        return ("Bibliothèque", "remplacé", "SceneView / DataStore",
                "Bibliothèque de symboles Flash ; remplacée par les JSON et textures.")
    if base == "Main_exec":
        return CORE_CLASSES["Main_exec"]
    return ROOT_ASSET_DEFAULT


def build_as3_classes() -> list[list]:
    rows = []
    for path in sorted(AS3_ROOT.rglob("*.as")):
        source = path.read_text(encoding="utf-8", errors="replace")
        package_match = re.search(r"^\s*package\s+([\w.]+)", source, re.M)
        package = package_match.group(1) if package_match else ""
        class_match = re.search(r"^\s*(?:public\s+)?(?:dynamic\s+)?class\s+(\w+)", source, re.M)
        cls = class_match.group(1) if class_match else path.stem
        category, status, equivalent, note = class_status(
            path.relative_to(AS3_ROOT).as_posix(), package, cls)
        rows.append([
            path.relative_to(AS3_ROOT).as_posix(), package, cls,
            category, status, equivalent, note,
        ])
    return rows


# ---------------------------------------------------------------------------
# Objets (127)
# ---------------------------------------------------------------------------
OBJECT_LEGACY_KEYS = {
    "alien_arm_1": "enemyHand_1",
    "alien_arm_2": "enemyHand_2",
    "alien_arm_3": "enemyHand_3",
    "alien_arm_4": "enemyHand_4",
    "alien_drifter": "alien_d",
    "alien_large_body": "alien_B",
    "alien_medium_body": "alien_M",
    "alien_small_body": "alien_L",
    "base_interior_a": "lair_i_p",
    "base_interior_b": "lair_i_p2",
    "base_interior_c": "lair_i_p3",
    "base_interior_d": "lair_i_p4",
    "base_interior_e": "lair_i_p5",
    "base_interior_taker": "lair_i_t",
    "interface_panel": "UIpanel",
    "object_001": "supportShip_3",
    "object_002": "mapItem",
    "object_003": "map_link",
    "object_004": "res_aust",
    "object_005": "lair_i_er",
    "object_006": "mod_btnlvl2",
    "object_007": "videoDialogue",
    "object_008": "res_B",
    "object_009": "beamM",
    "object_010": "animRr",
    "object_011": "lair_i_er4",
    "object_012": "eff_showWave",
    "object_013": "lair_h",
    "object_014": "lair_i_er5",
    "object_015": "lair_i_el5",
    "object_016": "crystalShop",
    "object_017": "lair_i_el4",
    "object_018": "rocket",
    "object_019": "animB",
    "object_020": "lair_i_el",
    "object_021": "exp_module",
    "object_022": "lair_i_el2",
    "object_023": "aust_dialog",
    "object_024": "lair_i_er3",
    "object_025": "eff_e",
    "object_026": "takerM",
    "object_027": "star",
    "object_028": "flyText",
    "object_029": "res_G",
    "object_030": "bullet",
    "object_031": "win_panel",
    "object_032": "circle",
    "object_033": "defaultFader",
    "object_034": "pauseLabel",
    "object_035": "res_cont",
    "object_036": "res_enginer",
    "object_037": "enemyBody",
    "object_038": "motherBase",
    "object_039": "bulletB",
    "object_040": "mod_call",
    "object_041": "supportShip_w",
    "object_042": "recordLine",
    "object_043": "pointer_bad",
    "object_044": "pointer_good",
    "object_045": "lair_b",
    "object_046": "mod_btnlvl3",
    "object_047": "shopItemHelp",
    "object_048": "rocketHolder",
    "object_049": "engine",
    "object_050": "mod_heal",
    "object_051": "animR",
    "object_052": "scoresUI",
    "object_053": "eff_hideWave",
    "object_054": "exp_a_b",
    "object_055": "animG",
    "object_056": "splash",
    "object_057": "port_l",
    "object_058": "lair_i_er2",
    "object_059": "groundD",
    "object_060": "alien_spy",
    "object_061": "aust_btn",
    "object_062": "lair_",
    "object_063": "shopItem",
    "object_064": "scream",
    "object_065": "alertPointerR",
    "object_066": "animGr",
    "object_067": "sureQuestion",
    "object_068": "eff_healWave",
    "object_069": "lair_i_el3",
    "object_070": "supportShip_1",
    "object_071": "enginer_dialog",
    "object_072": "lair_c",
    "object_073": "map_star",
    "object_074": "upgradeBtn",
    "object_075": "map_hl",
    "object_076": "nuclear2",
    "object_077": "shopItemNew",
    "object_078": "eff_hide",
    "object_079": "waitPanel",
    "object_080": "coin",
    "object_081": "exp_s",
    "object_082": "shipLink",
    "object_083": "contBtn",
    "object_084": "bubble",
    "object_085": "EDITOR:clipboard",
    "object_086": "dieModule",
    "object_087": "port_a",
    "object_088": "shield_f",
    "object_089": "enginer_btn",
    "object_090": "nuclear",
    "object_091": "notify",
    "object_092": "vipText",
    "object_093": "shopGroup",
    "object_094": "supportShip_2",
    "object_095": "res_R",
    "object_096": "mod_nuke",
    "object_097": "particleG",
    "object_098": "splashFader",
    "object_099": "Player",
    "object_100": "map_lock",
    "object_101": "win_prize",
    "object_102": "res_f",
    "object_103": "lair_e",
    "object_104": "bigAlien",
    "object_105": "exp_a_s",
    "object_106": "taker2",
    "object_107": "lair_s",
    "object_108": "lair_link",
    "object_109": "taker",
    "object_110": "animBr",
    "object_111": "exp_fire",
    "object_112": "res_C",
}

OBJECT_ABSENT = {
    "EDITOR:clipboard", "recordLine", "scoresUI", "pauseLabel",
    "videoDialogue", "bubble", "waitPanel", "aust_dialog", "enginer_dialog",
    "splash", "splashFader", "coin",
}
OBJECT_PARTIAL = {
    "win_panel", "win_prize", "alertPointerR", "pointer_bad", "pointer_good",
    "map_hl", "shopGroup", "shopItem", "shopItemHelp", "shopItemNew",
    "crystalShop", "upgradeBtn", "contBtn", "flyText", "vipText",
    "sureQuestion", "defaultFader", "star", "nuclear", "nuclear2",
    "particleG", "scream", "groundD", "dieModule", "eff_hide", "eff_hideWave",
    "eff_showWave", "engine", "circle", "UIpanel", "Player", "port_a", "port_l",
    "shipLink", "rocketHolder", "enemyBody", "enemyHand_1", "enemyHand_2",
    "enemyHand_3", "enemyHand_4", "bigAlien",
}


def object_category(name: str) -> str:
    if name == "EDITOR:clipboard":
        return "Éditeur"
    if name.startswith("lair") or name in {"beamM", "motherBase", "nuclear", "nuclear2"}:
        return "Boss"
    if name.startswith("alien") or name in {"enemyBody", "bigAlien"} or name.startswith("enemyHand"):
        return "Ennemis"
    if name.startswith("res_"):
        return "Ressources"
    if name in {"mod_btnlvl2", "mod_btnlvl3", "mod_call", "mod_heal", "mod_nuke"}:
        return "UI/tutoriel"
    if name.startswith("mod_") or name.startswith("supportShip"):
        return "Modules"
    if name in {"animB", "animBr", "animG", "animGr", "animR", "animRr",
                "bullet", "bulletB", "rocket", "rocketHolder", "shield_f",
                "exp_a_b", "exp_a_s", "exp_fire", "exp_module", "exp_s",
                "eff_e", "eff_healWave", "eff_hide", "eff_hideWave",
                "eff_showWave", "dieModule", "groundD", "nuclear", "nuclear2",
                "particleG", "scream", "splash", "splashFader", "star", "coin",
                "supportShip_w"}:
        return "Effets/combat"
    if name.startswith("map") or name in {"map_hl"}:
        return "Carte"
    if name in {"taker", "taker2", "takerM"}:
        return "Ressources"
    if name in {"port_a", "port_l", "shipLink", "Player", "UIpanel", "circle",
                "defaultFader", "engine"}:
        return "Hangar/décor"
    if name.startswith("shop") or name in {"crystalShop", "win_panel", "win_prize",
                                           "upgradeBtn", "contBtn", "aust_btn",
                                           "enginer_btn", "alertPointerR",
                                           "pointer_bad", "pointer_good",
                                           "pauseLabel", "recordLine", "scoresUI",
                                           "notify", "videoDialogue", "bubble",
                                           "waitPanel", "aust_dialog",
                                           "enginer_dialog", "sureQuestion",
                                           "flyText", "vipText"}:
        return "UI/tutoriel"
    return "Divers"


def object_status(name: str) -> tuple[str, str, str]:
    if name == "EDITOR:clipboard":
        return ("hors périmètre", "aucun", "Objet d'édition Flash, pas du contenu jouable.")
    if name == "notify":
        return ("partiel", "TrophyOverlay / Notify",
                "Notification animée de trophée livrée (auto-scroll, étoiles, son 1) ; popup Android système non testé.")
    if name == "pauseLabel":
        return ("absent", "aucun",
                "Pas de menu de pause original ; retour direct au hangar ; pause minimale custom (PAUSE / CONTINUE / BACK) affichée après mise en arrière-plan.")
    if name in OBJECT_ABSENT:
        return ("absent", "aucun", "Objet présent dans l'APK mais aucun équivalent fonctionnel reconstruit.")
    if name in OBJECT_PARTIAL:
        return ("partiel", "GameView / GameUI / overlays",
                "Visuel ou comportement partiellement repris ; animation/timeline non identique.")
    if name in {"mod_btnlvl2", "mod_btnlvl3", "mod_call", "mod_heal", "mod_nuke"}:
        return ("asset", "GameUI / GameShipModule",
                "Bouton ou badge d'interface ; le comportement est porté par les modules 55/56/57 et le système de niveau.")
    if name.startswith("mod_") or name.startswith("supportShip"):
        return ("porté", "NuclearBlast / RepairWave / SupportWing",
                "Module ou vaisseau support fonctionnel ; art et effets d'origine.")
    if name.startswith("lair") or name in {"beamM", "motherBase", "nuclear", "nuclear2"}:
        return ("partiel", "BossController / BossRenderer",
                "Base alien et attaques ; couches décoratives et trajectoires approximées.")
    if name.startswith("alien") or name in {"enemyBody", "bigAlien"} or name.startswith("enemyHand"):
        return ("porté", "EnemySystem / EnemyRenderer",
                "Ennemi ou membre rendu avec les textures d'origine.")
    if name.startswith("res_") or name in {"taker", "taker2", "takerM"}:
        return ("porté", "ResourceNode / EnvironmentController",
                "Collecte, attraction et application au profil.")
    if name.startswith("map"):
        return ("porté", "MapOverlay / MapModel",
                "Étoile, verrou, lien ou élément de carte.")
    if name in {"bullet", "bulletB", "rocket", "rocketHolder", "shield_f",
                "exp_a_b", "exp_a_s", "exp_fire", "exp_module", "exp_s",
                "eff_e", "eff_healWave"}:
        return ("porté", "GameProjectile / GameEffect",
                "Projectile ou effet utilisé par le combat.")
    return ("asset", "SceneView / overlays",
            "Symbole extrait et rendu par la scène ; comportement éventuel géré ailleurs.")


def build_objects() -> list[list]:
    objects = load_json("objects.json")["objects"]
    rows = []
    for key in sorted(objects):
        legacy_name = OBJECT_LEGACY_KEYS.get(key, key)
        category = object_category(legacy_name)
        status, equivalent, note = object_status(legacy_name)
        rows.append([key, category, status, equivalent, note])
    return rows


# ---------------------------------------------------------------------------
# Scènes (11)
# ---------------------------------------------------------------------------
SCENES = {
    "hangar": ("hangar", "porté (interactif)",
               "Grille, modules, drag & drop, achat/vente, conteneurs, port, ingénieurs, atelier et boutique ; tutoriels masqués, décors animés partiels."),
    "mapScene": ("map", "porté (interactif)", MAP_SCENE_NOTE),
    "trophyRoom": ("trophies", "porté (interactif)",
                   "5 trophées, compteurs, textes, défilement ; notifications animées livrées ; records Google Play absents."),
    "shop": ("shop", "porté (partiel)",
             "Achats en cristaux, groupes, vente depuis le hangar ; IAP premium et packs de cristaux absents."),
    "settings": ("settings", "porté",
                 "Volumes musique/FX, sélecteur EN/FR/RU persistant, retour, confirmation de remise à zéro."),
    "level1": ("game", "porté (custom)",
               "Niveau complet : vaisseau, ennemis, boss, ressources, terrain, modules 55/56/57 et récompenses ; HUD/panneaux reconstruits, timeline d'origine non rejouée."),
    "mainMenu": ("main_menu", "porté (partiel)",
                 "Continuer, trophées, réglages, classement (indisponible) ; logo/letters animés non rejoués, pas de bouton nouvelle partie séparé."),
    "winroom": ("winroom", "porté",
                "Écran final, trophée WINNER, reset du profil via `GameplayScene.reset()`, trophées conservés et retour au hangar."),
    "details": ("details", "porté (lecture)",
                "Fiche de planète : nom généré, danger, vidéo archivée, types d'ennemis avec corps généré (palette d'archive ; petit, moyen et grand avec ses paires de bras), PV/dégâts/rôle, pilotes et ingénieurs ; musique 41. Décor HD reconstruit avec nébuleuse choisie par la graine du niveau, clips animés d'origine non rejoués."),
    "recordsRoom": ("records", "partiel",
                    "Écran et route présents, records locaux partiels ; soumission de score Google Play absente."),
    "craft": ("craft", "porté (simplifié)",
              "Répartition R/G/B, limite ingénieurs, aperçu, fabrication, retrait des cristaux ; animation originale de 200 frames non rejouée."),
}


def scene_node_count(node: dict) -> int:
    return 1 + sum(scene_node_count(child) for child in node.get("children", []))


def build_scenes() -> list[list]:
    scenes = load_json("scenes.json")["scenes"]
    rows = []
    for name in scenes:
        route, status, gaps = SCENES.get(
            name, ("—", "à préciser", "Scène non documentée dans le script."))
        node_count = scene_node_count(scenes[name])
        rows.append([name, node_count, route, status, gaps])
    return rows


# ---------------------------------------------------------------------------
# Modules (20 types)
# ---------------------------------------------------------------------------
MODULE_ROLES = {
    0: "Cabine de contrôle (1 module de contrôle)",
    1: "Cabine Gator : cadence de tir +25 % par module",
    2: "Cabine Bison : dégâts subis -25 % par module",
    3: "Cabine Guépard : vitesse ×1,3 par module",
    5: "Réservoir : +5 carburant au niveau 1",
    10: "Rifle : tir standard, 2 balles",
    15: "Laser : tir rapide longue portée",
    20: "Bouclier : absorbe les tirs dans un rayon de 40",
    25: "Grappin : attire les ressources, capacité 6",
    30: "Roquette : dégâts de zone",
    35: "Canon alien : 2 balles, dégâts 2",
    36: "Plasma premium : 2 balles, dégâts 10",
    40: "Grand bouclier : 600 PV, rayon 80",
    50: "Module artisanal : statistiques dérivées de R/G/B",
    55: "Nuke : bouton à usage unique, creuse le terrain",
    56: "Heal : bouton à usage unique, vague de réparation",
    57: "Call : bouton à usage unique, vaisseau support",
    60: "Railgun : tir perforant, 8 dégâts, portée 260",
    61: "Canon à plomb : salve en éventail de 3 plombs",
    62: "Bobine Tesla : éclair en chaîne sur 2 cibles",
}


def module_price(data: dict) -> str:
    special = data.get("special") or {}
    if "priceByLevel" in special:
        return "/".join(str(value) for value in special["priceByLevel"])
    if "priceFormula" in special:
        return "formule " + str(special["priceFormula"])
    levels = data.get("levels") or {}
    if isinstance(levels, dict) and "1" in levels:
        return str(levels["1"].get("price", ""))
    if data.get("crafted"):
        return "calculé (R/G/B)"
    return "—"


def module_levels_text(type_id: int, data: dict) -> str:
    if type_id == 50:
        return "38 niveaux (formule)"
    if type_id in (55, 57):
        return "3 niveaux"
    if type_id == 56:
        return "1 niveau"
    levels = data.get("levels")
    if isinstance(levels, dict) and levels:
        return f"{max(int(key) for key in levels)} niveaux"
    return "formule"


def module_hp(data: dict) -> str:
    special = data.get("special") or {}
    if "HP" in special:
        return str(special["HP"])
    levels = data.get("levels") or {}
    if isinstance(levels, dict) and "1" in levels:
        return str(levels["1"].get("HP", ""))
    return "—"


def build_modules() -> list[list]:
    modules = load_json("ship_modules.json")["types"]
    rows = []
    for type_id in sorted(modules, key=lambda value: int(value)):
        data = modules[type_id]
        name_key = str(data.get("nameKey", type_id))
        rows.append([
            type_id,
            text(name_key) or name_key,
            text(name_key, "ru") or "",
            "oui" if data.get("premium") else "non",
            module_price(data),
            module_hp(data),
            MODULE_ROLES.get(int(type_id), ""),
            module_levels_text(int(type_id), data),
            "actif",
            "Premium visible mais achat IAP indisponible ; niveaux jusqu'à 20 dans le catalogue." if data.get("premium")
            else ("Bouton à usage unique, prix 100/300/600." if int(type_id) in (55, 57)
                  else ("Bouton à usage unique, soin." if int(type_id) == 56
                        else ("Statistiques calculées à partir de R/G/B." if int(type_id) == 50
                              else "Statistiques et rendu d'origine."))),
        ])
    return rows


# ---------------------------------------------------------------------------
# Ennemis / boss
# ---------------------------------------------------------------------------
ENEMIES = [
    ["alien_L", "petit", "Alien.as", "Ennemi de base, tir ou kamikaze", "15",
     "généré par vague (puissance, taille)", "porté", "Comportement, tirs et mort ; rendu par textures."],
    ["alien_M", "moyen", "Alien.as", "Ennemi intermédiaire, portée accrue", "24",
     "généré par vague (puissance, taille)", "porté", "Comportement, tirs et mort."],
    ["alien_B", "grand", "Alien.as", "Ennemi lourd, plus de PV et de dégâts", "35",
     "généré par vague (puissance, taille)", "porté", "Comportement, tirs et mort."],
    ["alien_d", "divers", "Alien.as", "Variante d'alien (décor/level design)", "—",
     "—", "porté", "Texture et apparition selon les niveaux."],
    ["alien_spy", "espion", "AlienSpy.as", "Espion volant qui s'accroche aux modules", "—",
     "configuré par niveau", "porté", "Vol, accroche, dégâts et mort."],
    ["lair_h", "cœur", "AlienHeart.as", "Cœur du boss, objectif final", "—",
     "phases et PV de la base", "porté", "Phases, musique, mort et KILL3BOSS ; couches décoratives partielles."],
    ["lair_e", "œuf", "AlienEgg.as", "Œufs qui produisent des aliens", "—",
     "configuré par niveau", "porté", "Éclosion et dégâts."],
    ["lair_s", "tourelle", "AlienShootLair.as", "Tourelle de la base alien", "—",
     "configuré par niveau", "porté", "Tirs et destruction."],
    ["lair_b", "bloc", "AlienBaseUnit.as / AlienBaseItem.as", "Blocs structurels de la base", "—",
     "PV de base", "porté", "Destruction et débris simplifiés."],
    ["beamM", "faisceau", "AlienBeamer.as", "Faisceau/attaque de contact", "—",
     "configuré par niveau", "porté", "Collisions et sons 29–31."],
    ["lair_link / ray", "rayon", "AlienBaseRay.as", "Rayon de la base alien", "—",
     "configuré par niveau", "porté", "Dégâts et son 28."],
    ["taker", "accroche", "AlieBaseTaker.as", "Bras/taker de la base", "—",
     "PV de base", "porté", "Accroche et destruction ; débris partiels."],
    ["enemyHand_*", "membres", "AlienPart.as", "Membres décoratifs du boss", "—",
     "—", "partiel", "Certaines pièces/animations ne sont pas reconstruites."],
    ["lair_i_* / lair_c / lair_", "décor", "AlienBaseItem.as / objets", "Pipes, yeux, éléments de décor", "—",
     "—", "partiel", "Rendu statique ou partiel ; toutes les animations de la base ne sont pas rejouées."],
]


def build_enemies() -> list[list]:
    return ENEMIES


# ---------------------------------------------------------------------------
# Trophées
# ---------------------------------------------------------------------------
ACHIEVEMENTS = [
    ["KILL3BOSS", "Tuer 3 boss", "3", "3 boss", "porté", "Compteur et validation ; pas d'envoi Google Play."],
    ["SAVE20", "Sauver 20 ressources ?", "10", "10 ressources aust/enginer", "porté",
     "Le nom dit 20 mais `countToGive` vaut 10 dans trophyRoom ; conforme à l'APK."],
    ["BUILD45", "Étendre le port à 45", "1", "port 45", "porté",
     "Débloqué à portSize 45, butée actuelle."],
    ["UPGRADE20", "Améliorer un module au niveau 20", "1", "niveau 20", "porté",
     "Catalogue porté à 20 pour les armes 10/15/30 ; achat et déblocage du niveau 20 couverts par les tests."],
    ["WINNER", "Terminer le jeu", "1", "niveau 127", "porté",
     "Validé dans winroom ; le reset du profil est appliqué et les trophées restent permanents."],
]


def build_achievements() -> list[list]:
    return ACHIEVEMENTS


# ---------------------------------------------------------------------------
# IAP / services
# ---------------------------------------------------------------------------
IAP = [
    ["PLASMA1", "36", "1", "0,99 $ (premPrices[1])", "module", "absent",
     "Achat IAP non implémenté ; le module reste visible dans la boutique premium."],
    ["PLASMA3", "36", "3", "1,99 $ (premPrices[3])", "module", "absent",
     "Achat IAP non implémenté."],
    ["PLASMA5", "36", "5", "2,99 $ (premPrices[5])", "module", "absent",
     "Achat IAP non implémenté."],
    ["PLASMA10", "36", "10", "3,99 $ (premPrices[10])", "module", "absent",
     "Achat IAP non implémenté."],
    ["CABIN_15", "1", "5", "2,99 $ (premPrices[5])", "module", "absent",
     "Cabine premium ; achat IAP non implémenté."],
    ["CABIN_25", "2", "5", "2,99 $ (premPrices[5])", "module", "absent",
     "Cabine premium ; achat IAP non implémenté."],
    ["CABIN_35", "3", "5", "2,99 $ (premPrices[5])", "module", "absent",
     "Cabine premium ; achat IAP non implémenté."],
    ["CRYST_1", "—", "—", "prix Play Store non extrait", "cristaux", "absent",
     "100 cristaux + 10 R/G/B ; pack non implémenté."],
    ["CRYST_2", "—", "—", "prix Play Store non extrait", "cristaux", "absent",
     "250 cristaux + 25 R/G/B ; pack non implémenté."],
    ["CRYST_3", "—", "—", "prix Play Store non extrait", "cristaux", "absent",
     "700 cristaux + 70 R/G/B ; pack non implémenté."],
    ["CRYST_4", "—", "—", "prix Play Store non extrait", "cristaux", "absent",
     "2000 cristaux + 200 R/G/B ; pack non implémenté."],
    ["Google Play Jeux", "—", "—", "—", "classement/succès", "absent",
     "HiscoreManager, RecordsRoom et SubmitDialogue non portés."],
    ["AdMob", "—", "—", "—", "publicité", "hors périmètre",
     "Publicité désactivée/non reproductible ; aucune pub dans la reconstruction."],
    ["RateBox / Facebook / Analytics", "—", "—", "—", "services", "hors périmètre",
     "RateBoxManager, FacebookMobile et GoogleAnality absents."],
]


def build_iap() -> list[list]:
    return IAP


# ---------------------------------------------------------------------------
# Audio (65)
# ---------------------------------------------------------------------------
AUDIO_USAGE_RE = re.compile(
    r'(\d+): \{"label": "([^"]+)", "status": "([^"]+)"')
# IDs effectivement atteignables par le code Godot : appels directs,
# musiques de scène, armes, morts d'ennemis, modules à bouton et surtout
# `audio_events` de GameController / BossController / EnemySystem.
# Restent hors circuit : 39 (incertain) et 62 (aucune référence dans l'APK).
CURRENT_PLAYED = set(range(1, 66)) - {39, 62}
CURRENT_AUDIO = {
    1: "joué à l'obtention de WINNER et à la sélection d'une carte",
    41: "joué par DetailsScreen (musique de l'écran details)",
    26: "module 55 (Nuke)",
    38: "module 56 (Heal)",
    56: "module 57 (Call)",
    58: "joué par GameScreen : variante de niveau (niveau % 3 = 2, intro)",
    60: "joué par GameScreen : variante de niveau (niveau % 3 = 1, boucle)",
    61: "joué par GameScreen : variante de niveau (niveau % 3 = 1, intro)",
    62: "inutilisé : aucune référence dans l'APK",
    63: "module 60 (Railgun)",
    64: "module 61 (Canon à plomb)",
    65: "module 62 (Bobine Tesla)",
}


def build_sounds() -> list[list]:
    source = (ROOT / "scripts" / "audio" / "audio_catalog.gd").read_text(encoding="utf-8")
    usage = {int(match.group(1)): (match.group(2), match.group(3))
             for match in AUDIO_USAGE_RE.finditer(source)}
    rows = []
    for sound in load_json("sounds.json")["sounds"]:
        index = int(sound["index"])
        label, status = usage.get(index, ("—", "non documenté"))
        current = CURRENT_AUDIO.get(
            index,
            "référencé" if index in CURRENT_PLAYED else "non référencé statiquement",
        )
        rows.append([
            index, sound["name"], sound["file"],
            "musique" if sound.get("music") else "effet",
            label, status, current,
        ])
    return rows


# ---------------------------------------------------------------------------
# Textures (205)
# ---------------------------------------------------------------------------
def build_textures() -> list[list]:
    textures = load_json("textures.json")["textures"]
    rows = []
    for texture_id in sorted(textures, key=lambda value: int(value)):
        data = textures[texture_id]
        sprite = data.get("sprite") or {}
        directory = str(sprite.get("dir", "")) if sprite else ""
        frames = int(sprite.get("frames", 0)) if sprite else 0
        present = bool(directory) and (SPRITES / directory).is_dir()
        rect = data.get("rect") or {}
        rows.append([
            texture_id, data.get("name", ""),
            rect.get("w", ""), rect.get("h", ""), frames,
            directory, "oui" if present else "non",
        ])
    return rows


# ---------------------------------------------------------------------------
# Textes (143 clés EN/FR/RU)
# ---------------------------------------------------------------------------
def build_texts() -> list[list]:
    default = TEXTS.get("default", {})
    french = TEXTS.get("fr", {})
    russian = TEXTS.get("ru", {})
    rows = []
    for key in sorted(default):
        rows.append([key, default[key], french.get(key, ""), russian.get(key, "")])
    return rows


# ---------------------------------------------------------------------------
# Symboles (289)
# ---------------------------------------------------------------------------
def build_symbols() -> list[list]:
    symbols = load_json("symbols.json")["symbols"]
    rows = []
    for symbol in symbols:
        size = symbol.get("size")
        if isinstance(size, dict):
            size_text = (f"{size.get('w', '')}x{size.get('h', '')}"
                         if size else "")
        elif isinstance(size, (list, tuple)) and len(size) >= 2:
            size_text = f"{size[0]}x{size[1]}"
        else:
            size_text = ""
        rows.append([
            symbol.get("index", ""), symbol.get("kind", ""),
            symbol.get("frames", 0), size_text,
        ])
    return rows


def main() -> None:
    as3_rows = build_as3_classes()
    write_csv("as3-classes.csv",
              ["fichier", "package", "classe", "categorie", "statut",
               "equivalent_godot", "note"], as3_rows)
    write_csv("objects.csv",
              ["objet", "categorie", "statut", "equivalent_godot", "note"],
              build_objects())
    write_csv("scenes.csv",
              ["scene", "noeuds", "route_actuelle", "statut", "ecarts"],
              build_scenes())
    write_csv("modules.csv",
              ["type", "nom_en", "nom_ru", "premium", "prix_niveau_1",
               "hp_niveau_1", "role", "niveaux_catalogue", "statut", "note"],
              build_modules())
    write_csv("enemies.csv",
              ["profil", "taille_role", "classe_as3", "role", "bounds",
               "pv", "statut", "ecarts"], build_enemies())
    write_csv("achievements.csv",
              ["nom", "description", "cible", "declencheur", "statut", "note"],
              build_achievements())
    write_csv("iap.csv",
              ["produit", "type_module", "niveau", "prix", "categorie",
               "statut", "note"], build_iap())
    write_csv("sounds.csv",
              ["id", "classe", "fichier", "type", "usage_original",
               "statut_catalogue", "lecture_actuelle"], build_sounds())
    write_csv("textures.csv",
              ["id", "nom", "largeur", "hauteur", "frames", "sprite_dir",
               "sprite_present"], build_textures())
    write_csv("texts.csv", ["cle", "en", "fr", "ru"], build_texts())
    write_csv("symbols.csv", ["index", "type", "frames", "taille"],
              build_symbols())

    print(f"{len(as3_rows)} classes AS3")
    print(f"{len(build_objects())} objets")
    print(f"{len(build_scenes())} scènes")
    print(f"{len(build_modules())} modules")
    print(f"{len(build_sounds())} sons")
    print(f"{len(build_textures())} textures")
    print(f"{len(build_texts())} textes")
    print(f"{len(build_symbols())} symboles")


if __name__ == "__main__":
    main()
