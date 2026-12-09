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
var _ignore: Array[RID] = []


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
	s.position.y = -Bullet.VISUAL_LIFT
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
	trail.position = -direction * 4 + Vector2(0, -Bullet.VISUAL_LIFT)
	add_child(trail)
	monitoring = false  # impacto por raio (ver Bullet.sweep)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step := SPEED * delta
	var to := global_position + direction * step
	var hit := Bullet.sweep(self, global_position, to, _ignore)
	while not hit.is_empty() and (hit.collider is Player or hit.collider is Prisoner):
		_ignore.append(hit.rid)
		hit = Bullet.sweep(self, global_position, to, _ignore)
	if not hit.is_empty():
		global_position = hit.position
		_explode()
		return
	global_position = to
	_travelled += step
	if _travelled >= MAX_RANGE:
		_explode()


func _explode() -> void:
	if _done:
		return
	_done = true
	Explosion.spawn(get_parent(), global_position, RADIUS, &"rocket")
	queue_free()
