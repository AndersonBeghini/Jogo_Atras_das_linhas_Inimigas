extends Node
## Troca de telas com fade preto e música de menu.

const SCREENS := {
	&"title": "res://src/ui/title.tscn",
	&"careers": "res://src/ui/careers.tscn",
	&"mission_select": "res://src/ui/mission_select.tscn",
	&"briefing": "res://src/ui/briefing.tscn",
	&"result": "res://src/ui/result.tscn",
	&"options": "res://src/ui/options.tscn",
	&"credits": "res://src/ui/credits.tscn",
}
const FADE_S := 0.3

var current: StringName = &"title"
var previous: StringName = &"title"
var _fade: ColorRect
var _music: AudioStreamPlayer
var _busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://assets/music/menu.wav")
	_music.bus = &"Music"
	_music.volume_db = -8.0
	add_child(_music)
	if not Engine.is_editor_hint():
		_music.play()


func go(screen: StringName) -> void:
	if _busy:
		return
	_busy = true
	var path: String
	if screen == &"mission":
		path = get_node(^"/root/Game").mission.scene_path
	else:
		path = SCREENS[screen]
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE_S)
	await tw.finished
	get_tree().paused = false
	previous = current
	current = screen
	get_tree().change_scene_to_file(path)
	if screen == &"mission":
		_music.stop()
	elif not _music.playing:
		_music.play()
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, FADE_S)
	await tw2.finished
	_busy = false


func back() -> void:
	go(previous if previous != &"mission" and previous != current else &"title")
