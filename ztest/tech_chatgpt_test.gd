extends Node
## TECNOLOGÍA · CHATGPT (scripts/tech/boss_chatgpt.gd) in the real arena:
## loads, idles after the intro, each phase-1 attack runs and can hurt (bubbles, text_wall with a safe gap,
## regenerate swaps the pattern), overdrive ALUCINACIÓN once with 3 clones (clone hit = 0 damage, pops and
## comes back, never more than 3, the real one shows the cursor), two players, Esc / R after the overdrive
## leave nothing behind, win -> finale (error box) -> facts card with the real logo -> hub, time-to-kill
## with a scripted average DPS, and no write to user://progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_chatgpt_test.tscn
##        godot --path . res://ztest/tech_chatgpt_test.tscn -- frames   (windowed: JPGs to Claude outputs/tecnologia_t5/)
##        godot --path . res://ztest/tech_chatgpt_test.tscn -- gif      (windowed: PNG frames to ztest/frames_gif_*/,
##        then tools/frames_to_gif.py builds chatgpt_phase1.gif / chatgpt_overdrive.gif)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t5/"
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
	for c in get_tree().get_nodes_in_group("chatgpt_clone"):
		if c.visible:
			tops.append((c as Node2D).global_position.y - 215.0)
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
	ArenaScript.boss_kind = "chatgpt"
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
	await test_bubbles_hurt()
	await test_text_wall_gap()
	await test_regenerate_swaps()
	await test_overdrive_clones()
	await test_clone_hit_zero()
	await test_esc_after_overdrive()
	await test_retry_after_overdrive()
	await test_two_players()
	await test_win_finale_card_hub()
	await test_time_to_kill()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func shot_intro_card() -> void:
	ArenaScript.boss_kind = "chatgpt"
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
	_check("arena: chatgpt registered", ArenaScript.has_boss("chatgpt"))
	_check("arena: title card lines", ArenaScript.boss_cfg("chatgpt")["title"] == ["> CONECTANDO: CHATGPT", "¿En qué puedo ayudarte hoy?", "ULEAM · Biblioteca"])
	_check("arena: fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var boss := _boss()
	_check("boss: is a tech boss", boss.has_method("overdrive_title") and str(boss.call("kind")) == "chatgpt")
	_check("boss: idle after intro", str(boss.get("state")) in ["idle", "attack"])
	_check("boss: overdrive title", str(boss.call("overdrive_title")) == "ALUCINACIÓN")
	_check("boss: phase-1 attacks", boss.call("attacks", 1) == ["bubbles", "text_wall", "regenerate"])
	_check("hud: no ticks", (a.get("_boss_hud") as Node).call("phase_ticks") == [])
	_check("sprites: real art loaded", boss.call("has_art"))


## The boss never stands still: it repositions between two attacks.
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


func test_bubbles_hurt() -> void:
	var boss := _boss()
	var p := _player()
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(0, 260)
	boss.call("start_attack", "bubbles")
	var t := 0.0
	while _count("chatgpt_bubble") == 0 and t < 3.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check("bubbles: spawned", _count("chatgpt_bubble") >= 3)
	var b: Node2D = get_tree().get_nodes_in_group("chatgpt_bubble")[0]
	_check("bubbles: slower than a roll", float(b.get("speed")) < 330.0 * 0.6)
	var hp := int(p.get("hp"))
	p.global_position = b.global_position
	await get_tree().create_timer(0.3).timeout
	_check("bubbles: can hurt", int(p.get("hp")) < hp)
	await get_tree().create_timer(3.0).timeout


func test_text_wall_gap() -> void:
	var boss := _boss()
	var p := _player()
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	for n in get_tree().get_nodes_in_group("chatgpt_bubble") + get_tree().get_nodes_in_group("chatgpt_wall"):
		n.queue_free()
	await get_tree().process_frame
	boss.call("start_attack", "text_wall")
	var t := 0.0
	while _count("chatgpt_wall") == 0 and t < 3.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	_check("text_wall: spawned", _count("chatgpt_wall") == 1)
	var w: Node2D = get_tree().get_nodes_in_group("chatgpt_wall")[0]
	t = 0.0
	while not bool(w.get("active")) and t < 3.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	await _shot("2_phase1_text_wall")
	# in the gap: safe
	_ready_player(p)
	var hp := int(p.get("hp"))
	p.global_position = w.call("gap_point")
	for i in 6:
		await get_tree().physics_frame
		p.global_position = w.call("gap_point")
	_check("text_wall: the gap is safe", int(p.get("hp")) == hp)
	# on a bubble of the wall: hurt
	p.global_position = w.call("solid_point")
	await get_tree().create_timer(0.15).timeout
	_check("text_wall: the wall hurts", int(p.get("hp")) < hp)
	await get_tree().create_timer(3.0).timeout


func test_regenerate_swaps() -> void:
	var boss := _boss()
	var p := _player()
	_ready_player(p)
	p.set("invulnerable", true)
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	# out of the first pattern's reach, so there is something left to cancel
	p.global_position = (boss as Node2D).global_position + Vector2(0, 420)
	p.global_position.y = minf(p.global_position.y, 300.0)
	boss.call("start_attack", "regenerate")
	var t := 0.0
	var saw_icon := false
	while t < 6.0 and (boss.get("regen_log") as Array).size() < 2:
		saw_icon = saw_icon or _count("chatgpt_regen") > 0
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var log: Array = boss.get("regen_log")
	_check("regenerate: regen icon shown over the boss", saw_icon)
	_check("regenerate: replaced by another pattern", log.size() == 2 and log[0] != log[1])
	_check("regenerate: first pattern cancelled", int(boss.get("regen_cleared")) > 0)
	await get_tree().create_timer(3.0).timeout
	p.set("invulnerable", false)


func test_overdrive_clones() -> void:
	var boss := _boss()
	boss.set("hold_attacks", false)
	var half := int(floor(int(boss.get("max_hp")) * 0.5))
	_to_overdrive(boss)
	_check("overdrive: hp clamped to 50%", int(boss.get("hp")) == half)
	_check("overdrive: state", str(boss.get("state")) == "overdrive")
	_check("overdrive: od_ frames", str(boss.call("frame_name")).begins_with("od_"))
	await _wait_state_not(boss, "overdrive")
	_check("overdrive: fight resumes", str(boss.get("state")) in ["idle", "attack"])
	_check("overdrive: 3 clones", _count("chatgpt_clone") == 3)
	_check("overdrive: once", _phase_events == 1)
	_check("overdrive: the real one shows the cursor", bool(boss.call("cursor_tell")))
	var any_clone_cursor := false
	for c in get_tree().get_nodes_in_group("chatgpt_clone"):
		any_clone_cursor = any_clone_cursor or bool(c.call("cursor_tell"))
	_check("overdrive: clones show no cursor", not any_clone_cursor)
	var spots: Array = [(boss as Node2D).global_position]
	for c in get_tree().get_nodes_in_group("chatgpt_clone"):
		spots.append((c as Node2D).global_position)
	var apart := true
	for i in spots.size():
		for j in range(i + 1, spots.size()):
			apart = apart and (spots[i] as Vector2).distance_to(spots[j]) > 90.0
	_check("overdrive: clones spread out (not stacked)", apart)
	await get_tree().create_timer(0.8).timeout
	await _shot("3_overdrive_clones")


func test_clone_hit_zero() -> void:
	var boss := _boss()
	var hp := int(boss.get("hp"))
	var c: Node = get_tree().get_nodes_in_group("chatgpt_clone")[0]
	c.call("take_hit", 5, (c as Node2D).global_position + Vector2(0, 60))
	_check("clone: hit deals 0 to the boss", int(boss.get("hp")) == hp)
	_check("clone: pops into tokens", bool(c.get("popped")))
	var t := 0.0
	while bool(c.get("popped")) and t < 8.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_check("clone: comes back after a few seconds", not bool(c.get("popped")) and t >= 2.0)
	for i in 3:
		boss.call("_spawn_clones")
	_check("clone: never more than 3", _count("chatgpt_clone") == 3)


func test_esc_after_overdrive() -> void:
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc after overdrive -> hub", hub != null)
	_check("esc: no clones left", _count("chatgpt_clone") == 0)
	_check("esc: no bubbles/walls left", _count("chatgpt_bubble") + _count("chatgpt_wall") + _count("tech_helper") == 0)


func test_retry_after_overdrive() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.call("start_attack", "bubbles")
	await get_tree().create_timer(0.8).timeout
	_check("retry: clones present before R", _count("chatgpt_clone") == 3)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	a = await _wait_scene(ARENA)
	await get_tree().create_timer(1.0).timeout
	boss = a.get("boss") if a else null
	_check("retry: no clones/bubbles left", _count("chatgpt_clone") == 0 and _count("chatgpt_bubble") == 0)
	_check("retry: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


func test_two_players() -> void:
	var a := await _arena(true)
	var ps: Array = a.get("players")
	_check("two_players: two players", ps.size() == 2)
	if ps.size() < 2:
		return
	var boss: Node2D = a.get("boss")
	(ps[0] as Node2D).global_position = boss.global_position + Vector2(-200, 320)
	(ps[1] as Node2D).global_position = boss.global_position + Vector2(60, 160)
	_check("two_players: nearest", boss.call("target") == ps[1])
	ps[1].set("coop_ko", true)
	_check("two_players: skips the downed one", boss.call("target") == ps[0])
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.call("start_attack", "bubbles")
	await get_tree().create_timer(1.2).timeout
	var aimed := true
	for b in get_tree().get_nodes_in_group("chatgpt_bubble"):
		aimed = aimed and b.get("target") != ps[1]
	_check("two_players: bubbles home on the living one", aimed)
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	_check("two_players: overdrive with one down", _count("chatgpt_clone") == 3 and is_instance_valid(boss))
	ps[1].set("coop_ko", false)
	GameState.setup_coop(false)


func test_win_finale_card_hub() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.set("hp", 1)
	boss.call("take_hit", 5, (boss as Node2D).global_position + Vector2(0, 80))
	await get_tree().process_frame
	_check("win: no clones after the killing hit", _count("chatgpt_clone") == 0)
	var saw_fin := false
	var saw_error := false
	var t := 0.0
	var card: Node = null
	while card == null and t < 15.0:
		saw_fin = saw_fin or str(boss.call("frame_name")).begins_with("fin_")
		if not saw_error and _count("chatgpt_error") > 0:
			saw_error = true
			await get_tree().create_timer(0.5).timeout
			await _shot("4_finale_error_box")
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		card = a.get("_facts_card")
	_check("finale: fin_ frames", saw_fin)
	_check("finale: Something went wrong error box", saw_error)
	_check("facts card: shown", card != null)
	if card == null:
		return
	_check("facts card: real logo", card.get("_logo") != null)
	_check("facts card: chatgpt facts", card.get("facts") == TechData.facts("chatgpt"))
	_check("facts card: beaten in the session", bool(GameState.story_get("beaten_chatgpt", false)))
	await get_tree().create_timer(1.5).timeout
	await _shot("5_facts_card_logo")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts card -> hub", hub != null)
	if hub:
		await get_tree().create_timer(0.5).timeout
		_check("hub: chatgpt stand lit", bool((hub.get("stands") as Array)[0].get("beaten")))
		_check("hub: real logos on the stands", (hub.get("stands") as Array).all(func(s: Node) -> bool: return s.get("logo") != null))
		await get_tree().create_timer(1.0).timeout
		await _shot("6_hub_logos")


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
	while is_instance_valid(boss) and str(boss.get("state")) != "dead" and a.get("_facts_card") == null and t < 600.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()   # game seconds
		t += dt
		if t >= next and str(boss.get("state")) in ["idle", "attack"]:
			next = t + 1.0 / AVG_DPS
			boss.call("take_hit", 1, (boss as Node2D).global_position + Vector2(0, 80))
	# finale too (the time-to-kill run stops at the card)
	var t2 := 0.0
	while a.get("_facts_card") == null and t2 < 12.0:
		await get_tree().create_timer(0.1).timeout
		t2 += 0.1
	Engine.time_scale = 1.0
	_hud_watch = false
	print("HUD clearance: %d frames, %d above the HUD (worst %.0f px)" % [_hud_frames, _hud_bad, _hud_worst])
	_check("hud: boss and clones never drawn above the HUD bottom", _hud_frames > 100 and _hud_bad == 0)
	print("TTK chatgpt: %.0f s at %.1f DPS (max_hp %d)" % [t, AVG_DPS, int(boss.get("max_hp")) if is_instance_valid(boss) else -1])
	_check("ttk: 2-4 min for an average player", t >= 120.0 and t <= 240.0)


# --- GIF frames (windowed run with -- gif) -----------------------------------------------------

var _rec_on := false


## Saves the viewport (640x360) every 1/fps s into res://ztest/frames_gif_<name>/ for `secs` seconds.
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
	# phase 1: idle, bubbles, text wall
	var a := await _arena()
	var boss := _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
		(p as Node2D).global_position = Vector2(-120, 200)
	boss.set("hold_attacks", true)
	_record("phase1", 8.0)
	await get_tree().create_timer(1.4).timeout
	boss.call("start_attack", "bubbles")
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.9).timeout
	boss.set("hold_attacks", true)
	boss.call("start_attack", "text_wall")
	while _rec_on:
		await get_tree().create_timer(0.1).timeout
	# overdrive: split + clones moving + a shuffle
	a = await _arena()
	boss = _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
		(p as Node2D).global_position = Vector2(0, 220)
	boss.set("hold_attacks", true)
	_record("overdrive", 8.0)
	await get_tree().create_timer(0.3).timeout
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.set("hold_attacks", true)
	boss.set("_shuffle_t", 1.6)
	while _rec_on:
		await get_tree().create_timer(0.1).timeout


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_chatgpt_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
