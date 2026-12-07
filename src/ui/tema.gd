class_name Tema
## Tema visual da interface: fonte pixel, cores de campanha militar.

const FONT := preload("res://assets/fonts/pixel.ttf")
const TITLE_FONT := preload("res://assets/fonts/titulo.ttf")

const C_TEXTO := Color("f0e6cf")
const C_DESTAQUE := Color("f2c14e")
const C_PERIGO := Color("e0533d")
const C_OK := Color("8cc152")
const C_FUNDO := Color("1b1f17")
const C_PAINEL := Color("2a3122")
const C_BORDA := Color("596b3e")
const C_APAGADO := Color("8a8676")

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = 16
	t.set_color("font_color", "Label", C_TEXTO)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	var normal := _box(C_PAINEL, C_BORDA)
	var hover := _box(Color("3a4530"), C_DESTAQUE)
	var pressed := _box(Color("4a5a36"), C_DESTAQUE)
	var disabled := _box(Color("22261c"), Color("3a3e32"))
	for s in ["normal", "focus", "hover", "pressed", "disabled"]:
		t.set_stylebox(s, "Button", {"normal": normal, "focus": hover, "hover": hover, "pressed": pressed, "disabled": disabled}[s])
	t.set_color("font_color", "Button", C_TEXTO)
	t.set_color("font_focus_color", "Button", C_DESTAQUE)
	t.set_color("font_hover_color", "Button", C_DESTAQUE)
	t.set_color("font_pressed_color", "Button", C_DESTAQUE)
	t.set_color("font_disabled_color", "Button", C_APAGADO)
	t.set_stylebox("panel", "PanelContainer", _box(Color(C_FUNDO, 0.92), C_BORDA, 6))
	t.set_stylebox("normal", "LineEdit", _box(Color("12150f"), C_BORDA))
	t.set_stylebox("focus", "LineEdit", _box(Color("12150f"), C_DESTAQUE))
	t.set_color("font_color", "LineEdit", C_TEXTO)
	t.set_stylebox("slider", "HSlider", _box(Color("12150f"), C_BORDA, 2))
	t.set_stylebox("grabber_area", "HSlider", _box(C_BORDA, C_BORDA, 2))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(C_DESTAQUE, C_DESTAQUE, 2))
	t.set_stylebox("background", "ProgressBar", _box(Color("12150f"), C_BORDA, 1))
	t.set_stylebox("fill", "ProgressBar", _box(C_OK, C_OK, 1))
	_theme = t
	return t


static func _box(bg: Color, border: Color, pad: int = 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.content_margin_left = pad + 2
	s.content_margin_right = pad + 2
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


static func label(text: String, size: int = 16, color: Color = C_TEXTO) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func title(text: String, size: int = 32, color: Color = C_DESTAQUE) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", TITLE_FONT)
	return l


static func button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func():
		Sfx.ui(b, "res://assets/sfx/clique.ogg")
		on_press.call())
	return b
