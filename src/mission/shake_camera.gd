class_name ShakeCamera
extends Camera2D
## Câmera que segue o jogador e treme com explosões.

var _strength := 0.0


func _ready() -> void:
	add_to_group("camera_shake")
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0


func shake(amount: float) -> void:
	_strength = maxf(_strength, amount)


func _process(delta: float) -> void:
	if _strength > 0.05:
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _strength
		_strength = lerpf(_strength, 0.0, delta * 8.0)
	else:
		offset = Vector2.ZERO
