extends Node2D
## Arena mínima para testes de combate: chão, parede, trincheira, jogador, inimigos e bunker.

const PLAYER := preload("res://src/actors/player/player.tscn")
const ENEMY := preload("res://src/actors/enemy/soldier_enemy.tscn")
const BUNKER := preload("res://src/actors/enemy/bunker.tscn")
const NEST := preload("res://src/actors/enemy/mg_nest.tscn")

var terreno: TileMapLayer


func _ready() -> void:
	var bus := NoiseBus.new()
	bus.name = "NoiseBus"
	add_child(bus)
	terreno = TileMapLayer.new()
	terreno.name = "Terreno"
	terreno.tile_set = load("res://assets/tiles/terreno_tileset.tres")
	terreno.add_to_group("terreno")
	add_child(terreno)
	for y in 40:
		for x in 40:
			terreno.set_cell(Vector2i(x, y), 0, Terreno.AREIA)
	# parede de rocha entre o jogador (100,100) e a sentinela de baixo (100,200)
	for x in range(3, 10):
		terreno.set_cell(Vector2i(x, 9), 0, Terreno.ROCHA)
	# trincheira
	for x in range(30, 34):
		terreno.set_cell(Vector2i(x, 3), 0, Terreno.TRINCHEIRA)

	var p := PLAYER.instantiate()
	p.name = "Player"
	p.position = Vector2(100, 100)
	add_child(p)

	var e := ENEMY.instantiate()
	e.name = "Sentinela"
	e.position = Vector2(300, 400)
	e.facing = Vector2.RIGHT
	e.scan = false
	add_child(e)

	var e2 := ENEMY.instantiate()
	e2.name = "SentinelaAtrasDaParede"
	e2.position = Vector2(104, 200)
	e2.facing = Vector2.UP
	e2.scan = false
	add_child(e2)

	var b := BUNKER.instantiate()
	b.name = "Bunker"
	b.position = Vector2(500, 100)
	b.facing = Vector2.RIGHT
	add_child(b)

	var n := NEST.instantiate()
	n.name = "Ninho"
	n.position = Vector2(500, 500)
	n.facing = Vector2.RIGHT
	add_child(n)


func trench_position() -> Vector2:
	return terreno.map_to_local(Vector2i(31, 3))
