# Demande d'autorisation écrite à MyPlayYard (brouillon)

Statut : **brouillon non envoyé** (22 décembre 2026). Remplacer les champs entre crochets `[...]` avant l'envoi.
Ce document sert de trace : joindre une copie de l'e-mail envoyé et de la réponse dans `docs/permissions/`.

> **Mise à jour du 22 décembre 2026 (passe propriété)** : le périmètre à
> demander a diminué. L'atlas de police Walibi (texture 16) est remplacé par
> un atlas Days One (OFL 1.1) et n'est plus embarqué ; 37 sprites top-level
> non référencés et 293 PNG décompilés jamais chargés sont supprimés ; les
> 65 MP3 sont CC0 ; 36 sprites top-level sont originaux. Si l'envoi a lieu,
> mettre à jour l'annexe A ci-dessous (voir `docs/COMMERCIAL_READINESS.md`).

## 1. Destinataire et objet

- **À** : équipe MyPlayYard — via le formulaire de contact du site <https://myplayyard.com> (ou `[adresse e-mail de contact]`).
- **Objet** : *Request for written permission: use of Galaxy Siege 3 sprites, bitmap font and data in the non-commercial project "Galaxy Siege: Reborn"*

## 2. Corps de l'e-mail (anglais, à envoyer tel quel après remplissage)

Dear MyPlayYard team,

My name is [your full name]. I am an independent developer, and I am not affiliated
with MyPlayYard. I have built **Galaxy Siege: Reborn**, a free, non-commercial
reconstruction of *Galaxy Siege 3* in Godot 4. The purpose of this message is to ask
for your **written permission** to use a defined set of resources from *Galaxy Siege 3*
in this project.

### 1. What the project is

*Galaxy Siege: Reborn* is a fan reconstruction of *Galaxy Siege 3* (Android APK 1.1.0,
package `com.myplayyard.gs3`, and the web game on myplayyard.com). It rebuilds the
game logic, screens and balance in Godot 4, with new code and some new visual assets.
It is distributed **free of charge**, with **no advertising**, **no in-app purchases**
and **no other revenue**. Source code and builds are published at [repository URL].
The project is currently public, so the requested permission matters for what is
already online as well as for future builds.

### 2. What I analysed

To understand the gameplay rules, I decompiled the *Galaxy Siege 3* APK (Adobe AIR SWF)
and extracted its sprites, the Walibi 0615 bitmap font and its data tables. Part of
the visual assets has already been replaced by original work: 65 music and sound tracks
(CC0 licences) and 36 sprites (33 made by a procedural generator, 3 made with an AI
image tool), so they are not part of this request. The resources listed in Annex A are
still derived from your game and are the subject of this request.

### 3. What I ask

I ask for your **non-exclusive, non-transferable, royalty-free, written permission** to
use the resources described in Annex A in the *Galaxy Siege: Reborn* project only,
under the conditions below:

| Scope | What it covers |
| --- | --- |
| Sprites | Reproduce, modify, upscale, re-export and display the *Galaxy Siege 3* sprites still in `assets/sprites/` (about 1,340 PNG files: top-level 144, decompiled 766, HD 375, HD buttons 53, plus the 189 glyphs of the bitmap font texture), including the versions included in the public repository and its history. |
| Bitmap font | Use the Walibi 0615 bitmap font (font id 1, texture 16, 189 glyphs, `179_Walibi0615.ttf`) and its glyph textures in the game and in the repository. |
| Data | Use and adapt the data files derived from the game (see Annex A: `scenes`, `objects`, `sounds`, `fonts`, `manifest`, `modules`, `enemies`, `levels` and related metadata JSON in `Data/`). |
| Distribution | Provide the project source code and free builds (Windows and Android) to the public, and show screenshots or videos in the documentation and project pages, as long as they stay free and non-commercial. |
| Study files | Keep the decompiled study copies in the repository's history (`apk-work/`, `docs/audit/`), or remove them if you prefer; tell me which option you choose. |

I do **not** ask for the right to sell the project, to publish it on a paid store, to
run advertising or in-app purchases, or to sublicense your resources. If the project
ever becomes commercial, I will ask for a new permission first.

### 4. Attribution

If you grant this permission, the project will credit you clearly:

- in `THIRD_PARTY_NOTICES.md`, in `README.md` and on the game's about screen:
  **"Galaxy Siege 3 © MyPlayYard. Used with permission."** (or the exact wording you prefer);
- with a link to <https://myplayyard.com> where the format allows it;
- with the original copyright and notices kept on the files and in the documentation.

I will not use the MyPlayYard name, logo or game title as a brand for the project
(no logo, no store name, no domain), and I will not suggest that you sponsor or endorse
it. Tell me if you want another form of credit or a different wording.

### 5. Conditions

- **Non-commercial**: the project and all builds that use these resources stay free of
  charge, without advertising, purchases or other revenue.
- **No sublicensing**: the permission covers *Galaxy Siege: Reborn* only. I will not
  resell, sublicense or redistribute the resources as a separate asset pack.
- **Duration**: the permission lasts until you revoke it in writing. After a revocation,
  I will remove or replace the listed resources within [30] days and stop distributing
  builds that contain them.
