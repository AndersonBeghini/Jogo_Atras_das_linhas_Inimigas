class_name PhotoTarget
extends StaticBody2D
## Instalação a fotografar (objetivo "fotografar"). Usa o contrato dos alvos (grupo
## "objective", is_destroyed, sinal destroyed): `is_destroyed` aqui quer dizer "fotografada".
## Fica só na camada do mundo: não tapa o raio de visão da própria foto.

signal destroyed

const TEX := preload("res://assets/sprites/objetos/estacao.png")

var is_destroyed := false
var hit_extent := 14.0


func _ready() -> void:
	add_to_group("objective")
	collision_layer = 1
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 24)
	shape.shape = r
	add_child(shape)
	var s := Sprite2D.new()
	s.texture = TEX
	# base do desenho (y 44 do quadro 48×48) na borda de baixo da área de colisão
	s.offset = Vector2(0, -12)
	add_child(s)


## Tira a foto. Devolve false se já tinha sido fotografada.
func photograph() -> bool:
	if is_destroyed:
		return false
	is_destroyed = true
	destroyed.emit()
	return true
