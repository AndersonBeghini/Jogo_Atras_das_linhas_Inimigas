class_name Mine
extends Area2D
## Mina terrestre: quase invisível de longe; a até 48 px aparece em parte para quem anda
## e por inteiro para quem rasteja. Explode ao contato.

const REVEAL_PX := 48.0
const ALPHA_FAR := 0.12
const ALPHA_WALK := 0.6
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
	var alpha := ALPHA_FAR
	if p is Player and p.global_position.distance_to(global_position) <= REVEAL_PX:
		alpha = 1.0 if p.posture == Vision.Posture.CRAWL else ALPHA_WALK
	_sprite.modulate.a = alpha


func visibility() -> float:
	return _sprite.modulate.a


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
