extends GutTest
## Sobrevoo de inserção na fase real: avião, cápsulas, salto, relógio e música.

const P := "user://test_sobrevoo.json"
var _old_path: String
var _old_careers: Array


func before_each():
	_old_path = Game.save_path
	_old_careers = Game.careers
	Game.save_path = P
	Game.careers = []
	Game.current = Game.create_career("Sobrevoo", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	Game.pod_plan = [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO]


func after_each():
	get_tree().paused = false
	Game.save_path = _old_path
	Game.careers = _old_careers
	Game.current = null
	Game.pod_plan = []
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)


func _desert() -> MissionController:
	var lvl: MissionController = load("res://levels/deserto_1.tscn").instantiate()
	add_child_autofree(lvl)
	return lvl


func _cell_center(c: Vector2i) -> Vector2:
	return Vector2(c) * 16.0 + Vector2(8, 8)


func _is_solid(lvl: MissionController, p: Vector2) -> bool:
	var t := lvl.terrain()
	return t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS


func test_mission_starts_in_the_plane_with_clock_stopped():
	var m := _desert()
	assert_not_null(m.fly_over)
	assert_false(m.clock.running)
	assert_false(m.player.visible)
	assert_null(get_tree().get_first_node_in_group("player"))
	assert_eq(get_tree().get_nodes_in_group("supply_pod").size(), 0)


func test_fire_drops_planned_pods_then_jumps():
	var m := _desert()
	for i in 3:
		m.fly_over.press_fire()
	var pods := get_tree().get_nodes_in_group("supply_pod")
	assert_eq(pods.map(func(p): return p.kit), [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	assert_false(m.player.visible)
	m.fly_over.press_fire()
	assert_true(m.player.visible)
	assert_false(m.player.controls_enabled)


func test_clock_starts_on_landing():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.press_fire()
	assert_false(m.clock.running)
	await wait_seconds(3.3)
	assert_true(m.clock.running)
	assert_true(m.player.controls_enabled)


func test_jump_over_building_lands_on_free_ground():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.plane_pos = _cell_center(Vector2i(71, 31))  # prédio de concreto
	m.fly_over.press_fire()
	await wait_seconds(3.3)
	assert_false(_is_solid(m, m.player.global_position))


func test_mine_under_route_ignores_player_on_board():
	var m := _desert()
	var mine := m.add_mine(m.fly_over.plane_pos + m.fly_over.path.dir * 120.0)
	m.fly_over.step(1.0, 0.0)
	await wait_physics_frames(10)  # a física leva alguns quadros para registrar a sobreposição
	assert_true(is_instance_valid(mine) and not mine.is_queued_for_deletion())


func test_pause_freezes_the_plane():
	var m := _desert()
	get_tree().paused = true
	var p0: Vector2 = m.fly_over.plane_pos
	await wait_physics_frames(3)
	assert_eq(m.fly_over.plane_pos, p0)
	get_tree().paused = false


func test_music_ducks_during_flight():
	var m := _desert()
	assert_eq(m._music.volume_db, -20.0)


func test_flight_prompt_is_centered_on_screen():
	var m := _desert()
	await wait_process_frames(2)
	var r: Rect2 = m.hud._message.get_global_rect()
	assert_eq(m.hud._message.text, "Tiro: lançar cápsula 1/3 (Munição)")
	assert_almost_eq(r.get_center().x, get_viewport().get_visible_rect().size.x / 2.0, 1.0)


func test_no_collision_until_landing():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.press_fire()
	assert_true(m.player.visible)
	assert_eq(m.player.collision_layer, 0, "no ar não pisa mina nem entra no resgate")
	await wait_seconds(3.3)
	assert_eq(m.player.collision_layer, 2)
	assert_eq(m.player.collision_mask, 1)


func test_treino_auto_jump_over_helicopter_is_not_extracted_in_the_air():
	Game.pod_plan = []
	var m: MissionController = load("res://levels/treino.tscn").instantiate()
	add_child_autofree(m)
	m.fly_over.step(100.0, 0.0)
	await wait_seconds(2.8)
	assert_false(m._extracted)
	assert_false(m._ended)


func test_alarm_during_descent_keeps_normal_music_silent():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.press_fire()
	m._on_alarm()
	await wait_seconds(2.3)
	assert_almost_eq(m._music.volume_db, -60.0, 0.5)
