extends GutTest

const CFG := "user://test_opcoes.cfg"

func after_each():
	if FileAccess.file_exists(CFG):
		DirAccess.remove_absolute(CFG)

func _new_settings():
	var s = load("res://src/autoload/settings.gd").new()
	s.config_path = CFG
	autofree(s)
	return s

func test_defaults_and_persist():
	var s = _new_settings()
	assert_eq(s.scheme, s.Scheme.CLASSIC)
	s.scheme = s.Scheme.MODERN
	s.music_volume = 0.3
	s.save()
	var s2 = _new_settings()
	s2.load_settings()
	assert_eq(s2.scheme, s2.Scheme.MODERN)
	assert_almost_eq(s2.music_volume, 0.3, 0.001)

func test_invalid_file_gives_defaults():
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	f.store_string("isto não é um cfg [[[")
	f.close()
	var s = _new_settings()
	s.load_settings()
	assert_eq(s.scheme, s.Scheme.CLASSIC)

func test_rebind_shows_new_key_and_keeps_others():
	var s = _new_settings()
	var j := InputEventKey.new()
	j.physical_keycode = KEY_J
	s.rebind(&"move_left", j)
	assert_eq(s.key_label(&"move_left"), "J")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_K
	s.rebind(&"move_left", k)
	assert_eq(s.key_label(&"move_left"), "K")
	var codes := InputMap.action_get_events(&"move_left").filter(func(e): return e is InputEventKey).map(func(e): return e.physical_keycode)
	assert_true(codes.has(KEY_A), "WASD continua")
	assert_false(codes.has(KEY_J), "troca anterior foi substituída")
	InputMap.load_from_project_settings()


func test_actions_exist():
	for a in ["move_left", "move_right", "move_up", "move_down", "fire", "posture_cycle",
			"use_item", "item_next", "item_prev", "knife", "pause", "map"]:
		assert_true(InputMap.has_action(a), a)
