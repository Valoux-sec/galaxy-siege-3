# Galaxy Siege 3 — Inventaire des ressources originales

> **Note du 25 décembre 2026** : ce document décrit l'extraction d'origine
> (état avant remplacement). Pour l'état courant des ressources embarquées et
> des blocages de licence, voir `docs/COMMERCIAL_READINESS.md`,
> `ASSET_LICENSE_AUDIT.md` et `docs/APP-WEIGHT-REPORT.md` (1 071 fichiers dans
> `assets/`, dont 477 originaux, 73 sous licence et 521 hérités de GS3 ; 301 PNG
> hérités inutilisés supprimés de `decompiled/` le 25 décembre 2026).

Inventaire généré automatiquement depuis `galaxy-siege-3.apk` (APK Adobe AIR, `assets/Executorandroid.swf`, version 1.1.0, package `com.myplayyard.gs3`).

## 1. Volumétrie

| Type | Quantité | Emplacement d'extraction |
| --- | --- | --- |
| Classes ActionScript décompilées | 427 | `apk-work/decompiled/scripts/scripts/` |
| Sprites (MovieClips) exportés en PNG | 766 | `apk-work/decompiled/sprites/` |
| Images bitmap (JPEG/PNG) | 2 | `apk-work/decompiled/images/` |
| Formes vectorielles (SVG) | 679 | `apk-work/decompiled/shapes/` |
| Sons / musiques (MP3) | 62 | `apk-work/decompiled/sounds/` |
| Polices TTF | 2 | `apk-work/extract/data/fonts/` |
| Symbols exportés (mapping classe → id) | 289 | `apk-work/extract/data/symbolClass/symbols.csv` |

Données d'éditeur extraites (`DefineBinaryData`) :

| Fichier | Taille | Contenu |
| --- | --- | --- |
| `1_greest_xml.bin` | 15276 o | Registre des textures (205 entrées : id, classe, rect) |
| `2_sounds_xml.bin` | 1925 o | Registre des sons (62 entrées id → classe) |
| `3_text_txt$871d3ce712c07a9ee787650276490bf72107348574.bin` | 11978 o | Localisation EN + RU (143 clés) |
| `4_fonts_xml.bin` | 25546 o | Définition des 2 polices bitmap (155 et 189 glyphes) |
| `5_scenes_xml$f6e4eeb8d3542f419db7ddb86f0dfa1a1515526845.bin` | 985254 o | Arborescence complète des 11 scènes (+402 entrées HISTORY) |
| `6_reflections_xml$0599d97da7954da1002fa9b7b3c5687c159118304.bin` | 49118 o | Métadonnées de classes (champs sérialisés) |
| `7_classes_xml.bin` | 3323 o | Registre des classes d'objets |
| `8_objects_xml.bin` | 125525 o | 127 définitions d'objets (ennemis, modules, UI, effets) |

## 2. Catalogue des symboles (classe → id de caractère SWF)

289 symboles nommés. Les identifiants sont ceux du SWF ; ils servent de référence pour ré-exporter n'importe quel élément à l'identique.

