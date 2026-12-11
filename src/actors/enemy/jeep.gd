class_name Jeep
extends CharacterBody2D
## Jipe de patrulha: roda em laço por uma rota (a estrada), com um atirador em cima.
## Ao ver um alvo, para e atira; volta a rodar 2 s depois de perdê-lo de vista.
## Só foguete, granada e explosivo de tempo destroem; a carcaça continua bloqueando.
## Em movimento, atropela quem encostar nele.

signal alarm_raised
signal destroyed_signal

const TEX := preload("res://assets/sprites/objetos/jipe.png")
const FRAME := Vector2i(48, 48)
const SPEED := 110.0
const VISION := 220.0
const FOV_DEG := 100.0
const FIRE_INTERVAL := 0.7
const SHOT_RANGE := 240.0
const RESUME_S := 2.0
## Rota bloqueada (ponte que caiu, por exemplo): sem avançar nesse tempo, faz a rota ao contrário.
const STUCK_S := 0.6
## Velocidade mínima para atropelar.
const RUN_OVER_SPEED := 20.0
const RUN_OVER_CD := 1.0
## dir_index (0 = L, sentido horário) -> [coluna desenhada (S, SE, L, NE, N), espelhar]
const DIR_MAP := [[2, false], [1, false], [0, false], [1, true], [2, true], [3, true], [4, false], [3, false]]

var level: int = Difficulty.Level.VETERANO
## Multiplicador de visão da missão (noite).
var vision_mult := 1.0
## Pontos globais da rota, percorridos em laço.
var route: PackedVector2Array = PackedVector2Array()
var destroyed := false
var facing := Vector2.RIGHT
var hit_extent := 16.0

var _i := 0
var _sprite: Sprite2D
var _frames: Array[AtlasTexture] = []
var _fire_cd := 0.0
var _seen_t := 0.0
var _unseen_t := RESUME_S
var _alarmed := false
var _hit_cd := 0.0
var _crush: Area2D
var _stuck_t := 0.0
var _stuck_from := Vector2.ZERO


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("damageable")
	add_to_group("destructible")
	collision_layer = 2
	collision_mask = 1 | 32  # 32: rio fundo (não entra na água)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 14)
	shape.shape = r
	add_child(shape)
	for row in 2:
		for col in 5:
			var at := AtlasTexture.new()
			at.atlas = TEX
			at.region = Rect2(Vector2(col * FRAME.x, row * FRAME.y), FRAME)
			_frames.append(at)
	_sprite = Sprite2D.new()
	_sprite.offset = Vector2(0, -6)  # nó em (24, 30) do quadro
	add_child(_sprite)
	_crush = Area2D.new()
	_crush.collision_layer = 0
	_crush.collision_mask = 2
	var cs := CollisionShape2D.new()
	var cr := RectangleShape2D.new()
	cr.size = Vector2(34, 20)
	cs.shape = cr
	_crush.add_child(cs)
	add_child(_crush)
	if route.size() > 0:
		global_position = route[0]
		_i = 1 % route.size()
		if route.size() > 1:
			facing = (route[_i] - global_position).normalized()
	_update_sprite()


func _physics_process(delta: float) -> void:
	if destroyed:
		return
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	var target := EnemyTargets.nearest_visible(get_tree(), global_position, _can_see)
	velocity = Vector2.ZERO
	if target:
		_unseen_t = 0.0
		facing = (target.global_position - global_position).normalized()
		if not _alarmed:
			_alarmed = true
			alarm_raised.emit()
		_seen_t += delta
		if _seen_t >= Difficulty.enemy_reaction_s(level) and _fire_cd <= 0.0 \
				and global_position.distance_to(target.global_position) <= SHOT_RANGE:
			_shoot(target)
	else:
		_seen_t = 0.0
		_unseen_t += delta
		if _unseen_t >= RESUME_S and route.size() > 1:
			var goal := route[_i]
			if global_position.distance_to(goal) < 4.0:
				_i = (_i + 1) % route.size()
				goal = route[_i]
			velocity = (goal - global_position).normalized() * SPEED
			facing = velocity.normalized()
	move_and_slide()
	_check_stuck(delta)
	if velocity.length() > RUN_OVER_SPEED:
		_run_over()
	_update_sprite()


## Pediu para andar e não saiu do lugar em STUCK_S: inverte a rota (volta para o ponto de onde veio).
func _check_stuck(delta: float) -> void:
	if velocity == Vector2.ZERO or route.size() < 2:
		_stuck_t = 0.0
		_stuck_from = global_position
		return
	_stuck_t += delta
	if _stuck_t < STUCK_S:
		return
	if global_position.distance_to(_stuck_from) < SPEED * STUCK_S * 0.2:
		var n := route.size()
		route.reverse()
		_i = (n - _i) % n
	_stuck_t = 0.0
	_stuck_from = global_position


func _can_see(p: Node2D) -> bool:
	var off: Vector2 = p.global_position - global_position
	var post: int = p.posture
	var bush: bool = p.in_bush
	var trench: bool = p.in_trench
	var eff := Vision.effective_range(Difficulty.vision_range(VISION, level, vision_mult) * EnemyTargets.observer_mult(self),
		post, bush, trench, EnemyTargets.in_canopy(p))
	if off.length() > eff or absf(rad_to_deg(facing.angle_to(off))) > FOV_DEG / 2.0:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, p.global_position, 4)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _shoot(p: Node2D) -> void:
	_fire_cd = FIRE_INTERVAL
	var dir := (p.global_position - global_position).normalized()
	if randf() > Difficulty.enemy_accuracy(level):
		dir = dir.rotated(deg_to_rad(randf_range(9.0, 16.0) * (1.0 if randf() < 0.5 else -1.0)))
	Bullet.spawn(get_parent(), global_position + dir * (hit_extent + 3.0), dir, false, SHOT_RANGE + 20.0)
	Sfx.play(self, "res://assets/sfx/tiro.wav", global_position, -6.0)
	NoiseBus.emit_from(self, global_position, NoiseBus.GUNSHOT)


func _run_over() -> void:
	for b in _crush.get_overlapping_bodies():
		if b is Player and not b.is_dead() and _hit_cd <= 0.0:
			_hit_cd = RUN_OVER_CD
			b.apply_hit()
		elif b is Prisoner and not b.dead:
			b.take_damage(&"jeep")
		elif b is Civilian:
			b.take_damage(&"jeep")


func take_damage(kind: StringName) -> void:
	if destroyed or not (kind in [&"grenade", &"rocket", &"time_bomb"]):
		return
	destroyed = true
	velocity = Vector2.ZERO
	remove_from_group("enemy")
	remove_from_group("damageable")
	_crush.set_deferred("monitoring", false)
	# a carcaça bloqueia a passagem (camada do mundo); os outros jipes passam por ela
	set_deferred("collision_layer", 1)
	for j in get_tree().get_nodes_in_group("enemy"):
		if j is Jeep:
			j.add_collision_exception_with(self)
	_update_sprite()
	destroyed_signal.emit()


func _update_sprite() -> void:
	var m: Array = DIR_MAP[InputDirs.dir_index(facing if facing != Vector2.ZERO else Vector2.RIGHT)]
	_sprite.texture = _frames[(5 if destroyed else 0) + int(m[0])]
	_sprite.flip_h = m[1]
