class_name CollectItem
extends Area2D
## Item do objetivo "pegar" (pasta de documentos): o jogador passa por cima e leva.
## Usa o mesmo contrato dos alvos (grupo "objective", is_destroyed, sinal destroyed).

signal destroyed

const TEX := preload("res://assets/sprites/objetos/pasta.png")

var is_destroyed := false
var hit_extent := 6.0


func _ready() -> void:
	add_to_group("objective")
	collision_layer = 16
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	shape.shape = c
	add_child(shape)
	var s := Sprite2D.new()
	s.texture = TEX
	s.offset = Vector2(0, -TEX.get_height() / 2.0)
	add_child(s)
	body_entered.connect(_on_body)


func _on_body(b: Node) -> void:
	# a bordo do avião o jogador sai do grupo "player" (e fica sem colisão)
	if is_destroyed or not (b is Player) or b.is_dead() or not b.is_in_group("player"):
		return
	is_destroyed = true
	Sfx.play(self, "res://assets/sfx/pegar.ogg", global_position)
	destroyed.emit()
	queue_free()
