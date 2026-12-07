extends GutTest

var arena


func before_each():
	arena = add_child_autofree(load("res://tests/integration/arena_teste.tscn").instantiate())


func _bus():
	return get_tree().get_first_node_in_group("noise_bus")


func test_crawling_player_behind_enemy_is_unseen():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	var p: Player = arena.get_node("Player")
	p.posture = Vision.Posture.CRAWL
	p.global_position = e.global_position - e.facing * 60
	await wait_physics_frames(10)
	assert_ne(e.state, SoldierEnemy.State.ATTACK)


func test_walking_player_in_front_is_seen():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	var p: Player = arena.get_node("Player")
	p.posture = Vision.Posture.WALK
	p.global_position = e.global_position + e.facing * 80
	await wait_physics_frames(10)
	assert_eq(e.state, SoldierEnemy.State.ATTACK)


func test_wall_blocks_vision():
	var e: SoldierEnemy = arena.get_node("SentinelaAtrasDaParede")
	await wait_physics_frames(10)
	assert_ne(e.state, SoldierEnemy.State.ATTACK)


func test_gunshot_noise_draws_enemy():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	_bus().emit_noise(e.global_position + Vector2(0, 100), 320)
	await wait_physics_frames(2)
	assert_eq(e.state, SoldierEnemy.State.INVESTIGATE)


func test_enemy_blocked_by_wall_gives_up_investigating():
	var e: SoldierEnemy = arena.get_node("SentinelaAtrasDaParede")
	arena.get_node("Player").global_position = Vector2(600, 600)  # fora da vista: só a parede importa
	# o ruído vem do outro lado da parede de rocha: o caminho reto está bloqueado
	_bus().emit_noise(Vector2(104, 60), 320)
	await wait_physics_frames(2)
	assert_eq(e.state, SoldierEnemy.State.INVESTIGATE)
	await wait_seconds(8.0)
	assert_eq(e.state, SoldierEnemy.State.SENTRY)


func test_rifle_does_not_kill_bunker_but_bomb_does():
	var b = arena.get_node("Bunker")
	b.take_damage(&"bullet")
	assert_false(b.destroyed)
	b.take_damage(&"time_bomb")
	assert_true(b.destroyed)


func test_grenade_kills_mg_nest_but_bullet_does_not():
	var n = arena.get_node("Ninho")
	n.take_damage(&"bullet")
	assert_false(n.destroyed)
	n.take_damage(&"grenade")
	assert_true(n.destroyed)


func test_knife_kills_silently():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	var p: Player = arena.get_node("Player")
	watch_signals(_bus())
	p.global_position = e.global_position + Vector2(-10, 0)
	p.facing = Vector2.RIGHT
	p.do_knife()
	assert_eq(e.state, SoldierEnemy.State.DEAD)
	assert_signal_not_emitted(_bus(), "noise")


func test_two_hits_kill_on_veterano():
	var p: Player = arena.get_node("Player")
	p.wounds = WoundState.new(2)
	watch_signals(p)
	p.apply_hit()
	assert_signal_emitted(p, "hit")
	assert_signal_not_emitted(p, "died")
	p.apply_hit()
	assert_signal_emitted(p, "died")


func test_crawling_in_trench_cannot_be_hit():
	var p: Player = arena.get_node("Player")
	p.posture = Vision.Posture.CRAWL
	p.global_position = arena.trench_position()
	await wait_physics_frames(1)
	assert_true(p.in_trench)
	p.apply_hit()
	assert_false(p.wounds.is_wounded())


func test_player_bullet_kills_enemy():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	var p: Player = arena.get_node("Player")
	p.global_position = e.global_position + Vector2(-60, 0)
	p.facing = Vector2.RIGHT
	p.fire_once()
	await wait_physics_frames(20)
	assert_eq(e.state, SoldierEnemy.State.DEAD)
	assert_eq(p.inventory.rifle_ammo, 119)


func test_crawling_cannot_fire():
	var p: Player = arena.get_node("Player")
	p.posture = Vision.Posture.CRAWL
	assert_false(p.fire_once())


func test_explosion_kills_nearby_enemy():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	Explosion.spawn(arena, e.global_position + Vector2(10, 0), 32.0, &"grenade")
	await wait_physics_frames(2)
	assert_eq(e.state, SoldierEnemy.State.DEAD)


func test_bullet_stops_at_rock_wall():
	var e: SoldierEnemy = arena.get_node("SentinelaAtrasDaParede")
	var p: Player = arena.get_node("Player")
	p.global_position = Vector2(104, 110)
	p.facing = Vector2.DOWN
	p.fire_once()
	await wait_physics_frames(40)
	assert_ne(e.state, SoldierEnemy.State.DEAD, "a parede de rocha segura a bala")


func test_rocket_hits_bunker_and_destroys_it():
	var b = arena.get_node("Bunker")
	var p: Player = arena.get_node("Player")
	p.wounds = WoundState.new(99)
	p.inventory.rockets = 1
	p.selected_item = &"rockets"
	p.global_position = b.global_position + Vector2(-100, 0)
	p.facing = Vector2.RIGHT
	p.use_selected()
	await wait_physics_frames(40)
	assert_true(b.destroyed)