| id | nom | id | nom | id | nom |
| --- | --- | --- | --- | --- | --- |
| 0 | `Main_exec` | 1 | `greest_xml$4299e5cfe167b7e0fb09d578496c3d4f-759035856` | 2 | `sounds_xml$d6faadf90f64c3e245061d8e25e53d6d-872783080` |
| 3 | `text_txt$871d3ce712c07a9ee787650276490bf72107348574` | 4 | `fonts_xml$6621ce66d93b23d8e1d68e130f07c19b-1011145268` | 5 | `scenes_xml$f6e4eeb8d3542f419db7ddb86f0dfa1a1515526845` |
| 6 | `reflections_xml$0599d97da7954da1002fa9b7b3c5687c159118304` | 7 | `classes_xml$10a7c61359104881a2b8143b6b04d30b-1694924958` | 8 | `objects_xml$5c782672c9eee9129042b27800cb9019-544045732` |
| 13 | `A_easy` | 21 | `A_hard` | 24 | `A_mid_1` |
| 27 | `A_mid_2` | 30 | `A_mid_3` | 39 | `Btn_back` |
| 48 | `Btn_craft` | 54 | `Btn_launch` | 57 | `Btn_map` |
| 60 | `Btn_settings` | 63 | `Btn_shop` | 66 | `Btn_view` |
| 71 | `Help_hand` | 78 | `Pic_a_closed` | 80 | `Pic_achi_bg` |
| 82 | `Pic_alertPointer` | 89 | `Pic_arrow_btn` | 92 | `Pic_button` |
| 95 | `Pic_close_btn` | 103 | `Pic_contBtn` | 105 | `Pic_fill_black` |
| 107 | `Pic_fill_blue` | 111 | `Pic_fx_btn` | 114 | `Pic_homeBtn` |
| 121 | `Pic_mus_btn` | 124 | `Pic_ok_btn` | 127 | `Pic_panel` |
| 130 | `Pic_play_btn` | 136 | `Pic_recPlace` | 139 | `Pic_replay_btn` |
| 142 | `Pic_scores_btn` | 144 | `Pic_selectCorner` | 146 | `Pic_shader_black` |
| 149 | `Pic_sponsorLogo` | 151 | `Pic_tooltip` | 154 | `Pic_trophy_btn` |
| 156 | `UI_colorpicker` | 160 | `UI_joystick` | 165 | `UI_menuBtn` |
| 169 | `UI_resume` | 171 | `UI_upg_movie` | 176 | `Font_clip` |
| 181 | `Font_clip_title` | 183 | `Alien_spy_head` | 184 | `BGG_1` |
| 204 | `Bullet_1` | 223 | `Bullet_beam` | 226 | `Bullet_shoot` |
| 245 | `Enemy_b` | 280 | `_enemy_hand` | 281 | `Enemy_hand` |
| 282 | `Enemy_m` | 293 | `_enemy_neck` | 294 | `Enemy_neck` |
| 303 | `Enemy_s` | 312 | `Exposion_big_g` | 314 | `Friend_arm` |
| 316 | `Friend_arm2` | 318 | `Friend_body` | 320 | `Friend_hand` |
| 322 | `Friend_leg` | 326 | `GA_cell` | 328 | `GA_groundPart` |
| 330 | `GA_lockedCell` | 333 | `GA_noise` | 365 | `GA_storagePanel` |
| 367 | `Help_circle_g` | 369 | `Help_circle_r` | 371 | `Help_circle_w` |
| 374 | `Lair_egg` | 377 | `Lair_eye` | 379 | `Lair_link` |
| 381 | `Lair_past` | 384 | `Lair_pipes` | 388 | `Lair_pipes2` |
| 390 | `Lair_pipesS` | 392 | `Lair_shield` | 394 | `Lair_shoot` |
| 398 | `Lair_t_bot` | 401 | `Lair_tp` | 404 | `ModuleT_aliengun` |
| 407 | `ModuleT_cabin` | 410 | `ModuleT_fuel` | 413 | `ModuleT_laser` |
| 417 | `ModuleT_plasma` | 421 | `ModuleT_rifle` | 425 | `ModuleT_rocket` |
| 428 | `ModuleT_shield` | 431 | `ModuleT_shield2` | 435 | `_hp_back_bg` |
| 437 | `Module_alienBase` | 439 | `Module_base` | 465 | `Module_baseC` |
| 467 | `Module_base_c` | 469 | `Module_btn_c` | 473 | `Module_btn_call` |
| 475 | `Module_btn_heal` | 477 | `Module_btn_nuke` | 486 | `Module_dead` |
| 488 | `_module_fire` | 489 | `Module_eng_fire` | 493 | `Module_gun` |
| 496 | `Module_rock` | 498 | `Module_shield_f` | 500 | `Pic_add` |
| 503 | `Pic_alienTaker` | 505 | `Pic_cristal` | 514 | `Pic_expl_s` |
| 525 | `Pic_explod_small` | 536 | `Pic_explodeMod` | 541 | `Pic_fire` |
| 543 | `Pic_flash` | 545 | `Pic_flashMid` | 547 | `Pic_grid` |
| 553 | `Pic_hpBar` | 555 | `Pic_lock` | 558 | `Pic_mapItems` |
| 560 | `Pic_mapLine` | 568 | `Pic_mapStar` | 570 | `Pic_meleBeam` |
| 572 | `Pic_ringWhite` | 573 | `Pic_ringRed` | 575 | `Pic_spy_fly` |
| 577 | `Pic_spy_in` | 581 | `_pic_zub` | 582 | `Pic_zub` |
| 584 | `Res_container` | 586 | `Res_container_o` | 593 | `Ship_droid_1` |
| 602 | `Ship_eff_razryad` | 606 | `Ship_engine` | 608 | `Ship_magnet` |
| 612 | `Ship_zahvat` | 614 | `Ship_zahvat_line` | 620 | `Shop_price_crystal` |
| 626 | `Space_StarB_pic` | 628 | `Space_StarF_pic` | 630 | `Space_p1` |
| 632 | `Space_p2` | 634 | `Space_p3` | 655 | `Tiles_s1` |
| 684 | `Tiles_s2` | 706 | `Tiles_s3` | 724 | `Tiles_s4` |
| 729 | `UI_coin` | 731 | `UI_cryst_bg` | 752 | `UI_descriptinPanel` |
| 755 | `UI_eng_portr` | 757 | `UI_fuelBar` | 759 | `UI_fuelOuter` |
| 764 | `UI_fuelTop` | 767 | `UI_hang_portr` | 770 | `UI_map_portr` |
| 773 | `UI_mech_portr` | 775 | `UI_module_hl` | 777 | `UI_new` |
| 780 | `UI_shipPoint` | 783 | `UI_shop_portr` | 785 | `UI_targBad` |
| 787 | `UI_targGood` | 790 | `UI_trash` | 792 | `UI_trashFrame` |
| 812 | `_Lair_eye` | 820 | `_Lair_past` | 826 | `_alien_details1` |
| 834 | `_bg_grounds` | 874 | `_enemy_eye` | 912 | `_enemy_jaws` |
| 937 | `_enemy_spike` | 939 | `_module_base2` | 946 | `_rocket_details` |
| 972 | `_ship_detail_s` | 979 | `BG_mainMenu` | 981 | `BG_theend` |
| 983 | `Letter_3` | 985 | `Letter_A` | 987 | `Letter_A2` |
| 989 | `Letter_E` | 990 | `Letter_E2` | 992 | `Letter_G` |
| 994 | `Letter_G2` | 996 | `Letter_I` | 998 | `Letter_L` |
| 1000 | `Letter_S` | 1002 | `Letter_X` | 1004 | `Letter_Y` |
| 1006 | `Pic_btn_lvl` | 1007 | `Pic_btn_lvl2` | 1015 | `Pic_cab_p1` |
| 1023 | `Pic_cab_p2` | 1030 | `Pic_cab_p3` | 1032 | `Pic_craft_b` |
| 1034 | `Pic_craft_h1` | 1036 | `Pic_craft_h2` | 1038 | `Pic_craft_h3` |
| 1055 | `Pic_cry_b1` | 1059 | `Pic_cry_b2` | 1062 | `Pic_cry_b3` |
| 1065 | `Pic_cry_b4` | 1072 | `Pic_groundDestroy` | 1074 | `Pic_people` |
| 1076 | `UI_cryG` | 1077 | `Res_B` | 1079 | `UI_cryY` |
| 1080 | `Res_G` | 1082 | `UI_cryR` | 1083 | `Res_R` |
| 1090 | `Ship_cab1` | 1093 | `UI_capacityIcon` | 1096 | `UI_fuelIcon` |
| 1103 | `UI_m_settings` | 1106 | `UI_mm_info` | 1108 | `UI_pilotsIcon` |
| 1110 | `UI_planetIcon` | 1114 | `UI_playBtn` | 1116 | `UI_title` |
| 1118 | `UI_titlePic` | 1119 | `And_alert` | 1120 | `Mus_boss` |
| 1121 | `Mus_boss1_i` | 1122 | `Mus_boss2_i` | 1123 | `Mus_boss3_i` |
| 1124 | `Mus_f3` | 1125 | `Mus_f3_2_i` | 1126 | `Mus_f3_i` |
| 1127 | `Mus_fn3` | 1128 | `Mus_fn3_i` | 1129 | `Mus_fn3_i2` |
| 1130 | `Mus_hangar` | 1131 | `Mus_map` | 1132 | `Mus_preview` |
| 1133 | `Mus_settings` | 1134 | `Mus_shop` | 1135 | `Mus_title` |
| 1136 | `Mus_title_i` | 1137 | `Mus_win` | 1138 | `Snd_achive` |
| 1139 | `Snd_bosDie` | 1140 | `Snd_boss1` | 1141 | `Snd_boss2` |
| 1142 | `Snd_boss3` | 1143 | `Snd_bosskill` | 1144 | `Snd_call` |
| 1145 | `Snd_click` | 1146 | `Snd_clickNO` | 1147 | `Snd_coins` |
| 1148 | `Snd_crystal` | 1149 | `Snd_flyto` | 1150 | `Snd_gun1` |
| 1151 | `Snd_gun2` | 1152 | `Snd_gun3` | 1153 | `Snd_heal` |
| 1154 | `Snd_jumpFly` | 1155 | `Snd_laser` | 1156 | `Snd_laser1` |
| 1157 | `Snd_launch` | 1158 | `Snd_mele1` | 1159 | `Snd_mele2` |
| 1160 | `Snd_mele3` | 1161 | `Snd_modExp` | 1162 | `Snd_modPlace` |
| 1163 | `Snd_modUp` | 1164 | `Snd_modWrong` | 1165 | `Snd_nuke` |
| 1166 | `Snd_over` | 1167 | `Snd_pickup` | 1168 | `Snd_ray` |
| 1169 | `Snd_rock_2` | 1170 | `Snd_rock_exp1` | 1171 | `Snd_rock_l1` |
| 1172 | `Snd_rock_l2` | 1173 | `Snd_shield1` | 1174 | `Snd_shield2` |
| 1175 | `Snd_slug1` | 1176 | `Snd_slug2` | 1177 | `Snd_slugExp_1` |
| 1178 | `Snd_slugExp_2` | 1179 | `Snd_slugExp_3` | 1180 | `Snd_teleport` |
| 1182 | `SplashClass` |  |  |  |  |

