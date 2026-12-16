extends SceneTree
## Gera toda a arte em pixel art e os sons/músicas originais do jogo.
## Uso: Godot --headless --path . -s tools/gerar_arte.gd -- <pasta_cc0_kenney>
## A pasta CC0 é opcional; sem ela, partículas e sons da Kenney não são copiados.

const OUT := "res://assets/"
const SR := 22050

# ---------------------------------------------------------------- paleta
const C_AREIA := Color("d9b77a")
const C_AREIA2 := Color("cfa96b")
const C_AREIA_ESC := Color("b38a52")
const C_AREIA_CLARA := Color("ead1a0")
const C_ESTRADA := Color("8a7458")
const C_TRINCHEIRA := Color("6b4e2e")
const C_TRINCHEIRA_ESC := Color("4a3420")
const C_ROCHA := Color("8c7e70")
const C_ROCHA_ESC := Color("5e544a")
const C_ROCHA_CLARA := Color("b0a292")
const C_CONCRETO := Color("9a9a90")
const C_CONCRETO_ESC := Color("6e6e66")
const C_GRAMA := Color("5f8a3a")
const C_GRAMA2 := Color("547d33")
const C_GRAMA_CLARA := Color("7aa64c")
const C_TERRA := Color("7a5a3a")
const C_SACO := Color("c2a56e")
const C_SACO_ESC := Color("8f774a")
const C_CONTORNO := Color("1e1a16")
const C_NEVE := Color("e8eef2")
const C_NEVE2 := Color("e3eaef")
const C_NEVE_SOMBRA := Color("c4d2de")
const C_NEVE_CLARA := Color("f7fafc")
const C_PELE := Color("d9a77c")
const C_ARMA := Color("2b2b2b")
const C_SANGUE := Color("6e1414")
const C_SOMBRA := Color(0, 0, 0, 0.28)

const JOGADOR := {
	"uniforme": Color("4f6b2f"), "uniforme_esc": Color("3b5223"), "mancha": Color("6d7f3a"),
	"capacete": Color("3f5527"), "capacete_claro": Color("5b7536"), "mochila": Color("6b5433"),
	"boina": false,
}
## Prisioneiro: roupa clara, cabeça descoberta (cabelo no lugar do capacete), sem arma.
const PRISIONEIRO := {
	"uniforme": Color("b8b4a8"), "uniforme_esc": Color("8e8a80"), "mancha": Color("a6a296"),
	"capacete": Color("3a2a1c"), "capacete_claro": Color("5a4430"), "mochila": Color("8e8a80"),
	"boina": false, "arma": Color("d9a77c"),
}
## Cientista (resgate no Ártico): parka clara com capuz de pele, sem arma.
const CIENTISTA := {
	"uniforme": Color("d8dee4"), "uniforme_esc": Color("a9b3bd"), "mancha": Color("c6ced6"),
	"capacete": Color("a8865a"), "capacete_claro": Color("d2b48a"), "mochila": Color("4a6a8a"),
	"boina": false, "arma": Color("d9a77c"),
}
## Civis do vilarejo (Floresta): roupa comum, cabeça descoberta, sem arma.
const CIVIL_A := {
	"uniforme": Color("b06a3a"), "uniforme_esc": Color("3e4a5e"), "mancha": Color("c07a48"),
	"capacete": Color("4a3020"), "capacete_claro": Color("6a4a30"), "mochila": Color("3e4a5e"),
	"boina": false, "arma": Color("d9a77c"),
}
const CIVIL_B := {
	"uniforme": Color("6a7fa8"), "uniforme_esc": Color("5a4a6a"), "mancha": Color("8a9cc0"),
	"capacete": Color("8a6a3a"), "capacete_claro": Color("b08a50"), "mochila": Color("5a4a6a"),
	"boina": false, "arma": Color("d9a77c"),
}
## Piloto abatido (resgate na Floresta): macacão de voo cinza-azulado, sem arma.
const PILOTO := {
	"uniforme": Color("6e7c86"), "uniforme_esc": Color("4e5a62"), "mancha": Color("7e8c96"),
	"capacete": Color("2e2a26"), "capacete_claro": Color("4a4540"), "mochila": Color("c8a040"),
	"boina": false, "arma": Color("d9a77c"),
}
const INIMIGO := {
	"uniforme": Color("8c7a4f"), "uniforme_esc": Color("6b5c3a"), "mancha": Color("a08c5c"),
	"capacete": Color("a83a2a"), "capacete_claro": Color("c95a40"), "mochila": Color("5a4a30"),
	"boina": true,
}

var rng := RandomNumberGenerator.new()
## Sequência própria do relevo 3/4: não desloca os sorteios do resto (sons e músicas aprovados).
var rng_relevo := RandomNumberGenerator.new()
## Sequência própria do som do avião (sobrevoo).
var rng_aviao := RandomNumberGenerator.new()
## Sequência própria da arte do Deserto 2 a 4: não mexe no que já foi aprovado.
var rng_deserto := RandomNumberGenerator.new()
## Sequência própria da arte do Ártico: não mexe no que já foi aprovado.
var rng_artico := RandomNumberGenerator.new()
## Sequência própria da arte da Floresta: não mexe no que já foi aprovado.
var rng_floresta := RandomNumberGenerator.new()
## Sequência própria da tela de título.
var rng_titulo := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 1987
	for d in ["tiles", "sprites/soldados", "sprites/objetos", "sprites/particulas", "sprites/ui", "sfx", "music", "fonts"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + d))
	gerar_terreno()
	gerar_soldado("jogador", JOGADOR)
	gerar_soldado("inimigo", INIMIGO)
	gerar_objetos()
	gerar_soldado("prisioneiro", PRISIONEIRO)
	gerar_soldado("cientista", CIENTISTA)
	gerar_soldado("civil_a", CIVIL_A)
	gerar_soldado("civil_b", CIVIL_B)
	gerar_soldado("piloto", PILOTO)
	# Ícone, sons e músicas já aprovados: partem sempre do mesmo estado do sorteador,
	# para que mudanças na arte acima não os alterem.
	rng.state = -6810719499343826283
	gerar_icone()
	gerar_sons()
	gerar_musicas()
	gerar_som_aviao()
	gerar_som_obturador()
	gerar_sons_floresta()
	gerar_titulo()
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		copiar_cc0(args[0])
	print("Arte gerada.")
	quit()


# ================================================================ util
func img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


## Quando tem área, px() só pinta dentro dela (usado para isolar tiles vizinhos no atlas).
var clip := Rect2i()


func px(im: Image, x: int, y: int, c: Color) -> void:
	if clip.has_area() and not clip.has_point(Vector2i(x, y)):
		return
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		if c.a >= 1.0:
			im.set_pixel(x, y, c)
		else:
			im.set_pixel(x, y, im.get_pixel(x, y).blend(c))


func rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			px(im, x + i, y + j, c)


func ellipse(im: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var dx := (x + 0.5 - cx) / rx
			var dy := (y + 0.5 - cy) / ry
			if dx * dx + dy * dy <= 1.0:
				px(im, x, y, c)


## Torna transparente (px() mistura cores; aqui o pixel é trocado).
func apagar(im: Image, x: int, y: int, w: int, h: int) -> void:
	for j in h:
		for i in w:
			if (not clip.has_area() or clip.has_point(Vector2i(x + i, y + j))) and x + i >= 0 and y + j >= 0 \
					and x + i < im.get_width() and y + j < im.get_height():
				im.set_pixel(x + i, y + j, Color(0, 0, 0, 0))


func speckle(im: Image, ox: int, oy: int, w: int, h: int, cores: Array, n: int) -> void:
	for i in n:
		px(im, ox + rng.randi_range(0, w - 1), oy + rng.randi_range(0, h - 1), cores[rng.randi() % cores.size()])


## Contorno escuro de 1 px em volta dos pixels opacos dentro da região.
func outline(im: Image, ox: int, oy: int, w: int, h: int, c: Color = C_CONTORNO) -> void:
	var marcar: Array[Vector2i] = []
	for y in range(oy, oy + h):
		for x in range(ox, ox + w):
			if im.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= ox and q.y >= oy and q.x < ox + w and q.y < oy + h and im.get_pixel(q.x, q.y).a > 0.5 \
						and im.get_pixel(q.x, q.y) != C_SOMBRA:
					marcar.append(Vector2i(x, y))
					break
	for p in marcar:
		im.set_pixel(p.x, p.y, c)


func salvar(im: Image, caminho: String) -> void:
	var err := im.save_png(ProjectSettings.globalize_path(OUT + caminho))
	if err != OK:
		push_error("Falha ao salvar " + caminho)


# ================================================================ terreno
func gerar_terreno() -> void:
	var im := img(16 * Terreno.COLS, 16 * Terreno.ROWS)
	var t := func(v: Vector2i) -> Vector2i: return v * 16
	# areia
	for spec in [[Terreno.AREIA, C_AREIA], [Terreno.AREIA2, C_AREIA2]]:
		var o: Vector2i = t.call(spec[0])
		rect(im, o.x, o.y, 16, 16, spec[1])
		speckle(im, o.x, o.y, 16, 16, [C_AREIA_ESC, C_AREIA_CLARA], 14)
	var o := t.call(Terreno.AREIA_ESCURA) as Vector2i
	rect(im, o.x, o.y, 16, 16, C_AREIA_ESC)
	speckle(im, o.x, o.y, 16, 16, [C_AREIA2, C_TRINCHEIRA], 12)
	# duna: faixas onduladas claras e sombra
	o = t.call(Terreno.DUNA)
	rect(im, o.x, o.y, 16, 16, C_AREIA)
	for x in 16:
		var y := int(6 + 2.5 * sin(x * 0.45))
		px(im, o.x + x, o.y + y, C_AREIA_CLARA)
		px(im, o.x + x, o.y + y + 1, C_AREIA_CLARA)
		px(im, o.x + x, o.y + y + 2, C_AREIA_ESC)
		var y2 := int(13 + 1.5 * sin(x * 0.45 + 2.0))
		px(im, o.x + x, o.y + y2, C_AREIA_ESC)
	# estrada de terra batida com marcas de pneu
	o = t.call(Terreno.ESTRADA)
	rect(im, o.x, o.y, 16, 16, C_ESTRADA)
	speckle(im, o.x, o.y, 16, 16, [C_AREIA_ESC, C_TERRA], 16)
	for y in 16:
		if (y + 1) % 3 != 0:
			px(im, o.x + 4, o.y + y, C_TERRA)
			px(im, o.x + 11, o.y + y, C_TERRA)
	# trincheira: fosso escuro com bordas de terra
	o = t.call(Terreno.TRINCHEIRA)
	# fundo da trincheira; paredes e bordas em 3/4 vêm da camada "Bordas"
	rect(im, o.x, o.y, 16, 16, Color("2e2014"))
	speckle(im, o.x + 2, o.y + 2, 12, 12, [Color("3e2b1a")], 10)
	# rocha, concreto e sacos: no chão só areia escura; a altura sai da camada de relevo
	var principal := rng
	rng = rng_relevo
	rng.seed = 3434
	for mat in Terreno.RELEVO:
		o = t.call(mat)
		rect(im, o.x, o.y, 16, 16, C_AREIA_ESC)
		speckle(im, o.x, o.y, 16, 16, [C_AREIA2, C_TRINCHEIRA], 10)
	rng = principal
	# o desenho antigo (2D) de rocha e concreto fazia 33 sorteios aqui; mantém a sequência
	for i in 33:
		rng.randi()
	# grama
	for spec in [[Terreno.GRAMA, C_GRAMA], [Terreno.GRAMA2, C_GRAMA2]]:
		o = t.call(spec[0])
		rect(im, o.x, o.y, 16, 16, spec[1])
		for i in 10:
			var gx := o.x + rng.randi_range(0, 15)
			var gy := o.y + rng.randi_range(1, 15)
			px(im, gx, gy, C_GRAMA_CLARA)
			px(im, gx, gy - 1, C_GRAMA_CLARA)
	o = t.call(Terreno.TERRA)
	rect(im, o.x, o.y, 16, 16, C_TERRA)
	speckle(im, o.x, o.y, 16, 16, [C_TRINCHEIRA, C_ESTRADA], 14)
	# piso (treino)
	o = t.call(Terreno.PISO)
	rect(im, o.x, o.y, 16, 16, C_CONCRETO)
	rect(im, o.x, o.y, 16, 1, C_CONCRETO_ESC)
	rect(im, o.x, o.y, 1, 16, C_CONCRETO_ESC)
	# água do oásis (sequência própria)
	principal = rng
	rng = rng_deserto
	rng.seed = 6060
	o = t.call(Terreno.AGUA)
	rect(im, o.x, o.y, 16, 16, Color("2f7f86"))
	speckle(im, o.x, o.y, 16, 16, [Color("2a6f78"), Color("3a8f94")], 18)
	for i in 3:
		var wx := o.x + rng.randi_range(1, 10)
		var wy := o.y + rng.randi_range(2, 14)
		rect(im, wx, wy, rng.randi_range(3, 5), 1, Color("8fd0cc"))
	rng = principal
	_terreno_artico(im)
	_terreno_floresta(im)
	salvar(im, "tiles/terreno.png")
	_criar_tileset()
	_gerar_relevo()
	_gerar_bordas()


## Linha 2 do atlas: neve, neve pisada, gelo e o chão da rocha nevada (sequência própria).
func _terreno_artico(im: Image) -> void:
	var principal := rng
	rng = rng_artico
	rng.seed = 8080
	for spec in [[Terreno.NEVE, C_NEVE], [Terreno.NEVE2, C_NEVE2], [Terreno.ROCHA_NEVE, C_NEVE2]]:
		var o: Vector2i = spec[0] * 16
		rect(im, o.x, o.y, 16, 16, spec[1])
		speckle(im, o.x, o.y, 16, 16, [C_NEVE_SOMBRA, C_NEVE_CLARA], 12)
	# neve pisada: estrada batida, acinzentada, com sulcos de pneu
	var o := Terreno.NEVE_PISADA * 16
	rect(im, o.x, o.y, 16, 16, Color("c3ccd3"))
	speckle(im, o.x, o.y, 16, 16, [Color("aeb8c1"), Color("d6dde2")], 16)
	for y in 16:
		if (y + 2) % 4 != 0:
			px(im, o.x + 4, o.y + y, Color("9aa6b1"))
			px(im, o.x + 11, o.y + y, Color("9aa6b1"))
	# gelo: lago congelado azul claro com riscos brilhantes
	o = Terreno.GELO * 16
	rect(im, o.x, o.y, 16, 16, Color("a9d0e0"))
	speckle(im, o.x, o.y, 16, 16, [Color("9cc4d6"), Color("bfdeea")], 14)
	for i in 3:
		var gx := o.x + rng.randi_range(0, 9)
		var gy := o.y + rng.randi_range(1, 14)
		for k in rng.randi_range(4, 6):
			px(im, gx + k, gy - k / 3, Color("e6f4f9"))
	rng = principal


func _criar_tileset() -> void:
	# A textura precisa estar importada: carregamos a imagem direto do disco.
	var tex := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT + "tiles/terreno.png")))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)       # mundo
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, 4)       # oclusão de visão (camada 3)
	ts.set_physics_layer_collision_mask(1, 0)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(2, 32)      # água funda: só inimigos e jipes colidem
	ts.set_physics_layer_collision_mask(2, 0)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)
	var quad := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for y in Terreno.ROWS:
		for x in Terreno.COLS:
			var c := Vector2i(x, y)
			if (y == 1 and x > 6) or (y == 2 and x > 4) or (y == 3 and x > 4):
				continue
			src.create_tile(c)
			var td := src.get_tile_data(c, 0)
			if c in Terreno.SOLIDOS:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, quad)
			if c in Terreno.OPACOS:
				td.add_collision_polygon(1)
				td.set_collision_polygon_points(1, 0, quad)
			if Terreno.is_river(c):
				td.add_collision_polygon(2)
				td.set_collision_polygon_points(2, 0, quad)
	# A textura será trocada pela importada ao carregar o .tres: salvamos com caminho externo.
	src.texture = load_png_resource("tiles/terreno.png")
	ResourceSaver.save(ts, OUT + "tiles/terreno_tileset.tres")


# ================================================================ relevo 3/4
## Atlas do relevo: 16 máscaras de vizinhos (colunas) × materiais de Terreno.RELEVO (linhas).
## Cada tile tem Terreno.RELEVO_TILE (24×48): a célula é o quadrado 16×16 de baixo à esquerda,
## o desenho sobe ALTURA px acima dela e há 8 px à direita para a sombra.
func _gerar_relevo() -> void:
	var tw := Terreno.RELEVO_TILE.x
	var th := Terreno.RELEVO_TILE.y
	var im := img(tw * 16, th * Terreno.RELEVO.size())
	var principal := rng
	rng = rng_relevo
	rng.seed = 4343
	for mi in Terreno.RELEVO.size():
		for mask in 16:
			clip = Rect2i(mask * tw, mi * th, tw, th)
			_tile_relevo(im, mask * tw, mi * th, Terreno.RELEVO[mi], mask)
	clip = Rect2i()
	rng = principal
	salvar(im, "tiles/relevo.png")
	_criar_tileset_relevo()


