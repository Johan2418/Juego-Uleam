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

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int, title: String)
signal stunned
signal staggered
signal intro_finished
signal defeated

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")

const OVERDRIVE_AT := 0.5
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


func pause_ai() -> void:
	_interrupt()
	_cleanup()
	if state != "dead":
		state = "paused"


func _interrupt() -> void:
	_tok += 1
	velocity = Vector2.ZERO


func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		"idle":
			_ai_move(delta)
			_cd -= delta
			if _cd <= 0.0:
				var list := attacks(phase)
				if list.is_empty():
					_cd = 1.0
				else:
					start_attack(list[randi() % list.size()])
		_:
			velocity = Vector2.ZERO


## Default movement: drifts toward the target, keeping some distance.
func _ai_move(_delta: float) -> void:
	var tg := target()
	if tg == null:
		return
	var to := tg.global_position + Vector2(0, -180) - global_position
	velocity = to.normalized() * move_speed if to.length() > 30.0 else Vector2.ZERO
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_rect.position.x + 90.0, arena_rect.end.x - 90.0)
	global_position.y = clampf(global_position.y, arena_rect.position.y + 220.0, arena_rect.end.y - 40.0)


func start_attack(pick: String) -> void:
	if state in LOCKED:
		return
	var tg := target()
	if tg:
		player = tg
	_tok += 1
	var tok := _tok
	state = "attack"
	await _do_attack(pick)
	if tok == _tok and state == "attack" and is_inside_tree():
		state = "idle"
		_cd = float(attack_gap[clampi(phase - 1, 0, attack_gap.size() - 1)])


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
		if tex:
			# tech poses carry their ground anchor at the image centre (tools/slice_tech_sheets.py)
			Spr.draw_centered(self, tex, Vector2.ZERO, bool(boss.get("flip")))
			return
		var col: Color = boss.call("accent")
		var c := Vector2(0, -110 + sin(t * 2.0) * 4.0)
		if int(boss.get("phase")) >= 2:
			draw_circle(c, 92 + sin(t * 8.0) * 4.0, Color(col, 0.25))
		draw_circle(c, 70, Color(0.08, 0.09, 0.13))
		draw_arc(c, 70, 0, TAU, 48, col, 6.0)
		var nm: String = boss.call("display_name")
		St.title(self, c + Vector2(0, 26), nm.substr(0, 1), 72, col, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 140, 0.0)
