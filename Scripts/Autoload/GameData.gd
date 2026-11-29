extends Node
## Banco de dados central de Anime Wave Heroes.
## Contém heróis, skins, cosméticos, poderes, dificuldades, mapas, inimigos e chefes.

const MAX_VICTORY_WAVE := 20

const HERO_ORDER := [
	"blaze_kun",
	"shadow_blade",
	"mystic_girl",
	"iron_fist",
	"cyber_cat",
]

const DIFFICULTY_ORDER := ["easy", "normal", "hard", "school"]
const MAP_ORDER := ["forest", "clouds", "inferno", "shrine", "citadel"]

const HEROES := {
	"blaze_kun": {
		"id": "blaze_kun",
		"name": "Zack",
		"title": "Especialista em Fogo",
		"role": "Dano em Área & Explosões",
		"description": "Protagonista ardente que incendeia ondas inteiras com meteoros explosivos e ondas de chamas.",
		"color": Color("#FF5722"),
		"accent": Color("#FFD54F"),
		"unlock_wave": 0,
		"unlock_hint": "Desbloqueado desde o início",
		"base_hp": 125.0,
		"base_speed": 215.0,
		"base_damage": 24.0,
		"attack_cooldown": 0.36,
		"crit_chance": 0.10,
		"pickup_radius": 95.0,
		"basic_name": "Corte Flamejante",
		"basic_desc": "Dispara ondas de fogo de curto-médio alcance com queimadura.",
		"skills": ["crimson_meteor", "solar_nova", "blaze_rush"],
		"passive_id": "pyro_heart",
	},
	"shadow_blade": {
		"id": "shadow_blade",
		"name": "Black",
		"title": "Lâmina Sombria",
		"role": "Velocidade & Críticos",
		"description": "Espadachim das sombras que fatia hordas em alta velocidade com shurikens perfurantes e dashes letais.",
		"color": Color("#AA00FF"),
		"accent": Color("#E040FB"),
		"unlock_wave": 3,
		"unlock_hint": "Alcance a Onda 3 em qualquer dificuldade",
		"base_hp": 100.0,
		"base_speed": 255.0,
		"base_damage": 21.0,
		"attack_cooldown": 0.24,
		"crit_chance": 0.22,
		"pickup_radius": 105.0,
		"basic_name": "Kunai Dupla",
		"basic_desc": "Lança kunais velozes com alta chance de acerto crítico.",
		"skills": ["phantom_shuriken", "shadow_step", "blade_tempest"],
		"passive_id": "shinobi_reflex",
	},
	"mystic_girl": {
		"id": "mystic_girl",
		"name": "AnaDark",
		"title": "Feiticeira Estelar",
		"role": "Suporte & Magia à Distância",
		"description": "Heroína mágica que invoca círculos de cura, chuvas de estrelas teleguiadas e escudos arcanos.",
		"color": Color("#FF4081"),
		"accent": Color("#80D8FF"),
		"unlock_wave": 5,
		"unlock_hint": "Derrote o Chefe da Onda 5",
		"base_hp": 110.0,
		"base_speed": 210.0,
		"base_damage": 22.0,
		"attack_cooldown": 0.34,
		"crit_chance": 0.12,
		"pickup_radius": 120.0,
		"basic_name": "Raio Estelar",
		"basic_desc": "Orbes mágicos que perseguem levemente o inimigo mais próximo.",
		"skills": ["arcane_sanctuary", "starfall", "aether_shield"],
		"passive_id": "mana_resonance",
	},
	"iron_fist": {
		"id": "iron_fist",
		"name": "Jiraiu",
		"title": "Punho Implacável",
		"role": "Combos Corpo a Corpo & Tanque",
		"description": "Artista marcial de espírito inquebrável com combos de 3 golpes, terremotos e rajadas de socos.",
		"color": Color("#FF9100"),
		"accent": Color("#FFE57F"),
		"unlock_wave": 8,
		"unlock_hint": "Alcance a Onda 8 em qualquer dificuldade",
		"base_hp": 160.0,
		"base_speed": 205.0,
		"base_damage": 28.0,
		"attack_cooldown": 0.30,
		"crit_chance": 0.14,
		"pickup_radius": 90.0,
		"basic_name": "Combo Marcial",
		"basic_desc": "Sequência de 3 golpes; o 3º golpe libera uma onda de choque poderosa.",
		"skills": ["meteor_slam", "hundred_punches", "titan_guard"],
		"passive_id": "fighting_spirit",
	},
	"cyber_cat": {
		"id": "cyber_cat",
		"name": "Kakazi",
		"title": "Guardião Cibernético",
		"role": "Tecnologia & Mobilidade",
		"description": "Guerreiro cibernético equipado com drones de plasma, propulsores neon e pulsos eletromagnéticos.",
		"color": Color("#00E5FF"),
		"accent": Color("#FF4081"),
		"unlock_wave": 10,
		"unlock_hint": "Derrote o Chefe da Onda 10",
		"base_hp": 108.0,
		"base_speed": 245.0,
		"base_damage": 21.0,
		"attack_cooldown": 0.27,
		"crit_chance": 0.16,
		"pickup_radius": 115.0,
		"basic_name": "Garra Laser",
		"basic_desc": "Dispara pulsos rápidos de plasma tecnológico.",
		"skills": ["holo_drone", "neon_dash", "emp_overdrive"],
		"passive_id": "overclock_core",
	},
}

