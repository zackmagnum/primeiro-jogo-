class_name UpgradeGenerator
extends RefCounted
## Gera opções inteligentes de evolução para Level-Up e Tela Entre Ondas:
## melhoria de vida, dano, velocidade, desbloqueio e evolução de poderes.


static func generate_choices(count: int = 3, between_waves: bool = false) -> Array[Dictionary]:
	var root := (Engine.get_main_loop() as SceneTree).root
	var gd := root.get_node("GameData")
	var rs := root.get_node("RunState")
	var sm := root.get_node("SaveManager")
	var pool: Array[Dictionary] = []
	var hero: Dictionary = gd.HEROES[rs.hero_id]
	var hero_skills: Array = hero["skills"]

	# 1. Habilidades ativas do herói (desbloquear 3ª skill ou evoluir Lv1 -> Lv5)
	for sid in hero_skills:
		var sk: Dictionary = gd.SKILLS[sid]
		var cur_lv := int(rs.active_skills.get(sid, 0))
		if cur_lv == 0:
			pool.append({
				"kind": "unlock_skill",
				"id": sid,
				"title": "Desbloquear: " + sk["name"],
				"tag": "NOVO PODER",
				"desc": sk["desc"],
				"color": sk["color"],
				"weight": 5.0,
			})
		elif cur_lv < 5:
			var next_lv := cur_lv + 1
			var is_evo := (next_lv == 5)
			pool.append({
				"kind": "upgrade_skill",
				"id": sid,
				"title": (sk["evolved_name"] + " (DESPERTAR!)" if is_evo else "%s Nv.%d" % [sk["name"], next_lv]),
				"tag": ("EVOLUÇÃO MÁXIMA" if is_evo else "EVOLUIR PODER"),
				"desc": (sk["evolved_desc"] if is_evo else "Aumenta +24% de dano e reduz recarga da habilidade."),
				"color": (Color("#FFD740") if is_evo else sk["color"]),
				"weight": 3.4,
			})

	# 2. Passiva única do herói
	var pid_hero := str(hero["passive_id"])
	var hpas: Dictionary = gd.SKILLS[pid_hero]
	var cur_hpas := int(rs.passive_powers.get(pid_hero, 0))
	if cur_hpas < 5:
		var next_hp := cur_hpas + 1
		pool.append({
			"kind": "upgrade_power",
			"id": pid_hero,
			"title": "%s Nv.%d" % [hpas["name"], next_hp],
			"tag": "PASSIVA ÚNICA",
			"desc": hpas["desc"],
			"color": hpas["color"],
			"weight": 2.4,
		})

	# 3. Poderes universais desbloqueados
	for p_id in gd.SKILLS.keys():
		var p: Dictionary = gd.SKILLS[p_id]
		if p.get("hero", "") != "universal":
			continue
		if not sm.is_power_unlocked(p_id):
			continue
		var cur_p := int(rs.passive_powers.get(p_id, 0))
		if cur_p == 0:
			pool.append({
				"kind": "unlock_power",
				"id": p_id,
				"title": "Poder: " + p["name"],
				"tag": "NOVO PODER",
				"desc": p["desc"],
				"color": p["color"],
				"weight": 2.2,
			})
		elif cur_p < 5:
			var nxt := cur_p + 1
			var is_evo_p := (nxt == 5)
			pool.append({
				"kind": "upgrade_power",
				"id": p_id,
				"title": (p["evolved_name"] + " (MAX!)" if is_evo_p else "%s Nv.%d" % [p["name"], nxt]),
				"tag": ("EVOLUÇÃO MÁXIMA" if is_evo_p else "PODER +1"),
				"desc": (p["evolved_desc"] if is_evo_p else p["desc"]),
				"color": (Color("#FFD740") if is_evo_p else p["color"]),
				"weight": 2.1,
			})

	# 4. Atributos básicos (Vida, Dano, Velocidade)
	pool.append({
		"kind": "stat_hp",
		"id": "stat_hp",
		"value": 30.0 if between_waves else 25.0,
		"title": "Vitalidade Heroica (+Vida)",
		"tag": "ATRIBUTO",
		"desc": "+%d Vida Máxima e recupera 25%% da vida imediatamente." % (30 if between_waves else 25),
		"color": Color("#69F0AE"),
		"weight": 2.6,
	})
	pool.append({
		"kind": "stat_damage",
		"id": "stat_damage",
		"value": 0.16,
		"title": "Espírito Ofensivo (+Dano)",
		"tag": "ATRIBUTO",
		"desc": "+16% de Dano em todos os ataques básicos e habilidades.",
		"color": Color("#FF5252"),
		"weight": 2.8,
	})
	pool.append({
		"kind": "stat_speed",
		"id": "stat_speed",
		"value": 20.0,
		"title": "Agilidade Anime (+Velocidade)",
		"tag": "ATRIBUTO",
		"desc": "+20 Velocidade de Movimento e +8% Velocidade de Ataque.",
		"color": Color("#40C4FF"),
		"weight": 2.3,
	})

	if rs.hp < rs.max_hp * 0.65:
		pool.append({
			"kind": "heal_only",
			"id": "heal_only",
			"title": "Bento Restaurador (+Cura)",
			"tag": "SUPORTE",
			"desc": "Recupera imediatamente 45% da sua Vida Máxima.",
			"color": Color("#FF80AB"),
			"weight": 2.5,
		})

	# Amostragem ponderada sem duplicatas
	var chosen: Array[Dictionary] = []
	var available := pool.duplicate()
	while chosen.size() < count and not available.is_empty():
		var total_w := 0.0
		for item in available:
			total_w += float(item.get("weight", 1.0))
		var roll := randf() * total_w
		var acc := 0.0
		var pick_idx := 0
		for i in available.size():
			acc += float(available[i].get("weight", 1.0))
			if roll <= acc:
				pick_idx = i
				break
		chosen.append(available[pick_idx])
		available.remove_at(pick_idx)
	return chosen
