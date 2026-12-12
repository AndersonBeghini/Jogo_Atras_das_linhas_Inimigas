class_name CareerCard
extends PanelContainer
## Ficha do soldado na tela de carreiras: insígnia do posto, progresso até a próxima promoção,
## a escada dos postos (conquistados acesos) e as medalhas (as que faltam em sombra).

signal play_pressed

const RANK_ART := preload("res://assets/sprites/ui/postos.png")
const MEDAL_ART := preload("res://assets/sprites/ui/medalhas.png")
const DIM := Color(0.22, 0.22, 0.22, 0.85)

var progress: ProgressBar
var play_button: Button

var _badge: TextureRect
var _name: Label
var _rank: Label
var _info: Label
var _next: Label
var _ranks_box: HBoxContainer
var _medals_title: Label
var _medals_box: HBoxContainer


func _init() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	_badge = TextureRect.new()
	_badge.custom_minimum_size = Vector2(48, 48)
	_badge.stretch_mode = TextureRect.STRETCH_SCALE
	_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_badge)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	head.add_child(hv)
	_name = Tema.title("", 18, Tema.C_TEXTO)
	hv.add_child(_name)
	_rank = Tema.label("", 16, Tema.C_DESTAQUE)
	hv.add_child(_rank)
	_info = Tema.label("", 16, Tema.C_APAGADO)
	hv.add_child(_info)
	_next = Tema.label("", 16)
	v.add_child(_next)
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size = Vector2(0, 8)
	v.add_child(progress)
	v.add_child(Tema.label("Postos", 16, Tema.C_APAGADO))
	_ranks_box = HBoxContainer.new()
	_ranks_box.add_theme_constant_override("separation", 2)
	v.add_child(_ranks_box)
	for i in Progression.RANKS.size():
		var r := _icon(RANK_ART, Rect2(i * 24, 0, 24, 24))
		r.set_meta(&"index", i)
		_ranks_box.add_child(r)
	_medals_title = Tema.label("", 16, Tema.C_APAGADO)
	v.add_child(_medals_title)
	_medals_box = HBoxContainer.new()
	_medals_box.add_theme_constant_override("separation", 10)
	v.add_child(_medals_box)
	for i in Progression.MEDAL_ORDER.size():
		var m := _icon(MEDAL_ART, Rect2(i * 32, 0, 32, 40))
		m.set_meta(&"id", Progression.MEDAL_ORDER[i])
		_medals_box.add_child(m)
	play_button = Tema.button("Jogar com este soldado", func(): play_pressed.emit())
	v.add_child(play_button)


func _icon(atlas: Texture2D, region: Rect2) -> TextureRect:
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = region
	var t := TextureRect.new()
	t.texture = at
	t.custom_minimum_size = region.size
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.set_meta(&"earned", false)
	return t


## Preenche a ficha com a carreira.
func show_career(c: Career) -> void:
	var idx := Progression.rank_index(c.points)
	var at := AtlasTexture.new()
	at.atlas = RANK_ART
	at.region = Rect2(idx * 24, 0, 24, 24)
	_badge.texture = at
	_name.text = c.name
	_rank.text = c.rank()
	_info.text = "%s · %d pts · %d missões" % [Difficulty.display_name(c.level), c.points, c.missions_flown]
	var nxt := Progression.next_rank_points(c.points)
	progress.min_value = Progression.RANKS[idx][0]
	if nxt < 0:
		_next.text = "Posto máximo alcançado!"
		progress.max_value = c.points
	else:
		_next.text = "Próximo: %s (faltam %d pts)" % [Progression.RANKS[idx + 1][1], nxt - c.points]
		progress.max_value = nxt
	progress.value = c.points
	for r: TextureRect in _ranks_box.get_children():
		var i: int = r.get_meta(&"index")
		var earned := i <= idx
		r.set_meta(&"earned", earned)
		r.modulate = Color.WHITE if earned else DIM
		r.tooltip_text = "%s (%d pts)%s" % [Progression.RANKS[i][1], Progression.RANKS[i][0],
			" — posto atual" if i == idx else ""]
	var n := 0
	for m: TextureRect in _medals_box.get_children():
		var id: String = m.get_meta(&"id")
		var earned := c.medals.has(id)
		n += int(earned)
		m.set_meta(&"earned", earned)
		m.modulate = Color.WHITE if earned else DIM
		m.tooltip_text = "%s%s\n%s" % [Progression.MEDAL_NAMES[id], "" if earned else " (ainda não)",
			Progression.MEDAL_DESCRIPTIONS[id]]
	_medals_title.text = "Medalhas (%d de %d)" % [n, Progression.MEDAL_ORDER.size()]


func rank_icons() -> Array:
	return _ranks_box.get_children()


func medal_icons() -> Array:
	return _medals_box.get_children()
