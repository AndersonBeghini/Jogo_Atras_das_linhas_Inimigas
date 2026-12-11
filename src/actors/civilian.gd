class_name Civilian
extends CharacterBody2D
## Civil do vilarejo (Floresta). Anda devagar pela rota; se vê o soldado, fica alerta ("!"),
## grita e corre até o guarda vivo mais próximo: chegando, o alarme dispara e o guarda vai
## investigar onde o soldado foi visto. Tiros e explosões por perto o fazem se esconder (sem
## alarme). Atingido, cai; se foi o jogador, a missão perde pontos.

signal reported(guard: SoldierEnemy, seen_at: Vector2)
signal hit(by_player: bool)

enum State { WANDER, ALERT, RUN, HIDE, DOWN }

const VISION := 140.0
const ALERT_S := 0.6
const RUN_SPEED := 75.0
const WALK_SPEED := 22.0
const REPORT_PX := 24.0
## A cada quanto tempo o civil que corre reescolhe o guarda (o escolhido pode ter morrido).
const RETARGET_S := 0.5
## Sem casa por perto: foge do barulho por este tempo e então some.
const FLEE_S := 3.0
## Correndo ou indo para a porta sem avançar por este tempo (parede, tronco, rio): desiste.
## Correndo, vai se esconder; indo para a porta, se esconde ali mesmo.
const STUCK_S := 0.8

var state: int = State.WANDER
var route: PackedVector2Array = PackedVector2Array()
## Folha de sprites (definir antes de entrar na árvore).
var sheet := "res://assets/sprites/soldados/civil_a.png"
var vision_mult := 1.0
var facing := Vector2.DOWN
var hit_extent := 4.0
## Escondido em casa (ou longe): fora do jogo.
var sheltered := false

var _seen_at := Vector2.ZERO
var _alert_t := 0.0
var _guard: SoldierEnemy
var _retarget_t := 0.0
var _route_i := 0
var _pause_t := 0.0
var _hide_goal := Vector2.INF
var _flee_from := Vector2.ZERO
var _flee_t := 0.0
var _stuck_t := 0.0
var _anim: SoldierAnim
var _mark: Label


func _ready() -> void:
	add_to_group("civilian")
	add_to_group("damageable")
	collision_layer = 2
	collision_mask = 1 | 32
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_anim = SoldierAnim.new()
	_anim.setup(sheet)
	add_child(_anim)
	_mark = Label.new()
	_mark.text = Textos.CIVILIAN_ALERT
	_mark.add_theme_color_override("font_color", Color("ff6040"))
	_mark.add_theme_constant_override("outline_size", 4)
	_mark.add_theme_color_override("font_outline_color", Color("1e1a16"))
	_mark.position = Vector2(-3, -40)
	_mark.visible = false
	add_child(_mark)
	if route.size() > 0:
		global_position = route[0]
	var bus := get_tree().get_first_node_in_group("noise_bus")
	if bus:
		bus.noise.connect(_on_noise)


func _physics_process(delta: float) -> void:
	if state == State.DOWN or sheltered:
		return
	velocity = Vector2.ZERO
	match state:
		State.WANDER:
			var p := _visible_player()
			if p:
				state = State.ALERT
				_alert_t = 0.0
				_seen_at = p.global_position
				facing = (_seen_at - global_position).normalized()
				_mark.visible = true
			else:
				_wander(delta)
		State.ALERT:
			var p := _visible_player()
			if p:
				_seen_at = p.global_position
			_alert_t += delta
			if _alert_t >= ALERT_S:
				state = State.RUN
				_retarget_t = 0.0
				Sfx.play(self, "res://assets/sfx/grito.wav", global_position, -6.0)
		State.RUN:
			_retarget_t -= delta
			if _retarget_t <= 0.0 or not _alive(_guard):
				_retarget_t = RETARGET_S
				_guard = _nearest_guard()
			if _guard == null:
				_start_hide(global_position)
			elif global_position.distance_to(_guard.global_position) <= REPORT_PX:
				_guard.alert_to(_seen_at)
				reported.emit(_guard, _seen_at)
				_guard = null
				state = State.WANDER
				_mark.visible = false
			else:
				_move_to(_guard.global_position, RUN_SPEED)
		State.HIDE:
			if _hide_goal != Vector2.INF:
				if global_position.distance_to(_hide_goal) <= 6.0:
					_vanish()
				else:
					_move_to(_hide_goal, RUN_SPEED)
			else:
				_flee_t += delta
				var away := global_position - _flee_from
				_move_to(global_position + (away.normalized() if away.length() > 0.1 else Vector2.DOWN) * 20.0, RUN_SPEED)
				if _flee_t >= FLEE_S:
					_vanish()
	var before := global_position
	move_and_slide()
	_check_stuck(before, delta)
	_update_anim()


