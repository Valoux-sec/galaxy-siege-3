"""Calcule les statistiques de modules par niveau (audit / validation).

Utilise les definitions partagees de `tools/gs3modules.py`. Ecrit :
  - docs/module_stats.json  (variantes RNG A et B, niveaux 1 à 20 pour les armes)
  - docs/MODULE-TABLE.md    (variante B, lisible)
"""
import json

from gs3modules import MODULE_SPEC, RngA, RngB, compute_values, max_level, module_records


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
    md.append("Les armes 10, 15 et 30 sont calculées jusqu'au niveau 20, plafond d'`AwardRecord.as` ; "
              "les autres types s'arrêtent à leur plafond de récompense (10, 3 ou 1).")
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

    with open("docs/MODULE-TABLE.md", "w", encoding="utf-8") as f:
        f.write("\n".join(md) + "\n")
    print("écrit docs/module_stats.json et docs/MODULE-TABLE.md")


if __name__ == "__main__":
    main()
