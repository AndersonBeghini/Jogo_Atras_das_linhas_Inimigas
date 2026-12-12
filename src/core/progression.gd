class_name Progression
## Pontos, patentes e medalhas da carreira.

const RANKS := [
	[0, "Recruta"], [500, "Soldado"], [1500, "Cabo"], [3000, "3º Sargento"],
	[5000, "2º Sargento"], [7500, "1º Sargento"], [10500, "Subtenente"],
	[14000, "2º Tenente"], [18000, "1º Tenente"], [23000, "Capitão"],
]

const MEDAL_NAMES := {
	"sem_ferimentos": "Coração de Aço",
	"fantasma": "Sombra",
	"cenario_deserto": "Estrela do Deserto",
	"cenario_artico": "Estrela do Ártico",
	"cenario_floresta": "Estrela da Floresta",
}

## Ordem de exibição das medalhas (e das células em medalhas.png).
const MEDAL_ORDER: Array[String] = ["sem_ferimentos", "fantasma", "cenario_deserto", "cenario_artico", "cenario_floresta"]

const MEDAL_DESCRIPTIONS := {
	"sem_ferimentos": "Cumprir uma missão sem ser ferido.",
	"fantasma": "Cumprir uma missão sem disparar o alarme.",
	"cenario_deserto": "Cumprir todas as missões do deserto.",
	"cenario_artico": "Cumprir todas as missões do ártico.",
	"cenario_floresta": "Cumprir todas as missões da floresta.",
}


## Índice do posto em RANKS (0 = Recruta).
static func rank_index(points: int) -> int:
	var idx := 0
	for i in RANKS.size():
		if points >= RANKS[i][0]:
			idx = i
	return idx


## Pontos para o próximo posto; -1 no último.
static func next_rank_points(points: int) -> int:
	var i := rank_index(points)
	return RANKS[i + 1][0] if i + 1 < RANKS.size() else -1


static func rank_for(points: int) -> String:
	var result: String = RANKS[0][1]
	for r in RANKS:
		if points >= r[0]:
			result = r[1]
	return result


## Cada civil atingido pelo jogador tira esta fração dos pontos da missão.
const CIVILIAN_PENALTY := 0.25


static func mission_points(base_points: int, level: int, time_left_ratio: float, is_repeat: bool,
		civilians_hit: int = 0) -> int:
	var pts := roundi(base_points * Difficulty.points_multiplier(level)
		+ base_points * 0.5 * clampf(time_left_ratio, 0.0, 1.0))
	if civilians_hit > 0:
		pts = roundi(pts * maxf(0.0, 1.0 - CIVILIAN_PENALTY * civilians_hit))
	if is_repeat:
		pts = pts / 2
	return pts


static func medals_for(stats: Dictionary, completed_after: Dictionary, theater_ids: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(stats.get("hits_taken", 1)) == 0:
		out.append("sem_ferimentos")
	if not bool(stats.get("alarm_raised", true)):
		out.append("fantasma")
	var theater: String = stats.get("theater", "")
	if theater_ids.has(theater):
		var all_done := true
		for id in theater_ids[theater]:
			if not completed_after.has(id):
				all_done = false
				break
		if all_done:
			out.append("cenario_" + theater)
	return out