const SKILLS := {
	# --- BLAZE KUN ---
	"crimson_meteor": {
		"id": "crimson_meteor", "hero": "blaze_kun", "slot": 1, "type": "active",
		"name": "Meteoro Carmesim", "cooldown": 3.4, "damage_mult": 2.4, "radius": 92.0,
		"desc": "Lança uma bola de fogo gigante que explode em área causando dano massivo.",
		"evolved_name": "Meteoro Supernova",
		"evolved_desc": "Explosão ampliada que libera 4 brasas secundárias em cruz.",
		"color": Color("#FF5722"),
	},
	"solar_nova": {
		"id": "solar_nova", "hero": "blaze_kun", "slot": 2, "type": "active",
		"name": "Nova Solar", "cooldown": 5.5, "damage_mult": 2.1, "radius": 145.0,
		"desc": "Onda circular de chamas ao redor do herói que empurra e queima inimigos.",
		"evolved_name": "Explosão Solarescente",
		"evolved_desc": "Raio enorme de fogo duplo que aplica queimadura intensa.",
		"color": Color("#FFAB00"),
	},
	"blaze_rush": {
		"id": "blaze_rush", "hero": "blaze_kun", "slot": 3, "type": "active",
		"name": "Avanço Ardente", "cooldown": 4.8, "damage_mult": 1.8, "radius": 60.0,
		"desc": "Dash veloz envolto em fogo que deixa zonas em chamas pelo caminho.",
		"evolved_name": "Dragão Flamejante",
		"evolved_desc": "Dash mais longo deixando rastro explosivo contínuo.",
		"color": Color("#FF3D00"),
	},
	"pyro_heart": {
		"id": "pyro_heart", "hero": "blaze_kun", "slot": 0, "type": "passive",
		"name": "Coração Pirotécnico", "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"desc": "Passiva Única: +12% de área de efeito e dano de fogo por nível.",
		"evolved_name": "Alma do Sol",
		"evolved_desc": "Área massiva e explosões críticas garantidas.",
		"color": Color("#FF7043"),
	},

	# --- SHADOW BLADE ---
	"phantom_shuriken": {
		"id": "phantom_shuriken", "hero": "shadow_blade", "slot": 1, "type": "active",
		"name": "Shuriken Fantasma", "cooldown": 2.6, "damage_mult": 1.45, "radius": 24.0,
		"desc": "Arremessa um leque de shurikens perfurantes que atravessam múltiplos monstros.",
		"evolved_name": "Shuriken do Vazio",
		"evolved_desc": "7 shurikens perfurantes de alta velocidade e dano crítico.",
		"color": Color("#B388FF"),
	},
	"shadow_step": {
		"id": "shadow_step", "hero": "shadow_blade", "slot": 2, "type": "active",
		"name": "Passo Sombrio", "cooldown": 4.0, "damage_mult": 2.5, "radius": 70.0,
		"desc": "Teleporte rápido cortando todos os inimigos na linha do corte com crítico alto.",
		"evolved_name": "Corte Dimensional",
		"evolved_desc": "Corte instantâneo duplo com acerto crítico garantido.",
		"color": Color("#E040FB"),
	},
	"blade_tempest": {
		"id": "blade_tempest", "hero": "shadow_blade", "slot": 3, "type": "active",
		"name": "Tempestade de Lâminas", "cooldown": 6.5, "damage_mult": 1.3, "radius": 130.0,
		"desc": "Invoca um vórtice cortante de sombras ao seu redor por 2,5 segundos.",
		"evolved_name": "Dança dos Mil Cortes",
		"evolved_desc": "Vórtice estendido que dispara lâminas sombrias para fora.",
		"color": Color("#7C4DFF"),
	},
	"shinobi_reflex": {
		"id": "shinobi_reflex", "hero": "shadow_blade", "slot": 0, "type": "passive",
		"name": "Reflexo Shinobi", "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"desc": "Passiva Única: +8% de velocidade e +6% de chance crítica por nível.",
		"evolved_name": "Sombra Suprema",
		"evolved_desc": "Agilidade extrema e críticos devastadores.",
		"color": Color("#EA80FC"),
	},

	# --- MYSTIC GIRL ---
	"arcane_sanctuary": {
		"id": "arcane_sanctuary", "hero": "mystic_girl", "slot": 1, "type": "active",
		"name": "Santuário Arcano", "cooldown": 7.0, "damage_mult": 1.15, "radius": 135.0,
		"desc": "Cria um círculo mágico que cura você continuamente e fere inimigos dentro.",
		"evolved_name": "Domínio Celestial",
		"evolved_desc": "Círculo amplo com cura dobrada e pulsos arcanos rápidos.",
		"color": Color("#FF80AB"),
	},
	"starfall": {
		"id": "starfall", "hero": "mystic_girl", "slot": 2, "type": "active",
		"name": "Chuva Estelar", "cooldown": 4.2, "damage_mult": 1.9, "radius": 110.0,
		"desc": "Invoca estrelas luminosas sobre os inimigos próximos causando dano em área.",
		"evolved_name": "Constelação Astral",
		"evolved_desc": "Bombardeio contínuo de 6 meteoros estelares.",
		"color": Color("#40C4FF"),
	},
	"aether_shield": {
		"id": "aether_shield", "hero": "mystic_girl", "slot": 3, "type": "active",
		"name": "Égide Etérea", "cooldown": 8.0, "damage_mult": 1.6, "radius": 115.0,
		"desc": "Escudo mágico temporário que reduz dano em 50% e repele monstros próximos.",
		"evolved_name": "Barreira Prismática",
		"evolved_desc": "Redução de 70% de dano e explosão arcana ao ativar.",
		"color": Color("#80D8FF"),
	},
	"mana_resonance": {
		"id": "mana_resonance", "hero": "mystic_girl", "slot": 0, "type": "passive",
		"name": "Ressonância de Mana", "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"desc": "Passiva Única: -8% de recarga de habilidades e +15 de alcance de coleta por nível.",
		"evolved_name": "Coração Estelar",
		"evolved_desc": "Magias quase sem pausa e alcance amplificado.",
		"color": Color("#CE93D8"),
	},

	# --- IRON FIST ---
	"meteor_slam": {
		"id": "meteor_slam", "hero": "iron_fist", "slot": 1, "type": "active",
		"name": "Impacto Sísmico", "cooldown": 4.0, "damage_mult": 2.6, "radius": 140.0,
		"desc": "Golpe no chão criando onda sísmica que atordoa e empurra inimigos.",
		"evolved_name": "Terremoto Titânico",
		"evolved_desc": "Onda sísmica dupla de raio enorme e atordoamento longo.",
		"color": Color("#FF9100"),
	},
	"hundred_punches": {
		"id": "hundred_punches", "hero": "iron_fist", "slot": 2, "type": "active",
		"name": "Rajada dos Cem Socos", "cooldown": 4.6, "damage_mult": 1.1, "radius": 80.0,
		"desc": "Série veloz de ondas de soco frontais em alta cadência.",
		"evolved_name": "Fúria dos Mil Punhos",
		"evolved_desc": "Rajada massiva perfurante com ondas douradas.",
		"color": Color("#FFD740"),
	},
	"titan_guard": {
		"id": "titan_guard", "hero": "iron_fist", "slot": 3, "type": "active",
		"name": "Guarda do Titã", "cooldown": 8.5, "damage_mult": 2.0, "radius": 120.0,
		"desc": "Concentra ki para ganhar +40% de dano e armadura por 4s, liberando pulso inicial.",
		"evolved_name": "Modo Super Lutador",
		"evolved_desc": "Aura dourada por 5,5s com regeneração e impacto extra.",
		"color": Color("#FF6D00"),
	},
	"fighting_spirit": {
		"id": "fighting_spirit", "hero": "iron_fist", "slot": 0, "type": "passive",
		"name": "Espírito de Luta", "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"desc": "Passiva Única: +18 HP Máximo e +8% de dano corpo a corpo por nível.",
		"evolved_name": "Vontade Inabalável",
		"evolved_desc": "Resistência heroica e golpes devastadores.",
		"color": Color("#FFAB40"),
	},

	# --- CYBER CAT ---
	"holo_drone": {
		"id": "holo_drone", "hero": "cyber_cat", "slot": 1, "type": "active",
		"name": "Holo-Drone Tático", "cooldown": 7.5, "damage_mult": 0.9, "radius": 260.0,
		"desc": "Posiciona um drone flutuante que atira lasers automaticamente nos monstros por 7s.",
		"evolved_name": "Esquadrão de Drones",
		"evolved_desc": "Invoca 2 drones sincronizados de disparo ultrarrápido.",
		"color": Color("#00E5FF"),
	},
	"neon_dash": {
		"id": "neon_dash", "hero": "cyber_cat", "slot": 2, "type": "active",
		"name": "Turbo Neon", "cooldown": 3.8, "damage_mult": 1.9, "radius": 72.0,
		"desc": "Propulsão elétrica rápida que deixa minas de choque atrás de você.",
		"evolved_name": "Hiper Propulsão",
		"evolved_desc": "Deixa 4 minas explosivas e concede bônus de velocidade.",
		"color": Color("#FF4081"),
	},
	"emp_overdrive": {
		"id": "emp_overdrive", "hero": "cyber_cat", "slot": 3, "type": "active",
		"name": "Pulso EMP", "cooldown": 6.2, "damage_mult": 2.0, "radius": 175.0,
		"desc": "Onda eletromagnética que congela/desacelera inimigos e acelera seus disparos.",
		"evolved_name": "Sobrecarga Cibernética",
		"evolved_desc": "Atordoa inimigos na tela próxima e dobra a cadência por 4s.",
		"color": Color("#18FFFF"),
	},
	"overclock_core": {
		"id": "overclock_core", "hero": "cyber_cat", "slot": 0, "type": "passive",
		"name": "Núcleo Overclock", "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"desc": "Passiva Única: +7% de velocidade e -7% de recarga por nível.",
		"evolved_name": "Processador Quântico",
		"evolved_desc": "Mobilidade máxima e habilidades sempre prontas.",
		"color": Color("#84FFFF"),
	},

	# --- PODERES UNIVERSAIS DESBLOQUEÁVEIS ---
	"lightning_orb": {
		"id": "lightning_orb", "hero": "universal", "slot": 0, "type": "auto",
		"unlock_wave": 0, "cooldown": 2.8, "damage_mult": 1.4, "radius": 220.0,
		"name": "Raio Celestial",
		"desc": "Poder Automático: Dispara relâmpagos periódicos no inimigo mais próximo.",
		"evolved_name": "Tempestade de Raios",
		"evolved_desc": "Atinge múltiplos alvos em sequência com explosão elétrica.",
		"color": Color("#FFF176"),
	},
	"orbital_blades": {
		"id": "orbital_blades", "hero": "universal", "slot": 0, "type": "auto",
		"unlock_wave": 2, "cooldown": 3.2, "damage_mult": 1.1, "radius": 115.0,
		"name": "Lâminas Orbitais",
		"desc": "Poder Automático: Dispara anel cortante de energia ao redor do herói.",
		"evolved_name": "Coroa de Lâminas",
		"evolved_desc": "Anel rápido e contínuo que repele hordas.",
		"color": Color("#80D8FF"),
	},
	"vampiric_fang": {
		"id": "vampiric_fang", "hero": "universal", "slot": 0, "type": "passive",
		"unlock_wave": 4, "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"name": "Presa Vampírica",
		"desc": "Passivo: Recupera vida ao abater inimigos (+1.5% roubo de vida por nível).",
		"evolved_name": "Sede Imortal",
		"evolved_desc": "Sustentação intensa mesmo contra chefes.",
		"color": Color("#FF5252"),
	},
	"magnet_aura": {
		"id": "magnet_aura", "hero": "universal", "slot": 0, "type": "passive",
		"unlock_wave": 0, "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"name": "Aura Magnética",
		"desc": "Passivo: +45 de raio de coleta de XP e moedas + +8% XP ganho.",
		"evolved_name": "Vórtice Estelar",
		"evolved_desc": "Atrai orbes e moedas de praticamente toda a arena.",
		"color": Color("#69F0AE"),
	},
	"critical_lens": {
		"id": "critical_lens", "hero": "universal", "slot": 0, "type": "passive",
		"unlock_wave": 0, "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"name": "Lente Crítica",
		"desc": "Passivo: +8% de chance de acerto crítico e +15% de dano crítico.",
		"evolved_name": "Olho do Protagonista",
		"evolved_desc": "Críticos frequentes com dano massivo.",
		"color": Color("#FFD740"),
	},
	"vitality_core": {
		"id": "vitality_core", "hero": "universal", "slot": 0, "type": "passive",
		"unlock_wave": 0, "cooldown": 0.0, "damage_mult": 0.0, "radius": 0.0,
		"name": "Núcleo Vital",
		"desc": "Passivo: +25 de Vida Máxima, cura imediata e +2 de armadura.",
		"evolved_name": "Coração Inquebrável",
		"evolved_desc": "Sobrevivência elevada contra ondas extremas.",
		"color": Color("#FF80AB"),
	},
}