## Correndo ou indo para a porta, quem quase não sai do lugar conta como travado.
func _check_stuck(before: Vector2, delta: float) -> void:
	if state != State.RUN and state != State.HIDE:
		_stuck_t = 0.0
		return
	if global_position.distance_to(before) < RUN_SPEED * delta * 0.25:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if _stuck_t < STUCK_S:
		return
	_stuck_t = 0.0
	if state == State.RUN:
		_start_hide(global_position)
	else:
		_vanish()


func _wander(delta: float) -> void:
	if route.size() < 2:
		return
	if _pause_t > 0.0:
		_pause_t -= delta
		return
	var goal := route[_route_i]
	if global_position.distance_to(goal) < 3.0:
		_route_i = (_route_i + 1) % route.size()
		_pause_t = randf_range(1.0, 3.0)
		return
	_move_to(goal, WALK_SPEED)


func _move_to(goal: Vector2, speed: float) -> void:
	var off := goal - global_position
	if off.length() < 0.5:
		return
	velocity = off.normalized() * speed
	facing = velocity.normalized()


## O soldado, se o civil o vê (só o jogador: prisioneiros não chamam a atenção).
func _visible_player() -> Node2D:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null or (p.has_method("is_dead") and p.is_dead()):
		return null
	var r: float = VISION * vision_mult * EnemyTargets.observer_mult(self)
	if not Vision.can_see(global_position, facing, p.global_position, r, p.posture, p.in_bush, p.in_trench,
			EnemyTargets.in_canopy(p)):
		return null
	var q := PhysicsRayQueryParameters2D.create(global_position, p.global_position, 4)
	return p if get_world_2d().direct_space_state.intersect_ray(q).is_empty() else null


func _alive(g: SoldierEnemy) -> bool:
	return g != null and is_instance_valid(g) and g.state != SoldierEnemy.State.DEAD


func _nearest_guard() -> SoldierEnemy:
	var best: SoldierEnemy = null
	var best_d := INF
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is SoldierEnemy and e.mode != "tower" and _alive(e):
			var d := global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


## Vai para a porta da casa mais próxima; sem casa, foge de `from`.
func _start_hide(from: Vector2) -> void:
	state = State.HIDE
	_stuck_t = 0.0
	_mark.visible = false
	_guard = null
	_flee_from = from
	_flee_t = 0.0
	_hide_goal = Vector2.INF
	var best_d := INF
	for h in get_tree().get_nodes_in_group("casa"):
		var door: Vector2 = h.get_meta(&"door", h.global_position)
		var d := global_position.distance_to(door)
		if d < best_d:
			best_d = d
			_hide_goal = door


func _vanish() -> void:
	sheltered = true
	visible = false
	velocity = Vector2.ZERO
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0


func _on_noise(pos: Vector2, radius: float) -> void:
	if state == State.DOWN or sheltered or state == State.HIDE:
		return
	if global_position.distance_to(pos) <= radius:
		_start_hide(pos)


## Tiro, faca, explosão ou atropelamento. Bala inimiga e jipe não contam contra o jogador.
func take_damage(kind: StringName) -> void:
	if state == State.DOWN or sheltered:
		return
	state = State.DOWN
	velocity = Vector2.ZERO
	_mark.visible = false
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0
	_anim.show_state("dead", facing)
	Sfx.play(self, "res://assets/sfx/ferido.ogg", global_position)
	hit.emit(kind != &"enemy_bullet" and kind != &"jeep")


func _update_anim() -> void:
	var moving := velocity != Vector2.ZERO
	var state_name := "idle"
	if moving:
		state_name = "run" if velocity.length() > WALK_SPEED + 1.0 else "walk"
	_anim.show_state(state_name, facing)
