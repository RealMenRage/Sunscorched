class_name ExpeditionRunScoring
extends RefCounted
## Star scoring stub for Expedition Run. Numbers come from stage JSON.


static func compute_stars(
	survived: bool,
	squad: int,
	peak_squad: int,
	shield_broke: bool,
	star_rules: Dictionary
) -> int:
	if not survived:
		return 0
	var stars: int = 1
	var keep_pct: float = float(star_rules.get("keep_squad_pct", 0.5))
	if float(squad) >= float(maxi(1, peak_squad)) * keep_pct:
		stars += 1
	if bool(star_rules.get("no_shield_break", true)):
		if not shield_broke:
			stars += 1
	else:
		stars += 1
	return clampi(stars, 0, 3)
