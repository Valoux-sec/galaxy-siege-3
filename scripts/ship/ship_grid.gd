class_name ShipGrid
extends RefCounted
## Noyau géométrique de la grille 9 x 5. Aucune dépendance à l'interface.
##
## L'original utilise un Acceptor 50 x 50 par case et un seul module par case.
## Ce noyau conserve cette règle pour les modules du jeu, tout en sachant
## résoudre une empreinte rectangulaire et une rotation par multiple de 90°.
## Les orientations effectivement autorisées restent portées par ShipModule.

const WIDTH := 9
const HEIGHT := 5
const CELL_PIXELS := 50

var placements: Dictionary = {}  # id -> {cell, footprint, rotation, cells}


func clear() -> void:
	placements.clear()


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < WIDTH and cell.y < HEIGHT


func normalize_rotation(rotation: int) -> int:
	return posmod(rotation, 360)


func rotation_is_quarter(rotation: int) -> bool:
	var normalized := normalize_rotation(rotation)
	return normalized == 0 or normalized == 90 or normalized == 180 or normalized == 270


func resolved_footprint(footprint: Vector2i, rotation: int) -> Vector2i:
	if normalize_rotation(rotation) == 90 or normalize_rotation(rotation) == 270:
		return Vector2i(footprint.y, footprint.x)
	return footprint


func cells_for(cell: Vector2i, footprint: Vector2i, rotation: int = 0) -> Array:
	var result: Array = []
	if footprint.x <= 0 or footprint.y <= 0:
		return result
	var resolved := resolved_footprint(footprint, rotation)
	for row in range(resolved.y):
		for column in range(resolved.x):
			result.append(cell + Vector2i(column, row))
	return result


func can_place(cell: Vector2i, footprint: Vector2i, rotation: int = 0,
		ignore_id: String = "", allowed_rotations: Array = [0]) -> Dictionary:
	if not rotation_is_quarter(rotation):
		return _failure("rotation", "Rotation non orthogonale.")
	if not _rotation_allowed(rotation, allowed_rotations):
		return _failure("orientation", "Orientation non autorisée pour ce module.")
	var cells := cells_for(cell, footprint, rotation)
	if cells.is_empty():
		return _failure("footprint", "Empreinte invalide.")
	for value in cells:
		var grid_cell: Vector2i = value
		if not in_bounds(grid_cell):
			return _failure("bounds", "Placement hors de la grille.")
	var occupied := occupied_cells()
	for value in cells:
		var grid_cell: Vector2i = value
		var owner := str(occupied.get(grid_cell, ""))
		if not owner.is_empty() and owner != ignore_id:
			return _failure("collision", "Cette case est déjà occupée.")
	return {"ok": true, "cells": cells, "resolvedFootprint": resolved_footprint(footprint, rotation)}


func place(id: String, cell: Vector2i, footprint: Vector2i = Vector2i.ONE,
		rotation: int = 0, allowed_rotations: Array = [0]) -> Dictionary:
	if id.is_empty():
		return _failure("id", "Identifiant de module vide.")
	var check := can_place(cell, footprint, rotation, id, allowed_rotations)
	if not bool(check.get("ok", false)):
		return check
	placements[id] = {
		"cell": cell,
		"footprint": footprint,
		"rotation": normalize_rotation(rotation),
		"cells": check["cells"],
		"resolvedFootprint": check["resolvedFootprint"],
	}
	return {"ok": true, "cells": check["cells"], "resolvedFootprint": check["resolvedFootprint"]}


func move(id: String, cell: Vector2i, footprint: Vector2i, rotation: int,
		allowed_rotations: Array = [0]) -> Dictionary:
	if not placements.has(id):
		return _failure("missing", "Module absent de la grille.")
	var check := can_place(cell, footprint, rotation, id, allowed_rotations)
	if not bool(check.get("ok", false)):
		return check
	placements[id]["cell"] = cell
	placements[id]["footprint"] = footprint
	placements[id]["rotation"] = normalize_rotation(rotation)
	placements[id]["cells"] = check["cells"]
	placements[id]["resolvedFootprint"] = check["resolvedFootprint"]
	return {"ok": true, "cells": check["cells"], "resolvedFootprint": check["resolvedFootprint"]}


