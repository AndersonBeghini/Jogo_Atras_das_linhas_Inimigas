extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")

var m: MissionController
var jeep: Jeep


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(route: PackedVector2Array, player_pos: Vector2) -> void:
	m = Fase.new()
	m.objective = MissionDef.Objective.NONE
	var out := []
	m.build = func(lvl: MissionController) -> void:
		out.append(lvl.add_jeep(route))
	m.skip_parachute = true
	add_child_autofree(m)
	jeep = out[0]
	m.player.global_position = player_pos
	watch_signals(jeep)


func _enemy_bullets() -> int:
	return m.find_children("*", "", true, false).filter(func(n): return n is Bullet and not n.from_player).size()


func test_jeep_follows_route():
	_make(PackedVector2Array([Vector2(100, 100), Vector2(400, 100), Vector2(400, 200)]), Vector2(80, 560))
	# 300 px até o 2º ponto a 110 px/s ≈ 2,7 s: depois disso vai para o 3º
	await wait_seconds(3.2)
	assert_eq(jeep._i, 2)
	assert_almost_eq(jeep.global_position.x, 400.0, 2.0)
	assert_false(jeep.destroyed)


func test_jeep_ignores_bullets():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(300, 302)]), Vector2(80, 560))
	for i in 10:
		Bullet.spawn(m, jeep.global_position + Vector2(-40, 0), Vector2.RIGHT, true, 100.0)
	await wait_physics_frames(10)
	assert_false(jeep.destroyed)


func test_jeep_destroyed_by_rocket():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(300, 302)]), Vector2(80, 560))
	jeep.take_damage(&"rocket")
	assert_true(jeep.destroyed)


func test_jeep_destroyed_by_grenade():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(300, 302)]), Vector2(80, 560))
	Explosion.spawn(m, jeep.global_position + Vector2(10, 0), 32.0, &"grenade")
	assert_true(jeep.destroyed)


func test_jeep_spots_and_shoots():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(700, 300)]), Vector2(450, 300))
	await wait_seconds(2.0)
	assert_signal_emitted(jeep, "alarm_raised")
	assert_eq(jeep.velocity, Vector2.ZERO)
	assert_gt(_enemy_bullets() + m.player.wounds.total_hits_taken, 0)


func test_jeep_runs_over_player():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(700, 300)]), Vector2(80, 560))
	await wait_seconds(0.5)
	# o jogador entra pelo lado de trás do jipe em movimento (fora do campo de visão)
	m.player.global_position = jeep.global_position + Vector2(-9, 0)
	await wait_physics_frames(3)
	assert_gte(m.player.wounds.total_hits_taken, 1)


func test_destroyed_jeep_inert():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(700, 300)]), Vector2(80, 560))
	jeep.take_damage(&"rocket")
	var pos: Vector2 = jeep.global_position
	m.player.global_position = pos + Vector2(100, 0)
	await wait_seconds(1.5)
	m.player.global_position = pos
	await wait_seconds(1.5)
	assert_eq(_enemy_bullets(), 0)
	assert_eq(m.player.wounds.total_hits_taken, 0)
	assert_signal_not_emitted(jeep, "alarm_raised")
	assert_almost_eq(jeep.global_position.x, pos.x, 0.5)
	jeep.take_damage(&"rocket")
	assert_signal_emit_count(jeep, "destroyed_signal", 1)


func test_wreck_blocks_player_not_other_jeep():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(302, 300)]), Vector2(80, 560))
	var other: Jeep = m.add_jeep(PackedVector2Array([Vector2(200, 300), Vector2(420, 300)]))
	jeep.take_damage(&"rocket")
	await wait_physics_frames(2)
	# o jogador anda contra a carcaça e não passa
	m.player.global_position = Vector2(300, 260)
	m.player.velocity = Vector2(0, 60)
	for i in 40:
		m.player.move_and_slide()
		await wait_physics_frames(1)
	assert_lt(m.player.global_position.y, 300.0)
	# o outro jipe passa por ela (jogador longe, para o jipe não parar e atirar)
	m.player.global_position = Vector2(80, 560)
	await wait_seconds(4.5)  # 2 s parado depois de perder o jogador de vista, depois roda
	assert_gt(other.global_position.x, 330.0)


## O jipe tem escala de veículo perto do soldado (16×24): quadros de 48×48.
func test_jipe_em_escala():
	_make(PackedVector2Array([Vector2(300, 300), Vector2(300, 302)]), Vector2(80, 560))
	assert_eq((load("res://assets/sprites/objetos/jipe.png") as Texture2D).get_size(), Vector2(240, 96))
	var spr: Sprite2D = jeep.find_children("*", "Sprite2D", false, false)[0]
	assert_eq((spr.texture as AtlasTexture).region.size, Vector2(48, 48))
	assert_gte(jeep.hit_extent, 15.0)
