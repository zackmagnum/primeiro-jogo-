extends Node2D
## Orbes de XP, Moedas Anime e Onigiri de Cura atraídos para o jogador.

@onready var sprite: Sprite2D = $Sprite2D

var kind: String = "xp"
var value: int = 10
var arena: Node2D
var _bob_phase: float = 0.0
var _magnetized: bool = false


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
	sprite.texture = SpriteFactory.get_pickup_texture(col)
	sprite.scale = Vector2(1.45, 1.45)


func _physics_process(delta: float) -> void:
	if arena == null or not is_instance_valid(arena.player):
		return

	_bob_phase += delta * 5.0
	sprite.position.y = sin(_bob_phase) * 2.5

	var p: Node2D = arena.player
	var dist := global_position.distance_to(p.global_position)
	if dist <= RunState.pickup_radius:
		_magnetized = true

	if _magnetized:
		var dir: Vector2 = (p.global_position - global_position).normalized()
		global_position += dir * 430.0 * delta

	if dist <= 22.0:
		_collect(p)


func _collect(player: Node2D) -> void:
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
