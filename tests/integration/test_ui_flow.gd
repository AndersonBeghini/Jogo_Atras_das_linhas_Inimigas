extends GutTest

const P := "user://test_fluxo.json"
var _old_path: String
var _old_careers: Array


func before_each():
	_old_path = Game.save_path
	_old_careers = Game.careers
	Game.save_path = P
	Game.careers = []


func after_each():
	Game.save_path = _old_path
	Game.careers = _old_careers
	Game.current = null
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)


## Clicar no soldado abre a ficha: posto, escada de postos e medalhas; "Jogar" segue para as missões.
func test_careers_card_shows_rank_and_medals():
	var c := Game.create_career("Ficha", Difficulty.Level.RECRUTA)
	c.points = 10385
	c.medals.assign(["fantasma", "cenario_deserto"])
	var scr: Control = load("res://src/ui/careers.tscn").instantiate()
	add_child_autofree(scr)
	await wait_process_frames(2)
	var card: CareerCard = scr.get_node("Ficha")
	assert_false(card.visible, "fechada até escolher alguém")
	scr._pick(c)
	assert_true(card.visible)
	assert_eq(Game.current, c)
	assert_has(_labels(card), "1º Sargento")
	var ranks: Array = card.rank_icons()
	assert_eq(ranks.size(), Progression.RANKS.size())
	assert_eq(ranks.filter(func(r): return r.get_meta(&"earned")).size(), 6, "Recruta até 1º Sargento")
	var medals: Array = card.medal_icons()
	assert_eq(medals.size(), Progression.MEDAL_ORDER.size())
	var earned := medals.filter(func(m): return m.get_meta(&"earned")).map(func(m): return m.get_meta(&"id"))
	assert_eq(earned.size(), 2)
	assert_has(earned, "fantasma")
	assert_has(earned, "cenario_deserto")
	assert_eq(card.progress.value, 10385.0)
	assert_eq(card.progress.max_value, 10500.0)


func test_finish_mission_updates_and_saves():
	var c := Career.new()
	c.name = "Fluxo"
	c.level = Difficulty.Level.VETERANO
	Game.careers.append(c)
	Game.current = c
	Game.mission = MissionCatalog.get_def("deserto_1")
	c.begin_mission("deserto_1")
	Game.finish_mission(MissionOutcome.Result.SUCCESS, {"hits_taken": 0, "alarm_raised": true,
		"time_left_ratio": 0.4, "mission_id": "deserto_1", "theater": "deserto"})
	assert_eq(c.points, 850)
	assert_eq(Game.last_report.rank_after, "Soldado")
	assert_eq(Game.last_report.rank_before, "Recruta")
	assert_eq(Game.last_report.medals, ["sem_ferimentos"] as Array[String])
	assert_eq(CareerStore.load_all(P)[0].points, 850)


func test_repeat_mission_gives_half_points():
	var c := Game.create_career("Repete", Difficulty.Level.VETERANO)
	Game.current = c
	Game.mission = MissionCatalog.get_def("deserto_1")
	var stats := {"hits_taken": 1, "alarm_raised": true, "time_left_ratio": 0.4, "mission_id": "deserto_1", "theater": "deserto"}
	Game.finish_mission(MissionOutcome.Result.SUCCESS, stats)
	Game.finish_mission(MissionOutcome.Result.SUCCESS, stats)
	assert_eq(c.points, 850 + 425)


func test_death_ends_career_in_report():
	var c := Game.create_career("Morto", Difficulty.Level.SOLDADO)
	Game.current = c
	Game.mission = MissionCatalog.get_def("deserto_1")
	Game.finish_mission(MissionOutcome.Result.KIA, {"mission_id": "deserto_1", "theater": "deserto"})
	assert_true(Game.last_report.career_over)
	assert_eq(Game.fallen_careers().size(), 1)
	assert_eq(Game.active_careers().size(), 0)


func test_choose_mission_uses_difficulty_capacity():
	Game.current = Game.create_career("Cap", Difficulty.Level.RECRUTA)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	assert_eq(Game.loadout.used_capacity(), 18)
	assert_eq(Game.pod_plan, [])


