extends Node
## Shared tech boss base (scripts/tech/tech_boss.gd) with ztest/tech_dummy_boss.gd inside the real arena:
## HUD without ticks, one overdrive at 50% (not skippable, locked, once), cleanup on retry/Esc/defeat/victory,
## nearest living player, facts card -> hub, and no write to user://progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_base_test.tscn
##        godot --path . res://ztest/tech_base_test.tscn -- frames   (windowed: 2 JPGs to Claude outputs/tecnologia_t4/)
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const BossHud := preload("res://scripts/combat/boss_hud.gd")
const ArenaFx := preload("res://scripts/combat/boss_arena_fx.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const Dummy := preload("res://ztest/tech_dummy_boss.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const HUB_SCRIPT := "res://scripts/tech/tech_hub.gd"
const SHOTS := "C:/Users/leopo/Documents/Juegos/Godot/prototipo/Claude outputs/tecnologia_t4/"
var capture := false
var _res: Array = []
var _guard: Dictionary = {}
var _phase_events := 0


func _ready() -> void:
	capture = Array(OS.get_cmdline_user_args()).has("frames")
	_guard = SaveGuard.take()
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
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg(SHOTS + name + ".jpg", 0.9)
		print("shot " + SHOTS + name + ".jpg")


func _save_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(GameState.PROGRESS_PATH):
		return "<none>".to_utf8_buffer()
	return FileAccess.get_file_as_bytes(GameState.PROGRESS_PATH)


func _helpers() -> int:
	return get_tree().get_nodes_in_group("tech_helper").size()


## Loads the arena with the dummy and waits until the fight runs. Returns the arena.
func _arena(coop: bool = false) -> Node:
	ArenaScript.test_bosses["tech_dummy"] = {
		"script": "res://ztest/tech_dummy_boss.gd", "name": "DUMMY",
		"title": ["> test: DUMMY", "Muñeco de pruebas", "ztest"], "win": "> OK", "floor": "auditorio",
	}
	ArenaScript.boss_kind = "tech_dummy"
	ArenaScript.story = false
	ArenaScript.retry = true
	ArenaScript.return_scene = HUB
	GameState.setup_coop(coop, -1, 0)
	get_tree().change_scene_to_file(ARENA)
	await get_tree().create_timer(0.3).timeout
	var a := await _wait_scene(ARENA)
	if a == null:
		return null
	var t := 0.0
	while not bool(a.get("_fighting")) and t < 10.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_phase_events = 0
	(a.get("boss") as Node).connect("phase_changed", func(_p: int, _t: String) -> void: _phase_events += 1)
	return a


## Brings the dummy into its overdrive with one big hit from 55% HP.
func _to_overdrive(boss: Node) -> void:
	boss.set("hp", int(int(boss.get("max_hp")) * 0.55))
	boss.set("state", "idle")
	boss.call("take_hit", 999, (boss as Node2D).global_position + Vector2(0, 80))


func _run() -> void:
	GameState.mode = "tecnologia"
	GameState.tech_reset()
	var before := _save_bytes()
	await test_no_phase_ticks()
	test_old_hud_ticks_unchanged()
	await test_overdrive_not_skipped_and_locked()
	await test_overdrive_once()
	test_caos_backdrop_from_phase_2()
	await test_reset_after_overdrive()
	await test_cleanup_on_esc()
	await test_cleanup_on_defeat()
	await test_two_players()
	await test_facts_card_then_hub()
	await test_facts_card_esc()
	await test_hub_spawns_at_stand()
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_check("dummy not in the hub order", not TechData.ORDER.has("tech_dummy") and not TechData.INFO.has("tech_dummy"))
	_finish()


func test_no_phase_ticks() -> void:
	var a := await _arena()
	_check("arena: dummy fight running", a != null and bool(a.get("_fighting")))
	if a == null:
		return
	var hud: Node = a.get("_boss_hud")
	_check("no_phase_ticks: tech HUD ticks []", hud.call("phase_ticks") == [])
	_check("no_phase_ticks: legacy bar ticks []", BossHud.ticks_for(a.get("boss")) == [])
	_check("tech HUD shows the boss name", str(hud.get("title")) == "DUMMY")
	var boss: Node = a.get("boss")
	boss.call("take_hit", 20, (boss as Node2D).global_position + Vector2(0, 80))
	await _shot("1_dummy_fight_hud_no_ticks")


func test_old_hud_ticks_unchanged() -> void:
	_check("old_hud_ticks: leak [0.6, 0.3]", BossHud.make("leak", null).call("phase_ticks") == [0.6, 0.3])
	_check("old_hud_ticks: kp [0.6, 0.3]", BossHud.make("kp", null).call("phase_ticks") == [0.6, 0.3])
	_check("old_hud_ticks: legacy bar kp", BossHud.ticks_for(null) == [0.6, 0.3])


func test_overdrive_not_skipped_and_locked() -> void:
	var a := get_tree().current_scene
	var boss: Node = a.get("boss")
	var half := int(floor(int(boss.get("max_hp")) * 0.5))
	_to_overdrive(boss)
	_check("overdrive_not_skipped: hp clamped to 50%", int(boss.get("hp")) == half)
	_check("overdrive_not_skipped: state overdrive", str(boss.get("state")) == "overdrive")
	_check("overdrive_not_skipped: phase 2 emitted", _phase_events == 1 and int(boss.get("phase")) == 2)
	await get_tree().create_timer(0.2).timeout
	boss.call("take_hit", 30, (boss as Node2D).global_position)
	_check("locked_during_overdrive: no damage dealt", int(boss.get("hp")) == half)
	var p: Node = a.get("players")[0]
	var php := int(p.get("hp"))
	boss.call("hurt_player", 3, (boss as Node2D).global_position)
	_check("locked_during_overdrive: no damage taken", int(p.get("hp")) == php)
	_check("locked_during_overdrive: player input locked", not p.is_physics_processing())
	boss.call("debug_next_phase")
	_check("locked_during_overdrive: F2 ignored", _phase_events == 1 and str(boss.get("state")) == "overdrive")
	# the boss may first glide below the HUD (tech_boss _stage_for) before the cinematic spawns it
	var tw := 0.0
	while _helpers() == 0 and tw < 1.5:
		await get_tree().create_timer(0.05).timeout
		tw += 0.05
	_check("overdrive: helper spawned", _helpers() == 1)


func test_overdrive_once() -> void:
	var a := get_tree().current_scene
	var boss: Node = a.get("boss")
	var t := 0.0
	while str(boss.get("state")) == "overdrive" and t < 5.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	_check("overdrive_once: fight resumes", str(boss.get("state")) in ["idle", "attack"])
	var p: Node = a.get("players")[0]
	_check("overdrive_once: player unlocked", p.is_physics_processing())
	_check("overdrive_once: flag set", bool(boss.get("overdrive_done")))
	boss.call("take_hit", 20, (boss as Node2D).global_position + Vector2(0, 80))
	boss.call("take_hit", 15, (boss as Node2D).global_position + Vector2(0, 80))
	_check("overdrive_once: no second event", _phase_events == 1)
	_check("overdrive_once: phase 2 attacks", boss.call("attacks", int(boss.get("phase"))) == ["poke2"])
	_check("music_variant p2", str(boss.call("music_variant", "p2")) in ["", "p2"])


func test_caos_backdrop_from_phase_2() -> void:
	var bd = ArenaFx.Backdrop.new()
	bd.kind = "kp"
	bd.arena = ArenaScript.ARENA
	bd.caos_phase = 2
	add_child(bd)
	bd.call("set_phase", 2)
	_check("caos backdrop: tech kinds switch at phase 2", bd.get("_b") != null and bd.call("caos_pending"))
	bd.queue_free()
	var bd2 = ArenaFx.Backdrop.new()
	bd2.kind = "kp"
	bd2.arena = ArenaScript.ARENA
	add_child(bd2)
	bd2.call("set_phase", 2)
	_check("caos backdrop: old bosses still at phase 3", not bd2.call("caos_pending"))
	bd2.queue_free()


func test_reset_after_overdrive() -> void:
	var calls: int = Dummy.cleanup_calls
	_check("retry: helper alive before retry", _helpers() == 1)
	get_tree().reload_current_scene()
	await get_tree().create_timer(0.4).timeout
	var a := await _wait_scene(ARENA)
	await get_tree().create_timer(0.6).timeout
	_check("reset_after_overdrive: cleanup on retry", Dummy.cleanup_calls > calls)
	_check("reset_after_overdrive: no helpers left", _helpers() == 0)
	var boss: Node = a.get("boss") if a else null
	_check("reset_after_overdrive: fresh boss", boss != null and not bool(boss.get("overdrive_done")) and int(boss.get("phase")) == 1)


func test_cleanup_on_esc() -> void:
	var a := await _arena()
	var boss: Node = a.get("boss")
	_to_overdrive(boss)
	await get_tree().create_timer(0.3).timeout
	var calls: int = Dummy.cleanup_calls
	await _key(KEY_ESCAPE)   # during the cinematic
	var hub := await _wait_scene(HUB, 8.0)
	_check("esc during overdrive -> hub", hub != null)
	_check("esc: cleanup called", Dummy.cleanup_calls > calls)
	_check("esc: no helpers left", _helpers() == 0)


func test_cleanup_on_defeat() -> void:
	var a := await _arena()
	var boss: Node = a.get("boss")
	_to_overdrive(boss)
	var t := 0.0
	while str(boss.get("state")) == "overdrive" and t < 5.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	var calls: int = Dummy.cleanup_calls
	for p in a.get("players"):
		p.set("hp", 1)
		p.set("_iframes_left", 0.0)
		p.set("invulnerable", false)
		p.call("take_hit", 5, (p as Node2D).global_position + Vector2(20, 0), true)
	await get_tree().create_timer(3.0).timeout
	_check("defeat: arena over", bool(a.get("_over")))
	_check("defeat: cleanup called", Dummy.cleanup_calls > calls)
	_check("defeat: no helpers left", _helpers() == 0)
	_check("defeat: keys say expo", str(a.call("_end_keys", "reintentar")).contains("volver a la expo"))


func test_two_players() -> void:
	var a := await _arena(true)
	var ps: Array = a.get("players")
	_check("two_players: two players", ps.size() == 2)
	if ps.size() < 2:
		return
	var boss: Node2D = a.get("boss")
	(ps[0] as Node2D).global_position = boss.global_position + Vector2(0, 300)
	(ps[1] as Node2D).global_position = boss.global_position + Vector2(0, 120)
	_check("two_players: nearest", boss.call("target") == ps[1])
	ps[1].set("coop_ko", true)
	_check("two_players: skips the downed one", boss.call("target") == ps[0])
	ps[1].set("coop_ko", false)
	ps[0].set("coop_ko", true)
	_check("two_players: other way round", boss.call("target") == ps[1])
	ps[0].set("coop_ko", false)
	boss.call("start_attack", "poke")
	await get_tree().create_timer(0.8).timeout
	_check("two_players: no crash after an attack", is_instance_valid(boss))
	GameState.setup_coop(false)


func test_facts_card_then_hub() -> void:
	var a := await _arena()
	var boss: Node = a.get("boss")
	_to_overdrive(boss)
	var t := 0.0
	while str(boss.get("state")) == "overdrive" and t < 5.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	var runs: int = Dummy.finale_runs
	boss.set("hp", 1)
	boss.call("take_hit", 5, (boss as Node2D).global_position + Vector2(0, 80))
	var card: Node = null
	t = 0.0
	while card == null and t < 6.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
		card = a.get("_facts_card")
	_check("victory: finale played", Dummy.finale_runs > runs)
	_check("victory: no helpers left", _helpers() == 0)
	_check("facts_card: shown", card != null)
	if card == null:
		return
	_check("facts_card: name", str(card.get("boss_name")) == "DUMMY")
	_check("facts_card: three facts", card.get("facts") == ["Dato uno del muñeco.", "Dato dos del muñeco.", "Dato tres del muñeco."])
	_check("facts_card: beaten flag in the session", bool(GameState.story_get("beaten_tech_dummy", false)))
	_check("facts_card: no victory end screen", not (a.get("_end_box") as Control).visible)
	await get_tree().create_timer(1.5).timeout
	await _shot("2_facts_card")
	await _key(KEY_ENTER)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts_card: Enter -> hub", hub != null)


func test_facts_card_esc() -> void:
	var a := await _arena()
	var boss: Node = a.get("boss")
	_to_overdrive(boss)
	var t := 0.0
	while str(boss.get("state")) == "overdrive" and t < 5.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	boss.set("hp", 1)
	boss.call("take_hit", 5, (boss as Node2D).global_position + Vector2(0, 80))
	t = 0.0
	while a.get("_facts_card") == null and t < 6.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	await get_tree().create_timer(1.0).timeout
	await _key(KEY_ESCAPE)
	var hub := await _wait_scene(HUB, 8.0)
	_check("facts_card: Esc -> hub", hub != null)


func test_hub_spawns_at_stand() -> void:
	load(HUB_SCRIPT).set("last_kind", "cursor")
	get_tree().change_scene_to_file(HUB)
	await get_tree().create_timer(0.3).timeout
	var hub := await _wait_scene(HUB)
	await get_tree().create_timer(0.3).timeout
	var stands: Array = hub.get("stands")
	var px := (hub.get("players")[0] as Node2D).global_position.x
	_check("hub: player spawns at the stand just fought", absf(px - (stands[3] as Node2D).position.x) < 2.0)


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_base_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	ArenaScript.test_bosses.erase("tech_dummy")
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
