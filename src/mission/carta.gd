class_name Carta
## Desenha o mapa da missão como uma carta militar: papel, moldura, grade com coordenadas,
## terreno simplificado, ícones, rosa dos ventos e legenda. Usado pelo F2, pela pausa e pelo briefing.

const NAMES := {
	&"alvo": "Alvo", &"pasta": "Documentos", &"cela": "Prisioneiros", &"resgate": "Resgate",
	&"insercao": "Salto", &"jogador": "Você", &"capsula": "Cápsula", &"torre": "Torre",
	&"posicao": "Ninho/bunker", &"foto": "Fotografar", &"casa": "Casa",
	&"mata": "Mata", &"vau": "Vau", &"ponte": "Ponte",
}
## Ordem dos itens na legenda.
const LEGEND_ORDER: Array[StringName] = [&"jogador", &"insercao", &"alvo", &"foto", &"pasta", &"cela", &"resgate",
	&"capsula", &"torre", &"posicao", &"casa"]
## Espaço para as coordenadas da grade, em cima e à esquerda.
const MARGIN := 12.0
const COLUMNS := 10
const FONT_SIZE := 16

const C_PAPEL := Color("e9dcb6")
const C_PAPEL_VERDE := Color("dfe0b6")
const C_PAPEL_NEVE := Color("eef0ea")
const C_TINTA := Color("4a3520")
const C_GRADE := Color(0.29, 0.21, 0.12, 0.22)
const C_VERMELHO := Color("b8322a")
const C_AZUL := Color("2f6fb0")
const C_VERDE := Color("3f7a2c")

## Camadas do terreno, de baixo para cima: [categoria, borda (ou transparente), recheio, sombra?]
const LAYERS := [
	[&"grama", Color(0, 0, 0, 0), Color("c7d39c"), false],
	[&"mata", Color(0, 0, 0, 0), Color("5f7a4a"), false],
	[&"piso", Color("8f8a78"), Color("d3cdb6"), false],
	[&"estrada", Color("a8916a"), Color("dccaa0"), false],
	[&"neve", Color(0, 0, 0, 0), Color("eef0ea"), false],
	[&"agua", Color("4f7f92"), Color("9cc6d2"), false],
	[&"gelo", Color("7ea4b8"), Color("cfe3ea"), false],
	[&"vau", Color(0, 0, 0, 0), Color("a9c8cf"), false],
	[&"ponte", Color("1e1a16"), Color("7a5a3a"), false],
	[&"sacos", Color("7c6640"), Color("c2a874"), false],
	[&"concreto", Color("3f3f3a"), Color("aaa99e"), true],
	[&"rocha", Color("5a4632"), Color("a48c6a"), true],
]


## Px de mapa por px de mundo, cabendo em `area` sem a margem das coordenadas.
static func scale_for(area: Rect2, world: Rect2) -> float:
	if world.size.x <= 0.0 or world.size.y <= 0.0:
		return 1.0
	return maxf(minf((area.size.x - MARGIN - 2.0) / world.size.x, (area.size.y - MARGIN - 2.0) / world.size.y), 0.001)


static func icon_size(k: float) -> float:
	return clampf(k * 16.0 * 1.4, 5.0, 9.0)


## Retângulo do mapa (sem a margem) dentro de `area`.
static func map_rect(area: Rect2, world: Rect2) -> Rect2:
	var k := scale_for(area, world)
	var sz := world.size * k
	var free := area.size - Vector2(MARGIN, MARGIN) - sz
	return Rect2(area.position + Vector2(MARGIN, MARGIN) + free / 2.0, sz)


static func to_map(p: Vector2, area: Rect2, world: Rect2) -> Vector2:
	var r := map_rect(area, world)
	return r.position + (p - world.position) * scale_for(area, world)


## Tipos presentes, na ordem da legenda (sem o arame, que é só desenho).
static func kinds_in(data: MapData) -> Array:
	return LEGEND_ORDER.filter(func(k): return data.has_kind(k))


## Desenha tudo e devolve o retângulo do mapa.
static func draw(ci: CanvasItem, area: Rect2, data: MapData) -> Rect2:
	var world := data.world
	var r := map_rect(area, world)
	var k := scale_for(area, world)
	# o papel cobre também a margem das coordenadas
	_paper(ci, Rect2(r.position - Vector2(MARGIN, MARGIN), r.size + Vector2(MARGIN + 3.0, MARGIN + 3.0)), data)
	_terrain(ci, r, world, k, data)
	_grid(ci, r, world, k)
	for m in data.markers:
		if m.kind == &"arame":
			_wire(ci, to_map(m.pos, area, world), m.size * k)
	var s := icon_size(k)
	# o jogador por cima de tudo
	for pass_player in [false, true]:
		for m in data.markers:
			if m.kind == &"arame" or (m.kind == &"jogador") != pass_player:
				continue
			icon(ci, m.kind, to_map(m.pos, area, world), s, m.dir)
	var pts: Array = data.markers.filter(func(m): return m.kind != &"arame").map(func(m): return to_map(m.pos, area, world))
	_compass(ci, r, s, pts)
	_frame(ci, r)
	return r


