# Perspectiva 3/4 — Plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Redesenhar o jogo em perspectiva 3/4 (soldados de pé, objetos com altura, ordenação por profundidade, silhueta translúcida atrás de coisas altas) sem mudar nenhuma regra do jogo.

**Architecture:** A física continua toda na base (tiles e formas de colisão atuais). A altura é só desenho: soldados e objetos ganham sprites com origem no pé; os tiles sólidos ganham uma camada de desenho separada (`Relevo`), montada automaticamente a partir do `Terreno` depois de `_build_level()`. O `MissionController` passa a ordenar por Y (`y_sort_enabled`), e cada soldado tem uma cópia translúcida do próprio sprite desenhada por cima de tudo, que só aparece onde algo alto o cobre.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1; arte gerada por `tools/gerar_arte.gd`.

**Spec:** `docs/superpowers/specs/2026-12-08-perspectiva-3-4-design.md` (prévia aprovada: `Temporarios/previa_3q.gd`, cujas grades de pixel `FRENTE`, `COSTAS`, `LADO`, `RASTEJA` e funções `pedra`, `parede`, `sacos`, `bunker`, `torre`, `ninho`, `arbusto` são o ponto de partida do desenho).

## Global Constraints

- Nenhuma regra muda: movimento, colisão, visão, balas, explosões, minas, tempo, dificuldade, mapas das fases. A suíte atual de testes de regra passa sem alteração.
- A área visível não muda: tela lógica 640×360, tile de 16 px, mesma câmera.
- Arte só por `tools/gerar_arte.gd` + `powershell -ExecutionPolicy Bypass -File dev/gerar_arte.ps1` (roda 2 vezes com importação no meio). Nunca editar PNG à mão.
- Assinaturas dos helpers de fase (`make_terrain`, `paint`, `paint_rect`, `add_enemy`, `add_tower`, `add_nest`, `add_bunker`, `add_mine`, `add_bush`, `add_objective`, `add_extraction`, `spawn_pod`) não mudam; `levels/*.gd` não é editado.
- Camadas de física e grupos do CLAUDE.md não mudam.
- Paletas: jogador `JOGADOR`, inimigo `INIMIGO` (já em `tools/gerar_arte.gd`). Luz de cima à esquerda: sombra para a direita/baixo. Contorno `C_CONTORNO`.
- Testes: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1` (falha com qualquer `SCRIPT ERROR` ou sem "All tests passed"). Tipos explícitos para valores vindos de `Variant`.
- Arquivos temporários em `Temporarios/`. Commits terminam com `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Mina escondida atrás de relevo:** uma mina no tile logo acima de uma rocha/concreto fica coberta pela face alta → deve continuar visível. (Teste na Tarefa 3.)
2. **Soldado coberto por parede/rocha/bunker/torre:** jogador e inimigos vivos aparecem translúcidos por cima; mortos não. (Teste na Tarefa 2.)
3. **Guarda da torre desenhado atrás da própria torre:** o guarda tem que ficar na frente da estrutura, em cima da plataforma. (Teste na Tarefa 5.)
4. **Bunker/ninho voltados para direções diagonais ou para cima:** o desenho escolhido tem que ser o mais próximo, e a colisão rotacionada continua igual à de hoje. (Teste na Tarefa 6.)
5. **Salto de paraquedas e cápsulas caindo:** paraquedas e helicóptero continuam por cima de tudo durante a descida/voo. (Teste na Tarefa 5.)

---

### Task 1: Folha de soldados em pé (16×24)

**Files:**
- Modify: `tools/gerar_arte.gd` (`gerar_soldado`, `_desenhar_soldado`)
- Modify: `src/actors/soldier_anim.gd`
- Modify: `src/ui/title.gd:20-27`
- Test: `tests/unit/test_assets.gd`

