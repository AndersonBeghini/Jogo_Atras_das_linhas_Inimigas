# Helicóptero decola com o soldado: plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Encostar no helicóptero embarca o soldado (sem barra), o helicóptero decola em ~3 s e só então vem a tela de resultado.

**Architecture:** Toda a animação vive em `ExtractionZone` (máquina de estados: pousado → embarcando → decolando → partiu). O `MissionController` decide o resultado quando `extracted` dispara e espera `ExtractionZone.TAKEOFF_S` em vez de `END_DELAY_S` nos finais com embarque. O HUD perde a barra.

**Tech Stack:** Godot 4.7.2, GDScript, GUT 9.7.1.

**Spec:** `docs/superpowers/specs/2026-12-09-helicoptero-decola-design.md`

## Global Constraints
- Texto ao usuário em pt-BR; nenhuma arte nova em `assets/` (sombra desenhada em código).
- Finais sem embarque (KIA, MIA, abandono) não mudam.
- Testes: `powershell -ExecutionPolicy Bypass -File dev/testes.ps1`; qualquer SCRIPT ERROR é falha.

## Review Focus
- Prisioneiros libertos que vêm atrás do soldado precisam ser contados (antes a barra de 1 s dava esse tempo). Ruling: o helicóptero espera até `BOARD_WAIT_S = 1.5` s que todos os libertos vivos cheguem a `RESCUE_RADIUS`; sem libertos a caminho, `extracted` dispara no mesmo quadro.
- Inimigos atirando durante a decolagem: soldado embarcado sai dos grupos via `Player.set_airborne(true)`, não toma dano nem é alvo.
- Soldado morto encostando (corpo empurrado) não embarca.
- Fim da decolagem com a árvore pausada (menu de pausa): o timer de fim usa `process_always = false`, como hoje.
- Jogador já dentro da área no pouso do paraquedas: `body_entered` dispara quando a colisão volta, comportamento igual ao atual.

---

### Task 1: Embarque e decolagem no `ExtractionZone`

**Files:**
- Modify: `src/mission/extraction_zone.gd`
- Modify: `src/mission/mission_controller.gd` (`_on_extracted`, `_check_end`, remover `extraction_progress`)
- Modify: `src/mission/hud.gd` (remover `_extract_bar`)
- Test: `tests/integration/test_decolagem.gd` (novo); ajustar esperas em `test_mission_flow.gd`/`test_resgate.gd` só se falharem por tempo.

**Interfaces:**
- Produces em `ExtractionZone`: `signal extracted` (mantido), `signal departed`, `const TAKEOFF_S := 3.0`, `const BOARD_WAIT_S := 1.5`, `var boarded: bool`, `var departed_done: bool`; remove `HOLD_S`, `progress()`.
- `MissionController`: remove `extraction_progress()`.

- [ ] **Step 1: testes que falham** em `tests/integration/test_decolagem.gd` (usa `missao_teste.tscn` como `test_mission_flow`, com o mesmo before/after_each):
  - `test_touch_boards_at_once`: alvo destruído, jogador posto no centro de `Extracao`, `await wait_physics_frames(3)` → `ext.boarded` true, `m.player.visible` false, `m.player.is_in_group(&"damageable")` false, sinal `ended` com SUCCESS.
  - `test_heli_climbs_and_leaves`: após embarque, `await wait_seconds(1.5)` → `ext._heli.scale.x > 1.2` e `ext._shadow.visible`; `await wait_seconds(2.0)` → `ext.departed_done` true e `ext._heli.position.length() > 300`.
  - `test_result_screen_waits_takeoff`: troca `Game.show_result` não é mockável; em vez disso verificar `m.end_delay()` == `ExtractionZone.TAKEOFF_S + 0.5` depois do embarque e == `MissionController.END_DELAY_S` num KIA (`m.player.apply_explosion(9)`).
  - `test_no_progress_bar`: `assert_false(m.hud.get(&"_extract_bar") != null)`.
  - `test_dead_player_does_not_board`: `m.player.apply_explosion(9)`, depois move para a extração, 3 quadros → `ext.boarded` false.
- [ ] **Step 2:** rodar `dev/testes.ps1 "-gtest=res://tests/integration/test_decolagem.gd"` — Expected: falhas (sem `boarded`, `end_delay`).
- [ ] **Step 3: implementar.**
  - `ExtractionZone`: `body_entered` de `Player` vivo e não `boarded` → `_board(p)`: `boarded = true`, `p.set_airborne(true)`, `p.global_position = global_position`. Em `_physics_process`, enquanto embarcando: se não há prisioneiro liberto vivo fora de `RESCUE_RADIUS` ou passou `BOARD_WAIT_S`, emite `extracted` (o controller conta `prisoners_near()` aí), esconde e desativa (`visible=false`, `process_mode=DISABLED`, sai do grupo `prisoner` depois da contagem) os libertos próximos e começa a decolar.
  - Decolagem, `u = t / TAKEOFF_S`: rotor `16 + 24*u` quadros/s; fase 1 (u < 0,5): `_heli.scale` 1 → 1,5 e `_heli.position.y` 0 → −24; fase 2: `_heli.position += dir * v * delta` com `dir = Vector2(0.45, -1).normalized()` e `v` subindo de 60 a 420 px/s; `_shadow` (Polygon2D elíptico, cor `Color(0,0,0,0.35)`, z −2) fica no chão, encolhe e some com `u`; `_sound.volume_db` −10 → −40. Em `t >= TAKEOFF_S`: `departed_done = true`, `departed.emit()`, `_heli.visible = false`, `_sound.stop()`.
  - `MissionController`: `func end_delay() -> float` devolve `ExtractionZone.TAKEOFF_S + 0.5` se `_extraction and _extraction.boarded`, senão `END_DELAY_S`; `_check_end` usa `end_delay()` no timer e na duração da mensagem; tira a linha `player.visible = false` (o embarque já esconde). Remove `extraction_progress`.
  - `hud.gd`: remove `_extract_bar` e as linhas que o usam.
- [ ] **Step 4:** rodar o arquivo novo — Expected: PASS; depois a suíte inteira — Expected: "All tests passed".
- [ ] **Step 5:** commit `feat: helicóptero decola levando o soldado`.

### Task 2: Docs e verificação visual
- [ ] Atualizar `CLAUDE.md` (fluxo de fim: embarque e decolagem) e `LEIA-ME.md` (frase sobre a extração, se citar a espera de 1 s).
- [ ] Captura de verificação em `Temporarios/` com o jogo em janela (decolagem no meio) e conferir à vista.
- [ ] Suíte inteira verde; commit `docs: decolagem do helicóptero`.
