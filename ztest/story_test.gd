extends Node
## Modo HISTORIA: portada -> modo; coliseo con Sudo (tutorial guiado / saltar) -> pelea (Sudo no muere)
## -> vuelve al coliseo con la historia abierta; derrota -> menú de Sudo.
## Uso: [xvfb-run] godot --path . res://ztest/story_test.tscn -- [frames]
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
var capture := false
var _frame := 0
var _cap := 0
var _res: Array = []

const SaveGuard := preload("res://ztest/save_guard.gd")
var _guard := {}


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	capture = args.has("frames")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_story/"))
	GameState.setup_coop(false)
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()

func _process(_d: float) -> void:
	_frame += 1
	if capture and _frame % 2 == 0:
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(960, 540)
			img.save_jpg("res://ztest/frames_story/f_%05d.jpg" % _cap, 0.85)
			_cap += 1

func _check(n: String, ok: bool) -> void:
	_res.append(ok)
	print(("PASS " if ok else "FAIL ") + n)

func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)
	await get_tree().create_timer(0.35).timeout

func _wait_scene(path: String, limit: float = 30.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path:
			return cs
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null

func _dialogue_open() -> bool:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() == Dialogue:
			return true
	return false

func _run() -> void:
	_guard = SaveGuard.take()  # no depende de la partida real; se devuelve intacta al final
	# --- portada: elegir HISTORIA ABIERTA y 1 jugador (el menú arranca en el último modo usado)
	GameState.mode = "story"
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(1.5).timeout
	await _key(KEY_ENTER)
	_check("portada: menú de modos", str(get_tree().current_scene.get("_phase")) == "mode")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	_check("portada: modo historia abierta", GameState.mode == "story_open")
	await _key(KEY_ENTER)
	var sel := await _wait_scene("res://scenes/player_select.tscn", 5.0)
	_check("portada -> selección", sel != null)
	await get_tree().create_timer(0.8).timeout

	# --- HISTORIA (nueva): tutorial guiado completo
	GameState.mode = "story"
	GameState.story.erase("story")
	Dialogue.auto_choice = 0
	get_tree().change_scene_to_file("res://scenes/story/coliseum.tscn")
	var col: Node = await _wait_scene("res://scenes/story/coliseum.tscn")
	await get_tree().create_timer(1.0).timeout
	_check("coliseo: Sudo presente", is_instance_valid(col.get("sudo")))
	_check("coliseo: Sudo habla al entrar", _dialogue_open())
	_check("coliseo: puerta cerrada antes de vencer a Sudo", not bool(col.call("door_open")))
	await get_tree().create_timer(3.0).timeout
	_check("tutorial: empezó", bool(col.get("_tutorial")) and int(col.get("_lesson")) == 0)
	var guard := 0
	while int(col.get("_lesson")) < 9 and guard < 60:
		guard += 1
		if not _dialogue_open():
			col.call("_advance", 5.0)
		await get_tree().create_timer(0.6).timeout
	_check("tutorial: 9 lecciones", int(col.get("_lesson")) >= 9)
	var arena: Node = await _wait_scene("res://scenes/combat/boss_test.tscn", 25.0)
	_check("tutorial -> pelea contra Sudo", arena != null and ArenaScript.story and ArenaScript.boss_kind == "sudo")
	_check("historia: tutorial marcado", bool(GameState.story_get("tutorial_done", false)))
	while arena and not bool(arena.get("_fighting")):
		await get_tree().create_timer(0.3).timeout
	var boss: Node = arena.get("boss")
	_check("arena: Sudo en modo prueba (spare)", bool(boss.get("spare")))
	await get_tree().create_timer(1.5).timeout
	# victoria: final de prueba (no desaparece)
	boss.call("pause_ai")
	boss.set("state", "final")
	await boss.call("_spare_finisher")
	_check("Sudo sigue visible al vencerlo", float(boss.get("rig").modulate.a) > 0.9)
	boss.call("_die")
	await get_tree().create_timer(1.0).timeout
	_check("Sudo sigue visible tras morir (spare)", is_instance_valid(boss) and float(boss.get("rig").modulate.a) > 0.9)
	_check("victoria: Sudo habla en la arena", _dialogue_open())
	_check("historia: Sudo vencido guardado", bool(GameState.story_get("sudo_beaten", false)))
	col = await _wait_scene("res://scenes/story/coliseum.tscn", 30.0)
	_check("victoria -> vuelve al coliseo", col != null)
	await get_tree().create_timer(1.0).timeout
	_check("coliseo: la historia sigue (puerta abierta)", col != null and bool(col.call("door_open")))
	await get_tree().create_timer(3.0).timeout
	# hablar con Sudo: menú (repetir tutorial / pelear)
	Dialogue.auto_choice = 0
	col.call("_talk")
	await get_tree().create_timer(2.5).timeout
	_check("hablar -> repetir tutorial", bool(col.get("_tutorial")) and int(col.get("_lesson")) <= 1)
	Dialogue.auto_choice = 1
	col.call("_talk")   # a mitad: saltar lo que queda -> prueba
	arena = await _wait_scene("res://scenes/combat/boss_test.tscn", 25.0)
	_check("saltar a mitad -> pelea", arena != null)
	while arena and not bool(arena.get("_fighting")):
		await get_tree().create_timer(0.3).timeout
	# derrota -> volver al coliseo -> menú de Sudo
	for p in arena.get("players"):
		p.set("hp", 1)
		p.set("_iframes_left", 0.0)
		p.set("invulnerable", false)
		p.call("take_hit", 5, (p as Node2D).global_position + Vector2(20, 0), true)
	await get_tree().create_timer(5.0).timeout
	_check("derrota en historia", bool(arena.get("_over")))
	Dialogue.auto_choice = 2
	var ev := InputEventAction.new()
	ev.action = "back"
	ev.pressed = true
	Input.parse_input_event(ev)
	col = await _wait_scene("res://scenes/story/coliseum.tscn", 10.0)
	_check("derrota -> Esc vuelve al coliseo", col != null)
	await get_tree().create_timer(1.5).timeout
	_check("coliseo tras derrota: Sudo ofrece opciones", _dialogue_open() or not bool(col.get("_tutorial")))
	await get_tree().create_timer(2.0).timeout

	# --- HISTORIA ABIERTA nueva: saltar tutorial -> pelea; puerta abierta desde el principio
	GameState.mode = "story_open"
	GameState.story.erase("story_open")
	Dialogue.auto_choice = 1
	get_tree().change_scene_to_file("res://scenes/story/coliseum.tscn")
	col = await _wait_scene("res://scenes/story/coliseum.tscn")
	await get_tree().create_timer(0.5).timeout
	_check("abierta: puerta abierta desde el principio", bool(col.call("door_open")))
	_check("abierta: técnicas desbloqueadas", GameState.tech_unlocked("autocompletar"))
	arena = await _wait_scene("res://scenes/combat/boss_test.tscn", 25.0)
	_check("abierta: saltar tutorial -> pelea", arena != null and ArenaScript.story)
	await get_tree().create_timer(2.0).timeout

	# --- ESTRELLAS PERDIDAS: el salón no usa el modo historia
	GameState.mode = "lost_stars"
	Dialogue.auto_choice = -1
	get_tree().change_scene_to_file("res://scenes/combat/boss_hall.tscn")
	var hall := await _wait_scene("res://scenes/combat/boss_hall.tscn", 10.0)
	_check("estrellas perdidas: salón", hall != null)
	print("RESUMEN: %d pruebas, %d fallos" % [_res.size(), _res.count(false)])
	SaveGuard.give_back(_guard)
	get_tree().quit()
