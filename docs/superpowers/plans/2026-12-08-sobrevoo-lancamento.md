# Sobrevoo e lançamento: plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:subagent-driven-development (recomendado) ou superpowers:executing-plans para implementar este plano tarefa por tarefa. Os passos usam a sintaxe de checkbox (`- [ ]`) para acompanhar o progresso.

**Objetivo:** substituir a marcação no mapa do briefing por um sobrevoo jogável. Um avião cruza o campo de batalha, cada tiro lança a próxima cápsula e depois o soldado salta.

**Arquitetura:**
- A rota do avião é uma regra pura, `FlightPath` em `src/core/`, usada pelo briefing (seta no mapa) e pela missão.
- Um nó `FlyOver` em `src/mission/` faz o avião andar, o desvio lateral, os lançamentos e o som.
- O `MissionController` cria esse nó no lugar do paraquedas inicial. Enquanto o avião voa, o jogador fica "a bordo": invisível, sem colisão, fora dos grupos `player` e `damageable`, e acompanhando o avião (a câmera dele segue junto).

**Tecnologia:** Godot 4.7.2, GDScript, GUT 9.7.1.

**Design:** `docs/superpowers/specs/2026-12-08-sobrevoo-lancamento-design.md`

## Restrições globais

- Rota: o avião entra pela borda do mapa mais próxima da `Insercao` e sai pela borda oposta, passando sobre a inserção.
- Velocidade de avanço: `120.0` px/s.
- Desvio lateral: `60.0` px/s, sempre a pelo menos `16.0` px das bordas do mapa.
- O tiro lança as cápsulas na ordem de `Game.pod_plan` e só depois faz o soldado saltar. No fim da rota o salto é automático, e as cápsulas que faltam caem junto.
- O relógio só começa quando o soldado toca o chão. Os inimigos ignoram o avião.
- O som do avião toca durante todo o sobrevoo e some aos poucos depois do salto. A música da missão fica baixa (`-20 dB`) até o salto e volta a `-6 dB`.
- Arte e som novos vêm de `tools/gerar_arte.gd`. Os assets que já existem não podem mudar nenhum byte.
- Textos da interface em português do Brasil.
- Comandos de teste: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1` (aceita `"-gtest=res://..."`).

## Foco da revisão

1. Uma mina sob a rota não pode explodir com o jogador a bordo, e nenhum inimigo pode vê-lo enquanto ele está no avião.
2. Pausar (Esc) ou abrir o mapa (F2) durante o sobrevoo congela o avião, e o tiro que fecha a pausa não lança nada.
3. Um salto sobre prédio, rocha ou água ainda deixa o soldado em chão livre (`free_spot`).
4. O mesmo tiro que faz o soldado saltar não dispara a arma quando ele pousa.
5. Com `Game.pod_plan` vazio (testes, missão aberta sem briefing), o primeiro tiro já é o salto e nada quebra.

---

### Tarefa 1: Rota do avião (`FlightPath`)

**Arquivos:**
- Criar: `src/core/flight_path.gd`
- Teste: `tests/unit/test_flight_path.gd`

**Interfaces:**
- Produz:
  - `class_name FlightPath extends RefCounted`
  - `const MARGIN := 16.0`
  - `var world: Rect2`, `var start: Vector2`, `var end: Vector2`, `var dir: Vector2` (unitário) e `var side: Vector2` (`dir.orthogonal()`)
  - `static func for_map(world: Rect2, insertion: Vector2) -> FlightPath`
  - `func length() -> float`
  - `func progress(p: Vector2) -> float`: distância de `start` até `p` medida ao longo de `dir`
  - `func clamp_inside(p: Vector2) -> Vector2`: limita `p` ao `world` encolhido em `MARGIN`

- [ ] **Passo 1: escrever os testes, que devem falhar**

```gdscript
extends GutTest

const DESERTO := Rect2(0, 0, 2560, 1600)
const TREINO := Rect2(0, 0, 960, 640)

func test_insertion_near_bottom_flies_up():
	var f := FlightPath.for_map(DESERTO, Vector2(1288, 1496))
	assert_eq(f.start, Vector2(1288, 1584))
	assert_eq(f.end, Vector2(1288, 16))
	assert_eq(f.dir, Vector2(0, -1))
	assert_eq(f.length(), 1568.0)

