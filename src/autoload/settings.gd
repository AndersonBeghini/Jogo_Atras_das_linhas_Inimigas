extends Node
## Opções do jogador: esquema de controle, volumes, tela cheia e teclas remapeadas.

enum Scheme { CLASSIC, MODERN }

const REBINDABLE: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right", &"fire", &"posture_cycle",
	&"use_item", &"item_next", &"item_prev", &"knife", &"pause", &"map",
]

var config_path := "user://opcoes.cfg"
var scheme: int = Scheme.CLASSIC
var music_volume: float = 0.8
var sfx_volume: float = 1.0
var fullscreen: bool = true
## action -> InputEventKey trocado pelo jogador (substitui a 1ª tecla da ação)
var _rebinds: Dictionary = {}


func _ready() -> void:
	load_settings()
	apply()


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("jogo", "esquema", scheme)
	cfg.set_value("audio", "musica", music_volume)
	cfg.set_value("audio", "efeitos", sfx_volume)
	cfg.set_value("video", "tela_cheia", fullscreen)
	for action in _rebinds:
		cfg.set_value("teclas", str(action), var_to_str(_rebinds[action]))
	cfg.save(config_path)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(config_path) != OK:
		return
	scheme = clampi(int(cfg.get_value("jogo", "esquema", Scheme.CLASSIC)), 0, Scheme.size() - 1)
	music_volume = clampf(float(cfg.get_value("audio", "musica", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "efeitos", 1.0)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("video", "tela_cheia", true))
	if cfg.has_section("teclas"):
		for key in cfg.get_section_keys("teclas"):
			var ev = str_to_var(str(cfg.get_value("teclas", key, "")))
			if ev is InputEventKey and StringName(key) in REBINDABLE:
				_apply_rebind(StringName(key), ev)


## Aplica volumes e modo de tela. Seguro de chamar em testes (sem janela real).
func apply() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func rebind(action: StringName, event: InputEventKey) -> void:
	_apply_rebind(action, event)
	save()


func key_label(action: StringName) -> String:
	if _rebinds.has(action):
		return OS.get_keycode_string(_rebinds[action].physical_keycode)
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return OS.get_keycode_string(ev.physical_keycode)
	return "—"


func _apply_rebind(action: StringName, event: InputEventKey) -> void:
	if not InputMap.has_action(action):
		return
	var novo := InputEventKey.new()
	novo.physical_keycode = event.physical_keycode
	novo.device = -1
	# substitui, na mesma posição, a troca anterior (ou a 1ª tecla padrão); o resto fica
	var events := InputMap.action_get_events(action)
	var antigo: InputEventKey = _rebinds.get(action)
	var idx := -1
	for i in events.size():
		var ev = events[i]
		if ev is InputEventKey and (antigo == null or ev.physical_keycode == antigo.physical_keycode):
			idx = i
			break
	if idx >= 0:
		events[idx] = novo
	else:
		events.append(novo)
	InputMap.action_erase_events(action)
	for ev in events:
		InputMap.action_add_event(action, ev)
	_rebinds[action] = novo


func _set_bus_volume(bus: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
