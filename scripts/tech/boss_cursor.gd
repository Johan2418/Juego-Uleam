extends "res://scripts/tech/tech_boss.gd"
## TECNOLOGÍA · CURSOR (night computer lab). One HP bar; AGENT MODE at 50 %.
## Phase 1: ghost_tab (gray ghost text tracks the target's recent path for ~1.5 s, a "Tab" flash, and it
## detonates along the trail 1 s later: it punishes running in circles, not moving away and stopping),
## diff_sweep (red "-" and green "+" lanes flash, then diff bars race along them with a gap; red hurts,
## green only shoves).
## AGENT MODE: 3 mini cursors with their own AI (chase + a small ghost_tab of their own), low HP; a dead
## agent bursts (no heal) and comes back after 8 s; never more than 3. While agents live, the main cursor
## attacks at a slower rate. Phase-2 idle uses the spiky od_1 frame (the baked-in minis of od_2+ are left
## out: the agents are live).
## Finale: a giant diff — "- cursor" strikes through it, "+ jugador" writes in, "Accept all ✔", it fragments.
## Art: assets/sprites/bosses/cursor/ (tools/slice_tech_sheets.py). No class_name.

const Fx := preload("res://scripts/tech/boss_cursor_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

const AGENTS := 3
## Attack gap multiplier while agents are alive (so it doesn't overwhelm).
const AGENT_SLOWDOWN := 1.7
const AGENT_HEIGHT := 112.0

var _pose := ""
var _pose_until := 0.0
var _od_step := 0
var _fin_step := 0


func _init() -> void:
	max_hp = 110
	attack_gap = [1.4, 1.2]


func kind() -> String:
	return "cursor"


func overdrive_title() -> String:
	return "AGENT MODE"


func attacks(_p: int) -> Array[String]:
	var out: Array[String] = ["ghost_tab", "diff_sweep"]
	return out


func fight_poses() -> Array:
	var out: Array = FIGHT_POSES.duplicate()
	out.append("od_1")
	return out


func has_art() -> bool:
	return Spr.tex("boss_cursor_idle_0") != null


func lock_point() -> Vector2:
	return global_position + CENTER


func head_point() -> Vector2:
	return Vector2(0, -205)


func frame_name() -> String:
	if state == "overdrive":
		return ["od_0", "od_1", "atk_c_0", "atk_c_1"][clampi(_od_step, 0, 3)]
	if state in ["final", "dead"]:
		return "od_1" if _fin_step < 2 else "fin_2"
	if _pose != "" and _t < _pose_until:
		return _pose
	if _moving():
		return "move_%d" % (int(_t * (9.0 if moving_fast else 5.0)) % 2)
	var k := _t * 2.3 + sin(_t * 0.7) * 1.1
	if phase >= 2:
		return "od_1" if int(k) % 3 != 2 else "cast_0"
	if fmod(_t, 6.8) > 6.2:
		return "cast_0"
	return "idle_%d" % (int(k) % 2)


func _set_pose(p: String, time: float) -> void:
	_pose = p
	_pose_until = _t + time


func _move_puff(at: Vector2) -> void:
	var b := Fx.Burst.new()
	b.count = 4
	b.life = 0.35
	get_parent().add_child(b)
	b.global_position = at


func agents() -> Array:
	return _helpers.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node).is_in_group("cursor_agent"))


func agents_alive() -> int:
	return agents().filter(func(a: Node) -> bool: return bool(a.get("alive"))).size()


# --- intro -------------------------------------------------------------------------------

func start_intro(skip: bool) -> void:
	state = "intro"
	if skip:
		await get_tree().create_timer(0.6).timeout
		intro_finished.emit()
		return
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.9)
	await tw.finished
	_set_pose("taunt_0", 4.0)
	var d: Node = Dialogue.say(get_parent(), [
		["CURSOR", "Tab, Tab, Tab... ¿Ya ibas a escribir eso? Tranqui, ya lo escribí yo.", "neutral"],
		["CURSOR", "Veamos cuánto tardas en aceptar mis sugerencias.", "neutral"],
	])
	await d.finished
	_pose = ""
	intro_finished.emit()


# --- attacks ------------------------------------------------------------------------------

func _alive(tok: int) -> bool:
	return tok == _tok and is_inside_tree() and state == "attack"


func _wait(time: float, tok: int) -> bool:
	await get_tree().create_timer(time, false).timeout
	return _alive(tok)


func _do_attack(pick: String) -> void:
	var tok := _tok
	match pick:
		"ghost_tab":
			await _ghost_tab(tok)
		"diff_sweep":
			await _diff_sweep(tok)


## Ghost text follows the target's recent path (1.5 s), "Tab" flash, it detonates 1 s later.
func _ghost_tab(tok: int) -> void:
	_set_pose("atk_a_0", 0.5)
	if not await windup(0.4):
		return
	_set_pose("atk_a_1", 1.5)
	release()
	var tr := Fx.GhostTrail.new()
	tr.boss = self
	tr.target = target()
	spawn_helper(tr, Vector2.ZERO)
	if not await _wait(1.6, tok):
		return
	_set_pose("cast_0", 0.4)
	pulse_squash(Vector2(0.9, 1.15), 0.05, 0.3)
	await _wait(0.6, tok)


