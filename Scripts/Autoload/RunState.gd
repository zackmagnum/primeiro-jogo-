extends Node
## Armazena o estado temporário da partida atual (run): atributos do herói,
## nível, XP, habilidades evoluídas, onda atual e estatísticas.

var hero_id: String = "blaze_kun"
var skin_id: String = "default"
var difficulty_id: String = "normal"
var map_id: String = "forest"

var wave: int = 1
var max_waves: int = GameData.MAX_VICTORY_WAVE
var endless_mode: bool = false

var level: int = 1
var xp: float = 0.0
var xp_to_next: float = 45.0
var total_xp_gained: int = 0
var pending_level_ups: int = 0

var max_hp: float = 120.0
var hp: float = 120.0
var move_speed: float = 215.0
var base_damage: float = 24.0
var damage_mult: float = 1.0
var temp_damage_bonus: float = 0.0
var attack_speed_mult: float = 1.0
var cooldown_mult: float = 1.0
var area_mult: float = 1.0
var crit_chance: float = 0.1
var crit_damage_mult: float = 1.75
var pickup_radius: float = 95.0
var armor: float = 0.0
var life_steal_pct: float = 0.0
var xp_mult: float = 1.0

# { skill_id: level (1..5) }
var active_skills: Dictionary = {}
# { power_id: level (1..5) }
var passive_powers: Dictionary = {}

var run_coins: int = 0
var kills: int = 0
var bosses_killed: int = 0
var victory: bool = false
var new_unlocks: Array[String] = []


func start_new_run() -> void:
	hero_id = str(SaveManager.data.get("selected_hero", "blaze_kun"))
	if not SaveManager.is_hero_unlocked(hero_id):
		hero_id = "blaze_kun"
	skin_id = SaveManager.get_equipped_skin(hero_id)
	difficulty_id = str(SaveManager.data.get("selected_difficulty", "normal"))
	map_id = str(SaveManager.data.get("selected_map", "forest"))
	if not GameData.MAPS.has(map_id) or not SaveManager.is_map_unlocked(map_id):
		map_id = "forest"

	var hero: Dictionary = GameData.HEROES[hero_id]
	wave = 1
	max_waves = GameData.MAX_VICTORY_WAVE
	endless_mode = false

	level = 1
	xp = 0.0
	xp_to_next = 45.0
	total_xp_gained = 0
	pending_level_ups = 0

	max_hp = float(hero["base_hp"])
	hp = max_hp
	move_speed = float(hero["base_speed"])
	base_damage = float(hero["base_damage"])
	damage_mult = 1.0
	temp_damage_bonus = 0.0
	attack_speed_mult = 1.0
	cooldown_mult = 1.0
	area_mult = 1.0
	crit_chance = float(hero["crit_chance"])
	crit_damage_mult = 1.75
	pickup_radius = float(hero["pickup_radius"])
	armor = 0.0
	life_steal_pct = 0.0
	xp_mult = float(GameData.DIFFICULTIES[difficulty_id]["xp_mult"])

	active_skills.clear()
	passive_powers.clear()

	# Começa com Habilidades 1 e 2 no nível 1 e a Passiva Única no nível 1!
	var hero_skills: Array = hero["skills"]
	if hero_skills.size() >= 2:
		active_skills[hero_skills[0]] = 1
		active_skills[hero_skills[1]] = 1
	passive_powers[str(hero["passive_id"])] = 1
	_apply_passive_bonuses(str(hero["passive_id"]))

	run_coins = 0
	kills = 0
	bosses_killed = 0
	victory = false
	new_unlocks.clear()


func add_xp(amount: float) -> int:
	var gained := int(roundf(amount * xp_mult))
	total_xp_gained += gained
	xp += float(gained)
	var levels_gained := 0
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = roundf(45.0 + float(level - 1) * 26.0 + pow(float(level), 1.35) * 6.0)
		levels_gained += 1
		pending_level_ups += 1
	return levels_gained


