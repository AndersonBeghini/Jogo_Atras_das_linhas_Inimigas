# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## O projeto

"Atrás das Linhas Inimigas": jogo **original** de ação tática visto de cima (um soldado lançado de paraquedas atrás das linhas inimigas, com relógio, carga limitada e carreira). Godot 4.7.2 + GDScript, exportado como `.exe` Windows offline. Responder ao usuário em português do Brasil.

- O jogo é do mesmo gênero de clássicos dos anos 80, mas **não** pode recriar um jogo existente: nomes, missões, mapas, personagens, arte, música e visual são originais ou CC0 (ver `CREDITOS.md`).
- Design aprovado e retorno de testes do usuário: `docs/superpowers/specs/2026-12-07-jogo-comando-paraquedista-design.md` (a seção "Retorno do Marco 1" guia o Marco 2: perspectiva 3/4, mapa em F2 etc.). Plano do Marco 1: `docs/superpowers/plans/2026-12-07-fatia-vertical.md`.
- Instruções de jogo e controles: `LEIA-ME.md`.

## Comandos (PowerShell, a partir da raiz)

```powershell
powershell -File dev/baixar_ferramentas.ps1   # baixa Godot portátil, modelos de exportação e GUT para ferramentas/
powershell -File dev/testes.ps1               # todos os testes (GUT headless)
powershell -File dev/testes.ps1 "-gtest=res://tests/integration/test_combat.gd"   # um arquivo (lista separada por vírgula aceita)
powershell -File dev/gerar_arte.ps1           # regera assets/ via tools/gerar_arte.gd
powershell -File dev/exportar.ps1             # roda os testes e gera build/windows/AtrasDasLinhasInimigas.exe
ferramentas/godot/Godot_v4.7.2-stable_win64.exe --path . -e   # editor
```

- `dev/testes.ps1` considera falha qualquer `SCRIPT ERROR` ou a ausência de "All tests passed": o GUT sai com 0 quando um script de teste não compila.
- O `.exe` não pode ser sobrescrito com o jogo aberto: feche o processo `AtrasDasLinhasInimigas` antes de exportar.
- Arquivos temporários (logs, capturas, scripts de diagnóstico) vão em `Temporarios/` (ignorado pelo git).
- O Godot roda em modo autocontido (`ferramentas/godot/_sc_`), mas o `user://` do projeto continua em `%APPDATA%\Godot\app_userdata\Atrás das Linhas Inimigas` (saves e configurações).

## Arquitetura

**Regras puras em `src/core/`** (`class_name`, sem nós): dificuldade, ferimentos, relógio, resultado da missão, progressão, carreira e save, catálogo de missões, carga e inventário, visão, terreno. A maior parte dos testes unitários cobre essa camada. Tabelas de balanceamento ficam aqui (ex.: `difficulty.gd`).

**Autoloads** `Settings`, `Game` e `Router` (`src/autoload/`). No código, acesse-os com `get_node_or_null(^"/root/Game")` etc., e não pelo identificador global: scripts carregados com `-s` (GUT, ferramentas) não compilam com o identificador. Fluxo da missão no `Game`: `choose_mission` → `start_mission` → `record_result` (aplica e salva na hora) → `show_result` (troca de tela). `finish_mission` faz os dois últimos. `revive_current` revive o soldado e prepara a mesma missão de novo.

**Entrada na missão: sobrevoo.** `MissionController._start_fly_over` cria um `FlyOver` (`src/mission/fly_over.gd`). A rota vem de `FlightPath` (`src/core/flight_path.gd`, regra pura também usada pelo briefing). O avião entra pelo lado da extração e passa sobre a `Insercao`. Até saltar, o jogador fica "a bordo" com `Player.set_airborne(true)`: invisível, sem colisão e fora dos grupos `player` e `damageable`. Cada tiro lança a próxima cápsula de `Game.pod_plan`, e o último tiro faz o soldado saltar. O relógio só começa no pouso. Com `skip_parachute = true` (testes e capturas) não há sobrevoo.

