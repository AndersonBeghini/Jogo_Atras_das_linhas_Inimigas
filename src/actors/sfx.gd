class_name Sfx
## Toca efeitos sonoros posicionais no barramento SFX.

static var _cache: Dictionary = {}


static func play(node: Node, path: String, pos: Variant = null, volume_db: float = 0.0, pitch_jitter: float = 0.08) -> void:
	if node == null or not node.is_inside_tree():
		return
	if not _cache.has(path):
		_cache[path] = load(path)
	var p := AudioStreamPlayer2D.new()
	p.stream = _cache[path]
	p.bus = &"SFX"
	p.volume_db = volume_db
	p.max_distance = 700.0
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	var root := node.get_tree().current_scene if node.get_tree().current_scene else node.get_tree().root
	root.add_child(p)
	p.global_position = pos if pos != null else (node.global_position if node is Node2D else Vector2.ZERO)
	p.finished.connect(p.queue_free)
	p.play()


## Som de interface (sem posição).
static func ui(node: Node, path: String, volume_db: float = -4.0) -> void:
	if node == null or not node.is_inside_tree():
		return
	if not _cache.has(path):
		_cache[path] = load(path)
	var p := AudioStreamPlayer.new()
	p.stream = _cache[path]
	p.bus = &"SFX"
	p.volume_db = volume_db
	node.get_tree().root.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
