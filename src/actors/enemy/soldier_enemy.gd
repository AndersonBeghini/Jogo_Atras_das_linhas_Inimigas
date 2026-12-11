class_name SoldierEnemy
extends CharacterBody2D
## Soldado inimigo: sentinela, patrulha ou torre. Vê com cone + raycast, ouve ruídos, atira.

signal alarm_raised
signal killed
## Só no treino: o guarda "marcou" o jogador (sem tiros).
signal spotted
## Viu uma pegada na neve e foi atrás dela (sem alarme).
signal tracking_started

enum State { SENTRY, PATROL, INVESTIGATE, ATTACK, DEAD }

const BASE_VISION := 200.0
const TOWER_VISION_MULT := 1.5
## Guarda de torre: desenhado em pé na plataforma, este tanto acima do ponto no chão.
const TOWER_LIFT := 30.0
const PATROL_SPEED := 30.0
const INVESTIGATE_SPEED := 50.0
const FIRE_INTERVAL := 0.9
const SHOT_RANGE := 230.0
const LOSE_SIGHT_S := 3.0
const SEARCH_WAIT_S := 3.0
const SCAN_DEG := 45.0
const SCAN_PERIOD := 5.0
## Pegadas na neve: de quanto em quanto tempo procura, que fração da visão alcança,
## e quantas pegadas segue no máximo.
const TRACK_CHECK_S := 0.3
const TRACK_RANGE_MULT := 0.6
const TRACK_MAX_STEPS := 8
## Patrulha bloqueada (ponte que caiu, por exemplo): sem avançar nesse tempo, faz a rota ao contrário.
const STUCK_S := 0.6

## "sentry", "patrol" ou "tower"
@export var mode := "sentry"
@export var facing := Vector2.DOWN
## Pontos (globais) da ronda, para mode = "patrol".
@export var patrol_points: PackedVector2Array = PackedVector2Array()
## Sentinela olha de um lado para o outro.
@export var scan := true
## Guarda de treino: não atira, só avisa que viu o jogador.
@export var training := false

var _spot_cd := 0.0

var state: int = State.SENTRY
var level: int = Difficulty.Level.VETERANO
## Multiplicador de visão da missão (noite).
var vision_mult := 1.0
var hit_extent := 4.0

var _anim: SoldierAnim
var silhueta: Silhueta
var _cone: Polygon2D
var _home := Vector2.ZERO
var _base_facing := Vector2.DOWN
var _patrol_i := 0
var _stuck_t := 0.0
var _stuck_from := Vector2.ZERO
var _target := Vector2.ZERO
var _seen_t := 0.0
var _unseen_t := 0.0
var _wait_t := 0.0
var _fire_cd := 0.0
var _scan_t := 0.0
var _alarmed := false
var _shoot_anim_t := 0.0
## Pegada que está seguindo (-1 = nenhuma) e quantas já seguiu nesta trilha.
var tracking_id := -1
var track_steps := 0
var _track_cd := 0.0
## Pegada mais nova já investigada: de volta ao posto, só uma marca mais nova chama atenção.
var _last_tracked := -1
var _mark: Label


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("damageable")
	collision_layer = 2
	collision_mask = 1 | 32  # 32: rio fundo (não entra na água)
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_home = global_position
	facing = facing.normalized() if facing != Vector2.ZERO else Vector2.DOWN
	_base_facing = facing
	_scan_t = randf() * SCAN_PERIOD
	state = State.PATROL if mode == "patrol" and patrol_points.size() > 1 else State.SENTRY
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_cone = Polygon2D.new()
	_cone.z_index = -1
	add_child(_cone)
	_anim = SoldierAnim.new()
	_anim.setup("res://assets/sprites/soldados/inimigo.png")
	if mode == "tower":
		_anim.position.y = -TOWER_LIFT
	add_child(_anim)
	silhueta = Silhueta.new()
	add_child(silhueta)
	silhueta.follow(_anim)
	listen_to_noise()
	_build_cone()
	_mark = Label.new()
	_mark.text = "?"
	_mark.add_theme_color_override("font_color", Color("ffd040"))
	_mark.add_theme_constant_override("outline_size", 4)
	_mark.add_theme_color_override("font_outline_color", Color("1e1a16"))
	_mark.position = Vector2(-4, -40)
	_mark.visible = false
	add_child(_mark)