func _tile_relevo(im: Image, ox: int, oy: int, mat: Vector2i, mask: int) -> void:
	var n := mask & 1 != 0
	var s := mask & 2 != 0
	var w := mask & 4 != 0
	var e := mask & 8 != 0
	var h: int = Terreno.ALTURA[mat]
	var th := Terreno.RELEVO_TILE.y
	var base := oy + th                    # borda de baixo da célula
	var topo := base - 16 - h              # topo da face de cima
	var face := base - h                   # onde a face da frente começa
	# corpo recuado 1 px nos lados expostos: o contorno entra nesse 1 px
	var x0 := ox + (0 if w else 1)
	var x1 := ox + 16 - (0 if e else 1)
	var y0 := topo + (0 if n else 1)
	var y1 := base - (0 if s else 1)
	var fim_topo := y1 if s else face
	match mat:
		Terreno.CONCRETO:
			rect(im, x0, y0, x1 - x0, fim_topo - y0, Color("b0b0a6"))
			if not n:
				rect(im, x0, y0, x1 - x0, 2, Color("c8c8be"))
			speckle(im, x0, y0, x1 - x0, fim_topo - y0, [Color("a2a298")], 4)
			if not s:
				rect(im, x0, face, x1 - x0, y1 - face, Color("8a8a80"))
				rect(im, x0, face, x1 - x0, 2, Color("6e6e66"))
				if w:
					rect(im, ox, face + 2, 1, y1 - face - 2, Color("6e6e66"))
				speckle(im, x0, face + 3, x1 - x0, y1 - face - 4, [Color("767670")], 6)
				rect(im, x0, y1 - 2, x1 - x0, 2, Color("5e5e58"))
		Terreno.SACOS:
			rect(im, x0, y0, x1 - x0, fim_topo - y0, Color("b39660"))
			for fila in 3:
				var fy := y0 + 2 + fila * 5
				if fy + 3 > fim_topo:
					break
				var desl := 4 if fila % 2 else 0
				for bx in range(ox - desl, ox + 16, 8):
					ellipse(im, bx + 4, fy + 1.5, 3.6, 2.2, Color("a68a58"))
					ellipse(im, bx + 4, fy + 1.0, 3.0, 1.6, Color("d1b47c"))
			if not s:
				for fila in 3:
					var fy := face + fila * 3
					var desl := 4 if fila % 2 else 0
					for bx in range(ox - desl, ox + 16, 8):
						rect(im, maxi(bx, x0), fy, mini(bx + 8, x1) - maxi(bx, x0), 3, Color("8f774a"))
						rect(im, maxi(bx, x0), fy, mini(bx + 8, x1) - maxi(bx, x0), 2, Color("c2a56e"))
						if bx > x0:
							px(im, bx, fy, Color("6e5a36"))
							px(im, bx, fy + 1, Color("6e5a36"))
				rect(im, x0, y1 - 1, x1 - x0, 1, Color("6e5a36"))
		Terreno.RUINA:
			# blocos de pedra clara; topo quebrado onde não há vizinho atrás
			rect(im, x0, y0, x1 - x0, fim_topo - y0, Color("c9b48a"))
			speckle(im, x0, y0, x1 - x0, fim_topo - y0, [Color("b39e74"), Color("dcc89c")], 8)
			if not n:
				for k in 3:
					var qx := x0 + rng.randi_range(0, maxi(x1 - x0 - 4, 0))
					apagar(im, qx, y0, rng.randi_range(2, 4), rng.randi_range(1, 3))
			if not s:
				for fila in range(0, h, 6):
					var desl := 4 if (fila / 6) % 2 else 0
					rect(im, x0, face + fila, x1 - x0, 6, Color("a89068"))
					rect(im, x0, face + fila, x1 - x0, 1, Color("7c6646"))
					for bx in range(ox - desl, ox + 16, 8):
						if bx > x0:
							rect(im, bx, face + fila, 1, 6, Color("7c6646"))
				rect(im, x0, y1 - 1, x1 - x0, 1, Color("5e4a30"))
		Terreno.ROCHA_NEVE:
			# topo coberto de neve; face de rocha cinza-azulada com neve escorrendo
			rect(im, x0, y0, x1 - x0, fim_topo - y0, C_NEVE)
			speckle(im, x0 + 1, y0 + 1, maxi(x1 - x0 - 2, 1), maxi(fim_topo - y0 - 2, 1), [C_NEVE_SOMBRA, C_NEVE_CLARA], 8)
			if not s:
				for yy in range(face, y1):
					var t := float(yy - face) / float(maxi(y1 - face, 1))
					rect(im, x0, yy, x1 - x0, 1, Color("6a7380").lerp(Color("444b55"), t))
				for xx in range(x0, x1):
					var gota := 1 + int(xx * 7 % 3)
					rect(im, xx, face, 1, gota, C_NEVE_SOMBRA)
				for k in 2:
					var cx := ox + 4 + rng.randi_range(0, 8)
					rect(im, cx, face + 3, 1, rng.randi_range(3, h - 4), Color("363c44"))
			for c in [[not n and not w, x0, y0, 1, 1], [not n and not e, x1 - 1, y0, -1, 1],
					[not s and not w, x0, y1 - 1, 1, -1], [not s and not e, x1 - 1, y1 - 1, -1, -1]]:
				if c[0]:
					for i in 3:
						for j in 3 - i:
							im.set_pixel(c[1] + i * c[3], c[2] + j * c[4], Color(0, 0, 0, 0))
		_:  # rocha
			rect(im, x0, y0, x1 - x0, fim_topo - y0, Color("8c7e70"))
			speckle(im, x0 + 1, y0 + 1, maxi(x1 - x0 - 2, 1), maxi(fim_topo - y0 - 4, 1), [Color("a39484"), Color("c0b2a0")], 10)
			if not n:
				rect(im, x0 + 2, y0 + 1, x1 - x0 - 4, 1, Color("b0a292"))
			if not s:
				for yy in range(face, y1):
					var t := float(yy - face) / float(maxi(y1 - face, 1))
					rect(im, x0, yy, x1 - x0, 1, Color("625649").lerp(Color("443b32"), t))
				for k in 2:
					var cx := ox + 4 + rng.randi_range(0, 8)
					rect(im, cx, face + 2, 1, rng.randi_range(3, h - 3), Color("3a322a"))
			# cantos expostos arredondados
			for c in [[not n and not w, x0, y0, 1, 1], [not n and not e, x1 - 1, y0, -1, 1],
					[not s and not w, x0, y1 - 1, 1, -1], [not s and not e, x1 - 1, y1 - 1, -1, -1]]:
				if c[0]:
					for i in 4:
						for j in 4 - i:
							im.set_pixel(c[1] + i * c[3], c[2] + j * c[4], Color(0, 0, 0, 0))
	# recorta o que vazou para fora do corpo (sacos desenhados em elipses)
	for yy in range(oy, base):
		for xx in range(ox, ox + Terreno.RELEVO_TILE.x):
			if xx < x0 or xx >= x1:
				im.set_pixel(xx, yy, Color(0, 0, 0, 0))
	outline(im, ox, oy, 16, th)
	if n:
		# vizinho de cima é do mesmo material: sem linha de contorno entre os dois
		for xx in range(ox, ox + 16):
			im.set_pixel(xx, topo - 1, Color(0, 0, 0, 0))
	# sombra projetada à direita (luz de cima à esquerda)
	if not e:
		var largura := mini(8, h / 2 + 2)
		for xx in largura:
			for yy in range(topo + 3 + xx, base - (0 if s else 2)):
				px(im, ox + 16 + xx, yy, C_SOMBRA)


## Atlas das bordas do chão (16×16, 16 máscaras × 3 linhas), camada "Bordas" (z −9):
## linha 0: franja da grama invadindo a areia (bits = lados com grama);
## linha 1: trincheira escorada em 3/4 — paredes de tábuas e estrado (bits = lados com trincheira);
## linha 2: terra escavada em volta da trincheira, com sacos no parapeito (bits = lados com trincheira).
func _gerar_bordas() -> void:
	var im := img(16 * 16, 16 * 3)
	var principal := rng
	rng = rng_relevo
	rng.seed = 5151
	for mask in 16:
		clip = Rect2i(mask * 16, 0, 16, 16)
		_franja_grama(im, mask * 16, 0, mask)
		clip = Rect2i(mask * 16, 16, 16, 16)
		_borda_trincheira(im, mask * 16, 16, mask)
		clip = Rect2i(mask * 16, 32, 16, 16)
		_aterro(im, mask * 16, 32, mask)
	clip = Rect2i()
	rng = principal
	salvar(im, "tiles/bordas.png")
	var tex := ImageTexture.create_from_image(im)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)
	for y in 3:
		for x in 16:
			src.create_tile(Vector2i(x, y))
	src.texture = load_png_resource("tiles/bordas.png")
	ResourceSaver.save(ts, OUT + "tiles/bordas_tileset.tres")


func _franja_grama(im: Image, ox: int, oy: int, mask: int) -> void:
	# para cada lado com grama, tufos de 1–4 px entram na areia a partir da borda
	var lados := [[1, Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], [2, Vector2i(0, 15), Vector2i(1, 0), Vector2i(0, -1)],
		[4, Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)], [8, Vector2i(15, 0), Vector2i(0, 1), Vector2i(-1, 0)]]
	for l in lados:
		if mask & l[0] == 0:
			continue
		var prof := rng.randi_range(1, 3)
		for i in 16:
			if rng.randf() < 0.35:
				prof = clampi(prof + rng.randi_range(-1, 1), 1, 4)
			var p: Vector2i = Vector2i(ox, oy) + l[1] + l[2] * i
			for k in prof:
				var q: Vector2i = p + l[3] * k
				px(im, q.x, q.y, C_GRAMA if rng.randf() < 0.7 else C_GRAMA2)
			if rng.randf() < 0.25:
				var q2: Vector2i = p + l[3] * prof
				px(im, q2.x, q2.y, C_GRAMA_CLARA)


func _borda_trincheira(im: Image, ox: int, oy: int, mask: int) -> void:
	var n := mask & 1 != 0
	var s := mask & 2 != 0
	var w := mask & 4 != 0
	var e := mask & 8 != 0
	var tabua := Color("6b4e2e")
	var tabua_esc := Color("5a4128")
	var linha := Color("2a1c10")
	# estrado de tábuas no fundo, no sentido da vala
	if (n or s) and not (w or e):
		for yy in range(0, 16, 3):
			rect(im, ox + 4, oy + yy, 8, 2, tabua)
			rect(im, ox + 4, oy + yy + 2, 8, 1, tabua_esc)
	else:
		for xx in range(0, 16, 3):
			rect(im, ox + xx, oy + 5, 2, 7, tabua)
			rect(im, ox + xx + 2, oy + 5, 1, 7, tabua_esc)
	# parede do fundo (norte) à vista, escorada com tábuas verticais
	if not n:
		for yy in 9:
			rect(im, ox, oy + yy, 16, 1, Color("8a6844").lerp(Color("3a2818"), yy / 8.0))
		for xx in range(0, 16, 4):
			rect(im, ox + xx, oy + 1, 1, 8, Color("3a2818"))
		rect(im, ox, oy + 1, 16, 1, Color("9c7044"))
		rect(im, ox + 1, oy, 2, 10, Color("5a3e24"))
		rect(im, ox, oy, 16, 1, linha)
		rect(im, ox, oy + 9, 16, 1, Color("1a1008", 0.6))
	# paredes laterais: oeste na sombra, leste iluminada, com travessas
	if not w:
		rect(im, ox, oy, 3, 16, Color("4a3420"))
		rect(im, ox, oy, 1, 16, linha)
		for yy in range(1, 16, 5):
			rect(im, ox + 1, oy + yy, 2, 1, tabua)
	if not e:
		rect(im, ox + 13, oy, 3, 16, Color("7a5a3a"))
		rect(im, ox + 15, oy, 1, 16, linha)
		for yy in range(1, 16, 5):
			rect(im, ox + 13, oy + yy, 2, 1, Color("9c7044"))
	# beirada da frente: a terra esconde um pouco do fundo
	if not s:
		rect(im, ox, oy + 13, 16, 1, Color("2a1c10", 0.6))
		rect(im, ox, oy + 14, 16, 2, Color("b38a52"))
		rect(im, ox, oy + 14, 16, 1, C_AREIA)


## Terra escavada amontoada fora da vala, encostada nos lados que têm vala (bits);
## com vala ao sul, o monte do fundo ganha uma fileira de sacos de areia (parapeito).
func _aterro(im: Image, ox: int, oy: int, mask: int) -> void:
	var terra := Color("8a6238")
	var clara := Color("b5844c")
	var esc := Color("5e4024")
	var sombra := Color(0, 0, 0, 0.25)
	if mask & 2:
		for xx in 16:
			var hh := 6 + int(1.6 * sin(xx * 0.7)) + (1 if xx % 5 == 0 else 0)
			rect(im, ox + xx, oy + 16 - hh, 1, hh, terra)
			px(im, ox + xx, oy + 16 - hh, clara)
			px(im, ox + xx, oy + 17 - hh, clara.lerp(terra, 0.5))
		for k in 2:
			var bx := ox + k * 8
			ellipse(im, bx + 4, oy + 10, 4.6, 3.2, Color("3a2e1a"))
			ellipse(im, bx + 4, oy + 9.5, 3.8, 2.5, C_SACO)
			ellipse(im, bx + 3, oy + 8.8, 1.8, 1.0, Color("dcc48e"))
			px(im, bx + 4, oy + 11, C_SACO_ESC)
	if mask & 1:
		for xx in 16:
			var hh := 4 + int(1.2 * sin(xx * 0.9))
			rect(im, ox + xx, oy, 1, hh, terra)
			px(im, ox + xx, oy + hh - 1, esc)
			px(im, ox + xx, oy + hh, sombra)
	if mask & 4:
		for yy in 16:
			var ww := 5 + int(1.2 * sin(yy * 0.8))
			rect(im, ox, oy + yy, ww, 1, terra)
			px(im, ox + ww - 1, oy + yy, esc)
			px(im, ox + ww, oy + yy, sombra)
	if mask & 8:
		for yy in 16:
			var ww := 5 + int(1.2 * sin(yy * 0.8))
			rect(im, ox + 16 - ww, oy + yy, ww, 1, terra)
			px(im, ox + 16 - ww, oy + yy, clara)


func _criar_tileset_relevo() -> void:
	var tex := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(OUT + "tiles/relevo.png")))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Terreno.RELEVO_TILE
	ts.add_source(src, 0)
	for y in Terreno.RELEVO.size():
		for x in 16:
			src.create_tile(Vector2i(x, y))
			var td := src.get_tile_data(Vector2i(x, y), 0)
			# alinha a célula (16×16 de baixo à esquerda do tile 24×48) com a célula do mapa
			td.texture_origin = Vector2i(-(Terreno.RELEVO_TILE.x - 16) / 2, (Terreno.RELEVO_TILE.y - 16) / 2)
			td.y_sort_origin = 8
	src.texture = load_png_resource("tiles/relevo.png")
	ResourceSaver.save(ts, OUT + "tiles/relevo_tileset.tres")


## Retorna a textura importada se já existir; senão uma ImageTexture que aponta ao caminho do PNG.
func load_png_resource(rel: String) -> Texture2D:
	var path := OUT + rel
	if ResourceLoader.exists(path):
		return load(path)
	var t := ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(path)))
	return t


# ================================================================ soldados
const ESTADOS := ["idle", "walk", "run", "crawl", "shoot", "dead"]
## Direções desenhadas: L, SE, S, NE, N (as outras espelham).
const DIRS := ["L", "SE", "S", "NE", "N"]
## Quadro do soldado em pé (3/4): o pé fica na base do quadro.
const QW := 16
const QH := 24

# Grades de pixel do soldado em pé (perspectiva 3/4). Já trazem o contorno ("o").
# h/H capacete, u/U uniforme, p/q mochila, k cinto, s/d pele, g arma, b bota, r sangue.
const TRONCO := {
	"S": ["....oooo....", "...oHHhho...", "..oHhhhhho..", "..ohhhhhho..", "..oooooooo..",
		"...osssso...", "...osddso...", "....oooo....", "..ouuuuuuo..", ".ouuukuuuuo.",
		".ouukuuuuuo.", ".osggggggso.", ".ouukuuuuuo.", ".ooukkkkuoo."],
	"SE": ["....oooo....", "...ohHHHo...", "..ohhhhHHo..", "..ohhhhhho..", "..oooooooo..",
		"....osssso..", "....ossdso..", "....ooooo...", "..ouuuuuuo..", ".opuuukuuuo.",
		".opuukuuuuo.", ".opuuussgggg", ".opuukuuuuo.", ".ooukkkkuoo."],
	"N": ["....oooo....", "...ohhHHo...", "..ohhhhhHo..", "..ohhhhhho..", "..oooooooo..",
		"...oUuuUo...", "...oUuuUo...", "..oooooooo..", "..oupppppo..", ".ouppppppuo.",
		".oupqppqpuo.", ".ouppppppuo.", ".ouppppppuo.", ".ooukkkkuoo."],
	"NE": ["....oooo....", "...ohhHHo...", "..ohhhhhHo..", "..ohhhhhho..", "..oooooooo..",
		"...oUuuUo...", "...oUuuUo...", "..oooooooo..", "..ouppppuo..", ".ouppppppuo.",
		".oupqppqpuog", ".ouppppppusg", ".ouppppppuog", ".ooukkkkuoo."],
	"L": ["......oooo......", ".....ohHHHo.....", "....ohhhhHHo....", "....ohhhhhhoo...",
		"....ooooooooo...", "......osssso....", "......ossdso....", "......ooooo.....",
		"....opuuuuo.....", "...oppuuuuo.....", "...oppuusggggo..", "...oppuuuso.....",
		"...ooppuuuo.....", "....okkkkko....."],
}
const PERNAS_FRENTE := {
	"parado": ["..ouuoouuo..", "..ouuoouuo..", "..oUUooUUo..", "..oUUooUUo..", "..obboobbo..", "..oooooooo.."],
	"passo": ["..ouuoouuo..", "..oUUoouuo..", "..oUUooUUo..", "..obbooUUo..", "..ooooobbo..", "......oooo.."],
}
const PERNAS_LADO := {
	"parado": ["....ouuuuo......", "....ouuuuo......", "....oUUUUo......", "....oUUUUo......",
		"....obbbbbo.....", "....ooooooo....."],
	"passo": ["....ouuoouo.....", "....ouuoouuo....", "...oUUo.oUUo....", "...oUUo..oUUo...",
		"..obbbo..obbbo..", "..ooooo..ooooo.."],
	"corrida": ["...ouuo.ouuo....", "..ouuo...ouuo...", "..oUUo...oUUo...", ".oUUo.....oUUo..",
		".obbbo....obbbo.", ".ooooo....ooooo."],
}
const RASTEJA := {
	"L": ["..........oooo..", ".........ohhHHo.", ".ooooooooohhhhoo", "obUUuupppuuoossg",
		"obUUuupppuuooooo", ".oooooooooooooo."],
	"S": ["......oooo......", ".....obUUbo.....", ".....ouppuo.....", "....oupppuuo....",
		"....ouppppuo....", "...osoooooooso..", "...oshhHHhhso...", "....oooooooo...."],
	"N": ["....oooooooo....", "...oshhhhhhso...", "...osoooooooso..", "....ouppppuo....",
		"....ouppppuo....", ".....ouppuo.....", ".....obUUbo.....", "......oooo......"],
}
const MORTO := ["...rrrr.........", ".oooooooooooooo.", "obbUUuuuuuuohhHo", "obbUUuuuussohhho",
	".oooooooooooooo.", "...rrrrrr..ggggo"]
