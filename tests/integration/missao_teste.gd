extends MissionController
## Fase mínima de teste: 40×30 tiles, um alvo, extração, sem inimigos, 5 s de limite.


func _init() -> void:
	var d := MissionDef.new()
	d.id = "teste"
	d.theater = "deserto"
	d.index = 9
	d.title = "Teste"
	d.time_limit_s = 5.0
	d.base_points = 100
	d.objective_type = MissionDef.Objective.DESTROY
	def = d


func _build_level() -> void:
	var t := make_terrain(Vector2i(40, 30), Terreno.AREIA)
	t.name = "Terreno"
	add_marker("Insercao", Vector2(80, 400))
	add_extraction(Vector2(560, 80))
	add_objective("Alvo", Vector2(320, 240))
