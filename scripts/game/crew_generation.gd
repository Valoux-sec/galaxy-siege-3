class_name CrewGeneration
extends RefCounted
## Pilotes et ingénieurs d'une planète, d'après `Galaxy.generate`.
##
## Deux sources, dans l'ordre de l'original :
## - ressources déjà sauvegardées (`resourcesIsSaved`) : comptage de la liste ;
## - sinon, deux tirages après `generateName`, plafonnés par le hangar.
##
## Partagé par `EnvironmentController` (ressources réelles du niveau) et par
## `PlanetDetails` (fiche de la carte), pour que les deux ne divergent pas.


static func counts(state: ShipState, level_number: int, seed_value: int,
		saved: Variant = null, rng: AS3Random = null) -> Dictionary:
	if saved is Array:
		var pilots := 0
		var engineers := 0
		for value in saved:
			if typeof(value) != TYPE_DICTIONARY:
				continue
			var kind := str((value as Dictionary).get("kind", ""))
			if kind == "res_aust":
				pilots += 1
			elif kind == "res_enginer":
				engineers += 1
		return {"pilots": pilots, "engineers": engineers}
	var result := {"pilots": 0, "engineers": 0}
	if level_number <= 1:
		return result
	# Galaxy.generateName réinitialise Random avec seed + 444 ; ses appels
	# précèdent les deux tirages, convertis en int comme en AS3.
	var crew_rng: AS3Random = rng if rng != null \
		else MapModel.generate_name_with_state(seed_value)["rng"]
	var engineer_cap := 40 - (state.engineers if state != null else 0)
	var pilot_cap := 45 - (state.port_size if state != null else 0)
	result["engineers"] = mini(int(crew_rng.rnd() + 0.33), maxi(0, engineer_cap))
	result["pilots"] = mini(int(crew_rng.rnd() + 0.7), maxi(0, pilot_cap))
	return result
