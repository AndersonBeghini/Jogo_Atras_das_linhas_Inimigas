# Atrás das Linhas Inimigas — Fatia Vertical (Marco 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Entregar um `.exe` Windows offline com carreira, treino e a 1ª missão do deserto completamente jogáveis, para o usuário testar sensação e dificuldade antes do resto ser construído.

**Architecture:** Projeto Godot 4 (GDScript). Toda regra de jogo testável (dificuldade, ferimentos, tempo, resultado, pontos/patentes, carreira/save, liberação, inventário, visão) vive em classes puras `RefCounted` em `src/core/`, cobertas por testes GUT headless. Cenas (`src/actors`, `src/mission`, `src/ui`) só ligam essas regras à física, entrada, arte e som. Três autoloads: `Game` (estado da sessão), `Settings` (opções/controles), `Router` (troca de telas).

**Tech Stack:** Godot 4 (última estável 4.x, versão "standard", não .NET), GDScript, GUT 9.x (testes), Git portátil, pacotes de arte/som CC0.

**Spec:** `docs/superpowers/specs/2026-12-07-jogo-comando-paraquedista-design.md`

## Global Constraints

- Conteúdo 100% original: nada de nomes, mapas, missões, arte ou música do Airborne Ranger. Título do jogo: **"Atrás das Linhas Inimigas"**.
- Todo texto visível em **português do Brasil**, centralizado em `src/core/textos.gd` (constantes) para tradução futura.
- Resolução base **640×360**, `stretch/mode="viewport"`, `stretch/scale_mode="integer"`, filtro de textura **Nearest**. Tile de **16 px**.
- Arte/som só **CC0** (ou gerados por nós); cada item registrado em `CREDITOS.md` com nome do pacote, autor, URL e licença.
- Sem rede, sem multiplayer, sem save no meio da missão.
- Ferramentas baixadas em `ferramentas/` (fora do git). Temporários em `Temporarios/`. Nada é criado fora do repositório `c:\Users\Anderson\Documents\Claude_Code\jogo-ar`.
- Identificadores de código em inglês; textos ao jogador em português.
- Mensagens de commit terminam com a linha: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Testes: `powershell -File dev/testes.ps1` deve terminar com "All tests passed" (saída do GUT) ao fim de cada tarefa.

## Review Focus

1. **Save corrompido, ausente ou de versão antiga** → o jogo abre normalmente, guarda o arquivo ruim como `carreiras.json.corrompido` e começa sem carreiras (Task 5).
2. **Fechar o jogo no meio da missão** para escapar da morte → ao reabrir, a missão em andamento conta como "abortada" (falha, carreira continua) (Task 5).
3. **Eventos no mesmo frame** (morre ao entrar na extração; tempo zera dentro da extração) → precedência fixa: morte > abortar > extração > tempo esgotado (Task 4).
4. **Nome de carreira vazio, só espaços, longo demais ou repetido** → rejeitado com mensagem; aceita 1–20 caracteres após trim, sem duplicar nome de carreira ativa (Task 5).
5. **Janela perde foco / controle desconecta no meio da missão** → o jogo pausa e abre o menu de pausa (Task 12).

---

## File Structure

```
project.godot, export_presets.cfg, .gitignore, CREDITOS.md, LEIA-ME.md
dev/baixar_ferramentas.ps1   # baixa Godot + templates + git portátil + GUT
dev/testes.ps1               # roda GUT headless
dev/exportar.ps1             # exporta build/windows/AtrasDasLinhasInimigas.exe
addons/gut/                  # GUT (vendorizado)
src/core/                    # regras puras, 1 arquivo por responsabilidade
  textos.gd difficulty.gd wound_state.gd mission_clock.gd mission_outcome.gd
  progression.gd career.gd career_store.gd mission_def.gd mission_catalog.gd
  loadout.gd inventory.gd pod_kit.gd vision.gd input_dirs.gd
src/autoload/ game.gd settings.gd router.gd
src/actors/player/ player.tscn player.gd
src/actors/enemy/ soldier_enemy.tscn soldier_enemy.gd mg_nest.tscn mg_nest.gd bunker.tscn bunker.gd
src/actors/hazards/ mine.tscn mine.gd barbed_wire.tscn barbed_wire.gd
src/weapons/ bullet.tscn bullet.gd grenade.tscn grenade.gd time_bomb.tscn time_bomb.gd rocket.tscn rocket.gd explosion.tscn explosion.gd
src/mission/ mission_controller.gd noise_bus.gd parachute_drop.gd supply_pod.tscn supply_pod.gd
             extraction_zone.tscn extraction_zone.gd objective_target.tscn objective_target.gd
             hud.tscn hud.gd pause_menu.tscn pause_menu.gd
src/ui/ title.tscn careers.tscn mission_select.tscn briefing.tscn result.tscn options.tscn credits.tscn (+ .gd cada)
data/missions/ treino.tres deserto_1.tres
levels/ treino.tscn deserto_1.tscn
assets/ tiles/ sprites/ sfx/ music/ fonts/
tools/gerar_soldados.gd      # gera spritesheets de soldado por código
tests/unit/ test_*.gd   tests/integration/ test_*.gd
```

---

### Task 1: Ferramentas, projeto vazio e testes rodando

**Files:**
- Create: `dev/baixar_ferramentas.ps1`, `dev/testes.ps1`, `.gitignore`, `project.godot`, `addons/gut/` (download), `tests/unit/test_smoke.gd`, `src/core/textos.gd`

**Interfaces:**
- Produces: `dev/testes.ps1` (sem argumentos; repassa `-gtest=` opcional); constante `Textos.GAME_TITLE = "Atrás das Linhas Inimigas"`.

- [ ] **Step 1:** Escrever `dev/baixar_ferramentas.ps1`: baixa a última Godot 4.x estável (win64 standard) + export templates da mesma versão de `github.com/godotengine/godot/releases` para `ferramentas/godot/`; instala os templates em `%APPDATA%\Godot\export_templates\<versão>.stable\`; baixa PortableGit para `ferramentas/git/` se `git` não existir no PATH; baixa GUT 9.x (compatível com a versão Godot) para `addons/gut/`. Idempotente (pula o que já existe).
- [ ] **Step 2:** Rodar `powershell -File dev/baixar_ferramentas.ps1`. Esperado: `ferramentas/godot/Godot_v4.*_console.exe` existe; `addons/gut/gut_cmdln.gd` existe.
- [ ] **Step 3:** `git init`; `.gitignore` com `ferramentas/`, `Temporarios/`, `build/`, `.godot/`, `.superpowers/`, `*.import` NÃO (os `.import` são versionados).
- [ ] **Step 4:** `project.godot` com: nome do jogo, `display/window/size/viewport_width=640`, `viewport_height=360`, `window_width_override=1280`, `window_height_override=720`, stretch viewport/integer, `rendering/textures/canvas_textures/default_texture_filter=0` (Nearest), plugin GUT habilitado.
- [ ] **Step 5:** Teste de fumaça:

```gdscript
# tests/unit/test_smoke.gd
extends GutTest
func test_title_is_set():
	assert_eq(Textos.GAME_TITLE, "Atrás das Linhas Inimigas")
