class_name Difficulty
## Tabela de dificuldade (spec 6.4). Veterano é a referência "do jeito que era".

enum Level { RECRUTA, SOLDADO, VETERANO }

const _TIME_MULT := [1.5, 1.2, 1.0]
const _VISION_MULT := [0.70, 0.85, 1.0]
const _ACCURACY := [0.35, 0.55, 0.75]
const _REACTION_S := [1.2, 0.8, 0.5]
const _HITS_TO_DIE := [4, 3, 3]
const _CAPACITY := [18, 14, 12]
const _POINTS_MULT := [0.5, 1.0, 1.5]
const _NAMES := ["Recruta", "Soldado", "Veterano"]
const _DESCRIPTIONS := [
	"Mais tempo, inimigos enxergam menos e erram mais. Aguenta quatro tiros.",
	"Um pouco mais de folga que o clássico. Aguenta três tiros.",
	"A dificuldade original do gênero. Três tiros e acabou.",
]


static func time_limit(base_s: float, level: Level) -> float:
	return base_s * _TIME_MULT[level]


static func vision_range(base_px: float, level: Level, mission_mult: float = 1.0) -> float:
	return base_px * _VISION_MULT[level] * mission_mult


static func enemy_accuracy(level: Level) -> float:
	return _ACCURACY[level]


static func enemy_reaction_s(level: Level) -> float:
	return _REACTION_S[level]


static func hits_to_die(level: Level) -> int:
	return _HITS_TO_DIE[level]


static func carry_capacity(level: Level) -> int:
	return _CAPACITY[level]


static func points_multiplier(level: Level) -> float:
	return _POINTS_MULT[level]


static func display_name(level: Level) -> String:
	return _NAMES[level]


static func description(level: Level) -> String:
	return _DESCRIPTIONS[level]
