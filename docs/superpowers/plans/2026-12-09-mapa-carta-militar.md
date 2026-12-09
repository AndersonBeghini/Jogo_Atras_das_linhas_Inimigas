# Mapa como carta militar: plano de implementação

> **Para agentes:** SUB-SKILL OBRIGATÓRIA: use superpowers:executing-plans para implementar este plano tarefa por tarefa. Os passos usam a sintaxe de checkbox (`- [ ]`).

**Objetivo:** um único desenho de mapa no estilo carta militar, usado pelo F2, pela pausa e pelo briefing, mostrando todos os tipos de objetivo.

**Arquitetura:**
- `MapData` (`src/mission/map_data.gd`) lê uma fase (na árvore ou fora dela) e guarda duas coisas: o terreno por categoria e os marcadores (tipo, posição, direção).
- `Carta` (`src/mission/carta.gd`) tem funções estáticas que desenham papel, grade, terreno, marcadores, rosa dos ventos e legenda num `CanvasItem`.
- `MissionMap` (F2 e pausa) e o briefing passam a usar os dois.

**Tecnologia:** Godot 4.7.2, GDScript, GUT 9.7.1.

**Design:** `docs/superpowers/specs/2026-12-09-mapa-carta-militar-design.md`

## Restrições globais
- Os textos da legenda ficam em português.
- **Categorias de terreno:**
  - `&"rocha"`: ROCHA e RUINA.
  - `&"concreto"`: CONCRETO.
  - `&"sacos"`: SACOS.
  - `&"agua"`: AGUA.
  - `&"grama"`: GRAMA e GRAMA2.
  - `&"duna"`: DUNA.
  - `&"estrada"`: ESTRADA.
  - `&"trincheira"`: TRINCHEIRA.
  - `&"piso"`: PISO.
  - A areia não tem categoria, porque é o papel.
- **Tipos de marcador:**
  - `&"alvo"`: ObjectiveTarget não destruído.
  - `&"pasta"`: CollectItem não pego.
  - `&"cela"`: PrisonCell fechada.
  - `&"resgate"`: Extracao.
  - `&"insercao"`: só no briefing.
  - `&"jogador"`: com direção.
  - `&"capsula"`.
  - `&"torre"`: SoldierEnemy com mode `"tower"`.
  - `&"posicao"`: TurretBase.
  - `&"arame"`: um marcador por BarbedWire, com tamanho.
- **Comando de teste:** `powershell -ExecutionPolicy Bypass -File dev/testes.ps1`.

## Foco da revisão
1. A pasta já pega e a cela já aberta não aparecem mais no mapa ao vivo. Teste na Tarefa 1.
2. Briefing da `deserto_3`: a cela aparece mesmo com a fase lida fora da árvore. Teste na Tarefa 3.
3. Mapa pequeno da pausa: os ícones não ficam maiores que a carta, nem somem. A escala é limitada. Teste na Tarefa 2.
4. O treino, com mapa de grama e sem tempo, continua desenhando sem erro. Teste na Tarefa 2.
5. Desenhar 16.000 células a cada quadro não pode travar o F2. O terreno é agrupado por categoria uma vez, e o desenho usa retângulos já mesclados por linha. Teste na Tarefa 1.

---

### Tarefa 1: MapData
**Arquivos:** criar `src/mission/map_data.gd` e `tests/integration/test_carta.gd`.

**Interfaces (produz):**
- `class_name MapData extends RefCounted`.
- `var world: Rect2`.
- `var terrain: Dictionary`: categoria (StringName) → `Array[Rect2i]`, com faixas horizontais de células vizinhas iguais mescladas.
- `var markers: Array[Dictionary]`: `{kind: StringName, pos: Vector2, dir: Vector2, size: Vector2}`.
- `static func from_level(lvl: MissionController, live: bool) -> MapData`.
  - Com `live = true` inclui o jogador e as cápsulas, e omite a inserção e as defesas.
  - Com `live = false` (briefing) inclui a inserção, as torres e as posições, e omite o jogador.
  - Usa `find_children`, que funciona fora da árvore.
- `func refresh_markers(lvl: MissionController, live: bool) -> void` refaz só os marcadores.

