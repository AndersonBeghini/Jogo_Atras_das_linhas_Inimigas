extends GutTest
## Erros relatados pelo usuário no teste do Marco 1 (missão do deserto, Veterano).

const P := "user://test_bugs.json"
var _old_path: String
var _old_careers: Array


func before_each():
	_old_path = Game.save_path
	_old_careers = Game.careers
	Game.save_path = P
	Game.careers = []
	Game.current = Game.create_career("Bugs", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))


func after_each():
	Game.save_path = _old_path
	Game.careers = _old_careers
	Game.current = null
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)


func _desert() -> MissionController:
	var lvl: MissionController = load("res://levels/deserto_1.tscn").instantiate()
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func _nest(lvl: MissionController) -> MgNest:
	for n in lvl.find_children("*", "", true, false):
		if n is MgNest:
			return n
	return null


func test_rocket_destroys_mg_nest():
	var lvl := _desert()
	var nest := _nest(lvl)
	var p := lvl.player
	p.controls_enabled = false
	p.wounds = WoundState.new(99)  # o ninho atira de volta; o teste é sobre o foguete
	p.inventory.rockets = 2
	p.global_position = nest.global_position + Vector2(0, 90)
	p.facing = Vector2.UP
	p.posture = Vision.Posture.WALK
	p.selected_item = &"rockets"
	p.use_selected()
	await wait_seconds(1.0)
	assert_true(nest.destroyed, "foguete deve derrubar o ninho")


func test_time_bomb_explodes_and_spares_player_far_away():
	var lvl := _desert()
	var p := lvl.player
	p.controls_enabled = false
	p.inventory.time_bombs = 1
	p.selected_item = &"time_bombs"
	var spot := p.global_position
	p.use_selected()
	await wait_physics_frames(2)
	var bombs := lvl.find_children("*", "TimeBomb", true, false)
	p.global_position = spot + Vector2(0, -120)
	await wait_seconds(TimeBomb.FUSE_S + 1.0)
	assert_false(p.is_dead(), "jogador longe não morre")
	assert_eq(p.wounds.total_hits_taken, 0)
	assert_eq(lvl.find_children("*", "TimeBomb", true, false).size(), 0, "bomba explodiu e sumiu")


func test_time_bomb_at_antenna_destroys_it_and_player_who_ran_survives():
	var lvl := _desert()
	var p := lvl.player
	p.controls_enabled = false
	var antenna: ObjectiveTarget = lvl.get_tree().get_first_node_in_group("objective")
	p.inventory.time_bombs = 1
	p.selected_item = &"time_bombs"
	p.global_position = antenna.global_position + Vector2(0, 22)
	p.use_selected()
	await wait_physics_frames(2)
	p.global_position = antenna.global_position + Vector2(0, 90)  # correu para longe
	await wait_seconds(TimeBomb.FUSE_S + 1.0)
	assert_true(antenna.is_destroyed, "antena destruída")
	assert_true(lvl.objective_done)
	assert_false(p.is_dead())


func test_no_bush_hides_a_mine():
	var lvl := _desert()
	var mines := lvl.find_children("*", "Mine", true, false)
	var bushes := get_tree().get_nodes_in_group("bush")
	assert_gt(mines.size(), 0)
	for m in mines:
		for b in bushes:
			var d: float = m.global_position.distance_to(b.global_position)
			assert_gt(d, 24.0, "arbusto em %s cobre a mina em %s" % [b.global_position, m.global_position])


func test_builder_keeps_bushes_off_mines_in_any_order():
	var lvl := _desert()
	var spot := Vector2(16 * 20 + 8, 16 * 20 + 8)
	var before := lvl.add_bush(spot)
	lvl.add_mine(spot + Vector2(5, 0))
	assert_false(is_instance_valid(before), "mina colocada depois remove o arbusto")
	assert_null(lvl.add_bush(spot + Vector2(0, 6)), "arbusto colocado depois é recusado")


func test_mines_show_when_walking_close_and_fully_when_crawling():
	var lvl := _desert()
	var p := lvl.player
	p.controls_enabled = false
	var m: Mine = lvl.find_children("*", "Mine", true, false)[0]
	p.posture = Vision.Posture.WALK
	p.global_position = m.global_position + Vector2(0, 100)
	await wait_process_frames(2)
	assert_lt(m.visibility(), 0.2, "longe: quase invisível")
	p.global_position = m.global_position + Vector2(0, 44)
	await wait_process_frames(2)
	assert_between(m.visibility(), 0.5, 0.8, "andando perto: dá para ver")
	p.posture = Vision.Posture.CRAWL
	await wait_process_frames(2)
	assert_eq(m.visibility(), 1.0, "rastejando perto: totalmente visível")


func test_revealed_mine_shows_a_visible_marker():
	var lvl := _desert()
	var p := lvl.player
	p.controls_enabled = false
	var m: Mine = lvl.find_children("*", "Mine", true, false)[0]
	p.posture = Vision.Posture.WALK
	p.global_position = m.global_position + Vector2(0, 100)
	await wait_process_frames(2)
	assert_false(m.marker_shown(), "longe: sem marca")
	p.global_position = m.global_position + Vector2(0, 44)
	await wait_process_frames(2)
	assert_true(m.marker_shown(), "perto: marca de alerta aparece")
	assert_gte(m.marker_radius(), 6.0, "marca grande o bastante para ver (o desenho antigo tinha ~2 px)")
