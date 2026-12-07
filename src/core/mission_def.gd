class_name MissionDef
extends Resource
## Dados de uma missão (texto, tempo, pontos, cena da fase).

enum Objective { NONE, DESTROY }

@export var id: String = ""
## "treino", "deserto", "artico" ou "floresta"
@export var theater: String = ""
## 1–4 dentro do cenário; 0 no treino
@export var index: int = 0
@export var title: String = ""
@export_multiline var briefing: String = ""
## Tempo no Veterano, em segundos. 0 = sem limite.
@export var time_limit_s: float = 0.0
@export var base_points: int = 0
@export var objective_type: Objective = Objective.NONE
@export var scene_path: String = ""
@export var is_training: bool = false
