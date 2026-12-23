# Limitations restantes

Version **0.10.0**, état au **20 décembre 2026**. Cette liste empêche
de transformer une absence de test en validation.

## 1. Validation impossible dans cet environnement

1. **Android physique** : `adb devices` vide, aucun émulateur utilisable,
   `HypervisorPresent=False`. Installation, tactile, paysage, interruptions,
   arrière-plan, reprise, mémoire, chauffe et performances Android n'ont pas
   été testés.
2. **Vidéo de gameplay originale** : aucune séquence fournie. Les timings,
   trajectoires, animations, difficulté et équilibrage ne peuvent pas être
   comparés image par image ou temporellement.
3. **APK original en exécution** : les données et classes AS3 sont extraites,
   mais l'APK n'a pas été rejoué sur un appareil de référence.
4. **Écoute audio** : les 65 MP3 sont présents et catalogués, mais aucune
   écoute intégrale ni mesure de volume/boucle n'a été faite.
5. **Signature de production** : l'APK release et l'AAB présents utilisent
   un certificat de test `CN=Galaxy Siege 3 Reconstruction` ; l'exe Windows
   n'est pas signé et aucun APK debug n'est présent.

## 2. Tests non réalisés

6. **Session humaine complète** : menu → hangar → carte → partie → récompense
   → sauvegarde → fermeture n'a pas été jouée manuellement d'un bout à l'autre.
7. **128 parties manuelles** : les niveaux sont audités par configuration et
   victoire par projectile ; aucun n'a été terminé à la main. Les télégraphes
   et effets des rôles d'ennemis (rapide, résistant, distance, soutien) et de
   la phase 3 (fureur, récupération exposée, ciblage distant, surcharge) ainsi
   que les paliers, zones télégraphiées et fenêtres de vulnérabilité du boss
   sont vérifiés logiquement mais ni regardés en capture ni joués manuellement.
8. **Tous les clics** : les zones sont testées et les captures montrent les
   écrans, mais chaque bouton n'a pas été cliqué manuellement.
9. **Contrôles Windows** : clavier/souris non pilotés manuellement ; aucun
   gamepad testé.
10. **Performances** : FPS, mémoire, CPU/GPU, chauffe et batterie non
    instrumentés, sur Windows comme sur Android.
11. **Validation Play Store** : l'AAB présent n'a pas été soumis ; signature
    sans horodatage.

## 3. Différences fonctionnelles avec l'original

12. IAP, paquets de cristaux, publicité récompensée et classement Google Play
    absents ; modules premium visibles mais non achetables.
13. Couverture EN/FR/RU : tous les écrans sont localisés par 386 libellés UI
    (`Data/ui_texts.json`), 101 libellés UX (`Data/ux_texts.json`) et 143 textes
    de données par langue. Au premier lancement, l'écran `language_select`
    précède l'accueil et enregistre la langue choisie, utilisée par le tutoriel
    et tout le jeu. La sélection clavier, manette, souris et tactile avec
    focus visible est couverte par `--verify-screens` (683 contrôles) sur tous
    les écrans. L'audit strict dessine chaque écran dans les trois langues
    (largeur bornée, texte dans le cadre, sans troncature ni collision) et
    exige que les 386 clés soient couvertes dans chaque langue (textes émis
    par les scénarios et, pour les libellés d'aide ou de repli non affichés,
    leurs helpers de dessin réels ; détail dans `docs/TECHNICAL.md`). Limite :
    ces contrôles automatiques ne remplacent pas une relecture par des
    locuteurs natifs ni un test sur un appareil réel.
14. Le retour de `winroom` ouvre le hangar au lieu de fermer les scènes ; le
    reset final de la progression est bien appliqué et persisté.