```

- [ ] **Step 6:** `dev/testes.ps1`: roda `<godot_console> --headless --path . --import` e depois `<godot_console> --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit`, devolvendo o exit code. Rodar: falha (Textos não existe).
- [ ] **Step 7:** Criar `src/core/textos.gd` (`class_name Textos`, `const GAME_TITLE`). Rodar `dev/testes.ps1` → "All tests passed".
- [ ] **Step 8:** Commit `chore: projeto Godot, ferramentas e GUT`.

---

### Task 2: Dificuldade

**Files:** Create `src/core/difficulty.gd`; Test `tests/unit/test_difficulty.gd`

**Interfaces:**
- Produces: `class_name Difficulty`; `enum Level { RECRUTA, SOLDADO, VETERANO }`; `static func time_limit(base_s: float, level: Level) -> float`; `static func vision_range(base_px: float, level: Level) -> float`; `static func enemy_accuracy(level: Level) -> float`; `static func enemy_reaction_s(level: Level) -> float`; `static func hits_to_die(level: Level) -> int`; `static func carry_capacity(level: Level) -> int`; `static func points_multiplier(level: Level) -> float`; `static func display_name(level: Level) -> String`.

Valores (spec 6.4; "Munição inicial" vira capacidade de carga, base 12):

| | RECRUTA | SOLDADO | VETERANO |
|---|---|---|---|
| time_limit | ×1.5 | ×1.2 | ×1.0 |
| vision_range | ×0.70 | ×0.85 | ×1.0 |
| enemy_accuracy | 0.35 | 0.55 | 0.75 |
| enemy_reaction_s | 1.2 | 0.8 | 0.5 |
| hits_to_die | 3 | 2 | 2 |
| carry_capacity | 18 | 14 | 12 |
| points_multiplier | 0.5 | 1.0 | 1.5 |

- [ ] **Step 1:** Teste:

```gdscript
extends GutTest
func test_time_limit():
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.RECRUTA), 720.0, 0.01)
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.SOLDADO), 576.0, 0.01)
	assert_almost_eq(Difficulty.time_limit(480.0, Difficulty.Level.VETERANO), 480.0, 0.01)
func test_vision():
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.RECRUTA), 140.0, 0.01)
	assert_almost_eq(Difficulty.vision_range(200.0, Difficulty.Level.SOLDADO), 170.0, 0.01)
func test_hits_and_capacity():
	assert_eq(Difficulty.hits_to_die(Difficulty.Level.RECRUTA), 3)
	assert_eq(Difficulty.hits_to_die(Difficulty.Level.VETERANO), 2)
	assert_eq(Difficulty.carry_capacity(Difficulty.Level.SOLDADO), 14)
func test_names():
	assert_eq(Difficulty.display_name(Difficulty.Level.VETERANO), "Veterano")
```

- [ ] **Step 2:** Rodar `dev/testes.ps1 -gtest=res://tests/unit/test_difficulty.gd` → FAIL.
- [ ] **Step 3:** Implementar com tabelas `const` indexadas por `Level`.
- [ ] **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `feat: tabela de dificuldade`.

---

### Task 3: Ferimentos e cronômetro

**Files:** Create `src/core/wound_state.gd`, `src/core/mission_clock.gd`; Test `tests/unit/test_wound_state.gd`, `tests/unit/test_mission_clock.gd`

**Interfaces:**
- Consumes: `Difficulty.hits_to_die`.
- Produces: `class_name WoundState` — `func _init(hits_to_die: int)`, `func take_hit() -> void`, `func heal() -> bool` (false se não havia ferimento ou se morto), `var wounds: int`, `func is_wounded() -> bool`, `func is_dead() -> bool`, `func speed_factor() -> float` (1.0 sem ferimento; 0.6 com ≥1), `var total_hits_taken: int`.
- Produces: `class_name MissionClock` — `func _init(limit_s: float)`, `func tick(delta: float) -> void`, `func remaining() -> float` (nunca < 0), `func is_expired() -> bool`, `func elapsed_ratio_left() -> float` (remaining/limit), `var running: bool` (tick ignora quando false). `limit_s <= 0` = sem limite (treino): nunca expira, `remaining()` retorna `INF`.

- [ ] **Step 1:** Testes:

```gdscript
# test_wound_state.gd
extends GutTest
func test_veterano_two_hits_kill():
	var w := WoundState.new(2)
	w.take_hit(); assert_true(w.is_wounded()); assert_false(w.is_dead())
	assert_almost_eq(w.speed_factor(), 0.6, 0.001)
	w.take_hit(); assert_true(w.is_dead())
func test_medkit_heals_one():
	var w := WoundState.new(2)
	w.take_hit(); assert_true(w.heal()); assert_false(w.is_wounded())
	assert_false(w.heal())
	assert_eq(w.total_hits_taken, 1)
func test_recruta_three_hits():
	var w := WoundState.new(3)
	w.take_hit(); w.take_hit(); assert_false(w.is_dead()); w.take_hit(); assert_true(w.is_dead())
func test_dead_cannot_heal():
	var w := WoundState.new(2); w.take_hit(); w.take_hit()
	assert_false(w.heal()); assert_true(w.is_dead())
```

```gdscript
# test_mission_clock.gd
extends GutTest
func test_counts_down_and_expires():
	var c := MissionClock.new(10.0); c.running = true
	c.tick(4.0); assert_almost_eq(c.remaining(), 6.0, 0.001)
	c.tick(7.0); assert_eq(c.remaining(), 0.0); assert_true(c.is_expired())
func test_paused_does_not_tick():
	var c := MissionClock.new(10.0); c.tick(5.0)
	assert_almost_eq(c.remaining(), 10.0, 0.001)
func test_no_limit_for_training():
	var c := MissionClock.new(0.0); c.running = true; c.tick(9999.0)
	assert_false(c.is_expired())
```

- [ ] **Step 2:** Rodar → FAIL. **Step 3:** Implementar. **Step 4:** Rodar → PASS.
- [ ] **Step 5:** Commit `feat: ferimentos e cronômetro de missão`.

---

### Task 4: Resultado da missão

**Files:** Create `src/core/mission_outcome.gd`; Test `tests/unit/test_mission_outcome.gd`

**Interfaces:**
- Produces: `class_name MissionOutcome`; `enum Result { SUCCESS, FAIL_NO_OBJECTIVE, FAIL_ABORT, MIA, KIA }`; `static func resolve(dead: bool, aborted: bool, extracted: bool, objective_done: bool, time_expired: bool) -> int` (retorna `Result` ou `-1` se a missão continua); `static func ends_career(r: int) -> bool` (true para MIA e KIA); `static func display_name(r: int) -> String` ("Missão cumprida", "Objetivo não cumprido", "Missão abortada", "Desaparecido em ação", "Morto em combate").

Precedência (spec 6.9 + Review Focus 3): `dead` → KIA; senão `aborted` → FAIL_ABORT; senão `extracted` → SUCCESS se `objective_done` senão FAIL_NO_OBJECTIVE; senão `time_expired` → MIA; senão `-1`.

- [ ] **Step 1:** Teste:

