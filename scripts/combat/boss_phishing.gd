extends CharacterBody2D
## Boss de la Historia nº 2: PHISHING (Lab. de biología marina, Ciencias del Mar B-10).
## Un pez abisal (rape de profundidad) del tanque central del lab que la corrupción del servidor convirtió
## en un ataque de phishing vivo: su luz miente. Pone a prueba la DESCONFIANZA (el leak, los reflejos).
## Diseño: docs/superpowers/specs/2026-12-03-boss-phishing-design.md
##
## Fases: 1 PHISHING (escondido en el tanque) · 2 SPEAR PHISHING (nada por la sala inundada) ·
##        3 WHALING (inflado, sala a oscuras). Señuelos falsos, peceras que lo encandilan y un final
##        dentro de la ballena llegan en las tareas siguientes; esto es el esqueleto: flota, muerde,
##        recibe daño, cambia de fase y muere.
## Sin class_name: cargar con preload.

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Fx := preload("res://scripts/combat/boss_phishing_fx.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int, title: String)
signal stunned
signal staggered
signal intro_finished
signal defeated

const MAX_HP := 120
const PHASE_AT := [0.66, 0.33]
const PHASE_NAMES := ["PHISHING", "SPEAR PHISHING", "WHALING"]
const ACCENT := Color("4fe3f0")
const MOVE_SPEED := 90.0
const KEEP_DIST := 220.0
const PAUSE := [1.1, 0.95, 0.8]
const POISE := [10, 13, 16]
const CENTER := Vector2(0, -95)

const NAMES := {"bite": "MORDIDA"}
## Pose del sprite al soltar cada ataque (boss_phishing_<pose>).
const ATK_POSE := {"bite": "bite_0"}
const BITE_DMG := 2
const BITE_REACH := 78.0

var hp: int = MAX_HP
var phase: int = 1
## intro | idle | attack | hidden | transition | dazed | stunned | paused | final | dead
var state: String = "intro"
var arena_rect: Rect2 = Rect2(-520, -330, 1040, 660)
var player: CharacterBody2D
var body: Fx.Body
var aquariums: Array = []
## Agua de la sala 0..1 (fase 2+).
var water_level: float = 0.0
## Fase 3: luces apagadas.
var dark: bool = false
var final_victory: bool = false
var tank_open: bool = false   ## (el HUD común y la arena lo leen: daño x2)
var enraged: bool = false     ## (el HUD común lo lee; este jefe no tiene furia)

var _tok := 0
var _cd := 1.0
var _last := ""
var _poise := 0
var _t := 0.0
var _tweens: Array[Tween] = []
var _dashing := false
var _dash_dmg := BITE_DMG
var _bubble: Fx.Bubble
var _victim: Node2D = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	z_index = 1
	collision_layer = 3
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(80, 18)
	shape.shape = r
	shape.position = Vector2(0, -9)
	add_child(shape)
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 2
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hs := CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(150, 150)
	hs.shape = hr
	hs.position = Vector2(0, -95)
	hurt.add_child(hs)
	add_child(hurt)
	GameFeel.add_shadow(self, Vector2(0, -2), Vector2(56, 12))
	body = Fx.Body.new()
	add_child(body)
	_bubble = Fx.Bubble.new()
	add_child(_bubble)


func set_player(p: CharacterBody2D) -> void:
	player = p


func lock_point() -> Vector2:
	return global_position + CENTER


func accent() -> Color:
	return ACCENT


func phase_title(i: int) -> String:
	return str(PHASE_NAMES[clampi(i, 0, PHASE_NAMES.size() - 1)])


## Sin variantes de música todavía: "" = el loop normal (phishing_p<fase>.ogg si existe).
func music_variant(_part: String) -> String:
	return ""


# --- Bucle ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	if _player_ok():
		z_index = 3 if _player_feet().y < global_position.y else 1
		var dx := _player_feet().x - global_position.x
		if absf(dx) > 12.0 and state != "attack":
			body.face = signf(dx)
	if _dashing:
		for v in _victims():
			_victim = v
			if _player_body().distance_to(_mouth()) < BITE_REACH and CoopBoss.once(self, "bite%d" % _tok, v):
				hurt_player(_dash_dmg, _mouth(), false)
		_victim = null
	match state:
		"idle":
			_ai_move(delta)
			_cd -= delta
			if _cd <= 0.0:
				_choose_attack()
		_:
			if not _dashing:
				velocity = Vector2.ZERO
			body.walk = 0.0


func _ai_move(_delta: float) -> void:
	if not _player_ok():
		return
	var to := player.global_position - global_position
	var dist := to.length()
	var dir := Vector2.ZERO
	if dist > KEEP_DIST + 40.0:
		dir = to.normalized()
	elif dist < KEEP_DIST - 90.0:
		dir = -to.normalized() * 0.7
	velocity = dir * MOVE_SPEED * (1.0 + 0.12 * (phase - 1))
	move_and_slide()
	body.walk = clampf(velocity.length() / 70.0, 0.0, 1.5)
	body.lean = lerpf(body.lean, clampf(velocity.x / 300.0, -0.3, 0.3), 0.15)
	_clamp_inside()


func _clamp_inside() -> void:
	global_position.x = clampf(global_position.x, arena_rect.position.x + 90.0, arena_rect.end.x - 90.0)
	global_position.y = clampf(global_position.y, arena_rect.position.y + 210.0, arena_rect.end.y - 30.0)


func _choose_attack() -> void:
	CoopBoss.retarget(self)
	var pick := "bite"
	_last = pick
	start_attack(pick)


## Empieza un ataque concreto: pose, nombre en pantalla y la corrutina _atk_<pick>.
## (También lo usan las pruebas.)
func start_attack(pick: String) -> void:
	_tok += 1
	state = "attack"
	velocity = Vector2.ZERO
	body.mood = 1
	body.atk_pose = str(ATK_POSE.get(pick, "bite_0"))
	body.windup(0.3)
	_say(str(NAMES.get(pick, pick.to_upper())), accent(), 1.0)
	call("_atk_" + pick, _tok)


func _end_attack(tok: int) -> void:
	if tok != _tok:
		return
	state = "idle"
	body.mood = 0
	body.recover(0.4)
	_cd = PAUSE[phase - 1]


# --- Utilidades -----------------------------------------------------------------

func _victims() -> Array:
	return CoopBoss.targets(get_tree()) if is_inside_tree() else []


func _who() -> Node2D:
	return _victim if _victim != null else player


func _player_ok() -> bool:
	var w := _who()
	return w != null and is_instance_valid(w)


func _player_body() -> Vector2:
	return _who().global_position + Vector2(0, -32)


func _player_feet() -> Vector2:
	return _who().global_position + Vector2(0, 12)


## Boca del pez (delante, según hacia dónde mira).
func _mouth() -> Vector2:
	return global_position + Vector2(body.face * 70.0, -80.0) * body.scale_mult


func _core() -> Vector2:
	return global_position + CENTER * body.scale_mult


func _tw(node: Object, prop: String, val: Variant, time: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(node, prop, val, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tweens.append(tw)
	return tw


func _wait(time: float, tok: int) -> bool:
	await get_tree().create_timer(time).timeout
	return tok == _tok and is_inside_tree()


func _clamp_arena(p: Vector2, margin: float = 40.0) -> Vector2:
	return Vector2(clampf(p.x, arena_rect.position.x + margin, arena_rect.end.x - margin),
		clampf(p.y, arena_rect.position.y + margin + 60.0, arena_rect.end.y - margin * 0.7))


func _say(text: String, col: Color = ACCENT, time: float = 1.1) -> void:
	if _bubble:
		_bubble.show_text(text, col, time)


func _interrupt() -> void:
	_tok += 1
	for tw in _tweens:
		if tw and tw.is_valid():
			tw.kill()
	_tweens.clear()
	_dashing = false
	velocity = Vector2.ZERO
	body.pose = ""
	visible = true


func hurt_player(amount: int, from: Vector2, unblockable := false) -> void:
	if not _player_ok() or state in ["dead", "paused"]:
		return
	_who().call("take_hit", amount, from, unblockable)


# --- Ataques ------------------------------------------------------------------------

## MORDIDA: se encoge, mira al jugador y se lanza con la boca abierta.
func _atk_bite(tok: int) -> void:
	if _player_ok():
		body.face = signf(_player_feet().x - global_position.x) if absf(_player_feet().x - global_position.x) > 4.0 else body.face
	body.windup(0.5)
	if not await _wait(0.5, tok):
		return
	var dest := global_position
	if _player_ok():
		var to := _player_feet() - global_position
		dest = global_position + to - to.normalized() * 50.0 if to.length() > 60.0 else global_position
	dest = _clamp_arena(dest, 90.0)
	body.act(0.35)
	_dashing = true
	_dash_dmg = BITE_DMG
	var tw := _tw(self, "global_position", dest, 0.24)
	tw.finished.connect(func() -> void: _dashing = false)
	if not await _wait(0.45, tok):
		return
	_dashing = false
	_end_attack(tok)


# --- Daño y fases -------------------------------------------------------------------

func take_hit(amount: int, from: Vector2) -> void:
	if state in ["intro", "transition", "dead", "paused", "final", "hidden"]:
		GameFeel.flash(body, 0.06, Color(0.6, 0.8, 0.9))
		return
	var dmg := amount * (2 if tank_open else 1)
	var toward := from - _core()
	toward = Vector2.DOWN if toward.length() < 0.01 else toward.normalized()
	hp = maxi(0, hp - dmg)
	body.hurt_wobble()
	hp_changed.emit(hp, MAX_HP)
	GameFeel.flash(body, 0.1 + 0.02 * dmg, Color(1.0, 1.0, 1.0))
	GameFeel.hit_stop(get_tree(), 0.03 + 0.02 * mini(dmg, 3))
	var num := BossFx.DmgNumber.new()
	num.text = str(dmg) + ("!" if tank_open else "")
	num.big = tank_open
	num.color = ACCENT.lightened(0.4) if tank_open else Color(1, 1, 1)
	get_parent().add_child(num)
	num.global_position = _core() + toward * 50.0 + Vector2(0, -40)
	if hp <= 0:
		_die()
		return
	if _check_phase():
		return
	if state in ["idle", "attack"]:
		_poise += dmg
		if _poise >= POISE[phase - 1]:
			_poise = 0
			_stagger()


func _check_phase() -> bool:
	if phase < 3 and hp <= int(MAX_HP * PHASE_AT[phase - 1]):
		_enter_phase(phase + 1)
		return true
	return false


func _enter_phase(n: int) -> void:
	phase = n
	_interrupt()
	tank_open = false
	_poise = 0
	var tok := _tok
	state = "transition"
	body.mood = 2
	phase_changed.emit(n, phase_title(n - 1))
	_say(phase_title(n - 1), ACCENT, 1.4)
	if not await _wait(1.2, tok):
		return
	body.mood = 0
	state = "idle"
	_cd = 0.6


func debug_next_phase() -> void:
	if state in ["intro", "transition", "dead", "paused", "final"]:
		return
	if phase >= 3:
		hp = 1
		take_hit(1, global_position)
		return
	hp = int(MAX_HP * PHASE_AT[phase - 1])
	hp_changed.emit(hp, MAX_HP)
	_enter_phase(phase + 1)


func _stagger() -> void:
	_interrupt()
	var tok := _tok
	state = "stunned"
	body.mood = 2
	_say("ERR: ENLACE ROTO", Color(1, 0.6, 0.4))
	staggered.emit()
	if not await _wait(0.9, tok):
		return
	state = "idle"
	_cd = 0.5
	body.mood = 0


func _clear_world() -> void:
	for h in get_tree().get_nodes_in_group("boss_hazard"):
		h.queue_free()


# --- Aparición ---------------------------------------------------------------------------

func start_intro(skip: bool) -> void:
	state = "intro"
	if skip:
		await get_tree().create_timer(0.6).timeout
		intro_finished.emit()
		return
	# sube desde el fondo: primero solo se ve la luz del señuelo, luego el pez entero
	var home := position
	position = home + Vector2(0, 60)
	modulate = Color(0.15, 0.2, 0.3, 0.0)
	_say("> enlace sospechoso: phishing.exe", Color(1, 0.4, 0.35), 1.6)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.15, 0.2, 0.3, 1.0), 0.6)
	tw.tween_property(self, "position", home, 1.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "modulate", Color.WHITE, 0.5)
	await tw.finished
	body.mood = 1
	body.windup(0.5)
	_say("¿Quieres un premio? Haz clic aquí.", ACCENT, 1.4)
	await get_tree().create_timer(1.4).timeout
	body.mood = 0
	intro_finished.emit()


func begin_fight() -> void:
	state = "idle"
	_cd = 0.9


func pause_ai() -> void:
	_interrupt()
	if state != "dead":
		state = "paused"


func _die() -> void:
	_interrupt()
	state = "dead"
	tank_open = false
	body.pose = "dead_0"
	remove_from_group("enemies")
	_clear_world()
	defeated.emit()
