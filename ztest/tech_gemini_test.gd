extends Node
## TECNOLOGÍA · GEMINI (scripts/tech/boss_gemini.gd) in the real arena:
## loads, idles after the intro, moves between attacks, the modes rotate in order (image -> audio -> video)
## and the icon matches, each mode can hurt and has its safe spot (a grid square left out, the ring's gap,
## the other row), GEMELOS once with a pink twin that shares ONE HP pool and a tether that stings,
## twins removed on Esc / R / defeat / victory, two players, win -> merge -> supernova -> facts card -> hub,
## HUD clearance (boss and twin), time-to-kill with a scripted average DPS, no write to progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_gemini_test.tscn
##        godot --path . res://ztest/tech_gemini_test.tscn -- frames   (windowed: JPGs to Claude outputs/tecnologia_t7/)
##        godot --path . res://ztest/tech_gemini_test.tscn -- gif      (windowed: PNG frames to ztest/frames_gif_*/,
##        then tools/frames_to_gif.py builds gemini_phase1.gif / gemini_overdrive.gif)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t7/"
## Scripted "average player": one landed hit of 1 every 1 / AVG_DPS seconds while the boss can be hurt.
const AVG_DPS := 0.8
var capture := false
var gif := false
var _res: Array = []
var _guard: Dictionary = {}
var _phase_events := 0
## HUD clearance monitor: frames where the boss (or a clone) was drawn above the HUD's bottom edge.
var _hud_watch := false
var _hud_frames := 0
var _hud_bad := 0
var _hud_worst := 0.0


func _process(_d: float) -> void:
	if not _hud_watch:
		return
	var cs := get_tree().current_scene
	if cs == null or cs.scene_file_path != ARENA:
		return
	var boss: Node = cs.get("boss")
	if boss == null or not is_instance_valid(boss) or str(boss.get("state")) in ["intro", "dead"]:
		return
	var line: float = boss.call("hud_world_y", 0.0)
	var tops: Array = [float(boss.call("sprite_top_world"))]
	for tw in get_tree().get_nodes_in_group("gemini_twin"):
		var tex: Texture2D = load("res://scripts/combat/boss_sprites.gd").tex("boss_gemini_" + str(tw.get("frame")))
		tops.append((tw as Node2D).global_position.y - 11.0 + float(boss.call("content_top", tex)) * 1.05)
	_hud_frames += 1
	for i in tops.size():
		var t: float = tops[i]
		if t < line - 1.0:
			_hud_bad += 1
			_hud_worst = maxf(_hud_worst, line - t)
			print("HUD over: %s by %.1f px, state %s, frame %s, squash %s, moving %s" % ["boss" if i == 0 else "clone", line - t, boss.get("state"), boss.call("frame_name"), boss.get("squash"), boss.call("_moving")])
			break


func _ready() -> void:
	capture = Array(OS.get_cmdline_user_args()).has("frames")
	gif = Array(OS.get_cmdline_user_args()).has("gif")
	_guard = SaveGuard.take()
	GameState.setup_coop(false)
	Dialogue.auto_choice = 0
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
	await get_tree().create_timer(0.3).timeout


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
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(SHOTS + name + ".jpg", 0.9)
		print("shot " + SHOTS + name + ".jpg")


func _save_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(GameState.PROGRESS_PATH):
		return "<none>".to_utf8_buffer()
	return FileAccess.get_file_as_bytes(GameState.PROGRESS_PATH)


func _count(group: String) -> int:
	return get_tree().get_nodes_in_group(group).size()


func _arena(coop: bool = false, skip_intro: bool = true) -> Node:
	ArenaScript.boss_kind = "gemini"
	ArenaScript.story = false
	ArenaScript.retry = skip_intro
	ArenaScript.return_scene = HUB
	GameState.setup_coop(coop, -1, 0)
	get_tree().change_scene_to_file(ARENA)
	await get_tree().create_timer(0.3).timeout
	var a := await _wait_scene(ARENA)
	if a == null:
		return null
	var t := 0.0
	while not bool(a.get("_fighting")) and t < 25.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_phase_events = 0
	(a.get("boss") as Node).connect("phase_changed", func(_p: int, _t: String) -> void: _phase_events += 1)
	return a


