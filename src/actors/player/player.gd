class_name Player
extends CharacterBody2D
## O soldado do jogador: 8 direções, três posturas, fuzil, itens e faca.

signal hit
signal died
signal item_used(item: StringName)
signal fired
## Tentou fotografar sem alvo enquadrado.
signal photo_missed

const SPEED := {Vision.Posture.WALK: 60.0, Vision.Posture.RUN: 100.0, Vision.Posture.CRAWL: 25.0}
const FIRE_RATE := 8.0
const RIFLE_RANGE := 220.0
const KNIFE_RANGE := 14.0
const ITEM_CYCLE: Array[StringName] = [&"grenades", &"time_bombs", &"rockets", &"medkits"]
const POSTURE_CYCLE := [Vision.Posture.WALK, Vision.Posture.RUN, Vision.Posture.CRAWL]
const BUSH_RADIUS := 8.0
## Câmera (missões "fotografar"): alcance, abertura e o ruído do clarão.
## Nadando no rio (Floresta): lento, sem armas, postura fixa em andar.
const SWIM_SPEED := 35.0
const PHOTO_RANGE := 96.0
const PHOTO_MIN_DOT := 0.5
const PHOTO_NOISE := 60.0

var posture: int = Vision.Posture.WALK
var facing := Vector2.DOWN
var wounds: WoundState
var inventory: Inventory
var selected_item: StringName = &"grenades"
var in_bush := false
var in_trench := false
## Sobre o chão da mata fechada (a copa esconde).
var in_canopy := false
## Dentro de um tile de rio fundo.
var swimming := false
var level: int = Difficulty.Level.VETERANO
var controls_enabled := true
## Leva a câmera (só nas missões "fotografar"; fora da carga).
var has_camera := false
var hit_extent := 4.0
## Zonas de arame farpado em que o jogador está (BarbedWire incrementa/decrementa).
var slow_zones := 0

var _anim: SoldierAnim
var silhueta: Silhueta
var _fire_cd := 0.0
var _step_cd := 0.0
var _shoot_anim_t := 0.0
var _terreno: TileMapLayer


func _ready() -> void:
	add_to_group("player")
	add_to_group("damageable")
	collision_layer = 2
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if wounds == null:
		wounds = WoundState.new(Difficulty.hits_to_die(level))
	if inventory == null:
		inventory = Loadout.default_for(Difficulty.carry_capacity(level)).to_inventory()
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_anim = SoldierAnim.new()
	_anim.setup("res://assets/sprites/soldados/jogador.png")
	add_child(_anim)
	silhueta = Silhueta.new()
	add_child(silhueta)
	silhueta.follow(_anim)
	_terreno = get_tree().get_first_node_in_group("terreno")


## A bordo do avião: invisível, sem colisão e fora dos grupos que inimigos, minas e
## explosões procuram. Com on = false volta ao normal.
func set_airborne(on: bool) -> void:
	visible = not on
	controls_enabled = not on
	set_solid(not on)
	for g in [&"player", &"damageable"]:
		if on:
			remove_from_group(g)
		elif not is_in_group(g):
			add_to_group(g)


## Liga ou desliga a colisão (camada 2, máscara 1). Desligada no ar: minas, resgate e
## gatilhos só percebem o soldado quando ele toca o chão.
func set_solid(on: bool) -> void:
	collision_layer = 2 if on else 0
	collision_mask = 1 if on else 0


func is_dead() -> bool:
	return wounds.is_dead()