```gdscript
extends GutTest
const R = MissionOutcome.Result
func test_table():
	assert_eq(MissionOutcome.resolve(false,false,true,true,false), R.SUCCESS)
	assert_eq(MissionOutcome.resolve(false,false,true,false,false), R.FAIL_NO_OBJECTIVE)
	assert_eq(MissionOutcome.resolve(false,true,false,false,false), R.FAIL_ABORT)
	assert_eq(MissionOutcome.resolve(false,false,false,true,true), R.MIA)
	assert_eq(MissionOutcome.resolve(true,false,false,false,false), R.KIA)
	assert_eq(MissionOutcome.resolve(false,false,false,true,false), -1)
func test_same_frame_precedence():
	assert_eq(MissionOutcome.resolve(true,false,true,true,false), R.KIA)
	assert_eq(MissionOutcome.resolve(false,false,true,true,true), R.SUCCESS)
func test_career_end():
	assert_true(MissionOutcome.ends_career(R.MIA)); assert_true(MissionOutcome.ends_career(R.KIA))
	assert_false(MissionOutcome.ends_career(R.FAIL_ABORT)); assert_false(MissionOutcome.ends_career(R.FAIL_NO_OBJECTIVE))
```

- [ ] **Step 2–4:** FAIL → implementar → PASS.
- [ ] **Step 5:** Commit `feat: regras de resultado de missão`.

---

### Task 5: Pontos, patentes, medalhas, carreira e save

**Files:** Create `src/core/progression.gd`, `src/core/career.gd`, `src/core/career_store.gd`; Test `tests/unit/test_progression.gd`, `tests/unit/test_career.gd`, `tests/unit/test_career_store.gd`

**Interfaces:**
- Consumes: `Difficulty`, `MissionOutcome`.
- Produces `class_name Progression`:
  - `const RANKS := [[0,"Recruta"],[500,"Soldado"],[1500,"Cabo"],[3000,"3º Sargento"],[5000,"2º Sargento"],[7500,"1º Sargento"],[10500,"Subtenente"],[14000,"2º Tenente"],[18000,"1º Tenente"],[23000,"Capitão"]]`
  - `static func rank_for(points: int) -> String`
  - `static func mission_points(base_points: int, level: int, time_left_ratio: float, is_repeat: bool) -> int` = `round(base_points * points_multiplier + base_points * 0.5 * clamp(time_left_ratio,0,1))`, dividido por 2 (inteiro, arredonda pra baixo) se `is_repeat`.
  - `static func medals_for(stats: Dictionary, completed_after: Dictionary, theater_ids: Dictionary) -> Array[String]` — `stats` tem `hits_taken: int`, `alarm_raised: bool`, `mission_id: String`, `theater: String`; devolve ids `"sem_ferimentos"` (hits_taken==0), `"fantasma"` (!alarm_raised), `"cenario_<theater>"` quando todos os ids de `theater_ids[theater]` estão em `completed_after`.
  - `const MEDAL_NAMES := {"sem_ferimentos":"Coração de Aço","fantasma":"Sombra","cenario_deserto":"Estrela do Deserto","cenario_artico":"Estrela do Ártico","cenario_floresta":"Estrela da Floresta"}`
- Produces `class_name Career`:
  - campos `name: String`, `level: int` (Difficulty.Level), `points: int`, `medals: Array[String]` (sem duplicatas), `completed: Dictionary` (mission_id → true), `missions_flown: int`, `status: int` (`enum Status { ACTIVE, KIA, MIA }`), `in_progress_mission: String`.
  - `func rank() -> String`
  - `func begin_mission(mission_id: String) -> void` (seta `in_progress_mission`)
  - `func apply_result(mission_id: String, result: int, points: int, new_medals: Array[String]) -> void` — limpa `in_progress_mission`; `missions_flown += 1`; SUCCESS soma pontos e marca completo; KIA/MIA muda `status`; falhas não somam pontos.
  - `static func validate_name(raw: String, existing: Array) -> String` — retorna "" se ok, senão a mensagem de erro (`Textos.ERR_NAME_EMPTY`, `ERR_NAME_LONG`, `ERR_NAME_TAKEN`); compara com trim e sem diferenciar maiúsculas, só contra carreiras ACTIVE.
  - `func to_dict() -> Dictionary`, `static func from_dict(d: Dictionary) -> Career`
- Produces `class_name CareerStore`:
  - `const SAVE_VERSION := 1`, `const DEFAULT_PATH := "user://carreiras.json"`
  - `static func save_all(careers: Array, path: String = DEFAULT_PATH) -> Error` (escreve em `path + ".tmp"` e renomeia)
  - `static func load_all(path: String = DEFAULT_PATH) -> Array` — arquivo ausente → `[]`; JSON inválido, `version` ausente ou diferente → renomeia para `path + ".corrompido"` e retorna `[]`; carreira com `in_progress_mission != ""` → `apply_result(id, FAIL_ABORT, 0, [])` e grava de volta.

- [ ] **Step 1:** Testes (valores exatos):

```gdscript
# test_progression.gd
extends GutTest
func test_ranks():
	assert_eq(Progression.rank_for(0), "Recruta")
	assert_eq(Progression.rank_for(499), "Recruta")
	assert_eq(Progression.rank_for(500), "Soldado")
	assert_eq(Progression.rank_for(99999), "Capitão")
func test_points():
	# 500*1.5 + 500*0.5*0.4 = 850
	assert_eq(Progression.mission_points(500, Difficulty.Level.VETERANO, 0.4, false), 850)
	assert_eq(Progression.mission_points(500, Difficulty.Level.VETERANO, 0.4, true), 425)
	assert_eq(Progression.mission_points(500, Difficulty.Level.RECRUTA, 0.0, false), 250)
func test_medals():
	var m := Progression.medals_for({"hits_taken":0,"alarm_raised":false,"mission_id":"deserto_1","theater":"deserto"},
		{"deserto_1":true}, {"deserto":["deserto_1","deserto_2"]})
	assert_eq(m, ["sem_ferimentos","fantasma"] as Array[String])
```

```gdscript
# test_career.gd
extends GutTest
func test_name_validation():
	assert_eq(Career.validate_name("   ", []), Textos.ERR_NAME_EMPTY)
	assert_eq(Career.validate_name("x".repeat(21), []), Textos.ERR_NAME_LONG)
	var c := Career.new(); c.name = "Silva"
	assert_eq(Career.validate_name(" silva ", [c]), Textos.ERR_NAME_TAKEN)
	c.status = Career.Status.KIA
	assert_eq(Career.validate_name("Silva", [c]), "")
func test_success_and_death():
	var c := Career.new(); c.begin_mission("deserto_1")
	c.apply_result("deserto_1", MissionOutcome.Result.SUCCESS, 850, ["fantasma"])
	assert_eq(c.points, 850); assert_true(c.completed.has("deserto_1")); assert_eq(c.in_progress_mission, "")
	c.apply_result("deserto_2", MissionOutcome.Result.KIA, 0, [])
	assert_eq(c.status, Career.Status.KIA)
func test_failure_keeps_career():
	var c := Career.new()
	c.apply_result("deserto_1", MissionOutcome.Result.FAIL_NO_OBJECTIVE, 0, [])
	assert_eq(c.status, Career.Status.ACTIVE); assert_eq(c.points, 0); assert_eq(c.missions_flown, 1)
func test_roundtrip():
	var c := Career.new(); c.name = "Ana"; c.level = Difficulty.Level.SOLDADO; c.points = 10; c.medals = ["sombra"]
	var d := Career.from_dict(c.to_dict())
	assert_eq(d.name, "Ana"); assert_eq(d.level, Difficulty.Level.SOLDADO); assert_eq(d.medals, c.medals)
```

