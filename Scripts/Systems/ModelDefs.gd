class_name ModelDefs
extends RefCounted
## Definições procedurais de todos os modelos 3D do jogo, no estilo chibi anime.
## Convenção: pés em y = 0, frente do modelo em +Z, mão da arma no lado -X.

const SKIN := Color("#FFD9BF")
const DARK := Color("#120B1E")
const WHITE := Color("#FFFFFF")

const HERO_PALETTES := {
	"blaze_kun": {
		"default": {"hair": "#FF5A1F", "hair2": "#FFB300", "band": "#FFD54F", "top": "#D32F2F", "belt": "#FFC107", "scarf": "#FF7043", "pants": "#5A2318", "boots": "#FFB300", "blade": "#FF7A33", "eye": "#E65100"},
		"azure": {"hair": "#39B5F5", "hair2": "#E1F5FE", "band": "#FFFFFF", "top": "#1565C0", "belt": "#80D8FF", "scarf": "#29B6F6", "pants": "#0D2A55", "boots": "#00B8D4", "blade": "#7FDBFF", "eye": "#0091EA"},
		"school": {"hair": "#FF5A1F", "hair2": "#FFB300", "band": "#D32F2F", "top": "#F2F2F2", "belt": "#C62828", "scarf": "#FFC107", "pants": "#263238", "boots": "#5D4037", "blade": "#FF7A33", "eye": "#E65100"},
	},
	"shadow_blade": {
		"default": {"hood": "#4A148C", "mask": "#1A1030", "band": "#E1BEE7", "top": "#2A1A5E", "belt": "#E040FB", "scarf": "#AA00FF", "pants": "#1A1033", "boots": "#AA00FF", "blade": "#E040FB", "eye": "#F06CFF"},
		"crimson": {"hood": "#5D1A1A", "mask": "#1E0A0A", "band": "#FF5252", "top": "#8E1B1B", "belt": "#FFB300", "scarf": "#D32F2F", "pants": "#2A0E0E", "boots": "#FFB300", "blade": "#FF5252", "eye": "#FF8A80"},
		"frost": {"hood": "#E1F5FE", "mask": "#0D2A3A", "band": "#80DEEA", "top": "#0277BD", "belt": "#B2EBF2", "scarf": "#4FC3F7", "pants": "#0A3550", "boots": "#80DEEA", "blade": "#84FFFF", "eye": "#84FFFF"},
	},
	"mystic_girl": {
		"default": {"hair": "#FF6EB4", "crown": "#FFD54F", "dress": "#9C4DCC", "dress2": "#E1B3F0", "boots": "#FF80AB", "staff": "#FFC93C", "crystal": "#80D8FF", "eye": "#00B8D4"},
		"yukata": {"hair": "#7046A8", "crown": "#FFD54F", "dress": "#F48FB1", "dress2": "#FFE082", "boots": "#FFD54F", "staff": "#FFC93C", "crystal": "#FF80AB", "eye": "#AB47BC"},
		"astral": {"hair": "#8C9EFF", "crown": "#FFF176", "dress": "#3949AB", "dress2": "#FFF59D", "boots": "#FFD54F", "staff": "#FFF176", "crystal": "#FFF59D", "eye": "#536DFE"},
	},
	"iron_fist": {
		"default": {"hat": "#2B2B2B", "band": "#E53935", "hair": "#3E2723", "top": "#FF8F00", "belt": "#1E3A8A", "pants": "#1A237E", "boots": "#212121", "fist": "#FFC107", "eye": "#5D4037"},
		"dragon": {"hat": "#FFD54F", "band": "#E53935", "hair": "#FFD740", "top": "#FFC107", "belt": "#D32F2F", "pants": "#C62828", "boots": "#5D2E1A", "fist": "#FFE57F", "eye": "#00C853"},
		"dojo": {"hat": "#2B2B2B", "band": "#E53935", "hair": "#3E2723", "top": "#F5F5F5", "belt": "#212121", "pants": "#E0E0E0", "boots": "#424242", "fist": "#FF7043", "eye": "#5D4037"},
	},
	"cyber_cat": {
		"default": {"helmet": "#1E2A44", "inner": "#FF4081", "visor": "#00E5FF", "top": "#283593", "stripe": "#FF4081", "pants": "#1A2035", "boots": "#00E5FF", "blade": "#00E5FF"},
		"gold": {"helmet": "#C9A227", "inner": "#00E676", "visor": "#69F0AE", "top": "#9C7A1C", "stripe": "#00E676", "pants": "#3E3212", "boots": "#00C853", "blade": "#00E676"},
		"shadow": {"helmet": "#1A1030", "inner": "#E040FB", "visor": "#E040FB", "top": "#2D1B4E", "stripe": "#E040FB", "pants": "#120A22", "boots": "#AA00FF", "blade": "#D500F9"},
	},
}


static func define(mb: ModelBuilder, key: String) -> void:
	var p := key.split(":")
	match p[0]:
		"hero":
			_hero(mb, p[1], p[2] if p.size() > 2 else "default")
		"enemy":
			_enemy(mb, p[1])
		"boss":
			_boss(mb, p[1])
		"item":
			_item(mb, p[1])
		"prop":
			_prop(mb, p[1])
		_:
			mb.add("sphere", Vector3.ONE * 0.5, Vector3(0, 0.5, 0), Color.MAGENTA)


static func c(hex: String) -> Color:
	return Color(hex)


# ---------------------------------------------------------------------------
# Heróis
# ---------------------------------------------------------------------------

static func _palette(hero_id: String, skin_id: String) -> Dictionary:
	var hp: Dictionary = HERO_PALETTES.get(hero_id, HERO_PALETTES["blaze_kun"])
	var raw: Dictionary = hp.get(skin_id, hp["default"])
	var out := {}
	for k in raw.keys():
		out[k] = Color(str(raw[k]))
	return out


## Corpo chibi base: pernas, tronco, braços, cabeça e olhos de anime.
static func _base_body(mb: ModelBuilder, top: Color, pants: Color, boots: Color, sleeve: Color, eye: Color, face: bool = true, legs: bool = true) -> void:
	if legs:
		mb.group("leg_l", Vector3(0.14, 0.44, 0.0))
		mb.add("capsule", Vector3(0.18, 0.38, 0.18), Vector3(0.14, 0.26, 0.0), pants)
		mb.add("box", Vector3(0.21, 0.13, 0.31), Vector3(0.14, 0.065, 0.04), boots)
		mb.group("leg_r", Vector3(-0.14, 0.44, 0.0))
		mb.add("capsule", Vector3(0.18, 0.38, 0.18), Vector3(-0.14, 0.26, 0.0), pants)
		mb.add("box", Vector3(0.21, 0.13, 0.31), Vector3(-0.14, 0.065, 0.04), boots)

	mb.group("body")
	mb.add("capsule", Vector3(0.54, 0.56, 0.4), Vector3(0, 0.7, 0), top)
	mb.add("sphere", Vector3(0.8, 0.76, 0.76), Vector3(0, 1.28, 0), SKIN)
	mb.add("sphere", Vector3(0.12, 0.1, 0.1), Vector3(0, 1.2, 0.37), SKIN.darkened(0.06))
	if face:
		_anime_eyes(mb, Vector3(0, 1.25, 0.345), eye)

	mb.group("arm_l", Vector3(0.33, 0.88, 0.0))
	mb.add("capsule", Vector3(0.16, 0.36, 0.16), Vector3(0.35, 0.71, 0), sleeve)
	mb.add("sphere", Vector3(0.15, 0.15, 0.15), Vector3(0.36, 0.5, 0.01), SKIN)
	mb.group("arm_r", Vector3(-0.33, 0.88, 0.0))
	mb.add("capsule", Vector3(0.16, 0.36, 0.16), Vector3(-0.35, 0.71, 0), sleeve)
	mb.add("sphere", Vector3(0.15, 0.15, 0.15), Vector3(-0.36, 0.5, 0.01), SKIN)
	mb.group("body")


static func _anime_eyes(mb: ModelBuilder, center: Vector3, eye: Color, spacing: float = 0.15) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = center.x + spacing * sx
		mb.add("sphere", Vector3(0.13, 0.19, 0.06), Vector3(x, center.y, center.z), DARK)
		mb.add("sphere", Vector3(0.1, 0.13, 0.05), Vector3(x, center.y - 0.02, center.z + 0.012), eye, Vector3.ZERO, 0.45)
		mb.add("sphere", Vector3(0.045, 0.05, 0.03), Vector3(x + 0.025, center.y + 0.045, center.z + 0.03), WHITE, Vector3.ZERO, 1.0)
	mb.add("box", Vector3(0.07, 0.018, 0.02), Vector3(center.x, center.y - 0.17, center.z + 0.02), Color("#8C3B3B"))