**Interfaces:**
- Produces: `SoldierAnim.FRAME := Vector2i(16, 24)`; o sprite do soldado tem o pé na origem do nó (`centered = true`, `offset = Vector2(0, -12)`). Folha: mesmas linhas (`STATES`) e colunas (5 direções × 4 quadros) de hoje, cada quadro 16×24 → imagem 320×144.

- [ ] **Step 1: Atualizar o teste de tamanho da folha e adicionar o teste do pé na origem**

```gdscript
func test_soldier_sheet_size():
	for who in ["jogador", "inimigo"]:
		var t: Texture2D = load("res://assets/sprites/soldados/%s.png" % who)
		assert_eq(t.get_width(), 16 * 5 * 4, who)
		assert_eq(t.get_height(), 24 * 6, who)

func test_soldier_feet_at_origin():
	var a := SoldierAnim.new()
	a.setup("res://assets/sprites/soldados/jogador.png")
	assert_eq(a.offset, Vector2(0, -12))
	var tex: AtlasTexture = a.sprite_frames.get_frame_texture(&"idle_2", 0)
	assert_eq(tex.region.size, Vector2(16, 24))
	a.free()
```

- [ ] **Step 2: Rodar e ver falhar** — `dev/testes.ps1 "-gtest=res://tests/unit/test_assets.gd"` → FAIL (altura 96 ≠ 144; offset).

- [ ] **Step 3: Desenhar os soldados em pé no gerador.** Trocar o desenho analítico girado por grades de pixel por direção, como na prévia. Colunas desenhadas (mesma ordem de `DIRS` hoje): L (`LADO`), SE (frente 3/4: `FRENTE` com cabeça/arma deslocadas para a direita), S (`FRENTE`), NE (costas 3/4), N (`COSTAS`). Estados: `idle` (parado, 4 quadros quase iguais, respiração de 1 px), `walk`/`run` (pernas alternando; `run` com passada maior e tronco 1 px inclinado), `crawl` (deitado, altura ≤ 8 px, na base do quadro; para S/N, deitado em escorço), `shoot` (arma à frente, clarão `ffe680` no quadro 0), `dead` (caído, mancha `C_SANGUE`). Sombra elíptica `C_SOMBRA` no pé (exceto `dead`). Paletas `JOGADOR`/`INIMIGO` mapeadas para os caracteres `h H u U p q k` da prévia.

- [ ] **Step 4: `SoldierAnim`** — região `Rect2((d * 4 + f) * 16, s * 24, 16, 24)` usando `FRAME`; `offset = Vector2(0, -12)` em `setup`. `title.gd`: região do quadro com `SoldierAnim.FRAME` (linha 0, coluna 2 = S).

- [ ] **Step 5: Regerar a arte e rodar todos os testes** — `dev/gerar_arte.ps1`, depois `dev/testes.ps1` → "All tests passed".

- [ ] **Step 6: Commit** — `feat: soldados em pé (3/4), quadros 16x24`

---

### Task 2: Ordenação por profundidade e silhueta translúcida

**Files:**
- Create: `src/actors/silhueta.gd`
- Modify: `src/mission/mission_controller.gd` (`_ready`, `_enemies`)
- Modify: `src/actors/player/player.gd` (`_ready`, `_update_anim`)
- Modify: `src/actors/enemy/soldier_enemy.gd` (`_ready`, morte em `:232-234`)
- Modify: `src/actors/bush.gd:16` (`z_index = 0`)
- Test: `tests/integration/test_perspectiva.gd` (novo)

**Interfaces:**
- Consumes: `SoldierAnim` (Task 1).
- Produces: `class_name Silhueta extends AnimatedSprite2D` com `func follow(src: SoldierAnim) -> void` (copia `sprite_frames`, `animation`, `frame`, `flip_h`, `offset`, `modulate` a cada quadro) e `const ALPHA := 0.45`, `const Z := 2` (`z_as_relative = false`). `Player.silhueta: Silhueta` e `SoldierEnemy.silhueta: Silhueta`. `MissionController` com `y_sort_enabled = true`; nó `Inimigos` com `y_sort_enabled = true`.