func _boss() -> Node:
	return get_tree().current_scene.get("boss")


func _player(i: int = 0) -> Node2D:
	return (get_tree().current_scene.get("players") as Array)[i]


func _ready_player(p: Node2D) -> void:
	p.set("hp", 10)
	p.set("_iframes_left", 0.0)
	p.set("invulnerable", false)


func _to_overdrive(boss: Node) -> void:
	boss.set("hp", int(int(boss.get("max_hp")) * 0.55))
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.call("take_hit", 999, (boss as Node2D).global_position + Vector2(0, 80))


func _wait_state_not(boss: Node, st: String, limit: float = 15.0) -> void:
	var t := 0.0
	while is_instance_valid(boss) and str(boss.get("state")) == st and t < limit:
		await get_tree().create_timer(0.2).timeout
		t += 0.2




func _run() -> void:
	GameState.mode = "tecnologia"
	GameState.tech_reset()
	var before := _save_bytes()
	if gif:
		await record_gifs()
		_check("gif: no progress write", _save_bytes() == before)
		_finish()
		return
	if capture:
		await shot_intro_card()
	await test_loads_and_idles()
	await test_moves_between_attacks()
	await test_modes_rotate_and_hurt()
	await test_overdrive_twins()
	await test_shared_hp()
	await test_tether_stings()
	await test_esc_after_overdrive()
	await test_retry_after_overdrive()
	await test_defeat_removes_twins()
	await test_two_players()
	await test_win_finale_card_hub()
	await test_time_to_kill()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func shot_intro_card() -> void:
	ArenaScript.boss_kind = "gemini"
	ArenaScript.story = false
	ArenaScript.retry = false
	ArenaScript.return_scene = HUB
	GameState.setup_coop(false)
	get_tree().change_scene_to_file(ARENA)
	await get_tree().create_timer(0.3).timeout
	var a := await _wait_scene(ARENA)
	var t := 0.0
	var shot_line := false
	var shot_card := false
	while a and not bool(a.get("_fighting")) and t < 30.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		if not shot_line and _has_dialogue():
			Dialogue.auto_choice = -1
			await get_tree().create_timer(1.6).timeout
			await _shot("0_intro_line_portrait")
			Dialogue.auto_choice = 0
			shot_line = true
		var card := _title_card(a)
		if card and not shot_card and float(card.get("t")) > 1.9:
			shot_card = true
			await _shot("1_intro_card")
	_check("intro: plays the long intro and reaches the fight", a != null and bool(a.get("_fighting")))


func _has_dialogue() -> bool:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if n.get_script() == Dialogue:
			return true
	return false


func _title_card(a: Node) -> Node:
	for c in a.get_children():
		if "name_text" in c and "terminal" in c:
			return c
	return null