```gdscript
# test_career_store.gd
extends GutTest
const P := "user://test_carreiras.json"
func after_each():
	for f in [P, P + ".corrompido", P + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
func test_missing_file_is_empty():
	assert_eq(CareerStore.load_all(P), [])
func test_roundtrip():
	var c := Career.new(); c.name = "Ana"
	assert_eq(CareerStore.save_all([c], P), OK)
	assert_eq(CareerStore.load_all(P)[0].name, "Ana")
func test_corrupted_file_is_kept_aside():
	var f := FileAccess.open(P, FileAccess.WRITE); f.store_string("{lixo"); f.close()
	assert_eq(CareerStore.load_all(P), [])
	assert_true(FileAccess.file_exists(P + ".corrompido"))
func test_wrong_version_is_kept_aside():
	var f := FileAccess.open(P, FileAccess.WRITE); f.store_string('{"version":99,"careers":[]}'); f.close()
	assert_eq(CareerStore.load_all(P), []); assert_true(FileAccess.file_exists(P + ".corrompido"))
func test_quit_mid_mission_counts_as_abort():
	var c := Career.new(); c.name = "Ana"; c.begin_mission("deserto_1")
	CareerStore.save_all([c], P)
	var loaded: Career = CareerStore.load_all(P)[0]
	assert_eq(loaded.in_progress_mission, ""); assert_eq(loaded.missions_flown, 1)
	assert_eq(loaded.status, Career.Status.ACTIVE)
```

- [ ] **Step 2–4:** FAIL → implementar (adicionar `ERR_NAME_*` em `textos.gd`: "Digite um nome.", "Use no máximo 20 caracteres.", "Já existe uma carreira ativa com esse nome.") → PASS.
- [ ] **Step 5:** Commit `feat: pontos, patentes, medalhas e carreira salva`.

---

### Task 6: Definição de missões e liberação

**Files:** Create `src/core/mission_def.gd`, `src/core/mission_catalog.gd`, `data/missions/treino.tres`, `data/missions/deserto_1.tres`; Test `tests/unit/test_mission_catalog.gd`

**Interfaces:**
- Produces `class_name MissionDef extends Resource`: `@export var id: String`, `theater: String` ("treino","deserto","artico","floresta"), `index: int` (1–4; 0 no treino), `title: String`, `briefing: String` (multilinha), `time_limit_s: float` (0 = sem limite), `base_points: int`, `objective_type: int` (`enum Objective { NONE, DESTROY }` — outros tipos entram no Marco 2), `scene_path: String`, `is_training: bool`.
- Produces `class_name MissionCatalog`: `const THEATERS := ["deserto","artico","floresta"]`; `static func all() -> Array[MissionDef]` (carrega `data/missions/*.tres`); `static func get_def(id: String) -> MissionDef`; `static func slots_for(theater: String) -> Array` (4 entradas: `MissionDef` ou `null` = "Em breve"); `static func is_unlocked(def: MissionDef, completed: Dictionary) -> bool` (treino e index 1 sempre; index N exige `"<theater>_<N-1>"` em `completed`); `static func theater_ids() -> Dictionary` (theater → Array de ids existentes + ids futuros `"<theater>_1".."_4"`, para a medalha de cenário).
- Dados: `deserto_1` — título "Operação Vento Seco", objetivo DESTROY (antena de radar), `time_limit_s=480`, `base_points=500`, `scene_path="res://levels/deserto_1.tscn"`. `treino` — "Campo de Treinamento", sem limite, 0 pontos.

- [ ] **Step 1:** Teste:

```gdscript
extends GutTest
func test_unlocks():
	var d1 := MissionCatalog.get_def("deserto_1")
	assert_true(MissionCatalog.is_unlocked(d1, {}))
	var d2 := MissionDef.new(); d2.id = "deserto_2"; d2.theater = "deserto"; d2.index = 2
	assert_false(MissionCatalog.is_unlocked(d2, {}))
	assert_true(MissionCatalog.is_unlocked(d2, {"deserto_1": true}))
func test_slots_show_coming_soon():
	var s := MissionCatalog.slots_for("deserto")
	assert_eq(s.size(), 4); assert_not_null(s[0]); assert_null(s[1])
	assert_eq(MissionCatalog.slots_for("artico").filter(func(x): return x != null).size(), 0)
func test_desert_1_values():
	var d := MissionCatalog.get_def("deserto_1")
	assert_eq(d.time_limit_s, 480.0); assert_eq(d.base_points, 500); assert_eq(d.objective_type, MissionDef.Objective.DESTROY)
```

- [ ] **Step 2–4:** FAIL → implementar (o `.tscn` da missão ainda não existe; só o caminho) → PASS. Escrever o texto de briefing original de `deserto_1` (3–5 linhas: inimigo montou radar que vigia o corredor aéreo; destruir a antena com explosivo de tempo; extração por helicóptero no norte).
- [ ] **Step 5:** Commit `feat: catálogo de missões e liberação em sequência`.

---

### Task 7: Carga, inventário e cápsulas de suprimento

**Files:** Create `src/core/loadout.gd`, `src/core/inventory.gd`, `src/core/pod_kit.gd`; Test `tests/unit/test_loadout.gd`, `tests/unit/test_inventory.gd`

**Interfaces:**
- Produces `class_name Inventory`: campos `int` `rifle_ammo, grenades, time_bombs, rockets, medkits`; `func use(item: StringName) -> bool` (false se 0); `func add(d: Dictionary) -> void`; `func count(item: StringName) -> int`. Itens: `&"rifle_ammo"`, `&"grenades"`, `&"time_bombs"`, `&"rockets"`, `&"medkits"`.
- Produces `class_name Loadout`: custo por unidade `const COST := {&"rifle_mag":1, &"grenades":1, &"time_bombs":2, &"rockets":3, &"medkits":1}`; `const ROUNDS_PER_MAG := 30`; `var counts: Dictionary`; `func used_capacity() -> int`; `func fits(capacity: int) -> bool`; `func to_inventory() -> Inventory` (mags × 30 viram `rifle_ammo`); `static func default_for(capacity: int) -> Loadout` — 12: 4 mags, 2 granadas, 1 bomba, 1 foguete... (=4+2+2+3=11) + 1 medkit = 12; 14: +2 mags; 18: +3 mags, +1 granada, +1 bomba (=18). `func warnings(objective_type: int) -> Array[String]` → `[Textos.WARN_NO_BOMB]` se DESTROY e `time_bombs == 0` (aviso, não bloqueia).
- Produces `class_name PodKit`: `enum Kit { MUNICAO, EXPLOSIVOS, MEDICO }`; `static func contents(kit: int) -> Dictionary` — MUNICAO `{rifle_ammo:60, grenades:2}`, EXPLOSIVOS `{time_bombs:2, rockets:1}`, MEDICO `{medkits:2, rifle_ammo:30}`; `static func display_name(kit) -> String`; `const PODS_PER_MISSION := 3`; `const DRIFT_PX := 48.0`.

- [ ] **Step 1:** Testes:

```gdscript
# test_loadout.gd
extends GutTest
func test_defaults_fit_exactly():
	for cap in [12, 14, 18]:
		var l := Loadout.default_for(cap)
		assert_eq(l.used_capacity(), cap)
func test_over_capacity():
	var l := Loadout.default_for(12); l.counts[&"rockets"] += 1
	assert_false(l.fits(12))
func test_to_inventory():
	var inv := Loadout.default_for(12).to_inventory()
	assert_eq(inv.rifle_ammo, 120); assert_eq(inv.time_bombs, 1)
func test_warning_without_bomb():
	var l := Loadout.default_for(12); l.counts[&"time_bombs"] = 0
	assert_eq(l.warnings(MissionDef.Objective.DESTROY), [Textos.WARN_NO_BOMB] as Array[String])
```