Por que funciona: a silhueta fica sempre por cima (z 2) com alfa 0,45; onde nada cobre o soldado ela cai sobre os mesmos pixels e não muda nada; onde algo alto cobre, ela aparece translúcida.

- [ ] **Step 1: Testes**

```gdscript
# test_perspectiva.gd — mesmo before_each/after_each de test_mission_flow.gd (missao_teste.tscn, skip_parachute)
func test_world_is_y_sorted():
	assert_true(m.y_sort_enabled)
	assert_true(m.get_node("Inimigos").y_sort_enabled)

func test_player_has_silhouette_on_top():
	var s: Silhueta = m.player.silhueta
	assert_not_null(s)
	assert_eq(s.z_index, Silhueta.Z)
	assert_false(s.z_as_relative)
	assert_almost_eq(s.self_modulate.a, Silhueta.ALPHA, 0.01)

func test_silhouette_follows_animation():
	m.player.facing = Vector2.UP
	await wait_physics_frames(2)
	assert_eq(m.player.silhueta.animation, m.player._anim.animation)
	assert_eq(m.player.silhueta.flip_h, m.player._anim.flip_h)

func test_dead_enemy_has_no_silhouette():
	var e: SoldierEnemy = m.get_tree().get_first_node_in_group("enemy")
	e.take_damage(&"bullet")  # usar o caminho de morte que os testes de combate já usam
	await wait_physics_frames(2)
	assert_false(e.silhueta.visible)

func test_bush_sorts_with_actors():
	var b: Bush = m.add_bush(Vector2(400, 400))
	assert_eq(b.z_index, 0)
```

(Se `missao_teste.tscn` não tiver inimigo, criar com `m.add_enemy(...)` no próprio teste e chamar `m._setup_enemies()`.)

- [ ] **Step 2: Rodar e ver falhar** — `dev/testes.ps1 "-gtest=res://tests/integration/test_perspectiva.gd"`.

- [ ] **Step 3: Implementar.** `Silhueta.follow` chamado no `_process` do dono, depois da animação. No jogador, a silhueta também copia `self_modulate` do arbusto (`0.55`) multiplicado por `ALPHA`. Inimigo: `silhueta.visible = false` ao morrer. `MissionController._ready`: `y_sort_enabled = true` antes de `_build_level()`; `_enemies()` cria `Inimigos` com `y_sort_enabled = true`. Ajustar z: arbusto 0; torre (`add_tower`) fica para a Task 5; manter `Terreno` em −10, mina −3, cone −1, corpos −2, paraquedas 8, cápsula caindo 6, helicóptero 3, placa 4, granada 4.

- [ ] **Step 4: Rodar todos os testes** → "All tests passed".

- [ ] **Step 5: Commit** — `feat: ordenação por profundidade e silhueta translúcida dos soldados`

---

### Task 3: Relevo dos tiles sólidos (rocha, concreto, sacos)

**Files:**
- Modify: `src/core/terreno.gd`
- Modify: `tools/gerar_arte.gd` (`gerar_terreno`, novo `_gerar_relevo`, novo `_criar_tileset_relevo`)
- Create (gerados): `assets/tiles/relevo.png`, `assets/tiles/relevo_tileset.tres`
- Modify: `src/mission/mission_controller.gd` (novo `_build_relief()`, chamado em `_ready` logo após `_build_level()`)
- Test: `tests/unit/test_terreno.gd` (novo), `tests/integration/test_perspectiva.gd`, `tests/unit/test_assets.gd` (`REQUIRED` + relevo)

**Interfaces:**
- Produces em `Terreno`:
  - `const ALTURA := {ROCHA: 14, CONCRETO: 28, SACOS: 10}` (px acima do tile).
  - `const RELEVO := [ROCHA, CONCRETO, SACOS]` (linha do atlas do relevo = índice aqui).
  - `static func relief_mask(n: bool, s: bool, w: bool, e: bool) -> int` → `int(n) | int(s) << 1 | int(w) << 2 | int(e) << 3` (vizinho do mesmo material).
  - `static func relief_atlas(material: Vector2i, mask: int) -> Vector2i` → `Vector2i(mask, RELEVO.find(material))`.