func test_insertion_near_left_flies_right():
	var f := FlightPath.for_map(TREINO, Vector2(72, 488))
	assert_eq(f.start, Vector2(16, 488))
	assert_eq(f.end, Vector2(944, 488))
	assert_eq(f.dir, Vector2(1, 0))

func test_insertion_near_top_flies_down():
	var f := FlightPath.for_map(TREINO, Vector2(500, 40))
	assert_eq(f.start, Vector2(500, 16))
	assert_eq(f.dir, Vector2(0, 1))

func test_insertion_near_right_flies_left():
	var f := FlightPath.for_map(TREINO, Vector2(930, 300))
	assert_eq(f.start, Vector2(944, 300))
	assert_eq(f.dir, Vector2(-1, 0))

func test_progress_and_clamp():
	var f := FlightPath.for_map(DESERTO, Vector2(1288, 1496))
	assert_eq(f.progress(Vector2(1288, 1084)), 500.0)
	assert_eq(f.clamp_inside(Vector2(-50, 800)), Vector2(16, 800))
	assert_eq(f.clamp_inside(Vector2(3000, -9)), Vector2(2544, 16))
```

- [ ] **Passo 2: rodar e confirmar a falha**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1 "-gtest=res://tests/unit/test_flight_path.gd"`

Esperado: falha, porque `FlightPath` ainda não existe.

- [ ] **Passo 3: implementar `FlightPath`**

A borda de entrada é a de menor distância até a inserção. Em caso de empate, a ordem de preferência é baixo, esquerda, cima, direita. `start` fica nessa borda, recuado `MARGIN` para dentro, com a outra coordenada igual à da inserção. `end` fica na borda oposta, também recuado `MARGIN`.

- [ ] **Passo 4: rodar e confirmar que passa**

Mesmo comando do passo 2. Esperado: "All tests passed".

- [ ] **Passo 5: commit**

```bash
git add src/core/flight_path.gd tests/unit/test_flight_path.gd
git commit -m "feat: rota do avião do sobrevoo"
```

---

### Tarefa 2: Arte e som do avião

**Arquivos:**
- Modificar: `tools/gerar_arte.gd`
  - adicionar `var rng_aviao`;
  - adicionar `_aviao()` ao fim de `gerar_objetos()`;
  - adicionar `gerar_som_aviao()`, chamada em `_init` depois de `gerar_musicas()`.
- Gerados: `assets/sprites/objetos/aviao.png` e `assets/sfx/aviao.wav`, com os `.import`.
- Teste: `tests/unit/test_assets.gd`, incluindo os dois caminhos nas listas.

**Interfaces:**
- Produz:
  - `res://assets/sprites/objetos/aviao.png`: 64x64, transporte bimotor visto de cima, nariz para a direita (+x), sem sombra embutida;
  - `res://assets/sfx/aviao.wav`: loop de 2,0 s, com o loop ligado como no `helicoptero.wav`.

- [ ] **Passo 1: testar que os assets faltam**

Inclua os dois caminhos nas listas de `test_assets.gd`. Rode `powershell -ExecutionPolicy Bypass -File dev/testes.ps1 "-gtest=res://tests/unit/test_assets.gd"`. Esperado: falha, porque os arquivos não existem.

- [ ] **Passo 2: desenhar o avião e gerar o som**

**Avião (`_aviao()`):**
- Fuselagem verde-oliva com o nariz em +x, asa reta atravessando o meio e dois motores nas asas, cada um com uma hélice como um traço escuro.
- Empenagem atrás, cabine clara e contorno `C_CONTORNO`, na paleta do helicóptero.
- A função não usa o `rng`.

**Som (`gerar_som_aviao()`):**
- Usa `rng_aviao` (semente `1944`) trocando `rng` temporariamente, como no relevo.
- São dois motores, com senoides de 70 e 74 Hz e harmônico em 140 Hz, mais um ruído filtrado leve.
- Todas as frequências precisam ser múltiplas de 0,5 Hz, para o loop de 2 s fechar sem estalo.
- Amplitude máxima em torno de 0,6.

- [ ] **Passo 3: regerar a arte e conferir que nada mais mudou**