const SKINS := {
	"blaze_kun": [
		{"id": "default", "name": "Chama Clássica", "price": 0, "desc": "Visual clássico de protagonista ardente.", "sprite": "res://Sprites/Characters/blaze_kun_default.png"},
		{"id": "azure", "name": "Chama Azul", "price": 120, "desc": "Fogo azul de alta temperatura. (Apenas cosmético)", "sprite": "res://Sprites/Characters/blaze_kun_azure.png"},
		{"id": "school", "name": "Uniforme Escolar", "price": 240, "desc": "Traje estiloso da Academia Anime. (Apenas cosmético)", "sprite": "res://Sprites/Characters/blaze_kun_school.png"},
	],
	"shadow_blade": [
		{"id": "default", "name": "Shinobi Sombrio", "price": 0, "desc": "Traje tradicional das sombras.", "sprite": "res://Sprites/Characters/shadow_blade_default.png"},
		{"id": "crimson", "name": "Lâmina Carmesim", "price": 150, "desc": "Manto vermelho de caçador noturno. (Apenas cosmético)", "sprite": "res://Sprites/Characters/shadow_blade_crimson.png"},
		{"id": "frost", "name": "Ninja Glacial", "price": 260, "desc": "Visual gélido com lâminas ciano. (Apenas cosmético)", "sprite": "res://Sprites/Characters/shadow_blade_frost.png"},
	],
	"mystic_girl": [
		{"id": "default", "name": "Guardiã Estelar", "price": 0, "desc": "Traje mágico clássico roxo e rosa.", "sprite": "res://Sprites/Characters/mystic_girl_default.png"},
		{"id": "yukata", "name": "Yukata de Festival", "price": 160, "desc": "Quimono festivo de verão japonês. (Apenas cosmético)", "sprite": "res://Sprites/Characters/mystic_girl_yukata.png"},
		{"id": "astral", "name": "Feiticeira Astral", "price": 280, "desc": "Vestes cósmicas de luz estelar. (Apenas cosmético)", "sprite": "res://Sprites/Characters/mystic_girl_astral.png"},
	],
	"iron_fist": [
		{"id": "default", "name": "Lutador Laranja", "price": 0, "desc": "Kimono clássico de treinamento pesado.", "sprite": "res://Sprites/Characters/iron_fist_default.png"},
		{"id": "dragon", "name": "Dragão Dourado", "price": 180, "desc": "Visual lendário de cabelo dourado. (Apenas cosmético)", "sprite": "res://Sprites/Characters/iron_fist_dragon.png"},
		{"id": "dojo", "name": "Mestre do Dojo", "price": 290, "desc": "Uniforme branco tradicional de campeão. (Apenas cosmético)", "sprite": "res://Sprites/Characters/iron_fist_dojo.png"},
	],
	"cyber_cat": [
		{"id": "default", "name": "Neko Ciano", "price": 0, "desc": "Armadura cibernética padrão neon.", "sprite": "res://Sprites/Characters/cyber_cat_default.png"},
		{"id": "gold", "name": "Neko Dourado", "price": 200, "desc": "Edição limitada de ouro e esmeralda. (Apenas cosmético)", "sprite": "res://Sprites/Characters/cyber_cat_gold.png"},
		{"id": "shadow", "name": "Hacker Noturno", "price": 320, "desc": "Chassi furtivo com visor violeta. (Apenas cosmético)", "sprite": "res://Sprites/Characters/cyber_cat_shadow.png"},
	],
}

