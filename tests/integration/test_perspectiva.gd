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


func test_grass_fringe_next_to_grass():
	m.paint([Vector2i(5, 5)], Terreno.GRAMA)
	m._build_relief()
	var b: TileMapLayer = m.get_node("Bordas")
	assert_eq(b.z_index, -9)
	assert_ne(b.get_cell_source_id(Vector2i(5, 6)), -1)
	assert_eq(b.get_cell_atlas_coords(Vector2i(5, 6)), Vector2i(Terreno.relief_mask(true, false, false, false), 0))
	assert_eq(b.get_cell_source_id(Vector2i(5, 5)), -1)
	assert_eq(b.get_cell_source_id(Vector2i(8, 8)), -1)


func test_trench_edges_follow_neighbors():
	m.paint([Vector2i(8, 8), Vector2i(9, 8)], Terreno.TRINCHEIRA)
	m._build_relief()
	var b: TileMapLayer = m.get_node("Bordas")
	assert_eq(b.get_cell_atlas_coords(Vector2i(8, 8)), Vector2i(Terreno.relief_mask(false, false, false, true), 1))
	assert_eq(b.get_cell_atlas_coords(Vector2i(9, 8)), Vector2i(Terreno.relief_mask(false, false, true, false), 1))


func test_build_relief_twice_keeps_one_layer_each():
	m._build_relief()
	m._build_relief()
	assert_eq(m.find_children("Relevo", "TileMapLayer", false, false).size(), 1)
	assert_eq(m.find_children("Bordas", "TileMapLayer", false, false).size(), 1)


func test_tower_guard_in_front_of_tower():
	var e := m.add_tower(Vector2(300, 300), Vector2.DOWN)
	var torres := m.get_children().filter(func(n): return n is Sprite2D and n.position.distance_to(Vector2(300, 300)) <= 1.0)
	assert_eq(torres.size(), 1)
	var torre: Sprite2D = torres[0]
	assert_lt(torre.position.y, e.global_position.y)
	assert_eq(torre.z_index, 0)
	assert_eq(e.z_index, 0)
	assert_eq(e._anim.position.y, -SoldierEnemy.TOWER_LIFT)


func test_flying_things_stay_on_top():
	var ext: ExtractionZone = m.get_node("Extracao")
	assert_gt(ext._heli.z_index, Silhueta.Z)
	var pod := m.spawn_pod(0, Vector2(200, 200), true)
	assert_gt(pod._chute.z_index, Silhueta.Z)


func test_small_objects_stand_on_their_base():
	var b: Bush = m.add_bush(Vector2(400, 400))
	assert_true(b.centered)
	assert_eq(b.offset.y, -b.texture.get_size().y / 2.0)
	var pod := m.spawn_pod(0, Vector2(220, 220), false)
	assert_eq(pod._sprite.offset.y, -pod._sprite.texture.get_size().y / 2.0)
	var alvo := m.add_training_target(Vector2(260, 260))
	assert_eq(alvo._sprite.offset.y, -alvo._sprite.texture.get_size().y / 2.0)


func test_sign_post_sorts_with_actors_but_text_on_top():
	var n := m.add_sign(Vector2(300, 100), "Teste")
	assert_eq(n.z_index, 0)
	var box: PanelContainer = n.find_children("*", "PanelContainer", false, false)[0]
	assert_gt(box.z_index, Silhueta.Z)


func test_turret_collision_unchanged_and_sprite_upright():
	var b := m.add_bunker(Vector2(300, 200), Vector2.RIGHT)
	var shape: CollisionShape2D = b.find_children("*", "CollisionShape2D", false, false)[0]
	assert_almost_eq(shape.rotation, Vector2.RIGHT.angle() - PI / 2.0, 0.001)
	assert_eq(b._sprite.rotation, 0.0)
	assert_false(b._sprite.flip_h)
	var n := m.add_nest(Vector2(300, 260), Vector2.LEFT)
	assert_eq(n._sprite.rotation, 0.0)
	assert_true(n._sprite.flip_h)


func test_destroyed_turret_keeps_direction():
	var b := m.add_bunker(Vector2(300, 200), Vector2.UP)
	var before: Rect2 = (b._sprite.texture as AtlasTexture).region
	b.take_damage(&"rocket")
	var after: Rect2 = (b._sprite.texture as AtlasTexture).region
	assert_eq(after.position.y, before.position.y)
	assert_eq(after.position.x, before.position.x + before.size.x)


func test_bullet_drawn_at_gun_height_but_hits_on_ground():
	var b := Bullet.spawn(m, Vector2(100, 100), Vector2.RIGHT, true, 200.0)
	var s: Sprite2D = b.find_children("*", "Sprite2D", false, false)[0]
	assert_eq(s.position.y, -Bullet.VISUAL_LIFT)
	assert_eq(b.global_position, Vector2(100, 100))


func test_rocket_drawn_at_gun_height():
	var r := Rocket.fire(m, Vector2(100, 140), Vector2.RIGHT)
	var s: Sprite2D = r.find_children("*", "Sprite2D", false, false)[0]
	assert_eq(s.position.y, -Bullet.VISUAL_LIFT)


func test_explosion_effects_lifted_damage_on_ground():
	var e := Explosion.spawn(m, Vector2(300, 300), 24.0, &"grenade")
	await wait_process_frames(1)
	for p in e.find_children("*", "CPUParticles2D", false, false):
		assert_eq(p.position, Explosion.EFFECT_LIFT)
	assert_eq(e.global_position, Vector2(300, 300))


func test_mine_drawn_above_standing_things():
	var mine := m.add_mine(Vector2(200, 300))
	assert_false(mine._sprite.z_as_relative)
	assert_false(mine._marker.z_as_relative)
	assert_eq(mine._sprite.z_index, Mine.Z)
	assert_eq(mine._marker.z_index, Mine.Z)
	assert_gt(Mine.Z, 0, "acima do conjunto ordenado (z 0): nada em pé cobre a mina")
	assert_lt(Mine.Z, Silhueta.Z, "a silhueta do soldado fica por cima da mina")


func test_dead_player_has_no_silhouette():
	m.player.apply_explosion(5)
	await wait_physics_frames(2)
	assert_true(m.player.is_dead())
	assert_false(m.player.silhueta.visible)


func test_trench_has_dug_earth_around_it():
	m.paint([Vector2i(8, 8), Vector2i(9, 8)], Terreno.TRINCHEIRA)
	m.paint([Vector2i(7, 6)], Terreno.GRAMA)  # grama logo acima de (7,7)
	m._build_relief()
	var b: TileMapLayer = m.get_node("Bordas")
	# ao norte da vala: aterro com sacos (bit sul = vala)
	assert_eq(b.get_cell_atlas_coords(Vector2i(8, 7)), Vector2i(Terreno.relief_mask(false, true, false, false), 2))
	# a oeste: aterro do lado
	assert_eq(b.get_cell_atlas_coords(Vector2i(7, 8)), Vector2i(Terreno.relief_mask(false, false, false, true), 2))
	# diagonal da vala não ganha aterro; a franja de grama continua valendo ali
	assert_eq(b.get_cell_atlas_coords(Vector2i(7, 7)), Vector2i(Terreno.relief_mask(true, false, false, false), 0))
