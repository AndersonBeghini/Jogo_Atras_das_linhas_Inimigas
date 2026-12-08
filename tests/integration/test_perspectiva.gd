extends GutTest
## Perspectiva 3/4: ordenação por profundidade, silhueta translúcida, relevo e objetos.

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
	m.pause_menu.resume()  # skip_parachute abre a pausa no início


func after_each():
	get_tree().paused = false


func test_world_is_y_sorted():
	m.add_enemy(Vector2(200, 200), Vector2.DOWN)
	assert_true(m.y_sort_enabled)
	assert_true(m.get_node("Inimigos").y_sort_enabled)


func test_player_has_silhouette_on_top():
	var s: Silhueta = m.player.silhueta
	assert_not_null(s)
	assert_eq(s.z_index, Silhueta.Z)
	assert_false(s.z_as_relative)
	assert_almost_eq(s.self_modulate.a, Silhueta.ALPHA, 0.01)


func test_silhouette_follows_animation():
	m.player.facing = Vector2.UP
	await wait_physics_frames(3)
	await wait_process_frames(1)  # a silhueta copia no _process, antes do desenho
	assert_eq(m.player.silhueta.animation, m.player._anim.animation)
	assert_eq(m.player.silhueta.flip_h, m.player._anim.flip_h)
	assert_eq(m.player.silhueta.offset, m.player._anim.offset)


func test_enemy_has_silhouette_hidden_when_dead():
	var e := m.add_enemy(Vector2(200, 200), Vector2.DOWN)
	assert_true(e.silhueta.visible)
	e.take_damage(&"bullet")
	await wait_physics_frames(2)
	assert_false(e.silhueta.visible)


func test_bush_sorts_with_actors():
	var b: Bush = m.add_bush(Vector2(400, 400))
	assert_eq(b.z_index, 0)
