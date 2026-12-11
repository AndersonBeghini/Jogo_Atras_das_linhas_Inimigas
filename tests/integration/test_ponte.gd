extends GutTest
## Ponte explodível (Floresta 1) e rotas que invertem quando ficam bloqueadas.

const Fase := preload("res://tests/integration/missao_objetivos.gd")
## Rio vertical de 6 tiles (x 320–416 px) e a ponte atravessando nas linhas 18–19 (y 288–320).
const RIO := Rect2i(20, 0, 6, 40)
const PONTE := Rect2i(20, 18, 6, 2)
const MEIO := Vector2(368, 304)

var m: MissionController
var bridge: BridgeTarget


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(extra: Callable = Callable()) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.DESTROY
	var out := []
	m.build = func(lvl: MissionController) -> void:
		lvl.paint_rect(RIO, Terreno.RIO)
		out.append(lvl.add_bridge(PONTE))
		if extra.is_valid():
			extra.call(lvl)
	m.skip_parachute = true
	add_child_autofree(m)
	bridge = out[0]
	await wait_physics_frames(2)


func _in_river(n: Node2D) -> bool:
	return Terreno.is_river(Terreno.atlas_at(m.terrain(), n.global_position))


func test_ponte_pintada_e_atravessavel():
	await _make()
	assert_eq(m.terrain().get_cell_atlas_coords(Vector2i(22, 18)), Terreno.PONTE)
	assert_false(bridge.is_destroyed)
	assert_true(bridge.is_in_group("objective"))


func test_explosivo_derruba_ponte():
	await _make()
	bridge.take_damage(&"time_bomb")
	assert_true(bridge.is_destroyed)
	for c in [Vector2i(20, 18), Vector2i(23, 19), Vector2i(25, 18)]:
		assert_eq(m.terrain().get_cell_atlas_coords(c), Terreno.RIO)
	assert_true(m.objective_done)


func test_granada_nao_derruba():
	await _make()
	bridge.take_damage(&"grenade")
	bridge.take_damage(&"rocket")
	bridge.take_damage(&"bullet")
	assert_false(bridge.is_destroyed)
	assert_eq(m.terrain().get_cell_atlas_coords(Vector2i(22, 18)), Terreno.PONTE)


func test_explosao_real():
	await _make()
	TimeBomb.plant(m, Vector2(330, 304))
	m.player.global_position = Vector2(80, 560)
	await wait_seconds(TimeBomb.FUSE_S + 1.0)
	assert_true(bridge.is_destroyed)


func test_soldado_na_ponte_nada():
	await _make()
	m.player.global_position = MEIO
	await wait_physics_frames(2)
	assert_false(m.player.swimming)
	bridge.take_damage(&"time_bomb")
	await wait_physics_frames(2)
	assert_true(m.player.swimming)


func test_guarda_na_ponte_vai_para_margem():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(MEIO, Vector2.UP)))
	var e: SoldierEnemy = out[0]
	bridge.take_damage(&"time_bomb")
	await wait_physics_frames(2)
	assert_false(_in_river(e))


func _keeps_moving(n: Node2D, seconds: float) -> void:
	var still := 0.0
	var last := n.global_position
	var t := 0.0
	while t < seconds:
		await wait_physics_frames(6)
		t += 0.1
		assert_false(_in_river(n), "dentro do rio")
		if n.global_position.distance_to(last) < 0.5:
			still += 0.1
		else:
			still = 0.0
		assert_lt(still, 1.05, "parado mais de 1 s")
		if still >= 1.05 or _in_river(n):
			return
		last = n.global_position


func test_jipe_inverte():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_jeep(PackedVector2Array([Vector2(200, 304), Vector2(540, 304)]))))
	var j: Jeep = out[0]
	m.player.global_position = Vector2(80, 600)
	bridge.take_damage(&"time_bomb")
	await _keeps_moving(j, 4.0)


func test_patrulha_inverte():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(Vector2(200, 304), Vector2.RIGHT, "patrol",
			PackedVector2Array([Vector2(200, 304), Vector2(540, 304)]))))
	var e: SoldierEnemy = out[0]
	m.player.global_position = Vector2(80, 600)
	bridge.take_damage(&"time_bomb")
	await _keeps_moving(e, 6.0)


func test_bomba_ao_lado_mata_guarda_na_ponte():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(MEIO, Vector2.UP)))
	var e: SoldierEnemy = out[0]
	m.player.global_position = Vector2(80, 600)
	TimeBomb.plant(m, MEIO + Vector2(10, 0))
	await wait_seconds(TimeBomb.FUSE_S + 0.5)
	assert_true(bridge.is_destroyed)
	assert_eq(e.state, SoldierEnemy.State.DEAD, "a bomba ao lado mata antes de ele ir para a margem")


func test_jipe_no_meio_da_ponte_vai_para_margem():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_jeep(PackedVector2Array([MEIO, Vector2(540, 304)]))))
	var j: Jeep = out[0]
	m.player.global_position = Vector2(80, 600)
	bridge.take_damage(&"time_bomb")
	await wait_physics_frames(3)
	assert_false(_in_river(j), "jipe fora da água")
	await _keeps_moving(j, 2.0)


func test_civil_no_meio_da_ponte_vai_para_margem():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_civilian(MEIO, PackedVector2Array())))
	var c: Civilian = out[0]
	m.player.global_position = Vector2(80, 600)
	bridge.take_damage(&"time_bomb")
	await wait_physics_frames(3)
	assert_false(_in_river(c), "civil fora da água")
