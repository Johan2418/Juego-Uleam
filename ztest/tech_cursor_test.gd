extends Node
## TECNOLOGÍA · CURSOR (scripts/tech/boss_cursor.gd) in the real arena:
## loads, idles after the intro, moves between attacks, ghost_tab (the trail follows the recorded path,
## "Tab", detonates; a player who stops outside it is safe, one who stays on it is hit), diff_sweep (red lanes
## hurt, green ones only shove, each lane has a gap), AGENT MODE once with 3 agents (never more, respawn
## after 8 s, removed on Esc / R / defeat / victory), two players (the trail follows the targeted player),
## win -> giant diff -> facts card -> hub, HUD clearance (boss and agents), time-to-kill, no progress write.
## Usage: godot --headless --path . res://ztest/tech_cursor_test.tscn
##        godot --path . res://ztest/tech_cursor_test.tscn -- frames   (windowed: JPGs to Claude outputs/tecnologia_t8/)
##        godot --path . res://ztest/tech_cursor_test.tscn -- gif      (windowed: PNG frames to ztest/frames_gif_*/,
##        then tools/frames_to_gif.py builds cursor_phase1.gif / cursor_overdrive.gif)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t8/"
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
	for ag in get_tree().get_nodes_in_group("cursor_agent"):
		if bool(ag.get("alive")):
			tops.append((ag as Node2D).global_position.y - 4.0 - 80.0 * 1.3)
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
	ArenaScript.boss_kind = "cursor"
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
	await test_ghost_tab()
	await test_diff_sweep()
	await test_overdrive_agents()
	await test_agents_respawn_and_cap()
	await test_esc_after_overdrive()
	await test_retry_after_overdrive()
	await test_defeat_removes_agents()
	await test_two_players()
	await test_win_finale_card_hub()
	await test_time_to_kill()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func shot_intro_card() -> void:
	ArenaScript.boss_kind = "cursor"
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
	_check("arena: cursor registered", ArenaScript.has_boss("cursor"))
	_check("arena: title card lines", ArenaScript.boss_cfg("cursor")["title"] == ["> CONECTANDO: CURSOR", "Tab, Tab, Tab…", "ULEAM · Laboratorio de computación"])
	_check("arena: fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var boss := _boss()
	_check("boss: is a tech boss", boss.has_method("overdrive_title") and str(boss.call("kind")) == "cursor")
	_check("boss: idle after intro", str(boss.get("state")) in ["idle", "attack"])
	_check("boss: overdrive title", str(boss.call("overdrive_title")) == "AGENT MODE")
	_check("boss: phase-1 attacks", boss.call("attacks", 1) == ["ghost_tab", "diff_sweep"])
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
	for g in ["cursor_trail", "cursor_diff"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	await get_tree().process_frame


func _script_boss(boss: Node) -> void:
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	await _clear_hazards()


func _trail() -> Node:
	var ts := get_tree().get_nodes_in_group("cursor_trail")
	return ts[ts.size() - 1] if ts.size() > 0 else null


## Walks `p` at `v` until the newest trail leaves "record"; returns the positions the player went through.
func _walk_while_recording(p: Node2D, v: Vector2, limit: float = 4.0) -> Array:
	var path: Array = []
	var t := 0.0
	while t < limit:
		var tr := _trail()
		if tr and str(tr.get("stage")) != "record":
			break
		await get_tree().physics_frame
		p.global_position += v / 60.0
		path.append(p.global_position)
		t += 1.0 / 60.0
	return path


func test_ghost_tab() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	# 1. the trail follows the path; stepping off and stopping is safe
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(-200, 170)
	var hp := int(p.get("hp"))
	boss.call("start_attack", "ghost_tab")
	var path := await _walk_while_recording(p, Vector2(150, 0))
	var tr := _trail()
	var pts: Array = tr.get("points") if tr else []
	var follows := pts.size() >= 10
	for q in pts:
		var near := false
		for pp in path:
			if (q as Vector2).distance_to(pp) < 24.0:
				near = true
				break
		follows = follows and near
	_check("ghost_tab: the trail follows the recorded path (%d points)" % pts.size(), follows)
	await get_tree().create_timer(0.3).timeout
	await _shot("2_phase1_ghost_tab")
	# off the trail and stop
	p.global_position += Vector2(0, 130)
	var t := 0.0
	while tr and is_instance_valid(tr) and t < 3.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("ghost_tab: a player who stops outside the trail is safe", int(p.get("hp")) == hp)
	await _wait_state_not(boss, "attack")
	# 2. staying on it is punished
	await _script_boss(boss)
	_ready_player(p)
	hp = int(p.get("hp"))
	boss.call("start_attack", "ghost_tab")
	t = 0.0
	while t < 4.5 and int(p.get("hp")) == hp:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("ghost_tab: a player who stays on the trail is hit", int(p.get("hp")) < hp)
	await _wait_state_not(boss, "attack")


func _sweep_with(boss: Node, p: Node2D, red: bool) -> Array:
	await _script_boss(boss)
	_ready_player(p)
	boss.call("start_attack", "diff_sweep")
	var t := 0.0
	while _count("cursor_diff") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var ds: Node = get_tree().get_nodes_in_group("cursor_diff")[0]
	var lane: Array = []
	for l in ds.get("lanes"):
		if bool(l[1]) == red:
			lane = l
			break
	return [ds, lane]


func test_diff_sweep() -> void:
	var boss := _boss()
	var p := _player()
	# red: hurts
	var r := await _sweep_with(boss, p, true)
	var ds: Node = r[0]
	var lane: Array = r[1]
	var a := get_tree().current_scene
	var ar: Rect2 = ArenaScript.ARENA
	var x := ar.position.x + 120.0 if absf(ar.position.x + 120.0 - float(lane[2])) > 200.0 else ar.end.x - 120.0
	var hp := int(p.get("hp"))
	await get_tree().create_timer(0.5).timeout
	await _shot("2b_phase1_diff_lanes")
	var t := 0.0
	while is_instance_valid(ds) and int(p.get("hp")) == hp and t < 3.0:
		p.global_position = Vector2(x, float(lane[0]))
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("diff_sweep: red lanes hurt", int(p.get("hp")) < hp)
	# the gap of a red lane is safe
	r = await _sweep_with(boss, p, true)
	ds = r[0]
	lane = r[1]
	hp = int(p.get("hp"))
	t = 0.0
	while is_instance_valid(ds) and t < 3.0:
		p.global_position = Vector2(float(lane[2]), float(lane[0]))
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("diff_sweep: the gap is safe", int(p.get("hp")) == hp)
	# green: shoves, no damage
	r = await _sweep_with(boss, p, false)
	ds = r[0]
	lane = r[1]
	hp = int(p.get("hp"))
	x = ar.position.x + 200.0 if absf(ar.position.x + 200.0 - float(lane[2])) > 200.0 else ar.end.x - 200.0
	p.global_position = Vector2(x, float(lane[0]))
	t = 0.0
	while is_instance_valid(ds) and t < 3.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("diff_sweep: green lanes do no damage", int(p.get("hp")) == hp)
	_check("diff_sweep: green lanes shove (%.0f px)" % absf(p.global_position.x - x), absf(p.global_position.x - x) > 50.0)
	await _wait_state_not(boss, "attack")


func test_overdrive_agents() -> void:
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
	_check("overdrive: 3 agents", _count("cursor_agent") == 3 and int(boss.call("agents_alive")) == 3)
	await get_tree().create_timer(1.2).timeout
	await _shot("3_overdrive_agents")
	# slower main attacks while agents live
	await _script_boss(boss)
	boss.call("start_attack", "ghost_tab")
	await _wait_state_not(boss, "attack")
	var gap: float = (boss.get("attack_gap") as Array)[1]
	_check("agents: the main cursor slows down (%.2f s)" % float(boss.get("_cd")), float(boss.get("_cd")) >= gap * 1.5)


func test_agents_respawn_and_cap() -> void:
	var boss := _boss()
	boss.call("_spawn_agents")
	boss.call("_spawn_agents")
	_check("agents: never more than 3", _count("cursor_agent") == 3)
	var ag: Node = get_tree().get_nodes_in_group("cursor_agent")[0]
	ag.call("take_hit", 99, (ag as Node2D).global_position)
	_check("agents: killed (low HP)", not bool(ag.get("alive")) and int(boss.call("agents_alive")) == 2)
	var t := 0.0
	while not bool(ag.get("alive")) and t < 12.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check("agents: respawns after 8 s (%.1f s)" % t, bool(ag.get("alive")) and t >= 7.5 and t <= 9.0)
	_check("agents: still 3", int(boss.call("agents_alive")) == 3)


func test_esc_after_overdrive() -> void:
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc after overdrive -> hub", hub != null)
	_check("esc: agents and hazards gone", _count("cursor_agent") + _count("cursor_trail") + _count("cursor_diff") + _count("tech_helper") == 0)


func test_retry_after_overdrive() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	_check("retry: agents present before R", _count("cursor_agent") == 3)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	a = await _wait_scene(ARENA)
	await get_tree().create_timer(1.0).timeout
	boss = a.get("boss") if a else null
	_check("retry: agents gone", _count("cursor_agent") == 0)
	_check("retry: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


func test_defeat_removes_agents() -> void:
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
	_check("defeat: agents gone", _count("cursor_agent") == 0)


func test_two_players() -> void:
	var a := await _arena(true)
	var ps: Array = a.get("players")
	_check("two_players: two players", ps.size() == 2)
	if ps.size() < 2:
		return
	var boss: Node2D = a.get("boss")
	boss.set("hold_attacks", true)
	(ps[0] as Node2D).global_position = boss.global_position + Vector2(-220, 300)
	(ps[1] as Node2D).global_position = boss.global_position + Vector2(60, 180)
	_check("two_players: nearest", boss.call("target") == ps[1])
	ps[1].set("coop_ko", true)
	_check("two_players: skips the downed one", boss.call("target") == ps[0])
	await _script_boss(boss)
	boss.call("start_attack", "ghost_tab")
	var path := await _walk_while_recording(ps[0], Vector2(140, 0))
	var tr := _trail()
	var pts: Array = tr.get("points") if tr else []
	var on_p0 := pts.size() > 5
	for q in pts:
		on_p0 = on_p0 and (q as Vector2).distance_to((ps[1] as Node2D).global_position) > 60.0
	_check("two_players: the trail follows the targeted player", on_p0)
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	await get_tree().create_timer(1.5).timeout
	_check("two_players: agents with one down, no crash", is_instance_valid(boss) and _count("cursor_agent") == 3)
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
	_check("win: agents gone on the killing hit", _count("cursor_agent") == 0)
	var saw_fin := false
	var shot_diff := false
	var t := 0.0
	var card: Node = null
	while card == null and t < 15.0:
		saw_fin = saw_fin or str(boss.call("frame_name")) == "fin_2"
		if not shot_diff and _count("cursor_giant_diff") > 0:
			shot_diff = true
			await get_tree().create_timer(2.7).timeout
			await _shot("4_finale_giant_diff")
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		card = a.get("_facts_card")
	_check("finale: giant diff", shot_diff)
	_check("finale: fragments (fin_2)", saw_fin)
	_check("facts card: shown", card != null)
	if card == null:
		return
	_check("facts card: real logo", card.get("_logo") != null)
	_check("facts card: cursor facts", card.get("facts") == TechData.facts("cursor"))
	_check("facts card: beaten in the session", bool(GameState.story_get("beaten_cursor", false)))
	await get_tree().create_timer(1.5).timeout
	await _shot("5_facts_card_logo")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts card -> hub", hub != null)
	if hub:
		await get_tree().create_timer(0.5).timeout
		_check("hub: cursor stand lit", bool((hub.get("stands") as Array)[3].get("beaten")))


## Time-to-kill with a scripted average player (AVG_DPS), cinematics included. Runs at 4x speed.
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
	while is_instance_valid(boss) and str(boss.get("state")) not in ["final", "dead"] and t < 600.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next and str(boss.get("state")) in ["idle", "attack"]:
			next = t + 1.0 / AVG_DPS
			boss.call("take_hit", 1, (boss as Node2D).global_position + Vector2(0, 80))
	var t2 := 0.0
	while a.get("_facts_card") == null and t2 < 12.0:
		await get_tree().create_timer(0.1).timeout
		t2 += 0.1
	Engine.time_scale = 1.0
	_hud_watch = false
	print("HUD clearance: %d frames, %d above the HUD (worst %.0f px)" % [_hud_frames, _hud_bad, _hud_worst])
	_check("hud: boss and agents never drawn above the HUD bottom", _hud_frames > 100 and _hud_bad == 0)
	print("TTK cursor: %.0f s at %.1f DPS (max_hp %d)" % [t, AVG_DPS, int(boss.get("max_hp")) if is_instance_valid(boss) else -1])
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
	# phase 1: idle, ghost_tab on a walking player, diff_sweep
	var a := await _arena()
	var boss := _boss()
	var pl: Node2D = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(-220, 230)
	boss.set("hold_attacks", true)
	_record("phase1", 8.0)
	await get_tree().create_timer(0.8).timeout
	boss.call("start_attack", "ghost_tab")
	await _walk_while_recording(pl, Vector2(160, -20))
	await _walk(pl, Vector2(0, 160), 0.6)
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.3).timeout
	boss.call("start_attack", "diff_sweep")
	while _rec_on:
		await get_tree().create_timer(0.1).timeout
	# overdrive: AGENT MODE, agents chasing a moving player
	a = await _arena()
	boss = _boss()
	pl = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(-150, 240)
	boss.set("hold_attacks", true)
	_record("overdrive", 8.0)
	await get_tree().create_timer(0.3).timeout
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	var t := 0.0
	while _rec_on:
		await _walk(pl, Vector2(130 if fmod(t, 3.0) < 1.5 else -130, 0), 1.0 / 60.0)
		t += 1.0 / 60.0


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_cursor_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
