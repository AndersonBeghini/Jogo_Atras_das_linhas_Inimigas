extends GutTest


func test_expira_no_tempo():
	var p := Pegadas.new()
	var a := p.add(Vector2.ZERO, Vector2.DOWN, 0.0)
	var f := p.add(Vector2(10, 0), Vector2.DOWN, 0.0, true)
	assert_true(p.alive(a, 39.9))
	assert_true(p.alive(f, 19.9))
	assert_false(p.alive(f, 20.1))
	assert_almost_eq(p.alpha(a, 20.0), 0.5, 0.01)
	p.prune(40.1)
	assert_false(p.alive(a, 40.1))
	assert_eq(p.entries().size(), 0)


func test_vida_configuravel():
	var p := Pegadas.new()
	p.life_s = 15.0
	var a := p.add(Vector2.ZERO, Vector2.DOWN, 0.0)
	assert_false(p.alive(a, 15.1))


func test_teto():
	var p := Pegadas.new()
	for i in Pegadas.MAX + 5:
		p.add(Vector2(i, 0), Vector2.RIGHT, 0.0)
	assert_eq(p.entries().size(), Pegadas.MAX)
	# as mais velhas saíram
	assert_eq(p.entries()[0].pos, Vector2(5, 0))


func test_ids_crescentes():
	var p := Pegadas.new()
	var a := p.add(Vector2.ZERO, Vector2.DOWN, 0.0)
	var b := p.add(Vector2.ZERO, Vector2.DOWN, 0.0)
	assert_gt(b, a)
	assert_eq(p.pos_of(b), Vector2.ZERO)


func test_mais_nova_visivel():
	var p := Pegadas.new()
	p.add(Vector2(0, 0), Vector2.RIGHT, 0.0)
	var b := p.add(Vector2(10, 0), Vector2.RIGHT, 1.0)
	p.add(Vector2(500, 0), Vector2.RIGHT, 2.0)
	assert_eq(p.newest_visible(3.0, func(pos: Vector2) -> bool: return pos.x < 100), b)
	assert_eq(p.newest_visible(3.0, func(_pos: Vector2) -> bool: return false), -1)


func test_mais_nova_ignora_expirada():
	var p := Pegadas.new()
	var a := p.add(Vector2(0, 0), Vector2.RIGHT, 0.0)
	p.add(Vector2(10, 0), Vector2.RIGHT, 1.0, true)  # fraca: vence aos 21 s
	assert_eq(p.newest_visible(25.0, func(_pos: Vector2) -> bool: return true), a)


func test_trilha_segue_para_a_mais_nova():
	var p := Pegadas.new()
	var a := p.add(Vector2(0, 0), Vector2.RIGHT, 0.0)
	var b := p.add(Vector2(12, 0), Vector2.RIGHT, 0.4)
	var c := p.add(Vector2(24, 0), Vector2.RIGHT, 0.8)
	p.add(Vector2(300, 0), Vector2.RIGHT, 1.2)  # longe demais: não liga
	assert_eq(p.next_on_trail(a, 1.5), b)
	assert_eq(p.next_on_trail(b, 1.5), c)
	assert_eq(p.next_on_trail(c, 1.5), -1)


func test_trilha_de_pegada_apagada():
	var p := Pegadas.new()
	var a := p.add(Vector2(0, 0), Vector2.RIGHT, 0.0)
	p.add(Vector2(12, 0), Vector2.RIGHT, 0.4)
	p.prune(100.0)
	assert_eq(p.next_on_trail(a, 100.0), -1)
	assert_false(p.alive(a, 100.0))


func test_trilha_prefere_o_mesmo_dono():
	# soldado (1) e prisioneiro (2) andando juntos: as marcas se intercalam
	var p := Pegadas.new()
	var a0 := p.add(Vector2(0, 0), Vector2.RIGHT, 0.0, false, 1)
	p.add(Vector2(-6, 0), Vector2.RIGHT, 0.1, false, 2)
	var a1 := p.add(Vector2(12, 0), Vector2.RIGHT, 0.4, false, 1)
	p.add(Vector2(6, 0), Vector2.RIGHT, 0.5, false, 2)
	var a2 := p.add(Vector2(24, 0), Vector2.RIGHT, 0.8, false, 1)
	assert_eq(p.next_on_trail(a0, 1.0), a1)
	assert_eq(p.next_on_trail(a1, 1.0), a2)


func test_trilha_sem_marca_do_mesmo_dono_usa_outra():
	var p := Pegadas.new()
	var a0 := p.add(Vector2(0, 0), Vector2.RIGHT, 0.0, false, 1)
	var b := p.add(Vector2(10, 0), Vector2.RIGHT, 0.2, false, 2)
	assert_eq(p.next_on_trail(a0, 1.0), b)
