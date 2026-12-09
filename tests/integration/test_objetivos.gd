extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(objective: int, build: Callable) -> MissionController:
	var m: MissionController = Fase.new()
	m.objective = objective
	m.build = build
	m.skip_parachute = true
	add_child_autofree(m)
	return m


## Monta três tanques (os dois primeiros a 20 px um do outro); preenche `out`.
func _tanks(out: Array) -> Callable:
	return func(m: MissionController) -> void:
		out.append(m.add_objective("T1", Vector2(300, 300), &"tanque"))
		out.append(m.add_objective("T2", Vector2(320, 300), &"tanque"))
		out.append(m.add_objective("T3", Vector2(600, 300), &"tanque"))


func test_three_tanks_all_required():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	t[0].take_damage(&"time_bomb")
	t[2].take_damage(&"time_bomb")
	assert_false(m.objective_done)
	assert_eq(m.objectives_left(), 1)
	assert_eq(m.hud._message.text, Textos.MSG_TARGETS_LEFT % [2, 3])
	t[1].take_damage(&"time_bomb")
	assert_true(m.objective_done)
	assert_eq(m.objectives_left(), 0)


func test_one_blast_two_tanks():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	Explosion.spawn(m, Vector2(310, 300), 48.0, &"time_bomb")
	assert_true(t[0].is_destroyed)
	assert_true(t[1].is_destroyed)
	assert_eq(m.objectives_left(), 1)
	assert_eq(m.hud._message.text, Textos.MSG_TARGETS_LEFT % [2, 3])


func test_tank_ignores_bullet():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	t[0].take_damage(&"bullet")
	assert_false(t[0].is_destroyed)
	assert_eq(t[0].art, &"tanque")


# ------------------------------------------------------------ pegar item
func _folder(out: Array) -> Callable:
	return func(m: MissionController) -> void:
		out.append(m.add_collect(Vector2(400, 300)))


func test_collect_by_walking():
	var c := []
	var m := _make(MissionDef.Objective.COLLECT, _folder(c))
	m.player.global_position = c[0].global_position
	await wait_physics_frames(3)
	assert_true(m.objective_done)
	assert_eq(m.hud._message.text, Textos.MSG_COLLECTED)
	assert_eq(m.compass_target(), m.get_node("Extracao").global_position)


func test_collect_ignores_player_on_board():
	var c := []
	var m := _make(MissionDef.Objective.COLLECT, _folder(c))
	m.player.set_airborne(true)
	m.player.global_position = c[0].global_position
	await wait_physics_frames(3)
	assert_false(m.objective_done)
	assert_eq(m.compass_target(), c[0].global_position)


func test_collect_survives_explosion():
	var c := []
	var m := _make(MissionDef.Objective.COLLECT, _folder(c))
	Explosion.spawn(m, c[0].global_position, 40.0, &"grenade")
	assert_false(c[0].is_destroyed)
	assert_true(is_instance_valid(c[0]))


func test_palm_and_tent_block_walking():
	var nodes := []
	var _m := _make(MissionDef.Objective.NONE, func(m: MissionController) -> void:
		nodes.append(m.add_palm(Vector2(200, 200)))
		nodes.append(m.add_tent(Vector2(500, 200))))
	for n in nodes:
		var bodies: Array = n.find_children("*", "StaticBody2D", true, false)
		if n is StaticBody2D:
			bodies.append(n)
		assert_gt(bodies.size(), 0)
		for b in bodies:
			assert_eq(b.collision_layer & 1, 1)


# ------------------------------------------------------------ noite
func _night(out: Array) -> MissionController:
	var m: MissionController = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.night_mult = 0.7
	m.build = func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(Vector2(300, 300), Vector2.DOWN))
		out.append(lvl.add_tower(Vector2(500, 300), Vector2.DOWN))
		out.append(lvl.add_nest(Vector2(600, 300), Vector2.DOWN))
		out.append(lvl.add_jeep(PackedVector2Array([Vector2(700, 200), Vector2(800, 200)])))
	m.skip_parachute = true
	add_child_autofree(m)
	return m


func test_night_reduces_enemy_vision():
	var e := []
	var _m := _night(e)
	assert_almost_eq(e[0].vision_range(), 140.0, 0.01)
	assert_almost_eq(e[1].vision_range(), 210.0, 0.01)
	assert_almost_eq(e[2].vision_mult, 0.7, 0.001)
	assert_almost_eq(e[3].vision_mult, 0.7, 0.001)


func test_night_adds_player_light():
	var e := []
	var m := _night(e)
	assert_eq(m.player.find_children("*", "PointLight2D", false, false).size(), 1)


func test_day_has_no_player_light():
	var m := _make(MissionDef.Objective.NONE, func(_l): pass)
	assert_eq(m.player.find_children("*", "PointLight2D", false, false).size(), 0)
