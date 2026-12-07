extends GutTest


func before_each():
	Game.current = Career.new()
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []
	Game.drop_point = Vector2.INF


func after_each():
	get_tree().paused = false


func _load(id: String) -> MissionController:
	var def := MissionCatalog.get_def(id)
	var lvl: MissionController = load(def.scene_path).instantiate()
	lvl.skip_parachute = true
	add_child_autofree(lvl)
	return lvl


func _count(lvl: Node, cls) -> int:
	return lvl.find_children("*", "", true, false).filter(func(n): return is_instance_of(n, cls)).size()


func test_levels_have_required_nodes():
	for id in ["treino", "deserto_1"]:
		var lvl := _load(id)
		assert_true(lvl is MissionController, id)
		for n in ["Terreno", "Insercao", "Extracao"]:
			assert_true(lvl.has_node(n), id + "/" + n)
		if lvl.def.objective_type == MissionDef.Objective.DESTROY:
			assert_gt(_count(lvl, ObjectiveTarget), 0, id)


func test_desert_1_enemy_counts():
	var lvl := _load("deserto_1")
	assert_eq(_count(lvl, SoldierEnemy), 11)
	assert_eq(lvl.find_children("*", "", true, false).filter(
		func(n): return n is SoldierEnemy and n.mode == "tower").size(), 2)
	assert_eq(lvl.find_children("*", "", true, false).filter(
		func(n): return n is SoldierEnemy and n.mode == "patrol").size(), 3)
	assert_eq(_count(lvl, MgNest), 2)
	assert_eq(_count(lvl, Bunker), 1)
	assert_eq(_count(lvl, Mine), 8)
	assert_gt(_count(lvl, BarbedWire), 0)


func test_desert_1_size_and_layout():
	var lvl := _load("deserto_1")
	var r: Rect2i = lvl.terrain().get_used_rect()
	assert_eq(r.size, Vector2i(160, 100))
	var ins: Vector2 = lvl.get_node("Insercao").position
	var ext: Vector2 = lvl.get_node("Extracao").position
	assert_gt(ins.y, 1200.0, "inserção no sul")
	assert_lt(ext.y, 200.0, "extração no norte")
	var trench := 0
	for c in lvl.terrain().get_used_cells():
		if lvl.terrain().get_cell_atlas_coords(c) == Terreno.TRINCHEIRA:
			trench += 1
	assert_gt(trench, 60, "rota de trincheiras a oeste")


func test_desert_1_spawn_points_are_not_inside_walls():
	var lvl := _load("deserto_1")
	var t: TileMapLayer = lvl.terrain()
	var pts: Array = [lvl.get_node("Insercao").position, lvl.get_node("Extracao").position]
	for e in lvl.find_children("*", "", true, false):
		if e is SoldierEnemy:
			pts.append(e.position)
			for p in e.patrol_points:
				pts.append(p)
	for p in pts:
		assert_false(t.get_cell_atlas_coords(t.local_to_map(p)) in Terreno.SOLIDOS, "ponto %s em tile sólido" % p)


func test_training_has_no_time_limit_and_harmless_guard():
	var lvl := _load("treino")
	assert_false(lvl.clock.has_limit())
	var guards = lvl.find_children("*", "", true, false).filter(func(n): return n is SoldierEnemy)
	assert_gt(guards.size(), 0)
	for gd in guards:
		assert_true(gd.training)