```gdscript
# test_inventory.gd
extends GutTest
func test_use_and_pods():
	var inv := Inventory.new(); inv.grenades = 1
	assert_true(inv.use(&"grenades")); assert_false(inv.use(&"grenades"))
	inv.add(PodKit.contents(PodKit.Kit.EXPLOSIVOS))
	assert_eq(inv.time_bombs, 2); assert_eq(inv.rockets, 1)
```

- [ ] **Step 2–4:** FAIL → implementar (`WARN_NO_BOMB = "Sem explosivo de tempo você não conseguirá destruir o alvo."`) → PASS.
- [ ] **Step 5:** Commit `feat: carga, inventário e cápsulas`.

---

### Task 8: Visão inimiga e direções do controle

**Files:** Create `src/core/vision.gd`, `src/core/input_dirs.gd`; Test `tests/unit/test_vision.gd`, `tests/unit/test_input_dirs.gd`

**Interfaces:**
- Produces `class_name Vision`: `enum Posture { RUN, WALK, CRAWL }`; `const FOV_DEG := 100.0`; `const POSTURE_FACTOR := {RUN:1.25, WALK:1.0, CRAWL:0.5}`; `const BUSH_FACTOR := 0.4`; `const TRENCH_CRAWL_FACTOR := 0.3`; `const NEAR_ALWAYS_PX := 20.0` (perto demais = vê mesmo de costas); `static func effective_range(base_range: float, posture: int, in_bush: bool, in_trench: bool) -> float` (trench só reduz se CRAWL); `static func can_see(from: Vector2, facing: Vector2, to: Vector2, base_range: float, posture: int, in_bush: bool, in_trench: bool) -> bool` (dentro do alcance efetivo e do cone, ou < NEAR_ALWAYS_PX). A oclusão por paredes fica fora (raycast no inimigo, Task 11).
- Produces `class_name InputDirs`: `const DEADZONE := 0.3`; `static func to_8dir(v: Vector2) -> Vector2` (normalizado, ângulo arredondado a 45°; `Vector2.ZERO` abaixo da deadzone); `static func dir_index(v: Vector2) -> int` (0=leste, sentido horário em coordenadas de tela, 0–7, usado pela animação).

- [ ] **Step 1:** Testes:

```gdscript
# test_vision.gd
extends GutTest
const V = Vision.Posture
func test_cone_and_range():
	assert_true(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(150,0), 200, V.WALK, false, false))
	assert_false(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(-150,0), 200, V.WALK, false, false))
	assert_false(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(150,0), 200, V.CRAWL, false, false))
	assert_true(Vision.can_see(Vector2.ZERO, Vector2.RIGHT, Vector2(-15,0), 200, V.CRAWL, true, false))
func test_trench_only_when_crawling():
	assert_almost_eq(Vision.effective_range(200, V.CRAWL, false, true), 30.0, 0.01)
	assert_almost_eq(Vision.effective_range(200, V.WALK, false, true), 200.0, 0.01)
	assert_almost_eq(Vision.effective_range(200, V.RUN, true, false), 100.0, 0.01)
```

```gdscript
# test_input_dirs.gd
extends GutTest
func test_snap():
	assert_eq(InputDirs.to_8dir(Vector2(0.1, 0.1)), Vector2.ZERO)
	assert_eq(InputDirs.to_8dir(Vector2(1, 0.2)), Vector2.RIGHT)
	assert_true(InputDirs.to_8dir(Vector2(0.9, 0.8)).is_equal_approx(Vector2(1,1).normalized()))
func test_index():
	assert_eq(InputDirs.dir_index(Vector2.RIGHT), 0)
	assert_eq(InputDirs.dir_index(Vector2.DOWN), 2)
	assert_eq(InputDirs.dir_index(Vector2.UP), 6)
```

- [ ] **Step 2–4:** FAIL → implementar → PASS.
- [ ] **Step 5:** Commit `feat: visão inimiga e direções em 8 vias`.

---

### Task 9: Arte e som (CC0 + soldados gerados)

**Files:** Create `assets/**`, `tools/gerar_soldados.gd`, `CREDITOS.md`, `tests/unit/test_assets.gd`

**Interfaces:**
- Produces: `assets/tiles/deserto.png` + `assets/tiles/deserto_tileset.tres` (TileSet 16 px com terreno: areia, areia escura, rocha, duna, trincheira, estrada, construção, cerca/arame, colisão em rocha/construção); `assets/sprites/soldados/jogador.png` e `inimigo.png` (frames 16×16; linhas = estado `idle, walk, run, crawl, shoot, dead` ; colunas = 5 direções desenhadas (L, SE, S, NE, N) × 4 frames; O/SO/NO por espelhamento); `assets/sprites/objetos/` (radar, bunker, ninho de metralhadora, torre, mina, arbustos, cápsula, paraquedas, helicóptero, explosão); `assets/sfx/*.ogg` (tiro, rajada, granada, explosão, faca, passos areia, alarme, apito, helicóptero, pegar item, ferido, UI); `assets/music/missao_tensa.ogg`, `missao_alarme.ogg`, `menu.ogg`; `assets/fonts/` (fonte pixel CC0/OFL com acentos PT-BR).

- [ ] **Step 1:** Escolher pacotes. Candidatos a verificar (licença e coerência): Kenney "Tiny Battle" (terreno/objetos militares 16 px), Kenney "Particle Pack", Kenney "Impact Sounds"/"Interface Sounds", música CC0 do OpenGameArt. Confirmar o `License.txt` de cada pacote = CC0 antes de copiar. Paleta comum: puxar todos os sprites para uma paleta de ~32 cores (ajuste no Image em `tools/`, se preciso).
- [ ] **Step 2:** `tools/gerar_soldados.gd` (`extends SceneTree`, roda com `--headless -s`): desenha os soldados com a API `Image` (corpo, capacete, arma; uniforme verde-oliva para o jogador, cáqui-arenoso + boina vermelha para o inimigo; personagens originais) e salva os PNGs acima. Rodar: `<godot_console> --headless --path . -s tools/gerar_soldados.gd`.
- [ ] **Step 3:** Teste de integridade:

```gdscript
extends GutTest
func test_required_assets_exist():
	for p in ["res://assets/tiles/deserto_tileset.tres","res://assets/sprites/soldados/jogador.png",
			"res://assets/sprites/soldados/inimigo.png","res://assets/sfx/tiro.ogg","res://assets/sfx/explosao.ogg",
			"res://assets/music/missao_tensa.ogg"]:
		assert_true(ResourceLoader.exists(p), p)
func test_soldier_sheet_size():
	var t: Texture2D = load("res://assets/sprites/soldados/jogador.png")
	assert_eq(t.get_width(), 16 * 5 * 4); assert_eq(t.get_height(), 16 * 6)
```

- [ ] **Step 4:** Rodar testes → PASS. Gerar uma imagem de prévia (cena temporária em `Temporarios/` que mostra tiles e soldados, salva screenshot `Temporarios/previa_arte.png`) e conferir visualmente que estão legíveis e coerentes.
- [ ] **Step 5:** `CREDITOS.md` com cada pacote (nome, autor, URL, licença) + "Soldados: gerados pelo projeto".
- [ ] **Step 6:** Commit `feat: arte e som CC0 e soldados gerados`.

---

### Task 10: Entrada, opções e esquema de controle

