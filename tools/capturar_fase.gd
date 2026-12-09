extends SceneTree
## Captura de tela de uma fase, para conferir a arte sem jogar.
## Roda COM janela (o modo --headless não desenha nada):
##   ferramentas/godot/Godot_v4.7.2-stable_win64_console.exe --path . -s tools/capturar_fase.gd -- \
##       res://levels/deserto_1.tscn <x> <y> <saida.png>
## A imagem vai para Temporarios/<saida.png>.

var _lvl: MissionController
var _frames := 0
var _out := ""
var _pos := Vector2.ZERO


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 4:
		push_error("uso: -- <fase.tscn> <x> <y> <saida.png>")
		quit(1)
		return
	_out = a[3]
	_pos = Vector2(float(a[1]), float(a[2]))
	_lvl = load(a[0]).instantiate()
	_lvl.skip_parachute = true
	root.add_child.call_deferred(_lvl)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		paused = false
		if _lvl.pause_menu:
			_lvl.pause_menu.resume()
		_lvl.player.global_position = _pos
	if _frames == 5:
		var cam := root.get_camera_2d()
		if cam:
			cam.global_position = _pos
			cam.reset_smoothing()
	if _frames == 25:
		var im := root.get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Temporarios"))
		im.save_png(ProjectSettings.globalize_path("res://Temporarios/" + _out))
		print("captura: Temporarios/" + _out)
		quit()
	return false
