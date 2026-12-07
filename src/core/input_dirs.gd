class_name InputDirs
## Converte a entrada analógica/teclado em 8 direções (controle clássico).

const DEADZONE := 0.3


static func to_8dir(v: Vector2) -> Vector2:
	if v.length() < DEADZONE:
		return Vector2.ZERO
	var step := PI / 4.0
	var a := roundf(v.angle() / step) * step
	return Vector2.from_angle(a).snapped(Vector2(0.0001, 0.0001)).normalized()


## 0 = leste, crescendo no sentido horário na tela (2 = sul, 4 = oeste, 6 = norte).
static func dir_index(v: Vector2) -> int:
	return posmod(roundi(v.angle() / (PI / 4.0)), 8)
