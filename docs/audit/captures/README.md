# Captures Windows de validation

Les captures `step10/` ont été produites avec l'exécutable Windows
`0.10.0.0` et un profil isolé (`APPDATA` temporaire), puis inspectées.

| Fichier | Route / condition |
| --- | --- |
| `main-menu.png` | `--main-menu`, 1280×720 |
| `main-menu-800x600.png` | `--resolution 800x600`, menu |
| `main-menu-1920x1080.png` | `--resolution 1920x1080`, menu |
| `startup-default.png` | lancement sans route, menu par défaut |
| `trophies.png` | `--trophies`, profil sans trophée |
| `winroom.png` | `--winroom`, profil isolé |
| `hangar.png` | `--hangar`, profil isolé |
| `map.png` | `--map`, profil isolé |
| `shop.png` | `--shop`, profil isolé |
| `settings.png` | `--settings`, profil isolé |
| `game.png` | `--game`, profil isolé |
| `recovery-hangar.png` | hangar après corruption du JSON principal et récupération `.bak` |

Les captures 0.9.0 restent dans les fichiers historiques de ce dossier
(`windows-*-090.png`). Les copies de travail de `build/validation/` ne sont
pas conservées ; les captures versionnées de l'étape 10 sont dans `step10/`.

Les captures prouvent l'affichage et l'absence de crash au moment du rendu ;
elles ne remplacent ni un parcours manuel, ni un test tactile Android, ni une
mesure de performance.