static func _hero(mb: ModelBuilder, hero_id: String, skin_id: String) -> void:
	var pal := _palette(hero_id, skin_id)
	mb.set_meta_value("outline", true).set_meta_value("radius", 0.42).set_meta_value("height", 1.8)
	match hero_id:
		"blaze_kun":
			_base_body(mb, pal["top"], pal["pants"], pal["boots"], pal["top"], pal["eye"])
			mb.group("body")
			# Cabelo espetado flamejante
			mb.add("sphere", Vector3(0.88, 0.62, 0.86), Vector3(0, 1.44, -0.05), pal["hair"])
			var spikes := [
				[Vector3(0, 1.8, -0.02), Vector3(-8, 0, 0), 0.5],
				[Vector3(0.22, 1.72, 0.0), Vector3(0, 0, -32), 0.42],
				[Vector3(-0.22, 1.72, 0.0), Vector3(0, 0, 32), 0.42],
				[Vector3(0.0, 1.68, -0.26), Vector3(-42, 0, 0), 0.44],
				[Vector3(0.26, 1.6, -0.22), Vector3(-30, 0, -40), 0.38],
				[Vector3(-0.26, 1.6, -0.22), Vector3(-30, 0, 40), 0.38],
				[Vector3(0.36, 1.48, -0.05), Vector3(0, 0, -70), 0.3],
				[Vector3(-0.36, 1.48, -0.05), Vector3(0, 0, 70), 0.3],
			]
			for s in spikes:
				var h: float = s[2]
				mb.add("cone", Vector3(0.24, h, 0.24), s[0], pal["hair"], s[1])
				mb.add("cone", Vector3(0.12, h * 0.45, 0.12), (s[0] as Vector3) + (Basis.from_euler((s[1] as Vector3) * PI / 180.0) * Vector3(0, h * 0.38, 0)), pal["hair2"], s[1], 0.5)
			mb.add("cone", Vector3(0.16, 0.3, 0.12), Vector3(0.14, 1.52, 0.31), pal["hair"], Vector3(125, 0, -15))
			mb.add("cone", Vector3(0.16, 0.3, 0.12), Vector3(-0.1, 1.52, 0.32), pal["hair"], Vector3(125, 0, 12))
			mb.add("cyl", Vector3(0.84, 0.08, 0.82), Vector3(0, 1.4, 0.0), pal["band"])
			# Cachecol e capa
			mb.add("torus", Vector3(0.62, 0.34, 0.5), Vector3(0, 0.98, 0.0), pal["scarf"])
			mb.add("box", Vector3(0.16, 0.05, 0.5), Vector3(0.16, 0.92, -0.34), pal["scarf"], Vector3(28, 12, 0))
			mb.add("box", Vector3(0.5, 0.6, 0.05), Vector3(0, 0.66, -0.24), pal["scarf"].darkened(0.1), Vector3(-12, 0, 0))
			mb.add("cyl", Vector3(0.56, 0.08, 0.42), Vector3(0, 0.5, 0), pal["belt"])
			# Espada flamejante
			mb.group("arm_r")
			mb.add("box", Vector3(0.07, 0.07, 0.2), Vector3(-0.36, 0.5, 0.08), Color("#4E342E"))
			mb.add("box", Vector3(0.24, 0.05, 0.06), Vector3(-0.36, 0.5, 0.18), pal["belt"])
			mb.add("box", Vector3(0.06, 0.12, 0.8), Vector3(-0.36, 0.52, 0.6), pal["blade"], Vector3.ZERO, 1.2)
			mb.add("box", Vector3(0.14, 0.2, 0.85), Vector3(-0.36, 0.52, 0.62), pal["blade"], Vector3.ZERO, 1.0, true)
		"shadow_blade":
			_base_body(mb, pal["top"], pal["pants"], pal["boots"], pal["top"], pal["eye"], false)
			mb.group("body")
			mb.add("sphere", Vector3(0.9, 0.86, 0.88), Vector3(0, 1.31, -0.03), pal["hood"])
			mb.add("cone", Vector3(0.32, 0.4, 0.32), Vector3(0, 1.74, -0.14), pal["hood"], Vector3(-35, 0, 0))
			mb.add("sphere", Vector3(0.68, 0.5, 0.3), Vector3(0, 1.21, 0.24), pal["mask"])
			mb.add("box", Vector3(0.66, 0.1, 0.12), Vector3(0, 1.36, 0.33), pal["band"], Vector3.ZERO, 0.6)
			mb.add_pair("box", Vector3(0.12, 0.05, 0.04), Vector3(0.13, 1.25, 0.39), pal["eye"], Vector3(0, 0, -12), 1.6)
			mb.add("torus", Vector3(0.6, 0.32, 0.5), Vector3(0, 0.98, 0), pal["scarf"])
			mb.add("box", Vector3(0.14, 0.05, 0.7), Vector3(0.12, 0.92, -0.42), pal["scarf"], Vector3(22, 18, 0))
			mb.add("box", Vector3(0.14, 0.05, 0.6), Vector3(-0.06, 0.9, -0.4), pal["scarf"], Vector3(30, -10, 0))
			mb.add("cyl", Vector3(0.56, 0.07, 0.42), Vector3(0, 0.5, 0), pal["belt"], Vector3.ZERO, 0.4)
			mb.add_pair("box", Vector3(0.18, 0.05, 0.2), Vector3(0.3, 0.98, 0.0), pal["band"], Vector3(0, 0, -20))
			# Katana sombria
			mb.group("arm_r")
			mb.add("box", Vector3(0.06, 0.06, 0.24), Vector3(-0.36, 0.5, 0.1), DARK)
			mb.add("cyl", Vector3(0.18, 0.03, 0.18), Vector3(-0.36, 0.5, 0.22), pal["band"], Vector3(90, 0, 0))
			mb.add("box", Vector3(0.035, 0.09, 0.95), Vector3(-0.36, 0.53, 0.7), pal["blade"], Vector3(-4, 0, 0), 1.3)
			mb.add("box", Vector3(0.1, 0.18, 1.0), Vector3(-0.36, 0.53, 0.72), pal["blade"], Vector3(-4, 0, 0), 1.0, true)
			mb.group("arm_l")
			mb.add("box", Vector3(0.03, 0.06, 0.32), Vector3(0.36, 0.5, 0.14), pal["blade"], Vector3.ZERO, 1.0)
		"mystic_girl":
			_base_body(mb, pal["dress"], pal["dress"], pal["boots"], pal["dress2"], pal["eye"])
			mb.group("body")
			mb.add("robe", Vector3(0.82, 0.5, 0.76), Vector3(0, 0.5, 0), pal["dress"])
			mb.add("cyl", Vector3(0.84, 0.06, 0.78), Vector3(0, 0.27, 0), pal["dress2"], Vector3.ZERO, 0.3)
			mb.add("box", Vector3(0.18, 0.12, 0.08), Vector3(0, 0.86, 0.2), pal["dress2"], Vector3(0, 0, 45), 0.4)
			# Cabelo com coques e marias-chiquinhas
			mb.add("sphere", Vector3(0.9, 0.7, 0.88), Vector3(0, 1.42, -0.06), pal["hair"])
			mb.add("sphere", Vector3(0.74, 0.26, 0.32), Vector3(0, 1.52, 0.25), pal["hair"], Vector3(-12, 0, 0))
			mb.add_pair("sphere", Vector3(0.36, 0.36, 0.36), Vector3(0.43, 1.56, -0.06), pal["hair"])
			mb.add_pair("capsule", Vector3(0.24, 0.72, 0.24), Vector3(0.52, 1.1, -0.12), pal["hair"], Vector3(0, 0, 10))
			mb.add("cone", Vector3(0.18, 0.24, 0.18), Vector3(0, 1.84, 0.06), pal["crown"], Vector3.ZERO, 0.6)
			mb.add_pair("cone", Vector3(0.1, 0.16, 0.1), Vector3(0.13, 1.8, 0.08), pal["crown"], Vector3(0, 0, -20), 0.6)
			# Cajado estelar
			mb.group("arm_r")
			mb.add("cyl", Vector3(0.06, 1.45, 0.06), Vector3(-0.37, 0.78, 0.06), pal["staff"])
			mb.add("torus", Vector3(0.3, 0.3, 0.3), Vector3(-0.37, 1.5, 0.06), pal["staff"], Vector3(90, 0, 0), 0.4)
			mb.add("gem", Vector3(0.2, 0.34, 0.2), Vector3(-0.37, 1.52, 0.06), pal["crystal"], Vector3.ZERO, 1.4)
			mb.add("sphere", Vector3(0.42, 0.42, 0.42), Vector3(-0.37, 1.52, 0.06), pal["crystal"], Vector3.ZERO, 1.0, true)
		"iron_fist":
			_base_body(mb, pal["top"], pal["pants"], pal["boots"], pal["top"], pal["eye"])
			mb.group("body")
			mb.add("sphere", Vector3(0.82, 0.5, 0.8), Vector3(0, 1.45, -0.06), pal["hair"])
			mb.add("cone", Vector3(1.25, 0.42, 1.25), Vector3(0, 1.72, 0.0), pal["hat"])
			mb.add("cyl", Vector3(0.7, 0.09, 0.68), Vector3(0, 1.56, 0.0), pal["band"])
			mb.add("box", Vector3(0.12, 0.06, 0.45), Vector3(0.18, 1.5, -0.4), pal["band"], Vector3(35, 15, 0))
			mb.add("box", Vector3(0.2, 0.32, 0.06), Vector3(0, 0.75, 0.19), pal["top"].lightened(0.2))
			mb.add("cyl", Vector3(0.58, 0.1, 0.44), Vector3(0, 0.52, 0), pal["belt"])
			mb.add("box", Vector3(0.12, 0.22, 0.05), Vector3(0.12, 0.42, 0.22), pal["belt"], Vector3(0, 0, 15))
			# Manoplas douradas
			mb.group("arm_l")
			mb.add("sphere", Vector3(0.34, 0.32, 0.36), Vector3(0.37, 0.48, 0.03), pal["fist"], Vector3.ZERO, 0.35)
			mb.add("cyl", Vector3(0.24, 0.1, 0.24), Vector3(0.36, 0.62, 0.0), pal["band"])
			mb.group("arm_r")
			mb.add("sphere", Vector3(0.34, 0.32, 0.36), Vector3(-0.37, 0.48, 0.03), pal["fist"], Vector3.ZERO, 0.35)
			mb.add("cyl", Vector3(0.24, 0.1, 0.24), Vector3(-0.36, 0.62, 0.0), pal["band"])
		"cyber_cat":
			_base_body(mb, pal["top"], pal["pants"], pal["boots"], pal["top"], pal["visor"], false)
			mb.group("body")
			mb.add("sphere", Vector3(0.88, 0.82, 0.86), Vector3(0, 1.3, -0.01), pal["helmet"])
			mb.add_pair("cone", Vector3(0.24, 0.38, 0.14), Vector3(0.27, 1.76, -0.02), pal["helmet"], Vector3(0, 0, -22))
			mb.add_pair("cone", Vector3(0.13, 0.22, 0.05), Vector3(0.265, 1.74, 0.05), pal["inner"], Vector3(0, 0, -22), 0.8)
			mb.add("box", Vector3(0.7, 0.16, 0.14), Vector3(0, 1.28, 0.34), pal["visor"], Vector3.ZERO, 1.5)
			mb.add("box", Vector3(0.78, 0.22, 0.1), Vector3(0, 1.28, 0.36), pal["visor"], Vector3.ZERO, 1.0, true)
			mb.add("box", Vector3(0.34, 0.07, 0.05), Vector3(0, 0.76, 0.2), pal["stripe"], Vector3.ZERO, 0.9)
			mb.add_pair("box", Vector3(0.2, 0.12, 0.3), Vector3(0.3, 0.98, 0), pal["helmet"], Vector3(0, 0, -18))
			mb.add("cyl", Vector3(0.56, 0.07, 0.42), Vector3(0, 0.5, 0), pal["stripe"], Vector3.ZERO, 0.6)
			mb.add("box", Vector3(0.3, 0.36, 0.14), Vector3(0, 0.82, -0.24), pal["helmet"])
			mb.add_pair("cyl", Vector3(0.08, 0.1, 0.08), Vector3(0.09, 0.82, -0.32), pal["visor"], Vector3(90, 0, 0), 1.2)
			# Lâminas de plasma nos braços
			for side in ["arm_l", "arm_r"]:
				var sx := 1.0 if side == "arm_l" else -1.0
				mb.group(side)
				mb.add("box", Vector3(0.2, 0.18, 0.22), Vector3(0.36 * sx, 0.58, 0.0), pal["helmet"])
				mb.add("prism", Vector3(0.05, 0.62, 0.16), Vector3(0.38 * sx, 0.56, 0.36), pal["blade"], Vector3(90, 0, 0), 1.5)
				mb.add("box", Vector3(0.12, 0.2, 0.66), Vector3(0.38 * sx, 0.56, 0.36), pal["blade"], Vector3.ZERO, 1.0, true)