- Atlas do relevo: 16 colunas (máscaras) × 3 linhas (materiais), cada tile 16×48; `texture_origin = Vector2i(0, 16)` para o pé do desenho coincidir com a borda de baixo da célula; `y_sort_origin` na base (8). Sem física (camadas de física vazias).
- `MissionController._build_relief() -> void`: cria `TileMapLayer` `"Relevo"` (`y_sort_enabled = true`, `z_index = 0`, tileset `relevo_tileset.tres`) e, para cada célula do `Terreno` cujo atlas está em `Terreno.RELEVO`, põe `relief_atlas(material, mask)` na mesma célula.

Desenho por máscara: `s` falso → face frontal de altura `ALTURA` com contorno embaixo; `n` falso → borda do topo; `w`/`e` falsos → acabamento lateral (contorno e canto arredondado na rocha); vizinhos iguais → emenda sem contorno. O topo é desenhado deslocado `ALTURA` px para cima. Rocha: pedras irregulares (função `pedra` da prévia), variando por máscara. Concreto: parede da prévia com juntas a cada 16 px. Sacos: fileiras de sacos da prévia. O tile 16×16 de chão desses três materiais no `terreno.png` vira areia escura com sombra (a altura sai do relevo).

- [ ] **Step 1: Testes**

```gdscript
# tests/unit/test_terreno.gd
func test_relief_mask():
	assert_eq(Terreno.relief_mask(false, false, false, false), 0)
	assert_eq(Terreno.relief_mask(true, false, false, false), 1)
	assert_eq(Terreno.relief_mask(false, true, true, true), 14)

func test_relief_atlas():
	assert_eq(Terreno.relief_atlas(Terreno.CONCRETO, 5), Vector2i(5, 1))

# tests/integration/test_perspectiva.gd
func test_relief_layer_mirrors_solid_cells():
	var t := m.terrain()
	var r: TileMapLayer = m.get_node("Relevo")
	assert_true(r.y_sort_enabled)
	for c in t.get_used_cells():
		var at := t.get_cell_atlas_coords(c)
		assert_eq(r.get_cell_source_id(c) != -1, at in Terreno.RELEVO, str(c))

func test_relief_tiles_have_no_physics():
	var ts: TileSet = load("res://assets/tiles/relevo_tileset.tres")
	assert_eq(ts.get_physics_layers_count(), 0)

func test_no_mine_hidden_by_relief_in_real_levels():
	for path in ["res://levels/treino.tscn", "res://levels/deserto_1.tscn"]:
		var lvl: MissionController = load(path).instantiate()
		lvl.skip_parachute = true
		add_child_autofree(lvl)
		var t := lvl.terrain()
		for mine in lvl.find_children("*", "Mine", true, false):
			for c in t.get_used_cells():
				var at := t.get_cell_atlas_coords(c)
				if at in Terreno.RELEVO:
					var art := Rect2(Vector2(c) * 16.0 - Vector2(0, Terreno.ALTURA[at]), Vector2(16, 16 + Terreno.ALTURA[at]))
					assert_false(art.has_point(mine.position) and mine.position.y < c.y * 16.0, "%s mina %s atrás de %s" % [path, mine.position, c])
```

- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar `Terreno` e `_build_relief`; gerar `relevo.png` e o tileset no gerador; `dev/gerar_arte.ps1`.**
- [ ] **Step 4: Se o teste da mina falhar numa fase real:** a mina não pode mudar de lugar (regra/mapa); em vez disso, a mina e a marca de alerta passam a ordenar por Y (z 0 em vez de −3/−2, com a marca desenhada acima do sprite) para ficar na frente da face — e o teste troca a verificação por `mine.z_index == 0`. Registrar no relatório qual caminho foi usado.
- [ ] **Step 5: Rodar todos os testes** → "All tests passed".
- [ ] **Step 6: Commit** — `feat: relevo 3/4 dos tiles sólidos`

