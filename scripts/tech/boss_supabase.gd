extends "res://scripts/tech/tech_boss.gd"
## TECNOLOGÍA · SUPABASE (data center). A heavy golem: slow two-hop stomp walks with landing dust and a light
## camera shake, chunky anticipation. One HP bar; ROW LEVEL SECURITY at 50 %.
## Phase 1: table_walls (table blocks rise on telegraphed cells into a short maze around the target; always at
## least one exit; they crumble after a few seconds), row_slide (lanes flash, then rows slide along them; only
## the flashed lanes hurt), realtime_bolts (marked floor points, bolts arc from the core in a quick rhythm).
## ROW LEVEL SECURITY: a ring of shield segments on the floor around it with one open wedge; hits from the
## shielded side deal 0 ("BLOQUEADO"), hits from the open side deal damage, judged per hit by the attacker's
## own angle (so two players are judged separately). The ring rotates slowly and reverses now and then.
## The od_ frames have a static ring baked in, so after the cinematic phase 2 shows the base poses plus the
## live, rotating ring.
## Finale: "DROP TABLE boss;" typed above it, its tables collapse block by block, "connection lost", the bolt
## core short-circuits and goes dark. Art: assets/sprites/bosses/supabase/. No class_name.

const Fx := preload("res://scripts/tech/boss_supabase_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

const CELL := 64.0
const CORE := Vector2(0, -128)

var shield: Node2D = null
## Hits bounced by the shield (bots read it).
var blocked_hits: int = 0

var _pose := ""
var _pose_until := 0.0
var _od_step := 0
var _fin_step := 0


func _init() -> void:
	max_hp = 110
	attack_gap = [1.5, 1.3]


func kind() -> String:
	return "supabase"


func overdrive_title() -> String:
	return "ROW LEVEL SECURITY"


func attacks(_p: int) -> Array[String]:
	var out: Array[String] = ["table_walls", "row_slide", "realtime_bolts"]
	return out


func has_art() -> bool:
	return Spr.tex("boss_supabase_idle_0") != null


func lock_point() -> Vector2:
	return global_position + CORE


func head_point() -> Vector2:
	return CORE


func core_point() -> Vector2:
	return global_position + CORE + (rig.position if rig else Vector2.ZERO)


## A point on the open side of the shield (bots and the time-to-kill script hit from here).
func open_point() -> Vector2:
	if not is_instance_valid(shield):
		return global_position + Vector2(0, 90)
	var a: float = shield.get("open_angle")
	return global_position + Vector2(cos(a) * 140.0, sin(a) * 66.0 - 40.0)


func frame_name() -> String:
	if state == "overdrive":
		return ["od_0", "od_1", "od_2", "od_2"][clampi(_od_step, 0, 3)]
	if state in ["final", "dead"]:
		return "fin_%d" % clampi(_fin_step, 0, 2)
	if _pose != "" and _t < _pose_until:
		return _pose
	if _moving():
		return "move_%d" % (int(_t * 3.2) % 2)
	var k := _t * 1.6 + sin(_t * 0.4) * 1.0
	if fmod(_t, 7.5) > 7.0:
		return "taunt_0"
	return "idle_%d" % (int(k) % 2)


func _set_pose(p: String, time: float) -> void:
	_pose = p
	_pose_until = _t + time


# --- weight: stomp walk ------------------------------------------------------------------------

## Landing of a heavy step: dust, a light camera shake, a squash.
func stomp(strength: float = 3.5) -> void:
	var d := Fx.Dust.new()
	get_parent().add_child(d)
	d.global_position = global_position + Vector2(0, 2)
	screen_shake(strength, 0.18)
	pulse_squash(Vector2(1.18, 0.84), 0.05, 0.4)


## Two heavy hops to a new spot (slower than the other bosses' glides), each landing with a stomp.
func _after_attack() -> void:
	pulse_squash(Vector2(1.08, 0.92), 0.12, 0.35)
	var to := pick_spot()
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	moves += 1
	var d := global_position.distance_to(to)
	var mid := global_position.lerp(to, 0.5)
	var hop := clampf(d * 0.5 / 170.0, 0.4, 0.75)
	_move_tw = create_tween()
	for p in [mid, to]:
		_move_tw.tween_property(self, "move_pos", p, hop).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_move_tw.tween_callback(stomp)


## Chunky anticipation for every attack: a long pull-back, then a stomp on release.
func heavy_windup(time: float = 0.6) -> bool:
	return await windup(time)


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
	stomp(6.0)
	_set_pose("taunt_0", 4.0)
	var d: Node = Dialogue.say(get_parent(), [
		["SUPABASE", "Bienvenido al cuarto de servidores. Tu sesión... no tiene permisos.", "neutral"],
		["SUPABASE", "Postgres con superpoderes. Y yo soy los superpoderes.", "neutral"],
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
		"table_walls":
			await _table_walls(tok)
		"row_slide":
			await _row_slide(tok)
		"realtime_bolts":
			await _realtime_bolts(tok)


## Where a maze around `p` is centred: moved inward so the whole maze (3 cells each way) fits on the floor
## below the HUD. The ring's inside is open, so a target near an edge is still inside or beside it.
func maze_center(p: Vector2) -> Vector2:
	var m := 3.0 * CELL + 24.0
	var top := maxf(arena_rect.position.y, hud_world_y()) + m
	return Vector2(clampf(p.x, arena_rect.position.x + m, arena_rect.end.x - m), clampf(p.y, top, maxf(top, arena_rect.end.y - m)))


## The maze cells around a point: a ring two cells out with exits, plus a few blocks one cell further.
## Always leaves at least one exit reachable from the centre (checked with a flood fill).
func maze_cells(center: Vector2, exits: int) -> Array:
	var ring: Array = []
	for j in range(-2, 3):
		for i in range(-2, 3):
			if maxi(absi(i), absi(j)) == 2:
				ring.append(Vector2i(i, j))
	ring.shuffle()
	var walls: Array = ring.slice(exits)
	var extra: Array = []
	for j in range(-3, 4):
		for i in range(-3, 4):
			if maxi(absi(i), absi(j)) == 3:
				extra.append(Vector2i(i, j))
	extra.shuffle()
	walls += extra.slice(0, 4)
	# drop cells off the floor or under the HUD, then make sure an exit is reachable
	var lo := hud_world_y() + 30.0
	walls = walls.filter(func(c: Vector2i) -> bool:
		var p := center + Vector2(c) * CELL
		return arena_rect.grow(-20.0).has_point(p) and p.y > lo)
	while not exit_reachable(walls) and walls.size() > 0:
		for k in walls.size():
			var c: Vector2i = walls[k]
			if maxi(absi(c.x), absi(c.y)) == 2:
				walls.remove_at(k)
				break
	var out: Array = []
	for c in walls:
		out.append(center + Vector2(c) * CELL)
	return out


## Flood fill from cell (0, 0) through non-wall cells: true if it reaches distance 4 (outside the maze).
static func exit_reachable(walls: Array) -> bool:
	var blocked := {}
	for c in walls:
		blocked[c] = true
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


func _table_walls(tok: int) -> void:
	_set_pose("atk_a_0", 0.9)
	var tg := target()
	var center := maze_center(tg.global_position if tg else arena_rect.get_center())
	var mz := Fx.Maze.new()
	mz.boss = self
	mz.cell = CELL
	mz.cells = maze_cells(center, 1 if phase >= 2 else 2)
	mz.set_meta("origin", center)
	spawn_helper(mz, Vector2.ZERO)
	if not await heavy_windup(float(mz.warn)):
		return
	_set_pose("atk_a_1", 0.7)
	release(true)
	stomp(5.0)
	if not await _wait(0.9, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.4, tok)


func _row_slide(tok: int) -> void:
	_set_pose("atk_b_0", 0.9)
	var tg := target()
	var y0 := tg.global_position.y if tg else 120.0
	var lo := maxf(arena_rect.position.y + 60.0, hud_world_y() + 40.0)
	var rows := Fx.Rows.new()
	rows.boss = self
	rows.arena = arena_rect
	var n := 3 if phase >= 2 else 2
	var hi := arena_rect.end.y - 30.0
	var used: Array = [clampf(y0, lo, hi)]
	# the target's row, then rows 130 px apart on whichever side has room
	for k in [1, -1, 2, -2, 3, -3]:
		if used.size() >= n:
			break
		var y: float = used[0] + 130.0 * k
		if y >= lo and y <= hi:
			used.append(y)
	for i in used.size():
		rows.lanes.append([used[i], 1.0 if i % 2 == 0 else -1.0])
	spawn_helper(rows, Vector2.ZERO)
	if not await heavy_windup(float(rows.warn)):
		return
	_set_pose("atk_b_1", 0.7)
	release(true)
	if not await _wait(1.0, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


func _realtime_bolts(tok: int) -> void:
	_set_pose("atk_c_0", 0.7)
	if not await heavy_windup(0.55):
		return
	_set_pose("atk_c_1", 1.2)
	release(true)
	var tg := target()
	var c := tg.global_position if tg else arena_rect.get_center()
	var b := Fx.Bolts.new()
	b.boss = self
	var n := 6 if phase >= 2 else 5
	var lo := hud_world_y() + 40.0
	for i in n:
		var p := c + Vector2.RIGHT.rotated(randf() * TAU) * (0.0 if i == 0 else randf_range(70.0, 190.0))
		p.x = clampf(p.x, arena_rect.position.x + 30.0, arena_rect.end.x - 30.0)
		p.y = clampf(p.y, maxf(arena_rect.position.y + 40.0, lo), arena_rect.end.y - 20.0)
		b.points.append(p)
	spawn_helper(b, Vector2.ZERO)
	if not await _wait(0.6 + n * 0.22, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


# --- damage: ROW LEVEL SECURITY ---------------------------------------------------------------------

## Phase 2: hits from the shielded side are blocked (judged by the attacker's own position).
func take_hit(amount: int, from: Vector2) -> void:
	if phase >= 2 and state in ["idle", "attack"] and is_instance_valid(shield) and not bool(shield.call("is_open", from)):
		blocked_hits += 1
		shield.call("blocked_at", from)
		GameFeel.flash(rig, 0.06, Color(0.6, 1.0, 0.8))
		shake = maxf(shake, 2.0)
		return
	super.take_hit(amount, from)


func _hit_fx(dmg: int, from: Vector2) -> void:
	super._hit_fx(dmg, from)
	if state == "idle":
		_set_pose("hurt_0", 0.25)


func _overdrive() -> void:
	for g in ["supabase_wall", "supabase_rows", "supabase_bolts"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	_od_step = 0
	stomp(5.0)
	await get_tree().create_timer(0.5, false).timeout
	_od_step = 1
	var d: Node = Dialogue.say(get_parent(), [
		["SUPABASE", "Acceso denegado. Activando políticas...", "angry"],
		["SUPABASE", "¡ROW LEVEL SECURITY! Solo entras por donde yo diga.", "angry"],
	])
	await d.finished
	if state != "overdrive":
		return
	_od_step = 2
	screen_shake(6.0, 0.3)
	var s := Fx.Shield.new()
	s.boss = self
	spawn_helper(s, global_position)
	shield = s
	stomp(6.0)
	await get_tree().create_timer(0.8, false).timeout


# --- finale ---------------------------------------------------------------------------------

## "DROP TABLE boss;" -> tables collapse block by block -> "connection lost" -> core short-circuits, dark.
func _finale() -> void:
	_fin_step = 0
	var dt := Fx.DropTable.new()
	get_parent().add_child(dt)
	dt.global_position = Vector2(global_position.x, maxf(global_position.y - 300.0, hud_world_y() + 60.0))
	await get_tree().create_timer(1.4).timeout
	_fin_step = 1
	for i in 10:
		var f := Fx.Fragment.new()
		f.floor_y = global_position.y + randf_range(-6.0, 18.0)
		f.v = Vector2(randf_range(-160.0, 160.0), randf_range(-260.0, -80.0))
		f.spin = randf_range(-6.0, 6.0)
		get_parent().add_child(f)
		f.global_position = global_position + Vector2(randf_range(-60.0, 60.0), randf_range(-220.0, -60.0))
		if i % 3 == 0:
			stomp(2.5)
		await get_tree().create_timer(0.12).timeout
	dt.set("lost", true)
	for i in 4:
		var sp := Fx.Sparks.new()
		get_parent().add_child(sp)
		sp.global_position = core_point() + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		await get_tree().create_timer(0.18).timeout
	_fin_step = 2
	stomp(6.0)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.35, 0.36, 0.4, 1.0), 0.6)
	await get_tree().create_timer(1.6).timeout
	var tw2 := create_tween()
	tw2.tween_property(self, "modulate:a", 0.0, 0.6)
	tw2.parallel().tween_property(dt, "modulate:a", 0.0, 0.6)
	await tw2.finished
	if is_instance_valid(dt):
		dt.queue_free()
	for n in get_parent().get_children():
		if n is Fx.Fragment:
			n.queue_free()
