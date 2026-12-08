extends GutTest
## Mapa em F2: tecla própria, pausa o jogo, F2 ou Esc fecha (retorno do Marco 1).

var m: MissionController


func _press(action: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	return ev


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


func test_f2_is_the_map_key():
	var codes := InputMap.action_get_events(&"map").filter(func(e): return e is InputEventKey).map(func(e): return e.physical_keycode)
	assert_true(codes.has(KEY_F2), "F2 abre o mapa")
	assert_false(codes.has(KEY_TAB), "Tab não é mais o mapa")


func test_map_key_opens_map_and_pauses():
	m._unhandled_input(_press(&"map"))
	assert_true(m.map_overlay.visible, "mapa aberto")
	assert_false(m.pause_menu.visible, "menu de pausa fechado")
	assert_true(get_tree().paused, "jogo pausado")


func test_map_key_closes_map():
	m.map_overlay.open()
	m.map_overlay._unhandled_input(_press(&"map"))
	assert_false(m.map_overlay.visible)
	assert_false(get_tree().paused)


func test_esc_closes_map_without_opening_pause():
	m.map_overlay.open()
	m.map_overlay._unhandled_input(_press(&"pause"))
	assert_false(m.map_overlay.visible)
	assert_false(m.pause_menu.visible)
	assert_false(get_tree().paused)


func test_pause_key_opens_pause_not_map():
	m._unhandled_input(_press(&"pause"))
	assert_true(m.pause_menu.visible)
	assert_false(m.map_overlay.visible)


func test_pause_menu_ignores_map_key():
	m.pause_menu.open()
	m.pause_menu._unhandled_input(_press(&"map"))
	assert_true(m.pause_menu.visible, "F2 não fecha a pausa")


func test_focus_loss_with_map_open_shows_pause_only():
	m.map_overlay.open()
	m._pause_now()
	assert_false(m.map_overlay.visible)
	assert_true(m.pause_menu.visible)
	assert_true(get_tree().paused)