## 3. Sons et musiques

| id | classe | fichier | taille |
| --- | --- | --- | --- |
| 25 | `And_alert` | `1119_And_alert.mp3` | 48180 o |
| 6 | `Mus_boss` | `1120_Mus_boss.mp3` | 387630 o |
| 7 | `Mus_boss1_i` | `1121_Mus_boss1_i.mp3` | 60225 o |
| 55 | `Mus_boss2_i` | `1122_Mus_boss2_i.mp3` | 118990 o |
| 57 | `Mus_boss3_i` | `1123_Mus_boss3_i.mp3` | 79570 o |
| 8 | `Mus_f3` | `1124_Mus_f3.mp3` | 859575 o |
| 58 | `Mus_f3_2_i` | `1125_Mus_f3_2_i.mp3` | 430335 o |
| 9 | `Mus_f3_i` | `1126_Mus_f3_i.mp3` | 457345 o |
| 60 | `Mus_fn3` | `1127_Mus_fn3.mp3` | 798255 o |
| 61 | `Mus_fn3_i` | `1128_Mus_fn3_i.mp3` | 166075 o |
| 62 | `Mus_fn3_i2` | `1129_Mus_fn3_i2.mp3` | 221190 o |
| 11 | `Mus_hangar` | `1130_Mus_hangar.mp3` | 223015 o |
| 12 | `Mus_map` | `1131_Mus_map.mp3` | 228125 o |
| 41 | `Mus_preview` | `1132_Mus_preview.mp3` | 178120 o |
| 40 | `Mus_settings` | `1133_Mus_settings.mp3` | 115705 o |
| 13 | `Mus_shop` | `1134_Mus_shop.mp3` | 259150 o |
| 4 | `Mus_title` | `1135_Mus_title.mp3` | 996815 o |
| 5 | `Mus_title_i` | `1136_Mus_title_i.mp3` | 367555 o |
| 10 | `Mus_win` | `1137_Mus_win.mp3` | 104755 o |
| 1 | `Snd_achive` | `1138_Snd_achive.mp3` | 16790 o |
| 50 | `Snd_bosDie` | `1139_Snd_bosDie.mp3` | 66795 o |
| 52 | `Snd_boss1` | `1140_Snd_boss1.mp3` | 32485 o |
| 53 | `Snd_boss2` | `1141_Snd_boss2.mp3` | 29200 o |
| 54 | `Snd_boss3` | `1142_Snd_boss3.mp3` | 72270 o |
| 51 | `Snd_bosskill` | `1143_Snd_bosskill.mp3` | 27010 o |
| 56 | `Snd_call` | `1144_Snd_call.mp3` | 78475 o |
| 2 | `Snd_click` | `1145_Snd_click.mp3` | 3650 o |
| 15 | `Snd_clickNO` | `1146_Snd_clickNO.mp3` | 4745 o |
| 18 | `Snd_coins` | `1147_Snd_coins.mp3` | 9490 o |
| 14 | `Snd_crystal` | `1148_Snd_crystal.mp3` | 2920 o |
| 27 | `Snd_flyto` | `1149_Snd_flyto.mp3` | 25550 o |
| 22 | `Snd_gun1` | `1150_Snd_gun1.mp3` | 4745 o |
| 23 | `Snd_gun2` | `1151_Snd_gun2.mp3` | 3285 o |
| 24 | `Snd_gun3` | `1152_Snd_gun3.mp3` | 3650 o |
| 38 | `Snd_heal` | `1153_Snd_heal.mp3` | 28470 o |
| 59 | `Snd_jumpFly` | `1154_Snd_jumpFly.mp3` | 3328 o |
| 16 | `Snd_laser` | `1155_Snd_laser.mp3` | 6570 o |
| 32 | `Snd_laser1` | `1156_Snd_laser1.mp3` | 6205 o |
| 42 | `Snd_launch` | `1157_Snd_launch.mp3` | 66065 o |
| 29 | `Snd_mele1` | `1158_Snd_mele1.mp3` | 6935 o |
| 30 | `Snd_mele2` | `1159_Snd_mele2.mp3` | 9855 o |
| 31 | `Snd_mele3` | `1160_Snd_mele3.mp3` | 9490 o |
| 37 | `Snd_modExp` | `1161_Snd_modExp.mp3` | 11680 o |
| 19 | `Snd_modPlace` | `1162_Snd_modPlace.mp3` | 9490 o |
| 21 | `Snd_modUp` | `1163_Snd_modUp.mp3` | 7300 o |
| 20 | `Snd_modWrong` | `1164_Snd_modWrong.mp3` | 2920 o |
| 26 | `Snd_nuke` | `1165_Snd_nuke.mp3` | 32485 o |
| 3 | `Snd_over` | `1166_Snd_over.mp3` | 2920 o |
| 17 | `Snd_pickup` | `1167_Snd_pickup.mp3` | 7665 o |
| 28 | `Snd_ray` | `1168_Snd_ray.mp3` | 10950 o |
| 43 | `Snd_rock_2` | `1169_Snd_rock_2.mp3` | 25915 o |
| 44 | `Snd_rock_exp1` | `1170_Snd_rock_exp1.mp3` | 25915 o |
| 45 | `Snd_rock_l1` | `1171_Snd_rock_l1.mp3` | 14965 o |
| 46 | `Snd_rock_l2` | `1172_Snd_rock_l2.mp3` | 25550 o |
| 33 | `Snd_shield1` | `1173_Snd_shield1.mp3` | 2920 o |
| 34 | `Snd_shield2` | `1174_Snd_shield2.mp3` | 3650 o |
| 35 | `Snd_slug1` | `1175_Snd_slug1.mp3` | 4745 o |
| 36 | `Snd_slug2` | `1176_Snd_slug2.mp3` | 5475 o |
| 47 | `Snd_slugExp_1` | `1177_Snd_slugExp_1.mp3` | 5475 o |
| 48 | `Snd_slugExp_2` | `1178_Snd_slugExp_2.mp3` | 14965 o |
| 49 | `Snd_slugExp_3` | `1179_Snd_slugExp_3.mp3` | 16060 o |
| 39 | `Snd_teleport` | `1180_Snd_teleport.mp3` | 24090 o |