## Ponto da boca da arma por direção (no quadro), para o clarão do tiro.
const BOCA := {"L": Vector2i(14, 13), "SE": Vector2i(15, 14), "S": Vector2i(8, 19), "NE": Vector2i(14, 9), "N": Vector2i(12, 7)}


func gerar_soldado(nome: String, pal: Dictionary) -> void:
	var im := img(QW * DIRS.size() * 4, QH * ESTADOS.size())
	for s in ESTADOS.size():
		for d in DIRS.size():
			for f in 4:
				_desenhar_soldado(im, (d * 4 + f) * QW, s * QH, DIRS[d], ESTADOS[s], f, pal)
	salvar(im, "sprites/soldados/%s.png" % nome)


func _cores_soldado(pal: Dictionary) -> Dictionary:
	return {"o": C_CONTORNO, "h": pal.capacete, "H": pal.capacete_claro, "u": pal.uniforme,
		"U": pal.uniforme_esc, "p": pal.mochila, "q": pal.mochila.darkened(0.25), "k": pal.mochila.darkened(0.4),
		"s": C_PELE, "d": C_PELE.darkened(0.2), "g": pal.get("arma", C_ARMA), "b": Color("2a2420"), "r": C_SANGUE}


## Copia uma grade de caracteres para a imagem; espelhar inverte cada linha.
func _grade(im: Image, ox: int, oy: int, grade: Array, cores: Dictionary, espelhar: bool = false) -> void:
	for r in grade.size():
		var linha: String = grade[r]
		for c in linha.length():
			var ch: String = linha[linha.length() - 1 - c] if espelhar else linha[c]
			if ch != ".":
				px(im, ox + c, oy + r, cores[ch])


## Soldado em pé visto em 3/4: tronco (14 linhas) + pernas (6 linhas), pé na linha 22 do quadro.
func _desenhar_soldado(im: Image, ox: int, oy: int, dir: String, estado: String, f: int, pal: Dictionary) -> void:
	var cores := _cores_soldado(pal)
	var lado := dir == "L"
	if estado == "dead":
		_grade(im, ox, oy + QH - 7, MORTO, cores)
		return
	ellipse(im, ox + QW / 2.0 + 0.5, oy + 22.5, 5.5, 1.6, C_SOMBRA)
	if estado == "crawl":
		var g: Array = RASTEJA["L"] if dir in ["L", "SE", "NE"] else RASTEJA[dir]
		var grade := g.duplicate()
		if f % 2 == 1 and grade.size() == 6:
			# braços e pernas alternam: troca as duas linhas do corpo
			var t: String = grade[3]
			grade[3] = grade[4]
			grade[4] = t
		_grade(im, ox, oy + QH - 1 - grade.size(), grade, cores)
		return
	var tronco: Array = TRONCO[dir]
	var pernas: Array
	if lado:
		match estado:
			"walk": pernas = PERNAS_LADO.passo if f % 2 == 1 else PERNAS_LADO.parado
			"run": pernas = PERNAS_LADO.corrida if f % 2 == 1 else PERNAS_LADO.passo
			_: pernas = PERNAS_LADO.parado
	else:
		pernas = PERNAS_FRENTE.parado
	var espelhar_pernas := false
	if not lado and estado in ["walk", "run"] and f % 2 == 1:
		pernas = PERNAS_FRENTE.passo
		espelhar_pernas = f == 3
	var bob := 0
	if estado == "run" and f % 2 == 1:
		bob = -1
	elif estado == "idle" and f >= 2:
		bob = 1
	var tw: int = tronco[0].length()
	var pw: int = pernas[0].length()
	var topo := oy + 3
	_grade(im, ox + (QW - pw) / 2, topo + 14, pernas, cores, espelhar_pernas)
	_grade(im, ox + (QW - tw) / 2, topo + bob, tronco, cores)
	if estado == "shoot":
		var b: Vector2i = BOCA[dir]
		if dir == "S":
			rect(im, ox + 7, topo + 11, 2, 5, C_ARMA)
		if f == 0:
			ellipse(im, ox + b.x + 0.5, oy + b.y + 0.5, 1.4, 1.4, Color("ffe680"))
			px(im, ox + b.x, oy + b.y, Color("fff6c0"))


# ================================================================ objetos
func gerar_objetos() -> void:
	_radar()
	_bunker()
	_ninho()
	_torre()
	_mina()
	_arbusto()
	_capsula()
	_paraquedas()
	_helicoptero()
	_arame()
	_placa()
	_alvo()
	_projeteis()
	_aviao()
	# Deserto 2 a 4: sequência própria, os objetos acima não mudam
	var principal := rng
	rng = rng_deserto
	rng.seed = 7070
	_palmeira()
	_tenda()
	_pasta()
	_cela()
	_tanque()
	_jipe()
	# Ártico: sequência própria
	rng = rng_artico
	rng.seed = 8282
	_pinheiro()
	_pegada()
	_estacao()
	_aviao_pista()
	_gerador()
	# Floresta: sequência própria
	rng = rng_floresta
	rng.seed = 9292
	_tronco()
	_copa()
	_casa()
	_ponte_partida()
	_tanque_combustivel()
	rng = principal


# ================================================================ floresta
const C_FOLHA := Color("2f4a24")
const C_FOLHA_ESC := Color("22381a")
const C_FOLHA_CLARA := Color("4a6e32")
const C_RIO := Color("2a5a5e")


## Linha 3 do atlas: chão de mata, rio, vau e ponte (sequência própria).
func _terreno_floresta(im: Image) -> void:
	var principal := rng
	rng = rng_floresta
	rng.seed = 9090
	# chão de folhas secas sob as copas
	var o := Terreno.MATA * 16
	rect(im, o.x, o.y, 16, 16, Color("4e4a2c"))
	speckle(im, o.x, o.y, 16, 16, [Color("6a5a32"), Color("3a3a22"), Color("5a6a34")], 40)
	o = Terreno.MATA2 * 16
	rect(im, o.x, o.y, 16, 16, Color("4a462a"))
	speckle(im, o.x, o.y, 16, 16, [Color("6a5a32"), Color("3a3a22")], 30)
	for k in 2:
		var ry := o.y + rng.randi_range(3, 12)
		for x in 16:
			px(im, o.x + x, ry + int(sin(x * 0.6 + k) * 1.5), Color("5e4630"))
	# rio fundo: verde-azulado escuro com reflexos
	o = Terreno.RIO * 16
	rect(im, o.x, o.y, 16, 16, C_RIO)
	speckle(im, o.x, o.y, 16, 16, [Color("24505a"), Color("306a6c")], 20)
	for i in 3:
		rect(im, o.x + rng.randi_range(1, 10), o.y + rng.randi_range(2, 14), rng.randi_range(3, 5), 1, Color("5a9a98"))
	# vau: fundo de areia molhada sob uma lâmina d'água, com pedras chatas para pisar
	# (bem diferente do rio fundo e da ponte de tábuas: lê-se como passagem)
	o = Terreno.VAU * 16
	rect(im, o.x, o.y, 16, 16, Color("8c8456"))
	speckle(im, o.x, o.y, 16, 16, [Color("9a9264"), Color("7a7448"), Color("86906a")], 30)
	for i in 2:
		rect(im, o.x + rng.randi_range(0, 9), o.y + rng.randi_range(1, 14), rng.randi_range(4, 6), 1, Color("b8d0c4"))
	for st in [Vector2i(1, 2), Vector2i(9, 8)]:
		var sx: int = o.x + st.x + rng.randi_range(0, 1)
		var sy: int = o.y + st.y + rng.randi_range(0, 1)
		rect(im, sx, sy + 1, 6, 4, Color("3e3a2c"))
		rect(im, sx + 1, sy, 4, 6, Color("3e3a2c"))
		rect(im, sx + 1, sy + 1, 4, 4, Color("b4ae98"))
		rect(im, sx + 1, sy + 1, 4, 1, Color("d4d0bc"))
		rect(im, sx + 1, sy + 4, 4, 1, Color("8a846e"))
	# ponte: tábuas no sentido norte-sul (atravessada de leste a oeste)
	o = Terreno.PONTE * 16
	rect(im, o.x, o.y, 16, 16, Color("8a6440"))
	for x in range(0, 16, 4):
		rect(im, o.x + x, o.y, 1, 16, Color("5a4028"))
		rect(im, o.x + x + 1, o.y, 1, 16, Color("a07a50"))
	for i in 3:
		px(im, o.x + rng.randi_range(0, 15), o.y + rng.randi_range(0, 15), Color("4a3420"))
	rng = principal


## Tronco 16×24 da árvore de copa; pé em (8, 22). A copa vem de copa.png, desenhada por cima.
func _tronco() -> void:
	var im := img(16, 24)
	ellipse(im, 9, 22, 6, 2, C_SOMBRA)
	rect(im, 6, 2, 5, 21, Color("5a4028"))
	rect(im, 6, 2, 1, 21, Color("3e2c1a"))
	rect(im, 9, 2, 1, 21, Color("7a5a3a"))
	for i in 4:
		px(im, 7 + rng.randi_range(0, 2), 4 + rng.randi_range(0, 16), Color("3e2c1a"))
	rect(im, 4, 21, 2, 2, Color("5a4028"))
	rect(im, 11, 21, 2, 2, Color("5a4028"))
	outline(im, 0, 0, 16, 24)
	salvar(im, "sprites/objetos/tronco.png")


## Copa da mata: 4 quadros 64×64 opacos que se repetem sem emenda (folhagem contínua vista de cima).
func _copa() -> void:
	var im := img(256, 64)
	for fr in 4:
		var o := fr * 64
		clip = Rect2i(o, 0, 64, 64)
		rect(im, o, 0, 64, 64, C_FOLHA)
		# tufos que dão a volta nas bordas (o quadro se repete sem emenda)
		for i in 26:
			var cx := rng.randf_range(0, 64)
			var cy := rng.randf_range(0, 64)
			var r := rng.randf_range(5, 10)
			for dx in [-64, 0, 64]:
				for dy in [-64, 0, 64]:
					ellipse(im, o + cx + dx + 1, cy + dy + 2, r, r * 0.85, C_FOLHA_ESC)
					ellipse(im, o + cx + dx, cy + dy, r * 0.9, r * 0.75, C_FOLHA)
					ellipse(im, o + cx + dx - r * 0.3, cy + dy - r * 0.3, r * 0.45, r * 0.35, C_FOLHA_CLARA)
		speckle(im, o, 0, 64, 64, [C_FOLHA_CLARA, C_FOLHA_ESC, Color("5a7a3a")], 160)
	clip = Rect2i()
	salvar(im, "sprites/objetos/copa.png")


## Casas do vilarejo: 3 quadros 64×64 em 3/4 (telhado em duas águas, parede da frente com porta); base em y 60.
func _casa() -> void:
	var im := img(192, 64)
	var paredes := [Color("c8b89a"), Color("b8a080"), Color("d0c0a8")]
	var telhados := [Color("9a3a28"), Color("6a4a30"), Color("7a5a48")]
	for fr in 3:
		var o := fr * 64
		var par: Color = paredes[fr]
		var tel: Color = telhados[fr]
		ellipse(im, o + 34, 60, 28, 4, C_SOMBRA)
		# parede da frente
		rect(im, o + 6, 32, 52, 28, par)
		rect(im, o + 6, 58, 52, 2, par.darkened(0.3))
		speckle(im, o + 6, 32, 52, 26, [par.darkened(0.12), par.lightened(0.1)], 30)
		# porta e janelas
		rect(im, o + 27, 42, 10, 18, Color("4a3020"))
		rect(im, o + 27, 42, 10, 1, Color("2a1a10"))
		px(im, o + 35, 51, Color("c8a040"))
		for wx in [12, 44]:
			rect(im, o + wx, 40, 8, 8, Color("3a4a5a"))
			rect(im, o + wx + 3, 40, 2, 8, par.darkened(0.3))
			rect(im, o + wx, 43, 8, 2, par.darkened(0.3))
		# telhado em duas águas visto de cima: metade de trás clara, da frente escura
		rect(im, o + 2, 4, 60, 14, tel.lightened(0.15))
		rect(im, o + 2, 18, 60, 14, tel)
		rect(im, o + 2, 17, 60, 1, tel.lightened(0.35))
		for y in range(6, 32, 3):
			rect(im, o + 2, y, 60, 1, tel.darkened(0.15))
		rect(im, o + 2, 31, 60, 1, tel.darkened(0.4))
		# chaminé
		rect(im, o + 44 - fr * 10, 2, 6, 10, Color("8a7a6a"))
		rect(im, o + 44 - fr * 10, 2, 6, 1, Color("5a4a3a"))
		outline(im, o, 0, 64, 64)
	salvar(im, "sprites/objetos/casa.png")


## Cabeceira da ponte partida 16×16: tábuas quebradas sobre a água (fundo transparente).
func _ponte_partida() -> void:
	var im := img(16, 16)
	for x in range(1, 15, 4):
		var comp := rng.randi_range(5, 12)
		rect(im, x, 0, 3, comp, Color("8a6440"))
		rect(im, x, 0, 1, comp, Color("5a4028"))
		px(im, x + 1, comp, Color("3a2a1a"))
		px(im, x + 2, comp - 1, Color("3a2a1a"))
	speckle(im, 0, 0, 16, 10, [Color("2a2420")], 10)
	outline(im, 0, 0, 16, 16)
	salvar(im, "sprites/objetos/ponte_partida.png")


## Tanque de combustível do depósito: 2 quadros 32×40 (intacto, destruído), moldura do radar.
## Cilindro deitado verde-oliva, com escada e faixa de perigo.
func _tanque_combustivel() -> void:
	var im := img(64, 40)
	for fr in 2:
		var o := fr * 32
		ellipse(im, o + 18, 36, 15, 4, C_SOMBRA)
		if fr == 0:
			for y in range(14, 34):
				var t := absf(y - 22.0) / 12.0
				rect(im, o + 3, y, 26, 1, Color("6a7a4a").lerp(Color("3e4a2a"), t))
			ellipse(im, o + 4, 24, 3, 10, Color("7a8a5a"))
			rect(im, o + 3, 14, 26, 1, Color("8a9a6a"))
			for x in range(8, 26, 6):
				rect(im, o + x, 22, 3, 3, Color("d9b030"))
				rect(im, o + x + 3, 22, 3, 3, Color("2a2a2a"))
			rect(im, o + 22, 8, 2, 7, Color("4a4e54"))
			rect(im, o + 21, 8, 4, 1, Color("2a2a2a"))
			for y in range(16, 33, 3):
				rect(im, o + 26, y, 3, 1, Color("3a3e44"))
			rect(im, o + 5, 33, 3, 3, Color("4a4e54"))
			rect(im, o + 24, 33, 3, 3, Color("4a4e54"))
		else:
			ellipse(im, o + 16, 30, 14, 6, Color("2a2420"))
			rect(im, o + 4, 22, 10, 8, Color("3e4a2a"))
			rect(im, o + 18, 24, 9, 6, Color("2e3a20"))
			for i in 8:
				rect(im, o + 4 + rng.randi_range(0, 22), 18 + rng.randi_range(0, 14), rng.randi_range(2, 5), 2, Color("5a5048"))
			speckle(im, o + 3, 14, 26, 22, [Color("1e1a16"), Color("8a3a20"), Color("c06020")], 50)
		outline(im, o, 0, 32, 40)
	salvar(im, "sprites/objetos/tanque_combustivel.png")


## Sons da Floresta: braçada na água e grito do civil (sequência própria).
func gerar_sons_floresta() -> void:
	var antigo := rng
	rng = rng_floresta
	rng.seed = 9393
	# braçada: chiado de água que sobe e desce
	var n := int(SR * 0.35)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp = lerpf(lp, _ruido(), 0.25)
		var env := sin(PI * t / 0.35)
		a[i] = lp * env * env * 0.6 + sin(TAU * 180.0 * t) * exp(-t * 20.0) * 0.15
	_wav(a, "sfx/bracada.wav", false)
	# grito: vogal aguda com vibrato, curta
	n = int(SR * 0.5)
	a = PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / SR
		var freq := 620.0 + 140.0 * (1.0 - t / 0.5) + 18.0 * sin(TAU * 7.0 * t)
		fase += TAU * freq / SR
		var env := minf(t / 0.03, 1.0) * exp(-maxf(t - 0.3, 0.0) * 12.0)
		var voz := sin(fase) * 0.6 + sin(fase * 2.0) * 0.25 + sin(fase * 3.0) * 0.12
		a[i] = (voz + _ruido() * 0.05) * env * 0.5
	_wav(a, "sfx/grito.wav", false)
	rng = antigo