**Files:** Create `src/autoload/settings.gd`; Modify `project.godot` (InputMap + autoload); Test `tests/unit/test_settings.gd`

**Interfaces:**
- Produces autoload `Settings`: `enum Scheme { CLASSIC, MODERN }`; `var scheme: int = CLASSIC`; `var music_volume: float = 0.8`, `sfx_volume: float = 1.0`, `fullscreen: bool = true`; `func save() -> void` / `func load_settings() -> void` em `user://opcoes.cfg` (ConfigFile; arquivo inválido → padrões); `func rebind(action: StringName, event: InputEvent) -> void` (persistido).
- Ações InputMap (teclado + controle XInput):

| Ação | Teclado clássico | Controle |
|---|---|---|
| `move_left/right/up/down` | Setas | Analógico esq. / D-pad |
| `fire` | Espaço | A |
| `posture_cycle` | Shift esq. (correr↔andar↔rastejar: ciclo RUN→WALK→CRAWL→WALK) | B |
| `use_item` | Ctrl esq. | X |
| `item_next` / `item_prev` | E / Q | RB / LB |
| `knife` | F | Y |
| `pause` | Esc | Start |
| `map` | Tab | Back |

  Modo MODERN: `move_*` também em WASD; `fire` = botão esquerdo do mouse; `use_item` = botão direito; mira = posição do mouse.

- [ ] **Step 1:** Teste:

```gdscript
extends GutTest
func test_defaults_and_persist():
	var s = load("res://src/autoload/settings.gd").new()
	s.config_path = "user://test_opcoes.cfg"
	assert_eq(s.scheme, s.Scheme.CLASSIC)
	s.scheme = s.Scheme.MODERN; s.save()
	var s2 = load("res://src/autoload/settings.gd").new(); s2.config_path = "user://test_opcoes.cfg"; s2.load_settings()
	assert_eq(s2.scheme, s2.Scheme.MODERN)
	DirAccess.remove_absolute("user://test_opcoes.cfg")
func test_actions_exist():
	for a in ["move_left","move_right","move_up","move_down","fire","posture_cycle","use_item","item_next","item_prev","knife","pause","map"]:
		assert_true(InputMap.has_action(a), a)
```

- [ ] **Step 2–4:** FAIL → implementar (`var config_path := "user://opcoes.cfg"`) → PASS.
- [ ] **Step 5:** Commit `feat: entrada, opções e esquemas de controle`.

---

### Task 11: Jogador, armas, inimigos e obstáculos

**Files:** Create `src/actors/**`, `src/weapons/**`, `src/mission/noise_bus.gd`; Test `tests/integration/test_combat.gd`, `tests/integration/arena_teste.tscn`

**Interfaces:**
- Consumes: `WoundState`, `Inventory`, `Vision`, `InputDirs`, `Difficulty`, `Settings`.
- Produces `Player` (`CharacterBody2D`, `class_name Player`): `var posture: int` (Vision.Posture), `var facing: Vector2`, `var wounds: WoundState`, `var inventory: Inventory`, `var selected_item: StringName`, `var in_bush: bool`, `var in_trench: bool`; `signal died`, `signal hit`, `signal item_used(item)`; `func apply_hit() -> void`. Velocidades (px/s): WALK 60, RUN 100, CRAWL 25, × `wounds.speed_factor()`. Rifle: 8 tiros/s com `fire` segurado, consome 1 de `rifle_ammo` por tiro, projétil 400 px/s, alcance 220 px. CRAWL não atira (fiel ao gênero: rasteja ou atira). `use_item`: granada → arco até 120 px à frente (no MODERN, até o mouse, máx. 120), 0,8 s de voo, raio 32; bomba de tempo → planta no chão, 10 s, raio 40; foguete → 250 px/s, explode no 1º impacto, raio 24; medkit → `wounds.heal()` (não gasta se não houver ferimento). `knife`: alcance 14 px à frente, mata soldado instantaneamente, sem ruído.
- Produces `NoiseBus` (filho de `MissionController`, acessado via grupo `"noise_bus"`): `signal noise(pos: Vector2, radius: float)`; `func emit_noise(pos, radius)`. Raios: tiro 320, explosão 480, arame farpado 96, faca 0.
- Produces `SoldierEnemy` (`class_name SoldierEnemy`): `@export var mode := "sentry"|"patrol"|"tower"`, `@export var patrol_path: NodePath`; estados `SENTRY, PATROL, INVESTIGATE, ATTACK, DEAD`; visão: `Vision.can_see` + raycast contra camada de oclusão (camada 3); `tower` usa alcance ×1.5; alcance base 200 px escalado por `Difficulty.vision_range`; ao ver o jogador espera `enemy_reaction_s` antes de atirar; cada tiro acerta com chance `enemy_accuracy` (jogador CRAWL dentro de trincheira não é atingível); ao ouvir ruído no raio → INVESTIGATE até o ponto; morto por 1 projétil/explosão/faca; `signal alarm_raised` no primeiro ATTACK. Cone de visão sempre visível como polígono translúcido (opacidade a critério do builder).
- Produces `MgNest` (atira rajadas num arco fixo de 60°, só destruído por granada/bomba/foguete), `Bunker` (atira pela fenda; destruído por bomba ou foguete), `Mine` (invisível até 24 px de distância com jogador em CRAWL; explode ao contato), `BarbedWire` (área que reduz velocidade a ×0.3 e emite ruído 96 a cada 1 s dentro).
- Grupos para busca: `"player"`, `"enemy"`, `"destructible"`. Camadas de física: 1 mundo, 2 atores, 3 oclusão de visão, 4 projéteis, 5 áreas (arbusto/trincheira/arame).

- [ ] **Step 1:** Arena de teste (`tests/integration/arena_teste.tscn`): chão plano, um `Player`, um `SoldierEnemy` sentry, uma parede de oclusão, um `Bunker`.
- [ ] **Step 2:** Testes de integração (GUT `simulate`/`wait_physics_frames`):

```gdscript
extends GutTest
var arena
func before_each():
	arena = add_child_autofree(load("res://tests/integration/arena_teste.tscn").instantiate())
func test_crawling_player_behind_enemy_is_unseen():
	var e: SoldierEnemy = arena.get_node("Sentinela"); var p: Player = arena.get_node("Player")
	p.posture = Vision.Posture.CRAWL; p.global_position = e.global_position - e.facing * 60
	await wait_physics_frames(10)
	assert_ne(e.state, SoldierEnemy.State.ATTACK)
func test_wall_blocks_vision():
	var e: SoldierEnemy = arena.get_node("SentinelaAtrasDaParede"); await wait_physics_frames(10)
	assert_ne(e.state, SoldierEnemy.State.ATTACK)
func test_gunshot_noise_draws_enemy():
	var e: SoldierEnemy = arena.get_node("Sentinela")
	get_tree().get_first_node_in_group("noise_bus").emit_noise(e.global_position + Vector2(0, 100), 320)
	await wait_physics_frames(2)
	assert_eq(e.state, SoldierEnemy.State.INVESTIGATE)
func test_rifle_does_not_kill_bunker_but_bomb_does():
	var b = arena.get_node("Bunker")
	b.take_damage(&"bullet"); assert_false(b.destroyed)
	b.take_damage(&"time_bomb"); assert_true(b.destroyed)
func test_knife_kills_silently():
	var e: SoldierEnemy = arena.get_node("Sentinela"); var p: Player = arena.get_node("Player")
	watch_signals(get_tree().get_first_node_in_group("noise_bus"))
	p.global_position = e.global_position + Vector2(-10, 0); p.facing = Vector2.RIGHT
	p.do_knife(); assert_eq(e.state, SoldierEnemy.State.DEAD)
	assert_signal_not_emitted(get_tree().get_first_node_in_group("noise_bus"), "noise")
func test_two_hits_kill_on_veterano():
	var p: Player = arena.get_node("Player"); p.wounds = WoundState.new(2)
	watch_signals(p); p.apply_hit(); p.apply_hit()
	assert_signal_emitted(p, "died")
```

