extends MissionController
## Fase de teste configurável: 60×40 tiles (areia ou `fill`), inserção, extração e o que `build` montar.

var build: Callable
var objective := MissionDef.Objective.DESTROY
var night_mult := 1.0
## Chão da fase (neve nos testes do Ártico).
var fill := Terreno.AREIA
## Duração das pegadas (MissionDef.footprint_life_s).
var footprint_life := 40.0


func _build_level() -> void:
	var d := MissionDef.new()
	d.id = "teste_obj"
	d.theater = "deserto"
	d.index = 9
	d.title = "Teste"
	d.time_limit_s = 60.0
	d.base_points = 100
	d.objective_type = objective
	d.vision_mult = night_mult
	d.footprint_life_s = footprint_life
	def = d
	var t := make_terrain(Vector2i(60, 40), fill)
	t.name = "Terreno"
	add_marker("Insercao", Vector2(80, 560))
	add_extraction(Vector2(880, 80))
	if build.is_valid():
		build.call(self)
