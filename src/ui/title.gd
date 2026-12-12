extends Screen
## Tela de título: entardecer no deserto com um paraquedista em contraluz (titulo_fundo.png,
## gerado por tools/gerar_arte.gd), um avião de transporte cruzando o céu e lançando
## paraquedistas, o nome do jogo em letras cromadas e o menu.

const BG := preload("res://assets/sprites/ui/titulo_fundo.png")
const PLANE := preload("res://assets/sprites/ui/aviao_perfil.png")
const CHUTIST := preload("res://assets/sprites/ui/paraquedista_perfil.png")

const PLANE_Y := 56.0
const PLANE_SPEED := 38.0
## Quanto tempo entre um salto e outro enquanto o avião está sobre a tela.
const DROP_EVERY_S := 1.6
const FALL_SPEED := 13.0
const DRIFT_SPEED := 5.0
## Paraquedistas somem atrás das mesas, perto do horizonte.
const FADE_FROM_Y := 170.0
const GONE_Y := 205.0
## Só salta com a porta neste trecho: descendo e derivando para a esquerda, ninguém passa
## na frente do soldado pintado no fundo (de x 460 em diante).
const DROP_MIN_X := 120.0
const DROP_MAX_X := 420.0
## Porta do avião em relação ao centro do sprite (96×32).
const DOOR := Vector2(14, 4)

const CHROME_SHADER := """
shader_type canvas_item;
uniform float y0 = 0.0;
uniform float y1 = 32.0;
uniform vec4 c0 : source_color;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform vec4 c3 : source_color;
uniform vec4 c4 : source_color;
varying float ly;
void vertex() { ly = VERTEX.y; }
void fragment() {
	float t = clamp((ly - y0) / (y1 - y0), 0.0, 1.0);
	t = floor(t * 12.0) / 12.0;
	vec3 col;
	if (t < 0.5) col = mix(c0.rgb, c1.rgb, t / 0.5);
	else if (t < 0.59) col = c2.rgb;
	else col = mix(c3.rgb, c4.rgb, (t - 0.59) / 0.41);
	COLOR = vec4(col, texture(TEXTURE, UV).a * COLOR.a);
}
"""
## Cromo prateado (céu claro em cima, linha do horizonte escura, reflexo quente da areia embaixo).
const CHROME_SILVER := [Color("ffffff"), Color("b8c4dc"), Color("3a3450"), Color("c07848"), Color("ffd8a0")]
## Cromo vermelho para "INIMIGAS".
const CHROME_RED := [Color("ffe0d0"), Color("f05a40"), Color("4a0c10"), Color("b02a20"), Color("ff9a70")]

var _plane: Sprite2D
var _chutes: Node2D
var _drop_t := 0.0
var _t := 0.0


