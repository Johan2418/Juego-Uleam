extends Node
## TECNOLOGÍA · CLAUDE (scripts/tech/boss_claude.gd) in the real arena:
## loads, idles after the intro, moves between attacks, fan_rays (telegraphed fan, can hurt) and
## artifact_drop (shadow first, hurts on landing, stays as cover that stops rays, folds away), overdrive
## PENSANDO… once ("Thinking…" + crosshair at the predicted point before each volley; the aim lands ahead of
## a moving player and misses one that reverses), two players, Esc / R after the overdrive leave nothing
## behind, win -> farewell panel -> rays fold -> facts card with the real logo -> hub, HUD clearance,
## time-to-kill with a scripted average DPS, and no write to user://progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_claude_test.tscn
##        godot --path . res://ztest/tech_claude_test.tscn -- frames   (windowed: JPGs to Claude outputs/tecnologia_t6/)
##        godot --path . res://ztest/tech_claude_test.tscn -- gif      (windowed: PNG frames to ztest/frames_gif_*/,
##        then tools/frames_to_gif.py builds claude_phase1.gif / claude_overdrive.gif)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t6/"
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
	ArenaScript.boss_kind = "claude"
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
	await test_fan_rays()
	await test_artifact_drop_and_cover()
	await test_overdrive_thinking()
	await test_predict_aim()
	await test_esc_after_overdrive()
	await test_retry_after_overdrive()
	await test_two_players()
	await test_win_finale_card_hub()
	await test_time_to_kill()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func shot_intro_card() -> void:
	ArenaScript.boss_kind = "claude"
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
	_check("arena: claude registered", ArenaScript.has_boss("claude"))
	_check("arena: title card lines", ArenaScript.boss_cfg("claude")["title"] == ["> CONECTANDO: CLAUDE", "Pensemos esto paso a paso.", "ULEAM · Plaza central"])
	_check("arena: fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var boss := _boss()
	_check("boss: is a tech boss", boss.has_method("overdrive_title") and str(boss.call("kind")) == "claude")
	_check("boss: idle after intro", str(boss.get("state")) in ["idle", "attack"])
	_check("boss: overdrive title", str(boss.call("overdrive_title")) == "PENSANDO…")
	_check("boss: phase-1 attacks", boss.call("attacks", 1) == ["fan_rays", "artifact_drop"])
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
	for g in ["claude_ray", "claude_panel", "claude_marker", "claude_thinking"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	await get_tree().process_frame


func _script_boss(boss: Node) -> void:
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("hold_attacks", true)
	await _clear_hazards()


func test_fan_rays() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(0, 320)
	boss.call("start_attack", "fan_rays")
	await get_tree().create_timer(0.35).timeout
	_check("fan_rays: telegraph before the rays", _count("claude_ray") == 0 and float(boss.get("glow")) > 0.2)
	await _shot("2_phase1_fan_telegraph")
	var t := 0.0
	while _count("claude_ray") == 0 and t < 3.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	_check("fan_rays: a fan of 5 rays", _count("claude_ray") == 5)
	var r: Node2D = get_tree().get_nodes_in_group("claude_ray")[2]
	var hp := int(p.get("hp"))
	var d: Vector2 = r.get("dir")
	p.global_position = r.global_position + d * 60.0 + Vector2(0, 20)
	await get_tree().create_timer(0.3).timeout
	_check("fan_rays: can hurt", int(p.get("hp")) < hp)
	await get_tree().create_timer(2.5).timeout


func test_artifact_drop_and_cover() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	_ready_player(p)
	p.global_position = (boss as Node2D).global_position + Vector2(40, 300)
	var hp := int(p.get("hp"))
	boss.call("start_attack", "artifact_drop")
	var t := 0.0
	while _count("claude_panel") == 0 and t < 3.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
	_check("artifact_drop: 3 panels", _count("claude_panel") == 3)
	var first: Node2D = get_tree().get_nodes_in_group("claude_panel")[0]
	_check("artifact_drop: shadow first (not landed yet)", not bool(first.get("landed")))
	# stand under the first one until it lands
	t = 0.0
	while not bool(first.get("landed")) and t < 3.0:
		_ready_player(p)
		p.set("hp", hp)
		p.global_position = first.global_position
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await get_tree().create_timer(0.1).timeout
	_check("artifact_drop: hurts on landing", int(p.get("hp")) < hp)
	await _shot("2b_phase1_panels")
	_check("artifact_drop: stays as cover", first.is_in_group("claude_cover"))
	# cover: a ray aimed at a player standing behind the panel stops at the panel
	_ready_player(p)
	hp = int(p.get("hp"))
	p.global_position = first.global_position + Vector2(0, 90)
	var ray = load("res://scripts/tech/boss_claude_fx.gd").Ray.new()
	ray.boss = boss
	ray.dir = Vector2.DOWN
	boss.call("spawn_helper", ray, first.global_position + Vector2(0, -260))
	await get_tree().create_timer(1.0).timeout
	_check("cover: the panel stops the ray", int(p.get("hp")) == hp and not is_instance_valid(ray))
	# no cover: the same ray hits
	await _clear_hazards()
	var ray2 = load("res://scripts/tech/boss_claude_fx.gd").Ray.new()
	ray2.boss = boss
	ray2.dir = Vector2.DOWN
	boss.call("spawn_helper", ray2, p.global_position + Vector2(0, -260))
	await get_tree().create_timer(1.0).timeout
	_check("cover: without a panel the ray hits", int(p.get("hp")) < hp)
	# panels fold away after a few seconds
	boss.call("start_attack", "artifact_drop")
	await get_tree().create_timer(6.5).timeout
	_check("artifact_drop: panels fold away", _count("claude_panel") == 0)


func test_overdrive_thinking() -> void:
	var boss := _boss()
	boss.set("hold_attacks", false)
	var half := int(floor(int(boss.get("max_hp")) * 0.5))
	_to_overdrive(boss)
	_check("overdrive: hp clamped to 50%", int(boss.get("hp")) == half)
	_check("overdrive: state", str(boss.get("state")) == "overdrive")
	await get_tree().create_timer(0.1).timeout
	_check("overdrive: od_ frames", str(boss.call("frame_name")).begins_with("od_"))
	await _wait_state_not(boss, "overdrive")
	_check("overdrive: fight resumes", str(boss.get("state")) in ["idle", "attack"])
	_check("overdrive: once", _phase_events == 1)
	_check("overdrive: phase-2 attacks", boss.call("attacks", 2) == ["predict_volley", "fan_rays", "artifact_drop"])
	await _script_boss(boss)
	await get_tree().create_timer(0.3).timeout
	_check("overdrive: phase-2 idle uses od_idle", str(boss.call("frame_name")).begins_with("od_idle") or _moving_boss(boss))
	boss.call("start_attack", "predict_volley")
	var t := 0.0
	var saw_think := false
	var saw_marker := false
	var think_before_marker := false
	while t < 3.0 and _count("claude_ray") == 0:
		if _count("claude_thinking") > 0:
			saw_think = true
		if _count("claude_marker") > 0 and not saw_marker:
			saw_marker = true
			think_before_marker = saw_think
			await _shot("3_overdrive_thinking_marker")
		await get_tree().create_timer(0.03).timeout
		t += 0.03
	_check("overdrive: Thinking… before the volley", saw_think)
	_check("overdrive: crosshair at the predicted point before firing", saw_marker and think_before_marker)
	await get_tree().create_timer(1.5).timeout


func _moving_boss(boss: Node) -> bool:
	return bool(boss.call("_moving"))


## Moves the player at `v` px/s every physics frame for `secs` (scripted movement, like walking).
func _walk(p: Node2D, v: Vector2, secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().physics_frame
		var dt := 1.0 / 60.0
		p.global_position += v * dt
		t += dt


func test_predict_aim() -> void:
	var boss := _boss()
	var p := _player()
	await _script_boss(boss)
	var start := (boss as Node2D).global_position + Vector2(-140, 320)
	# 1. the prediction is ahead of a moving player
	_ready_player(p)
	p.global_position = start
	await _walk(p, Vector2(150, 0), 0.4)
	var pred: Vector2 = boss.call("predict", p)
	_check("predict: aims ahead of a moving player (%.0f px)" % (pred.x - p.global_position.x), pred.x > p.global_position.x + 60.0)
	# 2. a player who keeps going is hit
	_ready_player(p)
	p.global_position = start
	var hp := int(p.get("hp"))
	boss.call("start_attack", "predict_volley")
	var t := 0.0
	while t < 3.2 and int(p.get("hp")) == hp:
		await _walk(p, Vector2(150, 0), 1.0 / 60.0)
		t += 1.0 / 60.0
	_check("predict: hits a player who keeps moving", int(p.get("hp")) < hp)
	await get_tree().create_timer(1.2).timeout
	await _script_boss(boss)
	# 3. a player who reverses when the crosshair shows is missed
	_ready_player(p)
	p.global_position = start
	hp = int(p.get("hp"))
	boss.call("start_attack", "predict_volley")
	t = 0.0
	var reversed := false
	while t < 3.2:
		if not reversed and _count("claude_marker") > 0:
			reversed = true
		await _walk(p, Vector2(-170 if reversed else 150, 0), 1.0 / 60.0)
		t += 1.0 / 60.0
	_check("predict: misses a player who reverses late", reversed and int(p.get("hp")) == hp)


func test_esc_after_overdrive() -> void:
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc after overdrive -> hub", hub != null)
	_check("esc: nothing left behind", _count("claude_ray") + _count("claude_panel") + _count("claude_marker") + _count("claude_thinking") + _count("tech_helper") == 0)


func test_retry_after_overdrive() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.call("start_attack", "artifact_drop")
	await get_tree().create_timer(1.2).timeout
	_check("retry: panels present before R", _count("claude_panel") > 0)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	a = await _wait_scene(ARENA)
	await get_tree().create_timer(1.0).timeout
	boss = a.get("boss") if a else null
	_check("retry: nothing left behind", _count("claude_panel") + _count("claude_ray") + _count("claude_marker") == 0)
	_check("retry: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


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
	boss.call("start_attack", "predict_volley")
	await get_tree().create_timer(1.3).timeout
	var aim: Vector2 = boss.get("last_aim")
	_check("two_players: predicts the living one", aim != Vector2.INF and aim.distance_to((ps[0] as Node2D).global_position) < aim.distance_to((ps[1] as Node2D).global_position))
	await get_tree().create_timer(1.0).timeout
	_check("two_players: no crash with one down", is_instance_valid(boss))
	ps[1].set("coop_ko", false)
	GameState.setup_coop(false)


func test_win_finale_card_hub() -> void:
	var a := await _arena()
	var boss := _boss()
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.call("start_attack", "artifact_drop")
	await get_tree().create_timer(0.6).timeout
	boss.set("hp", 1)
	boss.call("take_hit", 5, (boss as Node2D).global_position + Vector2(0, 80))
	await get_tree().process_frame
	_check("win: hazards cleared on the killing hit", _count("claude_panel") + _count("claude_ray") == 0)
	var saw := {}
	var shot_fw := false
	var t := 0.0
	var card: Node = null
	while card == null and t < 15.0:
		var f := str(boss.call("frame_name"))
		if f.begins_with("fin_"):
			saw[f] = true
		if not shot_fw and _count("claude_farewell") > 0:
			shot_fw = true
			await get_tree().create_timer(1.6).timeout
			await _shot("4_finale_farewell")
		await get_tree().create_timer(0.1).timeout
		t += 0.1
		card = a.get("_facts_card")
	_check("finale: fin_0 -> fin_1 -> fin_2", saw.has("fin_0") and saw.has("fin_1") and saw.has("fin_2"))
	_check("finale: farewell panel", shot_fw)
	_check("facts card: shown", card != null)
	if card == null:
		return
	_check("facts card: real logo", card.get("_logo") != null)
	_check("facts card: claude facts", card.get("facts") == TechData.facts("claude"))
	_check("facts card: beaten in the session", bool(GameState.story_get("beaten_claude", false)))
	await get_tree().create_timer(1.5).timeout
	await _shot("5_facts_card_logo")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts card -> hub", hub != null)
	if hub:
		await get_tree().create_timer(0.5).timeout
		_check("hub: claude stand lit", bool((hub.get("stands") as Array)[1].get("beaten")))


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
	_check("hud: boss never drawn above the HUD bottom", _hud_frames > 100 and _hud_bad == 0)
	print("TTK claude: %.0f s at %.1f DPS (max_hp %d)" % [t, AVG_DPS, int(boss.get("max_hp")) if is_instance_valid(boss) else -1])
	_check("ttk: 2-4 min for an average player", t >= 120.0 and t <= 240.0)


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
	# phase 1: idle, fan rays, artifact panels
	var a := await _arena()
	var boss := _boss()
	for p in a.get("players"):
		p.set("invulnerable", true)
		(p as Node2D).global_position = Vector2(-120, 230)
	boss.set("hold_attacks", true)
	_record("phase1", 8.0)
	await get_tree().create_timer(1.2).timeout
	boss.call("start_attack", "fan_rays")
	await _wait_state_not(boss, "attack")
	await get_tree().create_timer(0.8).timeout
	boss.call("start_attack", "artifact_drop")
	while _rec_on:
		await get_tree().create_timer(0.1).timeout
	# overdrive: PENSANDO… then a predictive volley at a moving player
	a = await _arena()
	boss = _boss()
	var pl: Node2D = a.get("players")[0]
	pl.set("invulnerable", true)
	pl.global_position = Vector2(-200, 230)
	boss.set("hold_attacks", true)
	_record("overdrive", 8.0)
	await get_tree().create_timer(0.3).timeout
	_to_overdrive(boss)
	await _wait_state_not(boss, "overdrive")
	boss.call("start_attack", "predict_volley")
	var t := 0.0
	while _rec_on:
		await _walk(pl, Vector2(140 if fmod(t, 3.0) < 1.5 else -140, 0), 1.0 / 60.0)
		t += 1.0 / 60.0
		if str(boss.get("state")) == "idle" and t > 2.0:
			boss.call("start_attack", "predict_volley")


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_claude_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