**Saída: decolagem.** `ExtractionZone` (`src/mission/extraction_zone.gd`) embarca o soldado assim que um `Player` vivo encosta (`set_airborne(true)`, sem barra). Se há prisioneiros libertos a caminho, espera até `BOARD_WAIT_S` (1,5 s) que cheguem a `RESCUE_RADIUS`; então emite `extracted` (o controller decide o resultado e conta os prisioneiros nesse instante), embarca os próximos e decola em `TAKEOFF_S` (3 s): sobe, sai da tela e emite `departed`. `MissionController.end_delay()` faz a tela de resultado esperar a decolagem; nos outros finais continua `END_DELAY_S`.

**Fases montadas em código.** Cada fase em `levels/` estende `MissionController` (`src/mission/mission_controller.gd`) e sobrescreve `_build_level()`. Para montar, use os helpers: `make_terrain`, `paint`/`paint_rect`, `add_enemy`, `add_tower`, `add_nest`, `add_bunker`, `add_jeep(route)`, `add_mine`, `add_wire` (recebe o **centro** em pixels), `add_bush`, `add_palm`, `add_tent`, `add_objective(nome, pos, art = &"radar" | &"tanque" | &"aviao_pista" | &"gerador")` (moldura, colisão, alcance da explosão e offset do sprite por desenho em `ObjectiveTarget.FRAMES`; o avião é 160×128, colisão 112×28, alcance 60), `add_collect`, `add_cell(pos, n)`, `add_extraction`, `add_trigger`, `spawn_pod`. Os `.tscn` são só o nó raiz com script. Textos e números de cada missão ficam em `data/missions/*.tres` (`MissionDef`). Cada missão nova precisa entrar na lista explícita `_PATHS` de `src/core/mission_catalog.gd`, porque listar `res://` não é confiável no `.exe`.
- Ordem em `MissionController._ready`: primeiro cria o `NoiseBus`, depois chama `_build_level()`. Os inimigos se conectam ao barramento no próprio `_ready`.
- O `TileMapLayer` do terreno fica no grupo `"terreno"`, que o jogador lê para saber se está na trincheira. Coordenadas do atlas e quais tiles são sólidos ou opacos: `src/core/terreno.gd`.
- `free_spot(pos)` move o jogador para fora de tiles sólidos. A inserção é usada no spawn sem sobrevoo e como alvo da rota do avião.
- **Tipos de objetivo** (`MissionDef.Objective`): `NONE`, `DESTROY`, `COLLECT`, `RESCUE`, `PHOTO`. Tipos novos vão sempre no fim do enum, porque o número fica salvo nos `.tres`.
  - `DESTROY` cumpre quando todos os nós do grupo `objective` têm `is_destroyed`. O HUD mostra "x de y" a cada alvo.
  - `COLLECT` usa o mesmo contrato com `CollectItem`, a pasta que o jogador pega ao passar por cima.
  - `PHOTO` usa o mesmo contrato com `PhotoTarget` (`src/mission/photo_target.gd`, `add_photo_target`): `is_destroyed` quer dizer "fotografada". Só nessas missões o `Player` tem `has_camera` (fora da carga): `item_cycle()` inclui `&"camera"`, e `take_photo()` exige o alvo a até `PHOTO_RANGE` (96 px), à frente (`facing·dir ≥ 0,5`) e com o raio de oclusão (máscara 4) livre. O clarão emite ruído de raio 60. O HUD monta os itens a partir de `player.item_cycle()`.
  - `RESCUE` não usa o grupo `objective`: `add_cell` cria uma `PrisonCell` e prisioneiros `Prisoner` irmãos dela na árvore. Chegar à porta abre a cela. Na extração, `objective_done = MissionOutcome.rescue_ok(ExtractionZone.prisoners_near())`, que conta os libertos e vivos a até 48 px.
