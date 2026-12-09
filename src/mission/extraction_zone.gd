class_name ExtractionZone
extends Area2D
## Ponto de resgate: helicóptero pousado. Ficar 1 s dentro da área = extraído.

signal extracted

const HOLD_S := 1.0
## Prisioneiros a até esta distância do centro embarcam junto.
const RESCUE_RADIUS := 48.0
const TEX := preload("res://assets/sprites/objetos/helicoptero.png")

var _inside: Player
var _t := 0.0
var _done := false
var _heli: Sprite2D
var _frames: Array[AtlasTexture] = []
var _anim_t := 0.0
var _sound: AudioStreamPlayer2D


func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(48, 48)
	shape.shape = r
	add_child(shape)
	var marca := Polygon2D.new()
	marca.polygon = PackedVector2Array([Vector2(-24, -24), Vector2(24, -24), Vector2(24, 24), Vector2(-24, 24)])
	marca.color = Color(0.3, 1.0, 0.4, 0.12)
	marca.z_index = -3
	add_child(marca)
	for i in 2:
		var at := AtlasTexture.new()
		at.atlas = TEX
		at.region = Rect2(i * 48, 0, 48, 48)
		_frames.append(at)
	_heli = Sprite2D.new()
	_heli.texture = _frames[0]
	_heli.z_index = 5  # voa por cima de tudo, inclusive da silhueta (z 2)
	add_child(_heli)
	_sound = AudioStreamPlayer2D.new()
	_sound.stream = load("res://assets/sfx/helicoptero.wav")
	_sound.bus = &"SFX"
	_sound.volume_db = -10.0
	_sound.max_distance = 450.0
	add_child(_sound)
	_sound.play()
	body_entered.connect(func(b): if b is Player: _inside = b; _t = 0.0)
	body_exited.connect(func(b): if b is Player: _inside = null)


func _physics_process(delta: float) -> void:
	_anim_t += delta
	_heli.texture = _frames[int(_anim_t * 16.0) % 2]
	if _done or _inside == null or _inside.is_dead():
		return
	_t += delta
	if _t >= HOLD_S:
		_done = true
		extracted.emit()


## Prisioneiros libertos e vivos perto do helicóptero.
func prisoners_near() -> int:
	var n := 0
	for p in get_tree().get_nodes_in_group("prisoner"):
		if p is Prisoner and p.freed and not p.dead and p.global_position.distance_to(global_position) <= RESCUE_RADIUS:
			n += 1
	return n


func progress() -> float:
	return clampf(_t / HOLD_S, 0.0, 1.0) if _inside else 0.0
