class_name GameConst
extends RefCounted
## Constantes e conversões do mundo 3D.
## Os dados de equilíbrio (GameData/RunState) continuam em "pixels" do jogo 2D original;
## U converte essas unidades para metros no plano XZ da arena 3D.

const U := 0.025 # 40 px = 1 m
const ARENA_HALF := Vector2(40.0, 28.0) # 3200 x 2240 px originais
const PROJECTILE_HEIGHT := 0.95
const MAX_ACTIVE_ENEMIES := 96


static func px(v: float) -> float:
	return v * U


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func dir_from_angle(a: float) -> Vector3:
	return Vector3(cos(a), 0.0, sin(a))


static func angle_of(dir: Vector3) -> float:
	return atan2(dir.z, dir.x)


static func rotate_dir(dir: Vector3, ang: float) -> Vector3:
	var c := cos(ang)
	var s := sin(ang)
	return Vector3(dir.x * c - dir.z * s, 0.0, dir.x * s + dir.z * c)


static func perp(dir: Vector3) -> Vector3:
	return Vector3(-dir.z, 0.0, dir.x)


static func random_dir() -> Vector3:
	return dir_from_angle(randf() * TAU)


static func yaw_for(dir: Vector3) -> float:
	# Modelos olham para +Z por padrão.
	return atan2(dir.x, dir.z)
