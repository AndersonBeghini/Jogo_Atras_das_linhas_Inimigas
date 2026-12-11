class_name Vision
## Regra de visão dos inimigos (sem oclusão; o raycast fica no inimigo).

enum Posture { RUN, WALK, CRAWL }

const FOV_DEG := 100.0
const POSTURE_FACTOR := {Posture.RUN: 1.25, Posture.WALK: 1.0, Posture.CRAWL: 0.5}
const BUSH_FACTOR := 0.4
const TRENCH_CRAWL_FACTOR := 0.3
## Perto demais: o inimigo percebe mesmo de costas.
const NEAR_ALWAYS_PX := 20.0
## Alvo sob a copa da mata: visto de mais perto.
const CANOPY_FACTOR := 0.5
## Observador dentro da mata: o mato atrapalha a vista dele também.
const OBSERVER_CANOPY_MULT := 0.7


static func effective_range(base_range: float, posture: int, in_bush: bool, in_trench: bool,
		in_canopy: bool = false) -> float:
	var r: float = base_range * POSTURE_FACTOR[posture]
	if in_canopy:
		r *= CANOPY_FACTOR
	if posture == Posture.CRAWL and in_trench:
		r *= TRENCH_CRAWL_FACTOR
	if in_bush:
		r *= BUSH_FACTOR
	return r


static func can_see(from: Vector2, facing: Vector2, to: Vector2, base_range: float,
		posture: int, in_bush: bool, in_trench: bool, in_canopy: bool = false) -> bool:
	var offset := to - from
	var dist := offset.length()
	if dist < NEAR_ALWAYS_PX:
		return true
	if dist > effective_range(base_range, posture, in_bush, in_trench, in_canopy):
		return false
	if facing == Vector2.ZERO:
		return false
	var angle := absf(rad_to_deg(facing.angle_to(offset)))
	return angle <= FOV_DEG / 2.0


## Uma marca no chão (pegada): só dentro do cone e do alcance, sem o "perto sempre vê".
static func can_see_mark(from: Vector2, facing: Vector2, to: Vector2, max_range: float) -> bool:
	var offset := to - from
	if offset.length() > max_range or facing == Vector2.ZERO:
		return false
	if offset == Vector2.ZERO:
		return true
	return absf(rad_to_deg(facing.angle_to(offset))) <= FOV_DEG / 2.0
