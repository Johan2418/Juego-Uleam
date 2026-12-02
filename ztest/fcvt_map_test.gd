extends Node
## Mapa general de la FCVT (modo Historia): coliseo -> puerta del fondo -> mapa; colisiones de edificios,
## puertas (próximamente), nombres de zona y vuelta al coliseo por la Calle Universidad.
## Uso: xvfb-run godot --path . res://ztest/fcvt_map_test.tscn -- [shots]
const MapScript := preload("res://scripts/story/fcvt_map.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const OUT := "res://ztest/frames_fcvt/"
var shots := false
var _res: Array = []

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

func _wait_scene(path: String, limit: float = 20.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path:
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

func _run() -> void:
	GameState.mode = "story_open"
	GameState.story_set("tutorial_done", true)
	GameState.story_set("sudo_beaten", true)
	Dialogue.auto_choice = 0
	get_tree().change_scene_to_file("res://scenes/story/coliseum.tscn")
	var col: Node = await _wait_scene("res://scenes/story/coliseum.tscn")
	await get_tree().create_timer(2.5).timeout
	_check("coliseo: puerta de la historia abierta", bool(col.call("door_open")))
	col.call("_continue_story")
	var map: Node = await _wait_scene("res://scenes/story/fcvt_map.tscn", 10.0)
	_check("puerta del coliseo -> mapa de la facultad", map != null)
	if map == null:
		_end()
		return
	await get_tree().create_timer(1.0).timeout
	var players: Array = map.get("players")
	var p: Node2D = players[0]
	_check("mapa: jugador aparece arriba en la calle", p.global_position.y < 6 * 32 and absf(p.global_position.x - 35.5 * 32) < 40)
	var ground: TileMapLayer = map.get("ground")
	_check("mapa: suelo pintado 90x64", ground.get_used_cells().size() == 90 * 64)
	var doors: Array = map.get("doors")
	_check("mapa: 7 puertas (CdM, Agro, CESECCA, FACCI x2, biblioteca, invernadero)", doors.size() == 7)
	await _shot("01_llegada")
	# caminar hacia abajo por la calle
	await _hold("move_down", 1.2)
	_check("mapa: el jugador camina", p.global_position.y > 6 * 32)
	# colisión: frente a FACCI empujando hacia arriba no se mete al edificio
	var facci_bottom := 45 * 32.0
	_teleport(p, Vector2(58 * 32, facci_bottom + 40))
	await get_tree().create_timer(0.3).timeout
	await _hold("move_up", 1.2)
	_check("colisión: no atraviesa FACCI (y=%d)" % int(p.global_position.y), p.global_position.y > facci_bottom)
	# puerta del laboratorio de cómputo
	var lab: Dictionary = {}
	for d in doors:
		if d["to"] == "lab_comp":
			lab = d
	_teleport(p, lab["pos"] + Vector2(0, 16))
	await get_tree().create_timer(0.4).timeout
	var near: Dictionary = map.call("near_door")
	_check("puerta: cerca del Lab. de cómputo", not near.is_empty() and near["to"] == "lab_comp")
	await _shot("02_puerta_facci")
	# el lab ya tiene sala propia: el aviso se prueba en las aulas de Agro (todavía sin sala)
	for d in doors:
		if d["to"] == "aula_agro":
			_teleport(p, d["pos"] + Vector2(0, 16))
	await get_tree().create_timer(0.4).timeout
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = "interact"
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().create_timer(0.3).timeout
	var banner: Node = map.get("_banner")
	_check("puerta: aviso de próximamente", float(banner.get("_left")) > 0.0 and str(banner.get("_sub")).begins_with("Próximamente"))
	await _shot("03_proximamente")
	await get_tree().create_timer(2.8).timeout
	# zonas: el bosque
	_teleport(p, Vector2(53 * 32, 18 * 32))
	await get_tree().create_timer(0.6).timeout
	_check("zona: El Bosque (%s)" % map.get("zone"), str(map.get("zone")) == "El Bosque")
	await _shot("04_bosque")
	_teleport(p, Vector2(16 * 32, 17 * 32))
	await get_tree().create_timer(0.6).timeout
	_check("zona: Plaza de las astas", str(map.get("zone")) == "Plaza de las astas")
	await _shot("05_ciencias_mar")
	_teleport(p, Vector2(21 * 32, 35 * 32))
	await get_tree().create_timer(0.6).timeout
	await _shot("06_agropecuaria")
	_teleport(p, Vector2(24 * 32, 47 * 32))
	await get_tree().create_timer(0.6).timeout
	await _shot("07_cesecca")
	# no se puede cruzar la cerca del sur
	_teleport(p, Vector2(50 * 32, 54 * 32))
	await get_tree().create_timer(0.3).timeout
	await _hold("move_down", 1.5)
	_check("cerca del sur bloquea (y=%d)" % int(p.global_position.y), p.global_position.y < 56 * 32)
	await _shot("08_cerca_estadio")
	# volver al coliseo por arriba
	_teleport(p, Vector2(35.5 * 32, 3 * 32))
	await get_tree().create_timer(0.2).timeout
	await _hold("move_up", 1.0)
	col = await _wait_scene("res://scenes/story/coliseum.tscn", 8.0)
	_check("salida por la calle -> coliseo", col != null)
	if col:
		await get_tree().create_timer(0.8).timeout
		var cp: Node2D = (col.get("players") as Array)[0]
		_check("coliseo: aparece junto a la puerta del fondo", cp.global_position.y < -100)
		await _shot("09_vuelta_coliseo")
	_end()

func _end() -> void:
	print("RESUMEN: %d pruebas, %d fallos" % [_res.size(), _res.count(false)])
	get_tree().quit()