const COSMETIC_AURAS := [
	{"id": "aura_none", "name": "Sem Aura Extra", "price": 0, "color": Color(1, 1, 1, 0), "desc": "Rastro padrão limpo."},
	{"id": "aura_sakura", "name": "Pétalas de Sakura", "price": 80, "color": Color("#FF80AB"), "desc": "Solta partículas rosas suaves ao correr."},
	{"id": "aura_flame", "name": "Aura Super Flame", "price": 140, "color": Color("#FF9100"), "desc": "Aura dourada/flamejante estilo anime."},
	{"id": "aura_cyber", "name": "Trilha Matrix Neon", "price": 180, "color": Color("#00E5FF"), "desc": "Rastro digital brilhante ao se mover."},
	{"id": "aura_starlight", "name": "Pó Estelar Astral", "price": 220, "color": Color("#E040FB"), "desc": "Brilhos violetas de energia cósmica."},
]

const COSMETIC_SPARKS := [
	{"id": "spark_default", "name": "Impacto Padrão", "price": 0, "color": Color("#FFE082"), "desc": "Faíscas clássicas ao acertar golpes."},
	{"id": "spark_anime_pink", "name": "Brilho Kawaii", "price": 90, "color": Color("#FF4081"), "desc": "Explosões vibrantes em magenta."},
	{"id": "spark_gold", "name": "Brilho Campeão", "price": 150, "color": Color("#FFD740"), "desc": "Faíscas douradas intensas."},
	{"id": "spark_void", "name": "Fenda Sombria", "price": 200, "color": Color("#B388FF"), "desc": "Efeitos roxos de corte dimensional."},
]

