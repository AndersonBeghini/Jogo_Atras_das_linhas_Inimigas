class_name MissionOutcome
## Resultado da missão (spec 6.9). Precedência no mesmo frame:
## morte > abortar > extração > tempo esgotado.

enum Result { SUCCESS, FAIL_NO_OBJECTIVE, FAIL_ABORT, MIA, KIA }

const _NAMES := {
	Result.SUCCESS: "Missão cumprida",
	Result.FAIL_NO_OBJECTIVE: "Objetivo não cumprido",
	Result.FAIL_ABORT: "Missão abortada",
	Result.MIA: "Desaparecido em ação",
	Result.KIA: "Morto em combate",
}


## Retorna um Result, ou -1 se a missão continua.
static func resolve(dead: bool, aborted: bool, extracted: bool, objective_done: bool, time_expired: bool) -> int:
	if dead:
		return Result.KIA
	if aborted:
		return Result.FAIL_ABORT
	if extracted:
		return Result.SUCCESS if objective_done else Result.FAIL_NO_OBJECTIVE
	if time_expired:
		return Result.MIA
	return -1


## Resgate: basta um prisioneiro embarcar junto com o jogador.
static func rescue_ok(rescued: int) -> bool:
	return rescued >= 1


static func ends_career(r: int) -> bool:
	return r == Result.MIA or r == Result.KIA


static func display_name(r: int) -> String:
	return _NAMES.get(r, "")
