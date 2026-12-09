extends GutTest

const Fase := preload("res://tests/integration/missao_objetivos.gd")


func before_each():
	Game.current = Career.new()
	Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12)
	Game.pod_plan = []


func after_each():
	get_tree().paused = false


func _make(objective: int, build: Callable) -> MissionController:
	var m: MissionController = Fase.new()
	m.objective = objective
	m.build = build
	m.skip_parachute = true
	add_child_autofree(m)
	return m


## Monta três tanques (os dois primeiros a 20 px um do outro); preenche `out`.
func _tanks(out: Array) -> Callable:
	return func(m: MissionController) -> void:
		out.append(m.add_objective("T1", Vector2(300, 300), &"tanque"))
		out.append(m.add_objective("T2", Vector2(320, 300), &"tanque"))
		out.append(m.add_objective("T3", Vector2(600, 300), &"tanque"))


func test_three_tanks_all_required():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	t[0].take_damage(&"time_bomb")
	t[2].take_damage(&"time_bomb")
	assert_false(m.objective_done)
	assert_eq(m.objectives_left(), 1)
	assert_eq(m.hud._message.text, Textos.MSG_TARGETS_LEFT % [2, 3])
	t[1].take_damage(&"time_bomb")
	assert_true(m.objective_done)
	assert_eq(m.objectives_left(), 0)


func test_one_blast_two_tanks():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	Explosion.spawn(m, Vector2(310, 300), 48.0, &"time_bomb")
	assert_true(t[0].is_destroyed)
	assert_true(t[1].is_destroyed)
	assert_eq(m.objectives_left(), 1)
	assert_eq(m.hud._message.text, Textos.MSG_TARGETS_LEFT % [2, 3])


func test_tank_ignores_bullet():
	var t := []
	var m := _make(MissionDef.Objective.DESTROY, _tanks(t))
	t[0].take_damage(&"bullet")
	assert_false(t[0].is_destroyed)
	assert_eq(t[0].art, &"tanque")
