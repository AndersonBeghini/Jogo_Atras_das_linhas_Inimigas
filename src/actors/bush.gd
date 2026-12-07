class_name Bush
extends Sprite2D
## Arbusto: quem está a até 8 px dele fica escondido (alcance de visão ×0,4).

const TEX := preload("res://assets/sprites/objetos/arbusto.png")

@export var variant := 0


func _ready() -> void:
	add_to_group("bush")
	var at := AtlasTexture.new()
	at.atlas = TEX
	at.region = Rect2((variant % 3) * 16, 0, 16, 16)
	texture = at
	z_index = 2
