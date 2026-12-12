extends Screen
## Créditos: a dedicatória com a foto em pixel art e, abaixo, como o jogo foi feito
## (o mesmo conteúdo de CREDITOS.md).

const FOTO := preload("res://assets/sprites/ui/foto_familia.png")
## Escala inteira da foto, para os pixels ficarem nítidos.
const FOTO_ESCALA := 2


func _build() -> void:
	var t := Tema.title("CRÉDITOS", 28)
	t.position = Vector2(24, 10)
	add_child(t)
	var p := panel(Vector2(24, 50), Vector2(592, 270))
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(s)
	var col := vbox(s, 14)
	col.custom_minimum_size = Vector2(570, 0)

	var topo := hbox(col, 14)
	var ded := Tema.label(Textos.DEDICATION, 16)
	ded.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ded.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ded.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ded.size_flags_vertical = Control.SIZE_FILL
	topo.add_child(ded)
	var quadro := VBoxContainer.new()
	quadro.add_theme_constant_override("separation", 2)
	topo.add_child(quadro)
	var foto := TextureRect.new()
	foto.name = "Foto"
	foto.texture = FOTO
	foto.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	foto.custom_minimum_size = FOTO.get_size() * FOTO_ESCALA
	quadro.add_child(foto)
	var legenda := Tema.label(Textos.DEDICATION_CAPTION, 14, Tema.C_DESTAQUE)
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quadro.add_child(legenda)

	col.add_child(HSeparator.new())
	var l := Tema.label(Textos.CREDITS, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(570, 0)
	col.add_child(l)

	_first_focus = Tema.button("Voltar", _on_back)
	_first_focus.position = Vector2(24, 328)
	add_child(_first_focus)


func _on_back() -> void:
	go(&"title")
