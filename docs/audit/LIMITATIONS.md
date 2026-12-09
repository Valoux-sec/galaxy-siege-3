# Limitations restantes

Version **0.10.0-step10**. Cette liste empêche de transformer une absence de
test en validation.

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
4. **Écoute audio** : les 62 MP3 sont présents et catalogués, mais aucune
   écoute intégrale ni mesure de volume/boucle n'a été faite.
5. **Signature de production** : l'APK release/debug et l'AAB courant
   utilisent un certificat de test `CN=Galaxy Siege 3 Reconstruction` ; l'exe
   Windows n'est pas signé.

## 2. Tests non réalisés

6. **Session humaine complète** : menu → hangar → carte → partie → récompense
   → sauvegarde → fermeture n'a pas été jouée manuellement d'un bout à l'autre.
7. **128 parties manuelles** : les niveaux sont audités par configuration et
   victoire par projectile ; aucun n'a été terminé à la main.
8. **Tous les clics** : les zones sont testées et les captures montrent les
   écrans, mais chaque bouton n'a pas été cliqué manuellement.
9. **Contrôles Windows** : clavier/souris non pilotés manuellement ; aucun
   gamepad testé.
10. **Performances** : FPS, mémoire, CPU/GPU, chauffe et batterie non
    instrumentés, sur Windows comme sur Android.
11. **Validation Play Store** : l'AAB courant n'a pas été soumis ; signature
    sans horodatage.

## 3. Différences fonctionnelles avec l'original

12. `details` n'a qu'un bouton retour (fiche et musique 41 absentes) ; `records`
    affiche des records locaux partiels. `mainMenu`, `trophyRoom`, `winroom` et
    `craft` sont routés.
13. Reset final de `winroom` : appliqué dès l'affichage et persisté
    immédiatement, avec conservation des trophées ; le retour ouvre le hangar
    au lieu de fermer les scènes comme l'AS3.
14. IAP et paquets de cristaux absents ; modules premium visibles mais non
    achetables.
15. Niveaux 11–20 proposés pour les armes 10/15/30 ; leurs statistiques sont
    calculées avec le modèle AS3, pas encore validées sur appareil.
16. Animations de trophées (auto-scroll, étoiles, son de révélation) et
    notifications Android non reproduites.
17. Langues EN/FR/RU présentes ; le sélecteur existe, mais la couverture et la
    persistance restent partielles.
18. Navigation de carte continue implémentée et testée en headless, mais non
    validée sur appareil tactile.
19. Textes et overlays d'interface calés sur captures, sans pixel-diff.
20. Le retour de `winroom` ouvre le hangar au lieu de fermer les scènes.

## 4. Approximations techniques

21. Terrain procédural Godot (fBm) ≠ Perlin Flash exact.
22. RNG AS3 : variantes A/B de débordement uint non confirmées ; niveaux 2–10
    calculés avec la variante B.
23. Intérieurs de boss, certaines frames et trajectoires de faisceaux/rayons
    approximés.
24. `GlowFilter` Flash approximé par shader.
25. Conteneur de module : type exact incertain, tirage `AwardRecord`.
26. 3 textures sans sprite (`NoImagePic` ×2, libellé fuel) et 1 animation sans
    sprite sont des avertissements de données.
27. 261 frames de clips hors registre sont conservées mais non utilisées.
28. 402 entrées `HISTORY:*` exclues.

## 5. Audio non exercé

29. 2 sons confirmés mais incomplets : 1 (animation de trophée absente) et
    41 (fiche `details` non reconstruite).
30. 1 son incertain : 39 (téléportation).
31. 1 musique inutilisée : 62 ; 58/60/61 sont désormais câblées dans
    `GameScreen` selon `niveau % 3`.
32. Aucune preuve d'absence de coupure/superposition anormale à l'oreille.

## 6. Avertissements techniques de sortie

33. `--verify-game` signale 56 RID `CanvasItem`, 362 instances ObjectDB et 9
    ressources à la sortie ; l'audit 128 RID et 130 ObjectDB ; ces instances
    proviennent des contrôleurs et fixtures des suites.
34. `--verify-screens` et `--verify-map-nav` signalent encore 4 ObjectDB
    chacune ; aucun écran n'est totalement exempt.
35. Ces fuites sont mesurées à la sortie des suites ; aucune fuite longue
    durée n'a été mesurée.
36. Les tests headless ne mesurent ni FPS ni mémoire.
37. La comparaison statique exclut 3,9 à 4,7 % de l'image sur les quatre
    scènes à portrait (`hangar`, `mapScene`, `shop`, `level1`) ; `raw` et
    `rawOk` conservent l'écart (~2 % de pixels > 16), mais aucun test ne
    valide le visage ou le cadre dans cette zone.
38. Les scripts de test sont préchargés par `main.gd` et compilés dans les
    exports de release ; ils ne sont pas exposés dans l'interface, mais
    alourdissent le paquet.

## 7. Différences Windows / Android

39. La version Android n'a pas été exécutée : aucune conclusion sur la
    stabilité, le tactile, l'orientation ou la mémoire ne peut être tirée de
    la version Windows.
40. Les contrôles tactiles sont dessinés et testés en logique, mais leur
    comportement sur un écran tactile réel est inconnu.
41. L'APK et l'AAB courant ont une identité de test ; l'installation et la
    mise à jour d'une version de production ne sont pas validées.

## 8. Conséquence

Ces limites empêchent une déclaration de conformité totale. La version
Windows `0.10.0` est stable au niveau testé ; la version Android est un
artefact construit et vérifié statiquement, pas un portage validé en
exécution.