# ---------------------------------------------------------------------------
# Monstros
# ---------------------------------------------------------------------------

static func _enemy(mb: ModelBuilder, eid: String) -> void:
	match eid:
		"slime_oni":
			mb.set_meta_value("anim", "slime").set_meta_value("radius", 0.48).set_meta_value("height", 1.0)
			var body := c("#E8435A")
			mb.add("sphere", Vector3(1.0, 0.82, 0.96), Vector3(0, 0.41, 0), body)
			mb.add("sphere", Vector3(0.62, 0.42, 0.3), Vector3(0, 0.3, 0.34), body.lightened(0.25))
			mb.add("sphere", Vector3(0.22, 0.14, 0.12), Vector3(-0.2, 0.68, 0.22), body.lightened(0.5), Vector3.ZERO, 0.5)
			mb.add_pair("cone", Vector3(0.15, 0.34, 0.15), Vector3(0.22, 0.86, 0.04), c("#FFC107"), Vector3(0, 0, -22))
			mb.add_pair("sphere", Vector3(0.2, 0.15, 0.09), Vector3(0.16, 0.53, 0.42), WHITE)
			mb.add_pair("sphere", Vector3(0.08, 0.09, 0.05), Vector3(0.15, 0.52, 0.47), DARK)
			mb.add_pair("box", Vector3(0.2, 0.045, 0.04), Vector3(0.16, 0.64, 0.43), DARK, Vector3(0, 0, -20))
			mb.add_pair("cone", Vector3(0.07, 0.11, 0.07), Vector3(0.09, 0.3, 0.46), WHITE, Vector3(180, 0, 0))
		"shadow_imp":
			mb.set_meta_value("anim", "hover").set_meta_value("radius", 0.4).set_meta_value("height", 1.5).set_meta_value("hover", 0.3)
			var b := c("#6A3FB5")
			mb.add("sphere", Vector3(0.52, 0.56, 0.46), Vector3(0, 0.72, 0), b)
			mb.add("sphere", Vector3(0.58, 0.56, 0.54), Vector3(0, 1.14, 0.03), b)
			mb.add_pair("cone", Vector3(0.09, 0.26, 0.09), Vector3(0.16, 1.44, 0.0), c("#FFC107"), Vector3(0, 0, -25))
			mb.add_pair("box", Vector3(0.12, 0.05, 0.04), Vector3(0.11, 1.17, 0.29), c("#FF4FD8"), Vector3(0, 0, 18), 1.6)
			mb.add("cone", Vector3(0.09, 0.55, 0.09), Vector3(0, 0.5, -0.32), b, Vector3(-120, 0, 0))
			mb.add("prism", Vector3(0.16, 0.16, 0.05), Vector3(0, 0.3, -0.52), b, Vector3(-120, 0, 0))
			mb.add_pair("sphere", Vector3(0.16, 0.2, 0.16), Vector3(0.12, 0.42, 0.03), b.darkened(0.2))
			mb.group("wing_l", Vector3(0.18, 0.95, -0.14))
			mb.add("box", Vector3(0.62, 0.42, 0.04), Vector3(0.5, 1.05, -0.18), c("#3E2470"), Vector3(0, 0, -18))
			mb.add("box", Vector3(0.5, 0.05, 0.05), Vector3(0.48, 1.24, -0.18), c("#FF4FD8"), Vector3(0, 0, -18), 0.8)
			mb.group("wing_r", Vector3(-0.18, 0.95, -0.14))
			mb.add("box", Vector3(0.62, 0.42, 0.04), Vector3(-0.5, 1.05, -0.18), c("#3E2470"), Vector3(0, 0, 18))
			mb.add("box", Vector3(0.5, 0.05, 0.05), Vector3(-0.48, 1.24, -0.18), c("#FF4FD8"), Vector3(0, 0, 18), 0.8)
		"plasma_beetle":
			mb.set_meta_value("anim", "slime").set_meta_value("radius", 0.46).set_meta_value("height", 0.9)
			var shell := c("#5D3A2A")
			mb.add("sphere", Vector3(0.92, 0.56, 0.95), Vector3(0, 0.42, 0), shell)
			mb.add("sphere", Vector3(0.34, 0.34, 0.2), Vector3(0, 0.46, 0.42), c("#FF9100"), Vector3.ZERO, 1.6)
			mb.add("sphere", Vector3(0.55, 0.55, 0.3), Vector3(0, 0.46, 0.44), c("#FF9100"), Vector3.ZERO, 1.0, true)
			for i in 7:
				var a := TAU * float(i) / 7.0
				var pos := Vector3(cos(a) * 0.34, 0.66, sin(a) * 0.34)
				mb.add("cone", Vector3(0.14, 0.32, 0.14), pos, c("#FFC107"), Vector3(rad_to_deg(sin(a)) * 0.5, 0, -rad_to_deg(cos(a)) * 0.5))
			for i in 3:
				var z := -0.25 + float(i) * 0.25
				mb.add_pair("capsule", Vector3(0.07, 0.34, 0.07), Vector3(0.5, 0.15, z), shell.darkened(0.3), Vector3(0, 0, -55))
		"rune_mage":
			_robed(mb, c("#283593"), c("#1A237E"), c("#0D0B1A"), c("#40C4FF"), c("#FFC107"))
			mb.group("arm_r", Vector3(-0.32, 0.86, 0))
			mb.add("capsule", Vector3(0.17, 0.36, 0.17), Vector3(-0.36, 0.7, 0.05), c("#283593"))
			mb.add("cyl", Vector3(0.05, 1.45, 0.05), Vector3(-0.4, 0.76, 0.12), c("#8D6E63"))
			mb.add("gem", Vector3(0.18, 0.3, 0.18), Vector3(-0.4, 1.55, 0.12), c("#40C4FF"), Vector3.ZERO, 1.5)
			mb.add("sphere", Vector3(0.36, 0.36, 0.36), Vector3(-0.4, 1.55, 0.12), c("#40C4FF"), Vector3.ZERO, 1.0, true)
		"armored_golem":
			mb.set_meta_value("radius", 0.6).set_meta_value("height", 1.8)
			var g := c("#5F6B7A")
			var gd := c("#3D4652")
			mb.group("leg_l", Vector3(0.24, 0.55, 0))
			mb.add("box", Vector3(0.32, 0.55, 0.34), Vector3(0.24, 0.28, 0), gd)
			mb.group("leg_r", Vector3(-0.24, 0.55, 0))
			mb.add("box", Vector3(0.32, 0.55, 0.34), Vector3(-0.24, 0.28, 0), gd)
			mb.group("body")
			mb.add("box", Vector3(1.0, 0.82, 0.72), Vector3(0, 0.98, 0), g)
			mb.add("box", Vector3(0.28, 0.28, 0.08), Vector3(0, 1.0, 0.37), c("#FF9100"), Vector3(0, 0, 45), 1.6)
			mb.add("box", Vector3(0.45, 0.45, 0.1), Vector3(0, 1.0, 0.38), c("#FF9100"), Vector3(0, 0, 45), 1.0, true)
			mb.add("box", Vector3(0.46, 0.42, 0.44), Vector3(0, 1.56, 0.02), gd)
			mb.add("box", Vector3(0.34, 0.07, 0.05), Vector3(0, 1.58, 0.25), c("#FFB74D"), Vector3.ZERO, 1.6)
			mb.add_pair("cone", Vector3(0.32, 0.48, 0.32), Vector3(0.6, 1.44, 0), c("#D4A017"), Vector3(0, 0, -32))
			mb.group("arm_l", Vector3(0.62, 1.28, 0))
			mb.add("box", Vector3(0.3, 0.68, 0.32), Vector3(0.64, 0.92, 0), g)
			mb.add("box", Vector3(0.38, 0.32, 0.38), Vector3(0.64, 0.5, 0.03), gd)
			mb.group("arm_r", Vector3(-0.62, 1.28, 0))
			mb.add("box", Vector3(0.3, 0.68, 0.32), Vector3(-0.64, 0.92, 0), g)
			mb.add("box", Vector3(0.38, 0.32, 0.38), Vector3(-0.64, 0.5, 0.03), gd)
		"void_wisp":
			mb.set_meta_value("anim", "hover").set_meta_value("radius", 0.42).set_meta_value("height", 1.6).set_meta_value("hover", 0.25)
			var v := c("#7C3AED")
			mb.add("sphere", Vector3(0.66, 0.64, 0.64), Vector3(0, 0.92, 0), v, Vector3.ZERO, 0.7)
			mb.add("cone", Vector3(0.5, 0.75, 0.5), Vector3(0, 1.38, -0.06), v, Vector3(-18, 0, 0), 0.7)
			mb.add("sphere", Vector3(0.95, 1.05, 0.95), Vector3(0, 1.0, 0), c("#5E35B1"), Vector3.ZERO, 1.0, true)
			mb.add("sphere", Vector3(0.26, 0.26, 0.1), Vector3(0, 0.95, 0.3), WHITE, Vector3.ZERO, 0.8)
			mb.add("sphere", Vector3(0.12, 0.14, 0.06), Vector3(0, 0.95, 0.35), c("#00E5FF"), Vector3.ZERO, 2.0)
			mb.group("orbit", Vector3(0, 0.95, 0))
			for i in 3:
				var a := TAU * float(i) / 3.0
				mb.add("gem", Vector3(0.14, 0.26, 0.14), Vector3(cos(a) * 0.62, 0.95, sin(a) * 0.62), c("#E040FB"), Vector3.ZERO, 1.4)
		"frost_wolf":
			mb.set_meta_value("anim", "quad").set_meta_value("radius", 0.5).set_meta_value("height", 1.2)
			var f := c("#9ED8F5")
			var fd := c("#6FB6DE")
			mb.add("capsule", Vector3(0.46, 1.0, 0.46), Vector3(0, 0.66, -0.02), f, Vector3(90, 0, 0))
			mb.add("sphere", Vector3(0.52, 0.52, 0.5), Vector3(0, 0.72, 0.34), f.lightened(0.2))
			mb.add("box", Vector3(0.38, 0.34, 0.4), Vector3(0, 0.94, 0.62), f)
			mb.add("box", Vector3(0.22, 0.17, 0.28), Vector3(0, 0.86, 0.9), f.lightened(0.15))
			mb.add("sphere", Vector3(0.08, 0.07, 0.07), Vector3(0, 0.88, 1.04), DARK)
			mb.add_pair("cone", Vector3(0.12, 0.24, 0.08), Vector3(0.12, 1.18, 0.58), fd)
			mb.add_pair("box", Vector3(0.08, 0.04, 0.04), Vector3(0.11, 1.0, 0.83), c("#00E5FF"), Vector3(0, 0, -15), 2.0)
			mb.add("cone", Vector3(0.16, 0.55, 0.16), Vector3(0, 0.8, -0.58), f, Vector3(-62, 0, 0))
			for z in [-0.28, 0.0, 0.26]:
				mb.add("cone", Vector3(0.11, 0.34, 0.11), Vector3(0, 0.98, z), c("#E1F5FE"), Vector3(-20, 0, 0), 0.6)
			var legs := {"leg_fl": Vector3(0.16, 0.48, 0.34), "leg_fr": Vector3(-0.16, 0.48, 0.34), "leg_bl": Vector3(0.16, 0.48, -0.34), "leg_br": Vector3(-0.16, 0.48, -0.34)}
			for ln in legs.keys():
				var lp: Vector3 = legs[ln]
				mb.group(ln, lp)
				mb.add("capsule", Vector3(0.13, 0.48, 0.13), Vector3(lp.x, 0.24, lp.z), fd)
		"bomb_goblin":
			mb.set_meta_value("radius", 0.38).set_meta_value("height", 1.6)
			var gr := c("#7CB342")
			mb.group("leg_l", Vector3(0.12, 0.32, 0))
			mb.add("capsule", Vector3(0.15, 0.3, 0.15), Vector3(0.12, 0.18, 0), c("#4E342E"))
			mb.add("box", Vector3(0.17, 0.1, 0.24), Vector3(0.12, 0.05, 0.04), gr.darkened(0.3))
			mb.group("leg_r", Vector3(-0.12, 0.32, 0))
			mb.add("capsule", Vector3(0.15, 0.3, 0.15), Vector3(-0.12, 0.18, 0), c("#4E342E"))
			mb.add("box", Vector3(0.17, 0.1, 0.24), Vector3(-0.12, 0.05, 0.04), gr.darkened(0.3))
			mb.group("body")
			mb.add("sphere", Vector3(0.56, 0.52, 0.46), Vector3(0, 0.56, 0), c("#6D4C41"))
			mb.add("sphere", Vector3(0.6, 0.56, 0.56), Vector3(0, 0.98, 0.02), gr)
			mb.add_pair("cone", Vector3(0.14, 0.4, 0.08), Vector3(0.36, 1.02, 0.0), gr, Vector3(0, 0, -78))
			mb.add_pair("sphere", Vector3(0.14, 0.13, 0.06), Vector3(0.12, 1.02, 0.26), c("#FFEB3B"), Vector3.ZERO, 0.6)
			mb.add_pair("sphere", Vector3(0.06, 0.07, 0.04), Vector3(0.12, 1.02, 0.3), DARK)
			mb.add("box", Vector3(0.2, 0.04, 0.04), Vector3(0, 0.86, 0.28), DARK)
			mb.add("sphere", Vector3(0.44, 0.44, 0.44), Vector3(0, 1.44, -0.02), c("#263238"))
			mb.add("cyl", Vector3(0.12, 0.08, 0.12), Vector3(0, 1.66, -0.02), c("#455A64"))
			mb.add("cyl", Vector3(0.03, 0.14, 0.03), Vector3(0, 1.76, -0.02), c("#8D6E63"))
			mb.add("sphere", Vector3(0.1, 0.1, 0.1), Vector3(0, 1.85, -0.02), c("#FFAB00"), Vector3.ZERO, 2.4)
			mb.add("sphere", Vector3(0.26, 0.26, 0.26), Vector3(0, 1.85, -0.02), c("#FF6D00"), Vector3.ZERO, 1.0, true)
			mb.group("arm_l", Vector3(0.28, 0.72, 0))
			mb.add("capsule", Vector3(0.12, 0.34, 0.12), Vector3(0.32, 0.56, 0), gr)
			mb.group("arm_r", Vector3(-0.28, 0.72, 0))
			mb.add("capsule", Vector3(0.12, 0.34, 0.12), Vector3(-0.32, 0.56, 0), gr)
		"storm_sniper":
			mb.set_meta_value("radius", 0.38).set_meta_value("height", 1.8)
			var cl := c("#22345C")
			_simple_legs(mb, c("#16223C"), c("#0E1626"))
			mb.group("body")
			mb.add("tcyl", Vector3(0.64, 0.75, 0.52), Vector3(0, 0.72, 0), cl)
			mb.add("sphere", Vector3(0.56, 0.54, 0.54), Vector3(0, 1.3, 0), c("#0E1626"))
			mb.add("box", Vector3(0.44, 0.08, 0.08), Vector3(0, 1.32, 0.24), c("#00E5FF"), Vector3.ZERO, 2.0)
			mb.add("cone", Vector3(1.0, 0.34, 1.0), Vector3(0, 1.62, 0), c("#1A2A4A"))
			mb.add("torus", Vector3(0.9, 0.2, 0.9), Vector3(0, 1.48, 0), c("#00E5FF"), Vector3.ZERO, 0.6)
			mb.group("arm_r", Vector3(-0.3, 0.98, 0))
			mb.add("capsule", Vector3(0.15, 0.34, 0.15), Vector3(-0.32, 0.86, 0.1), cl, Vector3(-60, 0, 0))
			mb.add("box", Vector3(0.1, 0.12, 1.1), Vector3(-0.3, 0.9, 0.5), c("#263238"))
			mb.add("box", Vector3(0.04, 0.04, 0.95), Vector3(-0.3, 0.97, 0.55), c("#00E5FF"), Vector3.ZERO, 1.8)
		"necro_acolyte":
			_robed(mb, c("#1B3A2A"), c("#102619"), c("#CFD8DC"), c("#00E676"), c("#2E7D32"))
			mb.group("arm_r", Vector3(-0.32, 0.86, 0))
			mb.add("capsule", Vector3(0.17, 0.36, 0.17), Vector3(-0.36, 0.7, 0.05), c("#1B3A2A"))
			mb.add("cyl", Vector3(0.05, 1.45, 0.05), Vector3(-0.4, 0.76, 0.12), c("#BCAAA4"))
			mb.add("sphere", Vector3(0.22, 0.22, 0.22), Vector3(-0.4, 1.55, 0.12), c("#00E676"), Vector3.ZERO, 1.8)
			mb.add("sphere", Vector3(0.42, 0.42, 0.42), Vector3(-0.4, 1.55, 0.12), c("#00E676"), Vector3.ZERO, 1.0, true)
		"crimson_samurai":
			mb.set_meta_value("radius", 0.44).set_meta_value("height", 1.9)
			var r := c("#C62828")
			_simple_legs(mb, c("#2A0E0E"), c("#1A0505"))
			mb.group("body")
			mb.add("box", Vector3(0.62, 0.55, 0.42), Vector3(0, 0.76, 0), r)
			mb.add("tcyl", Vector3(0.72, 0.28, 0.52), Vector3(0, 0.46, 0), c("#8E1B1B"))
			mb.add("box", Vector3(0.5, 0.06, 0.44), Vector3(0, 0.62, 0), c("#FFC107"))
			mb.add_pair("box", Vector3(0.32, 0.1, 0.38), Vector3(0.4, 1.02, 0), c("#B71C1C"), Vector3(0, 0, -22))
			mb.add("sphere", Vector3(0.64, 0.6, 0.6), Vector3(0, 1.3, 0), c("#3E0A0A"))
			mb.add("box", Vector3(0.42, 0.3, 0.1), Vector3(0, 1.24, 0.28), c("#1A0505"))
			mb.add_pair("box", Vector3(0.12, 0.05, 0.04), Vector3(0.1, 1.3, 0.34), c("#FFD740"), Vector3(0, 0, -15), 2.0)
			mb.add_pair("cone", Vector3(0.09, 0.5, 0.09), Vector3(0.2, 1.68, 0.08), c("#FFC107"), Vector3(10, 0, -32), 0.3)
			mb.add("cone", Vector3(0.7, 0.16, 0.66), Vector3(0, 1.52, 0), r)
			mb.group("arm_l", Vector3(0.36, 0.92, 0))
			mb.add("capsule", Vector3(0.16, 0.36, 0.16), Vector3(0.38, 0.74, 0), r)
			mb.group("arm_r", Vector3(-0.36, 0.92, 0))
			mb.add("capsule", Vector3(0.16, 0.36, 0.16), Vector3(-0.38, 0.74, 0), r)
			mb.add("box", Vector3(0.06, 0.06, 0.22), Vector3(-0.38, 0.54, 0.1), DARK)
			mb.add("box", Vector3(0.035, 0.09, 1.0), Vector3(-0.38, 0.56, 0.72), c("#ECEFF1"), Vector3.ZERO, 0.5)
		"phantom_reaper":
			mb.set_meta_value("anim", "hover").set_meta_value("radius", 0.45).set_meta_value("height", 2.0).set_meta_value("hover", 0.25)
			var pr := c("#4A148C")
			mb.add("robe", Vector3(0.82, 1.2, 0.72), Vector3(0, 0.62, 0), pr)
			mb.add("sphere", Vector3(0.64, 0.64, 0.62), Vector3(0, 1.36, 0), c("#311B92"))
			mb.add("cone", Vector3(0.3, 0.32, 0.3), Vector3(0, 1.72, -0.12), c("#311B92"), Vector3(-30, 0, 0))
			mb.add("sphere", Vector3(0.44, 0.38, 0.26), Vector3(0, 1.3, 0.2), c("#0A0014"))
			mb.add_pair("sphere", Vector3(0.08, 0.06, 0.05), Vector3(0.09, 1.33, 0.32), c("#FF4FD8"), Vector3.ZERO, 2.2)
			for i in 3:
				mb.add("box", Vector3(0.34 - float(i) * 0.06, 0.04, 0.04), Vector3(0, 0.95 - float(i) * 0.12, 0.3), c("#B388FF"), Vector3(-12, 0, 0), 0.9)
			mb.group("arm_r", Vector3(-0.34, 1.0, 0))
			mb.add("capsule", Vector3(0.16, 0.4, 0.16), Vector3(-0.38, 0.84, 0.06), pr)
			mb.add("cyl", Vector3(0.05, 1.7, 0.05), Vector3(-0.42, 0.95, 0.16), c("#5D4037"))
			mb.add("box", Vector3(0.05, 0.14, 0.78), Vector3(-0.42, 1.74, 0.48), c("#E1BEE7"), Vector3(-18, 0, 0), 0.6)
			mb.add("box", Vector3(0.12, 0.24, 0.82), Vector3(-0.42, 1.74, 0.48), c("#E040FB"), Vector3(-18, 0, 0), 1.0, true)
		"magma_brute":
			mb.set_meta_value("radius", 0.62).set_meta_value("height", 2.0)
			var rk := c("#3E2723")
			var lava := c("#FF6D00")
			mb.group("leg_l", Vector3(0.26, 0.55, 0))
			mb.add("box", Vector3(0.34, 0.55, 0.36), Vector3(0.26, 0.28, 0), rk)
			mb.group("leg_r", Vector3(-0.26, 0.55, 0))
			mb.add("box", Vector3(0.34, 0.55, 0.36), Vector3(-0.26, 0.28, 0), rk)
			mb.group("body")
			mb.add("tcyl", Vector3(1.1, 0.95, 0.8), Vector3(0, 1.0, 0), rk, Vector3(180, 0, 0))
			mb.add("box", Vector3(0.08, 0.55, 0.05), Vector3(0, 0.95, 0.4), lava, Vector3.ZERO, 2.0)
			mb.add_pair("box", Vector3(0.06, 0.35, 0.05), Vector3(0.16, 1.05, 0.38), lava, Vector3(0, 0, -35), 2.0)
			mb.add("sphere", Vector3(0.6, 0.5, 0.5), Vector3(0, 1.0, 0.36), lava, Vector3.ZERO, 1.0, true)
			mb.add("box", Vector3(0.48, 0.4, 0.42), Vector3(0, 1.62, 0.06), rk.darkened(0.2))
			mb.add_pair("box", Vector3(0.1, 0.06, 0.04), Vector3(0.11, 1.64, 0.28), c("#FFD740"), Vector3.ZERO, 2.2)
			mb.add_pair("cone", Vector3(0.14, 0.36, 0.14), Vector3(0.24, 1.9, 0.04), lava, Vector3(0, 0, -25), 1.0)
			mb.group("arm_l", Vector3(0.62, 1.32, 0))
			mb.add("box", Vector3(0.3, 0.62, 0.32), Vector3(0.66, 0.98, 0), rk)
			mb.add("sphere", Vector3(0.48, 0.46, 0.48), Vector3(0.68, 0.55, 0.04), rk.lightened(0.1))
			mb.add("sphere", Vector3(0.3, 0.3, 0.3), Vector3(0.68, 0.55, 0.2), lava, Vector3.ZERO, 1.6)
			mb.group("arm_r", Vector3(-0.62, 1.32, 0))
			mb.add("box", Vector3(0.3, 0.62, 0.32), Vector3(-0.66, 0.98, 0), rk)
			mb.add("sphere", Vector3(0.48, 0.46, 0.48), Vector3(-0.68, 0.55, 0.04), rk.lightened(0.1))
			mb.add("sphere", Vector3(0.3, 0.3, 0.3), Vector3(-0.68, 0.55, 0.2), lava, Vector3.ZERO, 1.6)
		"abyss_eye":
			mb.set_meta_value("anim", "hover").set_meta_value("radius", 0.5).set_meta_value("height", 1.8).set_meta_value("hover", 0.35)
			mb.add("sphere", Vector3(0.92, 0.92, 0.92), Vector3(0, 1.0, 0), c("#F5F0F0"))
			mb.add("sphere", Vector3(0.46, 0.46, 0.14), Vector3(0, 1.0, 0.4), c("#D50000"), Vector3.ZERO, 0.8)
			mb.add("sphere", Vector3(0.14, 0.3, 0.06), Vector3(0, 1.0, 0.47), DARK)
			mb.add("sphere", Vector3(0.08, 0.08, 0.04), Vector3(0.08, 1.1, 0.48), WHITE, Vector3.ZERO, 1.2)
			mb.add("torus", Vector3(1.12, 0.26, 1.12), Vector3(0, 1.0, 0.0), c("#FFC107"), Vector3(90, 0, 0), 0.4)
			mb.add("cone", Vector3(0.12, 0.3, 0.12), Vector3(0, 1.62, 0), c("#FFC107"))
			mb.group("wing_l", Vector3(0.45, 1.05, -0.1))
			mb.add("box", Vector3(0.66, 0.46, 0.04), Vector3(0.78, 1.12, -0.12), c("#4A148C"), Vector3(0, 0, -20))
			mb.group("wing_r", Vector3(-0.45, 1.05, -0.1))
			mb.add("box", Vector3(0.66, 0.46, 0.04), Vector3(-0.78, 1.12, -0.12), c("#4A148C"), Vector3(0, 0, 20))
		_:
			mb.add("sphere", Vector3.ONE * 0.8, Vector3(0, 0.5, 0), Color.MAGENTA)


