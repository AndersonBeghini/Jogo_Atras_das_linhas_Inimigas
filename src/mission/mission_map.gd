class_name MissionMap
extends Control
## Mapa da área como carta militar (Carta), com legenda de ícones no rodapé.
## Usado pelo menu de pausa e pelo mapa em tela cheia (F2).

## Altura da faixa da legenda.
const LEGEND_H := 30.0

var controller: MissionController
## Lido da fase no primeiro desenho; depois só os marcadores mudam (ou tudo, se o terreno mudou).
var data: MapData


func _init() -> void:
	draw.connect(_draw_map)


func _draw_map() -> void:
	if controller == null or controller.terrain() == null:
		return
	if data == null or data.terrain_rev != controller.terrain_rev:
		data = MapData.from_level(controller, true)
	else:
		data.refresh_markers(controller, true)
	Carta.draw(self, Rect2(Vector2.ZERO, size - Vector2(0, LEGEND_H)), data)
	Carta.draw_legend(self, Rect2(Vector2(0, size.y - LEGEND_H + 4.0), Vector2(size.x, LEGEND_H - 4.0)), Carta.kinds_in(data))