func _radar() -> void:
	# 2 quadros 32×40 (intacto, destruído). A base do desenho é a borda de baixo
	# da área de colisão (24×24 centrada no nó): offset do sprite = -8.
	var im := img(64, 40)
	for fr in 2:
		var o := fr * 32
		ellipse(im, o + 20, 36, 14, 4, C_SOMBRA)
		# laje de concreto: topo 24×24 erguido 4 px, face de 4 px
		rect(im, o + 4, 12, 24, 24, Color("a4a49a"))
		rect(im, o + 4, 12, 24, 2, Color("c0c0b6"))
		rect(im, o + 4, 36, 24, 4, Color("7e7e74"))
		rect(im, o + 4, 36, 24, 1, Color("5e5e58"))
		if fr == 0:
			# poste e antena parabólica inclinada para cima
			rect(im, o + 15, 10, 2, 16, Color("6c7076"))
			rect(im, o + 12, 24, 8, 3, Color("4a4e54"))
			ellipse(im, o + 16, 8, 11, 7, Color("8a8e94"))
			ellipse(im, o + 16, 7, 10, 6, Color("c8ccd0"))
			ellipse(im, o + 16, 6, 7, 4, Color("e6eaee"))
			ellipse(im, o + 16, 6, 1.5, 1.5, Color("6c7076"))
			px(im, o + 16, 1, Color("ff4030"))
			rect(im, o + 16, 2, 1, 4, Color("6c7076"))
		else:
			ellipse(im, o + 16, 24, 9, 6, Color("2a2420"))
			rect(im, o + 14, 16, 2, 9, Color("4a4e54"))
			for i in 7:
				rect(im, o + 8 + rng.randi_range(0, 14), 18 + rng.randi_range(0, 12), 3, 2, Color("8a8e94"))
			speckle(im, o + 6, 14, 20, 20, [Color("3a3430"), Color("1e1a16")], 30)
		outline(im, o, 0, 32, 40)
	salvar(im, "sprites/objetos/radar.png")


func _bunker() -> void:
	# 6 quadros 40×36: S, N, L (O é L espelhado) × intacto/destruído. Área de colisão
	# 26×18 centrada no nó; base do desenho = borda de baixo dela (linha 35).
	var im := img(240, 36)
	var dirs := ["S", "N", "L"]
	for di in 3:
		for fr in 2:
			var o := (di * 2 + fr) * 40
			var x0 := o + 7
			ellipse(im, o + 24, 33, 16, 4, C_SOMBRA)
			if fr == 0:
				# topo com terra por cima e face de concreto (14 px)
				rect(im, x0, 3, 26, 19, Color("a4a49a"))
				ellipse(im, x0 + 13, 11, 10, 6, Color("b3966a"))
				for i in 10:
					px(im, x0 + 3 + rng.randi_range(0, 20), 5 + rng.randi_range(0, 13), Color("8f774a"))
				rect(im, x0, 3, 26, 1, Color("c0c0b6"))
				rect(im, x0, 21, 26, 14, Color("7e7e74"))
				rect(im, x0, 21, 26, 2, Color("5e5e58"))
				rect(im, x0, 33, 26, 2, Color("5e5e58"))
				match dirs[di]:
					"S":
						rect(im, x0 + 5, 25, 16, 4, Color("141414"))
						rect(im, x0 + 5, 29, 16, 1, Color("9a9a90"))
						rect(im, x0 + 12, 27, 3, 4, C_ARMA)
					"N":
						# entrada nos fundos: só a porta baixa na face da frente
						rect(im, x0 + 10, 25, 6, 8, Color("3a3430"))
						rect(im, x0 + 10, 25, 6, 1, Color("5e5e58"))
					"L":
						rect(im, x0 + 18, 25, 8, 4, Color("141414"))
						rect(im, x0 + 24, 26, 5, 2, C_ARMA)
			else:
				ellipse(im, x0 + 13, 22, 14, 11, Color("6e6e66"))
				ellipse(im, x0 + 13, 20, 10, 7, Color("2a2420"))
				for i in 8:
					rect(im, x0 + rng.randi_range(0, 22), 14 + rng.randi_range(0, 18), rng.randi_range(2, 5), 2, Color("9a9a90"))
				speckle(im, x0 + 2, 12, 22, 20, [Color("1e1a16"), Color("4a4a44")], 40)
			outline(im, o, 0, 40, 36)
	salvar(im, "sprites/objetos/bunker.png")


func _ninho() -> void:
	# 6 quadros 32×28: S, N, L (O é L espelhado) × intacto/destruído. Anel de sacos
	# em volta do atirador; área de colisão 18×18 centrada no nó, base na linha 27.
	var im := img(192, 28)
	var dirs := ["S", "N", "L"]
	for di in 3:
		for fr in 2:
			var o := (di * 2 + fr) * 32
			var cx := o + 15
			ellipse(im, cx + 3, 25, 14, 3.5, C_SOMBRA)
			if fr == 1:
				for i in 9:
					ellipse(im, cx - 10 + rng.randi_range(0, 20), 16 + rng.randi_range(0, 9), 3.5, 2.2, C_SACO_ESC)
				ellipse(im, cx, 18, 5, 3, Color("2a2420"))
				speckle(im, cx - 10, 12, 20, 14, [Color("1e1a16")], 20)
				outline(im, o, 0, 32, 28)
				continue
			# metade de trás do anel
			for i in 7:
				var a := PI + i * PI / 6.0
				ellipse(im, cx + cos(a) * 11, 17 + sin(a) * 5, 4, 2.6, C_SACO_ESC)
				ellipse(im, cx + cos(a) * 11, 16 + sin(a) * 5, 3.4, 2.0, C_SACO)
			# atirador agachado (capacete vermelho do inimigo) e metralhadora
			var cap: Color = INIMIGO.capacete
			match dirs[di]:
				"S":
					ellipse(im, cx, 12, 4, 3.5, INIMIGO.uniforme)
					ellipse(im, cx, 7, 3.2, 2.8, cap)
					ellipse(im, cx, 9.5, 2, 1.2, C_PELE)
					rect(im, cx - 1, 13, 2, 11, C_ARMA)
				"N":
					rect(im, cx - 1, 1, 2, 9, C_ARMA)
					ellipse(im, cx, 12, 4, 3.5, INIMIGO.uniforme)
					ellipse(im, cx, 8, 3.2, 2.8, cap)
				"L":
					ellipse(im, cx - 2, 12, 4, 3.5, INIMIGO.uniforme)
					ellipse(im, cx - 2, 7, 3.2, 2.8, cap)
					px(im, cx, 9, C_PELE)
					rect(im, cx, 12, 14, 2, C_ARMA)
			# metade da frente, duas fileiras
			for i in 7:
				var a := i * PI / 6.0
				for k in 2:
					ellipse(im, cx + cos(a) * 12, 23 + sin(a) * 2 - k * 3, 4, 2.6, C_SACO_ESC)
					ellipse(im, cx + cos(a) * 12, 22 + sin(a) * 2 - k * 3, 3.4, 2.0, C_SACO)
			if dirs[di] == "S":
				rect(im, cx - 1, 20, 2, 5, C_ARMA)
			outline(im, o, 0, 32, 28)
	salvar(im, "sprites/objetos/ninho.png")


func _torre() -> void:
	# 2 quadros 40×64 (intacta, destruída), sem o guarda. O nó fica em (20, 56) do
	# quadro; o guarda pisa 30 px acima do nó (y 26), em cima do assoalho.
	var im := img(80, 64)
	var madeira := Color("7a5634")
	var clara := Color("9c7044")
	var esc := Color("5a3e24")
	for fr in 2:
		var o := fr * 40
		ellipse(im, o + 26, 58, 16, 5, C_SOMBRA)
		if fr == 0:
			# pernas de trás, travessas em X, pernas da frente
			for x in [o + 8, o + 30]:
				rect(im, x, 24, 2, 30, esc)
			for i in 24:
				px(im, o + 9 + int(i * 22.0 / 24.0), 32 + i, esc)
				px(im, o + 31 - int(i * 22.0 / 24.0), 32 + i, esc)
			for x in [o + 5, o + 33]:
				rect(im, x, 30, 3, 30, madeira)
			# assoalho: topo e face
			rect(im, o + 2, 18, 36, 9, clara)
			for i in 3:
				rect(im, o + 2, 19 + i * 3, 36, 1, madeira)
			rect(im, o + 2, 27, 36, 5, madeira)
			rect(im, o + 2, 31, 36, 1, esc)
			# guarda-corpo do fundo e postes
			rect(im, o + 2, 9, 36, 2, clara)
			for x in [o + 2, o + 36]:
				rect(im, x, 9, 2, 18, madeira)
			# telhado leve
			rect(im, o + 0, 2, 40, 5, Color("6b5433"))
			rect(im, o + 0, 2, 40, 1, Color("8a6d44"))
			for x in [o + 3, o + 35]:
				rect(im, x, 7, 2, 4, esc)
		else:
			for i in 9:
				rect(im, o + 2 + rng.randi_range(0, 30), 40 + rng.randi_range(0, 16), rng.randi_range(5, 10), 2, madeira)
			rect(im, o + 6, 34, 3, 24, madeira)
			speckle(im, o + 2, 36, 36, 24, [Color("2a2420")], 30)
		outline(im, o, 0, 40, 64)
	salvar(im, "sprites/objetos/torre.png")


func _mina() -> void:
	var im := img(16, 8)
	ellipse(im, 4, 4, 2.6, 2.6, Color("4a4a40", 0.5))
	ellipse(im, 12, 4, 2.6, 2.6, Color("4a4a40"))
	px(im, 12, 4, Color("c03020"))
	salvar(im, "sprites/objetos/mina.png")


func _arbusto() -> void:
	# 3 variantes 20×24, base do arbusto na linha 22 (pé do desenho no nó)
	var im := img(60, 24)
	var tons := [Color("3a5c22"), Color("547d33"), Color("7aa64c")]
	for v in 3:
		var o := v * 20
		ellipse(im, o + 12, 21.5, 8, 2.5, C_SOMBRA)
		for i in 5:
			ellipse(im, o + 10 + rng.randf_range(-4, 4), 17 + rng.randf_range(-2, 2), rng.randf_range(3.5, 5), rng.randf_range(3, 4), tons[0])
		for i in 5:
			ellipse(im, o + 10 + rng.randf_range(-4, 4), 12 + rng.randf_range(-3, 2), rng.randf_range(3, 4.5), rng.randf_range(2.5, 4), tons[1])
		for i in 3:
			ellipse(im, o + 9 + rng.randf_range(-3, 3), 8 + rng.randf_range(-2, 2), rng.randf_range(1.5, 2.5), rng.randf_range(1.5, 2), tons[2])
		for i in 6:
			px(im, o + 10 + rng.randi_range(-5, 5), 6 + rng.randi_range(0, 12), Color("8cc152"))
		outline(im, o, 0, 20, 24)
	salvar(im, "sprites/objetos/arbusto.png")


func _capsula() -> void:
	# caixa 12×16 em 3/4: topo, face com faixa amarela, sombra
	var im := img(12, 16)
	ellipse(im, 7, 14, 6, 2, C_SOMBRA)
	rect(im, 1, 3, 10, 5, Color("6e8240"))
	rect(im, 1, 3, 10, 1, Color("86994e"))
	rect(im, 1, 8, 10, 6, Color("4a5a2a"))
	rect(im, 1, 10, 10, 2, Color("d9c040"))
	rect(im, 5, 3, 2, 5, Color("3a4620"))
	outline(im, 0, 0, 12, 16)
	salvar(im, "sprites/objetos/capsula.png")


func _paraquedas() -> void:
	var im := img(32, 32)
	ellipse(im, 16, 16, 14, 14, Color("6c7a4a"))
	for i in 8:
		var a := i * TAU / 8.0
		for r in range(3, 14):
			px(im, 16 + int(cos(a) * r), 16 + int(sin(a) * r), Color("525e36"))
	ellipse(im, 16, 16, 3, 3, Color("8a9862"))
	outline(im, 0, 0, 32, 32)
	salvar(im, "sprites/objetos/paraquedas.png")


func _helicoptero() -> void:
	var im := img(96, 48)
	var casco := Color("4a5a3a")
	var casco_claro := Color("62744c")
	for fr in 2:
		var o := fr * 48
		ellipse(im, o + 26, 26, 12, 7, C_SOMBRA)
		rect(im, o + 6, 22, 18, 3, casco)
		rect(im, o + 4, 19, 3, 9, casco)
		ellipse(im, o + 28, 23, 11, 7, casco)
		ellipse(im, o + 30, 22, 7, 4, casco_claro)
		ellipse(im, o + 36, 23, 3, 4, Color("8fb0c0"))
		rect(im, o + 20, 31, 18, 1, Color("2b2b2b"))
		rect(im, o + 20, 15, 18, 1, Color("2b2b2b"))
		outline(im, o, 0, 48, 48)
		var base := fr * PI / 4.0
		for k in 2:
			var a := base + k * PI / 2.0
			for r in range(-20, 21):
				px(im, o + 28 + int(cos(a) * r), 23 + int(sin(a) * r), Color(0.1, 0.1, 0.1, 0.75))
		ellipse(im, o + 28, 23, 1.5, 1.5, Color("1e1e1e"))
	salvar(im, "sprites/objetos/helicoptero.png")


## Transporte bimotor visto de cima, nariz para a direita (+x). A sombra é feita no jogo.
func _aviao() -> void:
	var im := img(64, 64)
	var casco := Color("56653f")
	var casco_claro := Color("6e7f52")
	var casco_esc := Color("414d2f")
	# asa reta atravessando o meio
	rect(im, 28, 3, 9, 58, casco_esc)
	rect(im, 29, 3, 7, 58, casco)
	rect(im, 30, 3, 2, 58, casco_claro)
	# empenagem
	rect(im, 6, 21, 7, 22, casco_esc)
	rect(im, 7, 22, 5, 20, casco)
	# fuselagem
	ellipse(im, 32, 32, 27, 5, casco_esc)
	ellipse(im, 32, 31, 26, 4, casco)
	rect(im, 10, 30, 44, 2, casco_claro)
	# motores e hélices
	for ey in [17, 47]:
		ellipse(im, 37, ey, 7, 3, casco_esc)
		ellipse(im, 37, ey - 1, 6, 2, Color("7c7c72"))
		for k in range(-6, 7):
			px(im, 45, ey + k, Color(0.1, 0.1, 0.1, 0.8))
	# cabine
	ellipse(im, 52, 31, 3, 2, Color("8fb0c0"))
	px(im, 53, 30, Color("c8dde6"))
	outline(im, 0, 0, 64, 64)
	salvar(im, "sprites/objetos/aviao.png")


func _arame() -> void:
	# ladrilho 16×16 da cerca: estaca com altura e rolos de arame em 3/4
	var im := img(16, 16)
	var metal := Color("8a8a8a")
	rect(im, 1, 2, 2, 13, Color("6b4e2e"))
	rect(im, 1, 2, 1, 13, Color("8a6a46"))
	for k in 2:
		var y0 := 6 + k * 5
		for x in 16:
			px(im, x, y0 + int(round(sin(x * 0.8 + k) * 1.5)), metal)
		for x in range(2, 16, 4):
			px(im, x, y0 - 1, Color("c0c0c0"))
			px(im, x, y0 + 1, Color("5a5a5a"))
	for x in range(0, 16, 2):
		px(im, x, 15, Color(0, 0, 0, 0.2))
	salvar(im, "sprites/objetos/arame.png")


func _placa() -> void:
	# placa 16×20 em pé: poste e tábua com face
	var im := img(16, 20)
	ellipse(im, 9, 18, 4, 1.5, C_SOMBRA)
	rect(im, 7, 9, 2, 10, Color("6b4e2e"))
	rect(im, 2, 1, 12, 9, Color("9c7044"))
	rect(im, 3, 2, 10, 6, Color("c89a60"))
	for i in 3:
		rect(im, 4, 3 + i * 2, 8 - i * 2, 1, Color("6b4e2e"))
	rect(im, 2, 9, 12, 1, Color("6b4e2e"))
	outline(im, 0, 0, 16, 20)
	salvar(im, "sprites/objetos/placa.png")


func _alvo() -> void:
	# 2 quadros 16×20: alvo em pé (cavalete) e derrubado no chão
	var im := img(32, 20)
	ellipse(im, 9, 18, 5, 1.5, C_SOMBRA)
	rect(im, 4, 12, 2, 7, Color("6b4e2e"))
	rect(im, 10, 12, 2, 7, Color("6b4e2e"))
	ellipse(im, 8, 8, 6, 6, Color("e8e0d0"))
	ellipse(im, 8, 8, 4, 4, Color("c03020"))
	ellipse(im, 8, 8, 2, 2, Color("e8e0d0"))
	px(im, 8, 8, Color("c03020"))
	ellipse(im, 24, 16, 6, 2.5, Color("e8e0d0"))
	ellipse(im, 24, 16, 4, 1.6, Color("c03020"))
	rect(im, 18, 18, 12, 1, Color("9c7044"))
	outline(im, 0, 0, 16, 20)
	outline(im, 16, 0, 16, 20)
	salvar(im, "sprites/objetos/alvo.png")


func _projeteis() -> void:
	var im := img(40, 8)
	rect(im, 2, 3, 3, 2, Color("ffe680"))             # bala
	px(im, 5, 3, Color("fff6c0"))
	ellipse(im, 12, 4, 2.2, 2.2, Color("3f5527"))      # granada
	px(im, 12, 2, Color("8a8a8a"))
	rect(im, 17, 2, 6, 4, Color("4a3a2a"))             # bomba (aceso)
	px(im, 22, 2, Color("ff3020"))
	rect(im, 25, 2, 6, 4, Color("4a3a2a"))             # bomba (apagado)
	rect(im, 32, 3, 6, 2, Color("5a6a3a"))             # foguete
	px(im, 38, 3, Color("c03020"))
	px(im, 38, 4, Color("c03020"))
	outline(im, 0, 0, 40, 8)
	salvar(im, "sprites/objetos/projeteis.png")


