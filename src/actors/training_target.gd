class_name TrainingTarget
extends StaticBody2D
## Alvo de treino: cai com qualquer tiro ou explosão.

signal knocked_down

const TEX := preload("res://assets/sprites/objetos/alvo.png")

var down := false
var hit_extent := 6.0
var _sprite: Sprite2D
var _down_tex := AtlasTexture.new()


func _ready() -> void:
	add_to_group("damageable")
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 6.0
	shape.shape = c
	add_child(shape)
	var up := AtlasTexture.new()
	up.atlas = TEX
	up.region = Rect2(0, 0, 16, 20)
	_down_tex.atlas = TEX
	_down_tex.region = Rect2(16, 0, 16, 20)
	_sprite = Sprite2D.new()
	_sprite.texture = up
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)


func take_damage(_kind: StringName) -> void:
	if down:
		return
	down = true
	_sprite.texture = _down_tex
	collision_layer = 0
	remove_from_group("damageable")
	knocked_down.emit()
