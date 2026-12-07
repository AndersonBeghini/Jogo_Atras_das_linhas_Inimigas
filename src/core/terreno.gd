class_name Terreno
## Coordenadas no atlas do tileset de terreno (assets/tiles/terreno.png), 16 px por tile.

const AREIA := Vector2i(0, 0)
const AREIA2 := Vector2i(1, 0)
const AREIA_ESCURA := Vector2i(2, 0)
const DUNA := Vector2i(3, 0)
const ESTRADA := Vector2i(4, 0)
const TRINCHEIRA := Vector2i(5, 0)
const ROCHA := Vector2i(6, 0)
const CONCRETO := Vector2i(7, 0)
const GRAMA := Vector2i(0, 1)
const GRAMA2 := Vector2i(1, 1)
const TERRA := Vector2i(2, 1)
const SACOS := Vector2i(3, 1)
const PISO := Vector2i(4, 1)

const COLS := 8
const ROWS := 2

## Bloqueiam movimento e tiros.
const SOLIDOS := [ROCHA, CONCRETO, SACOS]
## Também bloqueiam a visão dos inimigos.
const OPACOS := [ROCHA, CONCRETO]
