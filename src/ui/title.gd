extends Screen
## Tela de título.

const SOLDIER := preload("res://assets/sprites/soldados/jogador.png")
const HELI := preload("res://assets/sprites/objetos/helicoptero.png")
const CHUTE := preload("res://assets/sprites/objetos/paraquedas.png")

var _heli: Sprite2D
var _t := 0.0


func _build() -> void:
	# cena de fundo: paraquedas descendo e um helicóptero cruzando
	for i in 3:
		var c := Sprite2D.new()
		c.texture = CHUTE
		c.position = Vector2(470 + i * 46, 70 + i * 34)
		c.scale = Vector2.ONE * (1.5 - i * 0.25)
		c.modulate = Color(1, 1, 1, 0.85)
		add_child(c)
		var s := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = SOLDIER
		at.region = Rect2(Vector2(2 * 4 * SoldierAnim.FRAME.x, 0), SoldierAnim.FRAME)
		s.texture = at
		s.position = c.position + Vector2(0, 16 * c.scale.y)
		s.scale = c.scale
		add_child(s)
	_heli = Sprite2D.new()
	var hat := AtlasTexture.new()
	hat.atlas = HELI
	hat.region = Rect2(0, 0, 48, 48)
	_heli.texture = hat
	_heli.scale = Vector2(2, 2)
	_heli.position = Vector2(-60, 300)
	add_child(_heli)

	var t := Tema.title("ATRÁS DAS LINHAS", 40)
	t.position = Vector2(32, 36)
	add_child(t)
	var t2 := Tema.title("INIMIGAS", 56, Tema.C_PERIGO)
	t2.position = Vector2(32, 76)
	add_child(t2)
	var sub := Tema.label("Um soldado. Pouca munição. O relógio correndo.", 16, Tema.C_APAGADO)
	sub.position = Vector2(36, 140)
	add_child(sub)
	var menu := VBoxContainer.new()
	menu.position = Vector2(36, 178)
	menu.custom_minimum_size = Vector2(170, 0)
	menu.add_theme_constant_override("separation", 6)
	add_child(menu)
	_first_focus = Tema.button("Jogar", func(): go(&"careers"))
	menu.add_child(_first_focus)
	menu.add_child(Tema.button("Opções", func(): go(&"options")))
	menu.add_child(Tema.button("Créditos", func(): go(&"credits")))
	menu.add_child(Tema.button("Sair", func(): get_tree().quit()))


func _process(delta: float) -> void:
	_t += delta
	_heli.position.x = fmod(_t * 60.0, 800.0) - 80.0
	var at: AtlasTexture = _heli.texture
	at.region.position.x = 48.0 * (int(_t * 16.0) % 2)
