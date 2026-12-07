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

**Fases montadas em código.** Cada fase em `levels/` estende `MissionController` (`src/mission/mission_controller.gd`) e sobrescreve `_build_level()`. Para montar, use os helpers: `make_terrain`, `paint`/`paint_rect`, `add_enemy`, `add_tower`, `add_nest`, `add_bunker`, `add_mine`, `add_bush`, `add_objective`, `add_extraction`, `add_trigger`, `spawn_pod`. Os `.tscn` são só o nó raiz com script. Textos e números de cada missão ficam em `data/missions/*.tres` (`MissionDef`). Cada missão nova precisa entrar na lista explícita `_PATHS` de `src/core/mission_catalog.gd`, porque listar `res://` não é confiável no `.exe`.
- Ordem em `MissionController._ready`: primeiro cria o `NoiseBus`, depois chama `_build_level()`. Os inimigos se conectam ao barramento no próprio `_ready`.
- O `TileMapLayer` do terreno fica no grupo `"terreno"`, que o jogador lê para saber se está na trincheira. Coordenadas do atlas e quais tiles são sólidos ou opacos: `src/core/terreno.gd`.
- `free_spot(pos)` move o ponto de salto e as cápsulas para fora de tiles sólidos.
- `add_mine` e `add_bush` mantêm 24 px entre mina e arbusto, para que um arbusto nunca esconda uma mina.

**Telas também em código**: `src/ui/*.gd` estendem `Screen` e usam o tema de `tema.gd`. Navegação por `Router.go(&"nome")`, com os nomes listados em `router.gd` `SCREENS`.

**Física e grupos.** Camadas: 1 mundo, 2 atores, 3 oclusão da visão (bit 4), 4 projéteis (8), 5 áreas (16). Grupos usados no código: `player`, `enemy`, `damageable`, `destructible`, `noise_bus`, `terreno`, `bush`, `objective`, `supply_pod`, `camera_shake`.
- **Uma `Area2D` não detecta `StaticBody2D` nem tiles neste build.** Por isso balas e foguetes calculam o impacto com um raio no trecho percorrido a cada quadro (`Bullet.sweep`). Faça o mesmo em qualquer projétil novo. `body_entered` serve só para atores, como na mina, na zona de extração e nas cápsulas.
- O dano de explosão (`Explosion._damage`) percorre o grupo `damageable` por distância, sem física e sem linha de visão. Para que um alvo novo receba esse dano, ele precisa estar nesse grupo e ter `take_damage(kind)`.

**Assets** são gerados por `tools/gerar_arte.gd`: tiles, folhas de soldados, objetos, ícone, sons WAV e músicas com loop. Os sons e a fonte vêm de pacotes Kenney CC0. Para mudar a arte, mude o gerador e rode `dev/gerar_arte.ps1`, em vez de editar os PNGs à mão.

## Testes

GUT 9.7.1 em `tests/unit/` (regras) e `tests/integration/` (combate na `arena_teste.tscn`, fluxo de missão, fases reais, telas, regressões em `test_review_fixes.gd` e `test_bug_reports.gd`).
- Testes que usam `Game` trocam `Game.save_path` por um arquivo `user://test_*.json` e restauram tudo em `after_each`.
- Testes de fase instanciam `levels/*.tscn` com `skip_parachute = true`.
- GDScript não infere o tipo de expressões vindas de `Variant`: declare o tipo explícito (`var x: bool = ...`).
- Use uma instância de `JSON` com `.parse()` em vez de `JSON.parse_string`, que loga um erro do motor e o GUT conta como falha.