---

### Task 4: Chão — trincheira e borda da grama

**Files:**
- Modify: `tools/gerar_arte.gd` (`gerar_terreno`; novo `_gerar_bordas`)
- Create (gerados): `assets/tiles/bordas.png`, `assets/tiles/bordas_tileset.tres`
- Modify: `src/mission/mission_controller.gd` (`_build_relief` também monta `"Bordas"`)
- Test: `tests/integration/test_perspectiva.gd`

**Interfaces:**
- Consumes: `Terreno.relief_mask` (Task 3).
- Produces: `TileMapLayer "Bordas"` (`z_index = -9`, sem física): em cada célula que **não** é grama e tem vizinho N/S/O/L de grama (`GRAMA`/`GRAMA2`), tile de franja com `relief_mask(grama_n, grama_s, grama_w, grama_e)` (atlas 16×1, tiles 16×16). Franja: tufos irregulares de 2–4 px saindo da grama para dentro da areia.

Trincheira (tile `TRINCHEIRA` no `terreno.png`): fundo `4a3420`, faixa superior `7a5a3a` de 6 px (parede do fundo), linha `5a4128` abaixo dela, borda inferior `ead1a0` de 1 px, como na prévia. O soldado rastejando na trincheira **não** é recortado pela borda (decisão: o sprite rastejando já é baixo; recorte fica fora do escopo).

- [ ] **Step 1: Teste**

```gdscript
func test_grass_fringe_next_to_grass():
	var t := m.terrain()
	m.paint([Vector2i(5, 5)], Terreno.GRAMA)
	m._build_relief()
	var b: TileMapLayer = m.get_node("Bordas")
	assert_ne(b.get_cell_source_id(Vector2i(5, 6)), -1)
	assert_eq(b.get_cell_atlas_coords(Vector2i(5, 6)), Vector2i(Terreno.relief_mask(true, false, false, false), 0))
	assert_eq(b.get_cell_source_id(Vector2i(5, 5)), -1)
```

(`_build_relief` precisa ser idempotente: recria `Relevo` e `Bordas` se já existirem.)

- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar e regerar a arte. Step 4: Todos os testes passam.**
- [ ] **Step 5: Commit** — `feat: trincheira 3/4 e borda da grama`

---

### Task 5: Objetos em 3/4 (arbusto, radar, cápsula, placa, alvo, arame, helicóptero, paraquedas, torre)

**Files:**
- Modify: `tools/gerar_arte.gd` (`_arbusto`, `_radar`, `_capsula`, `_placa`, `_alvo`, `_arame`, `_helicoptero`, `_torre`)
- Modify: `src/actors/bush.gd`, `src/mission/objective_target.gd`, `src/mission/supply_pod.gd`, `src/actors/training_target.gd`, `src/actors/hazards/barbed_wire.gd`, `src/mission/extraction_zone.gd`, `src/mission/mission_controller.gd` (`add_tower`, `add_sign`)
- Modify: `src/actors/enemy/soldier_enemy.gd` (guarda de torre desenhado no alto)
- Test: `tests/integration/test_perspectiva.gd`, `tests/unit/test_assets.gd`

**Interfaces:**
- Cada sprite: `centered = true` e `offset.y = -(altura_do_quadro / 2)` para o pé do desenho ficar na posição do nó; nenhuma posição de nó, forma de colisão ou grupo muda.
- `SoldierEnemy.TOWER_LIFT := 30.0`: em `mode == "tower"`, `_anim.position.y = -TOWER_LIFT` (e a silhueta segue). A torre de `add_tower` é um `Sprite2D` com `position = pos - Vector2(0, 1)` (base 1 px acima do guarda, para o guarda ordenar na frente) e `z_index = 0`; o inimigo da torre deixa de ter `z_index = 1`.
- Quadros: arbusto 3 variantes 20×24; radar 2 quadros 32×40 (intacto/destruído); cápsula 12×16; placa 16×20; alvo 2 quadros 16×20; arame 16×16 (estacas com altura); torre 2 quadros 40×64 (intacta/destruída, sem o guarda); helicóptero 2 quadros 48×48 (mantém); paraquedas mantém.

