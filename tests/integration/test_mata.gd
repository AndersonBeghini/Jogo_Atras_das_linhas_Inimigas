extends GutTest
## Mata fechada (Floresta 2): copa que esconde dos dois lados, troncos e a camada de copas.

const Fase := preload("res://tests/integration/missao_objetivos.gd")
const GUARDA := Vector2(300, 300)

var m: MissionController


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(extra: Callable = Callable()) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.build = extra
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)


func _guard() -> SoldierEnemy:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is SoldierEnemy:
			return e
	return null


func _base(e: SoldierEnemy) -> float:
	return Difficulty.vision_range(SoldierEnemy.BASE_VISION, e.level, e.vision_mult)


## Põe o soldado a `d` px à direita do guarda e diz se o guarda o vê.
func _sees_at(e: SoldierEnemy, d: float) -> bool:
	m.player.global_position = GUARDA + Vector2(d, 0)
	await wait_physics_frames(2)
	return e._can_see(m.player)


func test_guarda_ve_metade_na_mata():
	await _make(func(lvl: MissionController) -> void:
		lvl.add_enemy(GUARDA, Vector2.RIGHT))
	var e := _guard()
	var vr := _base(e)
	assert_true(await _sees_at(e, vr * 0.7), "fora da mata vê")
	# põe a mata sob o soldado nessa distância
	m.paint_rect(Rect2i(int((GUARDA.x + vr * 0.7) / 16) - 1, 17, 3, 3), Terreno.MATA)
	assert_false(await _sees_at(e, vr * 0.7), "na mata, a 0,7 da visão não vê")
	m.paint_rect(Rect2i(int((GUARDA.x + vr * 0.4) / 16) - 1, 17, 3, 3), Terreno.MATA)
	assert_true(await _sees_at(e, vr * 0.4), "na mata, a 0,4 da visão vê")
	assert_true(m.player.in_canopy)


func test_guarda_dentro_da_mata_ve_menos():
	await _make(func(lvl: MissionController) -> void:
		lvl.add_enemy(GUARDA, Vector2.RIGHT)
		lvl.paint_rect(Rect2i(17, 17, 3, 3), Terreno.MATA))
	var e := _guard()
	var vr := _base(e)
	assert_almost_eq(e.vision_range(), vr * Vision.OBSERVER_CANOPY_MULT, 0.01)
	assert_false(await _sees_at(e, vr * 0.8))
	assert_true(await _sees_at(e, vr * 0.6))


func test_tronco_bloqueia_visao_e_tiro():
	await _make(func(lvl: MissionController) -> void:
		lvl.add_enemy(GUARDA, Vector2.RIGHT)
		lvl.add_trunk(GUARDA + Vector2(40, 0)))
	var e := _guard()
	assert_false(await _sees_at(e, 80.0), "o tronco tapa a visão")
	m.player.facing = Vector2.LEFT
	for i in 10:
		m.player.fire_once()
		await wait_physics_frames(6)
	assert_ne(e.state, SoldierEnemy.State.DEAD, "o tronco segura as balas")


func test_tronco_nao_e_arbusto():
	await _make(func(lvl: MissionController) -> void:
		lvl.add_trunk(Vector2(500, 300)))
	m.player.global_position = Vector2(508, 300)
	await wait_physics_frames(2)
	assert_false(m.player.in_bush)


func test_copa_com_buraco():
	await _make(func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(30, 10, 20, 20), Terreno.MATA))
	var c := m.get_node_or_null(^"Copa") as CanopyLayer
	assert_not_null(c)
	await wait_physics_frames(2)
	assert_true(c.hole_enabled)
	m.player.set_airborne(true)
	await wait_physics_frames(2)
	assert_false(c.hole_enabled)


func test_sem_mata_sem_copa():
	await _make()
	assert_null(m.get_node_or_null(^"Copa"))


func test_forest_desvia():
	var keep := [Vector2(560, 300), Vector2(80, 560)]
	await _make(func(lvl: MissionController) -> void:
		lvl.add_enemy(Vector2(560, 300), Vector2.RIGHT, "patrol",
			PackedVector2Array([Vector2(560, 300), Vector2(560, 500)]))
		lvl.get_node("Insercao").position = Vector2(700, 400)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		lvl.forest(Rect2i(30, 10, 25, 25), rng, 0.2))
	keep.append(Vector2(700, 400))
	var trunks: Array = m.find_children("Tronco*", "StaticBody2D", false, false)
	assert_gt(trunks.size(), 5)
	for t in trunks:
		for k in keep:
			assert_gte(t.position.distance_to(k), 40.0)
		var on_route := Geometry2D.get_closest_point_to_segment(t.position, Vector2(560, 300), Vector2(560, 500))
		assert_gte(t.position.distance_to(on_route), 24.0)
	assert_true(Terreno.is_canopy(m.terrain().get_cell_atlas_coords(Vector2i(40, 20))))


func test_forest_preserva_rio_e_estrada():
	await _make(func(lvl: MissionController) -> void:
		lvl.paint_rect(Rect2i(36, 10, 3, 25), Terreno.RIO)
		lvl.paint_rect(Rect2i(30, 20, 25, 2), Terreno.TERRA)
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		lvl.forest(Rect2i(30, 10, 25, 25), rng, 0.2))
	var t := m.terrain()
	assert_eq(t.get_cell_atlas_coords(Vector2i(37, 12)), Terreno.RIO)
	assert_eq(t.get_cell_atlas_coords(Vector2i(45, 20)), Terreno.TERRA)
	assert_true(Terreno.is_canopy(t.get_cell_atlas_coords(Vector2i(45, 30))))
	for tr in m.find_children("Tronco*", "StaticBody2D", false, false):
		assert_true(Terreno.is_canopy(Terreno.atlas_at(t, tr.position)), "tronco fora da mata em %s" % tr.position)
