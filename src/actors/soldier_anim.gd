class_name SoldierAnim
extends AnimatedSprite2D
## Animações do soldado a partir da folha gerada (6 estados × 5 direções × 4 quadros).
## Soldado em pé (3/4): quadro FRAME, pé na origem do nó.
## As direções O, SO e NO são espelhadas de L, SE e NE.

const FRAME := Vector2i(16, 24)
const STATES := ["idle", "walk", "run", "crawl", "shoot", "dead"]
const FPS := {"idle": 2.0, "walk": 8.0, "run": 12.0, "crawl": 5.0, "shoot": 14.0, "dead": 1.0}
## dir_index (0=L, sentido horário) -> [coluna desenhada, espelhar]
const DIR_MAP := [[0, false], [1, false], [2, false], [1, true], [0, true], [3, true], [4, false], [3, false]]

## Nadando: o desenho desce SINK px e só a cabeça (linhas 0–10 do quadro) fica acima da água.
const SINK := 11.0
## Linha da água em coordenadas locais com o desenho afundado: o topo do quadro fica em -13.
const WATER_Y := -2.0
const WATER_SHADER := """
shader_type canvas_item;
uniform float water_y = -2.0;
varying float local_y;
void vertex() { local_y = VERTEX.y; }
void fragment() { if (local_y > water_y) { discard; } }
"""

static var _frames_cache: Dictionary = {}
static var _water_mat: ShaderMaterial

## Afundado no rio (só a cabeça aparece).
var submerged := false

var _state := "idle"
var _col := 0


func setup(sheet_path: String) -> void:
	if not _frames_cache.has(sheet_path):
		_frames_cache[sheet_path] = _build(load(sheet_path))
	sprite_frames = _frames_cache[sheet_path]
	offset = Vector2(0, -FRAME.y / 2)
	play("idle_0")
	var r := Ondas.new()
	r.name = "Ondas"
	r.visible = false
	add_child(r)


## Liga/desliga o "nado": desce o desenho, corta abaixo da linha d'água e mostra as ondas.
func set_submerged(on: bool) -> void:
	if on == submerged:
		return
	submerged = on
	offset.y = -FRAME.y / 2 + (SINK if on else 0.0)
	if on and _water_mat == null:
		var sh := Shader.new()
		sh.code = WATER_SHADER
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = sh
		_water_mat.set_shader_parameter("water_y", WATER_Y)
	material = _water_mat if on else null
	get_node("Ondas").visible = on


## Ondinhas em volta da cabeça de quem nada.
class Ondas extends Node2D:
	const LIGHT := Color(0.85, 0.95, 1.0, 0.75)
	const DARK := Color(0.05, 0.15, 0.25, 0.35)
	var _t := 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _ellipse(c: Vector2, r: Vector2, col: Color, w: float) -> void:
		var pts := PackedVector2Array()
		for i in 17:
			var a := TAU * i / 16.0
			pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_polyline(pts, col, w)

	func _draw() -> void:
		var c := Vector2(0, SoldierAnim.WATER_Y)
		# sombra da água em volta do pescoço e a espuma na linha d'água
		_ellipse(c, Vector2(6, 2), DARK, 2.0)
		_ellipse(c, Vector2(7, 2.5), LIGHT, 1.0)
		# anel que se abre e some
		var k := fmod(_t, 1.2) / 1.2
		var ring := LIGHT
		ring.a = 0.6 * (1.0 - k)
		_ellipse(c, Vector2(8 + 6 * k, 3 + 2 * k), ring, 1.0)


static func _build(tex: Texture2D) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for s in STATES.size():
		for d in 5:
			var anim := "%s_%d" % [STATES[s], d]
			sf.add_animation(anim)
			sf.set_animation_speed(anim, FPS[STATES[s]])
			sf.set_animation_loop(anim, STATES[s] != "dead")
			for f in 4:
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2((d * 4 + f) * FRAME.x, s * FRAME.y, FRAME.x, FRAME.y)
				sf.add_frame(anim, at)
	return sf


func show_state(state: String, facing: Vector2, speed_scale_: float = 1.0) -> void:
	var m: Array = DIR_MAP[InputDirs.dir_index(facing if facing != Vector2.ZERO else Vector2.RIGHT)]
	flip_h = m[1]
	speed_scale = speed_scale_
	if state == _state and m[0] == _col:
		return
	_state = state
	_col = m[0]
	var anim := "%s_%d" % [state, _col]
	if state == "dead":
		play(anim)
		frame = 0
		pause()
	else:
		var f := frame
		play(anim)
		frame = f % 4