func test_loads_and_idles() -> void:
	var a := await _arena()
	_check("arena: gemini registered", ArenaScript.has_boss("gemini"))
	_check("arena: title card lines", ArenaScript.boss_cfg("gemini")["title"] == ["> CONECTANDO: GEMINI", "Texto, imagen, audio y video.", "ULEAM · Cancha"])
	_check("arena: fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var boss := _boss()
	_check("boss: is a tech boss", boss.has_method("overdrive_title") and str(boss.call("kind")) == "gemini")
	_check("boss: idle after intro", str(boss.get("state")) in ["idle", "attack"])
	_check("boss: overdrive title", str(boss.call("overdrive_title")) == "GEMELOS")
	_check("hud: no ticks", (a.get("_boss_hud") as Node).call("phase_ticks") == [])
	_check("sprites: real art loaded", boss.call("has_art"))


func test_moves_between_attacks() -> void:
	var a := get_tree().current_scene
	var boss := _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
	var t := 0.0
	while str(boss.get("state")) != "attack" and t < 8.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var p1 := (boss as Node2D).global_position
	var m1 := int(boss.get("moves"))
	while str(boss.get("state")) == "attack" and t < 16.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	while str(boss.get("state")) != "attack" and t < 24.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var p2 := (boss as Node2D).global_position
	_check("moves: position changes between two attacks (%.0f px)" % p1.distance_to(p2), p1.distance_to(p2) > 60.0 and int(boss.get("moves")) > m1)
	for p in a.get("players"):
		p.set("invulnerable", false)
func _clear_hazards() -> void:
	for g in ["gemini_tiles", "gemini_ring", "gemini_lane"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	await get_tree().process_frame


func _script_boss(boss: Node) -> void:
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	await _clear_hazards()


## Runs the next mode (attacks() gives it) and returns it.
func _next_mode(boss: Node) -> String:
	var m: String = (boss.call("attacks", int(boss.get("phase"))) as Array)[0]
	boss.call("start_attack", m)
	return m


func test_modes_rotate_and_hurt() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	boss.set("mode_log", [])
	boss.set("_mode_i", 0)   # the move test let the AI attack: start the rotation from image
	var seen: Array = []
	var icons_ok := true
	# IMAGE
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(30, 300)
	var m := _next_mode(boss)
	seen.append(m)
	await get_tree().create_timer(0.2).timeout
	icons_ok = icons_ok and str(boss.call("mode_icon")) == "mode_" + m
	var t := 0.0
	while _count("gemini_tiles") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	_check("image: telegraphed grid", _count("gemini_tiles") == 1)
	var grid: Node = get_tree().get_nodes_in_group("gemini_tiles")[0]
	var cells: Array = grid.get("cells")
	_check("image: 5 squares (4 left free around the target)", cells.size() == 5)
	await _shot("2_phase1_image_grid")
	var hp := int(p.get("hp"))
	t = 0.0
	while is_instance_valid(grid) and t < 2.0:
		p.global_position = cells[0]
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("image: tiles hurt on landing", int(p.get("hp")) < hp)
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.3).timeout
	# AUDIO
	await _script_boss(boss)
	_ready_player(p)
	m = _next_mode(boss)
	seen.append(m)
	await get_tree().create_timer(0.2).timeout
	icons_ok = icons_ok and str(boss.call("mode_icon")) == "mode_" + m
	t = 0.0
	while _count("gemini_ring") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var ring: Node2D = get_tree().get_nodes_in_group("gemini_ring")[0]
	# stand in its gap: safe
	hp = int(p.get("hp"))
	var gdir: Vector2 = ring.get("gap_dir")
	t = 0.0
	while is_instance_valid(ring) and float(ring.get("r")) < 250.0 and t < 3.0:
		p.global_position = ring.global_position + gdir * 180.0 + Vector2(0, 16)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("audio: the gap is safe", int(p.get("hp")) == hp)
	await _shot("2b_phase1_audio_rings")
	# stand opposite the gap: hurt by the second ring
	var rings := get_tree().get_nodes_in_group("gemini_ring")
	var r2: Node2D = rings[rings.size() - 1]
	var g2: Vector2 = r2.get("gap_dir")
	_ready_player(p)
	hp = int(p.get("hp"))
	t = 0.0
	while is_instance_valid(r2) and int(p.get("hp")) == hp and t < 4.0:
		p.global_position = r2.global_position - g2 * 200.0 + Vector2(0, 16)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("audio: the ring hurts outside the gap", int(p.get("hp")) < hp)
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.3).timeout
	# VIDEO
	await _script_boss(boss)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(-100, 300)
	m = _next_mode(boss)
	seen.append(m)
	await get_tree().create_timer(0.2).timeout
	icons_ok = icons_ok and str(boss.call("mode_icon")) == "mode_" + m
	t = 0.0
	while _count("gemini_lane") < 2 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var lanes := get_tree().get_nodes_in_group("gemini_lane")
	_check("video: two lanes", lanes.size() == 2)
	await get_tree().create_timer(0.4).timeout
	await _shot("2c_phase1_video_flash")
	var ly: float = lanes[0].get("y")
	var ly2: float = lanes[1].get("y")
	_ready_player(p)
	hp = int(p.get("hp"))
	var safe_y := ly + 110.0 if absf(ly + 110.0 - ly2) > 80.0 else ly - 110.0
	t = 0.0
	while t < 1.8:
		p.global_position.y = safe_y
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("video: another row is safe", int(p.get("hp")) == hp)
	await _wait_state_not(boss, "attack")
	await _script_boss(boss)
	boss.set("_mode_i", 2)
	_ready_player(p)
	hp = int(p.get("hp"))
	_next_mode(boss)
	t = 0.0
	while _count("gemini_lane") < 1 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var lane: Node = get_tree().get_nodes_in_group("gemini_lane")[0]
	t = 0.0
	while is_instance_valid(lane) and int(p.get("hp")) == hp and t < 3.0:
		p.global_position.y = float(lane.get("y"))
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("video: the strip hurts in its lane", int(p.get("hp")) < hp)
	_check("modes: rotate image -> audio -> video", seen == ["image", "audio", "video"])
	_check("modes: the icon matches the mode", icons_ok)
	await _wait_state_not(boss, "attack")