Comando: `powershell -ExecutionPolicy Bypass -File dev/gerar_arte.ps1` e depois `git status --short assets`.

Esperado: só aparecem como novos `aviao.png`, `aviao.wav` e os `.import` deles. Nenhum asset existente pode aparecer como modificado.

- [ ] **Passo 4: rodar `test_assets` e confirmar que passa**

Esperado: "All tests passed".

- [ ] **Passo 5: commit**

```bash
git add tools/gerar_arte.gd tests/unit/test_assets.gd assets/sprites/objetos/aviao.png* assets/sfx/aviao.wav*
git commit -m "feat: arte e som do avião de transporte"
```

---

### Tarefa 3: O nó `FlyOver` e o jogador a bordo

**Arquivos:**
- Criar: `src/mission/fly_over.gd`
- Modificar: `src/actors/player/player.gd`, adicionando `set_airborne`
- Teste: `tests/integration/test_fly_over.gd`

**Interfaces:**
- Consome: `FlightPath` (Tarefa 1) e os assets da Tarefa 2.
- Produz `Player.set_airborne(on: bool) -> void`:
  - `on = true`: `visible`, `controls_enabled`, `collision_layer` e `collision_mask` ficam falsos ou zero, e o jogador sai dos grupos `player` e `damageable`;
  - `on = false`: restaura tudo como no `_ready` (camada 2, máscara 1, grupos de volta, visível, controles ligados).
- Produz `class_name FlyOver extends Node2D`:
  - sinais: `pod_dropped(kit: int, pos: Vector2)`, `jumped(pos: Vector2)` e `finished`;
  - constantes: `SPEED := 120.0`, `LATERAL_SPEED := 60.0`, `EXIT_PX := 200.0`, `SOUND_DB := -4.0`;
  - variáveis:
    - `path: FlightPath`;
    - `kits: Array`, os kits a lançar, em ordem;
    - `rider: Node2D`, o nó que acompanha o avião até o salto;
    - `plane_pos: Vector2`, que começa em `path.start`;
    - `has_jumped := false`;
  - `func step(delta: float, lateral: float) -> void`:
    - avança `plane_pos` em `dir * SPEED * delta`, desvia em `side * lateral * LATERAL_SPEED * delta` e aplica `clamp_inside` até o salto;
    - antes do salto, leva o `rider` junto;
    - quando `path.progress(plane_pos) >= path.length()` sem salto, lança as cápsulas que faltam e salta;
    - depois do salto, segue sem limite até `EXIT_PX` além de `end`, emite `finished` e faz `queue_free()`;
  - `func press_fire() -> void`: lança o próximo kit em `plane_pos`; se não houver mais kits, salta; depois do salto, não faz nada;
  - `func prompt() -> String`: `"Tiro: lançar cápsula %d/%d (%s)"` com o número, o total e `PodKit.display_name`, ou `"Tiro: saltar"`;
  - `_physics_process` chama `step(delta, Input.get_vector(...).dot(path.side))` e chama `press_fire()` quando `fire` ou `aim_fire` é pressionado no quadro;
  - visual: sprite do avião com `rotation = dir.angle()`, `z_index 10` absoluto; sombra (mesma textura, `modulate` preto com alfa 0,35) em `plane_pos + Vector2(20, 36)`, `z_index 9`;
  - som: `AudioStreamPlayer` com `aviao.wav` no barramento `SFX` (o que o `Sfx` usa), tocando desde o `_ready`; depois do salto, um tween leva o volume a −60 dB em 2,5 s.

- [ ] **Passo 1: escrever os testes, que devem falhar**

Os testes usam um `Node2D` vazio como raiz e um `Node2D` como `rider`, com rota `FlightPath.for_map(Rect2(0,0,960,640), Vector2(72,488))`. Cada teste guarda os sinais num array.

