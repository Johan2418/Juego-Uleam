extends Node
## Mode TECNOLOGÍA: title entry, per-visitor in-memory session, routing to the coliseum.
## TECNOLOGÍA must never write user://progress.cfg (checked by comparing the file bytes).
## Usage: godot --headless --path . res://ztest/tech_mode_test.tscn
const SaveGuard := preload("res://ztest/save_guard.gd")
const TitleScript := preload("res://scripts/ui/title_screen.gd")
const SudoHelp := preload("res://scripts/combat/sudo_help.gd")
const APPEARANCE_PATH := "user://player_appearance.cfg"
var _res: Array = []
var _guard: Dictionary = {}
var _appearance_bytes := PackedByteArray()
var _appearance_existed := false


func _ready() -> void:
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