(`take_damage(kind: StringName) -> void` e `destroyed: bool` são a interface comum de `"destructible"`; `do_knife() -> void` é chamado pela ação `knife`.)

- [ ] **Step 3:** Rodar → FAIL. **Step 4:** Implementar cenas e scripts, com animações a partir das spritesheets da Task 9 (`AnimatedSprite2D` + `flip_h` para O/SO/NO), partículas (poeira ao correr, fumaça de explosão, cartuchos) e sons. **Step 5:** Rodar → PASS.
- [ ] **Step 6:** Verificação manual: abrir a arena com `<godot> --path . tests/integration/arena_teste.tscn`, jogar 2 min nos dois esquemas de controle; confirmar movimento em 8 direções, troca de postura, tiro na direção virada (clássico) e mira no mouse (moderno).
- [ ] **Step 7:** Commit `feat: jogador, armas, inimigos e obstáculos`.

---

### Task 12: Missão: controlador, salto, cápsulas, extração, HUD e pausa

**Files:** Create `src/mission/*` (exceto noise_bus), `src/autoload/game.gd`; Test `tests/integration/test_mission_flow.gd`, `tests/integration/missao_teste.tscn`

**Interfaces:**
- Consumes: tudo de `src/core`, `Player`, `NoiseBus`.
- Produces autoload `Game`: `var careers: Array` (carregado via `CareerStore.load_all()` no `_ready`), `var current: Career`, `var mission: MissionDef`, `var loadout: Loadout`, `var pod_plan: Array` (3 × `{kit: int, pos: Vector2}`), `var drop_point: Vector2`, `var last_report: Dictionary`; `func start_mission() -> void` (chama `current.begin_mission`, salva, `Router.go(&"mission")`); `func finish_mission(result: int, stats: Dictionary) -> void` (calcula pontos e medalhas, `apply_result`, salva, preenche `last_report = {result, points, medals, rank_before, rank_after}`, `Router.go(&"result")`).
- Produces `MissionController` (raiz de cada cena de fase, `class_name MissionController`): `@export var def: MissionDef`; nós esperados na cena: `TileMapLayer` "Terreno", "Insercao" (Marker2D; o jogador pode escolher outro ponto no briefing), "Extracao" (`ExtractionZone`), `ObjectiveTarget`(s) (`signal destroyed`), "Inimigos"; `var clock: MissionClock`, `var alarm_raised: bool`, `var objective_done: bool`; `func abort() -> void`; `signal ended(result: int)`. A cada `_physics_process` chama `MissionOutcome.resolve(...)`; ao obter resultado ≠ -1 para tudo e chama `Game.finish_mission` (no treino: volta ao menu sem afetar a carreira).
- `ParachuteDrop`: animação de 3 s de descida no `drop_point` com deriva aleatória até 32 px; o relógio começa a contar ao tocar o chão. Cápsulas caem nas posições planejadas ± `PodKit.DRIFT_PX`; pegar = `inventory.add(PodKit.contents(kit))` + som.
- `ExtractionZone`: helicóptero visível; jogador dentro da área por 1 s = `extracted`.
- HUD (CanvasLayer, pixel font): tempo mm:ss (pisca < 60 s), munição, granadas, bombas, foguetes, kits, ícone de ferimento (0..n), postura, item selecionado, bússola apontando ao objetivo (ou à extração depois de cumprido).
- Pausa (`pause`, perda de foco da janela via `NOTIFICATION_APPLICATION_FOCUS_OUT`, ou `Input.joy_connection_changed` com desconexão): mostra mapa reduzido (posição do jogador, objetivo, extração, cápsulas) e botões "Continuar", "Opções", "Abortar missão" (confirmação → `abort()`).
- Música: `missao_tensa` em loop; troca para `missao_alarme` com crossfade de 1 s quando `alarm_raised`.

- [ ] **Step 1:** `tests/integration/missao_teste.tscn`: fase mínima 40×30 tiles com 1 `ObjectiveTarget`, extração e nenhum inimigo; `def` com `time_limit_s = 5`.
- [ ] **Step 2:** Testes:

```gdscript
extends GutTest
var m: MissionController
func before_each():
	Game.current = Career.new(); Game.current.name = "Teste"
	Game.loadout = Loadout.default_for(12); Game.pod_plan = []
	m = load("res://tests/integration/missao_teste.tscn").instantiate()
	m.skip_parachute = true
	add_child_autofree(m)
	watch_signals(m)
func test_success_path():
	m.get_node("Alvo").take_damage(&"time_bomb")
	m.player.global_position = m.get_node("Extracao").global_position
	await wait_seconds(1.2)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.SUCCESS])
func test_time_out_is_mia():
	await wait_seconds(5.3)
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.MIA])
func test_abort():
	m.abort()
	assert_signal_emitted_with_parameters(m, "ended", [MissionOutcome.Result.FAIL_ABORT])
func test_focus_loss_pauses():
	m.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused)
	get_tree().paused = false
```

(`skip_parachute: bool` e `player: Player` são campos públicos do controlador para testes. Os testes não chamam `Game.finish_mission`: `MissionController` só chama se `Game.current` tiver `in_progress_mission`, e em teste ele fica vazio.)

- [ ] **Step 3–5:** FAIL → implementar (luz: `CanvasModulate` + `PointLight2D` nas explosões e nas lanternas do inimigo) → PASS.
- [ ] **Step 6:** Commit `feat: fluxo da missão, HUD e pausa`.

---

### Task 13: Fases — Treino e "Operação Vento Seco"

**Files:** Create `levels/treino.tscn`, `levels/deserto_1.tscn`; Test `tests/integration/test_levels.gd`

**Interfaces:**
- Consumes: `MissionController` e os nós esperados (Task 12), atores (Task 11), tileset (Task 9).

Conteúdo (o builder desenha o mapa; estes números são fixos):
- **Treino** (60×40 tiles, sem tempo, `def = treino.tres`): estações em sequência com placas de texto: mover/posturas → arbustos e trincheira com sentinela que só "marca" o jogador (sem tiros reais; ser visto mostra aviso e devolve à estação) → alvos de tiro → granada no ninho de metralhadora inerte → bomba de tempo no bunker inerte → cápsula de suprimento → kit médico → extração.
- **Deserto 1** (160×100 tiles = 2560×1600 px, entardecer, `def = deserto_1.tres`): inserção no sul; radar (ObjectiveTarget, destruível só por `time_bomb`) cercado de arame farpado no centro-norte; extração no extremo norte. Inimigos: 6 sentinelas, 3 patrulhas, 2 torres, 2 ninhos de metralhadora, 1 bunker, 1 campo minado (8 minas) no caminho mais curto. Ao menos 2 rotas viáveis (trincheiras a oeste; dunas e arbustos a leste). Tempo 480 s no Veterano.