func test_screens_build_without_errors():
	Game.current = Game.create_career("Telas", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	Game.last_report = {"result": MissionOutcome.Result.SUCCESS, "points": 850, "medals": ["fantasma"] as Array[String],
		"rank_before": "Recruta", "rank_after": "Soldado", "career_over": false}
	for s in ["title", "careers", "mission_select", "briefing", "result", "options", "credits"]:
		var scene: Control = load("res://src/ui/%s.tscn" % s).instantiate()
		add_child_autofree(scene)
		await wait_process_frames(2)
		assert_not_null(get_viewport().gui_get_focus_owner(), "foco inicial em " + s)
		scene.queue_free()
		await wait_process_frames(1)


## Tela de título ilustrada: fundo pintado, avião cruzando, paraquedistas descendo e o menu.
func test_title_scene():
	var t: Control = load("res://src/ui/title.tscn").instantiate()
	add_child_autofree(t)
	await wait_process_frames(2)
	var bg: TextureRect = t.get_node("Fundo")
	assert_eq(bg.texture.get_size(), Vector2(640, 360))
	var plane: Sprite2D = t.get_node("Aviao")
	var x0 := plane.position.x
	assert_gt(t.get_node("Paraquedistas").get_child_count(), 0)
	await wait_process_frames(10)
	assert_ne(plane.position.x, x0, "o avião anda")
	var labels := _labels(t)
	assert_has(labels, "ATRÁS DAS LINHAS")
	assert_has(labels, "INIMIGAS")
	for b in ["Jogar", "Opções", "Créditos", "Sair"]:
		assert_eq(t.find_children("*", "Button", true, false).filter(func(x): return x.text == b).size(), 1, b)


func test_briefing_sets_pod_order_without_map_marks():
	Game.current = Game.create_career("Pods", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	var b = load("res://src/ui/briefing.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	assert_eq(Game.pod_plan, [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	b._cycle_kit(0)
	assert_eq(Game.pod_plan[0], PodKit.Kit.EXPLOSIVOS)
	assert_false(b.has_method("set_drop_point"))
	assert_false(b.has_method("place_pod"))
	assert_false("drop_point" in Game)


func test_revive_after_death_keeps_career_and_mission():
	var c := Game.create_career("Teimoso", Difficulty.Level.VETERANO)
	Game.current = c
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	c.begin_mission("deserto_1")
	Game.record_result(MissionOutcome.Result.KIA, {"mission_id": "deserto_1", "theater": "deserto"})
	assert_eq(Game.active_careers().size(), 0)
	Game.revive_current()
	assert_eq(Game.active_careers().size(), 1)
	assert_eq(Game.mission.id, "deserto_1", "volta para a mesma missão")
	var saved: Career = CareerStore.load_all(P)[0]
	assert_true(saved.is_active())
	assert_eq(saved.revives, 1)


func test_result_after_death_offers_revive():
	var c := Game.create_career("Caido", Difficulty.Level.VETERANO)
	Game.current = c
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	Game.record_result(MissionOutcome.Result.KIA, {"mission_id": "deserto_1", "theater": "deserto"})
	var scene: Control = load("res://src/ui/result.tscn").instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	var focus := get_viewport().gui_get_focus_owner()
	assert_true(focus is Button and focus.text.begins_with("Reviver"), "primeira opção é reviver")


func _briefing(id: String):
	Game.current = Game.create_career("Carta", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def(id))
	var b = load("res://src/ui/briefing.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	return b


## A mochila desenhada mostra um ícone por item escolhido, dentro do compartimento.
func test_briefing_backpack_shows_items():
	var b = await _briefing("deserto_1")
	var bag: BackpackView = b.get_node("Mochila")
	var total := 0
	for k in Game.loadout.counts:
		total += int(Game.loadout.counts[k])
	assert_eq(bag.placed().size(), total)
	for p in bag.placed():
		assert_true(BackpackView.INTERIOR.encloses(p.rect), "dentro da mochila: %s" % p.rect)
	b._change(&"rockets", 1)
	assert_eq(bag.placed().size(), total + 1)
	assert_eq(bag.placed().filter(func(p): return p.item == &"rockets").size(), 2)
	assert_true(bag.over, "12 de capacidade: o foguete a mais passa do peso")
	b._change(&"rockets", -1)
	assert_false(bag.over)


func test_briefing_desert_3_marks_cell():
	var b = await _briefing("deserto_3")
	assert_true(b._data.has_kind(&"cela"))
	assert_true(b._data.has_kind(&"insercao"))
	assert_false(b._data.has_kind(&"jogador"))


func test_briefing_desert_2_marks_folder():
	var b = await _briefing("deserto_2")
	assert_true(b._data.has_kind(&"pasta"))


func test_briefing_long_title_fits():
	var b = await _briefing("deserto_3")
	var t: Label = b.find_children("*", "Label", true, false).filter(
		func(l): return l.text == "OPERAÇÃO PORTÃO DE PEDRA")[0]
	assert_lte(t.get_minimum_size().x, 300.0)


func _labels(n: Node) -> Array[String]:
	var out: Array[String] = []
	if n is Label:
		out.append(n.text)
	for c in n.get_children():
		out.append_array(_labels(c))
	return out


func test_relatorio_com_civis():
	var c := Game.create_career("Civis", Difficulty.Level.VETERANO)
	Game.current = c
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	Game.record_result(MissionOutcome.Result.SUCCESS, {"mission_id": "deserto_1", "theater": "deserto",
		"hits_taken": 1, "alarm_raised": true, "time_left_ratio": 0.0, "civilians_hit": 2})
	assert_eq(int(Game.last_report.get("civilians_hit", -1)), 2)
	assert_gt(int(Game.last_report.get("civilian_penalty", 0)), 0)
	var scene: Control = load("res://src/ui/result.tscn").instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_true(_labels(scene).any(func(t): return t.begins_with("Civis atingidos: 2")))


func test_civis_em_missao_falha():
	var c := Game.create_career("Faltou", Difficulty.Level.VETERANO)
	Game.current = c
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	Game.record_result(MissionOutcome.Result.KIA, {"mission_id": "deserto_1", "theater": "deserto", "civilians_hit": 2})
	assert_eq(int(Game.last_report.get("points", -1)), 0)
	assert_eq(int(Game.last_report.get("civilian_penalty", -1)), 0)
	var scene: Control = load("res://src/ui/result.tscn").instantiate()
	add_child_autofree(scene)
	await wait_process_frames(2)
	assert_false(_labels(scene).any(func(t): return t.contains("Civis")))


## Créditos: dedicatória com a foto em pixel art (112×112, em escala inteira) e, abaixo, como o jogo foi feito.
func test_credits_dedication():
	var c: Control = load("res://src/ui/credits.tscn").instantiate()
	add_child_autofree(c)
	await wait_process_frames(2)
	var foto: TextureRect = c.find_child("Foto", true, false)
	assert_not_null(foto)
	assert_eq(foto.texture.get_size(), Vector2(112, 112))
	assert_eq(foto.size, Vector2(224, 224))
	assert_eq(foto.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_true(Textos.DEDICATION.contains("Anthony"))
	assert_true(Textos.CREDITS.begins_with("COMO O JOGO FOI FEITO"))