const DIFFICULTIES := {
	"easy": {
		"id": "easy", "name": "Fácil", "subtitle": "Aventura Tranquila",
		"desc": "Inimigos com menos vida e dano reduzido. Ideal para aprender cada herói.",
		"hp_mult": 0.75, "dmg_mult": 0.75, "speed_mult": 0.92, "count_mult": 0.85,
		"coin_mult": 0.9, "xp_mult": 1.1, "color": Color("#69F0AE"),
	},
	"normal": {
		"id": "normal", "name": "Normal", "subtitle": "Equilíbrio Clássico",
		"desc": "Experiência padrão de Anime Wave Heroes com escalada justa até o chefe final.",
		"hp_mult": 1.0, "dmg_mult": 1.0, "speed_mult": 1.0, "count_mult": 1.0,
		"coin_mult": 1.0, "xp_mult": 1.0, "color": Color("#40C4FF"),
	},
	"hard": {
		"id": "hard", "name": "Difícil", "subtitle": "Desafio Intenso",
		"desc": "Hordas maiores, monstros mais resistentes e +30% de Moedas Anime.",
		"hp_mult": 1.35, "dmg_mult": 1.25, "speed_mult": 1.08, "count_mult": 1.2,
		"coin_mult": 1.3, "xp_mult": 1.15, "color": Color("#FFAB40"),
	},
	"school": {
		"id": "school", "name": "Modo Escola", "subtitle": "MUITO DIFÍCIL • Caos Anime!",
		"desc": "Modo insano! Inimigos implacáveis, projéteis velozes e +65% de Moedas Anime.",
		"hp_mult": 1.75, "dmg_mult": 1.55, "speed_mult": 1.18, "count_mult": 1.4,
		"coin_mult": 1.65, "xp_mult": 1.25, "color": Color("#FF1744"),
	},
}

