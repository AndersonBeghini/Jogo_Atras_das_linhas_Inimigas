class_name ObjectiveTarget
extends StaticBody2D
## Alvo da missão (antena de radar ou tanque de combustível). Só o explosivo de tempo destrói.

signal destroyed

const TEXTURES := {
	&"radar": preload("res://assets/sprites/objetos/radar.png"),
	&"tanque": preload("res://assets/sprites/objetos/tanque.png"),
	&"aviao_pista": preload("res://assets/sprites/objetos/aviao_pista.png"),
	&"gerador": preload("res://assets/sprites/objetos/gerador.png"),
	&"tanque_combustivel": preload("res://assets/sprites/objetos/tanque_combustivel.png"),
}

## Moldura de cada desenho (2 quadros lado a lado), área de colisão, alcance da explosão
## e offset do sprite (o chão sob o centro do desenho fica no nó).
## Os que não estão aqui usam 32×40, 24×24, 14 e a base do desenho na borda de baixo da colisão.
const FRAMES := {&"aviao_pista": [Vector2(160, 128), Vector2(112, 28), 60.0, Vector2(0, -16)]}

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
	if cfg.size() > 3:
		_sprite.offset = cfg[3]
	else:
		# base do desenho na borda de baixo da área de colisão
		_sprite.offset = Vector2(0, col.y / 2.0 - frame.y / 2.0)
	add_child(_sprite)


func take_damage(kind: StringName) -> void:
	if is_destroyed or kind != &"time_bomb":
		return
	is_destroyed = true
	_sprite.texture = _broken
	remove_from_group("damageable")
	destroyed.emit()