func test_overdrive_twins() -> void:
	var boss := _boss()
	boss.set("hold_attacks", false)
	await _clear_hazards()
	var half := int(floor(int(boss.get("max_hp")) * 0.5))
	_to_overdrive(boss)
	_check("overdrive: hp clamped to 50%", int(boss.get("hp")) == half)
	_check("overdrive: state", str(boss.get("state")) == "overdrive")
	await get_tree().create_timer(0.1).timeout
	_check("overdrive: od_ frames", str(boss.call("frame_name")).begins_with("od_"))
	await _wait_state_not(boss, "overdrive")
	_check("overdrive: fight resumes", str(boss.get("state")) in ["idle", "attack"])
	_check("overdrive: once", _phase_events == 1)
	_check("overdrive: one pink twin", _count("gemini_twin") == 1)
	_check("overdrive: tether visible", _count("gemini_tether") == 1)
	await get_tree().create_timer(0.7).timeout
	var tw: Node2D = get_tree().get_nodes_in_group("gemini_twin")[0]
	_check("overdrive: twins apart", tw.global_position.distance_to((boss as Node2D).global_position) > 150.0)
	await _shot("3_overdrive_twins")
	# both twins attack with different modes, never image+video together
	await _script_boss(boss)
	boss.set("twin_log", [])
	boss.set("mode_log", [])
	var pairs_ok := true
	for i in 3:
		_next_mode(boss)
		await get_tree().create_timer(0.8).timeout   # the twin's mode is logged at the release
		var a: Array = boss.get("mode_log")
		var b: Array = boss.get("twin_log")
		if b.size() != a.size() or a[a.size() - 1] == b[b.size() - 1] or (["image", "video"].has(a[a.size() - 1]) and ["image", "video"].has(b[b.size() - 1])):
			pairs_ok = false
		if i == 0:
			await get_tree().create_timer(0.5).timeout
			await _shot("3b_overdrive_twin_attacks")
		await _wait_state_not(boss, "attack")
		await get_tree().create_timer(0.3).timeout
	_check("twins: different modes at once, never two area attacks", pairs_ok and (boss.get("twin_log") as Array).size() == 3)


func test_shared_hp() -> void:
	var boss := _boss()
	await _script_boss(boss)
	var tw: Node = get_tree().get_nodes_in_group("gemini_twin")[0]
	var hp0 := int(boss.get("hp"))
	boss.call("take_hit", 2, (boss as Node2D).global_position + Vector2(0, 80))
	var hp1 := int(boss.get("hp"))
	tw.call("take_hit", 2, (tw as Node2D).global_position + Vector2(0, 80))
	var hp2 := int(boss.get("hp"))
	_check("shared hp: hit twin A then twin B, one bar drops twice (%d -> %d -> %d)" % [hp0, hp1, hp2], hp1 < hp0 and hp2 < hp1)