const MAPS := {
	"forest": {
		"id": "forest", "name": "Floresta Espiritual",
		"desc": "Bosque gigante com árvores antigas, flores brilhantes e vaga-lumes.",
		"tile": "res://Sprites/Tiles/arena_forest.png",
		"prop_col": 0,
		"border_color": Color("#69F0AE"),
		"bg_tint": Color("#133322"),
		"unlock_wave": 0,
		"unlock_hint": "Mapa inicial desbloqueado",
	},
	"clouds": {
		"id": "clouds", "name": "Reino nas Nuvens",
		"desc": "Arena celestial suspensa acima de nuvens fofas e pilares dourados.",
		"tile": "res://Sprites/Tiles/arena_clouds.png",
		"prop_col": 1,
		"border_color": Color("#80D8FF"),
		"bg_tint": Color("#3A86E8"),
		"unlock_wave": 0,
		"unlock_hint": "Mapa inicial desbloqueado",
	},
	"inferno": {
		"id": "inferno", "name": "Vale em Chamas",
		"desc": "Terreno vulcânico pegando fogo com rios de magma, brasas e chamas vivas.",
		"tile": "res://Sprites/Tiles/arena_inferno.png",
		"prop_col": 2,
		"border_color": Color("#FF5722"),
		"bg_tint": Color("#1C0B0E"),
		"unlock_wave": 0,
		"unlock_hint": "Mapa inicial desbloqueado",
	},
	"shrine": {
		"id": "shrine", "name": "Santuário das Sakuras",
		"desc": "Templo lunar cercado por cerejeiras em flor, portais Torii e pétalas brilhantes.",
		"tile": "res://Sprites/Tiles/arena_shrine.png",
		"prop_col": 4,
		"border_color": Color("#FF80AB"),
		"bg_tint": Color("#171929"),
		"unlock_wave": 0,
		"unlock_hint": "Mapa inicial desbloqueado",
	},
	"citadel": {
		"id": "citadel", "name": "Cidadela Astral",
		"desc": "Fortaleza sombria no limiar do vazio interdimensional com runas arcanas.",
		"tile": "res://Sprites/Tiles/arena_citadel.png",
		"prop_col": 3,
		"border_color": Color("#E040FB"),
		"bg_tint": Color("#110A1C"),
		"unlock_wave": 8,
		"unlock_hint": "Alcance a Onda 8",
	},
}