Musiques : `Mus_title`, `Mus_hangar`, `Mus_map`, `Mus_shop`, `Mus_settings`, `Mus_preview`, `Mus_win`, `Mus_f3`, `Mus_fn3`, `Mus_boss` + variantes d'intro `_i` (boucle/intro séparées, système `Music.playMusic(intro, loop)`).

## 4. Polices

| id | texture bitmap | glyphes | fichier TTF |
| --- | --- | --- | --- |
| 0 | texture 15 | 155 | `172_Days.ttf` (36544 o) |
| 1 | texture 16 | 189 | `179_Walibi0615.ttf` (24816 o) |

Le jeu n'utilise pas le rendu TTF à l'exécution : chaque glyphe est une découpe (l, r, t, b normalisés) dans une texture d'atlas, rendue par `MTextField` à partir des mêmes TTF. Les deux TTF sont récupérables tels quels.

## 5. Scènes (UI et jeu) — arborescence complète

| scène | classID | nœuds | enfants directs |
| --- | --- | --- | --- |
| `hangar` | 114 | 68 | bg, defaultAcceptor, portLayer, shipContainer, modulesLayer, circle, highlight, selection, descFrame, ?, fuelCounter, capacityCounter, ?, crystallsCounter, controlCounter, mapBtn, ?, ?, ?, ?, ?, pilotsIcon, planetName, labBtn, shopAlert, dragHelp, launchHelp, ?, ? |
| `mapScene` | 120 | 32 | bg, grid, selection, layer, descFrame, okBtn, cancelBtn, infoBtn, ? |
| `trophyRoom` | 9 | 37 | bg, shadow, ?, close, scrollLeft, container, scrollRight, pane, selection, ? |
| `shop` | 114 | 51 | bg, defaultAcceptor, shopLayer, ?, trashText, trash, modulesLayer, circle, highlight, selection, descFrame, ?, ?, crystallsCounter, ?, ?, restoreBtn |
| `settings` | 143 | 16 | bg, fxButton, musicButton, title, homeBtn, contBtn, resetBtn, ? |
| `level1` | 104 | 28 | bg, bgGround, debug, layer, ?, descFrame |
| `mainMenu` | 103 | 16 | ?, ?, ?, ?, ?, ?, ?, ?, ?, fader |
| `winroom` | 105 | 9 | ?, close, ?, ? |
| `details` | 123 | 58 | bg, ?, littles, mids, bc, grid, ?, title, desc, ?, desc1, desc2, desc3, danger, aust1, aust2, enginer1, enginer2, ? |
| `recordsRoom` | 20 | 22 | bg, layer, waiter, title, ?, ?, close |
| `craft` | 139 | 91 | bg, descFrame, t1, t2, ?, defaultAcceptor, platform, ?, ?, ?, ?, ?, crystallsR, crystallsG, crystallsBa, crystallsGa, ?, crystallsRa, crystallsB, ?, ?, A, ingeners, ?, ?, ?, enginersAlert, ?, ?, ?, ? |

Le fichier contient également 402 entrées `HISTORY:*` : ce sont les états d'historique (undo) de l'éditeur interne du studio, sans intérêt pour le jeu, mais elles confirment que tout le contenu est piloté par données.

## 6. Objets (127 définitions)

- `supportShip_3` · `mapItem` · `map_link` · `lair_i_t` · `res_aust` · `lair_i_er`
- `mod_btnlvl2` · `alien_L` · `videoDialogue` · `res_B` · `beamM` · `animRr`
- `lair_i_er4` · `eff_showWave` · `lair_i_p2` · `lair_h` · `lair_i_er5` · `lair_i_el5`
- `crystalShop` · `lair_i_el4` · `rocket` · `animB` · `lair_i_el` · `exp_module`
- `lair_i_el2` · `aust_dialog` · `lair_i_er3` · `eff_e` · `takerM` · `star`
- `flyText` · `res_G` · `alien_M` · `bullet` · `lair_i_p3` · `win_panel`
- `circle` · `alien_d` · `defaultFader` · `pauseLabel` · `res_cont` · `res_enginer`
- `enemyBody` · `motherBase` · `bulletB` · `mod_call` · `supportShip_w` · `lair_i_p`
- `lair_i_p4` · `recordLine` · `pointer_bad` · `pointer_good` · `lair_b` · `mod_btnlvl3`
- `shopItemHelp` · `rocketHolder` · `enemyHand_3` · `engine` · `mod_heal` · `animR`
- `scoresUI` · `eff_hideWave` · `exp_a_b` · `animG` · `splash` · `port_l`
- `lair_i_er2` · `groundD` · `alien_spy` · `aust_btn` · `lair_` · `shopItem`
- `scream` · `alertPointerR` · `animGr` · `sureQuestion` · `eff_healWave` · `lair_i_el3`
- `supportShip_1` · `enginer_dialog` · `lair_c` · `map_star` · `upgradeBtn` · `map_hl`
- `nuclear2` · `shopItemNew` · `eff_hide` · `waitPanel` · `coin` · `exp_s`
- `UIpanel` · `shipLink` · `contBtn` · `bubble` · `EDITOR:clipboard` · `dieModule`
- `port_a` · `shield_f` · `enginer_btn` · `nuclear` · `notify` · `enemyHand_4`
- `alien_B` · `lair_i_p5` · `vipText` · `shopGroup` · `supportShip_2` · `res_R`
- `enemyHand_1` · `enemyHand_2` · `mod_nuke` · `particleG` · `splashFader` · `Player`
- `map_lock` · `win_prize` · `res_f` · `lair_e` · `bigAlien` · `exp_a_s`
- `taker2` · `lair_s` · `lair_link` · `taker` · `animBr` · `exp_fire`
- `res_C`