func test_tether_stings() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	var teth: Node = get_tree().get_nodes_in_group("gemini_tether")[0]
	var e: Array = teth.call("ends")
	_ready_player(p)
	var hp := int(p.get("hp"))
	var mid: Vector2 = ((e[0] as Vector2) + (e[1] as Vector2)) * 0.5
	var t := 0.0
	while t < 2.0:
		p.global_position = mid + Vector2(0, 20)
		await get_tree().physics_frame
		t += 1.0 / 60.0
	var lost := hp - int(p.get("hp"))
	_check("tether: standing on it stings, not instant death (lost %d)" % lost, lost >= 1 and lost <= 2 and int(p.get("hp")) > 0)


func test_esc_after_overdrive() -> void:
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc after overdrive -> hub", hub != null)
	_check("esc: both twins and hazards gone", _count("gemini_twin") + _count("gemini_tether") + _count("gemini_tiles") + _count("gemini_ring") + _count("gemini_lane") + _count("tech_helper") == 0)


func test_retry_after_overdrive() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	_check("retry: twin present before R", _count("gemini_twin") == 1)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	a = await _wait_scene(ARENA)
	await get_tree().create_timer(1.0).timeout
	boss = a.get("boss") if a else null
	_check("retry: twin gone", _count("gemini_twin") + _count("gemini_tether") == 0)
	_check("retry: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


func test_defeat_removes_twins() -> void:
	var a := get_tree().current_scene
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	for p in a.get("players"):
		p.set("hp", 1)
		p.set("_iframes_left", 0.0)
		p.set("invulnerable", false)
		p.call("take_hit", 5, (p as Node2D).global_position + Vector2(20, 0), true)
	await get_tree().create_timer(3.0).timeout
	_check("defeat: arena over", bool(a.get("_over")))
	_check("defeat: twin and tether gone", _count("gemini_twin") + _count("gemini_tether") == 0)


func test_two_players() -> void:
	var a := await _arena(true)
	var ps: Array = a.get("players")
	_check("two_players: two players", ps.size() == 2)
	if ps.size() < 2:
		return
	var boss: Node2D = a.get("boss")
	boss.set("hold_attacks", true)
	(ps[0] as Node2D).global_position = boss.global_position + Vector2(-220, 320)
	(ps[1] as Node2D).global_position = boss.global_position + Vector2(60, 180)
	_check("two_players: nearest", boss.call("target") == ps[1])
	ps[1].set("coop_ko", true)
	_check("two_players: skips the downed one", boss.call("target") == ps[0])
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	await _script_boss(boss)
	boss.set("_mode_i", 0)
	_next_mode(boss)
	await get_tree().create_timer(0.8).timeout
	var grid := get_tree().get_nodes_in_group("gemini_tiles")
	var ok := grid.size() > 0 and ((grid[0].get("cells") as Array)[0] as Vector2).distance_to((ps[0] as Node2D).global_position) < 90.0
	_check("two_players: the grid centres on the living one", ok)
	await _wait_state_not(boss, "attack")
	_check("two_players: no crash with one down", is_instance_valid(boss))
	ps[1].set("coop_ko", false)
	GameState.setup_coop(false)


func test_win_finale_card_hub() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	await get_tree().create_timer(0.5).timeout
	boss.set("hp", 1)
	boss.call("take_hit", 5, (boss as Node2D).global_position + Vector2(0, 80))
	await get_tree().process_frame
	_check("win: twin and tether gone on the killing hit", _count("gemini_twin") + _count("gemini_tether") == 0)
	var saw := {}
	var shot_nova := false
	var t := 0.0
	var card: Node = null
	while card == null and t < 15.0:
		var f := str(boss.call("frame_name"))
		if f.begins_with("fin_"):
			saw[f] = true
		if not shot_nova and _count("gemini_supernova") > 0:
			shot_nova = true
			await get_tree().create_timer(0.62).timeout
			await _shot("4_finale_supernova")
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		card = a.get("_facts_card")
	_check("finale: fin_0 -> fin_1 -> fin_2", saw.has("fin_0") and saw.has("fin_1") and saw.has("fin_2"))
	_check("finale: supernova", shot_nova)
	_check("facts card: shown", card != null)
	if card == null:
		return
	_check("facts card: real logo", card.get("_logo") != null)
	_check("facts card: gemini facts", card.get("facts") == TechData.facts("gemini"))
	_check("facts card: beaten in the session", bool(GameState.story_get("beaten_gemini", false)))
	await get_tree().create_timer(1.5).timeout
	await _shot("5_facts_card_logo")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts card -> hub", hub != null)
	if hub:
		await get_tree().create_timer(0.5).timeout
		_check("hub: gemini stand lit", bool((hub.get("stands") as Array)[2].get("beaten")))


## Time-to-kill with a scripted average player (AVG_DPS), cinematics included. Runs at 4x speed.
## In phase 2 the hits alternate between the two twins (shared HP).
func test_time_to_kill() -> void:
	var a := await _arena()
	var boss := _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
	_hud_watch = true
	_hud_frames = 0
	_hud_bad = 0
	Engine.time_scale = 4.0
	var t := 0.0
	var next := 0.0
	var flip := false
	while is_instance_valid(boss) and str(boss.get("state")) not in ["final", "dead"] and t < 600.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next and str(boss.get("state")) in ["idle", "attack"]:
			next = t + 1.0 / AVG_DPS
			flip = not flip
			var tws := get_tree().get_nodes_in_group("gemini_twin")
			if flip and tws.size() > 0:
				tws[0].call("take_hit", 1, (tws[0] as Node2D).global_position + Vector2(0, 80))
			else:
				boss.call("take_hit", 1, (boss as Node2D).global_position + Vector2(0, 80))
	var t2 := 0.0
	while a.get("_facts_card") == null and t2 < 12.0:
		await get_tree().create_timer(0.1).timeout
		t2 += 0.1
	Engine.time_scale = 1.0
	_hud_watch = false
	print("HUD clearance: %d frames, %d above the HUD (worst %.0f px)" % [_hud_frames, _hud_bad, _hud_worst])
	_check("hud: boss and twin never drawn above the HUD bottom", _hud_frames > 100 and _hud_bad == 0)
	print("TTK gemini: %.0f s at %.1f DPS (max_hp %d)" % [t, AVG_DPS, int(boss.get("max_hp")) if is_instance_valid(boss) else -1])
	_check("ttk: 2-4 min for an average player", t >= 120.0 and t <= 240.0)


func _walk(p: Node2D, v: Vector2, secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		var dt := 1.0 / 60.0
		p.global_position += v * dt
		t += dt

# --- GIF frames (windowed run with -- gif) -----------------------------------------------------

var _rec_on := false


func _record(name: String, secs: float, fps: float = 12.0) -> void:
	var dir := "res://ztest/frames_gif_%s/" % name
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_rec_on = true
	var t := 0.0
	var i := 0
	while t < secs:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
			img.save_png(dir + "f_%04d.png" % i)
			i += 1
		await get_tree().create_timer(1.0 / fps).timeout
		t += 1.0 / fps
	_rec_on = false
	print("gif frames %s: %d" % [name, i])
func record_gifs() -> void:
	# phase 1: idle, then the three modes in a row
	var a := await _arena()
	var boss := _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
		(p as Node2D).global_position = Vector2(-120, 230)
	boss.set("hold_attacks", true)
	_record("phase1", 8.0)
	await get_tree().create_timer(0.8).timeout
	for i in 3:
		_next_mode(boss)
		await _wait_state_not(boss, "attack")
		await get_tree().create_timer(0.5).timeout
	while _rec_on:
		await get_tree().create_timer(0.1).timeout
	# overdrive: split, twins moving, a paired attack
	a = await _arena()
	boss = _boss()
	var pl: Node2D = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(0, 240)
	boss.set("hold_attacks", true)
	_record("overdrive", 8.0)
	await get_tree().create_timer(0.3).timeout
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	_next_mode(boss)
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.4).timeout
	_next_mode(boss)
	while _rec_on:
		await get_tree().create_timer(0.1).timeout


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_gemini_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