func vision_range() -> float:
	var r := Difficulty.vision_range(BASE_VISION, level, vision_mult) * EnemyTargets.observer_mult(self)
	return r * TOWER_VISION_MULT if mode == "tower" else r


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_shoot_anim_t = maxf(_shoot_anim_t - delta, 0.0)
	var player := _pick_target()
	var sees := player != null
	if training:
		_spot_cd = maxf(_spot_cd - delta, 0.0)
		if sees and _spot_cd <= 0.0:
			_spot_cd = 2.0
			spotted.emit()
		sees = false
	if sees:
		_target = player.global_position
		_unseen_t = 0.0
		if state != State.ATTACK:
			_enter_attack()
	if (state == State.SENTRY or state == State.PATROL) and mode != "tower" and not training:
		_track_cd -= delta
		if _track_cd <= 0.0:
			_track_cd = TRACK_CHECK_S
			_look_for_tracks()
	if state == State.INVESTIGATE and tracking_id >= 0:
		_follow_tracks()
	var move := Vector2.ZERO
	match state:
		State.SENTRY:
			if scan and mode != "tower":
				_scan_t += delta
				facing = _base_facing.rotated(deg_to_rad(SCAN_DEG) * sin(TAU * _scan_t / SCAN_PERIOD))
			elif mode == "tower":
				_scan_t += delta
				facing = _base_facing.rotated(TAU * _scan_t / (SCAN_PERIOD * 3.0))
		State.PATROL:
			var goal: Vector2 = patrol_points[_patrol_i]
			if global_position.distance_to(goal) < 3.0:
				_patrol_i = (_patrol_i + 1) % patrol_points.size()
			else:
				move = (goal - global_position).normalized() * PATROL_SPEED
				facing = move.normalized()
		State.INVESTIGATE:
			if global_position.distance_to(_target) > 6.0 and mode != "tower":
				move = (_target - global_position).normalized() * INVESTIGATE_SPEED
				facing = move.normalized()
			elif _target == _home and mode != "tower":
				state = State.SENTRY
				facing = _base_facing
			else:
				if mode == "tower" and _target != global_position:
					facing = (_target - global_position).normalized()
				_wait_t += delta
				if _wait_t >= SEARCH_WAIT_S:
					_return_to_post()
		State.ATTACK:
			facing = (_target - global_position).normalized() if _target != global_position else facing
			if sees:
				_seen_t += delta
				if _seen_t >= Difficulty.enemy_reaction_s(level) and _fire_cd <= 0.0 \
						and global_position.distance_to(_target) <= SHOT_RANGE:
					_shoot(player)
			else:
				_unseen_t += delta
				if _unseen_t >= LOSE_SIGHT_S:
					state = State.INVESTIGATE
					_wait_t = 0.0
	velocity = move
	move_and_slide()
	_check_stuck(delta)
	if move != Vector2.ZERO and get_slide_collision_count() > 0 and state == State.INVESTIGATE:
		_wait_t += delta * 2.0
		if _wait_t >= SEARCH_WAIT_S:
			if _target == _home:
				# nem o caminho de volta está livre: vira sentinela onde está
				_wait_t = 0.0
				state = State.SENTRY
				facing = _base_facing
			else:
				_return_to_post()
	_update_visuals(move != Vector2.ZERO)


## Em patrulha, pediu para andar e não saiu do lugar em STUCK_S: inverte a rota.
func _check_stuck(delta: float) -> void:
	if state != State.PATROL or velocity == Vector2.ZERO or patrol_points.size() < 2:
		_stuck_t = 0.0
		_stuck_from = global_position
		return
	_stuck_t += delta
	if _stuck_t < STUCK_S:
		return
	if global_position.distance_to(_stuck_from) < PATROL_SPEED * STUCK_S * 0.2:
		var n := patrol_points.size()
		patrol_points.reverse()
		_patrol_i = (n - _patrol_i) % n
	_stuck_t = 0.0
	_stuck_from = global_position


## Alvo visível mais próximo: o jogador ou um prisioneiro liberto.
func _pick_target() -> Node2D:
	return EnemyTargets.nearest_visible(get_tree(), global_position, _can_see)


func _can_see(p: Node2D) -> bool:
	var post: int = p.posture
	var bush: bool = p.in_bush
	var trench: bool = p.in_trench
	if not Vision.can_see(global_position, facing, p.global_position, vision_range(), post, bush, trench,
			EnemyTargets.in_canopy(p)):
		return false
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, p.global_position, 4)
	return space.intersect_ray(q).is_empty()


## Procura a pegada mais nova que enxerga; achou, vai atrás dela.
func _look_for_tracks() -> void:
	var fp := FootprintLayer.find(get_tree())
	if fp == null:
		return
	var r := vision_range() * TRACK_RANGE_MULT
	var space := get_world_2d().direct_space_state
	var id := fp.trail.newest_visible(fp.now, func(pos: Vector2) -> bool:
		if not Vision.can_see_mark(global_position, facing, pos, r):
			return false
		return space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, pos, 4)).is_empty())
	if id <= _last_tracked:
		return
	_last_tracked = id
	state = State.INVESTIGATE
	_target = fp.trail.pos_of(id)
	_wait_t = 0.0
	tracking_id = id
	track_steps = 1
	_mark.visible = true
	tracking_started.emit()