- **Noite:** `MissionDef.vision_mult` (padrão 1,0; 0,7 na `deserto_4`) multiplica a visão de todos os inimigos (`_setup_enemies` copia o valor). Com valor menor que 1, o jogador ganha uma `PointLight2D`. A escuridão vem de `ambient`.
- **Alvos dos inimigos:** `EnemyTargets.candidates`/`nearest_visible` (`src/actors/enemy/enemy_targets.gd`) devolvem o jogador e os prisioneiros libertos. `SoldierEnemy`, `TurretBase` e `Jeep` miram o mais próximo visível, lendo `posture`, `in_bush` e `in_trench` por duck typing. A bala do jogador atravessa prisioneiros.
- `add_mine` e `add_bush` mantêm 24 px entre mina e arbusto, para que um arbusto nunca esconda uma mina. `add_pine` (pinheiro do Ártico) segue a mesma regra e entra no grupo `bush`: colado no tronco, o soldado fica coberto.
- **Pegadas na neve:** `Pegadas` (`src/core/pegadas.gd`) é a regra pura: id crescente por marca, vida `life_s` (`MissionDef.footprint_life_s`, 40 s; 15 na nevasca), metade para a marca fraca de quem rasteja, `newest_visible` e `next_on_trail` (que prefere a marca do mesmo `source`, o id de quem pisou, para o guarda não ziguezaguear entre o soldado e o prisioneiro). O `MissionController` cria um `FootprintLayer` (`src/mission/footprint_layer.gd`, grupo `pegadas`, relógio próprio que para na pausa) **antes** de `_build_level`. `Player._footsteps` e `Prisoner._stamp` chamam `try_stamp`, que só marca onde `Terreno.marks_footprints` (neve). A bordo (fora do grupo `player`) não marca.
- **Guarda segue o rastro:** `SoldierEnemy` em sentinela ou patrulha (não torre, não treino) procura a cada `TRACK_CHECK_S` a pegada mais nova a até `TRACK_RANGE_MULT` (0,6) da visão, no cone (`Vision.can_see_mark`, sem o "perto sempre vê") e sem oclusão. Achou: `INVESTIGATE` com `tracking_id`, um "?" na cabeça e até `TRACK_MAX_STEPS` (8) pegadas; depois espera e volta. Não dá alarme. `_last_tracked` impede que ele siga de novo a mesma trilha ao voltar ao posto.
- **Nevasca:** `snowfall = true` na fase cria um `CPUParticles2D` na fase, que segue o centro da câmera (não fica no jogador, que some a bordo).

**Fases do Ártico** (aprovadas pelo usuário em 2026-12-10; próximo cenário: Floresta) estendem `ArticoFase` (`levels/artico_comum.gd`), que dá `snow_field`, `road` (neve batida, 2 tiles), `ice`, `frozen_creek`, `rocks` (rocha nevada), `loop_px` e `pine_grove`. Chame `pine_grove` por último: ele desvia de inimigos, rotas de patrulha e de jipe, objetivos, inserção e extração. `add_cell(pos, n, sheet)` aceita outra folha de sprites (o cientista).

**Mapa da missão (carta militar).** Um único desenho, usado pelo F2 (`MapOverlay`), pela pausa (`PauseMenu`) e pelo briefing: `MapData` (`src/mission/map_data.gd`) lê a fase, dentro ou fora da árvore, com o terreno agrupado por categoria em faixas mescladas e os marcadores. `Carta` (`src/mission/carta.gd`) desenha papel, grade, terreno, ícones, rosa dos ventos e legenda. Um tipo novo de objetivo ou de terreno precisa entrar em `MapData.refresh_markers`/`CATEGORY` e ganhar um ícone em `Carta.icon`, com nome em `Carta.NAMES`. Com mais da metade do mapa em neve (`snow_base`), o papel fica branco.