func _physics_process(delta: float) -> void:
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_shoot_anim_t = maxf(_shoot_anim_t - delta, 0.0)
	_update_cover()
	if is_dead():
		return
	var move := Vector2.ZERO
	if controls_enabled:
		move = InputDirs.to_8dir(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"))
		if _modern():
			var aim := get_global_mouse_position() - global_position
			if aim.length() > 2.0:
				facing = aim.normalized()
		elif move != Vector2.ZERO:
			facing = move
		_handle_actions()
	var base: float = SWIM_SPEED if swimming else SPEED[posture]
	var speed: float = base * wounds.speed_factor() * (0.3 if slow_zones > 0 else 1.0)
	velocity = move * speed
	move_and_slide()
	_footsteps(delta, move != Vector2.ZERO)
	_update_anim(move != Vector2.ZERO)


func _modern() -> bool:
	# Acesso pelo caminho: o autoload pode não existir (ferramentas e testes).
	var s := get_node_or_null(^"/root/Settings")
	return s != null and s.scheme == 1  # Settings.Scheme.MODERN


func _handle_actions() -> void:
	if swimming:
		# nadando: só o movimento; nada de postura, tiro, item ou faca
		return
	if Input.is_action_just_pressed(&"posture_cycle"):
		var i := POSTURE_CYCLE.find(posture)
		posture = POSTURE_CYCLE[(i + 1) % POSTURE_CYCLE.size()]
	if Input.is_action_just_pressed(&"item_next"):
		cycle_item(1)
	if Input.is_action_just_pressed(&"item_prev"):
		cycle_item(-1)
	var firing := Input.is_action_pressed(&"fire") or (_modern() and Input.is_action_pressed(&"aim_fire"))
	if firing and _fire_cd <= 0.0:
		fire_once()
	if Input.is_action_just_pressed(&"use_item") or (_modern() and Input.is_action_just_pressed(&"aim_use")):
		use_selected()
	if Input.is_action_just_pressed(&"knife"):
		do_knife()


## Itens que dá para marcar: os da carga e, nas missões "fotografar", a câmera.
func item_cycle() -> Array[StringName]:
	var out: Array[StringName] = ITEM_CYCLE.duplicate()
	if has_camera:
		out.append(&"camera")
	return out


func cycle_item(step: int) -> void:
	var cycle := item_cycle()
	var i := cycle.find(selected_item)
	selected_item = cycle[posmod(i + step, cycle.size())]


## Dispara um tiro do fuzil. Rastejando não dá para atirar.
func fire_once() -> bool:
	if is_dead() or swimming or posture == Vision.Posture.CRAWL or _fire_cd > 0.0:
		return false
	if not inventory.use(&"rifle_ammo"):
		Sfx.play(self, "res://assets/sfx/clique.ogg", global_position, -8.0)
		_fire_cd = 0.3
		return false
	_fire_cd = 1.0 / FIRE_RATE
	_shoot_anim_t = 0.15
	var spread := deg_to_rad(randf_range(-2.0, 2.0))
	Bullet.spawn(get_parent(), global_position + facing * 7.0, facing.rotated(spread), true, RIFLE_RANGE)
	Sfx.play(self, "res://assets/sfx/tiro.wav", global_position, -4.0)
	NoiseBus.emit_from(self, global_position, NoiseBus.GUNSHOT)
	fired.emit()
	return true


func use_selected() -> void:
	if is_dead():
		return
	match selected_item:
		&"grenades":
			if inventory.use(&"grenades"):
				var target := global_position + facing * Grenade.RANGE
				if _modern():
					var to_mouse := get_global_mouse_position() - global_position
					target = global_position + to_mouse.limit_length(Grenade.RANGE)
				Grenade.throw(get_parent(), global_position, target)
				item_used.emit(&"grenades")
		&"time_bombs":
			if inventory.use(&"time_bombs"):
				TimeBomb.plant(get_parent(), global_position)
				item_used.emit(&"time_bombs")
		&"rockets":
			if posture != Vision.Posture.CRAWL and inventory.use(&"rockets"):
				Rocket.fire(get_parent(), global_position + facing * 8.0, facing)
				Sfx.play(self, "res://assets/sfx/tiro.wav", global_position, 0.0)
				NoiseBus.emit_from(self, global_position, NoiseBus.GUNSHOT)
				item_used.emit(&"rockets")
		&"camera":
			take_photo()
		&"medkits":
			if wounds.is_wounded() and inventory.use(&"medkits"):
				wounds.heal()
				Sfx.play(self, "res://assets/sfx/pegar.ogg", global_position, -4.0)
				item_used.emit(&"medkits")


## Fotografa a instalação enquadrada: perto, à frente e sem nada no caminho.
## O clarão faz um barulho fraco. Morto ou a bordo, não faz nada.
func take_photo() -> bool:
	if not has_camera or is_dead() or not is_in_group("player"):
		return false
	var best: PhotoTarget = null
	var best_d := INF
	var space := get_world_2d().direct_space_state
	for o in get_tree().get_nodes_in_group("objective"):
		if not (o is PhotoTarget) or o.is_destroyed:
			continue
		var off: Vector2 = o.global_position - global_position
		var d := off.length()
		if d > PHOTO_RANGE or d >= best_d:
			continue
		if d > 1.0 and facing.dot(off / d) < PHOTO_MIN_DOT:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, o.global_position, 4)).is_empty():
			continue
		best = o
		best_d = d
	if best == null:
		photo_missed.emit()
		return false
	best.photograph()
	_flash()
	Sfx.play(self, "res://assets/sfx/obturador.wav", global_position, -2.0)
	NoiseBus.emit_from(self, global_position, PHOTO_NOISE)
	item_used.emit(&"camera")
	return true


