extends "res://scripts/tech/tech_boss.gd"
## TECNOLOGÍA · GEMINI (cancha de noche). One HP bar; GEMELOS at 50 %.
## Phase 1: the active MODE rotates every attack (image -> audio -> video -> ...), shown by its icon over
## the star: image = picture tiles drop on a telegraphed grid; audio = ring waves grow from the star with a
## gap to pass through; video = film-strip lanes sweep across the floor after a frame-flash warning.
## GEMELOS: a pink twin splits off. Both share ONE HP pool (a hit on either lowers the same bar); each uses a
## different mode at once, never two area attacks over the same floor (image+audio, audio+image, or
## video then a delayed audio). A tether links them: standing on it stings (1 damage, then a cooldown).
## Finale: the twins drift back together and merge; the 4 points collapse into a small supernova.
## The base8 poses barely differ (a floating star), so life comes from the procedural layer: spin, pulse
## and orbiting sparkles. Art: assets/sprites/bosses/gemini/ (tools/slice_tech_sheets.py). No class_name.

const Fx := preload("res://scripts/tech/boss_gemini_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

const MODES := ["image", "audio", "video"]
const POSES := {"image": ["atk_a_0", "atk_a_1"], "audio": ["atk_b_0", "atk_b_1"], "video": ["atk_c_0", "atk_c_1"]}
const GRID := 84.0
## Star centre relative to the feet anchor (tools/slice_tech_sheets.py STAR_DROP × scale).
const STAR := Vector2(0, -118)

## Modes used so far (bots read it) and the twin's, in phase 2.
var mode_log: Array = []
var twin_log: Array = []
var twin: Node2D = null

var _mode_i := 0
var _cur_mode := ""
var _icon_pop := 0.0
var _pose := ""
var _pose_until := 0.0
var _od_step := 0
var _fin_step := 0
var _twin_last := Vector2.INF
var _spin := 0.0


func _init() -> void:
	max_hp = 110
	attack_gap = [1.3, 1.2]


func kind() -> String:
	return "gemini"


func overdrive_title() -> String:
	return "GEMELOS"


## One attack per mode, in rotation: the next one is always the mode after the last.
func attacks(_p: int) -> Array[String]:
	var out: Array[String] = [MODES[_mode_i]]
	return out


func has_art() -> bool:
	return Spr.tex("boss_gemini_idle_0") != null


func head_point() -> Vector2:
	return STAR


func star_point() -> Vector2:
	return global_position + STAR + (rig.position if rig else Vector2.ZERO)


func lock_point() -> Vector2:
	return global_position + STAR


## Icon shown over the star: the mode being cast, or the next one.
func mode_icon() -> String:
	return "mode_" + (_cur_mode if _cur_mode != "" else MODES[_mode_i])


func frame_name() -> String:
	if state == "overdrive":
		return ["od_0", "od_1", "od_2", "od_idle_0"][clampi(_od_step, 0, 3)]
	if state in ["final", "dead"]:
		return "fin_%d" % clampi(_fin_step, 0, 2)
	if _pose != "" and _t < _pose_until:
		return _pose
	if _moving():
		return "move_%d" % (int(_t * (9.0 if moving_fast else 5.0)) % 2)
	var k := _t * 2.0 + sin(_t * 0.5) * 1.4
	if fmod(_t, 6.0) > 5.5:
		return "cast_0"
	return "idle_%d" % (int(k) % 2)


func _set_pose(p: String, time: float) -> void:
	_pose = p
	_pose_until = _t + time


func _move_puff(at: Vector2) -> void:
	var sp := Fx.Spark.new()
	get_parent().add_child(sp)
	sp.global_position = at + Vector2(randf_range(-20, 20), -60)


# --- body: spin, pulse, sparkles, mode icon ---------------------------------------------------

func _process(delta: float) -> void:
	if rig:
		rig.rotation -= _spin   # the base tilt lerps from the previous value: take our spin out first
	super._process(delta)
	_icon_pop = maxf(0.0, _icon_pop - delta * 3.0)
	if rig:
		# the star breathes and turns a little (the poses themselves barely change)
		rig.scale *= 1.0 + 0.045 * sin(_t * 4.2)
		_spin = sin(_t * 0.9) * 0.05
		rig.rotation += _spin
		rig.self_modulate = Color(0.85, 0.95, 1.2) if phase >= 2 and state != "final" else Color.WHITE
	if is_instance_valid(twin):
		twin.global_position = twin_clear(twin.global_position)
		_twin_last = twin.global_position
		if not (twin.get("frame") as String).begins_with("atk"):
			twin.set("frame", "idle_%d" % (int(_t * 2.0 + 1.0) % 2))


func draw_overlay(ci: CanvasItem) -> void:
	# orbiting sparkles
	var sp := Spr.tex("boss_gemini_twin_spark")
	if sp:
		for i in 3:
			var a := _t * 1.6 + TAU * i / 3.0
			var p := STAR + Vector2(cos(a) * 92.0, sin(a) * 34.0)
			var s := 0.55 + 0.25 * sin(_t * 6.0 + i)
			ci.draw_set_transform(p, _t * 3.0, Vector2(s, s))
			ci.draw_texture(sp, -sp.get_size() * 0.5, Color(1, 1, 1, 0.85))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state in ["final", "dead", "overdrive", "intro"]:
		return
	var icon := Spr.tex("boss_gemini_" + mode_icon())
	if icon:
		var s2 := 1.0 + 0.5 * _icon_pop
		ci.draw_set_transform(STAR + Vector2(0, -98 - 6.0 * sin(_t * 3.0)), 0.0, Vector2(s2, s2))
		ci.draw_texture(icon, -icon.get_size() * 0.5)
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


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
		["GEMINI", "¡Hola! Puedo leer, ver, escuchar y mirar videos... todo a la vez.", "neutral"],
		["GEMINI", "Texto, imagen, audio y video. Elige el formato en que prefieres perder.", "neutral"],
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


## The twin's mode next to the boss's: different, and never two area attacks over the same floor.
static func twin_mode_for(mode: String) -> String:
	return "image" if mode == "audio" else "audio"


func _do_attack(pick: String) -> void:
	var tok := _tok
	var mode: String = pick if pick in MODES else str(MODES[_mode_i])
	mode_log.append(mode)
	_cur_mode = mode
	_icon_pop = 1.0
	_mode_i = (MODES.find(mode) + 1) % MODES.size()
	var poses: Array = POSES[mode]
	_set_pose(poses[0], 0.6)
	if not await windup(0.5):
		if tok == _tok:   # a stale (interrupted) attack must not clear the current one's mode
			_cur_mode = ""
		return
	_set_pose(poses[1], 0.5)
	release(mode != "audio")
	if phase >= 2 and is_instance_valid(twin):
		var tm := twin_mode_for(mode)
		twin_log.append(tm)
		_twin_cast(tm, tok, 1.0 if mode == "video" else 0.15)
	await _cast(mode, star_point(), tok)
	if tok == _tok:
		_cur_mode = ""
	if not _alive(tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


func _twin_cast(mode: String, tok: int, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	if not _alive(tok) or not is_instance_valid(twin):
		return
	var poses: Array = POSES[mode]
	twin.set("frame", poses[1])
	twin.set("squash", Vector2(0.88, 1.15))
	create_tween().tween_property(twin, "squash", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await _cast(mode, twin.call("star_point"), tok)
	if is_instance_valid(twin):
		twin.set("frame", "idle_0")


func _cast(mode: String, origin: Vector2, tok: int) -> void:
	match mode:
		"image":
			_image(origin)
			await _wait(1.3, tok)
		"audio":
			_audio(origin)
			await _wait(1.4, tok)
		"video":
			_video()
			await _wait(1.3, tok)


## IMAGE: 5 of the 9 grid squares around the target (always the target's own), telegraphed, then tiles drop.
func _image(_origin: Vector2) -> void:
	var tg := target()
	var c := tg.global_position if tg else arena_rect.get_center()
	var cx := floorf(c.x / GRID) * GRID + GRID * 0.5
	var cy := floorf(c.y / GRID) * GRID + GRID * 0.5
	var all: Array = []
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				all.append(Vector2(cx + dx * GRID, cy + dy * GRID))
	all.shuffle()
	var cells: Array = [Vector2(cx, cy)]
	cells += all.slice(0, 4 if phase < 2 else 3)
	var g := Fx.ImageGrid.new()
	g.boss = self
	g.size = GRID
	for p in cells:
		var q: Vector2 = p
		q.x = clampf(q.x, arena_rect.position.x + GRID * 0.5, arena_rect.end.x - GRID * 0.5)
		q.y = clampf(q.y, maxf(arena_rect.position.y + GRID, hud_world_y() + 40.0), arena_rect.end.y - GRID * 0.5)
		g.cells.append(q)
	spawn_helper(g, Vector2.ZERO)


## AUDIO: two ring waves from the star, each with a gap (marked before it grows).
func _audio(origin: Vector2) -> void:
	for i in 2:
		var r := Fx.Ring.new()
		r.boss = self
		r.delay = 0.35 + i * 0.75
		r.gap_dir = Vector2.RIGHT.rotated(randf() * TAU)
		r.set_color(Fx.BLUE if i == 0 else Fx.PINK)
		spawn_helper(r, origin)


## VIDEO: two lanes (the target's row and one more), opposite directions, after a frame flash.
func _video() -> void:
	var tg := target()
	var y0 := tg.global_position.y if tg else 120.0
	var lo := maxf(arena_rect.position.y + 50.0, hud_world_y() + 40.0)
	var ys := [y0, y0 - 150.0 if y0 - 150.0 > lo else y0 + 150.0]
	for i in 2:
		var l := Fx.Lane.new()
		l.boss = self
		l.arena = arena_rect
		l.y = clampf(float(ys[i]), lo, arena_rect.end.y - 40.0)
		l.from_left = (i == 0) == (randf() < 0.5)
		l.warn = 0.8 + i * 0.25
		spawn_helper(l, Vector2.ZERO)


func _hit_fx(dmg: int, from: Vector2) -> void:
	super._hit_fx(dmg, from)
	if state == "idle":
		_set_pose("hurt_0", 0.2)


## Boss and twin both move after an attack, never to the same spot.
func _after_attack() -> void:
	pulse_squash(Vector2(1.06, 0.94), 0.1, 0.3)
	var to := pick_spot()
	reposition(randf() < 0.35, to)
	if is_instance_valid(twin):
		twin.call("glide_to", twin_spot(to), 0.8)


## The twin's feet pushed down so the tallest pose (with its bob and pulse) stays below the HUD.
func twin_clear(p: Vector2) -> Vector2:
	if not is_inside_tree() or state in ["intro", "dead"]:
		return p
	var lo := hud_world_y(HUD_MARGIN) + poses_height(fight_poses()) * 1.1 + 12.0
	p.y = maxf(p.y, lo)
	return p


## A spot for the twin: in the band below the HUD, far enough from the boss's spot and the target.
func twin_spot(avoid: Vector2) -> Vector2:
	var h := poses_height(fight_poses())
	var best := avoid + Vector2(300, 0)
	var best_d := -1.0
	for i in 14:
		var p := clear_spot(Vector2(randf_range(arena_rect.position.x + 120.0, arena_rect.end.x - 120.0),
			randf_range(arena_rect.position.y + 200.0, arena_rect.position.y + 420.0)), h)
		var d := p.distance_to(avoid)
		var tg := target()
		if tg:
			d = minf(d, p.distance_to(tg.global_position) * 1.6)
		if d > best_d:
			best_d = d
			best = p
	return best


# --- GEMELOS -------------------------------------------------------------------------------

func _overdrive() -> void:
	for g in ["gemini_tiles", "gemini_ring", "gemini_lane"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	_od_step = 0
	await get_tree().create_timer(0.4, false).timeout
	_od_step = 1
	pulse_squash(Vector2(1.2, 0.86), 0.08, 0.45)
	var d: Node = Dialogue.say(get_parent(), [
		["GEMINI", "Dos cabezas piensan mejor que una...", "angry"],
		["GEMINI", "¡GEMELOS! Y lo compartimos todo, hasta la barra de vida.", "angry"],
	])
	await d.finished
	if state != "overdrive":
		return
	_od_step = 2
	screen_shake(6.0, 0.3)
	await get_tree().create_timer(0.35, false).timeout
	# the pink twin splits off and both glide apart
	var t := Fx.Twin.new()
	t.boss = self
	spawn_helper(t, global_position)
	twin = t
	var tether := Fx.Tether.new()
	tether.boss = self
	tether.twin = t
	spawn_helper(tether, Vector2.ZERO)
	var mine := clear_spot(global_position + Vector2(-170, 0), poses_height(fight_poses()))
	reposition(true, mine)
	t.glide_to(twin_spot(mine), 0.55)
	_od_step = 3
	await get_tree().create_timer(0.7, false).timeout


# --- finale ---------------------------------------------------------------------------------

## The twins drift back together and merge; the 4 points collapse into a small supernova.
func _finale() -> void:
	_fin_step = 0
	var ghost: Node2D = null
	if _twin_last != Vector2.INF:
		ghost = Fx.TwinGhost.new()
		ghost.set("tex", Spr.tex("boss_gemini_idle_0"))
		get_parent().add_child(ghost)
		ghost.global_position = _twin_last
		var tw := create_tween()
		tw.tween_property(ghost, "global_position", global_position, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(ghost, "modulate:a", 0.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
	else:
		await get_tree().create_timer(0.6).timeout
	if is_instance_valid(ghost):
		ghost.queue_free()
	pulse_squash(Vector2(1.25, 0.8), 0.08, 0.5)
	await get_tree().create_timer(0.6).timeout
	_fin_step = 1
	glow = 1.0
	await get_tree().create_timer(0.7).timeout
	_fin_step = 2
	var nova := Fx.Supernova.new()
	get_parent().add_child(nova)
	nova.global_position = star_point()
	await get_tree().create_timer(0.5).timeout
	screen_shake(7.0, 0.3)
	glow = 0.0
	var tw2 := create_tween()
	tw2.tween_property(self, "modulate:a", 0.0, 0.25)
	await get_tree().create_timer(2.0).timeout
