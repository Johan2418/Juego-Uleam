extends "res://scripts/tech/tech_boss.gd"
## TECNOLOGÍA · CHATGPT (biblioteca). One HP bar; ALUCINACIÓN at 50 %.
## Phase 1: bubbles (homing, slow enough to roll away from), text_wall (a row of bubbles sweeps down with
## one gap), regenerate (the regen icon spins over it: the running pattern is cancelled and another starts).
## ALUCINACIÓN: three glitch clones. Only the real one takes damage; its tell is the blinking text cursor.
## A hit on a clone pops it into tokens (0 damage) and it comes back a few seconds later. Every few seconds
## the real one swaps places with a clone, and clones fire the odd bubble.
## Finale: endless reply -> "Something went wrong. Regenerate?" -> it crumbles into tokens.
## Art: assets/sprites/bosses/chatgpt/ (tools/slice_tech_sheets.py). No class_name.

const Fx := preload("res://scripts/tech/boss_chatgpt_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

const CLONES := 3
## clone_glitch drawn feet-down (202 px) + its bob/orbit.
const CLONE_HEIGHT := 215.0
const SHUFFLE_EVERY := 7.0
const CLONE_SHOT_EVERY := 4.5

## [first pattern, the one that replaced it] of the last regenerate (bots read it).
var regen_log: Array = []
## Hazards removed by regenerate so far.
var regen_cleared: int = 0

var _pose := ""
var _pose_until := 0.0
var _od_step := 0
var _fin_step := 0
var _pattern: Array = []
var _shuffle_t := SHUFFLE_EVERY
var _clone_shot_t := CLONE_SHOT_EVERY
var _atk_tok := 0


func _init() -> void:
	max_hp = 110
	move_speed = 80.0
	attack_gap = [1.5, 1.1]


func kind() -> String:
	return "chatgpt"


func overdrive_title() -> String:
	return "ALUCINACIÓN"


func attacks(_p: int) -> Array[String]:
	var out: Array[String] = ["bubbles", "text_wall", "regenerate"]
	return out


func has_art() -> bool:
	return Spr.tex("boss_chatgpt_idle_0") != null


func lock_point() -> Vector2:
	return global_position + CENTER


func cursor_tell() -> bool:
	return phase >= 2 and state not in ["final", "dead"]


func frame_name() -> String:
	if state == "overdrive":
		return ["od_0", "od_1", "od_2", "od_idle_0"][clampi(_od_step, 0, 3)]
	if state in ["final", "dead"]:
		return "fin_%d" % clampi(_fin_step, 0, 2)
	if _pose != "" and _t < _pose_until:
		return _pose
	if _moving():
		return "move_%d" % (int(_t * (9.0 if moving_fast else 5.0)) % 2)
	# idle at a varied rate (never a metronome), with the odd cast flourish
	var k := _t * 2.4 + sin(_t * 0.7) * 1.3
	if fmod(_t, 6.5) > 6.0:
		return "cast_0"
	return "idle_%d" % (int(k) % 2)


func _set_pose(p: String, time: float) -> void:
	_pose = p
	_pose_until = _t + time


func head_point() -> Vector2:
	return Vector2(0, -205)


func _move_puff(at: Vector2) -> void:
	var tk := Fx.Tokens.new()
	tk.count = 3
	tk.spread = 60.0
	tk.life = 0.5
	get_parent().add_child(tk)
	tk.global_position = at


## Blinking text cursor next to the knot: only the real one has it (phase 2 tell).
func draw_overlay(ci: CanvasItem) -> void:
	if not cursor_tell() or fmod(_t, 0.6) > 0.38:
		return
	var c := Fx.tex("cursor_blink")
	var at := Vector2(46, -200)
	if c:
		Spr.draw_centered(ci, c, at, false, 1.6)
	else:
		ci.draw_rect(Rect2(at - Vector2(3, 14), Vector2(6, 28)), Color.WHITE)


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
	_set_pose("taunt_0", 3.0)
	var d: Node = Dialogue.say(get_parent(), [
		["CHATGPT", "¡Hola! ¿En qué puedo ayudarte hoy?", "neutral"],
		["CHATGPT", "¿Una pelea? Claro. Aquí tienes una pelea detallada, en tres párrafos y con viñetas.", "neutral"],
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
	_atk_tok = _tok
	match pick:
		"bubbles":
			await _bubbles(_atk_tok)
		"text_wall":
			await _text_wall(_atk_tok)
		"regenerate":
			await _regenerate(_atk_tok)


## Anticipation (atk_a_0 / atk_heavy_0 + head glow) -> release (atk_a_1 / atk_heavy_1) -> recovery.
func _bubbles(tok: int) -> void:
	var heavy := phase >= 2
	_set_pose("atk_heavy_0" if heavy else "atk_a_0", 0.45)
	if not await windup(0.45):
		return
	_set_pose("atk_heavy_1" if heavy else "atk_a_1", 0.45)
	release(heavy)
	_fire_bubbles(5 if heavy else 3)
	if not await _wait(0.45, tok):
		return
	_set_pose("cast_0", 0.35)
	await _wait(0.45, tok)


func _fire_bubbles(n: int) -> void:
	var tg := target()
	var base := Vector2.DOWN if tg == null else (tg.global_position - global_position).normalized()
	for i in n:
		var b := Fx.Bubble.new()
		b.boss = self
		b.target = tg
		b.dir = base.rotated((i - (n - 1) * 0.5) * 0.45)
		spawn_helper(b, global_position + CENTER + b.dir * 60.0)
		_pattern.append(b)


## One bubble from a clone (phase 2): same slow homing bubble.
func fire_bubble_from(at: Vector2) -> void:
	var b := Fx.Bubble.new()
	b.boss = self
	b.target = target()
	b.speed = 105.0
	spawn_helper(b, at)


## Raises its hands while the wall builds bubble by bubble, then pushes it (atk_b_0 -> atk_b_1).
func _text_wall(tok: int) -> void:
	_set_pose("atk_b_0", 0.95)
	var w := _spawn_wall()
	if not await windup(float(w.get("warn"))):
		return
	_set_pose("atk_b_1", 0.8)
	release(true)
	if not await _wait(0.9, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


func _spawn_wall() -> Node2D:
	var w := Fx.Wall.new()
	w.boss = self
	w.arena = arena_rect
	var tg := target()
	var cx := tg.global_position.x if tg else 0.0
	w.gap_x = clampf(cx + randf_range(-260.0, 260.0), arena_rect.position.x + 90.0, arena_rect.end.x - 90.0)
	w.gap_w = 110.0 if phase >= 2 else 130.0
	w.speed = 170.0 if phase >= 2 else 150.0
	spawn_helper(w, Vector2.ZERO)
	_pattern.append(w)
	return w


func _start_pattern(p: String) -> void:
	if p == "bubbles":
		_set_pose("atk_a_1", 0.45)
		release()
		_fire_bubbles(5 if phase >= 2 else 3)
	else:
		_set_pose("atk_b_1", 0.6)
		release()
		_spawn_wall()


## Starts one pattern; the regen icon spins up over the head (accelerating), flash, the pattern dissolves
## and another one starts (atk_c_0 gather -> atk_c_1 snap).
func _regenerate(tok: int) -> void:
	regen_log = []
	_pattern.clear()
	var first := "bubbles" if randf() < 0.5 else "text_wall"
	regen_log.append(first)
	_set_pose("atk_a_0" if first == "bubbles" else "atk_b_0", 0.35)
	if not await windup(0.35):
		return
	_start_pattern(first)
	if not await _wait(0.6, tok):
		return
	_set_pose("atk_c_0", 0.9)
	var icon := Fx.RegenIcon.new()
	var at := global_position + head_point() + Vector2(0, -70)
	at.y = maxf(at.y, hud_world_y() + 45.0)
	spawn_helper(icon, at)
	if not await windup(0.8):
		return
	_set_pose("atk_c_1", 0.55)
	release(true)
	GameFeel.flash(rig, 0.18, Color(0.8, 1.0, 0.9))
	Epic.ring(get_parent(), global_position + head_point(), accent().lightened(0.4), 160.0, 0.35, 6.0)
	for n in _pattern:
		if is_instance_valid(n):
			n.call("dissolve")
			regen_cleared += 1
	_pattern.clear()
	var second := "text_wall" if first == "bubbles" else "bubbles"
	regen_log.append(second)
	if not await _wait(0.2, tok):
		return
	_start_pattern(second)
	if not await _wait(0.8, tok):
		return
	_set_pose("cast_0", 0.3)
	await _wait(0.35, tok)


func _hit_fx(dmg: int, from: Vector2) -> void:
	super._hit_fx(dmg, from)
	if state == "idle":
		_set_pose("hurt_0", 0.2)


# --- ALUCINACIÓN ------------------------------------------------------------------------------

func _overdrive() -> void:
	for n in _pattern:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_pattern.clear()
	for b in get_tree().get_nodes_in_group("chatgpt_bubble"):
		b.queue_free()
	_od_step = 0
	await get_tree().create_timer(0.5, false).timeout
	_od_step = 1
	GameFeel.flash(rig, 0.3, Color(0.6, 1.0, 0.8))
	var d: Node = Dialogue.say(get_parent(), [
		["CHATGPT", "Según mis fuentes... hay cuatro de mí. Fuentes: yo mismo.", "angry"],
		["CHATGPT", "¡ALUCINACIÓN! A ver si adivinas cuál es el de verdad.", "angry"],
	])
	await d.finished
	if state != "overdrive":
		return
	_od_step = 2
	pulse_squash(Vector2(1.25, 0.8), 0.08, 0.5)
	screen_shake(6.0, 0.3)
	await get_tree().create_timer(0.35, false).timeout
	_spawn_clones()   # they split off the body and fan out
	_od_step = 3
	await get_tree().create_timer(0.8, false).timeout


func _clones() -> Array:
	return _helpers.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node).is_in_group("chatgpt_clone"))


## Tops the clones up to CLONES (never more). They split off the body and glide out to their spots.
func _spawn_clones() -> void:
	var have := _clones().size()
	for i in range(have, CLONES):
		var c := Fx.Clone.new()
		c.boss = self
		c.arena = arena_rect
		spawn_helper(c, global_position)
		c.call("glide_to", free_spot(), 0.55, true)


## A spot on the floor away from the players and the boss (clones appear / come back here).
func free_spot() -> Vector2:
	var best := Vector2.ZERO
	var best_d := -1.0
	for i in 18:
		var p := clear_spot(Vector2(randf_range(arena_rect.position.x + 120.0, arena_rect.end.x - 120.0),
			randf_range(arena_rect.position.y + 230.0, arena_rect.position.y + 470.0)), CLONE_HEIGHT)
		var d := p.distance_to(global_position)
		for pl in CoopBoss.targets(get_tree()):
			d = minf(d, p.distance_to((pl as Node2D).global_position) * 1.2)
		for c in _clones():
			d = minf(d, p.distance_to(c.call("home")) * 0.8)   # clones keep apart (orbits are ~46 px)
		if d > best_d:
			best_d = d
			best = p
	return best


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if phase < 2 or state not in ["idle", "attack"]:
		return
	_shuffle_t -= delta
	if _shuffle_t <= 0.0:
		_shuffle_t = SHUFFLE_EVERY
		_shuffle()
	_clone_shot_t -= delta
	if _clone_shot_t <= 0.0:
		_clone_shot_t = CLONE_SHOT_EVERY
		var live := _clones().filter(func(c: Node) -> bool: return not bool(c.get("popped")))
		if not live.is_empty():
			var c: Node2D = live[randi() % live.size()]
			fire_bubble_from(c.global_position + Vector2(0, -110))


## The real one swaps places with a clone: both dash across with afterimages (a short shuffle).
func _shuffle() -> void:
	if state != "idle":
		return
	var live := _clones().filter(func(c: Node) -> bool: return not bool(c.get("popped")))
	if live.is_empty():
		return
	var c: Node2D = live[randi() % live.size()]
	var mine := global_position
	var theirs: Vector2 = c.call("home")
	c.call("glide_to", mine, 0.35, true)
	reposition(true, theirs)
	GameFeel.flash(rig, 0.15, Color(0.6, 1.0, 0.8))


# --- finale ---------------------------------------------------------------------------------

## Endless reply -> "Something went wrong. Regenerate?" -> crumbles into tokens.
func _finale() -> void:
	_fin_step = 0
	var reply := Fx.ReplyStream.new()
	get_parent().add_child(reply)
	reply.global_position = global_position
	await get_tree().create_timer(1.8).timeout
	_fin_step = 1
	var box := Fx.ErrorBox.new()
	get_parent().add_child(box)
	box.global_position = global_position + Vector2(190, -10)
	GameFeel.flash(rig, 0.2, Color(1, 0.6, 0.6))
	await get_tree().create_timer(2.0).timeout
	_fin_step = 2
	if is_instance_valid(reply):
		reply.queue_free()
	for i in 3:
		var tk := Fx.Tokens.new()
		tk.count = 26
		tk.spread = 260.0
		tk.life = 1.3
		get_parent().add_child(tk)
		tk.global_position = global_position + Vector2(randf_range(-40, 40), -60 - i * 60)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	await tw.finished
	if is_instance_valid(box):
		box.queue_free()