## 7. Registre des textures (`greest`)

Chaque entrée décrit une texture générée au démarrage : id, classe AS3 source, rectangle, point milieu.

| id | classe | w | h |
| --- | --- | --- | --- |
| 0 | `NoImagePic` | 64 | 32 |
| 1 | `Pic_alertPointer` | 32 | 32 |
| 2 | `Pic_arrow_btn` | 64 | 64 |
| 3 | `Pic_button` | 256 | 64 |
| 4 | `Pic_close_btn` | 64 | 64 |
| 5 | `Pic_fill_black` | 32 | 32 |
| 6 | `Pic_fill_blue` | 32 | 32 |
| 7 | `Pic_fx_btn` | 64 | 64 |
| 8 | `NoImagePic` | 64 | 64 |
| 9 | `Pic_mus_btn` | 64 | 64 |
| 10 | `Pic_panel` | 64 | 64 |
| 11 | `Pic_replay_btn` | 64 | 64 |
| 12 | `Pic_selectCorner` | 16 | 16 |
| 13 | `Pic_shader_black` | 32 | 32 |
| 14 | `Pic_tooltip` | 64 | 64 |
| 15 | `Font_clip` | 512 | 256 |
| 16 | `Font_clip_title` | 1024 | 512 |
| 17 | `UI_resume` | 256 | 256 |
| 18 | `Pic_trophy_btn` | 64 | 64 |
| 19 | `Pic_achi_bg` | 128 | 128 |
| 20 | `Help_hand` | 64 | 64 |
| 21 | `Pic_a_closed` | 128 | 128 |
| 22 | `Pic_play_btn` | 128 | 128 |
| 23 | `Pic_recPlace` | 64 | 64 |
| 24 | `Pic_scores_btn` | 64 | 64 |
| 25 | `Space_StarB_pic` | 256 | 256 |
| 26 | `Tiles_s1` | 512 | 128 |
| 27 | `Space_StarF_pic` | 256 | 256 |
| 28 | `Space_p1` | 256 | 128 |
| 29 | `Space_p2` | 128 | 128 |
| 30 | `Space_p3` | 128 | 128 |
| 31 | `Tiles_s2` | 512 | 128 |
| 32 | `UI_joystick` | 128 | 128 |
| 33 | `Enemy_s` | 64 | 64 |
| 34 | `ModuleT_rocket` | 64 | 64 |
| 35 | `Tiles_s3` | 512 | 128 |
| 36 | `Enemy_m` | 128 | 128 |
| 37 | `ModuleT_rifle` | 64 | 64 |
| 38 | `Enemy_b` | 128 | 128 |
| 39 | `ModuleT_laser` | 64 | 64 |
| 40 | `Enemy_hand` | 32 | 32 |
| 41 | `ModuleT_aliengun` | 64 | 64 |
| 42 | `Enemy_neck` | 64 | 32 |
| 43 | `Tiles_s4` | 512 | 128 |
| 44 | `Module_base` | 64 | 64 |
| 45 | `Module_gun` | 64 | 64 |
| 46 | `UI_colorpicker` | 128 | 1 |
| 47 | `Friend_body` | 32 | 32 |
| 48 | `Friend_hand` | 16 | 32 |
| 49 | `Friend_leg` | 32 | 16 |
| 50 | `Module_rock` | 64 | 32 |
| 51 | `ModuleT_cabin` | 64 | 64 |
| 52 | `ModuleT_shield` | 64 | 64 |
| 53 | `Module_baseC` | 64 | 64 |
| 54 | `ModuleT_fuel` | 64 | 64 |
| 55 | `Module_alienBase` | 64 | 64 |
| 56 | `Letter_3` | 128 | 256 |
| 57 | `Letter_A` | 128 | 64 |
| 58 | `Letter_A2` | 128 | 64 |
| 59 | `Letter_E` | 128 | 128 |
| 60 | `Letter_E2` | 128 | 128 |
| 61 | `Letter_G` | 128 | 64 |
| 62 | `Letter_G2` | 128 | 128 |
| 63 | `Letter_I` | 128 | 128 |
| 64 | `Letter_L` | 128 | 64 |
| 65 | `Letter_S` | 128 | 128 |
| 66 | `Letter_X` | 128 | 128 |
| 67 | `Letter_Y` | 128 | 128 |
| 68 | `GA_storagePanel` | 256 | 512 |
| 69 | `GA_cell` | 64 | 64 |
| 70 | `GA_lockedCell` | 64 | 64 |
| 71 | `UI_menuBtn` | 32 | 32 |
| 72 | `Help_circle_g` | 128 | 16 |
| 73 | `Help_circle_r` | 128 | 16 |
| 74 | `Help_circle_w` | 128 | 16 |
| 75 | `UI_module_hl` | 64 | 64 |
| 76 | `GA_noise` | 64 | 64 |
| 77 | `UI_descriptinPanel` | 512 | 128 |
| 78 | `UI_map_portr` | 64 | 128 |
| 79 | `Ship_engine` | 16 | 32 |
| 80 | `GA_groundPart` | 32 | 32 |
| 81 | `Module_dead` | 64 | 64 |
| 82 | `Bullet_1` | 8 | 8 |
| 83 | `Pic_meleBeam` | 16 | 8 |
| 84 | `Pic_hpBar` | 8 | 16 |
| 85 | `Pic_explodeMod` | 64 | 64 |
| 86 | `Bullet_beam` | 16 | 16 |
| 87 | `Bullet_shoot` | 16 | 16 |
| 88 | `Pic_expl_s` | 64 | 64 |
| 89 | `Pic_fire` | 64 | 64 |
| 90 | `Pic_explod_small` | 32 | 32 |
| 91 | `Exposion_big_g` | 64 | 64 |
| 92 | `Pic_ringRed` | 64 | 64 |
| 93 | `Pic_ringWhite` | 32 | 32 |
| 94 | `Pic_grid` | 64 | 64 |
| 95 | `Pic_mapLine` | 64 | 4 |
| 96 | `Pic_mapStar` | 64 | 64 |
| 97 | `UI_shipPoint` | 32 | 32 |
| 98 | `UI_targBad` | 16 | 32 |
| 99 | `UI_targGood` | 16 | 32 |
| 100 | `Btn_back` | 64 | 64 |
| 101 | `Btn_launch` | 128 | 128 |
| 102 | `Btn_map` | 64 | 64 |
| 103 | `Btn_settings` | 64 | 64 |
| 104 | `Btn_shop` | 64 | 64 |
| 105 | `Btn_view` | 64 | 64 |
| 106 | `Pic_cristal` | 32 | 32 |
| 107 | `Ship_droid_1` | 32 | 32 |
| 108 | `Ship_zahvat` | 32 | 32 |
| 109 | `Ship_zahvat_line` | 8 | 8 |
| 110 | `Module_base_c` | 64 | 64 |
| 111 | `Module_shield_f` | 16 | 64 |
| 112 | `UI_fuelBar` | 16 | 4 |
| 113 | `UI_fuelOuter` | 32 | 64 |
| 114 | `UI_fuelTop` | 16 | 8 |
| 115 | `UI_hang_portr` | 64 | 128 |
| 116 | `Lair_pipes` | 64 | 32 |
| 117 | `Lair_t_bot` | 64 | 64 |
| 118 | `Lair_tp` | 64 | 64 |
| 119 | `Module_eng_fire` | 32 | 32 |
| 120 | `BGG_1` | 512 | 128 |
| 121 | `Lair_egg` | 64 | 64 |
| 122 | `Lair_shoot` | 64 | 64 |
| 123 | `Lair_shield` | 64 | 64 |
| 124 | `Pic_flash` | 128 | 16 |
| 125 | `Pic_flashMid` | 64 | 64 |
| 126 | `Lair_pipes2` | 64 | 64 |
| 127 | `Lair_pipesS` | 32 | 64 |
| 128 | `UI_trash` | 32 | 32 |
| 129 | `UI_trashFrame` | 64 | 64 |
| 130 | `UI_coin` | 16 | 16 |
| 131 | `UI_cryst_bg` | 128 | 32 |
| 132 | `Ship_magnet` | 32 | 32 |
| 133 | `Friend_arm` | 16 | 16 |
| 134 | `Friend_arm2` | 32 | 16 |
| 135 | `Res_container` | 64 | 64 |
| 136 | `Res_container_o` | 64 | 64 |
| 137 | `InG_resur_ fuel` | 32 | 32 |
| 138 | `ModuleT_shield2` | 64 | 64 |
| 139 | `Pic_craft_b` | 256 | 64 |
| 140 | `Pic_craft_h1` | 128 | 32 |
| 141 | `Pic_craft_h2` | 64 | 32 |
| 142 | `Pic_craft_h3` | 128 | 64 |
| 143 | `Btn_craft` | 64 | 64 |
| 144 | `Pic_ok_btn` | 64 | 64 |
| 145 | `UI_cryG` | 64 | 64 |
| 146 | `UI_cryR` | 64 | 64 |
| 147 | `UI_cryY` | 64 | 64 |
| 148 | `UI_capacityIcon` | 32 | 32 |
| 149 | `UI_fuelIcon` | 32 | 32 |
| 150 | `UI_pilotsIcon` | 32 | 32 |
| 151 | `Res_B` | 32 | 32 |
| 152 | `Res_G` | 32 | 32 |
| 153 | `Res_R` | 32 | 32 |
| 154 | `Module_btn_c` | 64 | 64 |
| 155 | `Module_btn_nuke` | 64 | 64 |
| 156 | `UI_eng_portr` | 64 | 128 |
| 157 | `Pic_groundDestroy` | 64 | 64 |
| 158 | `Module_btn_heal` | 64 | 64 |
| 159 | `Ship_eff_razryad` | 64 | 64 |
| 160 | `Module_btn_call` | 64 | 64 |
| 161 | `Pic_btn_lvl2` | 32 | 16 |
| 162 | `Pic_btn_lvl` | 16 | 16 |
| 163 | `ModuleT_plasma` | 64 | 64 |
| 164 | `Shop_price_crystal` | 64 | 32 |
| 165 | `UI_new` | 32 | 16 |
| 166 | `UI_shop_portr` | 64 | 128 |
| 167 | `UI_mech_portr` | 64 | 128 |
| 168 | `BG_mainMenu` | 1024 | 512 |
| 169 | `UI_title` | 512 | 128 |
| 170 | `UI_titlePic` | 256 | 64 |
| 171 | `UI_playBtn` | 128 | 128 |
| 172 | `UI_m_settings` | 64 | 64 |
| 173 | `UI_mm_info` | 64 | 64 |
| 174 | `Pic_contBtn` | 64 | 64 |
| 175 | `Pic_homeBtn` | 64 | 64 |
| 176 | `Lair_eye` | 64 | 64 |
| 177 | `Lair_past` | 64 | 64 |
| 178 | `Pic_mapItems` | 64 | 64 |
| 179 | `Pic_lock` | 32 | 32 |
| 180 | `Pic_zub` | 64 | 16 |
| 181 | `Pic_people` | 8 | 8 |
| 182 | `Ship_cab1` | 64 | 64 |
| 183 | `Pic_alienTaker` | 64 | 64 |
| 184 | `Lair_link` | 128 | 32 |
| 185 | `UI_planetIcon` | 32 | 32 |
| 186 | `Pic_spy_fly` | 128 | 32 |
| 187 | `Pic_spy_in` | 64 | 64 |
| 188 | `Alien_spy_head` | 64 | 32 |
| 189 | `A_easy` | 128 | 128 |
| 190 | `A_hard` | 128 | 128 |
| 191 | `A_mid_1` | 128 | 128 |
| 192 | `A_mid_2` | 128 | 128 |
| 193 | `A_mid_3` | 128 | 128 |
| 194 | `Pic_sponsorLogo` | 256 | 64 |
| 195 | `BG_theend` | 1024 | 512 |
| 196 | `Pic_cab_p1` | 64 | 64 |
| 197 | `Pic_cab_p2` | 64 | 64 |
| 198 | `Pic_cab_p3` | 64 | 64 |
| 199 | `Pic_cry_b1` | 128 | 128 |
| 200 | `Pic_cry_b2` | 128 | 128 |
| 201 | `Pic_cry_b3` | 128 | 128 |
| 202 | `Pic_cry_b4` | 128 | 128 |
| 203 | `Pic_add` | 16 | 16 |
| 204 | `UI_upg_movie` | 32 | 32 |

