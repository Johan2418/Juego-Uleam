extends Node
## Full run of the TECNOLOGÍA mode, for the open-house video:
## title -> TECNOLOGÍA -> player select -> coliseum (skip the tutorial, "No" to the duel) -> door -> expo hub ->
## for each of the 5 stands: walk up, challenge, a few seconds of real fight, F2 to the overdrive (a few seconds
## of it), the win -> finale -> facts card -> back to the hub with the stand lit -> after all 5: Esc,
## "¿Terminar visita?" Sí -> title -> TECNOLOGÍA again -> the hub shows 0/5 lit (per-visitor reset).
## Record with sound (Movie Maker records the picture and the game audio):
##   godot --path . --write-movie <out.avi> --fixed-fps 30 res://ztest/tech_video.tscn
##   ffmpeg -i out.avi -c:v libx264 -pix_fmt yuv420p -crf 22 -c:a aac -b:a 160k out.mp4
## Without recording it also works as a bot (prints PASS / FAIL). Uses save_guard: progress.cfg is untouched.
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TitleScript := preload("res://scripts/ui/title_screen.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const TITLE := "res://scenes/title.tscn"
const SELECT := "res://scenes/player_select.tscn"
const COLISEUM := "res://scenes/story/coliseum.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const ARENA := "res://scenes/combat/boss_test.tscn"
var _res: Array = []
var _guard: Dictionary = {}
var _before := PackedByteArray()


func _ready() -> void:
	_guard = SaveGuard.take()
	_before = _save_bytes()
	GameState.setup_coop(false)
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


func _check(n: String, ok: bool) -> void:
	_res.append(ok)
	print(("PASS " if ok else "FAIL ") + n)


func _save_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(GameState.PROGRESS_PATH):
		return "<none>".to_utf8_buffer()
	return FileAccess.get_file_as_bytes(GameState.PROGRESS_PATH)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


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
	await _wait(0.35)


func _wait_scene(path: String, limit: float = 30.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path and cs.is_node_ready():
			return cs
		await _wait(0.2)
		t += 0.2
	return null


## Walks `p` to `to` at walking speed (frame by frame, so the camera follows).
func _walk_to(p: Node2D, to: Vector2, speed: float = 170.0) -> void:
	while is_instance_valid(p) and p.global_position.distance_to(to) > 4.0:
		await get_tree().physics_frame
		p.global_position = p.global_position.move_toward(to, speed / 60.0)


func _title_to_coliseum() -> Node:
	GameState.mode = "lost_stars"
	get_tree().change_scene_to_file(TITLE)
	await _wait(2.0)
	await _key(KEY_ENTER)
	await _wait(0.6)
	while str(TitleScript.MODES[int(get_tree().current_scene.get("_mode_sel"))][0]) != "tecnologia":
		await _key(KEY_DOWN)
	await _wait(1.0)
	await _key(KEY_ENTER)
	await _wait(0.8)
	await _key(KEY_ENTER)   # 1 JUGADOR
	var sel := await _wait_scene(SELECT, 8.0)
	await _wait(1.5)
	if sel:
		(sel.get("_pl") as Array)[0]["step"] = "ready"
		sel.call("_check_all_ready")
	return await _wait_scene(COLISEUM, 15.0)


## Coliseum: skip the tutorial, "No" to the duel, then walk out through the back door to the hub.
func _coliseum_to_hub(col: Node) -> Node:
	Dialogue.auto_choice = 1   # "Saltar tutorial", then "No"
	var t := 0.0
	while not bool(col.call("door_open")) and t < 30.0:
		await _wait(0.2)
		t += 0.2
	await _wait(2.5)
	Dialogue.auto_choice = -1
	var p: Node2D = (col.get("players") as Array)[0]
	var door: Vector2 = col.get("DOOR_POS")
	await _walk_to(p, door + Vector2(0, 90))
	await _wait(0.4)
	col.call("_continue_story")
	return await _wait_scene(HUB, 10.0)


## One stand: walk up, challenge, fight a bit, F2 to the overdrive, fight a bit, win, card, back to the hub.
func _boss(hub: Node, i: int) -> Node:
	var kind: String = TechData.ORDER[i]
	var stand: Node2D = (hub.get("stands") as Array)[i]
	var p: Node2D = (hub.get("players") as Array)[0]
	await _walk_to(p, Vector2(stand.position.x, stand.position.y + 70.0))
	await _wait(0.6)
	await _key(KEY_E)
	var a := await _wait_scene(ARENA, 10.0)
	_check("%s: stand -> arena" % kind, a != null and ArenaScript.boss_kind == kind)
	if a == null:
		return null
	Dialogue.auto_choice = 0
	var t := 0.0
	while not bool(a.get("_fighting")) and t < 30.0:
		await _wait(0.2)
		t += 0.2
	var boss: Node2D = a.get("boss")
	var pl: Node2D = (a.get("players") as Array)[0]
	pl.set("invulnerable", true)
	# a few seconds of real fight: the boss attacks, the player strafes and lands hits
	await _fight(boss, pl, 6.0)
	boss.call("debug_next_phase")   # F2
	t = 0.0
	while str(boss.get("state")) == "overdrive" and t < 20.0:
		await _wait(0.2)
		t += 0.2
	_check("%s: overdrive played" % kind, bool(boss.get("overdrive_done")))
	await _fight(boss, pl, 5.0)
	# the win
	t = 0.0
	while str(boss.get("state")) not in ["final", "dead"] and t < 10.0:
		if str(boss.get("state")) in ["idle", "attack"]:
			boss.set("hp", 1)
			boss.call("take_hit", 5, _hit_from(boss))
		await _wait(0.1)
		t += 0.1
	t = 0.0
	while a.get("_facts_card") == null and t < 20.0:
		await _wait(0.2)
		t += 0.2
	_check("%s: finale -> facts card" % kind, a.get("_facts_card") != null)
	await _wait(4.0)
	Dialogue.auto_choice = -1
	await _key(KEY_ENTER)
	hub = await _wait_scene(HUB, 10.0)
	await _wait(1.0)
	_check("%s: back in the hub with the stand lit" % kind, hub != null and bool((hub.get("stands") as Array)[i].get("beaten")))
	return hub


func _hit_from(boss: Node) -> Vector2:
	if boss.has_method("open_point"):
		return boss.call("open_point")
	return (boss as Node2D).global_position + Vector2(0, 80)


func _fight(boss: Node2D, pl: Node2D, secs: float) -> void:
	var t := 0.0
	var next := 0.4
	var home := pl.global_position
	while t < secs:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		pl.global_position = home + Vector2(sin(t * 1.4) * 140.0, cos(t * 0.9) * 30.0)
		if t >= next and str(boss.get("state")) in ["idle", "attack"]:
			next = t + 0.7
			boss.call("take_hit", 1, _hit_from(boss))


func _run() -> void:
	# visitor A
	var col := await _title_to_coliseum()
	_check("title -> TECNOLOGÍA -> coliseum", col != null)
	if col == null:
		return _finish()
	var hub := await _coliseum_to_hub(col)
	_check("coliseum: skip + No -> hub", hub != null)
	if hub == null:
		return _finish()
	await _wait(2.5)
	for i in TechData.ORDER.size():
		hub = await _boss(hub, i)
		if hub == null:
			return _finish()
	var lit := 0
	for st in hub.get("stands"):
		lit += 1 if bool(st.get("beaten")) else 0
	_check("hub: 5/5 stands lit", lit == 5)
	await _wait(2.0)
	# end of visit
	Dialogue.auto_choice = 0   # "Sí"
	await _key(KEY_ESCAPE)
	var title := await _wait_scene(TITLE, 10.0)
	Dialogue.auto_choice = -1
	_check("Esc -> ¿Terminar visita? Sí -> title", title != null)
	# visitor B: a clean expo
	col = await _title_to_coliseum()
	hub = await _coliseum_to_hub(col) if col else null
	lit = 0
	if hub:
		await _wait(2.0)
		for st in hub.get("stands"):
			lit += 1 if bool(st.get("beaten")) else 0
	_check("next visitor: the hub shows 0/5 lit", hub != null and lit == 0)
	await _wait(2.0)
	_finish()


func _finish() -> void:
	_check("progress.cfg byte-identical", _save_bytes() == _before)
	var fails := _res.count(false)
	print("RESULTADO tech_video: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
