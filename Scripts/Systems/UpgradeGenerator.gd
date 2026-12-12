class_name UpgradeGenerator
extends RefCounted
## A oferta guarda o efeito real, sem alterar a partida durante a prévia.

static func _power(skill: Dictionary, level: int, weight: float, rs: Node) -> Dictionary:
	var id: String = skill.id
	var active: bool = skill.type == "active"
	var evolved: bool = level == 4 and skill.type != "passive"
	var tag := "Passiva"
	if active:
		tag = "Habilidade %d" % skill.slot
	elif skill.type == "auto":
		tag = "Automático"
	var description := str(skill.desc)
	if evolved:
		description = str(skill.evolved_desc)
	elif level > 0 and skill.type != "passive":
		description = ("Mais dano e recarga de %.2f s para %.2f s" % [
			rs.get_effective_cooldown(id), rs.get_effective_cooldown(id, level + 1)
		]).replace(".", ",") + "."

	return {
		"kind": ("unlock_" if level == 0 else "upgrade_") + ("skill" if active else "power"),
		"id": id, "weight": weight,
		"title": skill.evolved_name if evolved else skill.name,
		"tag": tag, "desc": description,
		"color": Color("#FFD740") if level == 4 else skill.color,
		"preview": "Novo poder" if level == 0 else "Nível %d para %d%s" % [
			level, level + 1, "  •  Máximo" if level == 4 else ""
		]
	}


static func _pool(between_waves: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	var root := (Engine.get_main_loop() as SceneTree).root
	var rs := root.get_node("RunState")
	var gd := root.get_node("GameData")
	var sm := root.get_node("SaveManager")
	var hero: Dictionary = gd.HEROES[rs.hero_id]
	for id in hero.skills:
		var level := int(rs.active_skills.get(id, 0))
		if level < 5:
			pool.append(_power(gd.SKILLS[id], level, 5.0 if level == 0 else 3.4, rs))

	var passive_level := int(rs.passive_powers.get(hero.passive_id, 0))
	if passive_level < 5:
		pool.append(_power(gd.SKILLS[hero.passive_id], passive_level, 2.4, rs))

	for id in gd.SKILLS:
		if gd.SKILLS[id].hero != "universal" or not sm.is_power_unlocked(id):
			continue
		var level := int(rs.passive_powers.get(id, 0))
		if level < 5:
			pool.append(_power(gd.SKILLS[id], level, 2.2 if level == 0 else 2.1, rs))

	var hp_bonus := 30 if between_waves else 25
	var max_hp := int(rs.max_hp) + hp_bonus
	pool.append({
		"kind": "stat_hp", "id": "stat_hp", "value": hp_bonus, "weight": 2.6,
		"title": "Vitalidade Heroica", "tag": "Vida máxima", "color": Color("#69F0AE"),
		"preview": "De %d para %d" % [int(rs.max_hp), max_hp],
		"desc": "+%d de vida máxima e cura de até %d pontos." % [hp_bonus, ceili(hp_bonus + max_hp * 0.25)]
	})
	pool.append({
		"kind": "stat_damage", "id": "stat_damage", "value": 0.16, "weight": 2.8,
		"title": "Espírito Ofensivo", "tag": "Dano", "color": Color("#FF5252"),
		"preview": ("De x%.2f para x%.2f" % [rs.damage_mult, rs.damage_mult + 0.16]).replace(".", ","),
		"desc": "+16% do dano base nos ataques e nas habilidades."
	})
	pool.append({
		"kind": "stat_speed", "id": "stat_speed", "value": 20.0, "weight": 2.3,
		"title": "Agilidade Anime", "tag": "Velocidade", "color": Color("#40C4FF"),
		"preview": "De %d para %d" % [int(rs.move_speed), int(rs.move_speed) + 20],
		"desc": "+20 de velocidade de movimento e +8% de cadência de ataque."
	})
	if rs.hp < rs.max_hp * 0.65:
		pool.append({
			"kind": "heal_only", "id": "heal_only", "weight": 2.5,
			"title": "Bento Restaurador", "tag": "Cura", "color": Color("#FF80AB"),
			"preview": "De %d para %d" % [ceili(rs.hp), ceili(minf(rs.max_hp, rs.hp + rs.max_hp * 0.45))],
			"desc": "Recupera até 45% da vida máxima agora."
		})
	return pool


static func generate_choices(count: int = 3, between_waves: bool = false, previous: Array[Dictionary] = []) -> Array[Dictionary]:
	# O sorteio pago prioriza cartas inéditas. Com o arsenal quase completo,
	# reaproveita só as necessárias e nunca cobra por três opções idênticas.
	var available: Array[Dictionary] = []
	var repeats: Array[Dictionary] = []
	var old_ids := previous.map(func(card: Dictionary): return card.id)
	for item in _pool(between_waves):
		if item.id in old_ids:
			repeats.append(item)
		else:
			available.append(item)
	var chosen: Array[Dictionary] = []
	while chosen.size() < count:
		if available.is_empty():
			if repeats.is_empty():
				break
			available = repeats
			repeats = []
		var total_weight := 0.0
		for item in available:
			total_weight += float(item.weight)
		var roll := randf() * total_weight
		for i in available.size():
			roll -= float(available[i].weight)
			if roll <= 0.0 or i == available.size() - 1:
				chosen.append(available.pop_at(i))
				break
	return chosen


static func can_reroll(previous: Array[Dictionary]) -> bool:
	return _pool(true).size() > previous.size()
