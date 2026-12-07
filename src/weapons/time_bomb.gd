class_name TimeBomb
extends Node2D
## Explosivo de tempo: plantado no chão, explode após 10 s (raio 40). Único que destrói o radar.

const FUSE_S := 10.0
const RADIUS := 40.0
const PROJ_TEX := preload("res://assets/sprites/objetos/projeteis.png")

var _left := FUSE_S
var _sprite: Sprite2D
var _on := AtlasTexture.new()
var _off := AtlasTexture.new()
var _last_tick := -1


static func plant(parent: Node, pos: Vector2) -> TimeBomb:
	var b := TimeBomb.new()
	parent.add_child(b)
	b.global_position = pos
	return b


func time_left() -> float:
	return _left


func _ready() -> void:
	z_index = -1
	_on.atlas = PROJ_TEX
	_on.region = Rect2(16, 0, 8, 8)
	_off.atlas = PROJ_TEX
	_off.region = Rect2(24, 0, 8, 8)
	_sprite = Sprite2D.new()
	_sprite.texture = _on
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_left -= delta
	var sec := int(ceil(_left))
	if sec != _last_tick:
		_last_tick = sec
		Sfx.play(self, "res://assets/sfx/tique.ogg", global_position, -6.0, 0.0)
	var blink_rate := 2.0 if _left > 3.0 else 8.0
	_sprite.texture = _on if fmod(_left * blink_rate, 1.0) > 0.5 else _off
	if _left <= 0.0:
		Explosion.spawn(get_parent(), global_position, RADIUS, &"time_bomb")
		queue_free()
