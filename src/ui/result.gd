extends Screen
## Resultado da missão: pontos, medalhas, promoção ou fim de carreira.


func _build() -> void:
	var rep: Dictionary = game().last_report
	var c: Career = game().current
	var result: int = rep.get("result", MissionOutcome.Result.FAIL_ABORT)
	var good := result == MissionOutcome.Result.SUCCESS
	var over: bool = rep.get("career_over", false)
	var p := panel(Vector2(120, 40), Vector2(400, 280))
	var v := vbox(p, 8)
	v.add_child(Tema.title(MissionOutcome.display_name(result).to_upper(), 26,
		Tema.C_OK if good else Tema.C_PERIGO))
	if good:
		v.add_child(Tema.label("+%d pontos" % int(rep.get("points", 0)), 16, Tema.C_DESTAQUE))
		for m in rep.get("medals", []):
			v.add_child(Tema.label("Medalha: %s — %s" % [Progression.MEDAL_NAMES.get(m, m), Progression.MEDAL_DESCRIPTIONS.get(m, "")], 16))
		if rep.get("rank_after", "") != rep.get("rank_before", ""):
			v.add_child(Tema.title("Promovido a %s!" % rep.get("rank_after", ""), 20, Tema.C_DESTAQUE))
	elif over:
		var name_ := c.name if c else "O soldado"
		var txt := "%s não voltou. Seu nome vai para o memorial,\ncom a patente de %s e %d pontos." % [name_, c.rank() if c else "", c.points if c else 0]
		v.add_child(Tema.label(txt, 16))
	else:
		v.add_child(Tema.label("Você voltou vivo, mas sem cumprir o objetivo.\nA carreira continua.", 16))
	if c:
		v.add_child(Tema.label("%s — %s — %d pontos" % [c.name, c.rank(), c.points], 16, Tema.C_APAGADO))
	_first_focus = Tema.button("Continuar", _on_back)
	v.add_child(_first_focus)


func _on_back() -> void:
	var rep: Dictionary = game().last_report
	go(&"careers" if rep.get("career_over", false) else &"mission_select")