## 8. Sprites animés (MovieClips multi-images)

| sprite | images |
| --- | --- |
| `DefineSprite_972__ship_detail_s` | 25 |
| `DefineSprite_937__enemy_spike` | 20 |
| `DefineSprite_204_Bullet_1` | 18 |
| `DefineSprite_223_Bullet_beam` | 18 |
| `DefineSprite_812__Lair_eye` | 16 |
| `DefineSprite_465_Module_baseC` | 15 |
| `DefineSprite_912__enemy_jaws` | 14 |
| `DefineSprite_874__enemy_eye` | 13 |
| `DefineSprite_280__enemy_hand` | 11 |
| `DefineSprite_404_ModuleT_aliengun` | 11 |
| `DefineSprite_293__enemy_neck` | 10 |
| `DefineSprite_536_Pic_explodeMod` | 10 |
| `DefineSprite_235` | 8 |
| `DefineSprite_244` | 8 |
| `DefineSprite_312_Exposion_big_g` | 8 |
| `DefineSprite_514_Pic_expl_s` | 8 |
| `DefineSprite_602_Ship_eff_razryad` | 8 |
| `DefineSprite_764_UI_fuelTop` | 8 |
| `DefineSprite_820__Lair_past` | 8 |
| `DefineSprite_568_Pic_mapStar` | 7 |
| `DefineSprite_1072_Pic_groundDestroy` | 6 |
| `DefineSprite_525_Pic_explod_small` | 6 |
| `DefineSprite_946__rocket_details` | 6 |
| `DefineSprite_553_Pic_hpBar` | 5 |
| `DefineSprite_826__alien_details1` | 5 |
| `DefineSprite_111_Pic_fx_btn` | 4 |
| `DefineSprite_121_Pic_mus_btn` | 4 |
| `DefineSprite_486_Module_dead` | 4 |
| `DefineSprite_729_UI_coin` | 4 |
| `DefineSprite_834__bg_grounds` | 4 |
| `DefineSprite_136_Pic_recPlace` | 3 |
| `DefineSprite_298` | 3 |
| `DefineSprite_302` | 3 |
| `DefineSprite_541_Pic_fire` | 3 |
| `DefineSprite_581__pic_zub` | 3 |
| `DefineSprite_593_Ship_droid_1` | 3 |
| `DefineSprite_1015_Pic_cab_p1` | 2 |
| `DefineSprite_1023_Pic_cab_p2` | 2 |
| `DefineSprite_1030_Pic_cab_p3` | 2 |
| `DefineSprite_1090_Ship_cab1` | 2 |