- [ ] **Step 1: Testes**

```gdscript
func test_tower_guard_in_front_of_tower():
	var e := m.add_tower(Vector2(300, 300), Vector2.DOWN)
	var torre: Sprite2D = m.get_children().filter(func(n): return n is Sprite2D and n.position.distance_to(Vector2(300, 300)) <= 1.0)[0]
	assert_lt(torre.position.y, e.global_position.y)
	assert_eq(e.z_index, 0)
	assert_eq(e._anim.position.y, -SoldierEnemy.TOWER_LIFT)

func test_flying_things_stay_on_top():
	var ext: ExtractionZone = m.get_node("Extracao")
	assert_gt(ext._heli.z_index, Silhueta.Z)
	var pod := m.spawn_pod(0, Vector2(200, 200), true)
	assert_gt(pod._chute.z_index, Silhueta.Z)

func test_bush_base_at_node():
	var b: Bush = m.add_bush(Vector2(400, 400))
	assert_true(b.centered)
	assert_eq(b.offset.y, -b.texture.get_size().y / 2.0)
```

- [ ] **Step 2: Rodar e ver falhar.**
- [ ] **Step 3: Implementar desenhos (partindo de `torre`, `arbusto` da prévia) e offsets; helicóptero `z_index` passa de 3 para 5 e paraquedas do salto fica em 8 (ambos > `Silhueta.Z`).**
- [ ] **Step 4: Regerar arte e rodar todos os testes.**
- [ ] **Step 5: Commit** — `feat: objetos em 3/4 e guarda no alto da torre`

---

### Task 6: Bunker e ninho com desenho por direção

**Files:**
- Modify: `src/actors/enemy/turret_base.gd` (`_ready`, nova função estática)
- Modify: `src/actors/enemy/bunker.gd`, `src/actors/enemy/mg_nest.gd` (`_config`)
- Modify: `tools/gerar_arte.gd` (`_bunker`, `_ninho`)
- Test: `tests/unit/test_turret_art.gd` (novo), `tests/integration/test_perspectiva.gd`

**Interfaces:**
- `static func TurretBase.art_dir(facing: Vector2) -> int`: 0 = S, 1 = N, 2 = L, 3 = O (arredonda para o eixo mais próximo; empate na diagonal vai para S/N).
- Folha: colunas = 4 direções × 2 estados (`dir * 2 + destruído`), um quadro por célula; O é L espelhado (`flip_h`), então a folha só desenha S, N, L (3 × 2 quadros). Bunker 40×36, ninho 32×28. `_config()` continua retornando `[textura, tamanho_do_quadro, meia_largura, meia_altura, bloqueia_visão]` com o novo tamanho de quadro; as meias medidas de colisão não mudam (13×9 e 9×9).
- O sprite deixa de girar (`rotation = 0`, `offset.y = -altura/2`); a forma de colisão continua com `rotation = facing.angle() - PI / 2.0`, como hoje.

- [ ] **Step 1: Testes**

```gdscript
# tests/unit/test_turret_art.gd
func test_art_dir():
	assert_eq(TurretBase.art_dir(Vector2.DOWN), 0)
	assert_eq(TurretBase.art_dir(Vector2.UP), 1)
	assert_eq(TurretBase.art_dir(Vector2.RIGHT), 2)
	assert_eq(TurretBase.art_dir(Vector2.LEFT), 3)
	assert_eq(TurretBase.art_dir(Vector2(1, 1)), 0)
	assert_eq(TurretBase.art_dir(Vector2(1, -0.4)), 2)

# test_perspectiva.gd
func test_turret_collision_unchanged_and_sprite_upright():
	var b := m.add_bunker(Vector2(300, 200), Vector2.RIGHT)
	var shape: CollisionShape2D = b.find_children("*", "CollisionShape2D", false, false)[0]
	assert_almost_eq(shape.rotation, Vector2.RIGHT.angle() - PI / 2.0, 0.001)
	assert_eq(b._sprite.rotation, 0.0)
	var n := m.add_nest(Vector2(300, 260), Vector2.LEFT)
	assert_true(n._sprite.flip_h)
```

