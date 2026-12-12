class_name Prisoner
extends CharacterBody2D
## Prisioneiro: fica parado na cela até ser libertado; depois segue o rastro do jogador,
## imitando a postura dele. Nunca atira. Uma bala (fora da trincheira) ou explosão mata.

signal died

## Distância entre amostras do rastro do jogador.
const TRAIL_STEP := 6.0
## O prisioneiro `slot` fica GAP + SLOT_GAP × slot px atrás do jogador no rastro.
const GAP := 14.0
const SLOT_GAP := 12.0
## Longe do ponto que deveria ocupar: corre para alcançar.
const CATCH_UP_PX := 40.0
const BUSH_RADIUS := 8.0

## Folha de sprites (definir antes de entrar na árvore): prisioneiro ou cientista.
var sheet := "res://assets/sprites/soldados/prisioneiro.png"
var freed := false
var dead := false
var posture: int = Vision.Posture.WALK
var facing := Vector2.DOWN
var in_bush := false
var in_trench := false
## Sobre o chão da mata fechada (a copa esconde).
var in_canopy := false
## Dentro de um tile de rio fundo: nada atrás do jogador.
var swimming := false
var hit_extent := 4.0

var _leader: Player
## Lugar na fila atrás do jogador (0 = primeiro). A cela recompacta quando alguém morre.
var slot := 0
## Posições do jogador, da mais antiga para a mais nova.
var _trail: Array[Vector2] = []
## Próximo ponto do rastro a alcançar.
var _next := 0
var _anim: SoldierAnim
var _silhueta: Silhueta
var _terreno: TileMapLayer
var _step_cd := 0.0


func _ready() -> void:
	add_to_group("prisoner")
	add_to_group("damageable")
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_anim = SoldierAnim.new()
	_anim.setup(sheet)
	add_child(_anim)
	_silhueta = Silhueta.new()
	add_child(_silhueta)
	_silhueta.follow(_anim)


## Libertado: passa a seguir o rastro de `leader`, na posição `slot` da fila.
## `via` é o ponto de saída (a porta da cela): o rastro começa por ele.
func free_and_follow(leader: Player, slot: int, via: Vector2 = Vector2.INF) -> void:
	if dead or freed:
		return
	freed = true
	_leader = leader
	slot = slot
	_trail = []
	if via != Vector2.INF:
		_trail.append(via)
	_trail.append(leader.global_position)
	_next = 0


func _physics_process(_delta: float) -> void:
	if dead:
		return
	_update_cover()
	var moving := false
	velocity = Vector2.ZERO
	if freed and is_instance_valid(_leader) and not _leader.is_dead():
		var lp := _leader.global_position
		if lp.distance_to(_trail[-1]) >= TRAIL_STEP:
			_trail.append(lp)
		posture = _leader.posture
		# anda pelo rastro, ponto a ponto, até ficar à distância da fila
		while _next < _trail.size() - 1 and global_position.distance_to(_trail[_next]) < 3.0:
			_next += 1
		if _path_left() > GAP + SLOT_GAP * slot:
			var goal := _trail[_next]
			var off := goal - global_position
			var speed: float = Player.SPEED[posture]
			if _path_left() > GAP + SLOT_GAP * slot + CATCH_UP_PX:
				speed = maxf(speed, Player.SPEED[Vision.Posture.RUN])
			if swimming:
				speed = minf(speed, Player.SWIM_SPEED)
			velocity = off.normalized() * speed if off.length() > 0.5 else Vector2.ZERO
			if velocity != Vector2.ZERO:
				facing = velocity.normalized()
				moving = true
		_drop_old_points()
	move_and_slide()
	_stamp(_delta, moving)
	_update_anim(moving)
	_silhueta.follow(_anim)


## Liberto e andando, deixa pegadas na neve como o jogador.
func _stamp(delta: float, moving: bool) -> void:
	_step_cd -= delta
	if not moving or _step_cd > 0.0:
		return
	var crawl := posture == Vision.Posture.CRAWL
	# correndo (ou alcançando o jogador) o passo é mais curto, como o do jogador correndo:
	# senão as marcas ficam longe demais e a trilha se parte
	var running := velocity.length() >= Player.SPEED[Vision.Posture.RUN] - 1.0
	_step_cd = 0.5 if crawl else (0.25 if running else 0.38)
	var fp := FootprintLayer.find(get_tree())
	if fp:
		fp.try_stamp(global_position, facing, crawl, get_instance_id())


## Distância, pelo rastro, daqui até o jogador.
func _path_left() -> float:
	var d := global_position.distance_to(_trail[_next])
	for i in range(_next, _trail.size() - 1):
		d += _trail[i].distance_to(_trail[i + 1])
	return d + _trail[-1].distance_to(_leader.global_position)


func _drop_old_points() -> void:
	if _next > 32:
		_trail = _trail.slice(_next)
		_next = 0


func _update_cover() -> void:
	in_trench = false
	if _terreno == null and is_inside_tree():
		_terreno = get_tree().get_first_node_in_group("terreno")
	var under := Terreno.atlas_at(_terreno, global_position)
	in_trench = under == Terreno.TRINCHEIRA
	in_canopy = Terreno.is_canopy(under)
	in_bush = false
	for b in get_tree().get_nodes_in_group("bush"):
		if b.global_position.distance_to(global_position) <= BUSH_RADIUS:
			in_bush = true
			break
	swimming = Terreno.is_river(under)
	_anim.set_submerged(swimming)
	if swimming:
		in_bush = false
		in_trench = false


func _update_anim(moving: bool) -> void:
	var state := "idle"
	if posture == Vision.Posture.CRAWL:
		state = "crawl"
	elif moving:
		state = "run" if posture == Vision.Posture.RUN else "walk"
	_anim.show_state(state, facing, 1.0 if moving or state != "crawl" else 0.0)


## Tiro. Retorna false se não pegou (rastejando dentro da trincheira, como o jogador).
func apply_hit() -> bool:
	if dead:
		return false
	_update_cover()
	if in_trench and posture == Vision.Posture.CRAWL:
		return false
	_die()
	return true


func take_damage(kind: StringName) -> void:
	if dead:
		return
	if kind == &"bullet":
		apply_hit()
	else:
		_die()


func _die() -> void:
	dead = true
	velocity = Vector2.ZERO
	remove_from_group("damageable")
	collision_layer = 0
	collision_mask = 0
	_anim.show_state("dead", facing)
	_silhueta.visible = false
	Sfx.play(self, "res://assets/sfx/ferido.ogg", global_position)
	died.emit()