**Telas também em código**: `src/ui/*.gd` estendem `Screen` e usam o tema de `tema.gd`. Navegação por `Router.go(&"nome")`, com os nomes listados em `router.gd` `SCREENS`.

**Física e grupos.** Camadas: 1 mundo, 2 atores, 3 oclusão da visão (bit 4), 4 projéteis (8), 5 áreas (16). Grupos usados no código: `player`, `enemy`, `damageable`, `destructible`, `noise_bus`, `terreno`, `bush`, `objective`, `supply_pod`, `camera_shake`, `prisoner`.
- **Uma `Area2D` não detecta `StaticBody2D` nem tiles neste build.** Por isso balas e foguetes calculam o impacto com um raio no trecho percorrido a cada quadro (`Bullet.sweep`). Faça o mesmo em qualquer projétil novo. `body_entered` serve só para atores, como na mina, na zona de extração e nas cápsulas.
- O dano de explosão (`Explosion._damage`) percorre o grupo `damageable` por distância, sem física e sem linha de visão. Para que um alvo novo receba esse dano, ele precisa estar nesse grupo e ter `take_damage(kind)`.

**Assets** são gerados por `tools/gerar_arte.gd`: tiles, folhas de soldados, objetos, ícone, sons WAV e músicas com loop. Os sons e a fonte vêm de pacotes Kenney CC0. Para mudar a arte, mude o gerador e rode `dev/gerar_arte.ps1`, em vez de editar os PNGs à mão.
- Cada leva nova de desenhos usa a própria `RandomNumberGenerator` com semente fixa (`rng_relevo`, `rng_aviao`, `rng_deserto`, `rng_artico`), para que os PNGs já aprovados não mudem nenhum byte. Depois de gerar, confira com `git status assets/`.
- O jipe (`jipe.png`, quadros 48×48, chão sob o centro em (24, 30), sprite com offset −6) e o avião da pista (`aviao_pista.png`, 160×128, chão em (80, 80), offset −16) são renderizados de modelos de voxels (`_jipe_modelo`/`_aviao_modelo` + `_render_voxels`, perspectiva 3/4 com `JIPE_K`; `finos = true` mostra peças de 1 voxel, como a cauda). Para mudar o desenho, mude o modelo, não os pixels. O desenho do jipe foi aprovado pelo usuário em 2026-12-10.
- `terreno.png` e `relevo.png` crescem por linhas novas (o Ártico é a linha 2 do terreno e a linha de `ROCHA_NEVE` no relevo). `test_assets.gd` guarda o md5 das linhas antigas: elas não podem mudar.

## Testes

GUT 9.7.1 em `tests/unit/` (regras) e `tests/integration/` (combate na `arena_teste.tscn`, fluxo de missão, fases reais, telas, regressões em `test_review_fixes.gd` e `test_bug_reports.gd`).
- Testes que usam `Game` trocam `Game.save_path` por um arquivo `user://test_*.json` e restauram tudo em `after_each`.
- Testes de fase instanciam `levels/*.tscn` com `skip_parachute = true`. Para cenários de regra (alvos, resgate, jipe, noite, pegadas, foto), use `tests/integration/missao_objetivos.gd`. É uma fase configurável: defina `objective`, `night_mult`, `fill` (chão, ex. `Terreno.NEVE`), `footprint_life` e um callback `build` antes de `add_child`.
- Com a árvore pausada, use `wait_physics_frames` e despause dentro do teste: `wait_seconds` do GUT trava.
- Capturas de tela (precisa de janela, não roda headless): `ferramentas/godot/Godot_v4.7.2-stable_win64_console.exe --path . -s tools/capturar_fase.gd -- res://levels/<fase>.tscn <x> <y> <saida.png>`.
- GDScript não infere o tipo de expressões vindas de `Variant`: declare o tipo explícito (`var x: bool = ...`).
- Use uma instância de `JSON` com `.parse()` em vez de `JSON.parse_string`, que loga um erro do motor e o GUT conta como falha.
