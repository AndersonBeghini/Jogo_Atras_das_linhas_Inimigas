class_name Mine
extends Area2D
## Mina terrestre: quase invisível; aparece a 24 px para quem rasteja. Explode ao contato.

const REVEAL_PX := 24.0
const RADIUS := 24.0
const TEX := preload("res://assets/sprites/objetos/mina.png")

var hit_extent := 3.0
var _sprite: Sprite2D
var _armed := true


func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	shape.shape = c
	add_child(shape)
	_sprite = Sprite2D.new()
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = Rect2(8, 0, 8, 8)
	_sprite.texture = at
	_sprite.z_index = -3
	add_child(_sprite)
	body_entered.connect(func(b): if b is Player or b is SoldierEnemy: detonate())


func _process(_delta: float) -> void:
	var p = get_tree().get_first_node_in_group("player")
	var alpha := 0.12
	if p is Player and p.posture == Vision.Posture.CRAWL and p.global_position.distance_to(global_position) <= REVEAL_PX:
		alpha = 1.0
	_sprite.modulate.a = alpha


## Explosões próximas também detonam a mina.
func take_damage(_kind: StringName) -> void:
	detonate.call_deferred()


func detonate() -> void:
	if not _armed:
		return
	_armed = false
	remove_from_group("damageable")
	Explosion.spawn(get_parent(), global_position, RADIUS, &"grenade")
	queue_free()
