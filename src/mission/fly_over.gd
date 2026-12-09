class_name FlyOver
extends Node2D
## Sobrevoo de inserção: o avião cruza o mapa pela rota; cada tiro lança a próxima
## cápsula e, depois da última, o soldado salta. No fim da rota o salto é automático.

signal pod_dropped(kit: int, pos: Vector2)
signal jumped(pos: Vector2)
signal finished

const TEX := preload("res://assets/sprites/objetos/aviao.png")
const SOUND := preload("res://assets/sfx/aviao.wav")
const SPEED := 120.0
const LATERAL_SPEED := 60.0
const EXIT_PX := 200.0
const SOUND_DB := -4.0
const SHADOW_OFFSET := Vector2(20, 36)

var path: FlightPath
## Kits (PodKit.Kit) a lançar, em ordem.
var kits: Array = []
## Nó que acompanha o avião até o salto (o jogador a bordo).
var rider: Node2D
var plane_pos := Vector2.ZERO
var has_jumped := false
var sound: AudioStreamPlayer

var _next := 0
var _plane: Sprite2D
var _shadow: Sprite2D


func _ready() -> void:
	plane_pos = path.start
	_shadow = _sprite(9)
	_shadow.modulate = Color(0, 0, 0, 0.35)
	_plane = _sprite(10)
	sound = AudioStreamPlayer.new()
	sound.stream = SOUND
	sound.bus = &"SFX"
	sound.volume_db = SOUND_DB
	add_child(sound)
	sound.play()
	_update()


func _sprite(z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = TEX
	s.rotation = path.dir.angle()
	s.z_index = z
	s.z_as_relative = false
	add_child(s)
	return s


func _physics_process(delta: float) -> void:
	var lateral := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down").dot(path.side)
	step(delta, lateral)
	if not is_queued_for_deletion() and (Input.is_action_just_pressed(&"fire") or Input.is_action_just_pressed(&"aim_fire")):
		press_fire()


func step(delta: float, lateral: float) -> void:
	plane_pos += path.dir * SPEED * delta
	if not has_jumped:
		plane_pos += path.side * clampf(lateral, -1.0, 1.0) * LATERAL_SPEED * delta
		plane_pos = path.clamp_inside(plane_pos)
		var over := path.progress(plane_pos) - path.length()
		if over >= 0.0:
			plane_pos -= path.dir * over
			while _next < kits.size():
				_drop()
			_jump()
	elif path.progress(plane_pos) >= path.length() + EXIT_PX:
		finished.emit()
		queue_free()
	_update()


func press_fire() -> void:
	if has_jumped:
		return
	if _next < kits.size():
		_drop()
	else:
		_jump()


func prompt() -> String:
	if _next < kits.size():
		return "Tiro: lançar cápsula %d/%d (%s)" % [_next + 1, kits.size(), PodKit.display_name(kits[_next])]
	return "Tiro: saltar"


func _drop() -> void:
	var k: int = kits[_next]
	_next += 1
	pod_dropped.emit(k, plane_pos)


func _jump() -> void:
	has_jumped = true
	jumped.emit(plane_pos)
	create_tween().tween_property(sound, "volume_db", -60.0, 2.5)


func _update() -> void:
	if _plane:
		_plane.global_position = plane_pos
		_shadow.global_position = plane_pos + SHADOW_OFFSET
	if rider and not has_jumped:
		rider.global_position = plane_pos