func remove(id: String) -> bool:
	if not placements.has(id):
		return false
	placements.erase(id)
	return true


func can_swap(first_id: String, second_id: String) -> Dictionary:
	## Échange les origines de deux modules. Les empreintes et rotations sont
	## conservées : chaque module doit pouvoir occuper la case de l'autre sans
	## collision avec les modules restants ni entre les deux empreintes.
	if first_id == second_id:
		return _failure("same", "Modules identiques.")
	if not placements.has(first_id) or not placements.has(second_id):
		return _failure("missing", "Module absent de la grille.")
	var first: Dictionary = placements[first_id]
	var second: Dictionary = placements[second_id]
	var first_cell: Vector2i = first["cell"]
	var second_cell: Vector2i = second["cell"]
	var first_footprint: Vector2i = first["footprint"]
	var second_footprint: Vector2i = second["footprint"]
	var first_cells := cells_for(second_cell, first_footprint, int(first["rotation"]))
	var second_cells := cells_for(first_cell, second_footprint, int(second["rotation"]))
	for value in first_cells + second_cells:
		var cell: Vector2i = value
		if not in_bounds(cell):
			return _failure("bounds", "Placement hors de la grille.")
	var occupied := {}
	for id in placements.keys():
		if id == first_id or id == second_id:
			continue
		for value in placements[id].get("cells", []):
			occupied[value] = true
	var swapped := {}
	for value in first_cells:
		var cell: Vector2i = value
		if occupied.has(cell):
			return _failure("collision", "Cette case est déjà occupée.")
		swapped[cell] = first_id
	for value in second_cells:
		var cell: Vector2i = value
		if occupied.has(cell) or swapped.has(cell):
			return _failure("collision", "Cette case est déjà occupée.")
	return {
		"ok": true,
		"firstCells": first_cells,
		"secondCells": second_cells,
	}


func swap(first_id: String, second_id: String) -> Dictionary:
	var check := can_swap(first_id, second_id)
	if not bool(check.get("ok", false)):
		return check
	var first: Dictionary = placements[first_id]
	var second: Dictionary = placements[second_id]
	var first_cell: Vector2i = first["cell"]
	var second_cell: Vector2i = second["cell"]
	first["cell"] = second_cell
	first["cells"] = check["firstCells"]
	second["cell"] = first_cell
	second["cells"] = check["secondCells"]
	return check


func placement(id: String) -> Dictionary:
	var value: Variant = placements.get(id, {})
	return value if typeof(value) == TYPE_DICTIONARY else {}


func cells_of(id: String) -> Array:
	return placement(id).get("cells", []).duplicate()


func occupied_cells() -> Dictionary:
	var result: Dictionary = {}
	for id in placements.keys():
		for value in placements[id].get("cells", []):
			result[value] = str(id)
	return result


func module_at(cell: Vector2i) -> String:
	for id in placements.keys():
		for value in placements[id].get("cells", []):
			if value == cell:
				return str(id)
	return ""


func empty_cells() -> Array:
	var occupied := occupied_cells()
	var result: Array = []
	for row in range(HEIGHT):
		for column in range(WIDTH):
			var cell := Vector2i(column, row)
			if not occupied.has(cell):
				result.append(cell)
	return result


func is_full() -> bool:
	return empty_cells().is_empty()


func placement_count() -> int:
	return placements.size()


func _rotation_allowed(rotation: int, allowed: Array) -> bool:
	var normalized := normalize_rotation(rotation)
	if allowed.is_empty():
		return normalized == 0
	for value in allowed:
		if normalize_rotation(int(value)) == normalized:
			return true
	return false


func _failure(code: String, reason: String) -> Dictionary:
	return {"ok": false, "code": code, "reason": reason}