# ================================================================ deserto 2 a 4
## Palmeira 32×48: pé do tronco em (16, 44).
## Pinheiro 32×48 com neve nos galhos; pé do tronco em (16, 44), como a palmeira.
func _pinheiro() -> void:
	var im := img(32, 48)
	ellipse(im, 19, 44, 9, 2.5, C_SOMBRA)
	rect(im, 15, 36, 3, 9, Color("6b4e2e"))
	rect(im, 15, 36, 1, 9, Color("4a3420"))
	var verde := Color("2f5a3c")
	var verde_esc := Color("23452e")
	# quatro andares de galhos, do mais largo (embaixo) ao topo
	for k in 4:
		var base := 38 - k * 8
		var meia := 12 - k * 2.5
		for row in 11:
			var y := base - row
			var w := meia * (1.0 - row / 11.0)
			if w < 0.5:
				continue
			rect(im, int(16 - w), y, int(2 * w) + 1, 1, verde)
			px(im, int(16 + w), y, verde_esc)
			px(im, int(16 + w) - 1, y, verde_esc)
		# neve na beira de cima de cada andar
		for x in range(int(16 - meia) + 1, int(16 + meia)):
			if rng.randf() < 0.7:
				px(im, x, base - 1 - int((1.0 - absf(x - 16.0) / meia) * 3.0), C_NEVE)
		for i in 5:
			px(im, 16 + rng.randi_range(-int(meia) + 2, int(meia) - 2), base - rng.randi_range(2, 7), C_NEVE_CLARA)
	px(im, 16, 4, C_NEVE_CLARA)
	outline(im, 0, 0, 32, 48)
	salvar(im, "sprites/objetos/pinheiro.png")


## Pegadas 16×8: quadro 0 um par de pés, quadro 1 marca de arrasto (rastejando).
## Desenhadas apontando para cima (norte); o jogo gira conforme a direção.
func _pegada() -> void:
	var im := img(16, 8)
	var c := Color("7d90a6")
	ellipse(im, 2.5, 4.5, 1.2, 2.2, c)
	ellipse(im, 5.5, 2.5, 1.2, 2.2, c)
	rect(im, 9, 0, 2, 8, Color(c, 0.7))
	rect(im, 13, 0, 2, 8, Color(c, 0.7))
	rect(im, 11, 2, 2, 4, Color(c, 0.4))
	salvar(im, "sprites/objetos/pegada.png")


## Estação de pesquisa 48×48 (alvo da foto): cabana com cúpula de radar e mastro; base em y 44.
func _estacao() -> void:
	var im := img(48, 48)
	ellipse(im, 26, 44, 20, 3.5, C_SOMBRA)
	# cabana: teto nevado, parede vermelha
	rect(im, 6, 26, 26, 18, Color("a8382a"))
	rect(im, 6, 26, 26, 2, Color("c85a40"))
	rect(im, 6, 42, 26, 2, Color("7a2a20"))
	rect(im, 4, 20, 30, 6, C_NEVE)
	rect(im, 4, 25, 30, 1, C_NEVE_SOMBRA)
	rect(im, 12, 32, 5, 4, Color("9cc4d6"))
	rect(im, 22, 34, 5, 10, Color("4a3020"))
	# mastro com antenas
	rect(im, 38, 6, 2, 38, Color("6e7680"))
	for y in [10, 16, 22]:
		rect(im, 35, y, 8, 1, Color("8a929c"))
	px(im, 39, 4, Color("e04030"))
	# cúpula de radar sobre o teto
	ellipse(im, 19, 17, 8, 7, Color("e6eaee"))
	ellipse(im, 17, 15, 4, 3, Color("f8fafc"))
	rect(im, 11, 18, 16, 2, Color("c4ccd4"))
	outline(im, 0, 0, 48, 48)
	salvar(im, "sprites/objetos/estacao.png")


## Avião de transporte 2 quadros 160×128 (intacto, destruído), renderizado de um modelo de
## voxels como o jipe, com o nariz para o sul. O chão sob o centro fica em (80, 80) do quadro.
func _aviao_pista() -> void:
	var principal := rng
	rng = RandomNumberGenerator.new()
	rng.seed = 8686
	var im := img(320, 128)
	for fr in 2:
		var o := fr * 160
		var morto := fr == 1
		ellipse(im, o + 82, 84, 70, 14, C_SOMBRA)
		if morto:
			ellipse(im, o + 80, 82, 72, 30, Color(0.1, 0.08, 0.06, 0.25))
		_render_voxels(im, o + 80, 80, _aviao_modelo(morto), PI / 2.0, true)
		if morto:
			for i in 220:
				var x := o + rng.randi_range(4, 155)
				var y := rng.randi_range(4, 123)
				if im.get_pixel(x, y).a > 0.9:
					px(im, x, y, [Color("1e1a16"), Color("8a3a20"), Color("d06a20")][rng.randi() % 3])
		outline(im, o, 0, 160, 128)
	salvar(im, "sprites/objetos/aviao_pista.png")
	rng = principal
	for i in 120:
		rng.randi()


## Modelo: x para o nariz (-54..54), y para a asa direita, z para cima. Asa alta, dois motores.
func _aviao_modelo(morto: bool) -> Dictionary:
	var m := {}
	var corpo := Color("4a4642") if morto else Color("9aa3ab")
	var esc := Color("2e2a26") if morto else Color("6a737b")
	var vidro := Color("3a5068")
	var pneu := Color("1e1c1a")
	# fuselagem: cilindro que afina no nariz e sobe e afina na cauda
	for x in range(-54, 55):
		if morto and x >= -12 and x <= -6:
			continue  # partida ao meio
		var r := 7.0
		var zc := 10.0
		if x > 38:
			r = lerpf(7.0, 3.0, (x - 38) / 16.0)
			zc = lerpf(10.0, 8.0, (x - 38) / 16.0)
		elif x < -30:
			var t := (-30 - x) / 24.0
			r = lerpf(7.0, 3.0, t)
			zc = lerpf(10.0, 14.0, t)
		for y in range(-8, 9):
			for z in range(0, 20):
				if pow(y, 2) + pow((z - zc) * 1.1, 2) <= r * r:
					m[Vector3i(x, y, z)] = corpo
	# janelas laterais e cabine
	for x in range(-28, 32, 5):
		for y in [-7, 7]:
			m[Vector3i(x, y, 11)] = esc
	if not morto:
		for x in range(42, 48):
			for y in range(-4, 5):
				for z in range(12, 17):
					if m.has(Vector3i(x, y, z)) and not m.has(Vector3i(x, y, z + 1)):
						m[Vector3i(x, y, z)] = Color("7fa6c4") if y == -2 or y == -1 else vidro
	# asas altas, afinando nas pontas, com faixas vermelhas
	var envergadura := 50 if morto else 75
	for y in range(-75, envergadura + 1):
		var t := absf(y) / 75.0
		var frente := int(round(lerpf(12.0, 6.0, t)))
		var tras := int(round(lerpf(-6.0, -2.0, t)))
		for x in range(tras, frente + 1):
			for z in [14, 15]:
				var c := corpo
				if x == tras or (x == 0 and absi(y) > 10):
					c = corpo.darkened(0.12)
				if absf(y) >= 66 and z == 15:
					c = Color("6a2a20") if morto else Color("c0392b")
				m[Vector3i(x, y, z)] = c
	# motores sob as asas e hélices
	for ey in [-30, 30]:
		if morto and ey > 0:
			continue
		for x in range(-4, 19):
			for y in range(ey - 4, ey + 5):
				for z in range(7, 16):
					var rr := 4.0 if x < 15 else 3.0
					if pow(y - ey, 2) + pow(z - 11.5, 2) <= rr * rr:
						m[Vector3i(x, y, z)] = esc if morto or x >= 15 else corpo.darkened(0.2)
		if not morto:
			for y in range(ey - 9, ey + 10):
				for z in range(3, 21):
					if pow(y - ey, 2) + pow(z - 11.5, 2) <= 81 and (absi(y - ey) <= 1 or absi(z - 11) <= 1):
						m[Vector3i(19, y, z)] = Color("3a3e42")
	# estabilizadores da cauda
	if morto:
		_caixa(m, -50, -40, -30, -14, 0, 1, esc)  # deriva caída no chão
	else:
		for y in range(-24, 25):
			var lim := int(round(lerpf(-44.0, -50.0, absf(y) / 24.0)))
			for x in range(-54, lim + 1):
				m[Vector3i(x, y, 15)] = corpo
		for z in range(16, 32):
			var frente := int(round(lerpf(-40.0, -50.0, (z - 16) / 15.0)))
			for x in range(-54, frente + 1):
				m[Vector3i(x, 0, z)] = corpo
	# trem de pouso
	for g in [[36, 0], [-4, -6], [-4, 6]]:
		_caixa(m, g[0] - 1, g[0] + 1, g[1], g[1], 0, 3, pneu)
	return m


## Gerador 2 quadros 32×40 (intacto, destruído): caixa com faixas de alerta e escapamento.
func _gerador() -> void:
	var im := img(64, 40)
	for fr in 2:
		var o := fr * 32
		ellipse(im, o + 19, 36, 14, 4, C_SOMBRA)
		if fr == 0:
			rect(im, o + 5, 14, 22, 22, Color("5e6a52"))
			rect(im, o + 5, 14, 22, 2, Color("7a8a6a"))
			rect(im, o + 5, 10, 22, 4, C_NEVE)
			for k in 5:
				rect(im, o + 6 + k * 4, 30, 2, 4, Color("d9b030"))
			rect(im, o + 9, 18, 14, 8, Color("3e463a"))
			for y in [19, 21, 23]:
				rect(im, o + 10, y, 12, 1, Color("2a3028"))
			rect(im, o + 23, 3, 3, 8, Color("4a4e54"))
			rect(im, o + 22, 3, 5, 1, Color("2a2a2a"))
		else:
			ellipse(im, o + 16, 30, 13, 6, Color("2a2420"))
			rect(im, o + 6, 22, 20, 8, Color("3a3830"))
			rect(im, o + 8, 18, 4, 6, Color("4a4038"))
			speckle(im, o + 4, 14, 24, 22, [Color("1e1a16"), Color("8a3a20")], 40)
		outline(im, o, 0, 32, 40)
	salvar(im, "sprites/objetos/gerador.png")


func _palmeira() -> void:
	var im := img(32, 48)
	ellipse(im, 19, 44, 9, 2.5, C_SOMBRA)
	var tronco := Color("8a6a44")
	for i in 32:
		var y := 44 - i
		var x := 15 + int(round(sin(i * 0.08) * 3.0))
		rect(im, x, y, 3, 1, tronco)
		px(im, x, y, Color("6b4e2e"))
		if i % 4 == 0:
			rect(im, x, y, 3, 1, Color("5a4128"))
	var cx := 18
	var cy := 12
	for k in 7:
		var a := -PI * 0.95 + k * PI * 0.32
		for r in range(2, 14):
			var qx := cx + int(cos(a) * r)
			var qy := cy + int(sin(a) * r * 0.6) + int(r * r * 0.03)
			ellipse(im, qx, qy, 1.6, 1.2, Color("3f7a2c") if r % 3 else Color("2e5e20"))
			if r > 3 and r % 2 == 0:
				px(im, qx, qy - 1, Color("6aa84a"))
	ellipse(im, cx, cy + 1, 2.5, 2, Color("6b4e2e"))
	outline(im, 0, 0, 32, 48)
	salvar(im, "sprites/objetos/palmeira.png")


## Tenda 48×40 aberta na frente (sul); base em y 36.
func _tenda() -> void:
	var im := img(48, 40)
	ellipse(im, 26, 36, 22, 3.5, C_SOMBRA)
	var lona := Color("b7a27a")
	var lona_clara := Color("cdb98f")
	var lona_esc := Color("8e7a56")
	# telhado em duas águas visto de cima: metade de trás clara, da frente mais escura
	rect(im, 4, 6, 40, 8, lona_clara)
	rect(im, 4, 14, 40, 8, lona)
	rect(im, 4, 13, 40, 1, Color("e2d0a6"))
	speckle(im, 4, 6, 40, 16, [lona_esc], 12)
	# face da frente com a entrada escura
	rect(im, 4, 22, 40, 14, lona_esc)
	rect(im, 18, 23, 12, 13, Color("2a2218"))
	rect(im, 16, 22, 2, 14, lona)
	rect(im, 30, 22, 2, 14, lona)
	for x in [4, 43]:
		rect(im, x, 6, 1, 30, Color("6b5433"))
	outline(im, 0, 0, 48, 40)
	salvar(im, "sprites/objetos/tenda.png")


## Pasta de documentos 12×10.
func _pasta() -> void:
	var im := img(12, 10)
	ellipse(im, 6, 9, 5, 1.2, C_SOMBRA)
	rect(im, 4, 1, 4, 2, Color("3a2a1c"))
	rect(im, 1, 3, 10, 6, Color("6b3e20"))
	rect(im, 1, 3, 10, 1, Color("8a5a30"))
	rect(im, 5, 5, 2, 1, Color("d9c040"))
	outline(im, 0, 0, 12, 10)
	salvar(im, "sprites/objetos/pasta.png")


## Cela 2 quadros 32×32 (fechada, aberta): grade de ferro sobre laje; base em y 30.
func _cela() -> void:
	var im := img(64, 32)
	var ferro := Color("4a4e54")
	var ferro_claro := Color("7c8088")
	for fr in 2:
		var o := fr * 32
		ellipse(im, o + 17, 30, 15, 2.5, C_SOMBRA)
		rect(im, o + 2, 10, 28, 20, Color("8e8a80"))
		rect(im, o + 2, 26, 28, 4, Color("6e6a62"))
		# grade de trás
		for x in range(o + 3, o + 30, 3):
			rect(im, x, 2, 1, 10, ferro)
		rect(im, o + 2, 2, 28, 1, ferro_claro)
		# laterais
		for y in range(3, 26, 4):
			rect(im, o + 2, y, 1, 3, ferro)
			rect(im, o + 29, y, 1, 3, ferro)
		# grade da frente; aberta: a porta (meio) gira para a direita
		for x in range(o + 3, o + 30, 3):
			var porta := x >= o + 12 and x < o + 21
			if fr == 1 and porta:
				continue
			rect(im, x, 10, 1, 17, ferro)
			px(im, x, 10, ferro_claro)
		rect(im, o + 2, 10, 28, 1, ferro_claro)
		rect(im, o + 2, 18, 28, 1, ferro)
		if fr == 1:
			for k in 3:
				rect(im, o + 21 + k * 2, 11 + k, 1, 16, ferro)
			rect(im, o + 21, 11, 6, 1, ferro_claro)
		outline(im, o, 0, 32, 32)
	salvar(im, "sprites/objetos/cela.png")


## Tanque de combustível 2 quadros 32×40 (intacto, destruído), mesma moldura do radar.
func _tanque() -> void:
	var im := img(64, 40)
	for fr in 2:
		var o := fr * 32
		ellipse(im, o + 19, 36, 14, 4, C_SOMBRA)
		if fr == 0:
			for x in range(4, 28):
				var t := absf(x - 13.0) / 13.0
				rect(im, o + x, 10, 1, 26, Color("9aa0a6").lerp(Color("5a6066"), t))
			ellipse(im, o + 16, 10, 12, 4, Color("c0c6cc"))
			ellipse(im, o + 16, 10, 9, 2.6, Color("aab0b6"))
			rect(im, o + 4, 22, 24, 4, Color("b03a2a"))
			rect(im, o + 4, 22, 24, 1, Color("d05a40"))
			rect(im, o + 14, 5, 3, 4, Color("6c7076"))
			ellipse(im, o + 16, 36, 12, 2, Color("4a4e54"))
		else:
			ellipse(im, o + 16, 30, 13, 6, Color("2a2420"))
			for i in 9:
				rect(im, o + 4 + rng.randi_range(0, 22), 18 + rng.randi_range(0, 16), rng.randi_range(2, 6), 2, Color("6a6058"))
			rect(im, o + 6, 16, 3, 16, Color("4a4038"))
			rect(im, o + 22, 20, 3, 12, Color("4a4038"))
			speckle(im, o + 4, 14, 24, 22, [Color("1e1a16"), Color("8a3a20")], 40)
		outline(im, o, 0, 32, 40)
	salvar(im, "sprites/objetos/tanque.png")


## Jipe 48×48 renderizado de um modelo de voxels (1 voxel ≈ 1 px) em perspectiva 3/4,
## para as 5 direções ficarem coerentes. Linha 0 intacto, linha 1 carcaça;
## colunas S, SE, L, NE, N (as outras espelham). O chão sob o centro fica em (24, 30) do quadro.
const JIPE_K := 0.72


func _jipe() -> void:
	var angulos := [90.0, 45.0, 0.0, -45.0, -90.0]
	var im := img(48 * angulos.size(), 96)
	for fr in 2:
		var modelo := _jipe_modelo(fr == 1)
		for di in angulos.size():
			var ox := di * 48
			var oy := fr * 48
			var a := deg_to_rad(angulos[di])
			var rx := absf(cos(a)) * 19.0 + absf(sin(a)) * 9.5
			var ry := (absf(sin(a)) * 19.0 + absf(cos(a)) * 9.5) * JIPE_K
			ellipse(im, ox + 25, oy + 32, rx + 1.0, ry + 1.0, C_SOMBRA)
			if fr == 1:
				ellipse(im, ox + 24, oy + 31, rx + 1.5, ry + 1.5, Color(0.1, 0.08, 0.06, 0.3))
			_render_voxels(im, ox + 24, oy + 30, modelo, a)
			if fr == 1:
				# fuligem e brasas só sobre a lataria
				for i in 40:
					var x := ox + rng.randi_range(4, 43)
					var y := oy + rng.randi_range(4, 43)
					if im.get_pixel(x, y).a > 0.9:
						px(im, x, y, [Color("1e1a16"), Color("8a3a20"), Color("d06a20")][rng.randi() % 3])
			outline(im, ox, oy, 48, 48)
	salvar(im, "sprites/objetos/jipe.png")