static func _paper(ci: CanvasItem, r: Rect2, data: MapData) -> void:
	var cor := C_PAPEL
	if data.grass_base:
		cor = C_PAPEL_VERDE
	elif data.snow_base:
		cor = C_PAPEL_NEVE
	ci.draw_rect(r, cor)
	# manchas do papel (sempre as mesmas)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1944
	for i in int(r.get_area() / 90.0):
		var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		ci.draw_rect(Rect2(p, Vector2.ONE), Color(0.45, 0.32, 0.15, rng.randf_range(0.05, 0.14)))
	# bordas envelhecidas
	for i in 8:
		ci.draw_rect(r.grow(-i), Color(0.42, 0.28, 0.1, 0.07 - i * 0.008), false, 1.0)


static func _cell_rect(c: Rect2i, r: Rect2, world: Rect2, k: float) -> Rect2:
	return Rect2(r.position + (Vector2(c.position) * 16.0 - world.position) * k, Vector2(c.size) * 16.0 * k)


static func _terrain(ci: CanvasItem, r: Rect2, world: Rect2, k: float, data: MapData) -> void:
	var t: Dictionary = data.terrain
	var px := maxf(k * 16.0, 1.0)
	# dunas: curvas de nível finas
	for c in t.get(&"duna", []):
		var cr := _cell_rect(c, r, world, k)
		ci.draw_line(Vector2(cr.position.x, cr.get_center().y), Vector2(cr.end.x, cr.get_center().y), Color(0.55, 0.4, 0.2, 0.35), 1.0)
	for layer in LAYERS:
		# mapa quase todo de grama (treino): o papel já é verde
		if layer[0] == &"grama" and data.grass_base:
			continue
		# mapa quase todo de neve: o papel já é branco
		if layer[0] == &"neve" and data.snow_base:
			continue
		var rects: Array = t.get(layer[0], [])
		if rects.is_empty():
			continue
		var edge: Color = layer[1]
		var fill: Color = layer[2]
		if layer[3]:
			# relevo: sombra para baixo e para a direita
			for c in rects:
				ci.draw_rect(_cell_rect(c, r, world, k).grow(0.5).abs(), Color(0.25, 0.17, 0.08, 0.35))
				ci.draw_rect(Rect2(_cell_rect(c, r, world, k).position + Vector2(1.5, 1.5), _cell_rect(c, r, world, k).size), Color(0.25, 0.17, 0.08, 0.3))
		if edge.a > 0.0:
			for c in rects:
				ci.draw_rect(_cell_rect(c, r, world, k).grow(maxf(px * 0.18, 0.75)), edge)
		for c in rects:
			ci.draw_rect(_cell_rect(c, r, world, k), fill)
		if layer[0] == &"agua":
			for c in rects:
				if c.position.y % 3 == 0:
					var cr := _cell_rect(c, r, world, k)
					ci.draw_line(cr.position + Vector2(1, cr.size.y * 0.5), Vector2(cr.end.x - 1, cr.position.y + cr.size.y * 0.5), Color(1, 1, 1, 0.35), 1.0)
		elif layer[0] == &"grama":
			for c in rects:
				if c.position.y % 2 == 0:
					var cr := _cell_rect(c, r, world, k)
					var x := cr.position.x + fmod(c.position.y * 3.0, 4.0)
					while x < cr.end.x:
						ci.draw_line(Vector2(x, cr.end.y), Vector2(x + 1.5, cr.position.y), Color(0.3, 0.45, 0.15, 0.35), 1.0)
						x += 4.0
	# trincheira: tracejado escuro
	for c in t.get(&"trincheira", []):
		for i in c.size.x:
			var cell := Vector2i(c.position.x + i, c.position.y)
			if (cell.x + cell.y) % 2 == 0:
				var cr := _cell_rect(Rect2i(cell, Vector2i.ONE), r, world, k)
				ci.draw_rect(Rect2(cr.get_center() - Vector2.ONE * maxf(px * 0.45, 1.0), Vector2.ONE * maxf(px * 0.9, 2.0)), Color("5a3a1e"))


