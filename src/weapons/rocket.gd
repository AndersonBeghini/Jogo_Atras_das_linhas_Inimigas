class_name Rocket
extends Area2D
## Foguete portátil: 250 px/s, explode no primeiro impacto (raio 24) ou após 300 px.

const SPEED := 250.0
const MAX_RANGE := 300.0
const RADIUS := 24.0
const PROJ_TEX := preload("res://assets/sprites/objetos/projeteis.png")
const SMOKE := preload("res://assets/sprites/particulas/fumaca.png")

var direction := Vector2.RIGHT
var _travelled := 0.0
var _done := false


static func fire(parent: Node, pos: Vector2, dir: Vector2) -> Rocket:
	var r := Rocket.new()
	r.direction = dir.normalized()
	parent.add_child(r)
	r.global_position = pos
	return r


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 2
	monitorable = false
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 2.0
	shape.shape = c
	add_child(shape)
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = PROJ_TEX
	at.region = Rect2(32, 0, 8, 8)
	s.texture = at
	s.rotation = direction.angle()
	add_child(s)
	var trail := CPUParticles2D.new()
	trail.texture = SMOKE
	trail.amount = 16
	trail.lifetime = 0.6
	trail.local_coords = false
	trail.gravity = Vector2.ZERO
	trail.scale_amount_min = 0.12
	trail.scale_amount_max = 0.25
	trail.color = Color(0.8, 0.78, 0.74, 0.6)
	trail.position = -direction * 4
	add_child(trail)
	body_entered.connect(func(body):
		if body is Player:
			return
		_explode())


func _physics_process(delta: float) -> void:
	var step := SPEED * delta
	position += direction * step
	_travelled += step
	if _travelled >= MAX_RANGE:
		_explode()


func _explode() -> void:
	if _done:
		return
	_done = true
	Explosion.spawn(get_parent(), global_position, RADIUS, &"rocket")
	queue_free()
