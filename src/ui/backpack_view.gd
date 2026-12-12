class_name BackpackView
extends Control
## Mochila aberta desenhada no planejamento: o compartimento é dividido em espaços, um por unidade
## de capacidade; cada item ocupa tantos espaços quanto pesa (Loadout.COST), com o ícone no meio.
## Mochila cheia = carga cheia. Com peso demais, os espaços a mais ficam vermelhos.

const BAG := preload("res://assets/sprites/ui/mochila.png")
const ICONS := preload("res://assets/sprites/ui/itens_carga.png")
## Compartimento (coordenadas da imagem da mochila).
const INTERIOR := Rect2(26, 15, 236, 46)
## Altura dos ícones dentro do compartimento (o aviso fica embaixo).
const ICON_Y := 6.0
## Largura de cada ícone dentro da célula de 40×16 (célula = índice em Loadout.ORDER).
const ICON_W := {&"rifle_mag": 8, &"grenades": 12, &"time_bombs": 20, &"rockets": 40, &"medkits": 16}
## Os grandes primeiro, como quem arruma uma mochila.
const PLACE_ORDER: Array[StringName] = [&"rockets", &"time_bombs", &"medkits", &"grenades", &"rifle_mag"]

var counts: Dictionary = {}
var over := false
var capacity := 12
## Espaços desenhados: a capacidade, ou a carga se passar dela.
var slots := 12
var cap_label: Label
var warn_label: Label

var _placed: Array = []
## Índices dos espaços onde começa uma costura (entre itens e nos espaços vazios).
var _seams: Array[int] = []


func _init() -> void:
	custom_minimum_size = Vector2(288, 76)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap_label = _label(Vector2(196, -2), Tema.C_TEXTO)
	warn_label = _label(Vector2(30, 44), Tema.C_PERIGO)


func _label(pos: Vector2, color: Color) -> Label:
	var l := Tema.label("", 16, color)
	l.position = pos
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color("12160c"))
	add_child(l)
	return l


## Atualiza os itens, a carga e os avisos.
func show_load(p_counts: Dictionary, used: int, cap: int, warnings: Array) -> void:
	counts = p_counts.duplicate()
	over = used > cap
	capacity = cap
	slots = maxi(cap, used)
	cap_label.text = "Carga %d/%d" % [used, cap]
	cap_label.add_theme_color_override("font_color", Tema.C_PERIGO if over else Tema.C_TEXTO)
	warn_label.text = " ".join(warnings)
	_layout()
	queue_redraw()


## Ícones posicionados: [{item, rect}] em coordenadas da mochila.
func placed() -> Array:
	return _placed


## Largura de um espaço (uma unidade de carga).
func cell_w() -> float:
	return INTERIOR.size.x / maxf(slots, 1)


func _layout() -> void:
	_placed = []
	_seams = []
	var slot := 0
	var cw := cell_w()
	for item in PLACE_ORDER:
		var cost: int = Loadout.COST[item]
		var w: float = ICON_W[item]
		for i in int(counts.get(item, 0)):
			var center := INTERIOR.position.x + (slot + cost / 2.0) * cw
			var x := clampf(roundf(center - w / 2.0), INTERIOR.position.x, INTERIOR.end.x - w)
			_placed.append({"item": item, "rect": Rect2(x, INTERIOR.position.y + ICON_Y, w, 16),
				"slots": Rect2(INTERIOR.position.x + slot * cw, INTERIOR.position.y, cost * cw, INTERIOR.size.y)})
			slot += cost
			_seams.append(slot)
	for i in range(slot + 1, slots):
		_seams.append(i)


func _draw() -> void:
	draw_texture(BAG, Vector2.ZERO)
	var cw := cell_w()
	# fundo dos espaços ocupados, mais claro
	for p in _placed:
		var r: Rect2 = p.slots
		draw_rect(r.grow(-1.0), Color("2e3a22"))
	# espaços além da capacidade, em vermelho
	for i in range(capacity, slots):
		draw_rect(Rect2(INTERIOR.position.x + i * cw, INTERIOR.position.y, cw, INTERIOR.size.y), Color(0.85, 0.2, 0.15, 0.35))
	# costuras entre os espaços
	for i in _seams:
		if i <= 0 or i >= slots:
			continue
		var x := roundf(INTERIOR.position.x + i * cw)
		for y in range(int(INTERIOR.position.y) + 2, int(INTERIOR.end.y) - 1, 3):
			draw_rect(Rect2(x, y, 1, 2), Color("4a5a32"))
	for p in _placed:
		var idx := Loadout.ORDER.find(p.item)
		var r: Rect2 = p.rect
		draw_texture_rect_region(ICONS, r, Rect2(idx * 40, 0, r.size.x, 16))
	if over:
		draw_rect(Rect2(INTERIOR.position - Vector2(3, 3), INTERIOR.size + Vector2(6, 6)), Tema.C_PERIGO, false, 2.0)