- [ ] **Step 1:** Teste de sanidade das fases:

```gdscript
extends GutTest
func test_levels_have_required_nodes():
	for id in ["treino", "deserto_1"]:
		var def := MissionCatalog.get_def(id)
		var lvl = load(def.scene_path).instantiate()
		assert_true(lvl is MissionController, id)
		for n in ["Terreno", "Insercao", "Extracao"]: assert_true(lvl.has_node(n), id + "/" + n)
		if def.objective_type == MissionDef.Objective.DESTROY:
			assert_gt(lvl.find_children("*", "ObjectiveTarget").size(), 0, id)
		lvl.free()
func test_desert_1_enemy_counts():
	var lvl = load("res://levels/deserto_1.tscn").instantiate()
	var enemies = lvl.find_children("*", "SoldierEnemy")
	assert_eq(enemies.size(), 11)
	assert_eq(lvl.find_children("*", "MgNest").size(), 2)
	assert_eq(lvl.find_children("*", "Mine").size(), 8)
	lvl.free()
```
- [ ] **Step 2–4:** FAIL → montar as fases → PASS.
- [ ] **Step 5:** Verificação manual: jogar o deserto 1 até o fim no Veterano pelas duas rotas e uma vez morrendo; anotar o tempo restante ao extrair. Precisa ser possível vencer com 60–150 s sobrando jogando com cuidado; se não, ajustar o mapa (não a tabela de dificuldade, que é ajustada pelo usuário no ponto de parada).
- [ ] **Step 6:** Commit `feat: fases de treino e deserto 1`.

---

### Task 14: Telas e fluxo completo

**Files:** Create `src/autoload/router.gd`, `src/ui/*`; Modify `project.godot` (cena principal = `src/ui/title.tscn`, autoloads `Router`, `Game`, `Settings`); Test `tests/integration/test_ui_flow.gd`

**Interfaces:**
- Produces autoload `Router`: `func go(screen: StringName) -> void` com fade preto de 0,3 s; telas: `&"title"`, `&"careers"`, `&"mission_select"`, `&"briefing"`, `&"mission"` (carrega `Game.mission.scene_path`), `&"result"`, `&"options"`, `&"credits"`.
- Telas (navegáveis por teclado, controle e mouse; foco inicial sempre definido):
  - **Título:** logo "Atrás das Linhas Inimigas" com arte de fundo; Jogar, Opções, Créditos, Sair.
  - **Carreiras:** lista de ativas (nome, patente, dificuldade, missões); Nova carreira (nome + dificuldade com descrição de cada nível; erros de `Career.validate_name`); Memorial (KIA/MIA com patente, pontos e medalhas); Excluir carreira (confirmação).
  - **Seleção de missão:** Treino + 3 cenários com 4 slots cada (bloqueado / disponível / cumprido / "Em breve").
  - **Briefing/Planejamento:** texto do briefing; mapa da fase (render reduzido da `TileMapLayer`); editor de carga (+/− por item, barra de capacidade `Difficulty.carry_capacity`, avisos de `Loadout.warnings`); 3 cápsulas: escolher kit e clicar/mover cursor no mapa para posicionar; ponto de salto; "Saltar!" (desabilitado se `!loadout.fits`).
  - **Resultado:** `MissionOutcome.display_name`, pontos, medalhas novas, promoção ("Promovido a Cabo!"); se a carreira terminou, tela de memorial.
  - **Opções:** esquema de controle (Clássico/Moderno), remapear teclas, volumes, tela cheia.
  - **Créditos:** conteúdo de `CREDITOS.md`.

- [ ] **Step 1:** Teste do fluxo de dados (sem cliques):

```gdscript
extends GutTest
func test_finish_mission_updates_and_saves():
	Game.careers = []; var c := Career.new(); c.name = "Fluxo"; c.level = Difficulty.Level.VETERANO
	Game.careers.append(c); Game.current = c; Game.mission = MissionCatalog.get_def("deserto_1")
	Game.save_path = "user://test_fluxo.json"
	c.begin_mission("deserto_1")
	Game.finish_mission(MissionOutcome.Result.SUCCESS, {"hits_taken":0,"alarm_raised":true,"time_left_ratio":0.4,"mission_id":"deserto_1","theater":"deserto"})
	assert_eq(c.points, 850); assert_eq(Game.last_report.rank_after, "Soldado")
	assert_eq(CareerStore.load_all("user://test_fluxo.json")[0].points, 850)
	DirAccess.remove_absolute("user://test_fluxo.json")
```

(`Game.save_path: String = CareerStore.DEFAULT_PATH` existe para testes; `finish_mission` não troca de tela quando `Router` não está na árvore.)

- [ ] **Step 2–4:** FAIL → implementar telas → PASS.
- [ ] **Step 5:** Verificação manual com o jogo aberto (`<godot> --path .`): criar carreira, fazer o treino, planejar e jogar o deserto 1, ver resultado; criar segunda carreira e morrer de propósito → ela vai para o memorial; fechar o jogo no meio da missão e reabrir → a missão aparece como abortada.
- [ ] **Step 6:** Commit `feat: telas e fluxo completo do jogo`.

---

### Task 15: Executável, LEIA-ME e entrega para teste

**Files:** Create `export_presets.cfg`, `dev/exportar.ps1`, `LEIA-ME.md`

- [ ] **Step 1:** Preset "Windows Desktop": `embed_pck=true`, ícone do jogo (gerar `assets/icone.png`/`.ico` 256 px), nome do produto "Atrás das Linhas Inimigas", saída `build/windows/AtrasDasLinhasInimigas.exe`.
- [ ] **Step 2:** `dev/exportar.ps1`: roda `dev/testes.ps1` (aborta se falhar) e depois `<godot_console> --headless --path . --export-release "Windows Desktop" build/windows/AtrasDasLinhasInimigas.exe`.
- [ ] **Step 3:** Rodar `powershell -File dev/exportar.ps1`. Esperado: exit 0 e o `.exe` existe (> 30 MB).
- [ ] **Step 4:** Smoke test do executável: copiar `build/windows/AtrasDasLinhasInimigas.exe` para `Temporarios/teste_exe/`, executar com a rede desligada (ou apenas confirmar que não há chamadas de rede no código: `git grep -n "HTTPRequest\|StreamPeerTCP"` → nada) e confirmar que abre a tela de título; fechar.
- [ ] **Step 5:** `LEIA-ME.md` (PT-BR): como jogar (controles nos dois esquemas, objetivo, posturas, ferimentos, cápsulas, carreira), onde fica o save (`%APPDATA%\Godot\app_userdata\Atrás das Linhas Inimigas\`), como abrir o projeto no Godot e como gerar o `.exe`.
- [ ] **Step 6:** Commit `chore: exportação Windows e LEIA-ME`.
- [ ] **Step 7: PONTO DE PARADA.** Entregar ao usuário o caminho do `.exe` e pedir que jogue o treino e o deserto 1 no **Veterano**. Perguntas a fazer: a sensação lembra o jogo da infância? Está difícil demais ou fácil demais (tempo, visão inimiga, precisão, ferimentos)? O controle clássico está do jeito que lembra? Registrar as respostas em `docs/superpowers/specs/2026-12-07-jogo-comando-paraquedista-design.md` (nova seção "Retorno do Marco 1") — elas definem o plano do Marco 2 (as outras 11 missões, objetivos de resgate/documentos/foto/sabotagem, veículos, ártico e floresta).
