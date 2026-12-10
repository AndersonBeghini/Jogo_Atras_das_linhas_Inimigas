class_name ExtractionZone
extends Area2D
## Ponto de resgate: helicóptero pousado. Encostar embarca o soldado; o helicóptero
## espera os prisioneiros libertos que vêm atrás (até BOARD_WAIT_S), decola e some.

signal extracted
signal departed

## Duração da decolagem, do embarque até sair da tela.
const TAKEOFF_S := 3.0
## Espera máxima pelos prisioneiros libertos que ainda estão chegando.
const BOARD_WAIT_S := 1.5
const LIFT_PX := 24.0
const EXIT_DIR := Vector2(0.45, -1.0)
## Prisioneiros a até esta distância do centro embarcam junto.
const RESCUE_RADIUS := 48.0
const TEX := preload("res://assets/sprites/objetos/helicoptero.png")

var boarded := false
var departed_done := false
var _wait_t := 0.0
var _flying := false
var _fly_t := 0.0
var _heli: Sprite2D
var _shadow: Polygon2D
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
	_shadow = Polygon2D.new()
	var oval := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		oval.append(Vector2(cos(a) * 20.0, sin(a) * 7.0 + 14.0))
	_shadow.polygon = oval
	_shadow.color = Color(0, 0, 0, 0.35)
	_shadow.z_index = -2
	_shadow.visible = false
	add_child(_shadow)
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
	body_entered.connect(_on_body_entered)


func _on_body_entered(b: Node2D) -> void:
	if boarded or not b is Player or b.is_dead():
		return
	boarded = true
	b.set_airborne(true)
	b.global_position = global_position


func _physics_process(delta: float) -> void:
	_anim_t += delta
	var u := clampf(_fly_t / TAKEOFF_S, 0.0, 1.0)
	_heli.texture = _frames[int(_anim_t * (16.0 + 24.0 * u)) % 2]
	if not boarded or departed_done:
		return
	if not _flying:
		_wait_t += delta
		if _prisoners_coming() == 0 or _wait_t >= BOARD_WAIT_S:
			extracted.emit()  # o controller conta os prisioneiros aqui
			_take_aboard()
			_flying = true
			_shadow.visible = true
		return
	_fly_t += delta
	u = clampf(_fly_t / TAKEOFF_S, 0.0, 1.0)
	if u < 0.5:
		var k := u / 0.5
		_heli.scale = Vector2.ONE * (1.0 + 0.5 * k)
		_heli.position.y = -LIFT_PX * k
	else:
		var k := (u - 0.5) / 0.5
		_heli.position += EXIT_DIR.normalized() * lerpf(60.0, 420.0, k) * delta
	_shadow.scale = Vector2.ONE * (1.0 - 0.6 * u)
	_shadow.color.a = 0.35 * (1.0 - u)
	_sound.volume_db = lerpf(-10.0, -40.0, u)
	if _fly_t >= TAKEOFF_S:
		departed_done = true
		_heli.visible = false
		_shadow.visible = false
		_sound.stop()
		departed.emit()


## Prisioneiros libertos e vivos que ainda não chegaram perto do helicóptero.
func _prisoners_coming() -> int:
	var n := 0
	for p in get_tree().get_nodes_in_group("prisoner"):
		if p is Prisoner and p.freed and not p.dead and p.global_position.distance_to(global_position) > RESCUE_RADIUS:
			n += 1
	return n


## Os prisioneiros que chegaram embarcam junto: somem e param de seguir.
func _take_aboard() -> void:
	for p in get_tree().get_nodes_in_group("prisoner"):
		if p is Prisoner and p.freed and not p.dead and p.global_position.distance_to(global_position) <= RESCUE_RADIUS:
			p.visible = false
			p.remove_from_group(&"prisoner")
			p.remove_from_group(&"damageable")
			p.process_mode = Node.PROCESS_MODE_DISABLED


## Prisioneiros libertos e vivos perto do helicóptero.
func prisoners_near() -> int:
	var n := 0
	for p in get_tree().get_nodes_in_group("prisoner"):
		if p is Prisoner and p.freed and not p.dead and p.global_position.distance_to(global_position) <= RESCUE_RADIUS:
			n += 1
	return n
