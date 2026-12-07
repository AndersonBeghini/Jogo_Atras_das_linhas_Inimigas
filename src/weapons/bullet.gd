class_name Bullet
extends Area2D
## Projétil de fuzil/metralhadora. Do jogador: acerta inimigos e alvos. Do inimigo: acerta o jogador.

const SPEED := 400.0
const PROJ_TEX := preload("res://assets/sprites/objetos/projeteis.png")

var direction := Vector2.RIGHT
var max_range := 220.0
var from_player := true
var _travelled := 0.0


static func spawn(parent: Node, pos: Vector2, dir: Vector2, p_from_player: bool, p_range: float = 220.0) -> Bullet:
	var b := Bullet.new()
	b.direction = dir.normalized()
	b.from_player = p_from_player
	b.max_range = p_range
	parent.add_child(b)
	b.global_position = pos
	return b


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1 | 2
	monitorable = false
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 1.5
	shape.shape = c
	add_child(shape)
	var s := Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = PROJ_TEX
	at.region = Rect2(0, 0, 8, 8)
	s.texture = at
	s.rotation = direction.angle()
	add_child(s)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	var step := SPEED * delta
	position += direction * step
	_travelled += step
	if _travelled >= max_range:
		queue_free()


func _on_body(body: Node) -> void:
	if is_queued_for_deletion():
		return
	if body is Player:
		if from_player:
			return
		if body.apply_hit():
			queue_free()
		return
	if body.is_in_group("enemy"):
		if not from_player:
			return
		body.take_damage(&"bullet")
		queue_free()
		return
	if body.has_method("take_damage"):
		body.take_damage(&"bullet")
	queue_free()