static func _simple_legs(mb: ModelBuilder, pants: Color, boots: Color) -> void:
	mb.group("leg_l", Vector3(0.14, 0.44, 0))
	mb.add("capsule", Vector3(0.17, 0.38, 0.17), Vector3(0.14, 0.26, 0), pants)
	mb.add("box", Vector3(0.2, 0.12, 0.3), Vector3(0.14, 0.06, 0.04), boots)
	mb.group("leg_r", Vector3(-0.14, 0.44, 0))
	mb.add("capsule", Vector3(0.17, 0.38, 0.17), Vector3(-0.14, 0.26, 0), pants)
	mb.add("box", Vector3(0.2, 0.12, 0.3), Vector3(-0.14, 0.06, 0.04), boots)
	mb.group("body")


## Conjuradores de manto com capuz (Mago Rúnico, Acólito Sombrio).
static func _robed(mb: ModelBuilder, robe: Color, hood: Color, face: Color, eye: Color, trim: Color) -> void:
	mb.set_meta_value("radius", 0.42).set_meta_value("height", 1.8)
	mb.group("body")
	mb.add("robe", Vector3(0.84, 0.98, 0.78), Vector3(0, 0.49, 0), robe)
	mb.add("cyl", Vector3(0.86, 0.06, 0.8), Vector3(0, 0.05, 0), trim, Vector3.ZERO, 0.4)
	mb.add("box", Vector3(0.12, 0.7, 0.05), Vector3(0, 0.5, 0.31), trim, Vector3(-17, 0, 0), 0.5)
	mb.add("sphere", Vector3(0.64, 0.64, 0.62), Vector3(0, 1.12, 0), hood)
	mb.add("cone", Vector3(0.32, 0.4, 0.32), Vector3(0, 1.5, -0.1), hood, Vector3(-25, 0, 0))
	mb.add("sphere", Vector3(0.42, 0.38, 0.24), Vector3(0, 1.08, 0.2), face)
	mb.add_pair("sphere", Vector3(0.08, 0.08, 0.05), Vector3(0.09, 1.1, 0.31), eye, Vector3.ZERO, 2.2)
	mb.group("arm_l", Vector3(0.32, 0.86, 0))
	mb.add("capsule", Vector3(0.17, 0.36, 0.17), Vector3(0.36, 0.7, 0.05), robe)
	mb.group("body")


