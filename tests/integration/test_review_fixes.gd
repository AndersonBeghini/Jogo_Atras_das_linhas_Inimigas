extends GutTest
## Regressões encontradas na revisão final, testadas nas fases reais.

const P := "user://test_review.json"
var _old_path: String
var _old_careers: Array


func before_each():
	_old_path = Game.save_path
	_old_careers = Game.careers
	Game.save_path = P
	Game.careers = []
	Game.current = Game.create_career("Revisao", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))


func after_each():
	get_tree().paused = false
	Game.save_path = _old_path
	Game.careers = _old_careers
	Game.current = null
	Game.drop_point = Vector2.INF
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)


func _desert() -> MissionController:
	var lvl: MissionController = load("res://levels/deserto_1.tscn").instantiate()
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func _cell_center(c: Vector2i) -> Vector2:
	return Vector2(c) * 16.0 + Vector2(8, 8)


func _is_solid(lvl: MissionController, p: Vector2) -> bool:
	var t := lvl.terrain()
	return t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS


func test_enemies_in_real_level_hear_noise():
	var lvl := _desert()
	var e: SoldierEnemy = null
	for n in lvl.find_children("*", "", true, false):
		if n is SoldierEnemy and n.mode == "sentry":
			e = n
			break
	get_tree().get_first_node_in_group("noise_bus").emit_noise(e.global_position + Vector2(0, 60), 320)
	await wait_physics_frames(2)
	assert_eq(e.state, SoldierEnemy.State.INVESTIGATE)


func test_trench_protects_in_real_level():
	var lvl := _desert()
	var trench := Vector2i(-1, -1)
	for c in lvl.terrain().get_used_cells():
		if lvl.terrain().get_cell_atlas_coords(c) == Terreno.TRINCHEIRA:
			trench = c
			break
	lvl.player.posture = Vision.Posture.CRAWL
	lvl.player.global_position = _cell_center(trench)
	await wait_physics_frames(1)
	assert_true(lvl.player.in_trench)
	assert_false(lvl.player.apply_hit())


func test_death_is_saved_immediately():
	var lvl := _desert()
	Game.current.begin_mission("deserto_1")
	lvl.player.apply_explosion(5)
	await wait_physics_frames(3)
	# antes da tela de resultado (2 s): o save já tem a morte
	var saved: Career = CareerStore.load_all(P)[0]
	assert_eq(saved.status, Career.Status.KIA)
	assert_eq(saved.in_progress_mission, "")


func test_drop_point_inside_building_is_moved_out():
	Game.drop_point = _cell_center(Vector2i(71, 31))  # prédio de concreto
	var lvl := _desert()
	assert_false(_is_solid(lvl, lvl.player.global_position))


func test_pod_inside_rock_is_moved_out():
	var lvl := _desert()
	var pod := lvl.spawn_pod(PodKit.Kit.MUNICAO, _cell_center(Vector2i(72, 31)), false)
	assert_false(_is_solid(lvl, pod.global_position))
