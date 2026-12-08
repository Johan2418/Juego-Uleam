extends CharacterBody2D
## Shared base of the TECNOLOGÍA bosses (ChatGPT, Claude, Gemini, Cursor, Supabase).
## Same contract as the other bosses for boss_arena.gd / boss_hud.gd: signals, hp / MAX_HP / phase / state,
## set_player, start_intro, begin_fight, pause_ai, take_hit, hurt_player, debug_next_phase (F2), music_variant,
## accent, phase_title. Differences: one HP bar (no phase ticks) and ONE overdrive event at 50% HP:
## a single hit can't skip it (HP clamps to floor(max_hp * 0.5)), it fires once, and while _overdrive() runs
## the boss is invulnerable, its AI is paused and players can neither deal nor take damage.
## Each boss: extends "res://scripts/tech/tech_boss.gd" and overrides the hooks below. No class_name.
##   kind(), attacks(phase), _do_attack(name) (await-able), _overdrive() (await-able cinematic),
##   _finale() (await-able, unique per boss), _cleanup() (call super), target() (nearest living player).
## Body animation (shared, procedural, layered on the sprite frames): idle bob + sway, tilt toward the
## movement, squash & stretch, recoil + shake on hits, a glow on the head while charging, afterimages and
## puffs on dashes, and eased repositioning between attacks (glide or dash). Attacks use
## windup() -> release() -> recover; heavy releases call screen_shake().

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int, title: String)
signal stunned
signal staggered
signal intro_finished
signal defeated

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")

const OVERDRIVE_AT := 0.5
## Screen y of the boss HUD's bottom edge (boss_hud.gd: y 6 + H 96) and the clearance kept below it.
const HUD_BOTTOM := 102.0
const HUD_MARGIN := 12.0
## Poses an idle/attacking boss can show (their tallest one decides how high it may stand).
const FIGHT_POSES := ["idle_0", "idle_1", "move_0", "move_1", "cast_0", "hurt_0", "taunt_0",
	"atk_a_0", "atk_a_1", "atk_b_0", "atk_b_1", "atk_c_0", "atk_c_1", "atk_heavy_0", "atk_heavy_1"]
const OD_POSES := ["od_0", "od_1", "od_2", "od_idle_0", "od_idle_1"]
const FIN_POSES := ["fin_0", "fin_1", "fin_2"]
## Largest squash stretch (release) — the HUD clearance assumes it.
const MAX_STRETCH := 1.18
## texture path -> content top relative to the anchor (negative px)
static var _tops: Dictionary = {}
var _heights: Dictionary = {}
## Movement tweens write this, not global_position: every write is kept clear of the HUD.
var move_pos: Vector2:
	get:
		return global_position
	set(v):
		global_position = keep_clear(v)
## States in which the boss takes no damage and deals none.
const LOCKED := ["intro", "overdrive", "dead", "paused", "final"]
const CENTER := Vector2(0, -110)

var max_hp: int = 120
## Same name the arena and the HUD read on every boss.
var MAX_HP: int:
	get:
		return max_hp
var hp: int = 120
var phase: int = 1
## intro | idle | attack | overdrive | dazed | stunned | paused | final | dead
var state: String = "intro"
var overdrive_done: bool = false
var arena_rect: Rect2 = Rect2(-500, -310, 1000, 620)
## Current target (the arena calls set_player once per player; attacks re-aim with target()).
var player: CharacterBody2D
var players: Array = []
## Read by the arena/HUD on every boss (weak point x2, rage tint).
var tank_open: bool = false
var enraged: bool = false
## true = the sprite is mirrored (art faces the viewer; flip follows the target side).
var flip: bool = false
var move_speed: float = 90.0
var attack_gap: Array = [1.4, 1.0]   ## seconds between attacks in phase 1 / 2
var rig: Node2D

var _tok: int = 0
var _cd: float = 1.0
var _t: float = 0.0
var _helpers: Array = []
var _locked_players: Array = []

