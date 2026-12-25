# Analyse graphique — Ressources et poids

Source : `docs/asset-weight-report.json` (23 décembre 2026), vérifié par recomptage sur `assets/` le 24 décembre 2026.

## Constats

- `assets/` : **1 193 fichiers**, **194 425 898 o** (185,4 Mio), hors `.import`.
- **PNG = 91,0 % des octets** (1 118 fichiers, 176 984 801 o) ; MP3 = 6,9 % (65 fichiers, 13,4 Mo) ; WebP = 1,9 % (2 fichiers, 3,6 Mo).
- **Dossier le plus lourd** : `assets/sprites/` racine (141 fichiers, 150,7 Mo, **77,5 %**). Viennent ensuite `hd/` (9,9 %), `audio/` (6,9 %), `vfx/` (3,3 %).
- **Top 15** : 73 566 395 o, **37,8 %** des assets. Les 10 `fuellevel*.png` pèsent à eux seuls 42,0 Mo (**21,6 %**). Les 3 nébuleuses 4096×4096 = 20,0 Mo.
- **Licences** : 298 créations/projet (24,98 % des fichiers, **84,15 % des octets**) ; 73 fichiers CC0/OFL (6,12 %, 10,25 %) ; **822 fichiers hérités MyPlayYard** (68,9 % des fichiers, **5,6 % des octets**).
- **Doublons exacts** : 19 groupes, 55 fichiers, 493 638 o gaspillés (482,1 Kio). **Candidats non référencés** : 60 fichiers, 1,7 Mo (surtout `assets/sprites/turrets/`). **Références dynamiques résolues** : 87 fichiers, 74,4 Mo.
- **Données de jeu** : 18 JSON racine (650 607 o) + 11 JSON UI (5 626 o) = 29 fichiers, 656 233 o.
- **Sons** : 65 MP3 (47 effets, 18 musiques), 13,4 Mo, CC0. **Textures** : 1 118 PNG, 300,6 M pixels ; 1,2 Go si tout était décodé en RGBA.
- **Binaires mesurés** : AAB Reborn courant 160 714 551 o (153,3 Mio, code 1010, SHA-256 `322ec5fa…`) ; APK universel Reborn 256 978 677 o (non régénéré) ; exe Windows `build/windows/GalaxySiege3.exe` 123 493 184 o. AAB courant : assets 101,8 Mio, natif 48,1 Mio, dex 1,7 Mio.
- **Dossiers de développement exclus** : 6,07 milliards d'octets (5,65 Gio), surtout `build/` 3,1 Gio, `android/` 1,6 Gio, `tools/` 292,7 Mio, `docs/` 140,2 Mio.

## Risques

1. **Licence** : les 822 PNG hérités bloquent toujours une distribution publique, même s'ils ne pèsent que 5,6 % des octets.
2. **Poids des images** : 4 PNG de carburant et aimants de 1024×1024 répètent le même poids (4,2 Mo chacun) ; une conversion ou un atlas réduirait le téléchargement.
3. **Faux positifs de non-référence** : les 60 candidats ne doivent pas être supprimés sans test de rendu.

## 4 idées de graphiques

1. **Donut des octets par extension** (PNG 91 %, MP3 6,9 %, WebP 1,9 %, autres 0,2 %).
2. **Barres horizontales des dossiers** (`assets/sprites/` racine 150,7 Mo contre `hd/` 19,2 Mo, `audio/` 13,4 Mo…).
3. **Barres empilées fichiers vs octets par licence** : montre le contraste 68,9 % des fichiers hérités pour 5,6 % des octets.
4. **Barres du top 15** avec regroupement des 10 `fuellevel*.png` (42,0 Mo, 21,6 %).