func _flash() -> void:
	var f := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2.from_angle(TAU * i / 12.0) * 10.0)
	f.polygon = pts
	f.color = Color(1, 1, 0.9, 0.85)
	f.position = facing * 6.0 + Vector2(0, -10)
	add_child(f)
	var tw := f.create_tween()
	tw.tween_property(f, "modulate:a", 0.0, 0.15)
	tw.tween_callback(f.queue_free)


## Faca: mata em silêncio um inimigo logo à frente.
func do_knife() -> void:
	if is_dead():
		return
	Sfx.play(self, "res://assets/sfx/faca.ogg", global_position, -6.0)
	for e in get_tree().get_nodes_in_group("enemy"):
		if not (e is SoldierEnemy):
			continue
		var off: Vector2 = e.global_position - global_position
		if off.length() <= KNIFE_RANGE and (off.length() < 4.0 or facing.dot(off.normalized()) > 0.3):
			e.die(true)
			return
	for c in get_tree().get_nodes_in_group("civilian"):
		if c.state == Civilian.State.DOWN or c.sheltered:
			continue
		var off: Vector2 = c.global_position - global_position
		if off.length() <= KNIFE_RANGE and (off.length() < 4.0 or facing.dot(off.normalized()) > 0.3):
			c.take_damage(&"knife")
			return


## Leva um tiro. Retorna false se o tiro não pegou (rastejando dentro da trincheira).
func apply_hit() -> bool:
	if is_dead():
		return false
	_update_cover()
	if in_trench and posture == Vision.Posture.CRAWL:
		return false
	_take_hits(1)
	return true


func apply_explosion(hits: int) -> void:
	if is_dead():
		return
	_take_hits(hits)


func _take_hits(n: int) -> void:
	for i in n:
		wounds.take_hit()
	hit.emit()
	Sfx.play(self, "res://assets/sfx/ferido.ogg", global_position)
	EventLog.write("jogador ferido (%d) em %s, postura %d, ferimentos %d/%d" % [n, global_position, posture, wounds.total_hits_taken, wounds.hits_to_die])
	if wounds.is_dead():
		EventLog.write("jogador morreu")
		velocity = Vector2.ZERO
		_anim.show_state("dead", facing)
		silhueta.visible = false
		died.emit()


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
	# a bordo (sem colisão) não nada
	swimming = Terreno.is_river(under) and collision_mask != 0
	_anim.set_submerged(swimming)
	if swimming:
		in_bush = false
		in_trench = false
		posture = Vision.Posture.WALK


func _footsteps(delta: float, moving: bool) -> void:
	_step_cd -= delta
	if not moving or _step_cd > 0.0:
		return
	var crawl := posture == Vision.Posture.CRAWL
	if crawl:
		_step_cd = 0.5
	else:
		_step_cd = 0.25 if posture == Vision.Posture.RUN else 0.38
		if swimming:
			_step_cd = 0.6
			Sfx.play(self, "res://assets/sfx/bracada.wav", global_position, -16.0, 0.15)
		else:
			Sfx.play(self, "res://assets/sfx/passos.ogg", global_position, -18.0, 0.15)
	# a bordo (fora do grupo "player") não deixa marcas
	if is_in_group("player"):
		var fp := FootprintLayer.find(get_tree())
		if fp:
			fp.try_stamp(global_position, facing, crawl, get_instance_id())


func _update_anim(moving: bool) -> void:
	var state := "idle"
	if posture == Vision.Posture.CRAWL:
		state = "crawl"
	elif _shoot_anim_t > 0.0:
		state = "shoot"
	elif moving:
		state = "run" if posture == Vision.Posture.RUN else "walk"
	var spd := 1.0
	if state == "crawl" and not moving:
		spd = 0.0
	_anim.show_state(state, facing, spd * wounds.speed_factor())
	_anim.modulate = Color(1, 0.75, 0.75) if wounds.is_wounded() else Color.WHITE
	_anim.self_modulate.a = 0.55 if in_bush else 1.0