# --- body animation (read by Rig) ---
var squash: Vector2 = Vector2.ONE
var recoil: Vector2 = Vector2.ZERO
var shake: float = 0.0
## 0..1: charge glow on the head (anticipation tell).
var glow: float = 0.0
## true while dashing: afterimages + puffs.
var moving_fast: bool = false
## Moves done by reposition() (bots read it).
var moves: int = 0
## Bots: true = the AI never starts an attack on its own (scripted start_attack still works).
var hold_attacks: bool = false
var _move_tw: Tween
var _sq_tw: Tween
var _ghost_t: float = 0.0
var _last_pos: Vector2 = Vector2.ZERO
var _vx: float = 0.0


# --- Hooks (override in each boss) -------------------------------------------------

func kind() -> String:
	return "tech"


func display_name() -> String:
	return TechData.boss_name(kind())


func accent() -> Color:
	return TechData.accent(kind())


func facts() -> Array:
	return TechData.facts(kind())


func attacks(_phase: int) -> Array[String]:
	return []


func _do_attack(_name: String) -> void:
	await get_tree().create_timer(0.5, false).timeout


func _overdrive() -> void:
	await get_tree().create_timer(1.0, false).timeout


func _finale() -> void:
	await get_tree().create_timer(0.6).timeout


## Removes everything the boss spawned (clones, twins, mini cursors, shields...). Subclasses call super.
func _cleanup() -> void:
	for h in _helpers:
		if is_instance_valid(h):
			(h as Node).queue_free()
			if (h as Node).is_in_group("tech_helper"):
				(h as Node).remove_from_group("tech_helper")
	_helpers.clear()
	_lock_players(false)


## Where the anticipation glow sits, relative to the feet anchor.
func head_point() -> Vector2:
	return Vector2(0, -190)


## Puff while moving fast (tokens, bubbles, sparks...). Override per boss.
func _move_puff(_at: Vector2) -> void:
	pass


## Pose drawn by the rig: Spr.tex("boss_<kind>_" + frame_name()). Bosses override it per state.
func frame_name() -> String:
	return "idle_%d" % (int(_t * 3.0) % 2)


func phase_title(i: int) -> String:
	return "Modo normal" if i <= 0 else overdrive_title()


func overdrive_title() -> String:
	return "%s · OVERDRIVE" % display_name()


## "" = the arena's normal loop (<kind>_p1 / _p2 / _win).
func music_variant(_part: String) -> String:
	return ""


# --- Setup -------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	z_index = 1
	collision_layer = 3
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	hp = max_hp
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(120, 30)
	shape.shape = r
	shape.position = Vector2(0, -15)
	add_child(shape)
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 2
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(150, 220)
	hs.shape = hr
	hs.position = CENTER
	hurt.add_child(hs)
	add_child(hurt)
	GameFeel.add_shadow(self, Vector2(0, -2), Vector2(70, 14))
	rig = Rig.new()
	rig.boss = self
	add_child(rig)


func _exit_tree() -> void:
	_cleanup()


func set_player(p: CharacterBody2D) -> void:
	player = p
	if not players.has(p):
		players.append(p)


## Adds a node the boss owns (clone, twin, mini cursor...) next to it; _cleanup() frees it.
func spawn_helper(n: Node2D, at: Vector2) -> Node2D:
	n.add_to_group("tech_helper")
	n.position = at - (get_parent() as Node2D).global_position   # placed before _ready runs
	get_parent().add_child(n)
	n.global_position = at
	_helpers.append(n)
	return n


# --- Flow ----------------------------------------------------------------------------

func start_intro(skip: bool) -> void:
	state = "intro"
	if skip:
		await get_tree().create_timer(0.6).timeout
	else:
		modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 1.0, 1.0)
		await tw.finished
		await get_tree().create_timer(0.5).timeout
	intro_finished.emit()


func begin_fight() -> void:
	state = "idle"
	_cd = 1.0
	# arena spawn point (0, -40) is under the HUD for a tall boss: settle into the middle band
	reposition(false, clear_spot(global_position, poses_height(fight_poses())))


func pause_ai() -> void:
	_interrupt()
	_cleanup()
	if state != "dead":
		state = "paused"