static func _grid(ci: CanvasItem, r: Rect2, world: Rect2, k: float) -> void:
	var step := world.size.x / COLUMNS * k
	var font: Font = Tema.FONT
	var i := 0
	var x := r.position.x
	while x < r.end.x - 0.5:
		if i > 0:
			ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), C_GRADE, 1.0)
		var label := String.chr(65 + i)
		ci.draw_string(font, Vector2(x + step / 2.0 - 3.0, r.position.y - 3.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, C_TINTA)
		x += step
		i += 1
	i = 0
	var y := r.position.y
	while y < r.end.y - 0.5:
		if i > 0:
			ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), C_GRADE, 1.0)
		ci.draw_string(font, Vector2(r.position.x - MARGIN + 1.0, minf(y + step / 2.0 + 4.0, r.end.y)), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, C_TINTA)
		y += step
		i += 1


static func _frame(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r.grow(2.0), C_TINTA, false, 2.0)
	ci.draw_rect(r.grow(-2.0), Color(C_TINTA, 0.5), false, 1.0)


static func _wire(ci: CanvasItem, center: Vector2, size: Vector2) -> void:
	var horizontal := size.x >= size.y
	var length := size.x if horizontal else size.y
	var dir := Vector2.RIGHT if horizontal else Vector2.DOWN
	var start := center - dir * length / 2.0
	var col := Color(0.25, 0.2, 0.15, 0.85)
	ci.draw_line(start, start + dir * length, Color(col, 0.4), 1.0)
	var d := 0.0
	while d <= length:
		var p := start + dir * d
		ci.draw_line(p + Vector2(-1.5, -1.5), p + Vector2(1.5, 1.5), col, 1.0)
		ci.draw_line(p + Vector2(-1.5, 1.5), p + Vector2(1.5, -1.5), col, 1.0)
		d += 5.0


## Centro da rosa dos ventos: o canto do mapa mais longe dos ícones.
static func compass_center(r: Rect2, rad: float, points: Array) -> Vector2:
	var m := rad + 5.0
	var corners := [Vector2(r.end.x - m, r.end.y - m), Vector2(r.end.x - m, r.position.y + m),
		Vector2(r.position.x + m, r.end.y - m), Vector2(r.position.x + m, r.position.y + m)]
	var best: Vector2 = corners[0]
	var best_d := -1.0
	for c in corners:
		var d := INF
		for p in points:
			d = minf(d, c.distance_to(p))
		if d > best_d + 0.5:
			best = c
			best_d = d
	return best


static func _compass(ci: CanvasItem, r: Rect2, s: float, points: Array) -> void:
	var rad := clampf(s * 1.6, 8.0, 13.0)
	var c := compass_center(r, rad, points)
	ci.draw_circle(c, rad + 1.0, Color(C_PAPEL, 0.85))
	ci.draw_arc(c, rad, 0.0, TAU, 24, C_TINTA, 1.0)
	var w := rad * 0.32
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -rad), c + Vector2(w, 0), c + Vector2(-w, 0)]), C_VERMELHO)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, rad), c + Vector2(w, 0), c + Vector2(-w, 0)]), C_TINTA)
	ci.draw_line(c + Vector2(-rad, 0), c + Vector2(rad, 0), C_TINTA, 1.0)
	ci.draw_string(Tema.FONT, c + Vector2(-3, -rad - 1), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, C_TINTA)