const ENEMIES := {
	"slime_oni": {
		"id": "slime_oni", "name": "Slime Oni", "ai": "melee",
		"sprite": "res://Sprites/Enemies/slime_oni.png",
		"hp": 38.0, "speed": 100.0, "damage": 10.0, "xp": 14, "coins": 2, "scale": 1.5,
	},
	"shadow_imp": {
		"id": "shadow_imp", "name": "Imp Veloz", "ai": "fast",
		"sprite": "res://Sprites/Enemies/shadow_imp.png",
		"hp": 26.0, "speed": 162.0, "damage": 9.0, "xp": 16, "coins": 2, "scale": 1.45,
	},
	"plasma_beetle": {
		"id": "plasma_beetle", "name": "Escaravelho Solar", "ai": "swarm",
		"sprite": "res://Sprites/Enemies/plasma_beetle.png",
		"hp": 30.0, "speed": 172.0, "damage": 11.0, "xp": 17, "coins": 2, "scale": 1.45,
	},
	"rune_mage": {
		"id": "rune_mage", "name": "Mago Rúnico", "ai": "ranged",
		"sprite": "res://Sprites/Enemies/rune_mage.png",
		"hp": 34.0, "speed": 88.0, "damage": 13.0, "xp": 22, "coins": 3, "scale": 1.55,
	},
	"armored_golem": {
		"id": "armored_golem", "name": "Golem Blindado", "ai": "tank",
		"sprite": "res://Sprites/Enemies/armored_golem.png",
		"hp": 118.0, "speed": 66.0, "damage": 20.0, "xp": 36, "coins": 5, "scale": 1.9,
	},
	"void_wisp": {
		"id": "void_wisp", "name": "Espírito do Vazio", "ai": "elite",
		"sprite": "res://Sprites/Enemies/void_wisp.png",
		"hp": 52.0, "speed": 138.0, "damage": 15.0, "xp": 28, "coins": 4, "scale": 1.55,
	},
	"frost_wolf": {
		"id": "frost_wolf", "name": "Lobo Gélido", "ai": "charger",
		"sprite": "res://Sprites/Enemies/frost_wolf.png",
		"hp": 44.0, "speed": 136.0, "damage": 14.0, "xp": 21, "coins": 3, "scale": 1.55,
	},
	"bomb_goblin": {
		"id": "bomb_goblin", "name": "Goblin Explosivo", "ai": "bomber",
		"sprite": "res://Sprites/Enemies/bomb_goblin.png",
		"hp": 32.0, "speed": 148.0, "damage": 26.0, "xp": 24, "coins": 4, "scale": 1.5,
	},
	"storm_sniper": {
		"id": "storm_sniper", "name": "Atirador Voltaico", "ai": "sniper",
		"sprite": "res://Sprites/Enemies/storm_sniper.png",
		"hp": 38.0, "speed": 92.0, "damage": 19.0, "xp": 26, "coins": 4, "scale": 1.6,
	},
	"necro_acolyte": {
		"id": "necro_acolyte", "name": "Acólito Sombrio", "ai": "summoner",
		"sprite": "res://Sprites/Enemies/necro_acolyte.png",
		"hp": 68.0, "speed": 86.0, "damage": 14.0, "xp": 34, "coins": 5, "scale": 1.65,
	},
	"crimson_samurai": {
		"id": "crimson_samurai", "name": "Samurai Carmesim", "ai": "samurai",
		"sprite": "res://Sprites/Enemies/crimson_samurai.png",
		"hp": 96.0, "speed": 118.0, "damage": 21.0, "xp": 40, "coins": 6, "scale": 1.75,
	},
	"phantom_reaper": {
		"id": "phantom_reaper", "name": "Ceifador Espectral", "ai": "reaper",
		"sprite": "res://Sprites/Enemies/phantom_reaper.png",
		"hp": 74.0, "speed": 134.0, "damage": 22.0, "xp": 38, "coins": 5, "scale": 1.7,
	},
	"magma_brute": {
		"id": "magma_brute", "name": "Bruto de Magma", "ai": "juggernaut",
		"sprite": "res://Sprites/Enemies/magma_brute.png",
		"hp": 148.0, "speed": 76.0, "damage": 25.0, "xp": 46, "coins": 7, "scale": 1.95,
	},
	"abyss_eye": {
		"id": "abyss_eye", "name": "Olho do Abismo", "ai": "beam_caster",
		"sprite": "res://Sprites/Enemies/abyss_eye.png",
		"hp": 64.0, "speed": 108.0, "damage": 18.0, "xp": 36, "coins": 5, "scale": 1.65,
	},
}

