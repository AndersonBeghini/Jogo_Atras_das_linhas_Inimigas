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
const AGUA := Vector2i(5, 1)
const RUINA := Vector2i(6, 1)
# Ártico
const NEVE := Vector2i(0, 2)
const NEVE2 := Vector2i(1, 2)
## Estrada de neve batida: não marca pegadas.
const NEVE_PISADA := Vector2i(2, 2)
## Lago congelado: andável, não marca pegadas.
const GELO := Vector2i(3, 2)
const ROCHA_NEVE := Vector2i(4, 2)

const COLS := 8
const ROWS := 3

## Bloqueiam movimento e tiros (a água também: não se atravessa nadando).
const SOLIDOS := [ROCHA, CONCRETO, SACOS, RUINA, AGUA, ROCHA_NEVE]
## Também bloqueiam a visão dos inimigos.
const OPACOS := [ROCHA, CONCRETO, RUINA, ROCHA_NEVE]
## Tiles onde o soldado e os prisioneiros deixam pegadas.
const MARCAM_PEGADAS := [NEVE, NEVE2]

# ------------------------------------------------------------ relevo 3/4
## Materiais com altura (camada "Relevo"); a linha no atlas do relevo é o índice aqui.
const RELEVO := [ROCHA, CONCRETO, SACOS, RUINA, ROCHA_NEVE]
## Altura do desenho acima do tile, em px. Só visual: a física fica no tile do chão.
const ALTURA := {ROCHA: 10, CONCRETO: 28, SACOS: 10, RUINA: 18, ROCHA_NEVE: 12}
## Tile do atlas do relevo: 24×48, sendo 16 da célula + 8 de sombra à direita.
const RELEVO_TILE := Vector2i(24, 48)


static func marks_footprints(atlas: Vector2i) -> bool:
	return atlas in MARCAM_PEGADAS


## Bits dos vizinhos do mesmo material: 1 norte, 2 sul, 4 oeste, 8 leste.
static func relief_mask(n: bool, s: bool, w: bool, e: bool) -> int:
	return int(n) | int(s) << 1 | int(w) << 2 | int(e) << 3


static func relief_atlas(material: Vector2i, mask: int) -> Vector2i:
	return Vector2i(mask, RELEVO.find(material))