# ---------------------------------------------------------------------------
# Chefes
# ---------------------------------------------------------------------------

static func _boss(mb: ModelBuilder, bid: String) -> void:
	mb.set_meta_value("outline", true)
	match bid:
		"kuro_oni":
			mb.set_meta_value("radius", 0.5).set_meta_value("height", 2.0)
			var skin := c("#C62828")
			_simple_legs(mb, c("#2B1B1B"), c("#120808"))
			mb.group("body")
			mb.add("capsule", Vector3(0.66, 0.62, 0.48), Vector3(0, 0.76, 0), c("#212121"))
			mb.add("box", Vector3(0.36, 0.36, 0.06), Vector3(0, 0.78, 0.24), c("#FF1744"), Vector3(0, 0, 45), 1.4)
			mb.add("cyl", Vector3(0.64, 0.1, 0.5), Vector3(0, 0.5, 0), c("#FFC107"))
			mb.add_pair("sphere", Vector3(0.34, 0.24, 0.4), Vector3(0.42, 1.04, 0), c("#424242"))
			mb.add("sphere", Vector3(0.82, 0.78, 0.78), Vector3(0, 1.34, 0), skin)
			mb.add("sphere", Vector3(0.95, 0.55, 0.85), Vector3(0, 1.56, -0.12), c("#ECEFF1"))
			mb.add_pair("cone", Vector3(0.18, 0.62, 0.18), Vector3(0.26, 1.86, 0.04), c("#FFD54F"), Vector3(8, 0, -24), 0.4)
			mb.add_pair("box", Vector3(0.16, 0.07, 0.05), Vector3(0.15, 1.38, 0.37), c("#FFEB3B"), Vector3(0, 0, -18), 2.2)
			mb.add_pair("box", Vector3(0.2, 0.06, 0.05), Vector3(0.15, 1.47, 0.36), DARK, Vector3(0, 0, -25))
			mb.add_pair("cone", Vector3(0.08, 0.16, 0.08), Vector3(0.1, 1.12, 0.36), WHITE, Vector3(180, 0, 0))
			mb.add("box", Vector3(0.3, 0.05, 0.05), Vector3(0, 1.16, 0.37), DARK)
			mb.group("arm_l", Vector3(0.38, 0.95, 0))
			mb.add("capsule", Vector3(0.22, 0.42, 0.22), Vector3(0.42, 0.74, 0), skin)
			mb.add("sphere", Vector3(0.22, 0.22, 0.22), Vector3(0.43, 0.5, 0.02), skin)
			mb.group("arm_r", Vector3(-0.38, 0.95, 0))
			mb.add("capsule", Vector3(0.22, 0.42, 0.22), Vector3(-0.42, 0.74, 0), skin)
			mb.add("sphere", Vector3(0.22, 0.22, 0.22), Vector3(-0.43, 0.5, 0.02), skin)
			mb.add("tcyl", Vector3(0.28, 1.25, 0.28), Vector3(-0.43, 0.62, 0.62), c("#3E2723"), Vector3(-80, 0, 0))
			for i in 4:
				var zz := 0.55 + float(i) * 0.18
				mb.add("cone", Vector3(0.09, 0.18, 0.09), Vector3(-0.59, 0.64, zz), c("#BDBDBD"), Vector3(0, 0, 90))
				mb.add("cone", Vector3(0.09, 0.18, 0.09), Vector3(-0.27, 0.64, zz), c("#BDBDBD"), Vector3(0, 0, -90))
				mb.add("cone", Vector3(0.09, 0.18, 0.09), Vector3(-0.43, 0.8, zz + 0.09), c("#BDBDBD"))
			mb.add("cone", Vector3(0.08, 0.18, 0.08), Vector3(-0.43, 0.76, 0.9), c("#BDBDBD"))
		"mecha_valkyrie":
			mb.set_meta_value("radius", 0.5).set_meta_value("height", 2.0).set_meta_value("hover", 0.15)
			var w := c("#ECEFF1")
			var cy := c("#00E5FF")
			_simple_legs(mb, c("#B0BEC5"), w)
			mb.group("body")
			mb.add("box", Vector3(0.6, 0.6, 0.42), Vector3(0, 0.8, 0), w)
			mb.add("gem", Vector3(0.24, 0.34, 0.12), Vector3(0, 0.84, 0.22), cy, Vector3.ZERO, 2.0)
			mb.add("cyl", Vector3(0.56, 0.08, 0.42), Vector3(0, 0.5, 0), cy, Vector3.ZERO, 1.0)
			mb.add_pair("box", Vector3(0.3, 0.2, 0.42), Vector3(0.42, 1.06, 0), w, Vector3(0, 0, -20))
			mb.add("sphere", Vector3(0.62, 0.62, 0.62), Vector3(0, 1.34, 0), w)
			mb.add("box", Vector3(0.52, 0.12, 0.1), Vector3(0, 1.34, 0.28), cy, Vector3.ZERO, 2.2)
			mb.add("cone", Vector3(0.12, 0.5, 0.3), Vector3(0, 1.72, -0.04), cy, Vector3(-20, 0, 0), 1.0)
			mb.add_pair("cone", Vector3(0.1, 0.36, 0.1), Vector3(0.28, 1.56, 0), w, Vector3(0, 0, -50))
			mb.group("wing_l", Vector3(0.22, 1.1, -0.22))
			mb.add("box", Vector3(0.9, 0.12, 0.3), Vector3(0.62, 1.32, -0.3), w, Vector3(0, 0, 35))
			mb.add("box", Vector3(0.8, 0.06, 0.12), Vector3(0.62, 1.22, -0.3), cy, Vector3(0, 0, 25), 1.6)
			mb.add("box", Vector3(0.7, 0.1, 0.26), Vector3(0.55, 1.0, -0.3), w, Vector3(0, 0, 10))
			mb.group("wing_r", Vector3(-0.22, 1.1, -0.22))
			mb.add("box", Vector3(0.9, 0.12, 0.3), Vector3(-0.62, 1.32, -0.3), w, Vector3(0, 0, -35))
			mb.add("box", Vector3(0.8, 0.06, 0.12), Vector3(-0.62, 1.22, -0.3), cy, Vector3(0, 0, -25), 1.6)
			mb.add("box", Vector3(0.7, 0.1, 0.26), Vector3(-0.55, 1.0, -0.3), w, Vector3(0, 0, -10))
			mb.group("arm_l", Vector3(0.38, 0.98, 0))
			mb.add("capsule", Vector3(0.18, 0.42, 0.18), Vector3(0.42, 0.76, 0), c("#B0BEC5"))
			mb.add("box", Vector3(0.12, 0.5, 0.42), Vector3(0.52, 0.68, 0.1), w)
			mb.group("arm_r", Vector3(-0.38, 0.98, 0))
			mb.add("capsule", Vector3(0.18, 0.42, 0.18), Vector3(-0.42, 0.76, 0), c("#B0BEC5"))
			mb.add("cyl", Vector3(0.06, 1.6, 0.06), Vector3(-0.44, 0.56, 0.5), c("#90A4AE"), Vector3(80, 0, 0))
			mb.add("cone", Vector3(0.18, 0.55, 0.18), Vector3(-0.44, 0.69, 1.5), cy, Vector3(80, 0, 0), 1.8)
		"void_shogun":
			mb.set_meta_value("radius", 0.52).set_meta_value("height", 2.1)
			var a := c("#2A1145")
			var gold := c("#FFC107")
			_simple_legs(mb, c("#1A0A2E"), c("#0D0518"))
			mb.group("body")
			mb.add("box", Vector3(0.66, 0.58, 0.44), Vector3(0, 0.78, 0), a)
			mb.add("tcyl", Vector3(0.78, 0.3, 0.56), Vector3(0, 0.46, 0), c("#3D1A63"))
			mb.add("box", Vector3(0.54, 0.06, 0.46), Vector3(0, 0.62, 0), gold)
			mb.add_pair("box", Vector3(0.38, 0.1, 0.44), Vector3(0.44, 1.04, 0), c("#3D1A63"), Vector3(0, 0, -24))
			mb.add_pair("box", Vector3(0.36, 0.03, 0.42), Vector3(0.44, 1.1, 0), gold, Vector3(0, 0, -24), 0.5)
			mb.add("box", Vector3(0.7, 0.8, 0.05), Vector3(0, 0.72, -0.27), c("#6A1B9A"), Vector3(-8, 0, 0))
			mb.add("sphere", Vector3(0.68, 0.64, 0.64), Vector3(0, 1.34, 0), c("#1A0A2E"))
			mb.add("box", Vector3(0.46, 0.3, 0.1), Vector3(0, 1.28, 0.3), c("#0D0518"))
			mb.add_pair("box", Vector3(0.12, 0.05, 0.04), Vector3(0.1, 1.33, 0.36), c("#E040FB"), Vector3(0, 0, -15), 2.4)
			mb.add("cone", Vector3(0.8, 0.2, 0.74), Vector3(0, 1.58, 0), a)
			mb.add_pair("box", Vector3(0.06, 0.6, 0.1), Vector3(0.24, 1.9, 0.18), gold, Vector3(0, 0, -30), 0.8)
			mb.add("gem", Vector3(0.14, 0.2, 0.08), Vector3(0, 1.62, 0.32), c("#E040FB"), Vector3.ZERO, 2.0)
			for side in ["arm_l", "arm_r"]:
				var sx := 1.0 if side == "arm_l" else -1.0
				mb.group(side, Vector3(0.38 * sx, 0.96, 0))
				mb.add("capsule", Vector3(0.18, 0.42, 0.18), Vector3(0.42 * sx, 0.76, 0), a)
				mb.add("box", Vector3(0.06, 0.06, 0.22), Vector3(0.42 * sx, 0.54, 0.1), gold)
				mb.add("box", Vector3(0.04, 0.1, 1.1), Vector3(0.42 * sx, 0.56, 0.78), c("#E040FB"), Vector3.ZERO, 1.6)
				mb.add("box", Vector3(0.12, 0.2, 1.15), Vector3(0.42 * sx, 0.56, 0.8), c("#B388FF"), Vector3.ZERO, 1.0, true)
		"celestial_dragon":
			mb.set_meta_value("anim", "serpent").set_meta_value("radius", 0.6).set_meta_value("height", 1.6).set_meta_value("hover", 0.9)
			var g := c("#00C853")
			var belly := c("#B9F6CA")
			var gold := c("#FFD54F")
			mb.group("body")
			mb.add("box", Vector3(0.62, 0.46, 0.8), Vector3(0, 0.5, 0.05), g)
			mb.add("box", Vector3(0.42, 0.26, 0.42), Vector3(0, 0.44, 0.58), g.lightened(0.1))
			mb.add_pair("sphere", Vector3(0.16, 0.12, 0.12), Vector3(0.2, 0.64, 0.38), c("#FFEB3B"), Vector3.ZERO, 2.2)
			mb.add_pair("cone", Vector3(0.1, 0.6, 0.1), Vector3(0.18, 0.86, -0.2), gold, Vector3(-55, 0, -15), 0.4)
			mb.add_pair("cyl", Vector3(0.025, 0.8, 0.025), Vector3(0.3, 0.42, 0.62), gold, Vector3(70, 0, -40), 0.6)
			mb.add("box", Vector3(0.12, 0.3, 0.5), Vector3(0, 0.82, -0.05), gold, Vector3(-10, 0, 0), 0.3)
			mb.add("sphere", Vector3(0.5, 0.3, 0.5), Vector3(0, 0.36, 0.1), belly)
			mb.group("jaw", Vector3(0, 0.34, 0.2))
			mb.add("box", Vector3(0.38, 0.12, 0.55), Vector3(0, 0.28, 0.5), g.darkened(0.15))
			mb.add_pair("cone", Vector3(0.05, 0.1, 0.05), Vector3(0.12, 0.36, 0.7), WHITE)
			for i in 9:
				var sname := "seg_%d" % i
				mb.group(sname, Vector3.ZERO)
				var s := lerpf(0.78, 0.38, float(i) / 8.0)
				mb.add("sphere", Vector3(s, s * 0.85, s * 1.1), Vector3.ZERO, g)
				mb.add("sphere", Vector3(s * 0.7, s * 0.4, s), Vector3(0, -s * 0.25, 0), belly)
				mb.add("cone", Vector3(s * 0.2, s * 0.55, s * 0.3), Vector3(0, s * 0.5, 0), gold, Vector3(-30, 0, 0), 0.4)
				if i == 8:
					mb.add("cone", Vector3(0.3, 0.7, 0.12), Vector3(0, 0.1, -0.4), gold, Vector3(-90, 0, 0), 0.6)
		_:
			_enemy(mb, "golem")


