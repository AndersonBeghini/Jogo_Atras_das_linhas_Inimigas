class_name Silhueta
extends AnimatedSprite2D
## Cópia translúcida do sprite do soldado, desenhada por cima de tudo (z absoluto).
## Onde nada cobre o soldado ela cai sobre os mesmos pixels e não muda a imagem;
## onde algo alto (parede, rocha, torre, arbusto) cobre, o soldado aparece translúcido.

const ALPHA := 0.45
const Z := 2

var source: SoldierAnim


func _init() -> void:
	z_index = Z
	z_as_relative = false
	self_modulate.a = ALPHA


func follow(src: SoldierAnim) -> void:
	source = src
	sprite_frames = src.sprite_frames
	if animation != src.animation:
		animation = src.animation
	frame = src.frame
	flip_h = src.flip_h
	offset = src.offset
	material = src.material
	position = src.position
	modulate = src.modulate
	self_modulate.a = ALPHA * src.self_modulate.a


func _process(_delta: float) -> void:
	if source != null and is_instance_valid(source):
		follow(source)