Total : 423 sprites, 766 images PNG exportées (105 sprites animés).

## 9. Ressources déjà présentes dans le dépôt (`assets/sprites/`)

| fichier | dimensions |
| --- | --- |
| `Alpha_-70095416111.png` | 512×512 |
| `Nebula Aqua-Pink.png` | 4096×4096 |
| `Nebula Blue.png` | 4096×4096 |
| `Nebula Red.png` | 4096×4096 |
| `SelectionOutline_-88034706390.png` | 133×133 |
| `alien_base.png` | 53×53 |
| `alien_head.png` | 51×19 |
| `aliengun.png` | 24×15 |
| `aliengun1.png` | 1024×1024 |
| `aliengun2.png` | 1024×1024 |
| `aliengun3.png` | 1024×1024 |
| `aliengun4.png` | 1024×1024 |
| `aliengun5.png` | 1024×1024 |
| `backgroundhangar.png` | 1344×756 |
| `base.png` | 1040×1000 |
| `basealien.png` | 1024×1024 |
| `baseniveau10.png` | 1040×1000 |
| `baseniveau2.png` | 1040×1000 |
| `baseniveau3.png` | 1040×1000 |
| `baseniveau4.png` | 1040×1000 |
| `baseniveau5.png` | 1040×1000 |
| `baseniveau6.png` | 1040×1000 |
| `baseniveau7.png` | 1040×1000 |
| `baseniveau8.png` | 1040×1000 |
| `baseniveau9.png` | 1040×1000 |
| `beam.png` | 31×17 |
| `blackHole_decor_413365654620.png` | 446×250 |
| `bullet.png` | 9×8 |
| `cabin.png` | 38×30 |
| `cockpit.png` | 1243×1265 |
| `dead.png` | 1164×1130 |
| `decor_-23832528864.png` | 540×540 |
| `decor_planet_banner_3_-91921443365.png` | 400×390 |
| `enemy_b.png` | 504×456 |
| `enemy_m.png` | 472×320 |
| `enemy_s.png` | 232×200 |
| `engine.png` | 8×32 |
| `explosion_1.png` | 68×67 |
| `explosion_2.png` | 68×67 |
| `explosion_3.png` | 68×67 |
| `explosion_4.png` | 68×67 |
| `explosion_5.png` | 68×67 |
| `explosion_6.png` | 68×67 |
| `explosion_7.png` | 68×67 |
| `explosion_8.png` | 68×67 |
| `filgrabber.png` | 1152×864 |
| `fonddujeu.png` | 1376×768 |
| `fuel.png` | 27×22 |
| `fuellevel1.png` | 1024×1024 |
| `fuellevel10.png` | 1024×1024 |
| `fuellevel2.png` | 1024×1024 |
| `fuellevel3.png` | 1024×1024 |
| `fuellevel4.png` | 1024×1024 |
| `fuellevel5.png` | 1024×1024 |
| `fuellevel6.png` | 1024×1024 |
| `fuellevel7.png` | 1024×1024 |
| `fuellevel8.png` | 1024×1024 |
| `fuellevel9.png` | 1024×1024 |
| `fuelreserve.png` | 864×1152 |
| `grabber2.png` | 264×264 |
| `grabber3.png` | 264×264 |
| `grabber_flamme.png` | 602×353 |
| `grabberferme.png` | 886×1152 |
| `grabberouvert.png` | 886×1152 |
| `gun.png` | 24×16 |
| `laser.png` | 27×13 |
| `laser10.png` | 1344×756 |
| `laser6.png` | 1344×756 |
| `laser7.png` | 1344×756 |
| `laser8.png` | 1344×756 |
| `laser9.png` | 1344×756 |
| `laserniveau2.png` | 1440×720 |
| `laserniveau3.png` | 1440×720 |
| `laserniveau4.png` | 1376×768 |
| `laserniveau5.png` | 1376×768 |
| `magnet.png` | 26×26 |
| `magnet10.png` | 1024×1024 |
| `magnet4.png` | 1024×1024 |
| `magnet5.png` | 1024×1024 |
| `magnet6.png` | 1024×1024 |
| `magnet7.png` | 1024×1024 |
| `magnet8.png` | 1024×1024 |
| `magnet9.png` | 1024×1024 |
| `nabula1.png` | 1024×1024 |
| `nabula4.png` | 1024×1024 |
| `nebula2.png` | 1024×1024 |
| `nebula3.png` | 1024×1024 |
| `nebula5.png` | 1024×1024 |
| `nebula6.png` | 1024×1024 |
| `nebula7.png` | 1024×1024 |
| `nebula8.png` | 1024×1024 |
| `nebula9.png` | 1024×1024 |
| `newmodelelaserniveau1hd.png` | 746×373 |
| `planet_676673457136.png` | 449×450 |
| `plasma.png` | 26×15 |
| `protoshield1.png` | 1024×1024 |
| `protoshield10.png` | 1024×1024 |
| `protoshield2.png` | 1024×1024 |
| `protoshield3.png` | 1024×1024 |
| `protoshield4.png` | 1024×1024 |
| `protoshield5.png` | 1024×1024 |
| `protoshield6.png` | 1024×1024 |
| `protoshield7.png` | 1024×1024 |
| `protoshield8.png` | 1024×1024 |
| `protoshield9.png` | 1024×1024 |
| `railgun_tier1.png` | 512×215 |
| `railgun_tier2.png` | 512×293 |
| `railgun_tier3.png` | 512×249 |
| `riffle1.png` | 1024×1024 |
| `riffle2.png` | 1024×1024 |
| `riffle3.png` | 1024×1024 |
| `riffle4.png` | 1024×1024 |
| `riffle5.png` | 1024×1024 |
| `rock.png` | 20×8 |
| `rocket.png` | 24×22 |
| `roquette_base.png` | 1024×1024 |
| `roquette_base10.png` | 1024×1024 |
| `roquette_base2.png` | 1024×1024 |
| `roquette_base3.png` | 1024×1024 |
| `roquette_base4.png` | 1024×1024 |
| `roquette_base5.png` | 1024×1024 |
| `roquette_base6.png` | 1024×1024 |
| `roquette_base7.png` | 1024×1024 |
| `roquette_base8.png` | 1024×1024 |
| `roquette_base9.png` | 1024×1024 |
| `roquette_flamme.png` | 512×256 |
| `roquette_niveau1.png` | 1024×1024 |
| `roquette_niveau10.png` | 1024×1024 |
| `roquette_niveau2.png` | 1024×1024 |
| `roquette_niveau3.png` | 1024×1024 |
| `roquette_niveau4.png` | 1024×1024 |
| `roquette_niveau5.png` | 1024×1024 |
| `roquette_niveau6.png` | 1024×1024 |
| `roquette_niveau7.png` | 1024×1024 |
| `roquette_niveau8.png` | 1024×1024 |
| `roquette_niveau9.png` | 1024×1024 |
| `scatter_tier1.png` | 512×283 |
| `scatter_tier2.png` | 512×305 |
| `scatter_tier3.png` | 512×294 |
| `selection_outline.png` | 133×133 |
| `shield.png` | 25×25 |
| `shield1.png` | 1024×1024 |
| `shield10.png` | 1024×1024 |
| `shield2.png` | 1024×1024 |
| `shield3.png` | 1024×1024 |
| `shield4.png` | 1024×1024 |
| `shield5.png` | 1024×1024 |
| `shield6.png` | 1024×1024 |
| `shield7.png` | 1024×1024 |
| `shield8.png` | 1024×1024 |
| `shield9.png` | 1024×1024 |
| `shield_front.png` | 16×64 |
| `star_big.png` | 258×258 |
| `star_far.png` | 250×246 |
| `tesla_tier1.png` | 512×211 |
| `tesla_tier2.png` | 512×232 |
| `tesla_tier3.png` | 512×261 |

