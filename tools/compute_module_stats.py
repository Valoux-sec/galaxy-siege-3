"""Calcule les statistiques de modules par niveau (audit / validation).

Utilise les definitions partagees de `tools/gs3modules.py`. Ecrit :
  - docs/module_stats.json  (variantes RNG A et B, niveaux 1 à 20 pour les armes)
  - docs/MODULE-TABLE.md    (variante B, lisible)
"""
import json

from gs3modules import MODULE_SPEC, RngA, RngB, compute_values, max_level, module_records


# Notes manuelles conservées par la régénération du tableau.
NOTES = {
    5: (
        "Les dix niveaux utilisent `fuellevel1.png` à `fuellevel10.png`. L'art reste\n"
        "en haute résolution ; la couche de dessin l'ajuste dans une boîte de\n"
        "50 × 48 px visibles, comme les boucliers. Le fond sombre et le liquide sont\n"
        "des masques de 256 px au plus, dessinés à la même taille que l'art.\n\n"
        "Capture reproductible de l'aperçu ×3 en 1280 × 720 :\n"
        "`godot --path . res://scenes/fuel_preview_capture.tscn` (sans `--headless`)."
    ),
    20: (
        "Les dix niveaux utilisent l'art fourni `shield1.png` à `shield10.png`\n"
        "(50 px visibles sur le châssis du module). Le PROTOSHIELD ci-dessous a son\n"
        "propre art fourni aux niveaux 1 à 5."
    ),
    40: (
        "Les niveaux 1 à 5 utilisent `protoshield1.png` à `protoshield5.png`\n"
        "(50 px visibles sur le châssis du module) ; les niveaux 6 à 10, sans PNG\n"
        "fourni, gardent l'art généré."
    ),
    25: (
        "Le niveau 1 utilise la pince fermée fournie `grabberferme.png` ; la pince\n"
        "ouverte `grabberouvert.png` sert pendant la sortie. L'art 886×1152 est\n"
        "conservé, recadré sur son alpha et dessiné à 50 px de haut, réduit de moitié\n"
        "au niveau 1 (25 px). La pince est fermée au repos, pendant la prise et pendant\n"
        "le retour, ouverte pendant la sortie. Le niveau 1 ajoute le fil\n"
        "`filgrabber.png` (1152×864). Les niveaux 2-3 utilisent les drones HD\n"
        "`grabber2.png` et `grabber3.png` (264×264, taille logique 33×33, échelle 1) :\n"
        "un drone au niveau 2, deux au niveau 3. Leur flamme\n"
        "`grabber_flamme.png` est animée par `state.time_frames` et ancrée sur la\n"
        "tuyère, mais seulement en vol (`GameView._draw_grabbers`) : à l'arrêt, les\n"
        "drones n'ont aucune flamme (couches statiques, hangar, boutique, atelier,\n"
        "lab) ; elle remplace l'ancienne animation 107 statique. Les niveaux 4 à 20\n"
        "utilisent l'aimant fourni, immobile.\n\n"
        "Pendant le retour, la ressource tenue est dessinée au-dessus de la pince, au\n"
        "niveau de ses pointes visibles au niveau 1 (9,1 px du centre), et à x = 15\n"
        "pour les drones 2-3. `grabber-hold.png` et `detail-grabber-hold.png`\n"
        "montrent la prise du niveau 1 ; les captures de contrôle des drones 2-3 sont\n"
        "décrites dans `docs/audit/VISUAL.md`."
    ),

    30: (
        "Le module garde le châssis de base et un boîtier de lancement (berceau\n"
        "blindé à rails) : `roquette_base.png` au niveau 1, `roquette_base2.png` à\n"
        "`roquette_base20.png` aux niveaux 2 à 20 (20 variantes, paliers orange\n"
        "1-7, cyan 8-14, or 15-20). Le boîtier est réduit à 32 × 30 px (10 px de\n"
        "marge de chaque côté) et sert de sur-module : il tourne avec la roquette\n"
        "chargée. Chaque niveau a sa propre roquette HD\n"
        "(`roquette_niveau1.png` à `roquette_niveau20.png`, 20 PNG distincts,\n"
        "générés par `tools/build_rocket_launcher_kit.py`) : ogive rouge, paliers\n"
        "orange/cyan/or, une à trois tuyères, ailerons, canards, boosters et\n"
        "niveaux de détail croissants. Chargée, la roquette est réduite à 30 px\n"
        "de long (30 × 7 à 30 × 10) dans le canal du boîtier, soit 30/32 de sa\n"
        "longueur (l'original utilisait 20/24, `Module_rock` 20 px sur\n"
        "`ModuleT_rocket` 24 px). En vol, la flamme plasma des niveaux 2 à 20 est\n"
        "un calque HD séparé (`roquette_flamme.png`, 512 × 256), ancré sur la\n"
        "tuyère réelle (3 px depuis le bord gauche recadré) ; le niveau 1 n'en a\n"
        "pas. La roquette ne subit pas le recul du tir."
    ),
}


