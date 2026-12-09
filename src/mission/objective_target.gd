class_name ObjectiveTarget
extends StaticBody2D
## Alvo da missão (antena de radar). Só o explosivo de tempo destrói.

signal destroyed

const TEX := preload("res://assets/sprites/objetos/radar.png")

var is_destroyed := false
var hit_extent := 14.0
var _sprite: Sprite2D
var _broken := AtlasTexture.new()


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("objective")
	collision_layer = 1 | 4
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 24)
	shape.shape = r
	add_child(shape)
	var intact := AtlasTexture.new()
	intact.atlas = TEX
	intact.region = Rect2(0, 0, 32, 40)
	_broken.atlas = TEX
	_broken.region = Rect2(32, 0, 32, 40)
	_sprite = Sprite2D.new()
	_sprite.texture = intact
	# base do desenho na borda de baixo da área de colisão (24×24)
	_sprite.offset = Vector2(0, -8)
	add_child(_sprite)


func take_damage(kind: StringName) -> void:
	if is_destroyed or kind != &"time_bomb":
		return
	is_destroyed = true
	_sprite.texture = _broken
	remove_from_group("damageable")
	destroyed.emit()