func _caixa(m: Dictionary, x0: int, x1: int, y0: int, y1: int, z0: int, z1: int, c: Color) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				m[Vector3i(x, y, z)] = c


## Modelo: x para a frente (-19..18), y para a direita do veículo, z para cima.
func _jipe_modelo(morto: bool) -> Dictionary:
	var m := {}
	var casco := Color("3e3832") if morto else Color("7d6c45")
	var claro := Color("4a423a") if morto else Color("a08d5c")
	var esc := Color("2a2420") if morto else Color("54482e")
	var pneu := Color("1e1c1a")
	var aro := Color("3a3a3a") if morto else Color("7c8086")
	var banco := Color("2a2420") if morto else Color("4a3c26")
	# rodas: 4, com aro só na face de fora
	for cx in [-11, 11]:
		for lado in [-1, 1]:
			for x in range(cx - 4, cx + 5):
				for z in range(0, 8):
					var d2 := pow(x - cx, 2) + pow(z - 3.5, 2)
					if d2 > 14.0:
						continue
					for y in range(7, 10):
						var fora := y == 9
						m[Vector3i(x, y * lado, z)] = aro if fora and d2 <= 3.0 else pneu
	# chassi e caçamba
	_caixa(m, -17, 16, -6, 6, 3, 7, casco)
	# para-lamas sobre as rodas
	for cx in [-11, 11]:
		_caixa(m, cx - 5, cx + 5, -9, -7, 8, 8, claro)
		_caixa(m, cx - 5, cx + 5, 7, 9, 8, 8, claro)
	# capô com vinco no meio
	_caixa(m, 6, 16, -6, 6, 8, 9, claro)
	_caixa(m, 7, 15, 0, 0, 9, 9, casco)
	# grade, faróis e para-choque
	_caixa(m, 17, 17, -5, 5, 3, 8, esc)
	for y in range(-4, 5, 2):
		_caixa(m, 17, 17, y, y, 4, 7, pneu)
	for y in [-5, 5]:
		_caixa(m, 17, 17, y, y, 6, 7, esc if morto else Color("ffe680"))
	_caixa(m, 18, 18, -7, 7, 3, 4, Color("3a3632"))
	# cabine aberta: piso, laterais, bancos
	_caixa(m, -10, 5, -5, 5, 7, 7, esc)
	_caixa(m, -10, 5, -6, -6, 8, 9, casco)
	_caixa(m, -10, 5, 6, 6, 8, 9, casco)
	for ys in [[-5, -2], [2, 5]]:
		_caixa(m, 0, 2, ys[0], ys[1], 8, 8, banco)
		_caixa(m, -1, -1, ys[0], ys[1], 8, 11, banco)
	# caçamba traseira e estepe
	_caixa(m, -17, -11, -6, 6, 8, 9, claro)
	for x in [-19, -18]:
		for y in range(-4, 5):
			for z in range(3, 12):
				var d2 := pow(y, 2) + pow(z - 7, 2)
				if d2 <= 12.0:
					m[Vector3i(x, y, z)] = aro if x == -19 and d2 <= 2.5 else pneu
	# para-brisa: moldura e vidro (a carcaça perde o vidro)
	for y in range(-6, 7):
		for z in range(10, 15):
			var borda := absi(y) == 6 or z == 14 or z == 10
			if borda:
				if not morto or y == -6 or z == 10:
					m[Vector3i(6, y, z)] = esc
			elif not morto:
				m[Vector3i(6, y, z)] = Color("8fb0c0") if (y + z) % 5 != 0 else Color("c4dbe4")
	if morto:
		return m
	# metralhadora no pedestal e atirador em pé
	var metal := Color("4a4e54")
	_caixa(m, -4, -4, 0, 0, 8, 13, metal)
	_caixa(m, -7, -3, -1, 1, 13, 15, metal)
	_caixa(m, -2, 9, 0, 0, 14, 15, metal)
	_caixa(m, -2, 1, -2, -2, 13, 14, Color("6b5433"))
	_caixa(m, -11, -8, -3, 3, 8, 15, INIMIGO.uniforme)
	_caixa(m, -8, -8, -3, 3, 8, 15, INIMIGO.uniforme_esc)
	_caixa(m, -7, -6, -3, -3, 14, 14, INIMIGO.uniforme)
	_caixa(m, -7, -6, 3, 3, 14, 14, INIMIGO.uniforme)
	_caixa(m, -11, -8, -2, 2, 16, 18, C_PELE)
	_caixa(m, -11, -8, -2, 2, 19, 19, INIMIGO.capacete)
	_caixa(m, -12, -12, -2, 2, 17, 19, INIMIGO.capacete)
	return m


## Desenha o modelo girado pelo ângulo de tela `a` (0 = leste, sentido horário),
## com o pintor do fundo para a frente e luz vinda de cima e da esquerda.
## Com `finos`, peças de 1 voxel de espessura (cauda do avião) aparecem com a luz de cima.
func _render_voxels(im: Image, cx: int, cy: int, m: Dictionary, a: float, finos := false) -> void:
	var c := cos(a)
	var s := sin(a)
	var luz := Vector3(-0.45, 0.25, 0.85).normalized()
	var vizinhos := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0),
			Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var lista := []
	for p: Vector3i in m:
		var n := Vector3.ZERO
		var exposto := false
		for d: Vector3i in vizinhos:
			if not m.has(p + d):
				n += Vector3(d)
				exposto = true
		if n == Vector3.ZERO:
			if not (finos and exposto):
				continue
			n = Vector3.UP if not m.has(p + Vector3i(0, 0, 1)) else Vector3(0, 1, 0)
		n = n.normalized()
		var nw := Vector3(n.x * c - n.y * s, n.x * s + n.y * c, n.z)
		var b := 0.6 + 0.45 * maxf(0.0, nw.dot(luz))
		var cor: Color = (m[p] as Color) * b
		cor.a = 1.0
		var x := p.x + 0.5
		var y := p.y + 0.5
		var rx := x * c - y * s
		var ry := x * s + y * c
		lista.append([ry + p.z / JIPE_K, cx + rx, cy + ry * JIPE_K - p.z, cor])
	lista.sort_custom(func(u, v): return u[0] < v[0])
	for e in lista:
		rect(im, floori(e[1] - 0.5), floori(e[2] - 0.5), 2, 2, e[3])


# ================================================================ ícone
## Paraquedista descendo sobre fundo de deserto ao entardecer; 32 px ampliado para 256.
func gerar_icone() -> void:
	var im := img(32, 32)
	for y in 32:
		var c := Color("e08a3c").lerp(Color("6a2f3a"), y / 31.0)
		rect(im, 0, y, 32, 1, c)
	ellipse(im, 16, 34, 22, 8, Color("b38a52"))
	ellipse(im, 16, 10, 11, 7, Color("6c7a4a"))
	ellipse(im, 16, 8, 11, 4, Color("8a9862"))
	for x in [7, 12, 20, 25]:
		for y in range(13, 21):
			px(im, int(lerpf(x, 16, (y - 13) / 8.0)), y, Color("2b2b2b"))
	ellipse(im, 16, 23, 2.6, 3.2, JOGADOR.uniforme)
	ellipse(im, 16, 20.5, 2.2, 2.0, JOGADOR.capacete)
	rect(im, 14, 26, 1, 2, JOGADOR.uniforme_esc)
	rect(im, 17, 26, 1, 2, JOGADOR.uniforme_esc)
	outline(im, 0, 0, 32, 32)
	im.resize(256, 256, Image.INTERPOLATE_NEAREST)
	salvar(im, "icone.png")