## Chegou à pegada: vai para a próxima da trilha, até TRACK_MAX_STEPS; senão espera ali.
func _follow_tracks() -> void:
	var fp := FootprintLayer.find(get_tree())
	if fp == null or not fp.trail.alive(tracking_id, fp.now):
		_stop_tracking()
		_target = global_position
		return
	if global_position.distance_to(_target) > 6.0:
		return
	var nxt := fp.trail.next_on_trail(tracking_id, fp.now)
	if nxt >= 0 and track_steps < TRACK_MAX_STEPS:
		tracking_id = nxt
		_last_tracked = maxi(_last_tracked, nxt)
		track_steps += 1
		_target = fp.trail.pos_of(nxt)
		_wait_t = 0.0
	else:
		_stop_tracking()


func _stop_tracking() -> void:
	tracking_id = -1
	if _mark:
		_mark.visible = false


func _enter_attack() -> void:
	_stop_tracking()
	state = State.ATTACK
	_seen_t = 0.0
	if not _alarmed:
		_alarmed = true
		alarm_raised.emit()


func _shoot(p: Node2D) -> void:
	_fire_cd = FIRE_INTERVAL
	_shoot_anim_t = 0.2
	var dir := (p.global_position - global_position).normalized()
	if randf() > Difficulty.enemy_accuracy(level):
		dir = dir.rotated(deg_to_rad(randf_range(9.0, 16.0) * (1.0 if randf() < 0.5 else -1.0)))
	Bullet.spawn(get_parent(), global_position + dir * 7.0, dir, false, SHOT_RANGE + 20.0)
	Sfx.play(self, "res://assets/sfx/tiro.wav", global_position, -6.0)
	NoiseBus.emit_from(self, global_position, NoiseBus.GUNSHOT)


## Avisado por um civil: alarme geral e vai investigar onde o soldado foi visto.
func alert_to(pos: Vector2) -> void:
	if state == State.DEAD:
		return
	if not _alarmed:
		_alarmed = true
		alarm_raised.emit()
	if state == State.ATTACK:
		return
	_stop_tracking()
	state = State.INVESTIGATE
	_target = pos
	_wait_t = 0.0


## Conecta ao barramento de ruído (se existir e ainda não conectado).
func listen_to_noise() -> void:
	var bus := get_tree().get_first_node_in_group("noise_bus")
	if bus and not bus.noise.is_connected(_on_noise):
		bus.noise.connect(_on_noise)


func _on_noise(pos: Vector2, radius: float) -> void:
	if state == State.DEAD or state == State.ATTACK:
		return
	if global_position.distance_to(pos) <= radius:
		_stop_tracking()
		state = State.INVESTIGATE
		_target = pos
		_wait_t = 0.0


func _return_to_post() -> void:
	_stop_tracking()
	_wait_t = 0.0
	if mode == "patrol" and patrol_points.size() > 1:
		state = State.PATROL
	elif mode == "tower" or global_position.distance_to(_home) <= 6.0:
		state = State.SENTRY
		facing = _base_facing
	else:
		# volta andando até o posto; ao chegar vira sentinela de novo
		state = State.INVESTIGATE
		_target = _home


func take_damage(_kind: StringName) -> void:
	die(_kind == &"knife")


func die(_silent: bool = false) -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	_stop_tracking()
	remove_from_group("enemy")
	remove_from_group("damageable")
	collision_layer = 0
	velocity = Vector2.ZERO
	_cone.visible = false
	_anim.show_state("dead", facing)
	silhueta.visible = false
	z_index = -2
	killed.emit()


func _build_cone() -> void:
	var r := vision_range()
	var pts := PackedVector2Array([Vector2.ZERO])
	var half := deg_to_rad(Vision.FOV_DEG / 2.0)
	for i in 9:
		pts.append(Vector2.from_angle(-half + 2.0 * half * i / 8.0) * r)
	_cone.polygon = pts


func _update_visuals(moving: bool) -> void:
	_cone.rotation = facing.angle()
	_cone.color = Color(1, 0.25, 0.15, 0.28) if state == State.ATTACK else Color(1, 0.97, 0.75, 0.2)
	var s := "idle"
	if _shoot_anim_t > 0.0:
		s = "shoot"
	elif moving:
		s = "run" if state == State.INVESTIGATE else "walk"
	_anim.show_state(s, facing)
