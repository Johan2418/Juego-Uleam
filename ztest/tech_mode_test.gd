extends Node
## Mode TECNOLOGÍA: title entry, per-visitor in-memory session, routing to the coliseum.
## TECNOLOGÍA must never write user://progress.cfg (checked by comparing the file bytes).
## Coliseum: same Sudo tutorial, optional duel (Sí/No), door to the expo hub; hub with 5 stands.
## Usage: godot --headless --path . res://ztest/tech_mode_test.tscn
##        godot --path . res://ztest/tech_mode_test.tscn -- frames   (windowed: saves 3 JPGs to Claude outputs/tecnologia_t3/)
const SaveGuard := preload("res://ztest/save_guard.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const ColiseumScript := preload("res://scripts/story/story_coliseum.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const COLISEUM := "res://scenes/story/coliseum.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const ARENA := "res://scenes/combat/boss_test.tscn"
const TITLE := "res://scenes/title.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t3/"
var capture := false
const TitleScript := preload("res://scripts/ui/title_screen.gd")
const SudoHelp := preload("res://scripts/combat/sudo_help.gd")
const APPEARANCE_PATH := "user://player_appearance.cfg"
var _res: Array = []
var _guard: Dictionary = {}
var _appearance_bytes := PackedByteArray()
var _appearance_existed := false


func _ready() -> void:
	capture = Array(OS.get_cmdline_user_args()).has("frames")
	_guard = SaveGuard.take()
	_appearance_existed = FileAccess.file_exists(APPEARANCE_PATH)
	if _appearance_existed:
		_appearance_bytes = FileAccess.get_file_as_bytes(APPEARANCE_PATH)
	GameState.setup_coop(false)
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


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


func _wait_scene(path: String, limit: float = 20.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path:
			return cs
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null


## Current bytes of the save ("<none>" marker when the file does not exist).
func _save_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(GameState.PROGRESS_PATH):
		return "<none>".to_utf8_buffer()
	return FileAccess.get_file_as_bytes(GameState.PROGRESS_PATH)


func _run() -> void:
	var before := _save_bytes()
	test_mode_listed()
	test_story_get_set_in_memory()
	await test_reset_between_visitors()
	await test_duel_optional()
	await test_duel_yes_returns()
	await test_duel_flee_returns()
	await test_hub_five_stands()
	await test_challenge_sets_arena()
	await test_hub_sudo_reoffers_duel()
	await test_end_visit_to_title()
	_check("progress.cfg byte-identical after TECNOLOGÍA", _save_bytes() == before)
	test_other_modes_untouched()
	_finish()


func test_mode_listed() -> void:
	var row: Array = []
	for m in TitleScript.MODES:
		if str(m[0]) == "tecnologia":
			row = m
	_check("mode_listed: title row", row.size() == 3 and str(row[1]) == "TECNOLOGÍA" \
			and str(row[2]) == "Enfrenta a tu IA favorita. Sudo te enseña lo básico primero.")
	_check("mode_listed: MODE_NAMES", str(GameState.MODE_NAMES.get("tecnologia", "")) == "TECNOLOGÍA")


func test_story_get_set_in_memory() -> void:
	GameState.mode = "tecnologia"
	GameState.call("tech_reset")
	var before := _save_bytes()
	GameState.story_set("tutorial_done", true)
	_check("in_memory: is_tech", bool(GameState.call("is_tech")))
	_check("in_memory: is_story stays false", not GameState.is_story())
	_check("in_memory: story_get reads the session", bool(GameState.story_get("tutorial_done", false)))
	_check("in_memory: stored in tech_session", bool((GameState.get("tech_session") as Dictionary).get("tutorial_done", false)))
	_check("in_memory: not in GameState.story", not GameState.story.has("tecnologia"))
	_check("in_memory: progress.cfg unchanged", _save_bytes() == before)
	_check("in_memory: sudo help stays off", not SudoHelp.unlocked())


func test_reset_between_visitors() -> void:
	# visitor A: tutorial, Sudo duel and three stands
	GameState.mode = "tecnologia"
	for k in ["tutorial_done", "sudo_beaten", "beaten_chatgpt", "beaten_claude", "beaten_gemini"]:
		GameState.story_set(k, true)
	var before := _save_bytes()
	# staff goes back to the title; visitor B picks TECNOLOGÍA
	GameState.mode = "lost_stars"
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(1.5).timeout
	await _key(KEY_ENTER)
	_check("reset: title mode menu", str(get_tree().current_scene.get("_phase")) == "mode")
	while str(TitleScript.MODES[int(get_tree().current_scene.get("_mode_sel"))][0]) != "tecnologia":
		await _key(KEY_DOWN)
	await _shot("1_title_modes_tecnologia")
	await _key(KEY_ENTER)
	_check("reset: mode is tecnologia", GameState.mode == "tecnologia")
	_check("reset: session cleared", (GameState.get("tech_session") as Dictionary).is_empty())
	_check("reset: tutorial offered again", not bool(GameState.story_get("tutorial_done", false)))
	_check("reset: no stand lit", not bool(GameState.story_get("beaten_chatgpt", false)))
	_check("reset: progress.cfg unchanged", _save_bytes() == before)
	await _key(KEY_ENTER)
	var sel := await _wait_scene("res://scenes/player_select.tscn", 5.0)
	_check("reset: title -> player select", sel != null)
	if sel == null:
		return
	await get_tree().create_timer(0.8).timeout
	(sel.get("_pl") as Array)[0]["step"] = "ready"
	sel.call("_check_all_ready")
	var col := await _wait_scene("res://scenes/story/coliseum.tscn", 10.0)
	_check("routing: tecnologia -> coliseum", col != null)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/title.tscn")
	await get_tree().create_timer(0.5).timeout


func test_other_modes_untouched() -> void:
	GameState.mode = "tecnologia"
	GameState.call("tech_reset")
	GameState.story_set("sudo_beaten", true)
	GameState.mode = "story"
	GameState.story.erase("story")
	_check("others: story mode does not see the tech session", not bool(GameState.story_get("sudo_beaten", false)))
	GameState.story_set("tutorial_done", true)
	var cfg := ConfigFile.new()
	var ok := cfg.load(GameState.PROGRESS_PATH) == OK
	_check("others: story_set in story still writes [story_story]", ok and bool(cfg.get_value("story_story", "tutorial_done", false)))
	_check("others: no tecnologia section on disk", ok and not cfg.has_section("story_tecnologia") and not cfg.has_section("tecnologia"))


# --- Task 3: coliseum duel and hub ----------------------------------------------------

func _shot(name: String) -> void:
	if not capture:
		return
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(SHOTS + name + ".jpg", 0.9)
		print("shot " + SHOTS + name + ".jpg")


func _dialogue() -> Node:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() == Dialogue and not bool(n.get("_closing")):
			return n
	return null


## Advances dialogue lines until one shows choices; returns it (null on timeout).
func _to_choices(limit: float = 20.0) -> Node:
	var t := 0.0
	while t < limit:
		var d := _dialogue()
		if d and bool(d.call("at_choices")):
			return d
		if d:
			d.call("_next")
		await get_tree().create_timer(0.15).timeout
		t += 0.15
	return null


func _choose(d: Node, i: int) -> void:
	if d == null:
		return
	d.set("_sel", i)
	d.call("_pick")
	await get_tree().create_timer(0.5).timeout


## Closes any plain dialogue still open (lines without choices).
func _drain(secs: float = 3.0) -> void:
	var t := 0.0
	while t < secs:
		var d := _dialogue()
		if d and not bool(d.call("at_choices")):
			d.call("_next")
		await get_tree().create_timer(0.15).timeout
		t += 0.15


func _last_line(d: Node) -> String:
	var lines: Array = d.get("lines")
	return str((lines[lines.size() - 1] as Array)[1]) if lines.size() > 0 else ""


func test_duel_optional() -> void:
	GameState.mode = "tecnologia"
	GameState.tech_reset()
	ColiseumScript.entry = ""
	get_tree().change_scene_to_file(COLISEUM)
	var col := await _wait_scene(COLISEUM)
	_check("duel_optional: coliseum loads", col != null)
	if col == null:
		return
	_check("duel_optional: Sudo present", is_instance_valid(col.get("sudo")))
	_check("duel_optional: door closed before the tutorial", not bool(col.call("door_open")))
	var d := await _to_choices()
	_check("duel_optional: tutorial offered", d != null and (d.get("choices") as Array).size() == 2)
	await _choose(d, 1)   # Saltar tutorial
	d = await _to_choices()
	_check("duel_optional: duel question", d != null and _last_line(d) == "Ya estás listo. ¿Querés practicar un duelo conmigo? Es opcional.")
	_check("duel_optional: Sí / No", d != null and d.get("choices") == ["Sí", "No"])
	if d:
		d.set("_shown", 999.0)
	await _shot("2_sudo_duel_question")
	await _choose(d, 1)   # No
	await _drain(2.5)
	_check("duel_optional: skip marks tutorial_skipped", bool(GameState.story_get("tutorial_skipped", false)))
	_check("duel_optional: door open after No", bool(col.call("door_open")))
	_check("duel_optional: no arena after No", get_tree().current_scene == col)


## Waits for a scene while advancing plain dialogue lines (Sudo's "¡Eso!" before the arena).
func _wait_scene_talking(path: String, limit: float = 15.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path:
			return cs
		var d := _dialogue()
		if d and not bool(d.call("at_choices")):
			d.call("_next")
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null


func _win_sudo_duel(col: Node) -> Node:
	col.call("_test_speech")
	var d := await _to_choices()
	await _choose(d, 0)   # Sí
	return await _wait_scene_talking(ARENA)


func test_duel_yes_returns() -> void:
	var col := get_tree().current_scene
	var arena := await _win_sudo_duel(col)
	_check("duel_yes: Sí -> Sudo arena", arena != null and ArenaScript.story and ArenaScript.boss_kind == "sudo")
	if arena == null:
		return
	while not bool(arena.get("_fighting")):
		await get_tree().create_timer(0.3).timeout
	var boss: Node = arena.get("boss")
	boss.call("pause_ai")
	boss.set("state", "final")
	await boss.call("_spare_finisher")
	boss.call("_die")
	var t := 0.0
	while t < 30.0 and (get_tree().current_scene == null or get_tree().current_scene.scene_file_path != COLISEUM):
		var dd := _dialogue()
		if dd:
			dd.call("_next")
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	col = get_tree().current_scene
	_check("duel_yes: win -> back to the coliseum", col != null and col.scene_file_path == COLISEUM)
	_check("duel_yes: sudo_beaten in the session", bool(GameState.story_get("sudo_beaten", false)))
	_check("duel_yes: not recorded on disk", not GameState.is_defeated("sudo"))
	await get_tree().create_timer(0.8).timeout
	await _drain(4.0)
	_check("duel_yes: door open after the win", col != null and bool(col.call("door_open")))


func test_duel_flee_returns() -> void:
	var col := get_tree().current_scene
	var arena := await _win_sudo_duel(col)
	_check("duel_flee: arena", arena != null)
	if arena == null:
		return
	while not bool(arena.get("_fighting")):
		await get_tree().create_timer(0.3).timeout
	await _key(KEY_ESCAPE)
	col = await _wait_scene(COLISEUM, 10.0)
	_check("duel_flee: Esc -> back to the coliseum", col != null)
	if col == null:
		return
	var d := await _to_choices()
	await _choose(d, 2)   # Dar una vuelta
	_check("duel_flee: door still open", bool(col.call("door_open")))


func test_hub_five_stands() -> void:
	GameState.story_set("beaten_claude", true)
	var col := get_tree().current_scene
	col.call("_continue_story")
	var hub := await _wait_scene(HUB, 10.0)
	_check("hub: coliseum door -> tech hub", hub != null)
	if hub == null:
		return
	var stands: Array = hub.get("stands")
	var kinds: Array = []
	for st in stands:
		kinds.append(str(st.get("kind")))
	_check("hub: five stands in order", kinds == TechData.ORDER)
	_check("hub: prompt Enfrentar a <NAME>", str(hub.call("prompt_for", "chatgpt")) == "Enfrentar a CHATGPT" \
			and str(hub.call("prompt_for", "supabase")) == "Enfrentar a SUPABASE")
	_check("beaten_stand_glows: claude lit", bool(stands[1].get("beaten")))
	_check("beaten_stand_glows: others dark", not bool(stands[0].get("beaten")) and not bool(stands[4].get("beaten")))
	_check("hub: facts per boss", TechData.INFO["gemini"]["facts"].size() == 3 \
			and str(TechData.INFO["cursor"]["facts"][1]) == "Está construido sobre VS Code.")
	await get_tree().create_timer(1.5).timeout
	await _shot("3_hub_five_stands")


func test_challenge_sets_arena() -> void:
	var hub := get_tree().current_scene
	ArenaScript.story = true
	hub.call("_challenge", "gemini")
	_check("challenge: boss_kind", ArenaScript.boss_kind == "gemini")
	_check("challenge: story false", not ArenaScript.story)
	_check("challenge: return_scene = hub", ArenaScript.return_scene == HUB)
	_check("challenge: last_kind", str(load("res://scripts/tech/tech_hub.gd").get("last_kind")) == "gemini")
	await get_tree().create_timer(2.5).timeout
	# until the bosses exist (Tasks 5-9) the hub stays; afterwards it is the arena
	var cs := get_tree().current_scene
	if cs == null or cs.scene_file_path != HUB:
		get_tree().change_scene_to_file(HUB)
		await _wait_scene(HUB, 10.0)
		await get_tree().create_timer(1.0).timeout


func test_hub_sudo_reoffers_duel() -> void:
	var hub := get_tree().current_scene
	hub.call("_talk_sudo")
	var d := await _to_choices()
	_check("hub_sudo: offers the duel", d != null and d.get("choices") == ["Sí", "No"])
	await _choose(d, 1)
	await get_tree().create_timer(0.5).timeout
	_check("hub_sudo: No stays in the hub", get_tree().current_scene == hub)


func test_end_visit_to_title() -> void:
	var hub := get_tree().current_scene
	await _key(KEY_ESCAPE)
	var d := await _to_choices(5.0)
	_check("end_visit: asks", d != null and _last_line(d) == "¿Terminar visita?")
	await _choose(d, 1)   # No
	_check("end_visit: No stays", get_tree().current_scene == hub)
	await _key(KEY_ESCAPE)
	d = await _to_choices(5.0)
	await _choose(d, 0)   # Sí
	var title := await _wait_scene(TITLE, 5.0)
	_check("end_visit: Sí -> title", title != null)


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_mode_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	SaveGuard.give_back(_guard)
	if _appearance_existed:
		var f := FileAccess.open(APPEARANCE_PATH, FileAccess.WRITE)
		if f:
			f.store_buffer(_appearance_bytes)
			f.close()
	GameState.load_appearance()
	get_tree().quit(1 if fails > 0 else 0)