func heal(amount: float) -> float:
	# Uma cura tardia não pode reverter uma derrota já iniciada.
	if hp <= 0.0 or amount <= 0.0:
		return 0.0
	var before := hp
	hp = minf(max_hp, hp + amount)
	return hp - before


func get_effective_damage(mult: float = 1.0) -> float:
	return base_damage * (damage_mult + temp_damage_bonus) * mult


func get_effective_cooldown(skill_id: String, preview_level: int = 0) -> float:
	var sk: Dictionary = GameData.SKILLS.get(skill_id, {})
	var base_cd := float(sk.get("cooldown", 3.0))
	var lv := int(active_skills.get(skill_id, passive_powers.get(skill_id, 1)))
	if preview_level > 0:
		lv = preview_level
	var level_scale := maxf(0.55, 1.0 - float(lv - 1) * 0.07)
	return maxf(0.35, base_cd * level_scale * cooldown_mult)


func get_skill_power_mult(skill_id: String) -> float:
	var sk: Dictionary = GameData.SKILLS.get(skill_id, {})
	var base_m := float(sk.get("damage_mult", 1.0))
	var lv := int(active_skills.get(skill_id, passive_powers.get(skill_id, 1)))
	var evo_bonus := 0.35 if lv >= 5 else 0.0
	return base_m * (1.0 + float(lv - 1) * 0.24 + evo_bonus)


func apply_upgrade(choice: Dictionary) -> void:
	var kind: String = str(choice.get("kind", ""))
	match kind:
		"stat_hp":
			var bonus := float(choice.get("value", 25.0))
			max_hp += bonus
			heal(bonus + max_hp * 0.25)
		"stat_damage":
			damage_mult += float(choice.get("value", 0.16))
		"stat_speed":
			move_speed += float(choice.get("value", 20.0))
			attack_speed_mult += 0.08
		"unlock_skill", "upgrade_skill":
			var sid: String = str(choice.get("id", ""))
			var cur := int(active_skills.get(sid, 0))
			active_skills[sid] = mini(5, cur + 1)
		"unlock_power", "upgrade_power":
			var pid: String = str(choice.get("id", ""))
			var cur_p := int(passive_powers.get(pid, 0))
			passive_powers[pid] = mini(5, cur_p + 1)
			_apply_passive_bonuses(pid)
		"heal_only":
			heal(max_hp * 0.45)


func _apply_passive_bonuses(power_id: String) -> void:
	match power_id:
		"pyro_heart":
			area_mult += 0.12
			damage_mult += 0.06
		"shinobi_reflex":
			move_speed += 14.0
			attack_speed_mult += 0.08
			crit_chance = minf(0.75, crit_chance + 0.06)
		"mana_resonance":
			cooldown_mult = maxf(0.45, cooldown_mult * 0.92)
			pickup_radius += 16.0
		"fighting_spirit":
			max_hp += 18.0
			heal(18.0)
			damage_mult += 0.08
		"overclock_core":
			move_speed += 12.0
			cooldown_mult = maxf(0.45, cooldown_mult * 0.93)
		"vampiric_fang":
			life_steal_pct += 0.015
		"magnet_aura":
			pickup_radius += 45.0
			xp_mult += 0.08
		"critical_lens":
			crit_chance = minf(0.80, crit_chance + 0.08)
			crit_damage_mult += 0.15
		"vitality_core":
			max_hp += 25.0
			heal(25.0)
			armor += 2.0


func finalize_run(is_victory: bool) -> void:
	victory = is_victory
	var diff: Dictionary = GameData.DIFFICULTIES[difficulty_id]
	var coin_bonus := int(roundf(float(run_coins) * float(diff["coin_mult"])))
	if is_victory:
		coin_bonus += 60
	run_coins = coin_bonus
	var reached := wave if is_victory else maxi(1, wave - 1)
	if is_victory:
		reached = max_waves
	else:
		reached = wave
	new_unlocks = SaveManager.record_run_progress(reached, kills, bosses_killed, run_coins)