## Red/green diff lanes with a gap each, alternating, then the bars race along them.
func _diff_sweep(tok: int) -> void:
	var heavy := phase >= 2
	_set_pose("atk_heavy_0" if heavy else "atk_b_0", 0.95)
	var tg := target()
	var y0 := tg.global_position.y if tg else 120.0
	var lo := maxf(arena_rect.position.y + 60.0, hud_world_y() + 40.0)
	var ds := Fx.DiffSweep.new()
	ds.boss = self
	ds.arena = arena_rect
	var n := 4 if heavy else 3
	var first_red := randf() < 0.5
	for i in n:
		var y := clampf(y0 + (i - (n - 1) * 0.5) * 70.0, lo, arena_rect.end.y - 30.0)
		var red := (i % 2 == 0) == first_red
		var gx := clampf((tg.global_position.x if tg else 0.0) + randf_range(-240.0, 240.0), arena_rect.position.x + 100.0, arena_rect.end.x - 100.0)
		ds.lanes.append([y, red, gx, 1.0 if i % 2 == 0 else -1.0])
	spawn_helper(ds, Vector2.ZERO)
	if not await windup(float(ds.warn)):
		return
	_set_pose("atk_heavy_1" if heavy else "atk_b_1", 0.8)
	release(true)
	if not await _wait(1.1, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


func _hit_fx(dmg: int, from: Vector2) -> void:
	super._hit_fx(dmg, from)
	if state == "idle":
		_set_pose("hurt_0", 0.2)


## Slower while agents are alive.
func _after_attack() -> void:
	super._after_attack()
	if agents_alive() > 0:
		_cd *= AGENT_SLOWDOWN


# --- AGENT MODE -------------------------------------------------------------------------------

## A small ghost_tab of an agent (shorter record and fuse).
func agent_trail(tg: Node2D) -> void:
	if state not in ["idle", "attack"] or tg == null:
		return
	var tr := Fx.GhostTrail.new()
	tr.boss = self
	tr.target = tg
	tr.small = true
	tr.record = 0.8
	tr.fuse = 0.8
	tr.radius = 26.0
	spawn_helper(tr, Vector2.ZERO)


## Agents keep clear of the HUD like the boss.
func agent_clear(p: Vector2) -> Vector2:
	p.x = clampf(p.x, arena_rect.position.x + 30.0, arena_rect.end.x - 30.0)
	p.y = clampf(maxf(p.y, hud_world_y(HUD_MARGIN) + AGENT_HEIGHT), arena_rect.position.y + 40.0, arena_rect.end.y - 10.0)
	return p


func agent_spot() -> Vector2:
	return agent_clear(global_position + Vector2(randf_range(-120.0, 120.0), 60.0))


## Tops the agents up to AGENTS (never more): they are dispatched from the boss and fan out.
func _spawn_agents() -> void:
	var have := agents().size()
	for i in range(have, AGENTS):
		var a := Fx.Agent.new()
		a.boss = self
		spawn_helper(a, agent_clear(global_position + Vector2(0, 30)))
		var to := agent_clear(global_position + Vector2((i - 1) * 140.0, 120.0 + absf(i - 1) * -30.0))
		a.create_tween().tween_property(a, "global_position", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _overdrive() -> void:
	for g in ["cursor_trail", "cursor_diff"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	_od_step = 0
	await get_tree().create_timer(0.4, false).timeout
	_od_step = 1
	pulse_squash(Vector2(1.18, 0.86), 0.08, 0.45)
	var d: Node = Dialogue.say(get_parent(), [
		["CURSOR", "Esto se puso complicado... voy a delegar.", "angry"],
		["CURSOR", "¡AGENT MODE! Ellos programan, yo reviso.", "angry"],
	])
	await d.finished
	if state != "overdrive":
		return
	_od_step = 2
	glow = 1.0
	await get_tree().create_timer(0.45, false).timeout
	_od_step = 3
	glow = 0.0
	screen_shake(5.0, 0.25)
	_spawn_agents()
	await get_tree().create_timer(0.7, false).timeout


# --- finale ---------------------------------------------------------------------------------

## "- cursor" strikes through it, "+ jugador" writes in, "Accept all ✔", it fragments.
func _finale() -> void:
	_fin_step = 0
	var gd := Fx.GiantDiff.new()
	get_parent().add_child(gd)
	gd.global_position = global_position
	await get_tree().create_timer(1.2).timeout
	gd.set_step(1)
	await get_tree().create_timer(1.2).timeout
	gd.set_step(2)
	screen_shake(6.0, 0.25)
	await get_tree().create_timer(1.0).timeout
	_fin_step = 2
	for i in 3:
		var b := Fx.Burst.new()
		b.count = 22
		b.life = 0.9
		get_parent().add_child(b)
		b.global_position = global_position + Vector2(randf_range(-40, 40), -80 - i * 50)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.9)
	tw.parallel().tween_property(gd, "modulate:a", 0.0, 0.9)
	await tw.finished
	if is_instance_valid(gd):
		gd.queue_free()
