class_name MissionDef
extends Resource
## Dados de uma missão (texto, tempo, pontos, cena da fase).

## Novos tipos sempre no fim: o valor numérico fica salvo nos .tres.
enum Objective { NONE, DESTROY, COLLECT, RESCUE, PHOTO }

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
## Multiplica o alcance de visão dos inimigos (noite = 0,7).
@export var vision_mult: float = 1.0
## Explosivos de tempo necessários (DESTROY): abaixo disso o briefing avisa.
@export var bombs_needed: int = 1
## Quanto duram as pegadas na neve, em segundos (nevasca = 15).
@export var footprint_life_s: float = 40.0
