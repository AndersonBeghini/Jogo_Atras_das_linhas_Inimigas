extends GutTest
## Chegar ao helicóptero embarca na hora; ele decola e só depois vem o resultado.

var m: MissionController
var ext: ExtractionZone
var _saved := {}


func before_each():
	_saved = {"current": Game.current, "loadout": Game.loadout, "pod_plan": Game.pod_plan}
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []
	m = load("res://tests/integration/missao_teste.tscn").instantiate()
	m.skip_parachute = true
	add_child_autofree(m)
	ext = m.get_node("Extracao")
	watch_signals(m)


func after_each():
	get_tree().paused = false
	Game.current = _saved.current
	Game.loadout = _saved.loadout
	Game.pod_plan = _saved.pod_plan


func _board() -> void:
	m.get_node("Alvo").take_damage(&"time_bomb")
	m.player.global_position = ext.global_position
	await wait_physics_frames(6)


func test_touch_boards_at_once():
	await _board()
	assert_true(ext.boarded)
	assert_false(m.player.visible)
	assert_false(m.player.is_in_group(&"damageable"))
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.SUCCESS])


func test_heli_climbs_and_leaves():
	await _board()
	await wait_seconds(1.5)
	assert_gt(ext._heli.scale.x, 1.2)
	assert_true(ext._shadow.visible)
	await wait_seconds(2.0)
	assert_true(ext.departed_done)
	assert_gt(ext._heli.position.length(), 300.0)


func test_result_waits_for_takeoff():
	await _board()
	assert_eq(m.end_delay(), ExtractionZone.TAKEOFF_S + 0.5)


func test_other_endings_keep_short_delay():
	m.player.apply_explosion(9)
	await wait_physics_frames(2)
	assert_eq(m.end_delay(), MissionController.END_DELAY_S)


func test_no_progress_bar():
	assert_null(m.hud.get(&"_extract_bar"))


func test_dead_player_does_not_board():
	m.player.apply_explosion(9)
	await wait_physics_frames(2)
	m.player.global_position = ext.global_position
	await wait_physics_frames(3)
	assert_false(ext.boarded)


func test_landing_on_helicopter_does_not_board():
	# salto exatamente sobre o helicóptero (o avião entra pelo lado da extração)
	m.player.set_airborne(true)
	m._on_jumped(ext.global_position)
	await wait_seconds(3.5)
	assert_false(ext.boarded, "o paraquedas não pousa dentro do resgate")
	assert_false(m._ended)
	assert_true(m.player.controls_enabled)
