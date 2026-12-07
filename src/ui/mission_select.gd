extends Screen
## Seleção de missão: treino + 3 cenários com 4 missões cada.


func _build() -> void:
	var c: Career = game().current
	var head := Tema.title("%s — %s" % [c.name, c.rank()], 24)
	head.position = Vector2(24, 10)
	add_child(head)
	var sub := "%s · %d pontos · %d missões" % [Difficulty.display_name(c.level), c.points, c.missions_flown]
	if not c.medals.is_empty():
		sub += " · Medalhas: " + ", ".join(c.medals.map(func(m): return Progression.MEDAL_NAMES.get(m, m)))
	var s := Tema.label(sub, 16, Tema.C_APAGADO)
	s.position = Vector2(26, 42)
	add_child(s)
	var train := Tema.button("Campo de Treinamento", _start.bind(MissionCatalog.get_def("treino")))
	train.position = Vector2(24, 70)
	add_child(train)
	_first_focus = train
	for ti in MissionCatalog.THEATERS.size():
		var theater: String = MissionCatalog.THEATERS[ti]
		var p := panel(Vector2(24 + ti * 202, 110), Vector2(192, 200))
		var v := vbox(p, 5)
		v.add_child(Tema.title(MissionCatalog.THEATER_NAMES[theater].to_upper(), 18))
		var slots := MissionCatalog.slots_for(theater)
		for i in slots.size():
			var def: MissionDef = slots[i]
			var b: Button
			if def == null:
				b = Tema.button("%d. Em breve" % (i + 1), func(): pass)
				b.disabled = true
			elif not MissionCatalog.is_unlocked(def, c.completed):
				b = Tema.button("%d. Bloqueada" % (i + 1), func(): pass)
				b.disabled = true
			else:
				var mark := " (cumprida)" if c.completed.has(def.id) else ""
				b = Tema.button("%d. %s%s" % [i + 1, def.title, mark], _start.bind(def))
				if _first_focus == train:
					_first_focus = b
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			v.add_child(b)
	var back := Tema.button("Voltar", _on_back)
	back.position = Vector2(24, 320)
	add_child(back)


func _start(def: MissionDef) -> void:
	game().choose_mission(def)
	go(&"briefing")


func _on_back() -> void:
	go(&"careers")