def main():
    records = module_records()
    out = {}
    for type_id in MODULE_SPEC:
        out[type_id] = {"A": {}, "B": {}}
        for level in range(1, max_level(type_id) + 1):
            values_a = compute_values(type_id, level, RngA)
            values_b = compute_values(type_id, level, RngB)
            if not values_a and not values_b:
                continue
            out[type_id]["A"][level] = values_a
            out[type_id]["B"][level] = values_b

    with open("docs/module_stats.json", "w", encoding="utf-8") as f:
        json.dump({"names": {t: r["nameKey"] for t, r in records["types"].items()},
                   "stats": out}, f, indent=1, ensure_ascii=False)

    md = ["# Statistiques de modules par niveau (calculées)", ""]
    md.append("Algorithme original : `Player.initModilesTable()` + `ParametersSet.getValues()` "
              "+ `ParameterRange` ; RNG `Random.g()` amorcé par `type * 12567`.")
    md.append("")
    md.append("**Statut : valeurs calculées, à vérifier contre l'affichage du jeu original** "
              "(le hangar affiche prix/PV/dégâts/portée/rechargement). La sémantique exacte du "
              "débordement `uint` d'AS3 doit être confirmée sur appareil.")
    md.append("")
    md.append("La table ci-dessous est la **variante B** (débordement converti en `Number` puis "
              "`ToInt32`, conforme à la spécification AS3). La variante A (repli modulo 2³²) est "
              "conservée dans `docs/module_stats.json` (clés `A` / `B`) pour comparaison.")
    md.append("")
    md.append("Le **prix** ne subit aucun pas aléatoire : `ParametersSet.setPrice()` n'ajoute pas "
              "`price` à `all`, il ne croît que par `priceStep()` (addition de `start * max(2, niveau) / 3`).")
    md.append("")
    md.append("Les modules standards et les nouvelles armes 60/61/62 sont calculés jusqu'au "
              "niveau 20 ; le module fabriqué 50 va jusqu'au niveau 38 ; les types 55, 56 et 57 "
              "s'arrêtent à leur plafond propre (3, 1 et 3).")
    md.append("")
    for type_id, spec in MODULE_SPEC.items():
        md.append(f"## {spec['nameKey']} (type `{type_id}`)")
        md.append("")
        cols = [key for key, _ in spec["params"]]
        if not cols:
            md.append("_Module spécial : prix/PV définis par `Module.updateView()`._")
            md.append("")
            continue
        cols = ["price"] + cols
        md.append("| niveau | " + " | ".join(cols) + " |")
        md.append("| --- | " + " | ".join("---" for _ in cols) + " |")
        for level in range(1, max_level(type_id) + 1):
            values = out[type_id]["B"].get(level, {})
            if not values:
                continue
            md.append(f"| {level} | " + " | ".join(str(values.get(c, "-")) for c in cols) + " |")
        md.append("")
        note = NOTES.get(type_id)
        if note:
            md.append(note)
            md.append("")

    with open("docs/MODULE-TABLE.md", "w", encoding="utf-8") as f:
        f.write("\n".join(md) + "\n")
    print("écrit docs/module_stats.json et docs/MODULE-TABLE.md")


if __name__ == "__main__":
    main()
