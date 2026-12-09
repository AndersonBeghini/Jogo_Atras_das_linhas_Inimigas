extends GutTest
## A rota começa no lado oposto à inserção (fundo do território inimigo) e termina
## na borda da inserção: o salto automático cai perto dela, nunca no resgate.

const DESERTO := Rect2(0, 0, 2560, 1600)
const TREINO := Rect2(0, 0, 960, 640)


func test_insertion_near_bottom_flies_down_from_top():
	var f := FlightPath.for_map(DESERTO, Vector2(1288, 1496))
	assert_eq(f.start, Vector2(1288, 16))
	assert_eq(f.end, Vector2(1288, 1584))
	assert_eq(f.dir, Vector2(0, 1))
	assert_eq(f.length(), 1568.0)


func test_insertion_near_left_flies_left_from_right():
	var f := FlightPath.for_map(TREINO, Vector2(72, 488))
	assert_eq(f.start, Vector2(944, 488))
	assert_eq(f.end, Vector2(16, 488))
	assert_eq(f.dir, Vector2(-1, 0))


func test_insertion_near_top_flies_up_from_bottom():
	var f := FlightPath.for_map(TREINO, Vector2(500, 40))
	assert_eq(f.start, Vector2(500, 624))
	assert_eq(f.dir, Vector2(0, -1))


func test_insertion_near_right_flies_right_from_left():
	var f := FlightPath.for_map(TREINO, Vector2(930, 300))
	assert_eq(f.start, Vector2(16, 300))
	assert_eq(f.dir, Vector2(1, 0))


func test_progress_and_clamp():
	var f := FlightPath.for_map(DESERTO, Vector2(1288, 1496))
	assert_eq(f.progress(Vector2(1288, 516)), 500.0)
	assert_eq(f.clamp_inside(Vector2(-50, 800)), Vector2(16, 800))
	assert_eq(f.clamp_inside(Vector2(3000, -9)), Vector2(2544, 16))