# ================================================================ áudio
func _wav(amostras: PackedFloat32Array, caminho: String, loop: bool) -> void:
	var pcm := PackedByteArray()
	pcm.resize(amostras.size() * 2)
	for i in amostras.size():
		pcm.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32000.0))
	var f := FileAccess.open(ProjectSettings.globalize_path(OUT + caminho), FileAccess.WRITE)
	var smpl_size := 36 + 24 if loop else 0
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(4 + 24 + 8 + pcm.size() + (8 + smpl_size if loop else 0))
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(SR)
	f.store_32(SR * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(pcm.size())
	f.store_buffer(pcm)
	if loop:
		f.store_buffer("smpl".to_ascii_buffer())
		f.store_32(smpl_size)
		for v in [0, 0, 0, 60, 0, 0, 0, 1, 0]:
			f.store_32(v)
		for v in [0, 0, 0, amostras.size() - 1, 0, 0]:
			f.store_32(v)
	f.close()


func _ruido() -> float:
	return rng.randf_range(-1.0, 1.0)


func gerar_sons() -> void:
	# tiro: estalo de ruído + baque grave
	var n := int(SR * 0.22)
	var a := PackedFloat32Array()
	a.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp = lerpf(lp, _ruido(), 0.45)
		a[i] = lp * exp(-t * 28.0) * 1.1 + sin(TAU * 90.0 * t) * exp(-t * 35.0) * 0.6
	_wav(a, "sfx/tiro.wav", false)
	# alarme: sirene subindo e descendo
	n = int(SR * 2.0)
	a = PackedFloat32Array()
	a.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / SR
		var freq := 520.0 + 280.0 * (0.5 - 0.5 * cos(TAU * t / 2.0))
		fase += TAU * freq / SR
		a[i] = (1.0 if sin(fase) > 0 else -1.0) * 0.22
	_wav(a, "sfx/alarme.wav", true)
	# helicóptero: pulsos graves de pá
	n = int(SR * 1.0)
	a = PackedFloat32Array()
	a.resize(n)
	lp = 0.0
	for i in n:
		var t := float(i) / SR
		var pulso := pow(0.5 + 0.5 * cos(TAU * 12.0 * t), 6.0)
		lp = lerpf(lp, _ruido(), 0.08)
		a[i] = (lp * 1.4 + sin(TAU * 48.0 * t) * 0.5) * pulso * 0.8
	_wav(a, "sfx/helicoptero.wav", true)


## Obturador da câmera: dois cliques curtos (sequência própria).
func gerar_som_obturador() -> void:
	var antigo := rng
	rng = rng_artico
	rng.seed = 8383
	var n := int(SR * 0.16)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		var e1 := exp(-t * 180.0)
		var e2 := exp(-maxf(t - 0.08, 0.0) * 160.0) if t >= 0.08 else 0.0
		a[i] = _ruido() * (e1 + e2 * 0.8) * 0.7 + sin(TAU * 2400.0 * t) * e1 * 0.3
	_wav(a, "sfx/obturador.wav", false)
	rng = antigo


## Ronco dos dois motores do avião (loop de 2 s). Usa a própria sequência de sorteios.
func gerar_som_aviao() -> void:
	var antigo := rng
	rng_aviao.seed = 1944
	rng = rng_aviao
	var n := int(SR * 2.0)
	var fade := int(SR * 0.05)
	# ruído passa do fim do laço; o excedente é misturado no começo para não estalar
	var ruido := PackedFloat32Array()
	ruido.resize(n + fade)
	var lp := 0.0
	for i in n + fade:
		lp = lerpf(lp, _ruido(), 0.05)
		ruido[i] = lp
	for i in fade:
		ruido[i] = lerpf(ruido[n + i], ruido[i], float(i) / fade)
	var a := PackedFloat32Array()
	a.resize(n)
	for i in n:
		var t := float(i) / SR
		var motores := sin(TAU * 70.0 * t) * 0.32 + sin(TAU * 74.0 * t) * 0.28 + sin(TAU * 140.0 * t) * 0.12
		var pulsar := 0.8 + 0.2 * sin(TAU * 2.0 * t)
		a[i] = (motores + ruido[i] * 0.9) * pulsar * 0.75
	_wav(a, "sfx/aviao.wav", true)
	rng = antigo


## Bumbo, caixa e notas graves numa grade de semicolcheias.
func _musica(bpm: float, compassos: int, padrao_bumbo: String, padrao_caixa: String, baixo: Array, drone_freq: float, drone_vol: float, caminho: String) -> void:
	var semi := 60.0 / bpm / 4.0
	var passos := compassos * 16
	var n := int(semi * passos * SR)
	var a := PackedFloat32Array()
	a.resize(n)
	# drone
	for i in n:
		var t := float(i) / SR
		a[i] = (sin(TAU * drone_freq * t) * 0.6 + sin(TAU * drone_freq * 1.5 * t + sin(t * 0.7)) * 0.25) * drone_vol \
			* (0.75 + 0.25 * sin(TAU * t / (semi * 32.0)))
	for p in passos:
		var ini := int(p * semi * SR)
		var k := p % padrao_bumbo.length()
		if padrao_bumbo[k] == "x":
			for j in int(0.25 * SR):
				if ini + j >= n:
					break
				var t := float(j) / SR
				a[ini + j] += sin(TAU * (55.0 + 80.0 * exp(-t * 30.0)) * t) * exp(-t * 9.0) * 0.7
		k = p % padrao_caixa.length()
		if padrao_caixa[k] != ".":
			var vol := 0.35 if padrao_caixa[k] == "x" else 0.12
			var lp := 0.0
			for j in int(0.18 * SR):
				if ini + j >= n:
					break
				var t := float(j) / SR
				lp = lerpf(lp, _ruido(), 0.6)
				a[ini + j] += lp * exp(-t * 22.0) * vol
		var nota = baixo[p % baixo.size()]
		if nota > 0:
			var freq := 55.0 * pow(2.0, (nota - 1) / 12.0)
			for j in int(semi * 1.8 * SR):
				if ini + j >= n:
					break
				var t := float(j) / SR
				var onda := 2.0 * absf(2.0 * fmod(freq * t, 1.0) - 1.0) - 1.0
				a[ini + j] += onda * exp(-t * 6.0) * 0.28
	# normaliza
	var pico := 0.0
	for v in a:
		pico = maxf(pico, absf(v))
	if pico > 0.0:
		for i in n:
			a[i] = a[i] / pico * 0.8
	_wav(a, caminho, true)


func gerar_musicas() -> void:
	# notas: 1 = Lá1 (55 Hz); 0 = pausa. Tudo composto aqui, em lá menor.
	_musica(84.0, 8, "x.......x.......", "....o.......x...",
		[1, 0, 0, 0, 0, 0, 0, 0, 8, 0, 0, 0, 0, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0, 4, 0, 0, 0, 6, 0, 0, 0],
		110.0, 0.35, "music/menu.wav")
	_musica(96.0, 8, "x.........x.....", "......o.......o.",
		[1, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 1, 0, 0, 2, 0],
		55.0, 0.5, "music/missao_tensa.wav")
	_musica(138.0, 8, "x...x...x...x.x.", "....x.......x.ox",
		[1, 0, 1, 0, 1, 0, 4, 0, 1, 0, 1, 0, 6, 0, 4, 0, 1, 0, 1, 0, 1, 0, 8, 0, 6, 0, 4, 0, 2, 0, 0, 0],
		55.0, 0.3, "music/missao_alarme.wav")


# ================================================================ CC0 (Kenney)
func copiar_cc0(pasta: String) -> void:
	var sons := {
		"impact-sounds/Audio/footstep_grass_000.ogg": "sfx/passos.ogg",
		"impact-sounds/Audio/impactPunch_heavy_000.ogg": "sfx/ferido.ogg",
		"impact-sounds/Audio/impactSoft_heavy_000.ogg": "sfx/faca.ogg",
		"sci-fi-sounds/Audio/lowFrequency_explosion_000.ogg": "sfx/explosao.ogg",
		"interface-sounds/Audio/click_001.ogg": "sfx/clique.ogg",
		"interface-sounds/Audio/confirmation_001.ogg": "sfx/pegar.ogg",
		"interface-sounds/Audio/tick_001.ogg": "sfx/tique.ogg",
		"kenney-fonts/Fonts/Kenney Pixel.ttf": "fonts/pixel.ttf",
		"kenney-fonts/Fonts/Kenney Future Narrow.ttf": "fonts/titulo.ttf",
	}
	for src in sons:
		var de := pasta.path_join(src)
		var para := ProjectSettings.globalize_path(OUT + sons[src])
		if DirAccess.copy_absolute(de, para) != OK:
			push_error("Não achei " + de)
	var particulas := {
		"particle-pack/PNG (Transparent)/smoke_04.png": "fumaca.png",
		"particle-pack/PNG (Transparent)/fire_01.png": "fogo.png",
		"particle-pack/PNG (Transparent)/spark_01.png": "faisca.png",
	}
	for src in particulas:
		var im := Image.load_from_file(pasta.path_join(src))
		if im == null:
			push_error("Não achei " + src)
			continue
		im.resize(32, 32, Image.INTERPOLATE_BILINEAR)
		# reduz a poucos níveis de alfa para ficar com cara de pixel art
		for y in 32:
			for x in 32:
				var c := im.get_pixel(x, y)
				c.a = snappedf(c.a, 0.25)
				im.set_pixel(x, y, Color(1, 1, 1, c.a))
		salvar(im, "sprites/particulas/" + particulas[src])


# ================================================================ tela de título
## Paleta do entardecer, do alto do céu até o horizonte.
const CEU := [Color("10142e"), Color("1c1a40"), Color("2e2050"), Color("4a2458"), Color("72284e"),
	Color("a03442"), Color("c84a38"), Color("e06a36"), Color("f08e42"), Color("f8b25a")]
const C_SILHUETA := Color("1a1222")
const C_ARO := Color("f08a40")
const C_ARO2 := Color("9a3a34")
const HORIZONTE := 214
const BAYER := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


func gerar_titulo() -> void:
	var principal := rng
	rng = rng_titulo
	rng.seed = 7070
	_titulo_fundo()
	_aviao_perfil()
	_paraquedista_perfil()
	_mochila()
	_itens_carga()
	_postos()
	_medalhas()
	_foto_familia()
	rng = principal


## Preenche o polígono (coordenadas em pixels).
func poly(im: Image, pts: PackedVector2Array, c: Color) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	for y in range(floori(r.position.y), ceili(r.end.y) + 1):
		for x in range(floori(r.position.x), ceili(r.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				px(im, x, y, c)


## Traço grosso: círculos de raio r ao longo do segmento.
func traco(im: Image, a: Vector2, b: Vector2, r: float, c: Color) -> void:
	var n := maxi(1, ceili(a.distance_to(b)))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		ellipse(im, p.x, p.y, r, r, c)


## Traço que afina de r0 (em a) para r1 (em b).
func traco_v(im: Image, a: Vector2, b: Vector2, r0: float, r1: float, c: Color) -> void:
	var n := maxi(1, ceili(a.distance_to(b)))
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		var r := lerpf(r0, r1, t)
		ellipse(im, p.x, p.y, r, r, c)


## Degradê com pontilhado ordenado (Bayer 4×4) entre as cores de `pal`, de y0 a y1.
func degrade(im: Image, x0: int, y0: int, w: int, y1: int, pal: Array) -> void:
	for y in range(y0, y1):
		var t := float(y - y0) / float(y1 - y0) * (pal.size() - 1)
		var i := mini(int(t), pal.size() - 2)
		var f := t - i
		for x in range(x0, x0 + w):
			var lim: float = (BAYER[y % 4][x % 4] + 0.5) / 16.0
			im.set_pixel(x, y, pal[i + 1] if f > lim else pal[i])


## Linha de relevo: altura por coluna com senos e ruído (para mesas, dunas e cristas).
func relevo(w: int, base: float, amp: Array, freq: Array, fase: Array, ruido: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(w)
	var acc := 0.0
	for x in w:
		var h := base
		for k in amp.size():
			h += amp[k] * sin(x * freq[k] + fase[k])
		acc = acc * 0.8 + rng.randf_range(-ruido, ruido)
		out[x] = h + acc
	return out


func _titulo_fundo() -> void:
	var W := 640
	var H := 360
	var im := img(W, H)
	degrade(im, 0, 0, W, HORIZONTE, CEU)
	# estrelas no alto
	for i in 90:
		var sx := rng.randi_range(0, W - 1)
		var sy := rng.randi_range(0, 90)
		var a := clampf(1.0 - sy / 100.0, 0.2, 1.0) * rng.randf_range(0.4, 1.0)
		px(im, sx, sy, Color(1, 0.95, 0.85, a))
		if rng.randf() < 0.08:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				px(im, sx + d.x, sy + d.y, Color(1, 0.95, 0.85, a * 0.4))
	# sol se pondo, com halo
	var sol := Vector2(470, 196)
	for r in [78, 66, 56]:
		ellipse(im, sol.x, sol.y, r, r, Color(1, 0.7, 0.35, 0.10))
	ellipse(im, sol.x, sol.y, 44, 44, Color("f8c060"))
	ellipse(im, sol.x - 4, sol.y - 6, 36, 36, Color("fcd884"))
	ellipse(im, sol.x - 8, sol.y - 12, 22, 22, Color("fff0b0"))
	# faixas de nuvem atravessando o sol e o céu baixo
	for i in 9:
		var cy := rng.randi_range(120, 200)
		var cx := rng.randi_range(-40, W)
		var cw := rng.randi_range(60, 200)
		var ch := rng.randi_range(2, 4)
		rect(im, cx, cy, cw, ch, Color("5a2848"))
		rect(im, cx + 4, cy - 1, cw - 8, 1, Color("e07a50"))
		rect(im, cx + 8, cy + ch, cw - 16, 1, Color("3a1a38"))
	# mesas distantes: cordilheira baixa e três platôs de laterais íngremes
	var serra := relevo(W, 204.0, [4.0, 2.0], [0.017, 0.06], [0.4, 1.3], 0.4)
	var platos := [[40, 150, 178.0], [262, 330, 172.0], [560, 660, 182.0]]
	var mesa := PackedFloat32Array()
	mesa.resize(W)
	for x in W:
		var top := serra[x]
		for pl in platos:
			var x0: float = pl[0]
			var x1: float = pl[1]
			var alto: float = pl[2]
			var borda := minf(x - x0, x1 - x)
			if borda > -14.0:
				var k := clampf((borda + 14.0) / 14.0, 0.0, 1.0)
				top = minf(top, lerpf(serra[x], alto + rng.randf_range(-0.5, 0.5), k * k * (3.0 - 2.0 * k)))
		mesa[x] = top
		for y in range(int(top), 300):
			px(im, x, y, Color("4a2440"))
		px(im, x, int(top), Color("8a3a48"))
	# estrias verticais nas encostas dos platôs
	for i in 40:
		var gx := rng.randi_range(0, W - 1)
		if mesa[gx] < 196.0:
			rect(im, gx, int(mesa[gx]) + 3, 1, rng.randi_range(4, 12), Color("3e1e38"))
	# três fileiras de dunas com cristas pontudas: as do fundo mais claras, as da frente mais escuras;
	# o lado oposto ao sol (à direita da crista) fica na sombra logo abaixo dela
	var fileiras := [
		[228.0, 9.0, 0.019, 0.3, Color("9a4a3a"), Color("6a3032"), Color("e88a5a")],
		[248.0, 11.0, 0.014, 2.1, Color("7e3a2e"), Color("52242a"), Color("d0784a")],
		[270.0, 13.0, 0.010, 4.0, Color("5e2a26"), Color("401c22"), Color("b05a3a")],
	]
	var duna := PackedFloat32Array()
	for fl in fileiras:
		var base: float = fl[0]
		var amp: float = fl[1]
		var f: float = fl[2]
		var ph: float = fl[3]
		var cor: Color = fl[4]
		var sombra: Color = fl[5]
		var aro_c: Color = fl[6]
		duna.resize(W)
		for x in W:
			var r := 1.0 - absf(sin(x * f + ph))
			duna[x] = base - amp * pow(r, 1.6) - 3.0 * sin(x * f * 2.7 + ph * 1.3)
		for x in W:
			var top := int(duna[x])
			var desce := duna[mini(x + 1, W - 1)] > duna[x]
			for y in range(top, H):
				var d := y - top
				var c := cor
				var lim: float = (BAYER[y % 4][x % 4] + 0.5) / 16.0
				if desce and d < 12 and float(d) / 12.0 < 1.0 - lim * 0.6:
					c = sombra
				elif d > 10 and clampf((d - 10) / 30.0, 0.0, 1.0) > lim:
					c = sombra
				im.set_pixel(x, y, c)
			if not desce:
				px(im, x, top, aro_c)
	for i in 160:
		var gx := rng.randi_range(0, W - 1)
		var gy := rng.randi_range(int(duna[gx]) + 2, 298)
		px(im, gx, gy, Color(0.1, 0.03, 0.03, 0.25))
	# frente: crista escura onde o soldado está
	var frente := relevo(W, 318.0, [14.0, 6.0], [0.008, 0.027], [3.6, 0.2], 0.4)
	for x in W:
		var top := int(frente[x])
		for y in range(top, H):
			var c := Color("2a1620")
			if y > top + 3:
				c = Color("1e1018") if (x + y) % 7 != 0 else Color("2a1620")
			px(im, x, y, c)
		px(im, x, top, Color("a04a32"))
		px(im, x, top + 1, Color("5a2828"))
	# cerca de arame caída à esquerda, em silhueta
	var postes := [Vector2(40, 0), Vector2(98, 0), Vector2(160, 0), Vector2(226, 0)]
	for i in postes.size():
		var x: float = postes[i].x
		var base := frente[int(x)] + 4.0
		var incl := (i - 1.5) * 1.6
		traco(im, Vector2(x, base), Vector2(x + incl, base - 26.0 + i * 3), 1.2, C_SILHUETA)
		if i > 0:
			var x0: float = postes[i - 1].x
			var b0 := frente[int(x0)] + 4.0
			for fio in [10.0, 20.0]:
				var a := Vector2(x0 + (i - 2.5) * 1.6 * fio / 26.0, b0 - fio + (i - 1) * 3 * fio / 26.0)
				var b := Vector2(x + incl * fio / 26.0, base - fio + i * 3 * fio / 26.0)
				var n := int(a.distance_to(b))
				for k in n:
					var p := a.lerp(b, float(k) / n)
					var sag := sin(PI * k / n) * 4.0
					px(im, int(p.x), int(p.y + sag), C_SILHUETA)
					if k % 6 == 0:
						px(im, int(p.x) - 1, int(p.y + sag) - 1, C_SILHUETA)
						px(im, int(p.x) + 1, int(p.y + sag) + 1, C_SILHUETA)
	# o soldado em contraluz, de pé na crista
	var sold := _soldado_silhueta()
	var pe := Vector2i(520, int(frente[520]) + 3)
	im.blend_rect(sold, Rect2i(Vector2i.ZERO, sold.get_size()), pe - Vector2i(60, 168))
	salvar(im, "sprites/ui/titulo_fundo.png")


## Paraquedista de pé, virado para a esquerda, fuzil atravessado no peito, mochila nas costas.
## Silhueta escura com aro de luz do sol (que fica atrás, à esquerda). Pé em (60, 168).
func _soldado_silhueta() -> Image:
	var im := img(120, 172)
	var c := C_SILHUETA
	var o := Vector2(60, 168)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y)
	# pernas abertas: coxa grossa, joelho, panturrilha e calça presa no cano da bota
	traco_v(im, P.call(-8, -74), P.call(-15, -42), 8.0, 6.5, c)
	traco_v(im, P.call(-15, -42), P.call(-21, -14), 6.5, 5.0, c)
	traco_v(im, P.call(8, -74), P.call(13, -42), 8.0, 6.5, c)
	traco_v(im, P.call(13, -42), P.call(19, -14), 6.5, 5.0, c)
	ellipse(im, o.x - 21, o.y - 14, 6.5, 3.5, c)
	ellipse(im, o.x + 19, o.y - 14, 6.5, 3.5, c)
	# bolso na coxa
	poly(im, PackedVector2Array([P.call(-22, -60), P.call(-15, -62), P.call(-14, -48), P.call(-22, -47)]), c)
	# botas (bico para a esquerda)
	poly(im, PackedVector2Array([P.call(-31, 0), P.call(-15, 0), P.call(-15, -11), P.call(-26, -11), P.call(-31, -5)]), c)
	poly(im, PackedVector2Array([P.call(9, 0), P.call(25, 0), P.call(25, -11), P.call(14, -11), P.call(9, -5)]), c)
	# tronco em V com cinto e bolsas
	poly(im, PackedVector2Array([P.call(-16, -72), P.call(16, -72), P.call(24, -114), P.call(14, -122),
		P.call(-14, -122), P.call(-24, -114)]), c)
	rect(im, int(o.x) - 17, int(o.y) - 78, 34, 6, c)
	for bx in [-18, -6, 6]:
		rect(im, int(o.x) + bx, int(o.y) - 80, 8, 8, c)
	# mochila do paraquedas, aparecendo atrás do ombro direito
	poly(im, PackedVector2Array([P.call(18, -124), P.call(30, -121), P.call(32, -86), P.call(20, -84)]), c)
	# ombros, pescoço, cabeça e capacete
	ellipse(im, o.x - 20, o.y - 114, 8, 7, c)
	ellipse(im, o.x + 20, o.y - 114, 8, 7, c)
	rect(im, int(o.x) - 5, int(o.y) - 128, 9, 9, c)
	ellipse(im, o.x - 3, o.y - 131, 8, 9, c)
	ellipse(im, o.x - 1, o.y - 138, 12, 8, c)
	rect(im, int(o.x) - 14, int(o.y) - 137, 27, 2, c)
	# fuzil atravessado: coronha na cintura à direita, cano para o alto à esquerda
	traco(im, P.call(14, -84), P.call(-28, -150), 2.0, c)
	traco(im, P.call(14, -84), P.call(19, -76), 3.5, c)
	poly(im, PackedVector2Array([P.call(-6, -114), P.call(-1, -110), P.call(-6, -100), P.call(-11, -104)]), c)
	traco(im, P.call(-28, -150), P.call(-31, -155), 0.8, c)
	# braços: o esquerdo segura a telha, o direito o punho
	traco_v(im, P.call(-21, -112), P.call(-27, -98), 5.0, 4.5, c)
	traco_v(im, P.call(-27, -98), P.call(-15, -124), 4.5, 3.5, c)
	traco_v(im, P.call(21, -112), P.call(25, -96), 5.0, 4.5, c)
	traco_v(im, P.call(25, -96), P.call(9, -92), 4.5, 3.5, c)
	# aro de luz: borda virada para o sol (esquerda e alto)
	var aro: Array[Vector2i] = []
	var aro2: Array[Vector2i] = []
	for y in im.get_height():
		for x in im.get_width():
			if im.get_pixel(x, y).a < 0.5:
				continue
			var l := x == 0 or im.get_pixel(x - 1, y).a < 0.5
			var u := y == 0 or im.get_pixel(x, y - 1).a < 0.5
			var ul := x == 0 or y == 0 or im.get_pixel(x - 1, y - 1).a < 0.5
			if l or (u and ul):
				aro.append(Vector2i(x, y))
			elif x > 1 and im.get_pixel(x - 2, y).a < 0.5:
				aro2.append(Vector2i(x, y))
	for p in aro:
		im.set_pixel(p.x, p.y, C_ARO)
	for p in aro2:
		im.set_pixel(p.x, p.y, C_ARO2)
	# dobras do uniforme e a alça do capacete, quase invisíveis
	for k in 5:
		px(im, int(o.x) - 10 + k * 5, int(o.y) - 96 + (k % 2) * 4, Color("2c2036"))
	traco(im, P.call(-9, -134), P.call(-6, -124), 0.5, Color("2c2036"))
	return im


## Avião de transporte bimotor de perfil, nariz para a esquerda: asa alta, motor sob a asa,
## cauda alta e a porta lateral aberta (luz vermelha de salto).
func _aviao_perfil() -> void:
	var im := img(96, 32)
	var c := Color("221828")
	var c2 := Color("34263a")
	# fuselagem gorda com o nariz arredondado e a cauda subindo
	poly(im, PackedVector2Array([Vector2(8, 14), Vector2(14, 11), Vector2(64, 11), Vector2(82, 5), Vector2(91, 4),
		Vector2(90, 13), Vector2(76, 19), Vector2(58, 23), Vector2(14, 23), Vector2(8, 19)]), c)
	ellipse(im, 9.5, 17, 4.5, 5, c)
	# leme e estabilizador
	poly(im, PackedVector2Array([Vector2(80, 6), Vector2(86, 1), Vector2(92, 1), Vector2(91, 6)]), c)
	rect(im, 76, 14, 18, 2, c2)
	# asa alta e o motor pendurado nela, com a hélice girando à frente
	rect(im, 28, 8, 32, 3, c)
	rect(im, 30, 7, 26, 1, c2)
	ellipse(im, 34, 12, 8, 2.5, c2)
	rect(im, 25, 11, 3, 2, c2)
	for y in range(5, 19):
		px(im, 23, y, Color(0.55, 0.45, 0.5, 0.45))
	# janelinhas, cabine e a porta aberta
	for wx in range(22, 56, 6):
		px(im, wx, 15, Color("3e3048"))
	rect(im, 9, 13, 4, 2, Color("5a4a66"))
	rect(im, 60, 14, 5, 8, Color("8a2a22"))
	rect(im, 61, 15, 3, 6, Color("d04a32"))
	px(im, 91, 2, Color("f05040"))
	# aro do sol, que já se pôs: luz de baixo
	for x in 96:
		for y in range(31, 0, -1):
			if im.get_pixel(x, y).a > 0.5:
				if im.get_pixel(x, y) == c or im.get_pixel(x, y) == c2:
					im.set_pixel(x, y, Color("8a3a40"))
				break
	salvar(im, "sprites/ui/aviao_perfil.png")


## Paraquedista descendo, de perfil: 2 quadros de 32×48 (balanço para um lado e para o outro).
func _paraquedista_perfil() -> void:
	var im := img(64, 48)
	var velame := Color("3a2a3a")
	var velame_luz := Color("c86a48")
	var corpo := C_SILHUETA
	for fr in 2:
		var ox := fr * 32
		var lean := -2 if fr == 0 else 2
		# velame em cúpula, com gomos
		for y in range(2, 15):
			var t := float(y - 2) / 12.0
			var half := 14.0 * sqrt(1.0 - (1.0 - t) * (1.0 - t))
			for x in range(int(16 - half), int(16 + half) + 1):
				px(im, ox + x, y, velame)
		for k in [-8, -3, 3, 8]:
			for y in range(4, 15):
				px(im, ox + 16 + k, y, Color("2a1e2c"))
		for x in range(4, 28):
			px(im, ox + x, 14, Color("1e1620"))
		# borda de cima iluminada pelo sol
		for x in range(3, 30):
			for y in range(2, 15):
				if im.get_pixel(ox + x, y).a > 0.5:
					im.set_pixel(ox + x, y, velame_luz)
					break
		# cordas até o soldado
		var harness := Vector2(16 + lean, 32)
		for sx in [4, 10, 22, 28]:
			var a := Vector2(sx, 14)
			var n := int(a.distance_to(harness))
			for i in n:
				var p := a.lerp(harness, float(i) / n)
				px(im, ox + int(p.x), int(p.y), Color(0.12, 0.08, 0.12, 0.8))
		# soldado pendurado
		var hx := ox + 16 + lean
		ellipse(im, hx, 31, 2.5, 2.5, corpo)
		rect(im, hx - 2, 33, 5, 7, corpo)
		rect(im, hx - 2, 40, 2, 6, corpo)
		rect(im, hx + 1, 40, 2, 5, corpo)
		rect(im, hx - 4, 34, 2, 4, corpo)
		rect(im, hx + 3, 34, 2, 4, corpo)
	salvar(im, "sprites/ui/paraquedista_perfil.png")


## Mochila aberta vista de cima, deitada (288×76): lona verde-oliva, aba aberta em cima, alças com
## fivelas, bolsos nas pontas e o compartimento escuro (24, 14)–(264, 62) onde os itens aparecem.
func _mochila() -> void:
	var im := img(288, 76)
	var lona := Color("5a6a3a")
	var lona_esc := Color("44522c")
	var lona_clara := Color("72844a")
	var costura := Color("2e3820")
	# sombra no chão
	ellipse(im, 146, 70, 136, 6, C_SOMBRA)
	# bolsos laterais
	for bx in [12, 276]:
		ellipse(im, bx, 40, 12, 22, lona_esc)
		ellipse(im, bx, 38, 10, 19, lona)
		rect(im, bx - 8, 30, 16, 1, costura)
	# corpo estufado, com as pontas arredondadas
	rect(im, 30, 8, 228, 60, lona_esc)
	ellipse(im, 30, 38, 20, 30, lona_esc)
	ellipse(im, 258, 38, 20, 30, lona_esc)
	rect(im, 30, 9, 228, 57, lona)
	ellipse(im, 30, 38, 18, 28.5, lona)
	ellipse(im, 258, 38, 18, 28.5, lona)
	speckle(im, 26, 10, 236, 55, [lona_esc, lona_clara], 240)
	# aba aberta, dobrada para trás
	poly(im, PackedVector2Array([Vector2(44, 0), Vector2(244, 0), Vector2(258, 10), Vector2(30, 10)]), lona_clara)
	rect(im, 30, 9, 228, 1, costura)
	for x in range(46, 242, 6):
		px(im, x, 3, lona)
	# compartimento
	rect(im, 23, 12, 242, 52, costura)
	rect(im, 22, 13, 244, 50, costura)
	rect(im, 24, 14, 240, 48, Color("1e2416"))
	speckle(im, 24, 14, 240, 48, [Color("262e1c"), Color("181d12")], 120)
	rect(im, 24, 14, 240, 2, Color("12160c"))
	# alças com fivelas, por cima da lona (fora do compartimento)
	for sx in [44, 236]:
		rect(im, sx, 62, 10, 12, Color("3a4426"))
		rect(im, sx + 1, 62, 1, 12, lona_clara)
		rect(im, sx - 1, 66, 12, 4, Color("8a8a7a"))
		rect(im, sx + 1, 67, 8, 2, Color("3a4426"))
	# costura em volta
	for x in range(16, 272, 4):
		px(im, x, 10, costura)
		px(im, x, 65, costura)
	outline(im, 0, 0, 288, 76)
	salvar(im, "sprites/ui/mochila.png")


## Ícones da carga, um por célula de 40×16, na ordem de Loadout.ORDER:
## carregador (8 px), granada (12), explosivo de tempo (20), foguete (40), kit médico (16).
func _itens_carga() -> void:
	var im := img(200, 16)
	# carregador curvo com as balas aparecendo
	var o := 0
	for y in range(3, 15):
		var dx := int((y - 3) * 0.25)
		rect(im, o + 1 + dx, y, 5, 1, Color("3a3a3e"))
		px(im, o + 1 + dx, y, Color("56565c"))
	rect(im, o + 2, 1, 3, 2, Color("d0a040"))
	px(im, o + 3, 0, Color("f0d070"))
	rect(im, o + 3, 14, 5, 2, Color("2a2a2e"))
	outline(im, o, 0, 40, 16)
	# granada: corpo oliva quadriculado, alavanca e argola
	o = 40
	ellipse(im, o + 6, 10, 5, 5.5, Color("4e5a32"))
	for k in [7, 10, 13]:
		rect(im, o + 2, k, 9, 1, Color("3a4424"))
	rect(im, o + 6, 5, 1, 10, Color("3a4424"))
	ellipse(im, o + 4.5, 8.5, 1.5, 1.5, Color("6e7c48"))
	rect(im, o + 4, 2, 4, 3, Color("8a8a7a"))
	rect(im, o + 8, 3, 2, 7, Color("a0a090"))
	ellipse(im, o + 3, 2.5, 2, 2, Color(0, 0, 0, 0))
	px(im, o + 1, 2, Color("c0c0b0"))
	px(im, o + 2, 1, Color("c0c0b0"))
	px(im, o + 2, 3, Color("c0c0b0"))
	outline(im, o, 0, 40, 16)
	# explosivo de tempo: tijolo de carga, fita, relógio digital e fios
	o = 80
	rect(im, o + 1, 5, 18, 10, Color("b8a070"))
	rect(im, o + 1, 5, 18, 1, Color("d8c090"))
	rect(im, o + 1, 13, 18, 2, Color("8a7450"))
	rect(im, o + 5, 5, 2, 10, Color("4a4a40"))
	rect(im, o + 13, 5, 2, 10, Color("4a4a40"))
	rect(im, o + 7, 2, 6, 5, Color("2a2a2a"))
	rect(im, o + 8, 3, 4, 2, Color("e03a2a"))
	px(im, o + 6, 3, Color("d03030"))
	px(im, o + 5, 4, Color("d03030"))
	px(im, o + 14, 3, Color("3060d0"))
	px(im, o + 15, 4, Color("3060d0"))
	outline(im, o, 0, 40, 16)
	# foguete: tubo lançador oliva com tampas, mira e alça
	o = 120
	rect(im, o + 1, 5, 37, 7, Color("4e5a32"))
	rect(im, o + 1, 6, 37, 1, Color("6e7c48"))
	rect(im, o + 1, 10, 37, 2, Color("3a4424"))
	rect(im, o + 0, 4, 3, 9, Color("2e3420"))
	rect(im, o + 36, 4, 3, 9, Color("2e3420"))
	rect(im, o + 14, 2, 4, 3, Color("2a2a2a"))
	rect(im, o + 22, 12, 2, 3, Color("2a2a2a"))
	rect(im, o + 6, 7, 8, 1, Color("e0d0a0"))
	outline(im, o, 0, 40, 16)
	# kit médico: estojo oliva claro com a cruz vermelha
	o = 160
	rect(im, o + 1, 4, 14, 11, Color("c8c4b0"))
	rect(im, o + 1, 4, 14, 1, Color("e8e4d0"))
	rect(im, o + 1, 13, 14, 2, Color("9a9682"))
	rect(im, o + 6, 1, 4, 3, Color("6a6650"))
	rect(im, o + 7, 6, 2, 7, Color("c83228"))
	rect(im, o + 5, 8, 6, 3, Color("c83228"))
	outline(im, o, 0, 40, 16)
	salvar(im, "sprites/ui/itens_carga.png")


## Estrela de 5 pontas.
func estrela(im: Image, c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	poly(im, pts, cor)


const C_OURO := Color("e8c050")
const C_OURO_ESC := Color("9a7224")
const C_OURO_CLARO := Color("fff0a0")


## Insígnias dos 10 postos (Progression.RANKS), 24×24 cada: distintivo oliva com bordado dourado.
## Recruta liso; Soldado uma barra; Cabo duas divisas; 3º/2º/1º Sargento três divisas com 0/1/2
## arcos; Subtenente um triângulo; 2º Tenente, 1º Tenente e Capitão 1, 2 e 3 estrelas.
func _postos() -> void:
	var im := img(240, 24)
	for i in 10:
		var o := i * 24
		# distintivo
		rect(im, o + 3, 2, 18, 20, Color("3e4a2a"))
		rect(im, o + 2, 3, 20, 18, Color("3e4a2a"))
		rect(im, o + 4, 3, 16, 18, Color("56663a"))
		rect(im, o + 3, 4, 18, 16, Color("56663a"))
		for x in range(o + 4, o + 20, 2):
			px(im, x, 3, Color("6e7e4a"))
		var divisa := func(y: float) -> void:
			traco(im, Vector2(o + 6, y + 4), Vector2(o + 12, y), 0.9, C_OURO)
			traco(im, Vector2(o + 12, y), Vector2(o + 18, y + 4), 0.9, C_OURO)
			px(im, o + 12, int(y) - 1, C_OURO_CLARO)
		var arco := func(y: float) -> void:
			for k in 13:
				var x := o + 6.0 + k
				var dy := pow((x - (o + 12.0)) / 6.0, 2.0) * 3.0
				ellipse(im, x, y - dy, 0.9, 0.9, C_OURO)
		match i:
			0:
				ellipse(im, o + 12, 12, 3, 3, Color("6e7e4a"))
			1:
				rect(im, o + 6, 11, 12, 2, C_OURO)
				rect(im, o + 6, 11, 12, 1, C_OURO_CLARO)
			2:
				divisa.call(7.0)
				divisa.call(12.0)
			3:
				divisa.call(5.0)
				divisa.call(9.0)
				divisa.call(13.0)
			4:
				divisa.call(3.0)
				divisa.call(6.5)
				divisa.call(10.0)
				arco.call(19.5)
			5:
				divisa.call(3.5)
				divisa.call(6.5)
				divisa.call(9.5)
				arco.call(17.0)
				arco.call(20.5)
			6:
				poly(im, PackedVector2Array([Vector2(o + 12, 5), Vector2(o + 19, 18), Vector2(o + 5, 18)]), C_OURO)
				poly(im, PackedVector2Array([Vector2(o + 12, 9), Vector2(o + 15.5, 16), Vector2(o + 8.5, 16)]), Color("b03028"))
			7:
				estrela(im, Vector2(o + 12, 12), 6.0, C_OURO)
			8:
				estrela(im, Vector2(o + 8, 12), 4.5, C_OURO)
				estrela(im, Vector2(o + 16, 12), 4.5, C_OURO)
			9:
				estrela(im, Vector2(o + 12, 8), 4.2, C_OURO)
				estrela(im, Vector2(o + 7.5, 15.5), 4.2, C_OURO)
				estrela(im, Vector2(o + 16.5, 15.5), 4.2, C_OURO)
		outline(im, o, 0, 24, 24)
	salvar(im, "sprites/ui/postos.png")


## Medalhas (Progression.MEDAL_ORDER), 32×40 cada: fita listrada em cima e a peça pendurada.
func _medalhas() -> void:
	var im := img(160, 40)
	var fitas := [
		[Color("b02a26"), Color("f0e6cf")],     # Coração de Aço
		[Color("26262c"), Color("6a6a74")],     # Sombra
		[Color("d0a050"), Color("8a5a2a")],     # Estrela do Deserto
		[Color("e8eef2"), Color("4a7ab0")],     # Estrela do Ártico
		[Color("3e6a2a"), Color("6a4a2a")],     # Estrela da Floresta
	]
	for i in 5:
		var o := i * 32
		var f: Array = fitas[i]
		# fita: listras verticais e a dobra em V embaixo
		for x in range(9, 23):
			var cor: Color = f[0] if (x - 9) / 2 % 2 == 0 else f[1]
			rect(im, o + x, 0, 1, 12, cor)
			var fundo := 12 + (2 - absi(x - 16) / 3)
			rect(im, o + x, 12, 1, maxi(fundo - 12, 0), cor)
		rect(im, o + 9, 0, 14, 1, f[0].lightened(0.25))
		# argola
		rect(im, o + 15, 14, 2, 3, C_OURO_ESC)
		match i:
			0:
				ellipse(im, o + 16, 28, 11, 11, Color("8a8e96"))
				ellipse(im, o + 16, 28, 9.5, 9.5, Color("b4b8c0"))
				ellipse(im, o + 12.5, 25.5, 3.5, 3.5, Color("c83a30"))
				ellipse(im, o + 19.5, 25.5, 3.5, 3.5, Color("c83a30"))
				poly(im, PackedVector2Array([Vector2(o + 9, 26.5), Vector2(o + 23, 26.5), Vector2(o + 16, 35)]), Color("c83a30"))
				px(im, o + 12, 24, Color("f08070"))
			1:
				ellipse(im, o + 16, 28, 11, 11, Color("1a1a20"))
				ellipse(im, o + 16, 28, 9.5, 9.5, Color("34343e"))
				ellipse(im, o + 16, 28, 6, 6, Color("8a8a96"))
				ellipse(im, o + 18.5, 26.5, 5.5, 5.5, Color("34343e"))
			_:
				var base: Color = [C_OURO, Color("c8dce8"), Color("b07a3a")][i - 2]
				ellipse(im, o + 16, 28, 11, 11, base.darkened(0.45))
				ellipse(im, o + 16, 28, 9.5, 9.5, base.darkened(0.2))
				estrela(im, Vector2(o + 16, 28.5), 8.5, base.lightened(0.45))
				px(im, o + 15, 24, Color.WHITE)
		outline(im, o, 0, 32, 40)
	salvar(im, "sprites/ui/medalhas.png")


# ================================================================ foto da dedicatória
const FOTO_W := 112
const FOTO_H := 112
## Contorno das duas pessoas na foto original (750×811), em pixels da foto.
const FOTO_SILHUETA := [Vector2(0, 811), Vector2(0, 330), Vector2(60, 285), Vector2(170, 280), Vector2(270, 315), Vector2(322, 395), Vector2(378, 372), Vector2(382, 250), Vector2(398, 110), Vector2(470, 28), Vector2(560, 8), Vector2(650, 48), Vector2(688, 150), Vector2(700, 250), Vector2(688, 330), Vector2(730, 352), Vector2(750, 360), Vector2(750, 811)]


## A foto do autor com o filho (arte_fonte/foto_familia.jpg) em pixel art: as pessoas
## reduzidas a 14 cores com contorno escuro, e atrás delas a usina desenhada.
## Não usa sorteio: não mexe nos outros desenhos.
func _foto_familia() -> void:
	# a foto original é particular e não está no repositório: sem ela, o PNG já gerado fica
	var caminho := ProjectSettings.globalize_path("res://arte_fonte/foto_familia.jpg")
	if not FileAccess.file_exists(caminho):
		print("Sem arte_fonte/foto_familia.jpg: mantido o foto_familia.png atual")
		return
	var src := Image.load_from_file(caminho)
	if src == null:
		push_error("Não foi possível ler arte_fonte/foto_familia.jpg")
		return
	src.convert(Image.FORMAT_RGBA8)
	# recorte quadrado de cima: a parte de baixo da foto é só camiseta
	var lado := mini(src.get_width(), src.get_height())
	src = src.get_region(Rect2i(0, 0, lado, lado))
	var sx := float(src.get_width()) / FOTO_W
	var sy := float(src.get_height()) / FOTO_H
	var pts := PackedVector2Array()
	for p: Vector2 in FOTO_SILHUETA:
		pts.append(Vector2(p.x / sx, p.y / sy))
	src.resize(FOTO_W, FOTO_H, Image.INTERPOLATE_LANCZOS)
	var dentro := PackedByteArray()
	dentro.resize(FOTO_W * FOTO_H)
	var gente: Array[Color] = []
	for y in FOTO_H:
		for x in FOTO_W:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				dentro[y * FOTO_W + x] = 1
				var c := src.get_pixel(x, y)
				gente.append(Color.from_hsv(c.h, clampf(c.s * 1.3, 0, 1), clampf((c.v - 0.4) * 1.3 + 0.6, 0, 1)))
	var pal := _kmeans(gente, 14)
	var im := img(FOTO_W, FOTO_H)
	var i := 0
	for y in FOTO_H:
		for x in FOTO_W:
			if dentro[y * FOTO_W + x] == 1:
				im.set_pixel(x, y, pal[_cor_proxima(pal, gente[i])])
				i += 1
			else:
				im.set_pixel(x, y, _foto_cenario(x, y))
	# contorno escuro em volta das pessoas
	for y in FOTO_H:
		for x in FOTO_W:
			if dentro[y * FOTO_W + x] == 0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < FOTO_W and q.y < FOTO_H and dentro[q.y * FOTO_W + q.x] == 0:
					im.set_pixel(x, y, C_SILHUETA)
					break
	salvar(im, "sprites/ui/foto_familia.png")


func _cor_proxima(pal: Array[Color], c: Color) -> int:
	var best := 0
	var bd := INF
	for k in pal.size():
		var p := pal[k]
		var d := (p.r - c.r) ** 2 * 0.3 + (p.g - c.g) ** 2 * 0.59 + (p.b - c.b) ** 2 * 0.11
		if d < bd:
			bd = d
			best = k
	return best


## Paleta de k cores por k-means, partindo de quantis de luminância (determinístico).
func _kmeans(cols: Array[Color], k: int) -> Array[Color]:
	var ord := cols.duplicate()
	ord.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	var pal: Array[Color] = []
	for j in k:
		pal.append(ord[int((j + 0.5) * ord.size() / k)])
	for _it in 12:
		var soma: Array[Vector3] = []
		var n: Array[int] = []
		for j in k:
			soma.append(Vector3.ZERO)
			n.append(0)
		for c in cols:
			var j := _cor_proxima(pal, c)
			soma[j] += Vector3(c.r, c.g, c.b)
			n[j] += 1
		for j in k:
			if n[j] > 0:
				var m := soma[j] / n[j]
				pal[j] = Color(m.x, m.y, m.z)
	return pal


## Cenário atrás das pessoas: céu, a muralha da usina com os pilares e a mata.
func _foto_cenario(x: int, y: int) -> Color:
	if y < 7:
		return Color("bcd4e0") if y < 4 else Color("d4e2e6")
	if y < 10:
		return Color("7a7d7c")
	if y < 58:
		var k := x % 15
		var topo := 12 + absi(k - 7)
		if k >= 3 and k <= 11 and y >= topo:
			if k == 3 or k == 11:
				return Color("5a5e5e")
			return Color("a7a9a2") if k < 7 else Color("8e918b")
		if y < 14:
			return Color("6c706e")
		return Color("3e4446") if (y / 6) % 2 == 0 else Color("464c4e")
	if y < 62:
		return Color("c0c2ba") if (x / 3) % 2 == 0 else Color("a9aba3")
	var bump := int(2 * sin(x * 0.55)) + int(sin(x * 1.7))
	if y < 66 + bump:
		return Color("8e918b")
	if y < 72 + bump:
		return Color("5c8a3a") if (x + y) % 5 else Color("74a44a")
	return Color("3e6a2e") if (x * 3 + y) % 7 else Color("2e5222")
