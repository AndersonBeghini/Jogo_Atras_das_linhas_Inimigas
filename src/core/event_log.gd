class_name EventLog
extends RefCounted
## Registro de eventos de combate no log do Godot (%APPDATA%\Godot\app_userdata\<jogo>\logs\godot.log).
## Serve para explicar mortes "do nada" relatadas em testes.


static func write(msg: String) -> void:
	print("[evento %.1fs] %s" % [Time.get_ticks_msec() / 1000.0, msg])