- **Changes**: if you want a different credit line, a limit on the scope or an
  additional condition, I will apply it before the next release.
- **Optional**: the repository also contains study files from *Galaxy Siege 2*
  (`apk2-work/`). Please tell me if the same permission can cover them, or if I must
  keep them out of the scope.

If you cannot give this permission, a short written answer will help me: I will then
keep replacing the remaining resources with original ones and remove the listed files
from the project.

### 6. Reply

A reply by e-mail is enough for me. You can either write your own answer or fill the
short template in Annex B. Thank you for your time and for the games you made.

Kind regards,

[your full name]
[your e-mail address]
[repository URL]
[date]

## 3. Annexe A — Ressources couvertes par la demande

| Catégorie | Emplacement | Nombre | Origine |
| --- | --- | ---: | --- |
| Sprites top-level restants | `assets/sprites/*.png` | 0 (141 PNG top-level tous originaux ou art fourni ; 37 non référencés supprimés le 22 décembre 2026) | — |
| Sprites décompilés | `assets/sprites/decompiled/**` | 472 PNG hérités (+ 1 atlas Days One original ; 293 PNG jamais chargés supprimés le 22 décembre 2026) | Galaxy Siege 3 (extraction FFDec) |
| Sprites HD | `assets/sprites/hd/**` | 368 PNG hérités (+ 7 planètes IA ; 2 fonds WebP IA) | Galaxy Siege 3 (ré-export HD) |
| Boutons HD | `assets/sprites/hd_buttons/**` | 53 PNG + `manifest.json` | Galaxy Siege 3 (ré-export HD) |
| Police bitmap Walibi 0615 | `assets/sprites/decompiled/DefineSprite_181_Font_clip_title/1.png` rempli par Days One (OFL), `apk-work/extract/data/fonts/179_Walibi0615.ttf` (local) | 0 (remplacée le 22 décembre 2026) | **Retirée du jeu** |
| Données dérivées | `Data/manifest.json`, `class_registry.json`, `scenes.json`, `objects.json`, `textures.json`, `symbols.json`, `sounds.json`, `texts.json`, `modules.json`, `enemies.json`, `levels.json`, `generator_parts.json`, `ship_modules.json` (13 ; `fonts.json` réécrit, ajouts Reborn hors liste) | 13 fichiers | Galaxy Siege 3 (analyse de l'APK) |
| Références de comparaison | `docs/renders/reference/**`, `docs/renders/game/baseline/**` | captures d'écran | Galaxy Siege 3 (captures du jeu d'origine) |
| Copies d'étude (historique) | `apk-work/**`, `docs/audit/**` | archive | Galaxy Siege 3 (décompilation) |

**Hors demande** (déjà conformes ou hors périmètre) : 65 MP3 remplacés par des sons CC0 ;
5 VFX CC0 dans `assets/sprites/vfx/` ; police Days One (OFL 1.1) dans `assets/fonts/` ;
police `172_Days.ttf` et vidéo `loading.ogv` retirées ; 36 sprites originaux (33
procéduraux via `tools/build_original_sprites.py`, 3 par IA : `base.png`,
`backgroundhangar.png`, `fonddujeu.png`) ; icônes et planètes originales ; kits de
tourelles 60/61/62 du projet ; documents et captures produits par le projet ; assets
Space Arena (HeroCraft, hors périmètre, présents seulement dans `space-arena-assets/`).

## 4. Annexe B — Modèle de réponse pour MyPlayYard

> Dear [your name],
>
> We are [name/role] at MyPlayYard, author of *Galaxy Siege 3*. We authorise you to use
> the Galaxy Siege 3 resources listed in your message of [date] in the non-commercial
> project *Galaxy Siege: Reborn*, under the following conditions:
>
> - Scope: sprites, the Walibi 0615 bitmap font and the derived data files listed in Annex A.
> - Use: reproduction, modification, public free source code and free builds (Windows,
>   Android), screenshots and videos for documentation. / Other: [to fill]
> - Non-commercial only: no sale, no advertising, no in-app purchases. / Other: [to fill]
> - Credit: [wording requested, e.g. "Galaxy Siege 3 © MyPlayYard. Used with permission."]
> - Study files in the repository history: [keep / remove].
> - Galaxy Siege 2 study files: [covered / not covered].
> - This permission lasts until revocation in writing; after revocation, the listed
>   resources will be removed within [number] days.
> - Other conditions: [to fill]
>
> [Name, role, MyPlayYard]

## 5. Avant l'envoi et après la réponse

1. Remplir `[your full name]`, `[your e-mail address]`, `[repository URL]`, `[date]`.
2. Vérifier que le dépôt ne propose rien de payant et que le lien est public et lisible.
3. Envoyer l'e-mail (ou le formulaire de contact) avec l'annexe A, puis enregistrer une
   copie de l'envoi et de la réponse dans `docs/permissions/` (dossier ignoré par Godot).
4. Ne pas traiter l'absence de réponse comme une autorisation. Mettre à jour
   `THIRD_PARTY_NOTICES.md`, `ASSET_LICENSE_AUDIT.md`, `docs/ASSET_REPLACEMENT_PLAN.md`
   et `docs/art-sources/README.md` seulement après une réponse écrite.