```gdscript
func test_fire_drops_kits_in_order_then_jumps():
	var f := _fly([PodKit.Kit.MEDICO, PodKit.Kit.MUNICAO])
	f.press_fire(); f.press_fire()
	assert_eq(_dropped.map(func(d): return d[0]), [PodKit.Kit.MEDICO, PodKit.Kit.MUNICAO])
	assert_false(f.has_jumped)
	assert_eq(f.prompt(), "Tiro: saltar")
	f.press_fire()
	assert_true(f.has_jumped)
	assert_eq(_jumps.size(), 1)
	f.press_fire()
	assert_eq(_jumps.size(), 1)

func test_drop_happens_where_the_plane_is():
	var f := _fly([PodKit.Kit.MUNICAO])
	f.step(1.0, 0.0)
	f.press_fire()
	assert_eq(_dropped[0][1], Vector2(136, 488))

func test_rider_follows_plane_until_jump():
	var f := _fly([])
	f.step(1.0, 0.0)
	assert_eq(_rider.global_position, f.plane_pos)
	f.press_fire()
	f.step(1.0, 0.0)
	assert_ne(_rider.global_position, f.plane_pos)

func test_end_of_route_auto_jumps_with_remaining_pods():
	var f := _fly([PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	f.press_fire()
	f.step(100.0, 0.0)
	assert_true(f.has_jumped)
	assert_eq(_dropped.size(), 3)
	assert_eq(_jumps[0], Vector2(944, 488))

func test_lateral_steer_stays_inside_map():
	var f := _fly([])
	for i in 100:
		f.step(0.05, 1.0)
	assert_eq(f.plane_pos.y, 624.0)

func test_leaves_and_finishes_after_jump():
	var f := _fly([])
	f.press_fire()
	f.step(100.0, 0.0)
	assert_eq(_finished, 1)

func test_prompt_counts_pods():
	var f := _fly([PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	assert_eq(f.prompt(), "Tiro: lançar cápsula 1/2 (Explosivos)")

func test_player_airborne_is_ignored_and_restored():
	var p: Player = load("res://src/actors/player/player.tscn").instantiate()
	add_child_autofree(p)
	p.set_airborne(true)
	assert_null(get_tree().get_first_node_in_group("player"))
	assert_false(p.is_in_group("damageable"))
	assert_eq(p.collision_layer, 0)
	assert_false(p.visible)
	p.set_airborne(false)
	assert_eq(get_tree().get_first_node_in_group("player"), p)
	assert_eq(p.collision_layer, 2)
	assert_eq(p.collision_mask, 1)
	assert_true(p.controls_enabled)
```

O lado do desvio vem de `side = dir.orthogonal()`. Para `dir = (1, 0)`, isso dá `(0, 1)`, e por isso `lateral = 1.0` leva a 640 − 16 = 624.

- [ ] **Passo 2: rodar e confirmar a falha**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1 "-gtest=res://tests/integration/test_fly_over.gd"`

Esperado: falha, porque `FlyOver` e `set_airborne` ainda não existem.

- [ ] **Passo 3: implementar `set_airborne` e o `FlyOver` com as interfaces acima**

- [ ] **Passo 4: rodar e confirmar que passa**

Mesmo comando do passo 2. Esperado: "All tests passed".

- [ ] **Passo 5: commit**

```bash
git add src/mission/fly_over.gd src/actors/player/player.gd tests/integration/test_fly_over.gd
git commit -m "feat: avião do sobrevoo com lançamento de cápsulas e salto"
```

---

### Tarefa 4: Sobrevoo no início da missão

**Arquivos:**
- Modificar: `src/mission/mission_controller.gd` (`_ready`, `_spawn_player`, `_parachute`, `_setup_music`)
- Modificar: `tests/integration/test_review_fixes.gd`, trocando `test_drop_point_inside_building_is_moved_out` pelo teste de salto equivalente abaixo
- Teste: `tests/integration/test_sobrevoo.gd`

**Interfaces:**
- Consome: `FlyOver`, `FlightPath` e `Player.set_airborne`.
- Produz:
  - `MissionController.fly_over: FlyOver`, nulo com `skip_parachute` e depois que o avião sai;
  - `func _parachute(from: Vector2) -> void`: o paraquedas atual, começando em `from`;
  - `_spawn_player` sempre começa na `Insercao` e não lê mais `Game.drop_point`.

**Comportamento:**
- Com `skip_parachute`, nada muda: não há sobrevoo e o `pod_plan` não é lido.
- Sem `skip_parachute`, o controlador:
  - deixa de criar as cápsulas no `_ready`;
  - calcula `FlightPath.for_map(rect do terreno em px, Insercao.position)`;
  - cria o `FlyOver` com `kits = g.pod_plan` (ou `[]` sem `Game`) e `rider = player`, e chama `player.set_airborne(true)`;
  - põe `_music.volume_db = -20.0` e mostra `fly_over.prompt()` no HUD (por 30 s), atualizando a mensagem a cada lançamento.
- `pod_dropped(kit, pos)` chama `spawn_pod(kit, pos + deriva aleatória até PodKit.DRIFT_PX)`.
- `jumped(pos)`:
  - `player.set_airborne(false)`;
  - `_parachute(pos)`;
  - leva a música a −6 dB em 2 s;
  - tira a mensagem do HUD.
- `finished` zera `fly_over`.

- [ ] **Passo 1: escrever os testes, que devem falhar**

Os testes instanciam `levels/deserto_1.tscn` sem `skip_parachute`, com `Game.pod_plan = [MUNICAO, EXPLOSIVOS, MEDICO]`, e restauram o `Game` no `after_each`.

```gdscript
func test_mission_starts_in_the_plane_with_clock_stopped():
	var m := _desert()
	assert_not_null(m.fly_over)
	assert_false(m.clock.running)
	assert_false(m.player.visible)
	assert_null(get_tree().get_first_node_in_group("player"))
	assert_eq(get_tree().get_nodes_in_group("supply_pod").size(), 0)