const BOSSES := {
	"kuro_oni": {
		"id": "kuro_oni", "name": "Kuro Oni, Senhor da Academia",
		"sprite": "res://Sprites/Bosses/boss_kuro_oni.png",
		"hp": 860.0, "speed": 108.0, "damage": 22.0, "xp": 180, "coins": 50, "scale": 2.25,
		"accent": Color("#FF1744"), "pattern": "oni",
	},
	"mecha_valkyrie": {
		"id": "mecha_valkyrie", "name": "Mecha Valkyrie MK-II",
		"sprite": "res://Sprites/Bosses/boss_mecha_valkyrie.png",
		"hp": 1580.0, "speed": 124.0, "damage": 28.0, "xp": 300, "coins": 85, "scale": 2.35,
		"accent": Color("#00E5FF"), "pattern": "valkyrie",
	},
	"void_shogun": {
		"id": "void_shogun", "name": "Shogun do Vazio",
		"sprite": "res://Sprites/Bosses/boss_void_shogun.png",
		"hp": 2500.0, "speed": 134.0, "damage": 34.0, "xp": 460, "coins": 130, "scale": 2.45,
		"accent": Color("#E040FB"), "pattern": "shogun",
	},
	"celestial_dragon": {
		"id": "celestial_dragon", "name": "Imperador Dragão Astral",
		"sprite": "res://Sprites/Bosses/boss_celestial_dragon.png",
		"hp": 3600.0, "speed": 140.0, "damage": 40.0, "xp": 680, "coins": 200, "scale": 2.6,
		"accent": Color("#00E676"), "pattern": "dragon",
	},
}


var _sprite_frames_cache: Dictionary = {}
var _portrait_cache: Dictionary = {}
var _proj_cache: Dictionary = {}
var _pickup_cache: Dictionary = {}
var _additive_material: CanvasItemMaterial = null
var _vfx_ramp_cache: Dictionary = {}


func _exit_tree() -> void:
	_sprite_frames_cache.clear()
	_portrait_cache.clear()
	_proj_cache.clear()
	_pickup_cache.clear()
	_additive_material = null
	_vfx_ramp_cache.clear()


func get_additive_material() -> CanvasItemMaterial:
	if _additive_material == null:
		_additive_material = CanvasItemMaterial.new()
		_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _additive_material


func get_vfx_fade_ramp(base_col: Color) -> Gradient:
	var key := base_col.to_rgba32()
	if _vfx_ramp_cache.has(key):
		return _vfx_ramp_cache[key]
	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(base_col.r, base_col.g, base_col.b, 0.92),
		Color(base_col.r, base_col.g, base_col.b, 0.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	if _vfx_ramp_cache.size() < 48:
		_vfx_ramp_cache[key] = grad
	return grad


func get_skin_data(hero_id: String, skin_id: String) -> Dictionary:
	var list: Array = SKINS.get(hero_id, [])
	for s in list:
		if s["id"] == skin_id:
			return s
	return list[0] if not list.is_empty() else {}


func get_cosmetic_aura(aura_id: String) -> Dictionary:
	for a in COSMETIC_AURAS:
		if a["id"] == aura_id:
			return a
	return COSMETIC_AURAS[0]


func get_cosmetic_spark(spark_id: String) -> Dictionary:
	for sp in COSMETIC_SPARKS:
		if sp["id"] == spark_id:
			return sp
	return COSMETIC_SPARKS[0]


func get_boss_for_wave(wave: int) -> Dictionary:
	var boss_index: int = maxi(0, (wave / 5) - 1)
	var keys := ["kuro_oni", "mecha_valkyrie", "void_shogun", "celestial_dragon"]
	return BOSSES[keys[boss_index % keys.size()]]
