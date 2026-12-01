# Limitations restantes

Version 0.9.0-step9. Cette liste est volontairement explicite : elle empêche de
transformer une absence de test en validation.

## 1. Validation impossible dans cet environnement

1. **Android physique** : aucun téléphone connecté (`adb devices` vide), aucun
   émulateur installé (`emulator/emulator.exe` absent), virtualisation
   désactivée (`HypervisorPresent=False`). Installation, tactile, paysage,
   interruptions, arrière-plan, reprise, mémoire, chauffe et performances
   Android n'ont pas été testés.
2. **Vidéo de gameplay originale** : aucune séquence fournie. Les timings,
   trajectoires, animations, difficulté et équilibrage ne peuvent pas être
   comparés image par image ou temporellement.
3. **APK original en exécution** : les données et classes AS3 sont extraites,
   mais l'APK n'a pas été rejoué sur un appareil de référence.
4. **Écoute audio** : les 62 MP3 sont présents et catalogués, mais aucune
   écoute intégrale ni mesure de volume/boucle n'a été faite.

## 2. Tests non réalisés

5. **Session humaine complète** : hangar → carte → partie → récompense →
   sauvegarde → fermeture n'a pas été jouée d'un bout à l'autre.
6. **128 parties manuelles** : les 128 niveaux sont audités par configuration
   et victoire par projectile ; aucun n'a été terminé à la main.
7. **Tous les clics** : les zones de boutons sont testées par les suites et
   les captures montrent les écrans, mais chaque bouton n'a pas été cliqué
   manuellement (carte, boutique, réglages, récompenses, retour).
8. **Contrôles Windows** : clavier/souris non pilotés manuellement ; aucun
   gamepad testé ; pas de test d'interruption de périphérique.
9. **Performances Windows** : FPS, mémoire, CPU/GPU et stabilité longue durée
   non instrumentés.
10. **Performances Android** : non mesurables sans appareil.
11. **Signature de production** : APK/AAB utilisent un certificat de test
    `CN=Android Debug`; l'exe Windows n'est pas signé.
12. **Validation Play Store** : l'AAB n'a pas été soumis ; l'absence
    d'horodatage de signature est signalée par `jarsigner`.

## 3. Différences fonctionnelles avec l'original

13. Écrans absents : `mainMenu`, `winroom`, `trophyRoom`, `details`,
    `recordsRoom`, `craft`.
14. IAP et paquets de cristaux absents ; modules premium visibles mais non
    achetables.
15. Niveaux de modules 11–20 non proposés (catalogue plafonné à 10).
16. Trophées stockés mais écran/raccordements incomplets.
17. Langues EN/RU présentes dans les données, sans sélecteur.
18. `winroom`/reset final absent ; le niveau 127 revient à la carte.
19. Navigation de carte par pas, pas le scroll continu original.
20. Textes et certains overlays d'interface ne sont pas un pixel-diff ; les
    positions ont été calées sur les captures.

## 4. Approximations techniques

21. Terrain procédural Godot (fBm) ≠ Perlin Flash exact.
22. RNG AS3 : variantes A/B de débordement uint non confirmées ; niveaux 2–10
    calculés avec la variante B.
23. Intérieurs de boss, certaines frames et trajectoires de faisceaux/rayons
    approximés.
24. `GlowFilter` Flash approximé par shader.
25. Conteneur de module : type exact incertain, tirage `AwardRecord`.
26. 3 textures sans sprite (`NoImagePic` ×2, libellé fuel) et 1 animation sans
    sprite sont des avertissements de données non bloquants.
27. 261 frames de clips hors registre de textures/symboles sont conservées
    mais non utilisées par les écrans actuels.
28. 402 entrées `HISTORY:*` exclues (undo éditeur).

## 5. Audio non exercé

29. 3 sons confirmés mais inatteignables : 1 (trophée), 26 (nucléaire),
    56 (appel).
30. 2 sons incertains : 38 (soin), 39 (téléportation).
31. 4 musiques inutilisées : 58, 60, 61, 62.
32. Aucune preuve d'absence de coupure/superposition anormale à l'oreille.

## 6. Avertissements techniques de sortie

33. `--verify-game` signale encore **161 instances ObjectDB** et **5
    ressources** à la sortie, provenant des contrôleurs de la suite de test.
    L'audit des 128 niveaux a été nettoyé et ne les reproduit plus.
34. Certains lancements hangar, jeu ou plein écran ont signalé **2 instances
    ObjectDB** à la sortie, sans crash ni impact observé. Aucune mesure de
    fuite longue durée n'a été faite.
35. Les tests headless ne mesurent ni FPS ni mémoire.

## 7. Différences Windows / Android

36. La version Android n'a pas été exécutée : aucune conclusion sur la
    stabilité, le tactile, l'orientation ou la mémoire ne peut être tirée de
    la version Windows.
37. Les contrôles tactiles sont dessinés dans les captures Windows et testés
    en logique, mais leur comportement sur un écran tactile réel est inconnu.
38. L'APK/AAB a une identité de test ; le comportement d'installation et de
    mise à jour d'une version de production n'est pas validé.

## 8. Conséquence

Les éléments ci-dessus ne sont pas des « détails de polish » : ils empêchent
une déclaration de conformité totale. La reconstruction reste une version
Windows jouable et testée logiquement, avec une version Android construite
mais non validée en exécution.
