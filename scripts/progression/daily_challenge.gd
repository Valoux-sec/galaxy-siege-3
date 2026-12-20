extends RefCounted
## Défi quotidien facultatif, entièrement hors ligne.
##
## La graine et la date viennent uniquement de la date locale du système :
## aucun serveur, aucune connexion et aucune série punitive. Une seule tentative
## est enregistrée par date locale ; la récompense en cristaux est plafonnée et
## versée une seule fois par le profil. Le défi réutilise le moteur de la Faille
## avec cette graine déterministe, sans toucher à la campagne.

const REWARD_PER_WAVE := 5
const REWARD_CAP := 25
const DATE_LENGTH := 10


static func today_key() -> String:
	## Date locale du système au format AAAA-MM-JJ.
	return date_key(Time.get_date_dict_from_system())


static func date_key(date: Dictionary) -> String:
	return "%04d-%02d-%02d" % [
		int(date.get("year", 1970)),
		int(date.get("month", 1)),
		int(date.get("day", 1)),
	]


static func _is_leap_year(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or year % 400 == 0


static func _days_in_month(year: int, month: int) -> int:
	if month == 2:
		return 29 if _is_leap_year(year) else 28
	if month == 4 or month == 6 or month == 9 or month == 11:
		return 30
	return 31


static func parse_date_parts(value: String) -> Array:
	## Retourne [année, mois, jour], ou un tableau vide si la date est invalide.
	if value.length() != DATE_LENGTH or value[4] != "-" or value[7] != "-":
		return []
	for index in range(DATE_LENGTH):
		if index == 4 or index == 7:
			continue
		var ch := value[index]
		if ch < "0" or ch > "9":
			return []
	var year := int(value.substr(0, 4))
	var month := int(value.substr(5, 2))
	var day := int(value.substr(8, 2))
	if year < 1970 or month < 1 or month > 12:
		return []
	if day < 1 or day > _days_in_month(year, month):
		return []
	return [year, month, day]


static func is_valid_date_key(value: String) -> bool:
	return not parse_date_parts(value).is_empty()


static func seed_for_date(value: String) -> int:
	## Graine déterministe dérivée de la date locale, sans horloge ni aléa.
	var parts := parse_date_parts(value)
	if parts.is_empty():
		return 0
	var day_number := int(parts[0]) * 10000 + int(parts[1]) * 100 + int(parts[2])
	var mixed := (day_number * 2654435761 + 0x9E3779B9) & 0x7FFFFFFF
	return mixed if mixed > 0 else 1


static func seed_for_date_dict(date: Dictionary) -> int:
	return seed_for_date(date_key(date))


static func reward_for_wave(wave: int) -> int:
	## Récompense plafonnée : 5 cristaux par vague atteinte, maximum 25.
	return clampi(maxi(0, wave) * REWARD_PER_WAVE, 0, REWARD_CAP)
