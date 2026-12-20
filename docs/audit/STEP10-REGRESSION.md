# Non-régression — étape 10

Version 0.10.0-step10. Les commandes ci-dessous ont été exécutées depuis la
racine du projet avec Git Bash et le binaire Godot 4.7.2 fourni.

> **Photo historique de l'étape 10.** Les compteurs de ce rapport (972) ne
> sont pas l'état courant ; voir `TECHNICAL.md` §4 et
> `COMPARAISON-ORIGINAL-RECONSTRUCTION.md` §13 pour le total courant
> (15 suites, 5 021 contrôles au 19 décembre 2026).

```bash
GODOT="${GODOT:-godot}"
```

## 1. Suites logiques

| Suite | Contrôles | Échecs | Preuve / remarque |
| --- | ---: | ---: | --- |
| `--verify-data` | 12 JSON | 0 | 205 textures, 65 sons, 0 référence non résolue |
| `--verify-ship` | 160 | 0 | modules, grille, sauvegarde, catalogue |
| `--verify-hangar-ui` | 26 | 0 | zones, drag, conteneur, lancement |
| `--verify-game` | 216 | 0 | combat, boss, objectif, récompenses |
| `--verify-enemies` | 247 | 0 | vagues, tailles, espion, base |
| `--verify-audio` | 84 | 0 | catalogue, bus, transitions |
| `--verify-generators` | 72 | 0 | générateurs déterministes |
| `--verify-progress` | 149 | 0 | progression, trophées, sauvegarde transactionnelle |
| `--verify-screens` | 18 | 0 | trois routes, menu, trophées, `winroom` |
| **Total** | **972** | **0** | plus le contrôle des 12 JSON |

`--verify-progress` écrit cinq `ERROR: Parse JSON failed` : ce sont les
fixtures de corruption intentionnelle. Le code de sortie reste 0 et le rapport
`docs/renders/progress/verify-report.json` indique `"ok": true`.

Avertissements de sortie connus, non comptés comme échecs :

- `--verify-game` : 212 instances ObjectDB et 5 ressources, fixtures de test ;
- `--verify-audio` : 52 instances ObjectDB et 5 ressources, fixtures audio ;
- `--verify-screens` : 6 instances ObjectDB, écrans libérés avec `free()`.

## 2. Niveaux

```bash
"$GODOT" --headless --path . -- --audit-levels
```

Résultat : **128/128 niveaux**, **0 échec**, **2 048 contrôles** agrégés
(`128 × 16`, dont les 5 contrôles de phase 3 par niveau : rôles assignés,
paliers du boss, télégraphes, vulnérabilité et récompense adaptée), avec une
sonde comportementale par niveau : franchissement réel des paliers 2 et 3,
vague de 3 zones télégraphiées 46 images, impact, vulnérabilité 72 images avec
faisceaux, rayons et parties figés, reprise, victoire par projectile et
récompense de base + 2 paliers créditée une seule fois. Le rapport est
`docs/audit/levels.json` ; la grille lisible est `docs/audit/LEVELS.md`. La
victoire est provoquée par un projectile réel sur chaque niveau, pas seulement
par un appel direct à `win()`.

## 3. Comparaison statique

La comparaison stricte `python tools/compare_renders.py --godot build/renders --strict --threshold-pct 0.2`
donne `report.ok = true`, `rawOk = true`, 1 scène sous les seuils et 10 écarts
connus bornés (coins vifs sur hangar, carte, trophées, atelier et menu principal,
panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, bouton langue FR encadré,
boutons inertes masqués et retour encadré dans records, HUD `level1`, et planètes de fond
`Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les décors de carte,
trophées, boutique, réglages, atelier et jeu ; `winroom` reste sous les seuils). Le contrôle Godot
`--render-screens=build/renders --verify-screens-compare` sort en code 0 avec
tous les écrans comparés OK. Voir `TECHNICAL.md` §4 et `audit/VISUAL.md` pour
le tableau des métriques. Cette mesure porte sur les rendus statiques, pas
sur les animations ni sur le rendu Android.

## 4. Binaire Windows

```bash
build/windows/GalaxySiege3.exe -- --main-menu --capture-ui=C:/.../menu.png
build/windows/GalaxySiege3.exe -- --trophies --capture-ui=C:/.../trophies.png
build/windows/GalaxySiege3.exe -- --winroom --capture-ui=C:/.../winroom.png
build/windows/GalaxySiege3.exe -- --hangar --capture-ui=C:/.../hangar.png
build/windows/GalaxySiege3.exe -- --map --capture-ui=C:/.../map.png
build/windows/GalaxySiege3.exe -- --shop --capture-ui=C:/.../shop.png
build/windows/GalaxySiege3.exe -- --settings --capture-ui=C:/.../settings.png
build/windows/GalaxySiege3.exe -- --game --capture-ui=C:/.../game.png
```

Chaque lancement a terminé avec le code 0 et a produit une capture non vide.
Le séparateur `--` est nécessaire pour les arguments utilisateur d'un
exécutable exporté ; sans lui, Godot les ignore.

Résolutions vérifiées sur le menu : **1280×720**, **800×600**,
**1920×1080**. À l'époque de cette photo, le stage 820×480 était agrandi
uniformément et centré. Depuis le 5 décembre 2026, `StageLayout` remplit toute
la largeur sur les formats proches du 16:9 ; voir `docs/audit/WINDOWS.md` et
`docs/TECHNICAL.md` §2.

Propriétés du fichier :

```
FileVersion    0.10.0.0
ProductVersion 0.10.0.0
```

Les anciennes captures 0.9 versionnées sont dans `docs/audit/captures/` sous
les noms `windows-*-090.png` ; les captures de travail de `build/validation/`
ne sont pas conservées.

## 5. Android — contrôles statiques

| Contrôle | Résultat |
| --- | --- |
| `aapt dump badging` | `versionName=0.10.0`, `versionCode=1000`, `minSdk=24`, `targetSdk=36` |
| architectures | `arm64-v8a`, `armeabi-v7a` |
| `apksigner verify` | schéma v2 valide, un signataire |
| certificat | `CN=Galaxy Siege 3 Reconstruction`, test uniquement |
| `bundletool validate` | code 0 |
| `jarsigner -verify` | signature vérifiée, certificat auto-signé, pas d'horodatage |
| textures | **804 `.ctex`** |
| `Data/levels.json` | SHA-256 `2f6faaaac12ac033c82a07a7c8201e97b83fbbcd47b2a8c71e8fe366c6bdec52` |
| contenu interdit | aucun `docs/`, `build/`, `apk-work/`, `android/`, `tools/` ou secret |

## 6. Tests non exécutés

- installation et lancement Android sur appareil/émulateur ;
- tactile, paysage, bouton Retour, pause/reprise, mort du processus ;
- mesures FPS/mémoire/chauffe/batterie Windows et Android ;
- session humaine complète et 128 parties manuelles ;
- écoute intégrale des 65 MP3 ;
- comparaison temporelle avec une vidéo originale.

Ces absences sont des limites de validation, pas des succès déduits.


