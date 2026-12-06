extends Node
## Mapas específicos de la FCVT: desde el mapa general se entra a cada sala por su puerta (interact),
## se revisa la sala (piso, muebles, colisión) y se sale caminando por la puerta de abajo (vuelve a esa puerta).
## Uso: xvfb-run godot --path . res://ztest/fcvt_interior_test.tscn -- [shots]
const Dialogue := preload("res://scripts/story/dialogue.gd")
const MapScript := preload("res://scripts/story/fcvt_map.gd")
const SaveGuard := preload("res://ztest/save_guard.gd")
const OUT := "res://ztest/frames_fcvt/"
var shots := false
var _res: Array = []
var _guard := {}

func _ready() -> void:
	shots = Array(OS.get_cmdline_user_args()).has("shots")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	GameState.setup_coop(false)
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()

func _check(n: String, ok: bool) -> void:
	_res.append(ok)
	print(("PASS " if ok else "FAIL ") + n)

func _wait_scene(path: String, limit: float = 15.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path and cs.is_node_ready():
			return cs
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null

func _shot(name: String) -> void:
	if not shots:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(OUT + name + ".png")

func _teleport(p: Node2D, at: Vector2) -> void:
	p.global_position = at
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()

func _hold(action: String, secs: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(secs).timeout
	Input.action_release(action)

func _interact() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = "interact"
	up.pressed = false
	Input.parse_input_event(up)

func _run() -> void:
	_guard = SaveGuard.take()
	GameState.mode = "story_open"
	# que los jefes de sala (cómputo, biología marina, invernadero) no interrumpan el recorrido
	for k in ["leak_beaten", "phishing_beaten", "rootkit_beaten"]:
		GameState.story_set(k, true)
	Dialogue.auto_choice = 0
	get_tree().change_scene_to_file("res://scenes/story/fcvt_map.tscn")
	var map: Node = await _wait_scene("res://scenes/story/fcvt_map.tscn")
	await get_tree().create_timer(1.0).timeout
	for room in ["lab_comp", "auditorio", "invernadero", "lab_bio"]:
		var door: Dictionary = {}
		for d in map.get("doors"):
			if d["to"] == room:
				door = d
		var p: Node2D = (map.get("players") as Array)[0]
		_teleport(p, door["pos"] + Vector2(0, 14))
		await get_tree().create_timer(0.5).timeout
		await _interact()
		var inside: Node = await _wait_scene("res://scenes/story/fcvt_interior.tscn", 6.0)
		_check("%s: entrar por la puerta" % room, inside != null and str(inside.get("room_id")) == room)
		if inside == null:
			break
		await get_tree().create_timer(1.2).timeout
		var ground: TileMapLayer = inside.get("ground")
		var sz: Vector2i = inside.get("size")
		_check("%s: piso pintado" % room, ground.get_used_cells().size() == sz.x * (sz.y - 3))
		_check("%s: muebles" % room, (inside.get("objects") as Node2D).get_child_count() > 6)
		await _shot("sala_%s" % room)
		var ip: Node2D = (inside.get("players") as Array)[0]
		# colisión: caminar hacia arriba desde la entrada no atraviesa la pared del fondo
		await _hold("move_up", 3.5)
		_check("%s: no atraviesa la pared del fondo (y=%d)" % [room, int(ip.global_position.y)], ip.global_position.y > 3 * 32 - 4)
		# salir por abajo
		_teleport(ip, Vector2(sz.x * 16.0, (sz.y - 2.0) * 32.0))
		await get_tree().create_timer(0.3).timeout
		await _hold("move_down", 1.0)
		map = await _wait_scene("res://scenes/story/fcvt_map.tscn", 6.0)
		_check("%s: salir -> mapa" % room, map != null)
		if map == null:
			break
		await get_tree().create_timer(0.8).timeout
		var mp: Node2D = (map.get("players") as Array)[0]
		_check("%s: aparece en su puerta" % room, mp.global_position.distance_to(door["pos"]) < 60.0)
	print("RESUMEN: %d pruebas, %d fallos" % [_res.size(), _res.count(false)])
	SaveGuard.give_back(_guard)
	get_tree().quit()
