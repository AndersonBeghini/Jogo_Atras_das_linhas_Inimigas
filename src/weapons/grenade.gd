class_name Grenade
extends Node2D
## Granada: voa em arco até o alvo em 0,8 s e explode (raio 32).

const FLIGHT_S := 0.8
const RANGE := 120.0
const RADIUS := 32.0
const ARC_HEIGHT := 14.0
const PROJ_TEX := preload("res://assets/sprites/objetos/projeteis.png")

var from := Vector2.ZERO
var to := Vector2.ZERO
var _t := 0.0
var _sprite: Sprite2D


static func throw(parent: Node, p_from: Vector2, p_to: Vector2) -> Grenade:
	var g := Grenade.new()
	g.from = p_from
	g.to = p_to
	parent.add_child(g)
	g.global_position = p_from
	return g


func _ready() -> void:
	z_index = 4
	_sprite = Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = PROJ_TEX
	at.region = Rect2(8, 0, 8, 8)
	_sprite.texture = at
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta / FLIGHT_S
	var k := minf(_t, 1.0)
	global_position = from.lerp(to, k)
	_sprite.position.y = -sin(k * PI) * ARC_HEIGHT
	_sprite.rotation += delta * 12.0
	if _t >= 1.0:
		Explosion.spawn(get_parent(), global_position, RADIUS, &"grenade")
		queue_free()