- [ ] Testes que falham:
  - `test_map_data_desert_2_has_folder_water_grass`: marcador `&"pasta"` e categorias `&"agua"` e `&"grama"` não vazias.
  - `test_map_data_desert_3_has_cell_and_ruins`.
  - `test_map_data_live_drops_taken_folder_and_open_cell`: depois de pegar a pasta e abrir a cela, `refresh_markers` não tem mais `&"pasta"` nem `&"cela"`.
  - `test_map_data_rows_are_merged`: na `deserto_1`, o total de retângulos de terreno é menor que 3000.
  - `test_map_data_briefing_has_intel_not_player`.
- [ ] Rodar e ver falhar. Implementar. Rodar a suíte. Commit `feat: dados do mapa da missão`.

### Tarefa 2: Carta (desenho) no F2 e na pausa
**Arquivos:** criar `src/mission/carta.gd`. Modificar `src/mission/mission_map.gd`, `src/mission/map_overlay.gd` e `src/mission/pause_menu.gd`. Teste em `tests/integration/test_carta.gd`.

**Interfaces (produz):**
- `class_name Carta`.
- `static func draw(ci: CanvasItem, area: Rect2, data: MapData) -> Rect2` desenha papel, moldura, grade com rótulos, terreno, marcadores e rosa dos ventos. Devolve o retângulo do mapa usado.
- `static func draw_legend(ci: CanvasItem, area: Rect2, kinds: Array) -> void` desenha cada ícone seguido do nome.
- `static func icon(ci: CanvasItem, kind: StringName, at: Vector2, s: float, dir: Vector2 = Vector2.RIGHT) -> void`.
- `static func kinds_in(data: MapData) -> Array` devolve os tipos presentes, na ordem da legenda.
- `const NAMES := {&"alvo": "Alvo", &"pasta": "Documentos", &"cela": "Prisioneiros", &"resgate": "Resgate", &"insercao": "Salto", &"jogador": "Você", &"capsula": "Cápsula", &"torre": "Torre", &"posicao": "Ninho/bunker"}`.
- Escala dos ícones: `clampf(k * 16.0 * 1.4, 5.0, 9.0)`, em que `k` é px de mapa por px de mundo.
- `MissionMap`:
  - Guarda um `MapData`, criado no primeiro desenho.
  - Em cada `_draw_map` chama `refresh_markers` e `Carta.draw`.
  - Desenha a legenda numa faixa de 18 px no rodapé.
- `MissionMap.LEGENDA` sai. Os labels de legenda do `map_overlay` e da `pause_menu` são removidos.

- [ ] Testes que falham:
  - `test_carta_draws_every_level`: para treino e `deserto_1` a `deserto_4`, abrir o F2 e rodar 2 frames, sem erro. Também confere que `Carta.kinds_in` contém `&"resgate"` e `&"jogador"`.
  - `test_icon_scale_clamped`: na pausa e no F2, o tamanho do ícone fica entre 5 e 9.
  - `test_legend_lists_folder_on_desert_2`.
- [ ] Implementar. Rodar a suíte, incluindo `test_map_overlay.gd` (ajustar o que dependia de `LEGENDA`). Commit `feat: mapa da missão como carta militar`.

### Tarefa 3: Briefing com a carta
**Arquivos:** modificar `src/ui/briefing.gd`. Teste em `tests/integration/test_ui_flow.gd` ou em `test_carta.gd`.

**Interfaces:** o briefing guarda `_data := MapData.from_level(lvl, false)` em `_read_level` e, em `_draw_map`, faz `Carta.draw` e depois `Carta.draw_legend`. A rota do avião é desenhada por cima: linha tracejada verde-escura com um aviãozinho (`Carta.icon(ci, &"aviao", ...)`) no meio, apontando na direção da rota.

- [ ] Testes que falham:
  - `test_briefing_desert_3_marks_cell`: o `_data` do briefing tem `&"cela"`.
  - `test_briefing_desert_2_marks_folder`.
- [ ] Implementar. Remover os campos que ficaram sem uso (`_cells`, `_objectives`, `_intel`). Rodar a suíte. Commit `feat: briefing com a carta militar`.

### Tarefa 4: Capturas, documentação e build
- [ ] Gerar capturas do F2 das quatro missões e do briefing da `deserto_3` em `Temporarios/mapa_depois_*.png` (`Temporarios/foto_mapa.gd`, `Temporarios/foto_ui2.gd`). Conferir e ajustar cores e tamanhos.
- [ ] No `CLAUDE.md`, registrar que `MapData` e `Carta` são o único desenho de mapa.
- [ ] Rodar `dev/exportar.ps1`. Commit `docs: mapa carta militar`.
