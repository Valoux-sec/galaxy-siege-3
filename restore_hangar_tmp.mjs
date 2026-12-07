import fs from "node:fs";

const curPath = "scripts/hangar/hangar_overlay.gd";
const oldPath = "_old_hangar_tmp.gd";
let cur = fs.readFileSync(curPath, "utf8");
const old = fs.readFileSync(oldPath, "utf8");

function block(src, name) {
  const re = new RegExp(
    "(?:^##[^\\n]*\\n)*^func " + name + "\\([^\\n]*\\n(?:(?!^func |^# ---)[\\s\\S])*",
    "m",
  );
  const m = src.match(re);
  if (!m) throw new Error("missing function " + name);
  return m[0].trimEnd();
}

function replace(src, name) {
  const re = new RegExp(
    "(?:^##[^\\n]*\\n)*^func " + name + "\\([^\\n]*\\n(?:(?!^func |^# ---)[\\s\\S])*",
    "m",
  );
  if (!re.test(src)) throw new Error("no current function " + name);
  return src.replace(re, () => block(old, name) + "\n\n\n");
}

const targets = [
  "_draw_top_bar",
  "_draw_planet_chip",
  "_draw_crystal_chip",
  "_draw_description",
  "_draw_sell_target",
  "_draw_containers",
  "_draw_controls",
  "_draw_action_button",
  "_draw_launch_button",
];
for (const name of targets) cur = replace(cur, name);

// Restore helpers removed with the migration.
cur = cur.replace(
  /^func ship_upgrade_caption/m,
  () => block(old, "_draw_resource_chip") + "\n\n\n" + block(old, "_draw_ship_level_chip") + "\n\n\nfunc ship_upgrade_caption",
);
cur = cur.replace(
  /^func _draw_sell_target/m,
  () => block(old, "_draw_description_hint") + "\n\n\nfunc _draw_sell_target",
);

fs.writeFileSync(curPath, cur);
console.log("restored", targets.length + 3, "functions");
