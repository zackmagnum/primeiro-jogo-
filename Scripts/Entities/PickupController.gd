extends Node2D
## Orbes de XP, Moedas Anime e Onigiri de Cura atraídos para o jogador.

@onready var sprite: Sprite2D = $Sprite2D

var kind: String = "xp"
var value: int = 10
var arena: Node2D
var _bob_phase: float = 0.0
var _magnetized: bool = false
var _collected: bool = false


func _ready() -> void:
	add_to_group("pickups")
	_bob_phase = randf() * TAU
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var col := 0
	match kind:
		"xp": col = 0
		"xp_big": col = 1
		"coin": col = 2
		"heal": col = 3
	var tex := SpriteFactory.get_pickup_texture(col)
	sprite.texture = tex
	var sc := 1.45 * (16.0 / maxf(16.0, float(tex.region.size.x))) * 1.15
	sprite.scale = Vector2(sc, sc)


func _physics_process(delta: float) -> void:
	if _collected or not is_instance_valid(arena) or not is_instance_valid(arena.player) or RunState.hp <= 0.0:
		return

	_bob_phase += delta * 5.0
	sprite.position.y = sin(_bob_phase) * 2.5

	var p: Node2D = arena.player
	var dist_sq := global_position.distance_squared_to(p.global_position)
	if not _magnetized and dist_sq <= RunState.pickup_radius * RunState.pickup_radius:
		_magnetized = true

	if _magnetized:
		# Evita ultrapassar o jogador quando o delta é alto.
		global_position = global_position.move_toward(p.global_position, 460.0 * delta)
		dist_sq = global_position.distance_squared_to(p.global_position)

	if dist_sq <= 22.0 * 22.0:
		collect_now()


func collect_now() -> void:
	# A coleta normal e a coleta no fim da onda não podem premiar o mesmo item duas vezes.
	if _collected or not is_instance_valid(arena) or not is_instance_valid(arena.player) or RunState.hp <= 0.0:
		return
	_collected = true
	remove_from_group("pickups")
	var player: Node2D = arena.player
	match kind:
		"xp", "xp_big":
			player.collect_xp(float(value))
		"coin":
			RunState.run_coins += value
			AudioManager.play_sfx("coin", 0.08, -4.0)
			arena.spawn_floating_text(global_position, "+%d Moeda" % value, Color("#FFD54F"))
		"heal":
			var healed := RunState.heal(float(value))
			AudioManager.play_sfx("heal", 0.05, -2.0)
			if healed > 0.5:
				arena.spawn_floating_text(global_position, "+%d HP" % int(roundf(healed)), Color("#69F0AE"))
	queue_free()