func _background() -> void:
	var bg := TextureRect.new()
	bg.name = "Fundo"
	bg.texture = BG
	bg.stretch_mode = TextureRect.STRETCH_KEEP
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_chutes = Node2D.new()
	_chutes.name = "Paraquedistas"
	add_child(_chutes)
	_plane = Sprite2D.new()
	_plane.name = "Aviao"
	_plane.texture = PLANE
	_plane.position = Vector2(470, PLANE_Y)
	add_child(_plane)
	# alguns já no ar quando a tela abre
	for p in [Vector2(392, 92), Vector2(318, 128), Vector2(420, 150)]:
		_spawn_chute(p, 1.0)
	# sombra à esquerda para o menu e o título se destacarem do céu
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.04, 0.02, 0.08, 0.6))
	g.set_color(1, Color(0.04, 0.02, 0.08, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 320
	gt.height = 4
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2.ZERO
	shade.size = Vector2(320, 360)
	add_child(shade)


func _build() -> void:
	_logo("ATRÁS DAS LINHAS", 34, Vector2(30, 20), CHROME_SILVER)
	_logo("INIMIGAS", 64, Vector2(27, 50), CHROME_RED)
	var stripe := ColorRect.new()
	stripe.color = Color("f08a40")
	stripe.position = Vector2(32, 128)
	stripe.size = Vector2(236, 2)
	add_child(stripe)
	var sub := Tema.label("Um soldado. Pouca munição. O relógio correndo.", 16, Tema.C_TEXTO)
	sub.position = Vector2(32, 134)
	add_child(sub)
	var menu := VBoxContainer.new()
	menu.position = Vector2(34, 176)
	menu.custom_minimum_size = Vector2(170, 0)
	menu.add_theme_constant_override("separation", 6)
	add_child(menu)
	_first_focus = Tema.button("Jogar", func(): go(&"careers"))
	menu.add_child(_first_focus)
	menu.add_child(Tema.button("Opções", func(): go(&"options")))
	menu.add_child(Tema.button("Créditos", func(): go(&"credits")))
	menu.add_child(Tema.button("Sair", func(): get_tree().quit()))


## Letreiro cromado: sombra projetada, contorno escuro e o texto com degradê metálico.
func _logo(text: String, size: int, pos: Vector2, stops: Array) -> void:
	var drop := Tema.title(text, size, Color("12060e"))
	drop.position = pos + Vector2(3, 4)
	drop.add_theme_constant_override("outline_size", 6)
	drop.add_theme_color_override("font_outline_color", Color("12060e"))
	drop.add_theme_constant_override("shadow_offset_x", 0)
	drop.add_theme_constant_override("shadow_offset_y", 0)
	add_child(drop)
	var edge := Tema.title(text, size, Color("1e1020"))
	edge.position = pos
	edge.add_theme_constant_override("outline_size", 4)
	edge.add_theme_color_override("font_outline_color", Color("1e1020"))
	add_child(edge)
	var chrome := Tema.title(text, size, Color.WHITE)
	chrome.position = pos
	chrome.add_theme_constant_override("shadow_offset_x", 0)
	chrome.add_theme_constant_override("shadow_offset_y", 0)
	chrome.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var sh := Shader.new()
	sh.code = CHROME_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	# faixa vertical das letras maiúsculas dentro do Label
	var font: Font = Tema.TITLE_FONT
	var asc := font.get_ascent(size)
	mat.set_shader_parameter("y0", asc - size * 0.72)
	mat.set_shader_parameter("y1", asc)
	for i in 5:
		mat.set_shader_parameter("c%d" % i, stops[i])
	chrome.material = mat
	add_child(chrome)


func _spawn_chute(pos: Vector2, open: float = 0.0) -> void:
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = CHUTIST
	at.region = Rect2(0, 0, 32, 48)
	s.texture = at
	s.position = pos
	s.set_meta(&"open", open)
	s.set_meta(&"phase", randf() * TAU)
	s.scale = Vector2.ONE * lerpf(0.25, 1.0, open)
	_chutes.add_child(s)


func _process(delta: float) -> void:
	_t += delta
	_plane.position.x -= PLANE_SPEED * delta
	if _plane.position.x < -80.0:
		_plane.position.x = 760.0
	_drop_t -= delta
	if _drop_t <= 0.0 and _plane.position.x + DOOR.x > DROP_MIN_X and _plane.position.x + DOOR.x < DROP_MAX_X:
		_drop_t = DROP_EVERY_S
		_spawn_chute(_plane.position + DOOR)
	for s: Sprite2D in _chutes.get_children():
		var open: float = s.get_meta(&"open")
		if open < 1.0:
			# queda livre curta enquanto o velame abre
			open = minf(1.0, open + delta * 1.5)
			s.set_meta(&"open", open)
			s.scale = Vector2.ONE * lerpf(0.25, 1.0, open)
			s.position.y += lerpf(40.0, FALL_SPEED, open) * delta
		else:
			s.position.y += FALL_SPEED * delta
		var ph: float = s.get_meta(&"phase")
		s.position.x -= DRIFT_SPEED * delta
		s.rotation = sin(_t * 1.3 + ph) * 0.12
		var at: AtlasTexture = s.texture
		at.region.position.x = 32.0 if sin(_t * 1.3 + ph) > 0.0 else 0.0
		s.modulate.a = clampf((GONE_Y - s.position.y) / (GONE_Y - FADE_FROM_Y), 0.0, 1.0)
		if s.position.y >= GONE_Y:
			s.queue_free()