33 fichiers, 170 Ko : uniquement quelques modules, les 8 images d'explosion, 3 ennemis et 2 fonds d'étoiles. Aucun son, aucune police, aucune interface, aucun boss, aucun décor de terrain.

## 10. Décors et terrain

| élément | symbole | rôle |
| --- | --- | --- |
| Fonds d'espace | `BG_mainMenu` (979), `BG_theend` (981), `BGG_1` (184) | fonds plein écran |
| Planètes de fond | `Space_p1/p2/p3` (630/632/634), `Space_StarB_pic`, `Space_StarF_pic` | parallaxe ; planètes HD régénérées par IA le 20 décembre 2026 (inspiration Space Arena, `docs/ART-INSPIRATION-APK.md`) ; replis 1x Lanczos ; décors d'étoiles remplacés par `tools/build_original_world_art.py` le 22 décembre 2026 |
| Tilesets de sol | `Tiles_s1..s4` (655/684/706/724) | 4 variantes, choisies par le générateur ; atlas originaux de `tools/build_original_world_art.py` (masques d'autotile, motifs périodiques) depuis le 22 décembre 2026 |
| Sol / bordures | `GA_groundPart` (328), `GA_cell`, `GA_lockedCell`, `GA_noise` | assemblage des bordures |
| Lave / lair | `Lair_pipes`, `Lair_pipes2`, `Lair_pipesS`, `Lair_past`, `Lair_eye`, `Lair_shield` | base alien |

Le terrain est un autotile 8×8 sous-cellules par case de 50 px, rendu par `MTile8x8`/`MTileGrid` avec bitmask de voisinage (0-15) calculé dans `Galaxy.refreshMapTileView()`.

