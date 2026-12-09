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


func test_relief_layer_mirrors_solid_cells():
	m.paint_rect(Rect2i(4, 4, 3, 2), Terreno.CONCRETO)
	m.paint([Vector2i(10, 10)], Terreno.ROCHA)
	m._build_relief()
	var t := m.terrain()
	var r: TileMapLayer = m.get_node("Relevo")
	assert_true(r.y_sort_enabled)
	for c in t.get_used_cells():
		var at := t.get_cell_atlas_coords(c)
		assert_eq(r.get_cell_source_id(c) != -1, at in Terreno.RELEVO, str(c))
	assert_eq(r.get_cell_atlas_coords(Vector2i(5, 4)), Terreno.relief_atlas(Terreno.CONCRETO, Terreno.relief_mask(false, true, true, true)))
	assert_eq(r.get_cell_atlas_coords(Vector2i(10, 10)), Terreno.relief_atlas(Terreno.ROCHA, 0))


func test_relief_tiles_have_no_physics():
	var ts: TileSet = load("res://assets/tiles/relevo_tileset.tres")
	assert_eq(ts.get_physics_layers_count(), 0)


func test_no_mine_hidden_by_relief_in_real_levels():
	for path in ["res://levels/treino.tscn", "res://levels/deserto_1.tscn"]:
		var lvl: MissionController = load(path).instantiate()
		lvl.skip_parachute = true
		add_child_autofree(lvl)
		var t := lvl.terrain()
		var mines := lvl.find_children("*", "Mine", true, false)
		for c in t.get_used_cells():
			var at := t.get_cell_atlas_coords(c)
			if not (at in Terreno.RELEVO):
				continue
			var h: int = Terreno.ALTURA[at]
			var art := Rect2(Vector2(c) * 16.0 - Vector2(0, h), Vector2(16, 16 + h))
			for mine in mines:
				var p: Vector2 = mine.position
				assert_false(art.has_point(p) and p.y < c.y * 16.0, "%s: mina %s atrás do relevo %s" % [path, p, c])
		get_tree().paused = false