func test_fire_drops_planned_pods_then_jumps():
	var m := _desert()
	for i in 3:
		m.fly_over.press_fire()
	var pods := get_tree().get_nodes_in_group("supply_pod")
	assert_eq(pods.map(func(p): return p.kit), [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	assert_false(m.player.visible)
	m.fly_over.press_fire()
	assert_true(m.player.visible)
	assert_false(m.player.controls_enabled)

func test_clock_starts_on_landing():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.press_fire()
	assert_false(m.clock.running)
	await wait_seconds(3.3)
	assert_true(m.clock.running)
	assert_true(m.player.controls_enabled)

func test_jump_over_building_lands_on_free_ground():
	Game.pod_plan = []
	var m := _desert()
	m.fly_over.plane_pos = _cell_center(Vector2i(71, 31))  # prédio de concreto
	m.fly_over.press_fire()
	await wait_seconds(3.3)
	assert_false(_is_solid(m, m.player.global_position))

func test_mine_under_route_ignores_player_on_board():
	var m := _desert()
	var mine := m.add_mine(m.fly_over.plane_pos + Vector2(0, -60))
	m.fly_over.step(1.0, 0.0)
	await wait_physics_frames(3)
	assert_true(is_instance_valid(mine) and not mine.is_queued_for_deletion())

func test_pause_freezes_the_plane():
	var m := _desert()
	get_tree().paused = true
	var p0: Vector2 = m.fly_over.plane_pos
	await wait_physics_frames(3)
	assert_eq(m.fly_over.plane_pos, p0)
	get_tree().paused = false

func test_music_ducks_during_flight():
	var m := _desert()
	assert_eq(m._music.volume_db, -20.0)
```

`_desert()`, `_cell_center()` e `_is_solid()` são copiados de `test_review_fixes.gd`, sem o `skip_parachute`. Se `add_mine` não devolver o nó, o teste localiza a mina pelo grupo ou pelo filho criado. Em `test_review_fixes.gd`, apague `test_drop_point_inside_building_is_moved_out` e a linha `Game.drop_point = Vector2.INF` do `after_each`, porque o novo `test_jump_over_building_lands_on_free_ground` cobre o mesmo caso.

- [ ] **Passo 2: rodar e confirmar a falha**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1 "-gtest=res://tests/integration/test_sobrevoo.gd"`

Esperado: falha, porque `fly_over` ainda não existe.

- [ ] **Passo 3: implementar no `MissionController` o comportamento acima**

- [ ] **Passo 4: rodar a suíte completa**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1`

Esperado: "All tests passed" e nenhum `SCRIPT ERROR`.

- [ ] **Passo 5: commit**

```bash
git add src/mission/mission_controller.gd tests/integration/test_sobrevoo.gd tests/integration/test_review_fixes.gd
git commit -m "feat: missão começa com o sobrevoo do avião"
```

---

### Tarefa 5: Briefing sem cliques no mapa

**Arquivos:**
- Modificar: `src/ui/briefing.gd`, `src/autoload/game.gd`, `LEIA-ME.md`
- Modificar testes:
  - `tests/integration/test_ui_flow.gd`, trocando `test_briefing_places_pods_and_drop_point`;
  - `test_levels.gd`, `test_map_overlay.gd`, `test_mission_flow.gd` e `test_perspectiva.gd`, apagando as linhas `Game.drop_point = ...`.

**Interfaces:**
- Consome: `FlightPath.for_map`.
- Produz:
  - `Game.pod_plan: Array`, a lista de `PodKit.Kit` na ordem de lançamento (sem posições);
  - `Game.drop_point` removido.

**Comportamento:**
- O briefing guarda `_pods: Array`, com 3 kits iniciados em `[MUNICAO, EXPLOSIVOS, MEDICO]`, e grava `game().pod_plan = _pods.duplicate()` no `_build`, a cada `_cycle_kit` e no `_do_jump`.
- Saem do briefing:
  - `_mode`, `_cursor`, `_set_mode`, `place_pod`, `set_drop_point`, `_clamp_world`, `_map_input`, `_place_at`;
  - os botões "Escolher ponto de salto" e "Posicionar";
  - a cruz do cursor e as marcas de cápsula no mapa.
- O mapa deixa de ter foco e `gui_input`. Ele desenha a rota de `FlightPath.for_map(_world, _insertion)`: uma linha `Tema.C_OK` de `start` até `end`, com uma ponta de seta em `end`.
- `_mode_label` mostra o texto fixo "Rota do avião: Tiro lança as cápsulas na ordem abaixo e depois salta."
- Os botões de cápsula mostram "Cápsula %d: %s", sem "(sem lugar)".
- `LEIA-ME.md`:
  - as linhas 18 e 19 passam a dizer que as cápsulas têm o conteúdo e a ordem escolhidos no briefing;
  - uma frase nova explica o sobrevoo: o tiro lança cada cápsula, depois salta, e as setas desviam o avião.

- [ ] **Passo 1: trocar o teste do briefing, que deve falhar**

```gdscript
func test_briefing_sets_pod_order_without_map_marks():
	Game.current = Game.create_career("Pods", Difficulty.Level.VETERANO)
	Game.choose_mission(MissionCatalog.get_def("deserto_1"))
	var b = load("res://src/ui/briefing.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	assert_eq(Game.pod_plan, [PodKit.Kit.MUNICAO, PodKit.Kit.EXPLOSIVOS, PodKit.Kit.MEDICO])
	b._cycle_kit(0)
	assert_eq(Game.pod_plan[0], PodKit.Kit.EXPLOSIVOS)
	assert_false(b.has_method("set_drop_point"))
	assert_false(b.has_method("place_pod"))
	assert_false("drop_point" in Game)
```

- [ ] **Passo 2: rodar e confirmar a falha**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1 "-gtest=res://tests/integration/test_ui_flow.gd"`

Esperado: falha em `test_briefing_sets_pod_order_without_map_marks`.

- [ ] **Passo 3: implementar no briefing e no `Game`, apagar as linhas de `drop_point` nos testes e atualizar o LEIA-ME**

- [ ] **Passo 4: rodar a suíte completa**

Comando: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1`

Esperado: "All tests passed" e nenhum `SCRIPT ERROR`. Rode `grep -rn drop_point src tests levels` e confirme que não sobra nada.

- [ ] **Passo 5: commit**

```bash
git add src/ui/briefing.gd src/autoload/game.gd LEIA-ME.md tests/integration
git commit -m "feat: briefing sem marcação no mapa, com a rota do avião"
```

---

### Tarefa 6: Conferência visual

- [ ] **Passo 1: jogar o Deserto 1 do começo ao fim do sobrevoo**

Comando: `ferramentas/godot/Godot_v4.7.2-stable_win64.exe --path .`

Confira:
- o avião aparece, o som toca e a música fica baixa;
- cada tiro lança uma cápsula, e as setas desviam o avião;
- o salto acontece, e o relógio só começa no pouso.

Anote no registro de progresso o que for diferente do design.
