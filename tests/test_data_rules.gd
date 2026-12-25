## Prüft die Inhalte in data/ gegen die Regeln des Designdokuments.
extends TestCase


func test_player_stats_match_design() -> void:
	var stats: PlayerStats = load("res://data/player_stats.tres") as PlayerStats
	check_near(stats.max_health, 100.0, "Leben")
	check_near(stats.stamina_regen, 35.0, "Regeneration")
	check_near(stats.dash_distance, 3.5, "Dashweite")
	check_near(stats.dash_invulnerable, 0.18, "Unverwundbarkeit")
	check_near(stats.parry_window, 0.15, "Paradefenster")


func test_weapon_matches_design() -> void:
	var weapon: WeaponData = load("res://data/weapons/erstguss.tres") as WeaponData
	check(weapon.light_combo.size() == 3, "3er-Kombo")
	for attack: AttackData in weapon.light_combo:
		check_near(attack.windup, 0.28, attack.display_name + " Ausholen")
		check_near(attack.stamina_cost, 18.0, attack.display_name + " Ausdauer")
		check_near(attack.hitstop, 0.05, attack.display_name + " Hitstop")
	check_near(weapon.heavy.stamina_cost, 32.0, "Schwer Ausdauer")
	check_near(weapon.heavy.hitstop, 0.10, "Schwer Hitstop")
	check_near(weapon.critical.hitstop, 0.16, "Glockenschlag Hitstop")
	check_near(weapon.max_charge_time, 1.2, "Aufladezeit")


func test_enemies_are_fair() -> void:
	var stats: PlayerStats = load("res://data/player_stats.tres") as PlayerStats
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var data: EnemyData = load("res://data/enemies/" + file) as EnemyData
		check(not data.attacks.is_empty(), data.display_name + " hat Angriffe")
		for first: AttackData in data.attacks:
			var attack: AttackData = first
			while attack:
				check(attack.windup >= 0.45, attack.display_name + ": Ankündigung mindestens 0,45 s")
				check(attack.damage <= stats.max_health * 0.45, attack.display_name + ": höchstens 45 % Leben")
				attack = attack.follow_up