## Ícone `kind` centrado em `at`, com tamanho `s` (meia-largura aproximada).
static func icon(ci: CanvasItem, kind: StringName, at: Vector2, s: float, dir: Vector2 = Vector2.RIGHT) -> void:
	var dark := Color("2a1e12")
	match kind:
		&"alvo":
			ci.draw_arc(at, s, 0.0, TAU, 20, C_VERMELHO, 2.0)
			ci.draw_line(at + Vector2(-s - 2, 0), at + Vector2(s + 2, 0), C_VERMELHO, 1.0)
			ci.draw_line(at + Vector2(0, -s - 2), at + Vector2(0, s + 2), C_VERMELHO, 1.0)
			ci.draw_circle(at, 1.5, C_VERMELHO)
		&"foto":
			# câmera: corpo, lente e visor
			var r := Rect2(at - Vector2(s, s * 0.65), Vector2(s * 2.0, s * 1.4))
			ci.draw_rect(r.grow(1.0), dark)
			ci.draw_rect(r, Color("5a6470"))
			ci.draw_rect(Rect2(at + Vector2(-s * 0.7, -s * 0.65 - 2.0), Vector2(s * 0.6, 2.0)), dark)
			ci.draw_circle(at, s * 0.5, dark)
			ci.draw_circle(at, s * 0.32, Color("9cc6d2"))
		&"pasta":
			var r := Rect2(at - Vector2(s, s * 0.6), Vector2(s * 2.0, s * 1.3))
			ci.draw_rect(r.grow(1.0), dark)
			ci.draw_rect(r, Color("8a5328"))
			ci.draw_rect(Rect2(at + Vector2(-s * 0.35, -s * 0.6 - 2.5), Vector2(s * 0.7, 2.5)), dark, false, 1.0)
			ci.draw_rect(Rect2(at - Vector2(1, 0), Vector2(2, 2)), Color("e8c040"))
		&"cela":
			var r := Rect2(at - Vector2(s, s), Vector2(s * 2.0, s * 2.0))
			ci.draw_rect(r, Color(0.9, 0.85, 0.7, 0.9))
			ci.draw_rect(r, dark, false, 2.0)
			for i in 3:
				var x := r.position.x + r.size.x * (i + 1) / 4.0
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), dark, 1.0)
		&"resgate":
			ci.draw_circle(at, s + 1.5, Color.WHITE)
			ci.draw_circle(at, s, C_AZUL)
			var h := s * 0.55
			ci.draw_line(at + Vector2(-h, -h), at + Vector2(-h, h), Color.WHITE, 2.0)
			ci.draw_line(at + Vector2(h, -h), at + Vector2(h, h), Color.WHITE, 2.0)
			ci.draw_line(at + Vector2(-h, 0), at + Vector2(h, 0), Color.WHITE, 2.0)
		&"insercao":
			# paraquedas: cúpula e cordas
			ci.draw_arc(at + Vector2(0, -1), s, PI, TAU, 12, C_VERDE, 2.0)
			ci.draw_line(at + Vector2(-s, -1), at + Vector2(0, s), C_VERDE, 1.0)
			ci.draw_line(at + Vector2(s, -1), at + Vector2(0, s), C_VERDE, 1.0)
			ci.draw_circle(at + Vector2(0, s), 1.5, C_VERDE)
		&"jogador":
			var d := dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
			var o := d.orthogonal()
			var pts := PackedVector2Array([at + d * s * 1.2, at - d * s * 0.8 + o * s * 0.9, at - d * s * 0.3, at - d * s * 0.8 - o * s * 0.9])
			var outline := PackedVector2Array(pts)
			outline.append(pts[0])
			ci.draw_colored_polygon(pts, Tema.C_OK)
			ci.draw_polyline(outline, Color.BLACK, 1.5)
		&"capsula":
			var r := Rect2(at - Vector2(s * 0.6, s * 0.6), Vector2(s * 1.2, s * 1.2))
			ci.draw_rect(r, Color.WHITE)
			ci.draw_rect(r, dark, false, 1.0)
		&"torre":
			var pts := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.9, s * 0.7), at + Vector2(-s * 0.9, s * 0.7)])
			ci.draw_colored_polygon(pts, C_VERMELHO)
		&"posicao":
			ci.draw_rect(Rect2(at - Vector2(s * 0.7, s * 0.7), Vector2(s * 1.4, s * 1.4)), C_VERMELHO)
			ci.draw_rect(Rect2(at - Vector2(s * 0.7, s * 0.7), Vector2(s * 1.4, s * 1.4)), dark, false, 1.0)
		&"casa":
			var r := Rect2(at - Vector2(s * 0.8, s * 0.3), Vector2(s * 1.6, s * 1.1))
			ci.draw_rect(r, Color("c8b89a"))
			ci.draw_rect(r, dark, false, 1.0)
			var roof := PackedVector2Array([at + Vector2(-s, -s * 0.3), at + Vector2(0, -s), at + Vector2(s, -s * 0.3)])
			ci.draw_colored_polygon(roof, Color("9a3a28"))
		&"aviao":
			var d := dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
			var o := d.orthogonal()
			ci.draw_line(at - d * s, at + d * s, dark, 3.0)
			ci.draw_line(at + d * s * 0.1 - o * s, at + d * s * 0.1 + o * s, dark, 3.0)
			ci.draw_line(at - d * s * 0.8 - o * s * 0.45, at - d * s * 0.8 + o * s * 0.45, dark, 2.0)


## Legenda: ícone e nome de cada tipo, em linha; quebra quando não cabe.
static func draw_legend(ci: CanvasItem, area: Rect2, kinds: Array) -> void:
	var font: Font = Tema.FONT
	var x := area.position.x + 4.0
	var y := area.position.y + 8.0
	for kd in kinds:
		var text: String = NAMES.get(kd, "")
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 22.0
		if x + w > area.end.x and x > area.position.x + 4.0:
			x = area.position.x + 4.0
			y += 14.0
		icon(ci, kd, Vector2(x + 6.0, y), 5.0, Vector2.UP if kd == &"jogador" else Vector2.RIGHT)
		ci.draw_string(font, Vector2(x + 15.0, y + 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Tema.C_TEXTO)
		x += w