# ---------------------------------------------------------------------------
# Itens coletáveis
# ---------------------------------------------------------------------------

static func _item(mb: ModelBuilder, iid: String) -> void:
	match iid:
		"xp":
			mb.add("gem", Vector3(0.26, 0.38, 0.26), Vector3.ZERO, c("#40E0FF"), Vector3.ZERO, 1.4)
		"xp_big":
			mb.add("gem", Vector3(0.38, 0.56, 0.38), Vector3.ZERO, c("#B388FF"), Vector3.ZERO, 1.5)
			mb.add("gem", Vector3(0.18, 0.26, 0.18), Vector3.ZERO, WHITE, Vector3(0, 45, 0), 2.0)
		"coin":
			mb.add("cyl", Vector3(0.38, 0.08, 0.38), Vector3.ZERO, c("#FFC107"), Vector3(90, 0, 0), 0.7)
			mb.add("box", Vector3(0.12, 0.12, 0.1), Vector3.ZERO, c("#FFF59D"), Vector3(0, 0, 45), 1.2)
		"heal":
			mb.add("prism", Vector3(0.46, 0.42, 0.22), Vector3(0, 0, 0), c("#FAFAFA"), Vector3.ZERO, 0.25)
			mb.add("box", Vector3(0.22, 0.16, 0.24), Vector3(0, -0.12, 0), c("#1B5E20"))
			mb.add("sphere", Vector3(0.07, 0.07, 0.07), Vector3(0, 0.05, 0.12), c("#FF5252"), Vector3.ZERO, 0.8)
		"drone":
			mb.add("sphere", Vector3(0.34, 0.24, 0.34), Vector3.ZERO, c("#263238"))
			mb.add("box", Vector3(0.22, 0.06, 0.06), Vector3(0, 0, 0.17), c("#00E5FF"), Vector3.ZERO, 2.0)
			mb.add("torus", Vector3(0.62, 0.16, 0.62), Vector3(0, 0.05, 0), c("#00E5FF"), Vector3.ZERO, 1.2)
			mb.add_pair("cyl", Vector3(0.2, 0.03, 0.2), Vector3(0.3, 0.14, 0), c("#90A4AE"))
		"mine":
			mb.add("cyl", Vector3(0.36, 0.12, 0.36), Vector3(0, 0.06, 0), c("#37474F"))
			mb.add("sphere", Vector3(0.18, 0.14, 0.18), Vector3(0, 0.14, 0), c("#00E5FF"), Vector3.ZERO, 2.0)
		"shuriken":
			for i in 4:
				mb.add("prism", Vector3(0.14, 0.36, 0.04), Vector3(0, 0, 0), c("#ECEFF1"), Vector3(90, float(i) * 90.0, 0), 0.6)
			mb.add("cyl", Vector3(0.1, 0.06, 0.1), Vector3.ZERO, c("#E040FB"), Vector3.ZERO, 1.6)
		"kunai":
			mb.add("prism", Vector3(0.1, 0.42, 0.04), Vector3(0, 0, 0.12), c("#ECEFF1"), Vector3(90, 0, 0), 0.8)
			mb.add("box", Vector3(0.04, 0.04, 0.18), Vector3(0, 0, -0.1), DARK)
		"crescent":
			mb.add("torus", Vector3(0.7, 0.3, 0.7), Vector3(0, 0, 0), WHITE, Vector3(0, 0, 0), 1.5)
		_:
			mb.add("sphere", Vector3.ONE * 0.3, Vector3.ZERO, Color.MAGENTA)


