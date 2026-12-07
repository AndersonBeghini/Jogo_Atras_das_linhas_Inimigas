extends GutTest

var m: MissionController


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []
	Game.drop_point = Vector2.INF
	m = load("res://tests/integration/missao_teste.tscn").instantiate()
	m.skip_parachute = true
	add_child_autofree(m)
	watch_signals(m)


func after_each():
	get_tree().paused = false


func test_success_path():
	m.get_node("Alvo").take_damage(&"time_bomb")
	assert_true(m.objective_done)
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_seconds(1.4)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.SUCCESS])


func test_extraction_without_objective_fails():
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_seconds(1.4)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.FAIL_NO_OBJECTIVE])


func test_bullet_does_not_destroy_objective():
	m.get_node("Alvo").take_damage(&"bullet")
	m.get_node("Alvo").take_damage(&"grenade")
	assert_false(m.objective_done)


func test_time_out_is_mia():
	await wait_seconds(5.4)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.MIA])


func test_abort():
	m.abort()
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.FAIL_ABORT])


func test_death_is_kia():
	m.player.apply_explosion(5)
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.KIA])


func test_ends_only_once():
	m.abort()
	await wait_physics_frames(3)
	m.player.apply_explosion(5)
	await wait_physics_frames(3)
	assert_signal_emit_count(m, "ended", 1)


func test_focus_loss_pauses():
	m.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused)


func test_inventory_comes_from_loadout():
	assert_eq(m.player.inventory.rifle_ammo, 120)
	assert_eq(m.player.inventory.time_bombs, 1)


func test_pod_pickup_adds_items():
	m.spawn_pod(PodKit.Kit.EXPLOSIVOS, m.player.global_position + Vector2(40, 0), false)
	m.player.global_position += Vector2(40, 0)
	await wait_physics_frames(4)
	assert_eq(m.player.inventory.time_bombs, 3)


func test_difficulty_scales_clock():
	assert_almost_eq(m.clock.limit_s, 5.0, 0.01)