func _interrupt() -> void:
	_tok += 1
	velocity = Vector2.ZERO
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	moving_fast = false
	glow = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		"idle":
			_ai_move(delta)
			_cd -= delta
			if _cd <= 0.0 and not _moving() and not hold_attacks:
				var list := attacks(phase)
				if list.is_empty():
					_cd = 1.0
				else:
					start_attack(list[randi() % list.size()])
		_:
			velocity = Vector2.ZERO


## Idle movement between repositions: none by default (the body bobs in the rig); bosses may override.
func _ai_move(_delta: float) -> void:
	pass


func _process(delta: float) -> void:
	# horizontal speed for the tilt (tweens move the body without velocity)
	var dx := (global_position.x - _last_pos.x) / maxf(delta, 0.0001)
	_last_pos = global_position
	_vx = lerpf(_vx, dx, minf(1.0, delta * 10.0))
	shake = maxf(0.0, shake - delta * 30.0)
	if rig:
		var bob := Vector2(sin(_t * 1.15) * 5.0 + sin(_t * 0.43) * 3.0, sin(_t * 2.3) * 6.0 - 5.0)
		if state == "dead":
			bob = Vector2.ZERO
		var jit := Vector2(randf_range(-shake, shake), randf_range(-shake, shake) * 0.6) if shake > 0.0 else Vector2.ZERO
		rig.position = bob + recoil + jit
		rig.rotation = lerpf(rig.rotation, clampf(_vx / 900.0, -0.16, 0.16), minf(1.0, delta * 8.0))
		rig.scale = squash
		# safety net: never under the boss HUD (cameras move; targets are already clear)
		if state not in ["intro", "dead"]:
			# the camera moves too: re-check every frame (movement itself goes through move_pos)
			global_position = keep_clear(global_position)
	if moving_fast:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.05
			_afterimage()
			_move_puff(global_position + Vector2(randf_range(-30, 30), -20))


func _moving() -> bool:
	return _move_tw != null and _move_tw.is_valid() and _move_tw.is_running()


