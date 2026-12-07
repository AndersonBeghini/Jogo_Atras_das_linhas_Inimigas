extends Screen
## Créditos (o mesmo conteúdo de CREDITOS.md).


func _build() -> void:
	var t := Tema.title("CRÉDITOS", 28)
	t.position = Vector2(24, 10)
	add_child(t)
	var p := panel(Vector2(24, 50), Vector2(592, 270))
	var s := ScrollContainer.new()
	p.add_child(s)
	var l := Tema.label(Textos.CREDITS, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(570, 0)
	s.add_child(l)
	_first_focus = Tema.button("Voltar", _on_back)
	_first_focus.position = Vector2(24, 328)
	add_child(_first_focus)


func _on_back() -> void:
	go(&"title")
