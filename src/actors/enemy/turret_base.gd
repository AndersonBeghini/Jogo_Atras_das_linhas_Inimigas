class_name TurretBase
extends StaticBody2D
## Base para posições fixas que atiram (ninho de metralhadora e bunker).

signal alarm_raised
signal destroyed_signal

@export var facing := Vector2.DOWN
## Posição de treino: nunca atira.
@export var inert := false

var destroyed := false
var level: int = Difficulty.Level.VETERANO
## Multiplicador de visão da missão (noite).
var vision_mult := 1.0
var hit_extent := 10.0

var _sprite: Sprite2D
var _intact := AtlasTexture.new()
var _broken := AtlasTexture.new()
var _cd := 0.0
var _seen_t := 0.0
var _alarmed := false


## Sobrescrever: [textura, tamanho_do_quadro, meia_largura_colisão, meia_altura_colisão, bloqueia_visão]
func _config() -> Array:
	return []


func _accepts(_kind: StringName) -> bool:
	return false


func _fov_deg() -> float:
	return 90.0


func _range() -> float:
	return 220.0


## Retorna o intervalo até o próximo disparo.
func _fire_at(_p: Node2D) -> float:
	return 1.0


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("destructible")
	var cfg := _config()
	var tex: Texture2D = cfg[0]
	var size: Vector2 = cfg[1]
	collision_layer = 1 | (4 if cfg[4] else 0)
	collision_mask = 0
	# 3/4: o desenho não gira. Folha com S, N e L (O = L espelhado), intacto e destruído
	# lado a lado; a base do desenho fica na borda de baixo da área de colisão.
	var d := art_dir(facing)
	var col := mini(d, 2)
	_intact.atlas = tex
	_intact.region = Rect2(Vector2(col * 2 * size.x, 0), size)
	_broken.atlas = tex
	_broken.region = Rect2(Vector2((col * 2 + 1) * size.x, 0), size)
	_sprite = Sprite2D.new()
	_sprite.texture = _intact
	_sprite.flip_h = d == 3
	_sprite.offset = Vector2(0, -size.y / 2.0 + cfg[3])
	add_child(_sprite)
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(cfg[2], cfg[3]) * 2.0
	shape.shape = r
	shape.rotation = facing.angle() - PI / 2.0
	add_child(shape)
	hit_extent = maxf(cfg[2], cfg[3])


## Direção do desenho mais próxima do facing: 0 S, 1 N, 2 L, 3 O (diagonal vai para S/N).
static func art_dir(f: Vector2) -> int:
	if absf(f.y) >= absf(f.x):
		return 0 if f.y >= 0.0 else 1
	return 2 if f.x > 0.0 else 3


func take_damage(kind: StringName) -> void:
	if destroyed or not _accepts(kind):
		return
	destroyed = true
	_sprite.texture = _broken
	remove_from_group("damageable")
	destroyed_signal.emit()


func _physics_process(delta: float) -> void:
	if destroyed or inert:
		return
	_cd = maxf(_cd - delta, 0.0)
	var p := EnemyTargets.nearest_visible(get_tree(), global_position, _can_see)
	if p == null:
		_seen_t = 0.0
		return
	if not _alarmed:
		_alarmed = true
		alarm_raised.emit()
	_seen_t += delta
	if _seen_t >= Difficulty.enemy_reaction_s(level) and _cd <= 0.0:
		_cd = _fire_at(p)


func _can_see(p: Node2D) -> bool:
	var off: Vector2 = p.global_position - global_position
	var post: int = p.posture
	var bush: bool = p.in_bush
	var trench: bool = p.in_trench
	var eff := Vision.effective_range(Difficulty.vision_range(_range(), level, vision_mult) * EnemyTargets.observer_mult(self),
		post, bush, trench, EnemyTargets.in_canopy(p))
	if off.length() > eff or absf(rad_to_deg(facing.angle_to(off))) > _fov_deg() / 2.0:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position + off.normalized() * (hit_extent + 2.0), p.global_position, 4)
	q.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _shot(p: Node2D, accuracy: float) -> void:
	var dir := (p.global_position - global_position).normalized()
	if randf() > accuracy:
		dir = dir.rotated(deg_to_rad(randf_range(8.0, 15.0) * (1.0 if randf() < 0.5 else -1.0)))
	Bullet.spawn(get_parent(), global_position + dir * (hit_extent + 3.0), dir, false, _range() + 30.0)
	Sfx.play(self, "res://assets/sfx/tiro.wav", global_position, -5.0)
	NoiseBus.emit_from(self, global_position, NoiseBus.GUNSHOT)
