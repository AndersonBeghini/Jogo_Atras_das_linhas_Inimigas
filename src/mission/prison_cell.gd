class_name PrisonCell
extends Node2D
## Cela de grade com prisioneiros. O jogador abre ao chegar até a porta (frente, sul).
## O nó fica no meio da frente da cela; o chão dela ocupa 28×20 px acima do nó.

signal opened

const TEX := preload("res://assets/sprites/objetos/cela.png")

var is_open := false
## Prisioneiros desta cela (irmãos na árvore, para a ordenação 3/4).
var prisoners: Array[Prisoner] = []

var _sprite: Sprite2D
var _open_tex := AtlasTexture.new()
var _door_shape: CollisionShape2D


func _ready() -> void:
	var closed := AtlasTexture.new()
	closed.atlas = TEX
	closed.region = Rect2(0, 0, 32, 32)
	_open_tex.atlas = TEX
	_open_tex.region = Rect2(32, 0, 32, 32)
	_sprite = Sprite2D.new()
	_sprite.texture = closed
	_sprite.offset = Vector2(0, -14)  # base (16, 30) do quadro no nó
	add_child(_sprite)
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	for r in [Rect2(-14, -20, 28, 2), Rect2(-14, -20, 2, 20), Rect2(12, -20, 2, 20),
			Rect2(-14, -2, 8, 2), Rect2(6, -2, 8, 2), Rect2(-6, -2, 12, 2)]:
		var s := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		s.shape = rs
		s.position = r.get_center()
		walls.add_child(s)
		_door_shape = s  # a última é a porta
	var door := Area2D.new()
	door.collision_layer = 16
	door.collision_mask = 2
	var ds := CollisionShape2D.new()
	var dr := RectangleShape2D.new()
	dr.size = Vector2(16, 12)
	ds.shape = dr
	ds.position = Vector2(0, 6)
	door.add_child(ds)
	add_child(door)
	door.body_entered.connect(_on_door)


## Recompacta a fila: os vivos ocupam os lugares 0, 1, … (chamado quando um prisioneiro morre).
func reslot() -> void:
	var s := 0
	for p in prisoners:
		if is_instance_valid(p) and not p.dead:
			p.slot = s
			s += 1


func _on_door(b: Node) -> void:
	if is_open or not (b is Player) or b.is_dead() or not b.is_in_group("player"):
		return
	is_open = true
	_sprite.texture = _open_tex
	_door_shape.set_deferred("disabled", true)
	Sfx.play(self, "res://assets/sfx/pegar.ogg", global_position)
	var slot := 0
	for p in prisoners:
		if is_instance_valid(p) and not p.dead:
			p.free_and_follow(b, slot, global_position + Vector2(0, 6))
			slot += 1
	opened.emit()
