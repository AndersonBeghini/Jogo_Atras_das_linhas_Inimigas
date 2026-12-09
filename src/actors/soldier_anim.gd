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

static var _frames_cache: Dictionary = {}

var _state := "idle"
var _col := 0


func setup(sheet_path: String) -> void:
	if not _frames_cache.has(sheet_path):
		_frames_cache[sheet_path] = _build(load(sheet_path))
	sprite_frames = _frames_cache[sheet_path]
	offset = Vector2(0, -FRAME.y / 2)
	play("idle_0")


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