## Squash & stretch pulse: to `to` in `t_in`, back to 1 in `t_out`.
func pulse_squash(to: Vector2, t_in: float = 0.08, t_out: float = 0.3) -> void:
	if _sq_tw and _sq_tw.is_valid():
		_sq_tw.kill()
	_sq_tw = create_tween()
	_sq_tw.tween_property(self, "squash", to, t_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_sq_tw.tween_property(self, "squash", Vector2.ONE, t_out).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Anticipation: pulls back (squash), charges the head glow. Returns false if the attack was cancelled.
func windup(time: float) -> bool:
	var tok := _tok
	if _sq_tw and _sq_tw.is_valid():
		_sq_tw.kill()
	_sq_tw = create_tween()
	_sq_tw.tween_property(self, "squash", Vector2(1.12, 0.88), time * 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(self, "glow", 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(self, "recoil", Vector2(0, 8), time).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(time, false).timeout
	return tok == _tok and is_inside_tree() and state == "attack"


## Release: stretch, glow off, recoil back; heavy = light screen shake.
func release(heavy: bool = false) -> void:
	pulse_squash(Vector2(0.86, 1.18), 0.06, 0.35)
	create_tween().tween_property(self, "glow", 0.0, 0.25)
	create_tween().tween_property(self, "recoil", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if heavy:
		screen_shake(5.0, 0.22)


## Light screen shake (camera offset), readable.
func screen_shake(strength: float, time: float) -> void:
	if not is_inside_tree():
		return
	for c in Epic.cams(get_tree()):
		var cam: Camera2D = c
		var tw := cam.create_tween()
		var n := maxi(3, int(time / 0.035))
		for i in n:
			var k := strength * (1.0 - float(i) / n)
			tw.tween_property(cam, "offset", Vector2(randf_range(-k, k), randf_range(-k, k)), 0.035)
		tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)


## Ghost of the current pose (dashes, shuffles).
func _afterimage() -> void:
	if rig == null or not is_inside_tree():
		return
	var g := Ghost.new()
	g.tex = Spr.tex("boss_%s_%s" % [kind(), frame_name()])
	g.col = accent()
	g.scale = rig.scale
	g.rotation = rig.rotation
	get_parent().add_child(g)
	g.global_position = global_position + rig.position


# --- keeping clear of the boss HUD -----------------------------------------------------

## Content top of a pose texture relative to its anchor (the image centre), from its pixels (cached).
static func content_top(tex: Texture2D) -> float:
	if tex == null:
		return -240.0
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if not _tops.has(key):
		var img := tex.get_image()
		var top := 0.0
		if img:
			top = float(img.get_used_rect().position.y) - tex.get_height() * 0.5
		_tops[key] = top
	return _tops[key]


## Tallest content over `poses` (px above the anchor, positive). Cached per list.
func poses_height(poses: Array) -> float:
	var key := ",".join(poses)
	if _heights.has(key):
		return _heights[key]
	var h := 0.0
	for p in poses:
		var tex: Texture2D = Spr.tex("boss_%s_%s" % [kind(), p])
		if tex:
			h = maxf(h, -content_top(tex))
	h = h if h > 0.0 else 240.0
	_heights[key] = h
	return h


## Poses this boss may show while idle/attacking (override to add phase-2 idle frames, etc.).
func fight_poses() -> Array:
	return FIGHT_POSES


## Height the HUD clearance assumes right now: the tallest pose the boss may switch to in this state.
func guard_height() -> float:
	match state:
		"overdrive":
			return poses_height(OD_POSES)
		"final", "dead":
			return poses_height(FIN_POSES)
	return poses_height(fight_poses())


## World y of the HUD's bottom edge (+ margin) in the highest camera view.
func hud_world_y(margin: float = HUD_MARGIN) -> float:
	var y := -INF
	if is_inside_tree():
		for c in Epic.cams(get_tree()):
			var cam: Camera2D = c
			var z := maxf(0.01, cam.zoom.y)
			var top := cam.get_screen_center_position().y - 360.0 / z
			y = maxf(y, top + (HUD_BOTTOM + margin) / z)
	return y if y > -INF else arena_rect.position.y


## Top of what is drawn right now (pose content, bob, squash), in world y.
func sprite_top_world() -> float:
	var tex: Texture2D = Spr.tex("boss_%s_%s" % [kind(), frame_name()])
	var off := rig.position.y if rig else 0.0
	var sy := squash.y if rig else 1.0
	return global_position.y + off + content_top(tex) * sy


## A feet position pushed down (if needed) so the tallest pose of this state, fully stretched, clears the HUD.
func keep_clear(p: Vector2) -> Vector2:
	if not is_inside_tree() or state in ["intro", "dead"]:
		return p
	var off := rig.position.y if rig else 0.0
	var top := p.y + off - guard_height() * MAX_STRETCH
	var over := hud_world_y(HUD_MARGIN) - top
	if over > 0.0:
		p.y += over
	return p


## Lowest-allowed-height feet y for content `height` px tall (plus room for bob and stretch).
func clear_y(height: float) -> float:
	return hud_world_y() + height * MAX_STRETCH + 14.0


## Pushes a spot down so a boss/helper `height` px tall stays below the HUD; biased to the middle band.
func clear_spot(p: Vector2, height: float) -> Vector2:
	var lo := clear_y(height)
	p.x = clampf(p.x, arena_rect.position.x + 110.0, arena_rect.end.x - 110.0)
	p.y = clampf(maxf(p.y, lo), arena_rect.position.y + 120.0, arena_rect.end.y - 150.0)
	return p


## A spot on the open floor to move to: around the target, in the middle band of the floor, below the
## HUD, never a tiny step.
func pick_spot() -> Vector2:
	var tg := target()
	var center := tg.global_position if tg else arena_rect.get_center()
	var h := poses_height(fight_poses())
	var lo := clear_y(h)
	var band := Vector2(lo, maxf(lo, minf(lo + 140.0, arena_rect.end.y - 150.0)))
	var best := global_position
	for i in 12:
		var p := Vector2(center.x + randf_range(-300.0, 300.0), randf_range(band.x, band.y))
		p = clear_spot(p, h)
		if p.distance_to(global_position) >= 130.0 and p.distance_to(center) >= 150.0:
			return p
		best = p
	return best


## Before a tall cinematic (overdrive / finale): glide down so those poses clear the HUD too.
func _stage_for(poses: Array) -> void:
	var to := clear_spot(global_position, poses_height(poses))
	if to.y <= global_position.y + 1.0:
		return
	var tw := create_tween()
	tw.tween_property(self, "move_pos", to, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


## Moves with an eased tween: a glide, or a quick dash with afterimages and a landing squash.
func reposition(dash: bool = false, to: Vector2 = Vector2.INF) -> void:
	if to == Vector2.INF:
		to = pick_spot()
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	moves += 1
	var dist := global_position.distance_to(to)
	_move_tw = create_tween()
	if dash:
		moving_fast = true
		pulse_squash(Vector2(1.15, 0.85), 0.06, 0.1)
		_move_tw.tween_property(self, "move_pos", to, clampf(dist / 900.0, 0.18, 0.32)).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_move_tw.tween_callback(func() -> void:
			moving_fast = false
			pulse_squash(Vector2(1.22, 0.8), 0.05, 0.4))
	else:
		_move_tw.tween_property(self, "move_pos", to, clampf(dist / 260.0, 0.45, 1.0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Called when an attack ends: short recovery, then a new spot (glide, sometimes a dash).
func _after_attack() -> void:
	pulse_squash(Vector2(1.06, 0.94), 0.1, 0.3)
	reposition(randf() < 0.35)


func start_attack(pick: String) -> void:
	if state in LOCKED:
		return
	var tg := target()
	if tg:
		player = tg
	if _move_tw and _move_tw.is_valid():
		_move_tw.kill()
	moving_fast = false
	_tok += 1
	var tok := _tok
	state = "attack"
	await _do_attack(pick)
	if tok == _tok and state == "attack" and is_inside_tree():
		state = "idle"
		_cd = float(attack_gap[clampi(phase - 1, 0, attack_gap.size() - 1)])
		_after_attack()


## Nearest living player (co-op: never a downed one).
func target() -> Node2D:
	var best: Node2D = null
	var bd := INF
	for p in (CoopBoss.targets(get_tree()) if is_inside_tree() else []):
		var d := (p as Node2D).global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = p
	return best


# --- Damage ----------------------------------------------------------------------------

func overdrive_hp() -> int:
	return int(floor(max_hp * OVERDRIVE_AT))


func take_hit(amount: int, from: Vector2) -> void:
	if state in LOCKED:
		GameFeel.flash(rig, 0.08, Color(0.6, 0.6, 0.7))
		return
	var dmg := amount * (2 if tank_open else 1)
	var new_hp := maxi(0, hp - dmg)
	if not overdrive_done:
		new_hp = maxi(new_hp, overdrive_hp())   # one hit can't skip the event
	hp = new_hp
	hp_changed.emit(hp, max_hp)
	_hit_fx(dmg, from)
	if not overdrive_done and hp <= overdrive_hp():
		_start_overdrive()
		return
	if hp <= 0:
		_die()


func _hit_fx(dmg: int, from: Vector2) -> void:
	var center := global_position + CENTER
	var toward := from - center
	toward = Vector2.DOWN if toward.length() < 0.01 else toward.normalized()
	GameFeel.flash(rig, 0.1, Color(1.0, 0.95, 0.9))
	GameFeel.hit_stop(get_tree(), 0.03 + 0.02 * mini(dmg, 3))
	# recoil away from the hit + a quick shake; finishers/specials (>= 3) hit harder
	var big := dmg >= 3
	recoil = -toward * (22.0 if big else 9.0)
	create_tween().tween_property(self, "recoil", Vector2.ZERO, 0.3 if big else 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shake = maxf(shake, 7.0 if big else 3.5)
	pulse_squash(Vector2(0.9, 1.1) if big else Vector2(0.95, 1.05), 0.05, 0.25)
	var num := BossFx.DmgNumber.new()
	num.text = str(dmg)
	get_parent().add_child(num)
	num.global_position = center + toward * 40.0 + Vector2(0, -40)
	var sp := BossFx.Sparks.new()
	sp.dir = toward
	get_parent().add_child(sp)
	sp.global_position = center + toward * 50.0


func hurt_player(amount: int, from: Vector2, unblockable: bool = false) -> void:
	if state in LOCKED or player == null or not is_instance_valid(player):
		return
	player.call("take_hit", amount, from, unblockable)


func _start_overdrive() -> void:
	overdrive_done = true
	_interrupt()
	state = "overdrive"
	phase = 2
	_lock_players(true)
	phase_changed.emit(2, overdrive_title())
	await _stage_for(OD_POSES)
	if state != "overdrive" or not is_inside_tree():
		return
	await _overdrive()
	if state != "overdrive" or not is_inside_tree():
		return   # paused / left during the cinematic
	_lock_players(false)
	state = "idle"
	_cd = 0.8


## Freezes the players (no attacks, no movement) during the cinematic.
func _lock_players(on: bool) -> void:
	if on:
		for p in (get_tree().get_nodes_in_group("player") if is_inside_tree() else []):
			if is_instance_valid(p) and (p as Node).is_physics_processing():
				p.set_physics_process(false)
				p.set_process_unhandled_input(false)
				if p is CharacterBody2D:
					(p as CharacterBody2D).velocity = Vector2.ZERO
				_locked_players.append(p)
	else:
		for p in _locked_players:
			if is_instance_valid(p):
				p.set_physics_process(true)
				p.set_process_unhandled_input(true)
		_locked_players.clear()


func debug_next_phase() -> void:
	if state not in ["idle", "attack"]:
		return
	if not overdrive_done:
		hp = overdrive_hp()
		hp_changed.emit(hp, max_hp)
		_start_overdrive()
		return
	hp = 1
	state = "idle"
	take_hit(1, global_position)


func _die() -> void:
	_interrupt()
	_cleanup()
	remove_from_group("enemies")
	state = "final"
	await _stage_for(FIN_POSES)
	await _finale()
	state = "dead"
	defeated.emit()


# ==================================================================================
## Placeholder body until the boss sheets exist: idle sprite if present, otherwise an accent emblem.
class Rig extends Node2D:
	const St := preload("res://scripts/ui/ui_style.gd")
	var boss: Node

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if boss == null:
			return
		var k: String = boss.call("kind")
		var t: float = boss.get("_t")
		var tex: Texture2D = Spr.tex("boss_%s_%s" % [k, str(boss.call("frame_name"))])
		var g: float = boss.get("glow")
		if g > 0.01:
			var hp2: Vector2 = boss.call("head_point")
			var col2: Color = boss.call("accent")
			draw_circle(hp2, 46.0 + 8.0 * sin(t * 20.0), Color(col2.lightened(0.4), 0.35 * g))
			draw_circle(hp2, 30.0, Color(1, 1, 1, 0.3 * g))
		if tex:
			# tech poses carry their ground anchor at the image centre (tools/slice_tech_sheets.py)
			Spr.draw_centered(self, tex, Vector2.ZERO, bool(boss.get("flip")))
			if boss.has_method("draw_overlay"):
				boss.call("draw_overlay", self)
			return
		var col: Color = boss.call("accent")
		var c := Vector2(0, -110 + sin(t * 2.0) * 4.0)
		if int(boss.get("phase")) >= 2:
			draw_circle(c, 92 + sin(t * 8.0) * 4.0, Color(col, 0.25))
		draw_circle(c, 70, Color(0.08, 0.09, 0.13))
		draw_arc(c, 70, 0, TAU, 48, col, 6.0)
		var nm: String = boss.call("display_name")
		St.title(self, c + Vector2(0, 26), nm.substr(0, 1), 72, col, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 140, 0.0)
		if boss.has_method("draw_overlay"):
			boss.call("draw_overlay", self)


## Fading copy of a pose (dash afterimage).
class Ghost extends Node2D:
	var tex: Texture2D
	var col := Color.WHITE
	var life := 0.3
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if tex == null:
			return
		var a := 0.45 * (1.0 - _t / life)
		draw_texture(tex, -tex.get_size() * 0.5, Color(col.lightened(0.5), a))