15. Intérieurs du boss, certaines frames, animations et timings ne sont pas
    comparés à une vidéo originale ; les rayons et le bras sont alignés sur
    l'AS3, mais l'oscillation des faisceaux reste approchée (période
    ~177 frames, timeline d'origine non rejouée) ; la collision sur le faisceau
    visible, un seul module par impact et la recharge de 36 frames par faisceau
    et par cible sont testés.
16. Textes et overlays d'interface calés sur captures, sans pixel-diff des
    overlays ; la comparaison statique des 11 routes porte 10 écarts connus
    bornés (coins vifs sur hangar, carte, trophées, atelier et menu principal, panneau
    boutique rétréci et bouton restaurer masqué, bouton langue FR encadré,
    boutons inertes masqués et retour encadré dans records, HUD `level1`, et
    planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les
    décors de carte, trophées, boutique, réglages, atelier et jeu ; `winroom` reste
    sous les seuils).
17. Notifications Android non testées sur appareil réel.
18. Les écrans `details` et `records` sont livrés (fiche planète, records
    locaux, musique 41 jouée) ; seuls le classement et la soumission Google
    Play restent absents, hors priorité sans publication.
19. Environnements de niveau (astéroïdes, turbulence, gravité) : logique,
    timings, dégâts, poussée, attraction et HUD EN/FR/RU testés hors moteur
    graphique et sur canevas strict ; aucun test sur appareil réel, aucune
    capture visuelle regardée dans cette passe et aucune session humaine pour
    valider l'intensité (0,75–1,25) ou le ressenti des rochers et des rafales.
    Le cycle d'attribution est déterministe et non aléatoire par partie.
19 bis. Export/import de sauvegarde (19 décembre 2026) : format texte avec empreinte SHA-256 tronquée (non authentifiée)
    SHA-256, import transactionnel, `.bak` et interface Réglages testés en
    headless ; la copie/lecture réelle du presse-papiers Android et la
    restauration après arrêt du processus ne sont pas validées sur appareil.
19 ter. Audio polyphonique : pool 16 voix / 3 par identifiant testé en
    headless ; aucune écoute intégrale ni mesure de niveau sur téléphone.
19 quater. **Licences et dépôt public** : le dépôt distant est public et
    l'historique Git conserve encore `apk-work/`, `apk2-work/`,
    `space-arena-assets/`, les APK/outils et les assets hérités. Depuis le
    22 décembre 2026, ces dossiers d'étude ne sont plus suivis par Git (copies
    locales hors dépôt, `.gitignore`), 37 sprites top-level non référencés et
    210 dossiers décompilés jamais chargés (293 PNG) sont supprimés de
    `assets/`, et l'atlas de police bitmap Walibi est remplacé par Days One
    (OFL 1.1). Le 22 décembre 2026, 15 PNG (tuiles, décors d'étoiles, replis 1x
    des planètes) sont remplacés par des créations originales et 3 planètes HD
    déjà IA sont reclassées. Le 23 décembre 2026, les 53 PNG de boutons HD et
    leur manifeste sont remplacés par des créations originales à coins vifs
    (`tools/build_original_buttons.py`). Il reste **822 fichiers hérités** dans
    `assets/` (463 PNG décompilés, 359 PNG HD) ; les **13 JSON `Data/`** ont été reformulés
        dans le schéma projet (`reborn.*`, 0 dérivé listé).
        `tools/check_export_hygiene.py --strict` échoue tant que ces restes et
        l'historique ne sont pas réglés. Les presets excluent les dossiers d'étude.
        Aucune version distribuable 100 % propre n'existe : remplacer les restes et
        réécrire l'historique. Voir `docs/COMMERCIAL_READINESS.md`. Les builds déjà produits
    avant cette passe ne contiennent pas les nouveaux correctifs ; ne pas les
    republier.

## 4. Approximations techniques

21. Terrain procédural Godot (fBm) ≠ Perlin Flash exact.
22. RNG AS3 : variantes A/B de débordement uint non confirmées ; niveaux 2–10
    calculés avec la variante B.
