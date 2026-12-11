class_name ObjectiveTarget
extends StaticBody2D
## Alvo da missão (antena de radar ou tanque de combustível). Só o explosivo de tempo destrói.

signal destroyed

const TEXTURES := {
	&"radar": preload("res://assets/sprites/objetos/radar.png"),
	&"tanque": preload("res://assets/sprites/objetos/tanque.png"),
	&"aviao_pista": preload("res://assets/sprites/objetos/aviao_pista.png"),
	&"gerador": preload("res://assets/sprites/objetos/gerador.png"),
}

## Moldura de cada desenho (2 quadros lado a lado), área de colisão e alcance da explosão.
## Os que não estão aqui usam 32×40, 24×24 e 14.
const FRAMES := {&"aviao_pista": [Vector2(80, 64), Vector2(56, 20), 30.0]}

## Desenho: &"radar", &"tanque", &"aviao_pista" ou &"gerador" (mesma moldura 2×32×40). Definir antes de entrar na árvore.
var art: StringName = &"radar"

var is_destroyed := false
var hit_extent := 14.0
var _sprite: Sprite2D
var _broken := AtlasTexture.new()


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("objective")
	collision_layer = 1 | 4
	collision_mask = 0
	var cfg: Array = FRAMES.get(art, [Vector2(32, 40), Vector2(24, 24), 14.0])
	var frame: Vector2 = cfg[0]
	var col: Vector2 = cfg[1]
	hit_extent = cfg[2]
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = col
	shape.shape = r
	add_child(shape)
	var intact := AtlasTexture.new()
	var tex: Texture2D = TEXTURES[art]
	intact.atlas = tex
	intact.region = Rect2(Vector2.ZERO, frame)
	_broken.atlas = tex
	_broken.region = Rect2(Vector2(frame.x, 0), frame)
	_sprite = Sprite2D.new()
	_sprite.texture = intact
	# base do desenho (4 px acima da borda do quadro no avião; a borda nos outros)
	# na borda de baixo da área de colisão
	var base := frame.y - (4.0 if art == &"aviao_pista" else 0.0)
	_sprite.offset = Vector2(0, col.y / 2.0 - (base - frame.y / 2.0))
	add_child(_sprite)


func take_damage(kind: StringName) -> void:
	if is_destroyed or kind != &"time_bomb":
		return
	is_destroyed = true
	_sprite.texture = _broken
	remove_from_group("damageable")
	destroyed.emit()
