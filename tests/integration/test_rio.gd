extends GutTest
## Rio fundo (Floresta): o soldado e os prisioneiros nadam; inimigos e jipes não entram.

const Fase := preload("res://tests/integration/missao_objetivos.gd")
## Rio vertical de 6 tiles: x de 320 a 416 px, o mapa todo de altura.
const RIO := Rect2i(20, 0, 6, 40)

var m: MissionController


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	for a in [&"move_right", &"move_left", &"move_up", &"move_down"]:
		Input.action_release(a)
	get_tree().paused = false


func _make(extra: Callable = Callable()) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.build = func(lvl: MissionController) -> void:
		lvl.paint_rect(RIO, Terreno.RIO)
		if extra.is_valid():
			extra.call(lvl)
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)


func _in_river(n: Node2D) -> bool:
	return Terreno.is_river(Terreno.atlas_at(m.terrain(), n.global_position))


func test_soldado_entra_e_nada():
	await _make()
	m.player.global_position = Vector2(340, 300)
	await wait_physics_frames(2)
	assert_true(m.player.swimming)
	assert_eq(m.player.posture, Vision.Posture.WALK)
	assert_false(m.player.fire_once(), "nadando não atira")
	var x0: float = m.player.global_position.x
	Input.action_press(&"move_right")
	await wait_seconds(1.0)
	Input.action_release(&"move_right")
	assert_almost_eq(m.player.global_position.x - x0, Player.SWIM_SPEED, 5.0)
	m.player.global_position = Vector2(470, 300)
	await wait_physics_frames(2)
	assert_false(m.player.swimming)


func test_nadando_nao_rasteja():
	await _make()
	m.player.global_position = Vector2(360, 300)
	await wait_physics_frames(2)
	m.player.posture = Vision.Posture.CRAWL
	await wait_physics_frames(2)
	assert_eq(m.player.posture, Vision.Posture.WALK)
	assert_false(m.player.in_bush or m.player.in_trench)


func test_inimigo_nao_entra():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(Vector2(250, 200), Vector2.RIGHT, "patrol",
			PackedVector2Array([Vector2(250, 200), Vector2(500, 200)]))))
	var e: SoldierEnemy = out[0]
	for i in 300:
		await wait_physics_frames(1)
		assert_false(_in_river(e), "guarda dentro do rio")
		if _in_river(e):
			return


func test_jipe_nao_entra():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_jeep(PackedVector2Array([Vector2(250, 300), Vector2(500, 300)]))))
	var j: Jeep = out[0]
	for i in 300:
		await wait_physics_frames(1)
		assert_false(_in_river(j), "jipe dentro do rio")
		if _in_river(j):
			return


func test_prisioneiro_nada_atras():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_cell(Vector2(200, 300), 1)))
	var cell: PrisonCell = out[0]
	m.player.global_position = Vector2(200, 308)
	await wait_physics_frames(3)
	assert_true(cell.is_open)
	var p: Prisoner = cell.prisoners[0]
	m.player.global_position = Vector2(220, 340)
	Input.action_press(&"move_right")
	await wait_seconds(9.0)
	Input.action_release(&"move_right")
	await wait_seconds(5.0)
	assert_gt(p.global_position.x, 420.0, "o prisioneiro atravessou")
	assert_false(p.dead)


func test_bala_atravessa_rio():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_enemy(Vector2(440, 300), Vector2.UP)))
	var e: SoldierEnemy = out[0]
	m.player.global_position = Vector2(300, 300)
	m.player.facing = Vector2.RIGHT
	for i in 20:
		m.player.fire_once()
		await wait_physics_frames(6)
		if e.state == SoldierEnemy.State.DEAD:
			break
	assert_eq(e.state, SoldierEnemy.State.DEAD)


func test_pouso_fora_do_rio():
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	m.build = func(lvl: MissionController) -> void:
		lvl.paint_rect(RIO, Terreno.RIO)
		lvl.get_node("Insercao").position = Vector2(360, 300)
	m.skip_parachute = true
	add_child_autofree(m)
	await wait_physics_frames(2)
	assert_false(_in_river(m.player))
	assert_false(m.player.swimming)


## Nadando só a cabeça aparece: o desenho desce SINK px e o resto fica abaixo da linha d'água.
func test_soldado_afunda_ao_nadar():
	await _make()
	var a: SoldierAnim = m.player._anim
	var y0: float = a.offset.y
	m.player.global_position = Vector2(340, 300)
	await wait_physics_frames(2)
	assert_true(a.submerged)
	assert_eq(a.offset.y, y0 + SoldierAnim.SINK)
	assert_not_null(a.material, "corta o corpo abaixo da água")
	assert_true(a.get_node("Ondas").visible)
	m.player.global_position = Vector2(470, 300)
	await wait_physics_frames(2)
	assert_false(a.submerged)
	assert_eq(a.offset.y, y0)
	assert_null(a.material)
	assert_false(a.get_node("Ondas").visible)


func test_prisioneiro_afunda_ao_nadar():
	var out := []
	await _make(func(lvl: MissionController) -> void:
		out.append(lvl.add_cell(Vector2(200, 300), 1)))
	var p: Prisoner = out[0].prisoners[0]
	p.global_position = Vector2(360, 300)
	await wait_physics_frames(2)
	assert_true(p._anim.submerged)