23. Intérieurs de boss et certaines frames non comparés ; le terrain reste
    fBm et le rendu dynamique n'est pas comparé.
24. `GlowFilter` Flash approximé par shader.
25. Conteneur de module : type exact incertain, tirage `AwardRecord`.
26. 3 textures sans sprite (`NoImagePic` ×2, libellé fuel) et 1 animation sans
    sprite sont des avertissements de données.
27. 293 PNG de 210 dossiers de clips hors registre ont été supprimés le
    22 décembre 2026 ; 473 PNG décompilés restent dans `assets/sprites/decompiled/`
    (428 chargés par les registres ou littéraux, l'atlas Days One et 44 fichiers
    de dossiers encore référencés).
28. 402 entrées `HISTORY:*` exclues.

## 5. Audio non exercé

29. Le son 1 est joué avec l'animation de trophée et le son 41 avec `details`.
30. 1 son incertain : 39 (téléportation).
31. 1 musique inutilisée : 62 ; 58/60/61 sont désormais câblées dans
    `GameScreen` selon `niveau % 3`.
32. Aucune preuve d'absence de coupure/superposition anormale à l'oreille.

## 6. Avertissements techniques de sortie

33. Depuis le 15 décembre 2026, `--verify-game`, `--verify-audio` et
    `--verify-enemies` ne signalent plus d'instance ObjectDB, de RID ni de
    ressource restante à la sortie ; les contrôleurs, effets et lectures
    audio sont libérés.
34. `--verify-screens` ne signale pas d'instance ObjectDB : les écrans de test
    sont libérés par `free()`.
35. Les mesures FPS, mémoire, chauffe et batterie ne sont pas instrumentées ;
    un lancement normal n'a pas été profilé.
36. Les tests headless ne mesurent ni FPS ni mémoire.
37. La comparaison statique stricte courante (20 décembre 2026, `strict: true`)
    compare l'image entière : 11/11 scènes (`ok`/`rawOk`), dont 2 sous les
    seuils et 10 écarts connus bornés (coins vifs sur hangar, carte, trophées,
    atelier et menu principal, panneau boutique rétréci, VENDRE décalé et bouton restaurer masqué, bouton
    langue FR encadré, boutons inertes masqués et retour encadré dans records,
    HUD `level1`, planètes de carte et de fiche régénérées par IA, et planètes de fond `Space_p1/p2/p3` régénérées par IA le 20 décembre 2026 dans les
    décors de carte, trophées, boutique, réglages, atelier et jeu), et **0 zone ignorée**.
    Le garde-fou `tools/check_visual_guard.py` vérifie la fraîcheur du rapport,
    `ok`/`rawOk`, recalcule les métriques et borne les écarts connus ; si un rapport non strict
    réintroduisait des zones, il faudrait qu'elles restent limitées aux quatre
    scènes portrait connues (`hangar`, `mapScene`, `shop`, `level1`) et à 5 %
    maximum de l'image. Aucun test ne valide un visage ou un cadre dans une
    telle zone.
38. Les scripts de test ne sont plus préchargés par `main.gd` (chargement
    paresseux uniquement en CLI) et sont exclus des presets release Windows et
    AAB ; le build Windows release du 16 décembre 2026 en est dépourvu.

## 7. Différences Windows / Android

39. La version Android n'a pas été exécutée : aucune conclusion sur la
    stabilité, le tactile, l'orientation ou la mémoire ne peut être tirée de
    la version Windows.
40. Les contrôles tactiles sont dessinés et testés en logique, mais leur
    comportement sur un écran tactile réel est inconnu.
41. L'APK et l'AAB présents ont une identité de test ; l'installation et la
    mise à jour d'une version de production ne sont pas validées.

## 8. Conséquence

Ces limites empêchent une déclaration de conformité totale. La version
Windows `0.10.0` est stable au niveau testé ; la version Android est un
artefact construit et vérifié statiquement, pas un portage validé en
exécution.
