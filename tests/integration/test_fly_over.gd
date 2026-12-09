extends GutTest
## Avião do sobrevoo: lançamentos em ordem, salto, fim da rota e jogador a bordo.

var _dropped: Array = []
var _jumps: Array = []
var _finished := 0
var _rider: Node2D


func before_each():
	_dropped = []
	_jumps = []
	_finished = 0


func _fly(kits: Array) -> FlyOver:
	var root := Node2D.new()
	add_child_autofree(root)
	_rider = Node2D.new()
	root.add_child(_rider)
	var f := FlyOver.new()
	f.path = FlightPath.for_map(Rect2(0, 0, 960, 640), Vector2(72, 488))
	f.kits = kits
	f.rider = _rider
	f.pod_dropped.connect(func(k, p): _dropped.append([k, p]))
	f.jumped.connect(func(p): _jumps.append(p))
	f.finished.connect(func(): _finished += 1)
	root.add_child(f)
	f.set_physics_process(false)  # os testes avançam o avião com step()
	return f


func test_fire_drops_kits_in_order_then_jumps():
	var f := _fly([PodKit.Kit.MEDICO, PodKit.Kit.MUNICAO])
	f.press_fire()
	f.press_fire()
	assert_eq(_dropped.map(func(d): return d[0]), [PodKit.Kit.MEDICO, PodKit.Kit.MUNICAO])
	assert_false(f.has_jumped)
	assert_eq(f.prompt(), "Tiro: saltar")
	f.press_fire()
	assert_true(f.has_jumped)
	assert_eq(_jumps.size(), 1)
	f.press_fire()
	assert_eq(_jumps.size(), 1)


func test_drop_happens_where_the_plane_is():
	var f := _fly([PodKit.Kit.MUNICAO])
	f.step(1.0, 0.0)
	f.press_fire()
	assert_eq(_dropped[0][1], Vector2(136, 488))


func test_rider_follows_plane_until_jump():
	var f := _fly([])
	f.step(1.0, 0.0)
	assert_eq(_rider.global_position, f.plane_pos)
	f.press_fire()
	f.step(1.0, 0.0)
	assert_ne(_rider.global_position, f.plane_pos)


func test_end_of_route_auto_jumps_with_remaining_pods():
	var f := _fly([PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	f.press_fire()
	f.step(100.0, 0.0)
	assert_true(f.has_jumped)
	assert_eq(_dropped.size(), 3)
	assert_eq(_jumps[0], Vector2(944, 488))


func test_lateral_steer_stays_inside_map():
	var f := _fly([])
	var down := Vector2(0, 1).dot(f.path.side)  # o mesmo cálculo da entrada do jogador
	for i in 100:
		f.step(0.05, down)
	assert_eq(f.plane_pos.y, 624.0)


func test_leaves_and_finishes_after_jump():
	var f := _fly([])
	f.press_fire()
	f.step(100.0, 0.0)
	assert_eq(_finished, 1)


func test_prompt_counts_pods():
	var f := _fly([PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	assert_eq(f.prompt(), "Tiro: lançar cápsula 1/2 (Explosivos)")


func test_engine_sound_plays():
	var f := _fly([])
	assert_true(f.sound.playing)


func test_player_airborne_is_ignored_and_restored():
	var p: Player = load("res://src/actors/player/player.tscn").instantiate()
	add_child_autofree(p)
	p.set_airborne(true)
	assert_null(get_tree().get_first_node_in_group("player"))
	assert_false(p.is_in_group("damageable"))
	assert_eq(p.collision_layer, 0)
	assert_eq(p.collision_mask, 0)
	assert_false(p.visible)
	assert_false(p.controls_enabled)
	p.set_airborne(false)
	assert_eq(get_tree().get_first_node_in_group("player"), p)
	assert_true(p.is_in_group("damageable"))
	assert_eq(p.collision_layer, 2)
	assert_eq(p.collision_mask, 1)
	assert_true(p.visible)
	assert_true(p.controls_enabled)
