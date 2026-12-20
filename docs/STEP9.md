# Étape 9 — audit final, fidélité et validation globale

**Version auditée : `0.9.0-step9`** — Godot 4.7.2.stable — 1er décembre 2026.

## 1. Statut de validation

**Validation globale : partielle, pas totale.**

La reconstruction Windows est jouable, les systèmes principaux sont couverts
par des tests reproductibles, les 128 niveaux se chargent et se configurent,
et les conditions de victoire/défaite ont été exercées. En revanche, la
validation Android physique est **absente**, plusieurs écrans de l'APK
original ne sont pas reproduits, l'IAP ne l'est pas, et une session humaine complète n'a pas été jouée.
Les niveaux 11–20 des armes sont désormais calculés et proposés ; ils restent
à valider sur appareil.

Le projet n'est donc **pas déclaré entièrement conforme** à l'APK original.
Les différences et impossibilités de vérification sont listées explicitement
dans [`audit/LIMITATIONS.md`](audit/LIMITATIONS.md) et la synthèse est dans
[`audit/BALANCE.md`](audit/BALANCE.md).

## 2. Ce qui a été réellement exécuté

| Contrôle | Résultat |
| --- | --- |
| Suite logique complète | **939 vérifications, 0 échec** |
| Données | **12 JSON**, **0 référence non résolue** |
| Niveaux | **128/128** audités, **0 échec**, victoire par projectile réel |
| Vérifications de niveau | **1 408** contrôles agrégés (`128 × 11`) |
| Comparaison statique | **11/11** scènes sous les seuils de différence |
| Windows | exe autonome lancé, captures hangar/jeu/carte/boutique/réglages, plein écran et 3 résolutions |
| Sauvegarde Windows | profil valide relu, profil neuf chargé, corruption récupérée depuis `.bak` |
| Android | APK/AAB construits, manifeste et signature contrôlés ; **aucune installation réelle** |
| Erreurs de script | aucune dans les suites finales et l'audit des niveaux |

Les 939 vérifications se répartissent ainsi : données de vaisseau 160, hangar
26, jeu 216, ennemis 247, audio 84, générateurs 72 et progression 134. Les
12 fichiers JSON sont un contrôle de données séparé.

## 3. Corrections effectuées pendant l'audit

1. **Impact sur un bouclier** : `GameController` appelait `module.stat()` sur
   un `GameShipModule`, qui n'expose pas cette méthode. L'impact produisait
   une erreur d'exécution et privait le bouclier de son effet visuel. Le code
   utilise désormais `module.weapon_range`, avec un test de régression
   (« impact bouclier via contrôleur » et « effet de bouclier créé »).
2. **Récupération `.bak` non persistante** : le profil était bien rechargé,
   mais le fichier principal corrompu restait sur disque. La récupération
   réécrit maintenant le principal de façon atomique **sans remplacer le
   `.bak` valide**. Le test de progression vérifie le principal réparé et le
   secours conservé.
3. **Fuite de l'outil d'audit** : les 128 contrôleurs laissaient leurs modules
   et tourelles former des cycles `RefCounted`. `GameController.cleanup()`
   coupe maintenant le signal d'état et les cycles module ↔ tourelle ; l'audit
   se termine sans avertissement ObjectDB.

La liste détaillée, les priorités et les preuves figurent dans
[`audit/ANOMALIES.md`](audit/ANOMALIES.md).

## 4. Différences importantes non résolues

- écrans `details` et `recordsRoom` partiels (route et scène présentes,
  fiche de planète et records locaux incomplets) ; `mainMenu`, `winroom`,
  `trophyRoom` et `craft` sont routés.
- modules premium visibles mais non achetables, paquets de cristaux absents ;
- niveaux 11–20 des armes désormais proposés, avec des valeurs calculées
  depuis le modèle AS3 à valider sur appareil ;
- trophées enregistrés mais écran/raccordements incomplets ;
- sélecteur de langue EN/FR/RU présent dans le menu et les réglages (depuis, réglages, tutoriel et locale système) ;
  couverture des libellés encore partielle ;
- plusieurs approximations graphiques et de trajectoires de boss ;
- aucune vidéo de gameplay original fournie, donc timings, difficulté,
  trajectoires et animations runtime non comparés image par image ;
- **aucun appareil Android ni émulateur disponible** : installation, tactile,
  paysage, interruptions, reprise, consommation et performances non testés.

## 5. Livrables

Les douze livrables sont indexés dans [`audit/README.md`](audit/README.md) :

- [`audit/FUNCTIONS.md`](audit/FUNCTIONS.md) — audit fonctionnel ;
- [`audit/LEVELS.md`](audit/LEVELS.md) — grille des 128 niveaux ;
- [`audit/levels.csv`](audit/levels.csv) et [`audit/levels.json`](audit/levels.json) — données de la grille ;
- [`audit/VISUAL.md`](audit/VISUAL.md) — comparaison visuelle ;
- [`audit/GAMEPLAY.md`](audit/GAMEPLAY.md) — comparaison du gameplay ;
- [`audit/RESOURCES.md`](audit/RESOURCES.md) — graphismes et audio ;
- [`audit/WINDOWS.md`](audit/WINDOWS.md) — tests Windows ;
- [`audit/ANDROID.md`](audit/ANDROID.md) — tests Android et blocages ;
- [`audit/ANOMALIES.md`](audit/ANOMALIES.md) — anomalies corrigées et restantes ;
- [`audit/LIMITATIONS.md`](audit/LIMITATIONS.md) — limitations ;
- [`audit/RELEASE.md`](audit/RELEASE.md) — versions finales et hashes ;
- [`TECHNICAL.md`](TECHNICAL.md) — architecture, reproductibilité et qualité ;
- [`audit/BALANCE.md`](audit/BALANCE.md) — bilan général.

## 6. Version et reproductibilité

La version `0.9.0-step9` correspond aux sources de ce dossier, aux rapports
ci-dessus et aux artefacts décrits dans [`audit/RELEASE.md`](audit/RELEASE.md).
Le commit Git final est celui qui contient ces fichiers ; son hash exact est
donné dans le compte rendu de livraison.

Les commandes de test et d'export sont documentées dans
[`TECHNICAL.md`](TECHNICAL.md). Les exports Android sont signés avec le
certificat de **test** Android (`CN=Android Debug`), pas avec une identité de
production Google Play. L'exécutable Windows n'est pas signé.

