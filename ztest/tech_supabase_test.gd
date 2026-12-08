extends Node
## TECNOLOGÍA · SUPABASE (scripts/tech/boss_supabase.gd) in the real arena:
## loads, idles after the intro, stomps to a new spot between attacks, table_walls (telegraphed maze that
## always leaves a reachable exit — flood fill from the player — hurts whoever is under a landing block,
## crumbles), row_slide (only the flashed lanes hurt), realtime_bolts (marked points, then strikes),
## ROW LEVEL SECURITY once (shield ring; open side hurts, shielded side is blocked, judged per player; the ring
## reverses in a long run), shield and walls removed on Esc / R / defeat / victory, two players,
## win -> DROP TABLE -> facts card -> hub, HUD clearance, time-to-kill, no write to progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_supabase_test.tscn
##        godot --path . res://ztest/tech_supabase_test.tscn -- frames   (windowed: JPGs to Claude outputs/tecnologia_t9/)
##        godot --path . res://ztest/tech_supabase_test.tscn -- gif      (windowed: PNG frames to ztest/frames_gif_*/,
##        then tools/frames_to_gif.py builds supabase_phase1.gif / supabase_overdrive.gif)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t9/"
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
	ArenaScript.boss_kind = "supabase"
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
	await test_table_walls()
	await test_row_slide()
	await test_realtime_bolts()
	await test_overdrive_rls()
	await test_ring_reverses()
	await test_esc_after_overdrive()
	await test_retry_after_overdrive()
	await test_defeat_removes_shield()
	await test_two_players()
	await test_win_finale_card_hub()
	await test_time_to_kill()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func shot_intro_card() -> void:
	ArenaScript.boss_kind = "supabase"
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
	_check("arena: supabase registered", ArenaScript.has_boss("supabase"))
	_check("arena: title card lines", ArenaScript.boss_cfg("supabase")["title"] == ["> CONECTANDO: SUPABASE", "Postgres con superpoderes.", "ULEAM · Cuarto de servidores"])
	_check("arena: fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var boss := _boss()
	_check("boss: is a tech boss", boss.has_method("overdrive_title") and str(boss.call("kind")) == "supabase")
	_check("boss: idle after intro", str(boss.get("state")) in ["idle", "attack"])
	_check("boss: overdrive title", str(boss.call("overdrive_title")) == "ROW LEVEL SECURITY")
	_check("boss: phase-1 attacks", boss.call("attacks", 1) == ["table_walls", "row_slide", "realtime_bolts"])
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
	for g in ["supabase_wall", "supabase_rows", "supabase_bolts"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	await get_tree().process_frame


func _script_boss(boss: Node) -> void:
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	await _clear_hazards()


## The test's own flood fill over a maze (cells relative to `origin`, step = cell size).
func _reachable(cells: Array, origin: Vector2, step: float) -> bool:
	var blocked := {}
	for c in cells:
		var k := Vector2i(roundi(((c as Vector2) - origin).x / step), roundi(((c as Vector2) - origin).y / step))
		blocked[k] = true
	var seen := {Vector2i.ZERO: true}
	var q: Array = [Vector2i.ZERO]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		if maxi(absi(c.x), absi(c.y)) >= 4:
			return true
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and not blocked.has(n):
				seen[n] = true
				q.append(n)
	return false


func test_table_walls() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	# many generated mazes (also near the walls of the arena): always a reachable exit
	var ar: Rect2 = ArenaScript.ARENA
	var all_ok := true
	for i in 40:
		var pos := Vector2(randf_range(ar.position.x + 30.0, ar.end.x - 30.0), randf_range(ar.position.y + 150.0, ar.end.y - 20.0))
		var c: Vector2 = boss.call("maze_center", pos)
		var cells: Array = boss.call("maze_cells", c, 1)
		all_ok = all_ok and cells.size() >= 14 and _reachable(cells, c, 64.0)
	_check("table_walls: 40 mazes (also at the edges), whole and each with a reachable exit (flood fill)", all_ok)
	# a live one
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(40, 230)
	var hp := int(p.get("hp"))
	boss.call("start_attack", "table_walls")
	var t := 0.0
	while _count("supabase_wall") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var mz: Node = get_tree().get_nodes_in_group("supabase_wall")[0]
	var cells2: Array = mz.get("cells")
	_check("table_walls: live maze has a reachable exit from the player", _reachable(cells2, mz.get_meta("origin"), 64.0))
	_check("table_walls: telegraph first (not solid yet)", not bool(mz.get("solid")))
	await get_tree().create_timer(0.6).timeout
	await _shot("2_phase1_table_walls_build")
	t = 0.0
	while not bool(mz.get("solid")) and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	_check("table_walls: player at the centre is not hurt by the walls", int(p.get("hp")) == hp)
	await get_tree().create_timer(0.3).timeout
	await _shot("2b_phase1_table_maze")
	# a block landing on a player hurts
	await _wait_state_not(boss, "attack")
	await _script_boss(boss)
	_ready_player(p)
	boss.call("start_attack", "table_walls")
	t = 0.0
	while _count("supabase_wall") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	mz = get_tree().get_nodes_in_group("supabase_wall")[0]
	var cell0: Vector2 = (mz.get("cells") as Array)[0]
	hp = int(p.get("hp"))
	t = 0.0
	while not bool(mz.get("solid")) and t < 2.0:
		p.global_position = cell0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await get_tree().create_timer(0.1).timeout
	_check("table_walls: a landing block hurts whoever is under it", int(p.get("hp")) < hp)
	t = 0.0
	while is_instance_valid(mz) and t < 6.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check("table_walls: crumble after a few seconds (%.1f s)" % t, not is_instance_valid(mz))
	await _wait_state_not(boss, "attack")


func test_row_slide() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(0, 240)
	boss.call("start_attack", "row_slide")
	var t := 0.0
	while _count("supabase_rows") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var rows: Node = get_tree().get_nodes_in_group("supabase_rows")[0]
	var lanes: Array = rows.get("lanes")
	_check("row_slide: lanes flashed", lanes.size() >= 2)
	await get_tree().create_timer(0.3).timeout
	await _shot("2c_phase1_row_lanes")
	# a row that is not flashed is safe
	var safe_y := float(lanes[0][0]) + 65.0
	for l in lanes:
		if absf(safe_y - float(l[0])) < 50.0:
			safe_y = float(lanes[0][0]) - 65.0
	var hp := int(p.get("hp"))
	t = 0.0
	while is_instance_valid(rows) and t < 3.0:
		p.global_position.y = safe_y
		await get_tree().physics_frame
		t += 1.0 / 60.0
	var safe_ok := true
	for l in lanes:
		safe_ok = safe_ok and absf(safe_y - float(l[0])) >= 50.0
	_check("row_slide: outside the flashed lanes is safe", safe_ok and int(p.get("hp")) == hp)
	await _wait_state_not(boss, "attack")
	# inside a flashed lane: hurt
	await _script_boss(boss)
	_ready_player(p)
	boss.call("start_attack", "row_slide")
	t = 0.0
	while _count("supabase_rows") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	rows = get_tree().get_nodes_in_group("supabase_rows")[0]
	var ly: float = (rows.get("lanes") as Array)[0][0]
	hp = int(p.get("hp"))
	t = 0.0
	while is_instance_valid(rows) and int(p.get("hp")) == hp and t < 3.0:
		p.global_position.y = ly
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("row_slide: a flashed lane hurts", int(p.get("hp")) < hp)
	await _wait_state_not(boss, "attack")


func test_realtime_bolts() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(-60, 240)
	var hp := int(p.get("hp"))
	boss.call("start_attack", "realtime_bolts")
	var t := 0.0
	while _count("supabase_bolts") == 0 and t < 2.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	var b: Node = get_tree().get_nodes_in_group("supabase_bolts")[0]
	_check("bolts: marked points first", (b.get("points") as Array).size() == 5 and int(p.get("hp")) == hp)
	var q0: Vector2 = (b.get("points") as Array)[0]
	t = 0.0
	while is_instance_valid(b) and int(p.get("hp")) == hp and t < 3.0:
		p.global_position = q0
		if t > 0.5 and t < 0.6:
			await _shot("2d_phase1_bolts")
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check("bolts: a strike on a marked point hurts", int(p.get("hp")) < hp)
	await _wait_state_not(boss, "attack")


func _opposite(boss: Node) -> Vector2:
	var op: Vector2 = boss.call("open_point")
	return (boss as Node2D).global_position * 2.0 - op + Vector2(0, -80)


func test_overdrive_rls() -> void:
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
	_check("overdrive: shield ring", _count("supabase_shield") == 1)
	await _script_boss(boss)
	var hp := int(boss.get("hp"))
	boss.call("take_hit", 2, boss.call("open_point"))
	_check("rls: the open side takes damage", int(boss.get("hp")) < hp)
	await get_tree().create_timer(0.3).timeout
	hp = int(boss.get("hp"))
	var bl := int(boss.get("blocked_hits"))
	boss.call("take_hit", 2, _opposite(boss))
	_check("rls: the shielded side deals 0 (blocked)", int(boss.get("hp")) == hp and int(boss.get("blocked_hits")) == bl + 1)
	await get_tree().create_timer(0.1).timeout
	await _shot("3_overdrive_rls_blocked")


func test_ring_reverses() -> void:
	var boss := _boss()
	var sh: Node = get_tree().get_nodes_in_group("supabase_shield")[0]
	var r0 := int(sh.get("reversals"))
	var s0 := float(sh.get("spin"))
	Engine.time_scale = 4.0
	var t := 0.0
	while int(sh.get("reversals")) == r0 and t < 4.0:
		await get_tree().create_timer(0.1, true, false, true).timeout
		t += 0.1
	Engine.time_scale = 1.0
	_check("rls: the ring reverses in a long run", int(sh.get("reversals")) > r0 and signf(float(sh.get("spin"))) != signf(s0))


func test_esc_after_overdrive() -> void:
	var boss := _boss()
	boss.call("start_attack", "table_walls")
	await get_tree().create_timer(0.4).timeout
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc after overdrive -> hub", hub != null)
	_check("esc: shield and walls gone", _count("supabase_shield") + _count("supabase_wall") + _count("supabase_rows") + _count("supabase_bolts") + _count("tech_helper") == 0)


func test_retry_after_overdrive() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	_check("retry: shield present before R", _count("supabase_shield") == 1)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	a = await _wait_scene(ARENA)
	await get_tree().create_timer(1.0).timeout
	boss = a.get("boss") if a else null
	_check("retry: shield gone", _count("supabase_shield") + _count("supabase_wall") == 0)
	_check("retry: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


func test_defeat_removes_shield() -> void:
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
	_check("defeat: shield and walls gone", _count("supabase_shield") + _count("supabase_wall") == 0)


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
	ps[1].set("coop_ko", false)
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	await _script_boss(boss)
	# player A on the open side, player B on the shielded side: each judged by its own angle
	(ps[0] as Node2D).global_position = boss.call("open_point")
	(ps[1] as Node2D).global_position = _opposite(boss)
	var hp := int(boss.get("hp"))
	boss.call("take_hit", 1, (ps[0] as Node2D).global_position)
	var after_a := int(boss.get("hp"))
	boss.call("take_hit", 1, (ps[1] as Node2D).global_position)
	var after_b := int(boss.get("hp"))
	_check("two_players: RLS judged per player (A hits %d -> %d, B blocked %d)" % [hp, after_a, after_b], after_a < hp and after_b == after_a)
	GameState.setup_coop(false)


func test_win_finale_card_hub() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.call("start_attack", "table_walls")
	await get_tree().create_timer(0.6).timeout
	boss.set("hp", 1)
	boss.call("take_hit", 5, boss.call("open_point"))
	await get_tree().process_frame
	_check("win: shield and walls gone on the killing hit", _count("supabase_shield") + _count("supabase_wall") == 0)
	var saw := {}
	var shot_drop := false
	var t := 0.0
	var card: Node = null
	while card == null and t < 15.0:
		var f := str(boss.call("frame_name"))
		if f.begins_with("fin_"):
			saw[f] = true
		if not shot_drop and _count("supabase_drop") > 0:
			shot_drop = true
			await get_tree().create_timer(2.9).timeout
			await _shot("4_finale_drop_table")
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		card = a.get("_facts_card")
	_check("finale: fin_0 -> fin_1 -> fin_2", saw.has("fin_0") and saw.has("fin_1") and saw.has("fin_2"))
	_check("finale: DROP TABLE", shot_drop)
	_check("facts card: shown", card != null)
	if card == null:
		return
	_check("facts card: real logo", card.get("_logo") != null)
	_check("facts card: supabase facts", card.get("facts") == TechData.facts("supabase"))
	_check("facts card: beaten in the session", bool(GameState.story_get("beaten_supabase", false)))
	await get_tree().create_timer(1.5).timeout
	await _shot("5_facts_card_logo")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts card -> hub", hub != null)
	if hub:
		await get_tree().create_timer(0.5).timeout
		_check("hub: supabase stand lit", bool((hub.get("stands") as Array)[4].get("beaten")))


## Time-to-kill with a scripted average player (AVG_DPS) who hits from the open side in phase 2.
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
			boss.call("take_hit", 1, boss.call("open_point"))
	var t2 := 0.0
	while a.get("_facts_card") == null and t2 < 12.0:
		await get_tree().create_timer(0.1).timeout
		t2 += 0.1
	Engine.time_scale = 1.0
	_hud_watch = false
	print("HUD clearance: %d frames, %d above the HUD (worst %.0f px)" % [_hud_frames, _hud_bad, _hud_worst])
	_check("hud: boss never drawn above the HUD bottom", _hud_frames > 100 and _hud_bad == 0)
	print("TTK supabase: %.0f s at %.1f DPS (max_hp %d)" % [t, AVG_DPS, int(boss.get("max_hp")) if is_instance_valid(boss) else -1])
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
	# phase 1: stomp walk, table walls, row slide, bolts
	var a := await _arena()
	var boss := _boss()
	var pl: Node2D = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(-80, 230)
	boss.set("hold_attacks", true)
	_record("phase1", 8.0)
	await get_tree().create_timer(0.3).timeout
	for atk in ["table_walls", "row_slide", "realtime_bolts"]:
		boss.call("start_attack", atk)
		await _wait_state_not(boss, "attack")
		await get_tree().create_timer(0.2).timeout
	while _rec_on:
		await get_tree().create_timer(0.1).timeout
	# overdrive: the ring forms, rotates, blocks a hit from the shielded side, takes one from the open side
	a = await _arena()
	boss = _boss()
	pl = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(-160, 240)
	boss.set("hold_attacks", true)
	_record("overdrive", 8.0)
	await get_tree().create_timer(0.3).timeout
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	var t := 0.0
	while _rec_on:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
		if is_instance_valid(boss) and str(boss.get("state")) == "idle":
			boss.call("take_hit", 1, _opposite(boss) if int(t * 2.0) % 2 == 0 else boss.call("open_point"))


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_supabase_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