- [ ] **Step 2: Rodar e ver falhar. Step 3: Implementar e regerar. Step 4: Todos os testes passam.**
- [ ] **Step 5: Commit** — `feat: bunker e ninho desenhados por direção`

---

### Task 7: Projéteis e efeitos à altura da arma

**Files:**
- Modify: `src/weapons/bullet.gd`, `src/weapons/rocket.gd`, `src/weapons/explosion.gd`
- Test: `tests/integration/test_perspectiva.gd`

**Interfaces:**
- `Bullet.VISUAL_LIFT := 10.0`: o `Sprite2D` da bala e do foguete (e o rastro do foguete) ficam em `position.y = -VISUAL_LIFT`; o nó, o `sweep` e o ponto de impacto não mudam.
- Explosão: partículas centradas em `Vector2(0, -6)` relativo ao nó; o dano (`Explosion._damage`) não muda.

- [ ] **Step 1: Teste**

```gdscript
func test_bullet_drawn_at_gun_height_but_hits_on_ground():
	var b := Bullet.spawn(m, Vector2(100, 100), Vector2.RIGHT, true, 200.0)
	var s: Sprite2D = b.find_children("*", "Sprite2D", false, false)[0]
	assert_eq(s.position.y, -Bullet.VISUAL_LIFT)
	assert_eq(b.global_position, Vector2(100, 100))
```

(Usar a assinatura real de `Bullet.spawn` em `src/weapons/bullet.gd:20`.)

- [ ] **Step 2: Ver falhar. Step 3: Implementar. Step 4: Todos os testes passam.**
- [ ] **Step 5: Commit** — `feat: balas e explosões à altura da arma`

---

### Task 8: Capturas das fases e verificação com o usuário

**Files:**
- Create: `tools/capturar_fase.gd` (ferramenta de desenvolvimento, versionada)
- Modify: `docs/superpowers/specs/2026-12-08-perspectiva-3-4-design.md` (seção "Retorno do usuário")

**Interfaces:**
- `tools/capturar_fase.gd extends SceneTree`: argumentos `-- <res://levels/x.tscn> <pos_x> <pos_y> <saida.png>`; instancia a fase com `skip_parachute = true`, despausa, põe o jogador em `(pos_x, pos_y)`, espera ~20 quadros e salva `get_root().get_texture().get_image()` em `Temporarios/<saida.png>`. Roda **com janela** (não `--headless`, que não renderiza): `ferramentas/godot/Godot_v4.7.2-stable_win64_console.exe --path . -s tools/capturar_fase.gd -- ...`.

- [ ] **Step 1: Escrever a ferramenta e capturar** 4 imagens: treino (início), deserto_1 na base de concreto do radar (perto das células 70–92 × 30–48), deserto_1 perto da linha de rochas (y 54–58) e deserto_1 com o jogador atrás de uma parede de concreto (para ver a silhueta).
- [ ] **Step 2: Olhar as capturas** e corrigir o que destoar da prévia aprovada (contorno, emendas, ordem de desenho) antes de mostrar.
- [ ] **Step 3: Rodar todos os testes** → "All tests passed".
- [ ] **Step 4: Abrir o jogo para o usuário** (`Start-Process ferramentas/godot/Godot_v4.7.2-stable_win64.exe --path .`) e pedir que jogue o Treino e a Vento Seco.
- [ ] **Step 5: Registrar o retorno** no design (seção nova) e commitar ferramenta + doc — `docs: retorno da perspectiva 3/4; ferramenta de captura`.