# ---------------------------------------------------------------------------
# Cenário dos biomas
# ---------------------------------------------------------------------------

static func _prop(mb: ModelBuilder, pid: String) -> void:
	match pid:
		"tree":
			mb.add("tcyl", Vector3(0.5, 1.8, 0.5), Vector3(0, 0.9, 0), c("#6D4C41"))
			mb.add("sphere", Vector3(2.2, 1.6, 2.2), Vector3(0, 2.3, 0), c("#2E7D32"))
			mb.add("sphere", Vector3(1.7, 1.3, 1.7), Vector3(0.3, 3.1, 0.2), c("#43A047"))
			mb.add("sphere", Vector3(1.1, 0.9, 1.1), Vector3(-0.2, 3.7, -0.1), c("#66BB6A"))
		"pine":
			mb.add("cyl", Vector3(0.36, 1.2, 0.36), Vector3(0, 0.6, 0), c("#5D4037"))
			mb.add("cone", Vector3(2.0, 1.6, 2.0), Vector3(0, 1.8, 0), c("#1B5E20"))
			mb.add("cone", Vector3(1.6, 1.4, 1.6), Vector3(0, 2.6, 0), c("#2E7D32"))
			mb.add("cone", Vector3(1.1, 1.2, 1.1), Vector3(0, 3.3, 0), c("#388E3C"))
		"mushroom":
			mb.add("cyl", Vector3(0.22, 0.5, 0.22), Vector3(0, 0.25, 0), c("#FFF3E0"))
			mb.add("sphere", Vector3(0.7, 0.4, 0.7), Vector3(0, 0.55, 0), c("#69F0AE"), Vector3.ZERO, 1.0)
			mb.add("cyl", Vector3(0.16, 0.34, 0.16), Vector3(0.45, 0.17, 0.2), c("#FFF3E0"))
			mb.add("sphere", Vector3(0.44, 0.26, 0.44), Vector3(0.45, 0.38, 0.2), c("#18FFFF"), Vector3.ZERO, 1.0)
		"rock":
			mb.add("lowsphere", Vector3(1.4, 0.9, 1.2), Vector3(0, 0.3, 0), c("#78909C"), Vector3(0, 20, 8))
			mb.add("lowsphere", Vector3(0.8, 0.6, 0.7), Vector3(0.6, 0.2, 0.3), c("#90A4AE"), Vector3(10, 50, 0))
		"bush":
			mb.add("sphere", Vector3(1.0, 0.7, 1.0), Vector3(0, 0.35, 0), c("#388E3C"))
			mb.add("sphere", Vector3(0.7, 0.55, 0.7), Vector3(0.45, 0.3, 0.2), c("#43A047"))
			mb.add_pair("sphere", Vector3(0.12, 0.12, 0.12), Vector3(0.25, 0.65, 0.3), c("#FFEB3B"), Vector3.ZERO, 1.5)
		"pillar":
			mb.add("box", Vector3(1.1, 0.3, 1.1), Vector3(0, 0.15, 0), c("#FFE082"))
			mb.add("cyl", Vector3(0.7, 3.2, 0.7), Vector3(0, 1.9, 0), c("#FAFAFA"))
			mb.add("box", Vector3(1.0, 0.3, 1.0), Vector3(0, 3.6, 0), c("#FFD54F"), Vector3.ZERO, 0.4)
			mb.add("gem", Vector3(0.4, 0.6, 0.4), Vector3(0, 4.15, 0), c("#80D8FF"), Vector3.ZERO, 1.6)
		"cloud":
			mb.add("sphere", Vector3(1.8, 0.9, 1.4), Vector3(0, 0.4, 0), WHITE, Vector3.ZERO, 0.35)
			mb.add("sphere", Vector3(1.2, 0.8, 1.0), Vector3(0.8, 0.55, 0.2), WHITE, Vector3.ZERO, 0.35)
			mb.add("sphere", Vector3(1.0, 0.7, 0.9), Vector3(-0.8, 0.45, -0.1), WHITE, Vector3.ZERO, 0.35)
		"crystal":
			mb.add("gem", Vector3(0.6, 1.6, 0.6), Vector3(0, 0.8, 0), c("#80D8FF"), Vector3.ZERO, 1.2)
			mb.add("gem", Vector3(0.4, 1.0, 0.4), Vector3(0.45, 0.5, 0.1), c("#B3E5FC"), Vector3(0, 0, -20), 1.2)
			mb.add("gem", Vector3(0.36, 0.8, 0.36), Vector3(-0.35, 0.4, -0.2), c("#E1F5FE"), Vector3(0, 0, 25), 1.2)
		"volcanic_rock":
			mb.add("lowsphere", Vector3(1.6, 1.1, 1.3), Vector3(0, 0.4, 0), c("#3E2723"), Vector3(0, 30, 5))
			mb.add("box", Vector3(0.08, 0.5, 0.06), Vector3(0.2, 0.6, 0.6), c("#FF6D00"), Vector3(0, 0, 25), 2.2)
			mb.add("box", Vector3(0.07, 0.4, 0.06), Vector3(-0.3, 0.5, 0.58), c("#FF6D00"), Vector3(0, 0, -30), 2.2)
		"obsidian_spike":
			mb.add("cone", Vector3(0.8, 2.4, 0.8), Vector3(0, 1.2, 0), c("#1A1020"), Vector3(0, 0, 6))
			mb.add("cone", Vector3(0.5, 1.5, 0.5), Vector3(0.5, 0.75, 0.2), c("#2A1830"), Vector3(0, 0, -15))
			mb.add("box", Vector3(0.05, 1.0, 0.05), Vector3(0.02, 1.0, 0.33), c("#FF3D00"), Vector3(0, 0, 4), 2.0)
		"brazier":
			mb.add("tcyl", Vector3(0.5, 0.9, 0.5), Vector3(0, 0.45, 0), c("#4E342E"), Vector3(180, 0, 0))
			mb.add("cyl", Vector3(0.9, 0.25, 0.9), Vector3(0, 1.0, 0), c("#3E2723"))
			mb.add("sphere", Vector3(0.7, 0.35, 0.7), Vector3(0, 1.15, 0), c("#FF6D00"), Vector3.ZERO, 2.2)
		"lava_pool":
			mb.add("cyl", Vector3(3.0, 0.06, 2.4), Vector3(0, 0.03, 0), c("#FF5722"), Vector3.ZERO, 1.8)
			mb.add("torus", Vector3(3.2, 0.5, 2.6), Vector3(0, 0.05, 0), c("#3E2723"))
		"torii":
			var red := c("#E53935")
			mb.add_pair("cyl", Vector3(0.36, 3.4, 0.36), Vector3(1.3, 1.7, 0), red)
			mb.add("box", Vector3(3.8, 0.32, 0.5), Vector3(0, 3.5, 0), c("#212121"), Vector3(0, 0, 0))
			mb.add("box", Vector3(3.3, 0.24, 0.36), Vector3(0, 3.2, 0), red)
			mb.add("box", Vector3(2.9, 0.2, 0.3), Vector3(0, 2.6, 0), red)
			mb.add("box", Vector3(0.3, 0.6, 0.1), Vector3(0, 2.9, 0.12), c("#FFD54F"), Vector3.ZERO, 0.4)
		"sakura":
			mb.add("tcyl", Vector3(0.42, 1.8, 0.42), Vector3(0, 0.9, 0), c("#4E342E"), Vector3(0, 0, 5))
			mb.add("sphere", Vector3(2.4, 1.5, 2.4), Vector3(0.1, 2.4, 0), c("#F48FB1"))
			mb.add("sphere", Vector3(1.6, 1.1, 1.6), Vector3(-0.5, 3.0, 0.3), c("#F8BBD0"), Vector3.ZERO, 0.2)
			mb.add("sphere", Vector3(1.4, 1.0, 1.4), Vector3(0.6, 2.9, -0.4), c("#F06292"))
		"lantern":
			var st := c("#9E9E9E")
			mb.add("box", Vector3(0.6, 0.2, 0.6), Vector3(0, 0.1, 0), st)
			mb.add("cyl", Vector3(0.22, 0.8, 0.22), Vector3(0, 0.6, 0), st)
			mb.add("box", Vector3(0.5, 0.42, 0.5), Vector3(0, 1.2, 0), st.darkened(0.1))
			mb.add("box", Vector3(0.3, 0.26, 0.52), Vector3(0, 1.2, 0), c("#FFE082"), Vector3.ZERO, 2.2)
			mb.add("cone", Vector3(0.9, 0.36, 0.9), Vector3(0, 1.58, 0), st.darkened(0.2))
		"obelisk":
			mb.add("box", Vector3(1.2, 0.4, 1.2), Vector3(0, 0.2, 0), c("#2A1A3E"))
			mb.add("tcyl", Vector3(0.9, 3.4, 0.9), Vector3(0, 2.1, 0), c("#1E1230"))
			mb.add("box", Vector3(0.08, 2.0, 0.05), Vector3(0, 2.1, 0.33), c("#E040FB"), Vector3.ZERO, 2.0)
			mb.add("box", Vector3(0.05, 2.0, 0.08), Vector3(0.33, 2.1, 0), c("#E040FB"), Vector3.ZERO, 2.0)
			mb.add("gem", Vector3(0.5, 0.8, 0.5), Vector3(0, 4.2, 0), c("#EA80FC"), Vector3.ZERO, 2.0)
		"void_crystal":
			mb.add("gem", Vector3(0.7, 1.8, 0.7), Vector3(0, 0.9, 0), c("#AA00FF"), Vector3.ZERO, 1.4)
			mb.add("gem", Vector3(0.4, 1.1, 0.4), Vector3(0.5, 0.55, 0.0), c("#E040FB"), Vector3(0, 0, -25), 1.4)
			mb.add("gem", Vector3(0.35, 0.9, 0.35), Vector3(-0.4, 0.45, 0.25), c("#7C4DFF"), Vector3(0, 0, 25), 1.4)
		"pedestal":
			mb.add("cyl", Vector3(2.2, 0.3, 2.2), Vector3(0, 0.15, 0), c("#1E293B"))
			mb.add("cyl", Vector3(2.0, 0.06, 2.0), Vector3(0, 0.31, 0), c("#38BDF8"), Vector3.ZERO, 1.2)
			mb.add("cyl", Vector3(1.8, 0.08, 1.8), Vector3(0, 0.34, 0), c("#0F172A"))
		_:
			mb.add("box", Vector3.ONE, Vector3(0, 0.5, 0), Color.MAGENTA)
