extends "res://scripts/tech/tech_boss.gd"
## TECNOLOGÍA · CLAUDE (plaza central). One HP bar; PENSANDO… at 50 %.
## Phase 1: fan_rays (sunburst rays in a telegraphed fan; stand in the gaps), artifact_drop (cream panels fall
## on telegraphed shadows, stay a few seconds as cover blocks — they stop rays — then fold away).
## PENSANDO…: a "Thinking…" bubble over the head before every volley, then it aims where the target WILL be
## (position + velocity × 0.6 s), shown by a crosshair at that point for ~0.4 s before firing. Changing
## direction late dodges it. Phase-2 idle uses the od_idle frames (orbiting panels, thinking dots).
## Finale: a farewell in an artifact panel ("You're absolutely right."), the rays fold inward, the light goes out.
## Art: assets/sprites/bosses/claude/ (tools/slice_tech_sheets.py). No class_name.

const Fx := preload("res://scripts/tech/boss_claude_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

## Prediction horizon (s) and how far back the velocity is measured (s).
const LEAD := 0.6
const VEL_WINDOW := 0.15
const MARKER_TIME := 0.4

## Last predicted aim point (bots read it).
var last_aim: Vector2 = Vector2.INF

var _pose := ""
var _pose_until := 0.0
var _od_step := 0
var _fin_step := 0
var _hist: Dictionary = {}    ## player -> [[t, pos], ...] (last ~0.3 s)


func _init() -> void:
	max_hp = 110
	attack_gap = [1.4, 1.1]


func kind() -> String:
	return "claude"


func overdrive_title() -> String:
	return "PENSANDO…"


func attacks(p: int) -> Array[String]:
	var out: Array[String] = ["fan_rays", "artifact_drop"]
	if p >= 2:
		out = ["predict_volley", "fan_rays", "artifact_drop"]
	return out


func fight_poses() -> Array:
	var out: Array = FIGHT_POSES.duplicate()
	if phase >= 2:
		out += ["od_idle_0", "od_idle_1"]
	return out


func has_art() -> bool:
	return Spr.tex("boss_claude_idle_0") != null


func lock_point() -> Vector2:
	return global_position + CENTER


func head_point() -> Vector2:
	return Vector2(0, -215)


func frame_name() -> String:
	if state == "overdrive":
		return ["od_0", "od_1", "od_2", "od_idle_0"][clampi(_od_step, 0, 3)]
	if state in ["final", "dead"]:
		return "fin_%d" % clampi(_fin_step, 0, 2)
	if _pose != "" and _t < _pose_until:
		return _pose
	if _moving():
		return "move_%d" % (int(_t * (9.0 if moving_fast else 5.0)) % 2)
	var k := _t * 2.2 + sin(_t * 0.6) * 1.2
	if phase >= 2:
		return "od_idle_%d" % (int(k) % 2)
	if fmod(_t, 7.0) > 6.4:
		return "cast_0"
	return "idle_%d" % (int(k) % 2)


func _set_pose(p: String, time: float) -> void:
	_pose = p
	_pose_until = _t + time


func _move_puff(at: Vector2) -> void:
	var sp := Fx.Sparks.new()
	sp.count = 3
	get_parent().add_child(sp)
	sp.global_position = at


# --- prediction --------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for p in CoopBoss.targets(get_tree()):
		var h: Array = _hist.get(p, [])
		h.append([_t, (p as Node2D).global_position])
		while h.size() > 2 and float(h[0][0]) < _t - 0.3:
			h.pop_front()
		_hist[p] = h


## Measured velocity of a player (from its recent positions; works for input or scripted movement).
func velocity_of(p: Node2D) -> Vector2:
	var h: Array = _hist.get(p, [])
	if h.size() < 2:
		return Vector2.ZERO
	var last: Array = h[h.size() - 1]
	var first: Array = h[0]
	for e in h:
		if float(e[0]) >= float(last[0]) - VEL_WINDOW:
			first = e
			break
	var dt := float(last[0]) - float(first[0])
	return Vector2.ZERO if dt <= 0.001 else ((last[1] as Vector2) - (first[1] as Vector2)) / dt


## Where `p` will be in LEAD seconds if it keeps moving (clamped to the arena).
func predict(p: Node2D) -> Vector2:
	var at := p.global_position + velocity_of(p) * LEAD
	return Vector2(clampf(at.x, arena_rect.position.x + 20.0, arena_rect.end.x - 20.0),
		clampf(at.y, arena_rect.position.y + 30.0, arena_rect.end.y - 20.0))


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
		["CLAUDE", "¡Hola! Antes de empezar, ¿te puedo hacer un par de preguntas para entender bien la pelea?", "neutral"],
		["CLAUDE", "...Bueno, pensemos esto paso a paso. Paso uno: esquivar.", "neutral"],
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
		"fan_rays":
			await _fan_rays(tok)
		"artifact_drop":
			await _artifact_drop(tok)
		"predict_volley":
			await _predict_volley(tok)


func _origin() -> Vector2:
	return global_position + head_point()


## Phase 2: "Thinking…" over the head, then the crosshair at the predicted point. Returns the aim point
## (Vector2.INF if the attack was cancelled).
func _think_and_aim(tok: int) -> Vector2:
	var tg := target()
	if tg == null:
		return Vector2.INF
	_set_pose("atk_c_0", 0.75)
	var th := Fx.Thinking.new()
	var at := _origin() + Vector2(70, -40)
	at.y = maxf(at.y, hud_world_y() + 50.0)
	spawn_helper(th, at)
	if not await windup(0.7):
		return Vector2.INF
	var aim := predict(tg)
	last_aim = aim
	var mk := Fx.Marker.new()
	mk.life = MARKER_TIME
	spawn_helper(mk, aim)
	if not await _wait(MARKER_TIME, tok):
		return Vector2.INF
	return aim


## Fan of rays with gaps to stand in (telegraphed lines first). Phase 2 aims the fan at the predicted point.
func _fan_rays(tok: int) -> void:
	var tg := target()
	var aim := tg.global_position if tg else global_position + Vector2(0, 300)
	if phase >= 2:
		aim = await _think_and_aim(tok)
		if aim == Vector2.INF:
			return
	else:
		_set_pose("atk_a_0", 0.75)
	var base := (aim - _origin()).normalized()
	var n := 7 if phase >= 2 else 5
	var dirs: Array = []
	for i in n:
		dirs.append(base.rotated((i - (n - 1) * 0.5) * deg_to_rad(22.0 if phase < 2 else 18.0)))
	var warn := Fx.FanWarn.new()
	warn.dirs = dirs
	warn.life = 0.7 if phase < 2 else 0.35
	spawn_helper(warn, _origin())
	if phase < 2:
		if not await windup(0.7):
			return
	elif not await _wait(0.35, tok):
		return
	_set_pose("atk_a_1", 0.5)
	release(true)
	for d in dirs:
		var r := Fx.Ray.new()
		r.boss = self
		r.dir = d
		spawn_helper(r, _origin() + (d as Vector2) * 40.0)
	if not await _wait(0.5, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


## Panels fall on telegraphed shadows (one on the target, or its predicted spot in phase 2), stay as cover.
func _artifact_drop(tok: int) -> void:
	_set_pose("atk_b_0", 0.6)
	if not await windup(0.5):
		return
	_set_pose("atk_b_1", 0.6)
	release()
	var tg := target()
	var center := tg.global_position if tg else arena_rect.get_center()
	if phase >= 2 and tg:
		center = predict(tg)
	var spots: Array = [center]
	var n := 4 if phase >= 2 else 3
	for i in range(1, n):
		var p := center + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(150.0, 260.0)
		spots.append(p)
	for p in spots:
		var pn := Fx.ArtifactPanel.new()
		pn.boss = self
		pn.warn = 0.9
		var q: Vector2 = p
		q.x = clampf(q.x, arena_rect.position.x + 70.0, arena_rect.end.x - 70.0)
		q.y = clampf(q.y, maxf(arena_rect.position.y + 120.0, hud_world_y() + 90.0), arena_rect.end.y - 30.0)
		spawn_helper(pn, q)
	if not await _wait(1.0, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.4, tok)


## Phase 2: think, mark the predicted point, then a heavy ray (and two thin ones) that arrives on time.
func _predict_volley(tok: int) -> void:
	var aim := await _think_and_aim(tok)
	if aim == Vector2.INF:
		return
	_set_pose("atk_c_1", 0.5)
	release(true)
	var from := _origin()
	var d := (aim - from).normalized()
	var dist := from.distance_to(aim)
	# arrives ~LEAD - MARKER_TIME after the crosshair went away, so the prediction holds
	var speed := clampf(dist / maxf(0.12, LEAD - MARKER_TIME), 700.0, 1800.0)
	for i in 3:
		var r := Fx.Ray.new()
		r.boss = self
		r.heavy = i == 1
		r.dir = d.rotated((i - 1) * deg_to_rad(9.0))
		r.speed = speed
		spawn_helper(r, from + d * 40.0)
	if not await _wait(0.6, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.4, tok)


func _hit_fx(dmg: int, from: Vector2) -> void:
	super._hit_fx(dmg, from)
	if state == "idle":
		_set_pose("hurt_0", 0.2)


# --- PENSANDO… ------------------------------------------------------------------------------

func _overdrive() -> void:
	for n in get_tree().get_nodes_in_group("claude_ray"):
		n.queue_free()
	_od_step = 0
	await get_tree().create_timer(0.5, false).timeout
	_od_step = 1
	pulse_squash(Vector2(1.15, 0.88), 0.08, 0.4)
	var d: Node = Dialogue.say(get_parent(), [
		["CLAUDE", "Un momento... déjame pensarlo con calma.", "angry"],
		["CLAUDE", "PENSANDO… Ya sé hacia dónde te vas a mover.", "angry"],
	])
	await d.finished
	if state != "overdrive":
		return
	_od_step = 2
	glow = 1.0
	screen_shake(6.0, 0.3)
	Epic.ring(get_parent(), _origin(), accent().lightened(0.3), 260.0, 0.5, 8.0)
	await get_tree().create_timer(0.6, false).timeout
	_od_step = 3
	create_tween().tween_property(self, "glow", 0.0, 0.4)
	await get_tree().create_timer(0.5, false).timeout


# --- finale ---------------------------------------------------------------------------------

## Farewell in an artifact panel -> the rays fold inward -> the light goes out.
func _finale() -> void:
	_fin_step = 0
	var fw := Fx.Farewell.new()
	get_parent().add_child(fw)
	fw.global_position = global_position + Vector2(185, -120)
	await get_tree().create_timer(2.4).timeout
	_fin_step = 1
	var fr := Fx.FoldRays.new()
	get_parent().add_child(fr)
	fr.global_position = _origin()
	await get_tree().create_timer(1.1).timeout
	_fin_step = 2
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.35, 0.3, 0.32, 1.0), 0.5)
	tw.tween_property(self, "modulate:a", 0.0, 0.8)
	await tw.finished
	if is_instance_valid(fw):
		fw.queue_free()
