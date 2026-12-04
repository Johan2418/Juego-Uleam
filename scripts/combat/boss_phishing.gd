extends CharacterBody2D
## Boss de la Historia nº 2: PHISHING (Lab. de biología marina, Ciencias del Mar B-10).
## Un pez abisal (rape de profundidad) del tanque central del lab que la corrupción del servidor convirtió
## en un ataque de phishing vivo: su luz miente. Pone a prueba la DESCONFIANZA (el leak, los reflejos).
## Diseño: docs/superpowers/specs/2026-12-03-boss-phishing-design.md
##
## Fase 1 PHISHING: escondido en el tanque central (solo se ve la luz del señuelo). Asoma para atacar
##   (mordida desde el tanque, burbujas, latigazo del señuelo) y se queda afuera un momento: esa es la
##   ventana de daño. Escondido no recibe daño.
## Fase 2 SPEAR PHISHING: golpea el vidrio dos veces y lo revienta; nada por la sala, que se inunda en 20 s
##   (con el agua por encima del 30 % los jugadores van al 85 % de velocidad). Mira roja + arpón, embestida.
## Fase 3 WHALING: (tareas siguientes) inflado y a oscuras.
## Señuelos falsos, peceras y el final dentro de la ballena llegan en las tareas siguientes.
## Sin class_name: cargar con preload.

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Fx := preload("res://scripts/combat/boss_phishing_fx.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const Barrage := preload("res://scripts/combat/boss_barrage.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
## Final: se reusan el aliado Sudo y el ASTRA del final del leak, el rayo de Sudo y los títulos de los finales.
const LeakFx := preload("res://scripts/combat/boss_leak_fx.gd")
const SudoFx := preload("res://scripts/combat/boss_sudo_fx.gd")
const Final := preload("res://scripts/combat/boss_final.gd")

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

## Ataques de cada fase.
const POOL := {
	1: ["peek_bite", "bubbles", "cast", "lure"],
	2: ["bite", "spear", "ram", "bubbles", "cast", "lure"],
	3: ["whale_inhale", "swallow_line", "wave", "fake_help", "bubbles"],
}
const NAMES := {
	"bite": "MORDIDA", "peek_bite": "MORDIDA", "bubbles": "BURBUJAS", "cast": "LATIGAZO",
	"spear": "SPEAR PHISHING", "ram": "EMBESTIDA", "lure": "¡PREMIO GRATIS!",
	"whale_inhale": "¡INHALA!", "swallow_line": "¡TE TRAGO!", "wave": "¡OLA!", "fake_help": "AYUDA (?)",
}
## Pose del sprite al soltar cada ataque (boss_phishing_<pose>) y al prepararlo.
const ATK_POSE := {"bite": "bite_0", "peek_bite": "bite_0", "bubbles": "spit_0", "cast": "cast_0", "spear": "snap_0", "ram": "ram_0", "lure": "lure_0"}
const WIND_POSE := {"spear": "spear_0", "cast": "lure_0"}
## Inflado (fase 3): poses de whale8 (se dibujan a 2x).
const WHALE_POSE := {
	"whale_inhale": "whale_inhale_0", "swallow_line": "whale_gulp_0", "wave": "whale_tail_0",
	"fake_help": "whale_spit_0", "bubbles": "whale_spit_0", "bite": "whale_gulp_0", "spear": "whale_spit_0",
	"ram": "whale_swim_0", "cast": "whale_inhale_0", "lure": "whale_spit_0",
}
const BITE_DMG := 2
const BITE_REACH := 78.0

## Tanque (fase 1): alto del pez sobre la base según dónde esté.
## (Tank.K = 2.9: fondo del vidrio a ~93 px, borde del vidrio a ~255 px y tapa a ~325 px de la base;
## el pez de la fase 1 mide ~125 px.)
const HIDE_HOVER := 100.0     ## dentro del vidrio, flotando sobre el fondo
const PEEK_HOVER := 215.0     ## asoma la cabeza por la boca de la tapa
const OUT_HOVER := 250.0      ## fuera del tanque, la cola todavía dentro (tapada por el aro de la tapa)
const SWIM_HOVER := 14.0
## Escala del pez durante la fase 1 (vive en el tanque); al reventar el vidrio vuelve a 1.0.
const IN_SQUEEZE := 0.7
## Fase 1: tiempo asomado (ventana de daño) después de cada ataque.
const EMERGED_TIME := 2.4
## Inundación de la fase 2.
const FLOOD_TIME := 20.0
const WATER_SLOW := 0.85
const WATER_SLOW_AT := 0.3
## Anzuelo: tirón hacia la boca, QTE para cortar el hilo y mordida si falla.
const HOOK_PULL := 140.0
const HOOK_DMG := 3
const HOOK_LIMIT := 2.2
## Peceras: la luz dura LIGHT_TIME s y encandila al jefe DAZE_TIME s (recibe x DAZE_MULT).
const LIGHT_TIME := 4.0
const DAZE_TIME := 3.0
const DAZE_MULT := 1.5
## Final dentro de la ballena.
const SUDO_LINE := "Regla número uno: no hagas clic en el enlace."
const INTERIOR_AT := Vector2(0, 2000)
const CLASHES := 3
const CLASH_DUR := [1.0, 0.9, 0.8]
const HINT := "Ojo: si titila raro o tiene la sombra de un anzuelo debajo, es una trampa."

var hp: int = MAX_HP
var phase: int = 1
## intro | idle | attack | hidden | transition | dazed | stunned | paused | final | dead
var state: String = "intro"
var arena_rect: Rect2 = Rect2(-520, -330, 1040, 660)
var player: CharacterBody2D
var body: Fx.Body
var tank: Fx.Tank
var aquariums: Array = []
## Agua de la sala 0..1 (fase 2+).
var water_level: float = 0.0
## Fase 3: luces apagadas.
var dark: bool = false
var final_victory: bool = false
## Fase 1: fuera del tanque (se le puede pegar).
var emerged: bool = false
var tank_open: bool = false   ## (el HUD común y la arena lo leen: daño x2)
var enraged: bool = false     ## (el HUD común lo lee; este jefe no tiene furia)
## Jugadores enganchados por un señuelo falso: jugador -> hilo (Fx.HookLine).
var hooked: Dictionary = {}
var _hook_q := {}             ## jugador -> QTE de cortar el hilo
var _hinted := false          ## Sudo ya dio la pista del primer señuelo
## Sala iluminada por una pecera (los falsos se deshacen).
var lit: bool = false
var _lit_left := 0.0
var _light: Fx.RoomLight
## Fase 3: capa de oscuridad (Fx.Darkness) y cuándo pegó el último ataque (las pruebas comparan con el aviso).
var darkness: Fx.Darkness
var _last_strike_ms := -1
## Final: interior de la ballena, el jugador tragado y la cinemática.
var interior: Fx.WhaleInterior
var swallowed: Node2D
var _cam_saved := {}
var _cinema: Array = []
var _actors: Array = []
var _actor_home: Array = []
var _clash_home := Vector2.ZERO
var _ally: Node2D

var _tok := 0
var _cd := 1.0
var _last := ""
var _poise := 0
var _t := 0.0
var _tweens: Array[Tween] = []
var _dashing := false
var _dash_core := false
var _dash_dmg := BITE_DMG
var _bubble: Fx.Bubble
var _victim: Node2D = null
var _hurt_shape: CollisionShape2D
var _water: Fx.Water
var _flood_tw: Tween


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
	_hurt_shape = CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(150, 150)
	_hurt_shape.shape = hr
	_hurt_shape.position = Vector2(0, -95)
	hurt.add_child(_hurt_shape)
	add_child(hurt)
	GameFeel.add_shadow(self, Vector2(0, -2), Vector2(56, 12))
	body = Fx.Body.new()
	add_child(body)
	_bubble = Fx.Bubble.new()
	add_child(_bubble)


func set_player(p: CharacterBody2D) -> void:
	player = p


func lock_point() -> Vector2:
	return global_position + Vector2(0, CENTER.y * body.scale_mult - (body.hover - SWIM_HOVER))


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
	if is_instance_valid(tank):
		# el vidrio tapa al pez escondido; asomado, el pez sale por delante
		# el tanque va detrás del pez y su frente (agua, paredes, base) delante: el pez queda dentro
		tank.z_index = (z_index - 1) if not tank.broken else 0
	_update_hurtbox()
	if _dashing:
		for v in _victims():
			_victim = v
			var at := global_position + Vector2(0, -60) * body.scale_mult if _dash_core else _mouth()
			if _player_body().distance_to(at) < BITE_REACH * body.scale_mult + (14.0 if _dash_core else 0.0) and CoopBoss.once(self, "dash%d" % _tok, v):
				hurt_player(_dash_dmg, at, false)
		_victim = null
	if is_instance_valid(_water):
		_water.level = water_level
	_apply_water()
	_pull_hooked(delta)
	_update_light(delta)
	match state:
		"hidden":
			velocity = Vector2.ZERO
			_cd -= delta
			if _cd <= 0.0:
				_choose_attack()
		"idle":
			if phase == 1:
				# asomado sobre el tanque: no nada; al acabarse la ventana se vuelve a esconder
				velocity = Vector2.ZERO
				body.walk = 0.0
				_cd -= delta
				if _cd <= 0.0:
					_go_hide()
			else:
				_ai_move(delta)
				_cd -= delta
				if _cd <= 0.0:
					_choose_attack()
		_:
			if not _dashing:
				velocity = Vector2.ZERO
			body.walk = 0.0


## Fase 1 asomado: la caja de golpe cubre el tanque y el pez (se le pega en la columna).
func _update_hurtbox() -> void:
	if _hurt_shape == null:
		return
	var rs := _hurt_shape.shape as RectangleShape2D
	if phase == 1 and is_instance_valid(tank) and not tank.broken:
		var top := body.hover + 150.0 * body.squeeze
		rs.size = Vector2(180, top)
		_hurt_shape.position = Vector2(0, -top * 0.5)
	else:
		var h := 150.0 * body.scale_mult
		rs.size = Vector2(150.0 * body.scale_mult, h)
		_hurt_shape.position = Vector2(0, CENTER.y * body.scale_mult - (body.hover - SWIM_HOVER))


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
	var k := body.scale_mult
	global_position.x = clampf(global_position.x, arena_rect.position.x + 90.0 * k, arena_rect.end.x - 90.0 * k)
	global_position.y = clampf(global_position.y, arena_rect.position.y + 210.0 + 150.0 * (k - 1.0), arena_rect.end.y - 30.0)


func _choose_attack() -> void:
	CoopBoss.retarget(self)
	var bag: Array = []
	for a in POOL.get(phase, POOL[1]):
		if a != _last:
			bag.append(a)
	var pick := str(bag[randi() % bag.size()])
	_last = pick
	start_attack(pick)


## Empieza un ataque concreto: pose, nombre en pantalla y la corrutina _atk_<pick>.
## (También lo usan las pruebas.)
func start_attack(pick: String) -> void:
	_tok += 1
	state = "attack"
	velocity = Vector2.ZERO
	if _player_ok() and absf(_player_feet().x - global_position.x) > 4.0:
		body.face = signf(_player_feet().x - global_position.x)
	body.mood = 1
	body.atk_pose = str(ATK_POSE.get(pick, "bite_0"))
	body.wind_pose = str(WIND_POSE.get(pick, "wind_0"))
	if body.scale_mult > 1.0:
		body.atk_pose = str(WHALE_POSE.get(pick, "whale_idle_0"))
		body.wind_pose = "whale_full_0"
	body.windup(0.3)
	_say(str(NAMES.get(pick, pick.to_upper())), accent(), 1.0)
	call("_atk_" + pick, _tok)


func _end_attack(tok: int) -> void:
	if tok != _tok:
		return
	state = "idle"
	body.mood = 0
	body.recover(0.4)
	_tw(body, "reach", Vector2.ZERO, 0.2)
	_cd = EMERGED_TIME if phase == 1 else PAUSE[phase - 1]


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


## Boca del pez (delante, según hacia dónde mira; sube con el pez cuando asoma del tanque).
func _mouth() -> Vector2:
	return global_position + Vector2(body.face * 70.0, -80.0) * body.scale_mult * body.squeeze \
		+ Vector2(0, -(body.hover - SWIM_HOVER)) + body.reach


func _core() -> Vector2:
	return lock_point()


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


func _shake(strength: float, time: float) -> void:
	if not _player_ok():
		return
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var tw := cam.create_tween()
	var steps := maxi(2, int(time / 0.035))
	for k in steps:
		var st := strength * (1.0 - float(k) / steps)
		tw.tween_property(cam, "offset", Vector2(randf_range(-st, st), randf_range(-st, st)), 0.035)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)


func _interrupt() -> void:
	_tok += 1
	for tw in _tweens:
		if tw and tw.is_valid():
			tw.kill()
	_tweens.clear()
	_dashing = false
	velocity = Vector2.ZERO
	body.pose = ""
	body.reach = Vector2.ZERO
	visible = true


func hurt_player(amount: int, from: Vector2, unblockable := false) -> void:
	if not _player_ok() or state in ["dead", "paused"]:
		return
	_who().call("take_hit", amount, from, unblockable)


## Todos los jugadores de la arena (también los caídos: el agua los frena igual).
func _all_players() -> Array:
	var a := get_parent()
	if a != null and a.get("players") is Array:
		return a.get("players")
	return get_tree().get_nodes_in_group("player") if is_inside_tree() else []


## Agua por encima del 30 %: cada jugador va al 85 %. Es su propio multiplicador (water_mult del jugador,
## que se combina con speed_mult): otro efecto que frene o devuelva la velocidad no lo toca.
## Al morir el jefe o salir de la arena se quita; al reintentar la escena se recarga con jugadores nuevos.
func _apply_water() -> void:
	var m := WATER_SLOW if water_level > WATER_SLOW_AT and state != "dead" else 1.0
	for pl in _all_players():
		if is_instance_valid(pl) and "water_mult" in pl and float(pl.get("water_mult")) != m:
			pl.set("water_mult", m)


func _exit_tree() -> void:
	# Esc o reintento en plena cinemática: el tiempo y las cámaras vuelven a la normalidad
	Engine.time_scale = 1.0
	_restore_cam()
	for pl in _all_players():
		if is_instance_valid(pl) and "water_mult" in pl:
			pl.set("water_mult", 1.0)


# --- Tanque (fase 1) -------------------------------------------------------------------

func _spawn_props() -> void:
	if not is_instance_valid(tank):
		tank = Fx.Tank.new()
		tank.boss = self
		get_parent().add_child(tank)
		tank.global_position = global_position
	if not is_instance_valid(_water):
		_water = Fx.Water.new()
		_water.arena = arena_rect
		get_parent().add_child(_water)
	if aquariums.is_empty():
		# las 2 peceras grandes, en las esquinas del fondo del piso
		for x in [arena_rect.position.x + 110.0, arena_rect.end.x - 110.0]:
			var aq := Fx.Aquarium.new()
			aq.boss = self
			get_parent().add_child(aq)
			aq.global_position = Vector2(x, arena_rect.position.y + 190.0)
			aquariums.append(aq)
	if not is_instance_valid(darkness):
		darkness = Fx.Darkness.new()
		darkness.boss = self
		get_parent().add_child(darkness)
	if not is_instance_valid(_light):
		_light = Fx.RoomLight.new()
		_light.arena = arena_rect
		get_parent().add_child(_light)


## Aspecto escondido / asomando / fuera, con transición suave.
func _look(mode: String, time: float = 0.3) -> void:
	match mode:
		"hidden":
			body.pose = ""
			_tw(body, "squeeze", IN_SQUEEZE, time)
			_tw(body, "hover", HIDE_HOVER, time)
			_tw(body, "lure_glow", 1.0, time)
		"peek":
			body.pose = "peek_0"
			_tw(body, "squeeze", IN_SQUEEZE, time)
			_tw(body, "hover", PEEK_HOVER, time)
			_tw(body, "lure_glow", 0.6, time)
		"out":
			body.pose = ""
			_tw(body, "squeeze", IN_SQUEEZE if phase == 1 else 1.0, time)
			_tw(body, "hover", OUT_HOVER, time)
			_tw(body, "lure_glow", 0.0, time)
		"swim":
			body.pose = ""
			_tw(body, "squeeze", 1.0, time)
			_tw(body, "hover", SWIM_HOVER, time)
			_tw(body, "lure_glow", 0.0, time)


func _go_hide() -> void:
	_tok += 1
	emerged = false
	state = "hidden"
	body.mood = 0
	_look("hidden", 0.35)
	_cd = randf_range(1.0, 1.6) * (1.0 if phase == 1 else 0.7)


## Fase 1: asoma (peek_0) y sale del agua del tanque. false si lo interrumpieron.
func _emerge(tok: int) -> bool:
	if phase != 1 or emerged:
		return true
	_look("peek", 0.25)
	if not await _wait(0.4, tok):
		return false
	_look("out", 0.18)
	emerged = true
	if is_instance_valid(tank):
		GameFeel.dust(get_parent(), tank.global_position + Vector2(0, -tank.rim()), 6, Vector2(0, -60), 4.0, Vector2(40, 6))
	return await _wait(0.2, tok)


# --- Ataques ------------------------------------------------------------------------

## MORDIDA (fase 2+): se encoge, mira al jugador y se lanza con la boca abierta.
func _atk_bite(tok: int) -> void:
	if not await _emerge(tok):
		return
	if _player_ok() and absf(_player_feet().x - global_position.x) > 4.0:
		body.face = signf(_player_feet().x - global_position.x)
	body.windup(0.5)
	if not await _wait(0.5, tok):
		return
	var dest := global_position
	if _player_ok() and phase > 1:
		var to := _player_feet() - global_position
		dest = global_position + to - to.normalized() * 50.0 if to.length() > 60.0 else global_position
	dest = _clamp_arena(dest, 90.0)
	body.act(0.35)
	_dashing = true
	_dash_core = false
	_dash_dmg = BITE_DMG
	var tw := _tw(self, "global_position", dest, 0.24)
	tw.finished.connect(func() -> void: _dashing = false)
	if not await _wait(0.45, tok):
		return
	_dashing = false
	_end_attack(tok)


## MORDIDA DESDE EL TANQUE (fase 1): asoma, marca en rojo el piso delante del tanque y se estira a morder.
func _atk_peek_bite(tok: int) -> void:
	if not await _emerge(tok):
		return
	var dir := Vector2.DOWN
	if _player_ok():
		var d := _player_feet() - global_position
		if d.length() > 1.0:
			dir = d.normalized()
		body.face = signf(d.x) if absf(d.x) > 4.0 else body.face
	var dist := clampf((_player_feet() - global_position).length() if _player_ok() else 130.0, 100.0, 175.0)
	var spot := global_position + dir * dist
	var z := Fx.Zone.new()
	z.boss = self
	z.player = player
	z.rx = 88.0
	z.warn = 0.6
	z.dmg = BITE_DMG
	get_parent().add_child(z)
	z.global_position = spot
	body.windup(0.6)
	_tw(body, "reach", -dir * 12.0, 0.5)
	if not await _wait(0.6, tok):
		return
	# el cuerpo se estira de verdad hacia la zona (el cuadro snap_0 solo no alcanza)
	body.act(0.4)
	var head := global_position + Vector2(0, -body.hover - 80.0)
	var tw := create_tween()
	tw.tween_property(body, "reach", ((spot - head) * 0.3).limit_length(70.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.22)
	tw.tween_property(body, "reach", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_SINE)
	_tweens.append(tw)
	_shake(4.0, 0.15)
	GameFeel.dust(get_parent(), spot, 5, Vector2.ZERO, 4.0, Vector2(50, 10))
	if not await _wait(0.65, tok):
		return
	_end_attack(tok)


## BURBUJAS: escupe 3 ráfagas de 3 burbujas que ondulan hacia el jugador.
func _atk_bubbles(tok: int) -> void:
	if not await _emerge(tok):
		return
	_reveal(_mouth(), 140.0, 1.0)
	body.windup(0.4)
	if not await _wait(0.4, tok):
		return
	_strike()
	for volley in 3:
		body.act(0.3)
		var from := _mouth()
		var aim := (_player_body() - from).angle() if _player_ok() else PI * 0.5
		for i in 3:
			var b := Fx.Proj.new()
			b.boss = self
			b.player = player
			b.tex_name = "p_bubble"
			b.size = 30.0
			b.r = 16.0
			b.dmg = 1
			b.life = 4.5
			b.wobble = 40.0
			b.vel = Vector2.from_angle(aim + (i - 1) * 0.3) * (165.0 + 25.0 * phase)
			get_parent().add_child(b)
			b.global_position = from
		if not await _wait(0.5, tok):
			return
	_end_attack(tok)


## LATIGAZO: estira el tallo del señuelo y barre un arco delante (el aviso rojo marca el abanico).
func _atk_cast(tok: int) -> void:
	if not await _emerge(tok):
		return
	var base_off := Vector2(body.face * 26.0, -body.hover - 150.0 * body.squeeze)
	var base := global_position + base_off
	var aim := (_player_body() - base).angle() if _player_ok() else PI * 0.5
	var side := 1.0 if randf() < 0.5 else -1.0
	var w := Fx.Whip.new()
	w.boss = self
	w.player = player
	w.from_node = self
	w.base_off = base_off
	w.radius = clampf((_player_body() - base).length() + 50.0 if _player_ok() else 240.0, 200.0, 320.0)
	w.a0 = aim - 0.85 * side
	w.a1 = aim + 0.85 * side
	w.warn = 0.65
	w.sweep = 0.32
	w.dmg = 2
	get_parent().add_child(w)
	w.global_position = base
	body.windup(0.65)
	_tw(body, "lean", -0.25 * side, 0.6)
	if not await _wait(0.65, tok):
		return
	body.act(0.45)
	_tw(body, "lean", 0.3 * side, 0.3)
	if not await _wait(0.6, tok):
		return
	_tw(body, "lean", 0.0, 0.2)
	_end_attack(tok)


## SPEAR PHISHING: mira roja sobre el jugador 0.6 s, se fija y sale el arpón muy rápido por esa línea.
func _atk_spear(tok: int) -> void:
	if not await _emerge(tok):
		return
	var shots := 2 if phase >= 3 else 1
	for s in shots:
		var target := _who() if _player_ok() else null
		var ret := Fx.Reticle.new()
		ret.target = target
		ret.follow = 0.6
		ret.hold = 0.2
		get_parent().add_child(ret)
		if target:
			ret.global_position = target.global_position + Vector2(0, -32)
		body.windup(0.8)
		if not await _wait(0.6, tok):
			return
		var lock := ret.global_position if is_instance_valid(ret) else _mouth() + Vector2(body.face * 200.0, 0)
		if absf(lock.x - global_position.x) > 4.0:
			body.face = signf(lock.x - global_position.x)
		if not await _wait(0.15, tok):
			return
		body.act(0.3)
		var from := _mouth()
		var h := Fx.Proj.new()
		h.boss = self
		h.player = player
		h.tex_name = "p_harpoon"
		h.size = 62.0
		h.r = 16.0
		h.dmg = 2
		h.life = 1.6
		h.rotate = true
		h.vel = (lock - from).normalized() * 900.0
		get_parent().add_child(h)
		h.global_position = from
		_tw(body, "reach", -(lock - from).normalized() * 14.0, 0.08)
		if not await _wait(0.35, tok):
			return
		_tw(body, "reach", Vector2.ZERO, 0.2)
	_end_attack(tok)


## EMBESTIDA: carril rojo hacia el jugador y cruza la sala de un tirón.
func _atk_ram(tok: int) -> void:
	if not await _emerge(tok):
		return
	var dir := (_player_feet() - global_position).normalized() if _player_ok() else Vector2(body.face, 0)
	if dir == Vector2.ZERO:
		dir = Vector2(body.face, 0)
	if absf(dir.x) > 0.05:
		body.face = signf(dir.x)
	var dest := _clamp_arena(global_position + dir * 440.0, 90.0)
	var lane := Fx.Lane.new()
	lane.dir = (dest - global_position).normalized() if dest.distance_to(global_position) > 1.0 else dir
	lane.length = maxf(120.0, dest.distance_to(global_position) + 60.0)
	lane.width = 110.0
	lane.life = 0.6
	get_parent().add_child(lane)
	lane.global_position = global_position + Vector2(0, -20)
	body.windup(0.6)
	if not await _wait(0.6, tok):
		return
	body.act(0.5)
	_dashing = true
	_dash_core = true
	_dash_dmg = 2
	var tw := _tw(self, "global_position", dest, 0.38)
	tw.finished.connect(func() -> void: _dashing = false)
	if not await _wait(0.6, tok):
		return
	_dashing = false
	_shake(5.0, 0.2)
	_end_attack(tok)


## CEBO: lanza señuelos (falsos y, a veces, uno real) por la sala.
func _atk_lure(tok: int) -> void:
	if not await _emerge(tok):
		return
	body.windup(0.45)
	if not await _wait(0.45, tok):
		return
	body.act(0.4)
	var n_fake := 1 + (1 if phase >= 2 and randf() < 0.6 else 0)
	var n_real := 1 if randf() < 0.45 else 0
	spawn_lures(n_fake, n_real)
	if not await _wait(0.8, tok):
		return
	_end_attack(tok)


# --- Señuelos y anzuelo ------------------------------------------------------------------

## Suelta n_fake señuelos falsos (corazón, orbe o aviso de ayuda) y n_real reales (corazón u orbe),
## lejos de los jugadores. El primero de la pelea trae la pista de Sudo.
func spawn_lures(n_fake: int, n_real: int) -> void:
	var list: Array = []
	for i in n_fake:
		list.append([["heart", "orb", "help"][randi() % 3], true])
	for i in n_real:
		list.append([["heart", "orb"][randi() % 2], false])
	list.shuffle()
	var used: Array = []
	for it in list:
		var spot := _lure_spot(used)
		used.append(spot)
		_make_lure(str(it[0]), bool(it[1]), spot)
	if not _hinted and not list.is_empty():
		_hinted = true
		_sudo_hint()


func _make_lure(kind: String, fake: bool, at: Vector2, fly := true) -> Node:
	var l := Fx.Lure.new()
	l.kind = kind
	l.fake = fake
	l.boss = self
	if fly:
		l.from = _mouth()
	l.position = at
	get_parent().add_child(l)
	return l


## Punto libre: dentro de la arena, lejos de los jugadores, del jefe y de los otros señuelos.
func _lure_spot(used: Array) -> Vector2:
	var best := Vector2.ZERO
	var best_d := -1.0
	for i in 24:
		var p := Vector2(randf_range(arena_rect.position.x + 80.0, arena_rect.end.x - 80.0),
			randf_range(arena_rect.position.y + 200.0, arena_rect.end.y - 50.0))
		var d := p.distance_to(global_position) - 120.0
		for pl in _all_players():
			if is_instance_valid(pl):
				d = minf(d, p.distance_to((pl as Node2D).global_position) - 140.0)
		for u in used:
			d = minf(d, p.distance_to(u) - 90.0)
		if d > best_d:
			best_d = d
			best = p
	return best


## Una línea de Sudo (se salta con ataque o se cierra sola).
func _sudo_hint() -> void:
	var a := get_parent()
	if a == null:
		return
	var d := Dialogue.say(a, [["SUDO", HINT, "serious"]])
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(d) and d.has_method("_next"):
			d.call("_next"))


## ENGANCHADO: un hilo une al jugador con la boca, lo arrastra y sale el QTE de cortarlo.
func hook(p: Node) -> void:
	if state == "dead" or p == null or not is_instance_valid(p) or hooked.has(p):
		return
	var line := Fx.HookLine.new()
	line.boss = self
	line.p = p
	get_parent().add_child(line)
	hooked[p] = line
	_say("¡PICÓ!", Color(1, 0.4, 0.35), 1.0)
	Epic.word(get_parent(), (p as Node2D).global_position + Vector2(0, -90), "¡ENGANCHADO!", Color(1, 0.4, 0.35), 22, 0.8)
	var q := Epic.qte(get_parent(), "mash", "action_primary", "¡CORTA EL HILO!", {"limit": HOOK_LIMIT, "sub": "Machaca ataque", "col": ACCENT})
	_hook_q[p] = q
	q.done.connect(func(ok: bool) -> void: _on_hook_qte(p, ok), CONNECT_ONE_SHOT)


func _on_hook_qte(p: Node, ok: bool) -> void:
	_hook_q.erase(p)
	if not hooked.has(p):
		return
	if ok:
		cut_hook(p)
	else:
		_hook_bite(p)


## Falló el QTE: mordida de 3. Desde la vida llena nunca mata (queda en 1 como mínimo).
func _hook_bite(p: Node) -> void:
	_release(p, false)
	if not is_instance_valid(p):
		return
	var hp_now := int(p.get("hp"))
	var mx := int(p.get("MAX_HP")) if p.get("MAX_HP") != null else 10
	var dmg := HOOK_DMG
	if hp_now >= mx:
		dmg = mini(dmg, hp_now - 1)
	if state not in ["dead", "paused"]:
		body.act(0.35)
	Epic.word(get_parent(), (p as Node2D).global_position + Vector2(0, -90), "¡MORDIDA!", Color(1, 0.3, 0.25), 24, 0.7)
	if dmg > 0:
		p.call("take_hit", dmg, _mouth(), true)


## Suelta al jugador (QTE ganado o golpe del compañero en el hilo).
func cut_hook(p: Node) -> void:
	if not hooked.has(p):
		return
	_release(p, true)


func _release(p: Node, snapped: bool) -> void:
	var line: Node = hooked.get(p)
	hooked.erase(p)
	var q: Node = _hook_q.get(p)
	_hook_q.erase(p)
	if q != null and is_instance_valid(q):
		q.queue_free()
	if line != null and is_instance_valid(line):
		if snapped:
			var e: Array = line.call("ends")
			var mid: Vector2 = (e[0] as Vector2).lerp(e[1], 0.5)
			GameFeel.parry_burst(get_parent(), mid, 30.0)
			Epic.word(get_parent(), mid + Vector2(0, -30), "¡HILO CORTADO!", Color(0.8, 1.0, 1.0), 20, 0.7)
		line.queue_free()


func _release_hooks() -> void:
	for p in hooked.keys():
		_release(p, false)


## Arrastra a cada enganchado hacia el pez (se detiene a un paso de la boca).
func _pull_hooked(delta: float) -> void:
	for p in hooked.keys():
		if not is_instance_valid(p):
			_release(p, false)
			continue
		var pn := p as Node2D
		var target := Vector2(_mouth().x, global_position.y + 24.0)
		var d := target - pn.global_position
		if d.length() > 70.0:
			pn.global_position += d.normalized() * minf(HOOK_PULL * delta, d.length() - 70.0)


# --- Fase 3: WHALING --------------------------------------------------------------------

## Luz del señuelo del pez (la oscuridad siempre la deja ver).
func lure_point() -> Vector2:
	return global_position + body.lure_pos


## A oscuras: deja ver un aviso antes de que pegue.
func _reveal(pos: Vector2, r: float, t: float) -> void:
	if is_instance_valid(darkness):
		darkness.reveal(pos, r, t)


## El ataque empieza a hacer daño (las pruebas comprueban que el aviso se vio antes).
func _strike() -> void:
	_last_strike_ms = Time.get_ticks_msec()


## 2 -> 3: se infla (morph_inf1_0, morph_inf2_0), ruge (morph_roar_0) ya a 2x y apaga la luz (morph_dark_0).
func _inflate(tok: int) -> bool:
	body.lure_glow = 0.0
	body.pose = "morph_inf1_0"
	_tw(body, "scale_mult", 1.3, 0.3)
	if not await _wait(0.45, tok):
		return false
	body.pose = "morph_inf2_0"
	_tw(body, "scale_mult", 1.6, 0.3)
	_shake(4.0, 0.2)
	if not await _wait(0.45, tok):
		return false
	body.pose = "morph_roar_0"
	_tw(body, "scale_mult", 2.0, 0.25)
	var a := get_parent()
	if a and a.has_method("boss_roar"):
		a.call("boss_roar")
	Epic.ring(a, lock_point(), ACCENT, 420.0, 0.6, 12.0)
	_shake(12.0, 0.6)
	if not await _wait(0.8, tok):
		return false
	# se apagan las luces del lab
	body.pose = "morph_dark_0"
	body.scale_mult = 2.0
	dark = true
	_say("WHALING", ACCENT, 1.4)
	_clamp_inside()
	if not await _wait(0.7, tok):
		return false
	body.pose = ""
	return true


## INHALA: aspira (succión hacia la boca 90 px/s durante 1.5 s); quien termine pegado a la boca recibe una mordida.
func _atk_whale_inhale(tok: int) -> void:
	var mouth := _mouth()
	var s := Fx.Suction.new()
	s.mouth = mouth
	s.life = 1.9
	get_parent().add_child(s)
	_reveal(mouth, 170.0, 2.2)
	body.windup(0.4)
	if not await _wait(0.4, tok):
		return
	_strike()
	body.act(1.5)
	var t := 0.0
	while t < 1.5:
		for v in _victims():
			if hooked.has(v):
				continue
			var d := mouth - (v as Node2D).global_position
			if d.length() > 40.0:
				(v as Node2D).global_position += d.normalized() * minf(90.0 * 0.05, d.length() - 40.0)
		if not await _wait(0.05, tok):
			return
		t += 0.05
	for v in _victims():
		_victim = v
		if _player_body().distance_to(mouth) < 110.0:
			hurt_player(2, mouth, true)
	_victim = null
	_end_attack(tok)


## TE TRAGO: carril ancho marcado en el piso y se lanza por él con la boca abierta.
func _atk_swallow_line(tok: int) -> void:
	var dir := (_player_feet() - global_position).normalized() if _player_ok() else Vector2(body.face, 0)
	if dir == Vector2.ZERO:
		dir = Vector2(body.face, 0)
	if absf(dir.x) > 0.05:
		body.face = signf(dir.x)
	var dest := _clamp_arena(global_position + dir * 560.0, 180.0)
	var lane := Fx.Lane.new()
	lane.dir = (dest - global_position).normalized() if dest.distance_to(global_position) > 1.0 else dir
	lane.length = maxf(160.0, dest.distance_to(global_position) + 120.0)
	lane.width = 190.0
	lane.life = 0.9
	get_parent().add_child(lane)
	lane.global_position = global_position + Vector2(0, -20)
	_reveal(global_position + lane.dir * lane.length * 0.5, 140.0, 1.2)
	body.windup(0.9)
	if not await _wait(0.9, tok):
		return
	_strike()
	body.act(0.6)
	_dashing = true
	_dash_core = true
	_dash_dmg = 3
	var tw := _tw(self, "global_position", dest, 0.45)
	tw.finished.connect(func() -> void: _dashing = false)
	if not await _wait(0.7, tok):
		return
	_dashing = false
	_shake(8.0, 0.3)
	_end_attack(tok)


## OLA: coletazo (gira y golpea el piso) y una ola barre la mitad de la sala donde está el jugador.
func _atk_wave(tok: int) -> void:
	var left_half := (_player_feet().x if _player_ok() else 0.0) < arena_rect.get_center().x
	var top := arena_rect.position.y + 150.0
	var rect := Rect2(arena_rect.position.x if left_half else arena_rect.get_center().x, top,
		arena_rect.size.x * 0.5, arena_rect.end.y - top)
	var w := Fx.Wave.new()
	w.boss = self
	w.player = player
	w.rect = rect
	w.from_left = not left_half     ## sale del lado del centro (donde golpea la cola) hacia la pared
	w.warn = 0.9
	w.sweep = 0.8
	get_parent().add_child(w)
	_reveal(rect.get_center(), 220.0, 1.2)
	# coletazo: gira hacia atrás, se tensa y golpea (el cuadro whale_tail_0 solo no alcanza)
	body.windup(0.9)
	_tw(body, "lean", -1.6 * body.face, 0.7)
	if not await _wait(0.85, tok):
		return
	_strike()
	body.act(0.5)
	_tw(body, "lean", 1.2 * body.face, 0.12)
	_tw(body, "reach", Vector2(0, 26), 0.1)
	_shake(12.0, 0.4)
	for i in 3:
		var sp := Fx.Debris.new()
		sp.tex_name = "p_splash"
		sp.size = 90.0 + 30.0 * i
		sp.gravity = 0.0
		sp.grow = 0.8
		sp.life = 0.6
		get_parent().add_child(sp)
		sp.global_position = Vector2(rect.end.x if not left_half else rect.position.x + rect.size.x, global_position.y) + Vector2(randf_range(-40, 40), randf_range(-20, 20))
	if not await _wait(0.3, tok):
		return
	_tw(body, "lean", 0.0, 0.3)
	_tw(body, "reach", Vector2.ZERO, 0.3)
	if not await _wait(0.8, tok):
		return
	_end_attack(tok)


## AYUDA FALSA: escupe un señuelo que imita el aviso de la ayuda de Sudo, junto a la esquina del HUD del jugador.
func _atk_fake_help(tok: int) -> void:
	var ct := get_viewport().get_canvas_transform()
	var spot := _clamp_arena(ct.affine_inverse() * Vector2(200.0, 560.0), 70.0)
	_reveal(spot, 90.0, 1.6)
	_reveal(_mouth(), 120.0, 1.0)
	body.windup(0.5)
	if not await _wait(0.5, tok):
		return
	_strike()
	body.act(0.4)
	var to := (spot - _mouth()).normalized()
	_tw(body, "reach", to * 30.0, 0.1)
	_shake(5.0, 0.2)
	for i in 4:
		var b := Fx.Debris.new()
		b.tex_name = "p_bubble"
		b.size = randf_range(16.0, 28.0)
		b.vel = to.rotated(randf_range(-0.4, 0.4)) * randf_range(200.0, 360.0)
		b.gravity = 0.0
		b.life = 0.5
		get_parent().add_child(b)
		b.global_position = _mouth()
	_make_lure("help", true, spot)
	if not await _wait(0.3, tok):
		return
	_tw(body, "reach", Vector2.ZERO, 0.25)
	if not await _wait(0.5, tok):
		return
	_end_attack(tok)


# =====================================================================================
# FINAL: te traga -> órgano de luz -> te escupe -> choque de mandíbulas -> AYUDA -> SUDO + ASTRA
# =====================================================================================

func _arena() -> Node:
	var a := get_parent()
	return a if a != null and a.has_method("music_cue") else null


func _music(part: String) -> void:
	var a := _arena()
	if a:
		a.call("music_cue", part)


func _boss_hud_visible(on: bool) -> void:
	var a := get_parent()
	var h: Variant = a.get("_boss_hud") if a else null
	if h is Control and is_instance_valid(h):
		(h as Control).visible = on


func _clear_cinema() -> void:
	Engine.time_scale = 1.0
	for n in _cinema:
		if is_instance_valid(n):
			if n.has_method("close"):
				n.call("close")
			else:
				n.queue_free()
	_cinema.clear()


## Cámara del tragado: sus límites pasan al interior (y se devuelven al salir).
func _cam_to_interior(p: Node2D) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	_cam_saved = {"cam": cam, "l": cam.limit_left, "t": cam.limit_top, "r": cam.limit_right, "b": cam.limit_bottom}
	var v := Rect2(INTERIOR_AT - Fx.WhaleInterior.VIEW * 0.5, Fx.WhaleInterior.VIEW)
	cam.limit_left = int(v.position.x)
	cam.limit_top = int(v.position.y)
	cam.limit_right = int(v.end.x)
	cam.limit_bottom = int(v.end.y)
	cam.reset_smoothing()


func _restore_cam() -> void:
	var cam: Variant = _cam_saved.get("cam")
	if cam is Camera2D and is_instance_valid(cam):
		(cam as Camera2D).limit_left = int(_cam_saved["l"])
		(cam as Camera2D).limit_top = int(_cam_saved["t"])
		(cam as Camera2D).limit_right = int(_cam_saved["r"])
		(cam as Camera2D).limit_bottom = int(_cam_saved["b"])
		(cam as Camera2D).reset_smoothing()
	_cam_saved = {}


## Daño de la cinemática: nunca mata (deja al menos 1 PV).
func _final_hurt(amount: int, from: Vector2) -> void:
	for a in _actors:
		var pl := a as Node2D
		if pl == null or not is_instance_valid(pl):
			continue
		var d := mini(amount, int(pl.get("hp")) - 1)
		if d <= 0:
			continue
		pl.set("_iframes_left", 0.0)
		pl.set("invulnerable", false)
		pl.call("take_hit", d, from, true)


## WHALING: abre la boca, aspira al objetivo y se lo traga; adentro, el órgano de luz.
func _start_final() -> void:
	_interrupt()
	_release_hooks()
	var tok := _tok
	state = "final"
	tank_open = false
	_clear_world()
	for l in get_tree().get_nodes_in_group("phishing_lure"):
		l.queue_free()
	dark = false
	lit = false
	_boss_hud_visible(false)
	_music("final1")
	var target: Node2D = _who() if _player_ok() else null
	if target == null:
		for p in _all_players():
			if is_instance_valid(p):
				target = p
				break
	swallowed = target
	_say("¡TE TRAGO ENTERO!", Color(1, 0.35, 0.3), 1.4)
	body.pose = "whale_inhale_0"
	Final.title(self, "WHALING", ACCENT, "te tragó la ballena: rompe su órgano de luz", 1.6)
	if target == null:
		return
	target.set_physics_process(false)
	var tw := create_tween()
	tw.tween_property(target, "global_position", _mouth(), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tweens.append(tw)
	if not await _wait(0.6, tok):
		target.set_physics_process(true)
		return
	body.pose = "whale_gulp_0"
	target.visible = false
	_shake(10.0, 0.4)
	Epic.flash(get_parent(), Color(0.1, 0.0, 0.05), 0.8, 0.4)
	if not await _wait(0.4, tok):
		target.visible = true
		target.set_physics_process(true)
		return
	# adentro
	interior = Fx.WhaleInterior.new()
	interior.boss = self
	interior.position = INTERIOR_AT
	get_parent().add_child(interior)
	target.global_position = interior.rect.get_center() + Vector2(-280, 60)
	target.visible = true
	target.set_physics_process(true)
	_cam_to_interior(target)
	body.pose = "whale_full_0"


## El órgano se rompió: te escupe, se ilumina todo y empieza el clímax.
func _organ_broken() -> void:
	var tok := _tok
	if is_instance_valid(interior):
		interior.done = true
	Epic.whiteout(get_parent(), Color.WHITE, 0.6, 0.1)
	if not await _wait(0.3, tok):
		return
	_restore_cam()
	body.pose = "whale_spit_0"
	_shake(12.0, 0.5)
	if is_instance_valid(swallowed):
		var spot := _clamp_arena(global_position + Vector2(body.face * 260.0, 120.0), 80.0)
		swallowed.global_position = _mouth()
		var tw := create_tween()
		tw.tween_property(swallowed, "global_position", spot, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tweens.append(tw)
	if is_instance_valid(interior):
		interior.queue_free()
	interior = null
	# la sala se ilumina de golpe
	if is_instance_valid(_light):
		var lt := _light.create_tween()
		lt.tween_property(_light, "level", 1.0, 0.1)
		lt.tween_interval(0.6)
		lt.tween_property(_light, "level", 0.0, 0.8)
	Epic.flash(get_parent(), Color(0.8, 1.0, 1.0), 0.5, 0.5)
	if not await _wait(0.6, tok):
		return
	await _climax(tok)


func _climax(tok: int) -> void:
	_music("final2")
	var bars := Epic.cinema(get_parent())
	_cinema.append(bars)
	_actors = Epic.grab(get_tree())
	var cy := arena_rect.get_center().y + 80.0
	_clash_home = Vector2(arena_rect.get_center().x - 230.0, cy)
	_tw(self, "global_position", _clash_home, 0.5)
	body.face = 1.0
	body.pose = ""
	var meet := Vector2(arena_rect.get_center().x + 250.0, cy)
	var spots: Array = []
	for i in _actors.size():
		spots.append(meet + Vector2(i * 50.0, (i % 2) * 40.0))
	await Epic.run_group(_actors, spots, 520.0)
	if tok != _tok:
		return
	_actor_home = []
	for a in _actors:
		if is_instance_valid(a):
			_actor_home.append((a as Node2D).global_position)
			Epic.face(a, Vector2.LEFT)
	Epic.cam_zoom(get_tree(), 1.2, 0.4)
	Epic.cam_focus(get_tree(), Vector2(arena_rect.get_center().x, cy - 90.0))
	# 1) CHOQUE DE MANDÍBULAS
	for i in CLASHES:
		if not await _jaws_clash(i, tok):
			return
	# 2) PIDE AYUDA ({help})
	var asked := false
	while not asked:
		if tok != _tok:
			return
		var q2 := Epic.qte(get_parent(), "press", "help", "¡PIDE AYUDA!", {"limit": 4.0, "col": Color(0.45, 1.0, 0.65), "sub": "Llama a Sudo"})
		_cinema.append(q2)
		asked = await q2.done
		if tok != _tok:
			return
		if not asked:
			_final_hurt(1, _mouth())
	await _sudo_rescue(tok)


## Un choque de mandíbulas: QTE de tiempo como los puños del leak. Acierto = choque; fallo = mordida (no mata).
func _jaws_clash(i: int, tok: int) -> bool:
	var home := _clash_home
	var front: Vector2 = _actor_home[0] if not _actor_home.is_empty() else home + Vector2(480, 0)
	var mid := (home + front) * 0.5
	var contact := mid + Vector2(0, -90)
	body.face = 1.0
	body.pose = "whale_full_0"
	if not await _wait(0.35, tok):
		return false
	var dur: float = CLASH_DUR[i]
	var q := Epic.qte(get_parent(), "timing", "action_primary", "¡CHOQUE DE MANDÍBULAS! %d/%d" % [i + 1, CLASHES],
		{"dur": dur, "win_from": 0.6, "win_to": 0.9, "col": ACCENT, "sub": "Golpea cuando el aro llegue al verde"})
	_cinema.append(q)
	Engine.time_scale = 0.5
	var reach_t := dur * 0.75 * 0.5
	body.pose = "whale_gulp_0"
	_tw(self, "global_position", mid + Vector2(-150, 0), reach_t)
	var dests: Array = []
	for k in _actor_home.size():
		dests.append(mid + Vector2(60.0 + k * 40.0, (_actor_home[k] as Vector2).y - front.y))
	Epic.run_group(_actors, dests, (front.x - mid.x) / maxf(0.1, reach_t) * 1.05, true)
	q.pressed.connect(func() -> void:
		for a in _actors:
			if is_instance_valid(a):
				Epic.act(a, "attack", Vector2.LEFT))
	var ok: bool = await q.done
	Engine.time_scale = 1.0
	if tok != _tok:
		return false
	if ok:
		var jaws := Fx.Debris.new()
		jaws.tex_name = "p_jaws"
		jaws.size = 150.0 + 20.0 * i
		jaws.gravity = 0.0
		jaws.grow = 0.5
		jaws.life = 0.45
		get_parent().add_child(jaws)
		jaws.global_position = contact
		Epic.flash(get_parent(), Color.WHITE, 0.45, 0.25)
		Epic.word(get_parent(), contact + Vector2(0, -90), "¡CHOQUE!", Color(0.8, 1.0, 1.0), 38 + i * 4)
		Epic.speed_lines(get_parent(), 0.4, Color(1, 1, 1, 0.5))
		GameFeel.hit_stop(get_tree(), 0.14)
		_shake(8.0 + i * 2.0, 0.4)
		body.hurt_wobble()
	else:
		Epic.word(get_parent(), contact + Vector2(80, -40), "¡AUCH!", Color(1, 0.45, 0.4), 34)
		_final_hurt(2, _mouth())
		_shake(6.0, 0.3)
	_tw(self, "global_position", home, 0.35)
	Epic.run_group(_actors, _actor_home, 1100.0, true)
	await get_tree().create_timer(0.5).timeout
	body.pose = ""
	return tok == _tok


## Llega SUDO (rayo verde), dice su línea y lanza el ASTRA (aliado y astros del final del leak).
func _sudo_rescue(tok: int) -> void:
	var base: Vector2 = _actor_home[0] if not _actor_home.is_empty() else arena_rect.get_center()
	var spot := _clamp_arena(base + Vector2(110, 10))
	var bolt := SudoFx.Bolt.new()
	bolt.harmless = true
	bolt.warn = 0.3
	bolt.r = 46.0
	get_parent().add_child(bolt)
	bolt.global_position = spot
	await get_tree().create_timer(0.32).timeout
	if tok != _tok:
		return
	_ally = LeakFx.SudoAlly.new()
	get_parent().add_child(_ally)
	_ally.global_position = spot
	_ally.set("pose", "arrive")
	_cinema.append(_ally)
	Epic.flash(get_parent(), Color(0.6, 1.0, 0.75), 0.35, 0.3)
	_music("epic")
	await get_tree().create_timer(0.5).timeout
	if tok != _tok:
		return
	_ally.set("pose", "talk")
	var d: Node = Dialogue.say(get_parent(), [["SUDO", SUDO_LINE, "serious"]])
	await d.finished
	if tok != _tok:
		return
	# ASTRA
	_ally.set("pose", "charge")
	var astros: Array = []
	for k in ["terra", "luna", "sol"]:
		var a := LeakFx.Astro.new()
		a.kind = k
		get_parent().add_child(a)
		a.global_position = spot + Vector2(0, -40)
		astros.append(a)
		_cinema.append(a)
	var offs := [Vector2(-70, -230), Vector2(0, -260), Vector2(70, -230)]
	for i in 3:
		create_tween().tween_property(astros[i], "global_position", spot + offs[i], 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Final.title(self, "ASTRA", Color(0.8, 0.75, 1.0), "sudo: permiso concedido", 1.4)
	await get_tree().create_timer(0.9).timeout
	if tok != _tok:
		return
	_ally.set("pose", "invoke")
	var ball := LeakFx.AstraOrb.new()
	ball.r = 18.0
	get_parent().add_child(ball)
	ball.global_position = spot + Vector2(0, -250)
	_cinema.append(ball)
	for a in astros:
		if is_instance_valid(a):
			create_tween().tween_property(a, "global_position", ball.global_position, 0.4)
	create_tween().tween_property(ball, "r", 64.0, 0.9)
	await get_tree().create_timer(1.0).timeout
	if tok != _tok:
		return
	for a in astros:
		if is_instance_valid(a):
			a.queue_free()
	_ally.set("pose", "throw")
	var hit := create_tween()
	hit.tween_property(ball, "global_position", _core(), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await hit.finished
	if tok != _tok:
		return
	final_victory = true
	var a2 := _arena()
	if a2:
		a2.call("music_final", "win")
	Epic.whiteout(get_parent(), Color.WHITE, 1.0, 0.2)
	_shake(14.0, 0.9)
	if is_instance_valid(ball):
		ball.queue_free()
	# remate: el pez se apaga en luz
	body.pose = "dead_0"
	body.scale_mult = 1.4
	var fade := create_tween()
	fade.tween_property(body, "modulate", Color(2.0, 2.2, 2.2, 1.0), 0.5)
	fade.tween_property(body, "modulate", Color(1.6, 1.8, 2.0, 0.0), 1.2)
	Final.title(self, "ENLACE BLOQUEADO", ACCENT, "proceso terminado por sudo", 2.0)
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(_ally):
		_ally.set("pose", "thumb")
	_cinema.erase(_ally)
	_clear_cinema()
	Epic.cam_reset(get_tree(), 0.5)
	Epic.release(_actors)
	hp = 0
	hp_changed.emit(hp, MAX_HP)
	_die()


# --- Peceras: luz y encandilado ---------------------------------------------------------

## La sala se ilumina `t` s: los señuelos falsos se deshacen (también el que pisa un jugador, sin
## engancharlo) y el jefe queda ENCANDILADO; si estaba escondido en el tanque, sale encandilado.
func light_up(t: float) -> void:
	lit = true
	_lit_left = maxf(_lit_left, t)
	_expose_lures()
	if is_instance_valid(_light):
		var tw := _light.create_tween()
		tw.tween_property(_light, "level", 1.0, 0.15)
	Epic.flash(get_parent(), Color(0.7, 1.0, 1.0), 0.35, 0.4)
	if state not in ["dead", "transition", "intro", "paused", "final"]:
		_daze()
	# final: el compañero de afuera golpeó una pecera y entra luz al estómago
	if state == "final" and is_instance_valid(interior):
		interior.outside_light()


func _expose_lures() -> void:
	if not is_inside_tree():
		return
	for l in get_tree().get_nodes_in_group("phishing_lure"):
		if bool(l.get("fake")):
			l.call("expose")


func _update_light(delta: float) -> void:
	if not lit:
		return
	_expose_lures()   # los que caigan mientras dura la luz también se deshacen
	_lit_left -= delta
	if _lit_left <= 0.0:
		lit = false
		if is_instance_valid(_light):
			var tw := _light.create_tween()
			tw.tween_property(_light, "level", 0.0, 0.5)


## ENCANDILADO: dazed_0 durante DAZE_TIME s, recibe x DAZE_MULT.
func _daze() -> void:
	_interrupt()
	var tok := _tok
	if phase == 1 and not emerged:
		_look("out", 0.2)
		emerged = true
	state = "dazed"
	body.mood = 0
	body.pose = "dazed_0"
	_say("¡ENCANDILADO!", Color(1, 1, 0.7), 1.2)
	Epic.word(get_parent(), lock_point() + Vector2(0, -80), "¡ENCANDILADO! x1.5", Color(1, 1, 0.6), 26, 0.9)
	if not await _wait(DAZE_TIME, tok):
		return
	body.pose = ""
	state = "idle"
	_cd = EMERGED_TIME if phase == 1 else 0.6


# --- Daño y fases -------------------------------------------------------------------

func take_hit(amount: int, from: Vector2) -> void:
	if state in ["intro", "transition", "dead", "paused", "final", "hidden"] or (phase == 1 and not emerged):
		GameFeel.flash(body, 0.06, Color(0.6, 0.8, 0.9))
		if state == "hidden" and is_instance_valid(tank):
			Epic.word(get_parent(), lock_point() + Vector2(0, -40), "ESCONDIDO", Color(0.7, 0.9, 1.0), 16, 0.5)
		return
	var dazed := state == "dazed"
	var dmg := int(ceil(amount * (2.0 if tank_open else 1.0) * (DAZE_MULT if dazed else 1.0)))
	var toward := from - _core()
	toward = Vector2.DOWN if toward.length() < 0.01 else toward.normalized()
	# fase 3: el golpe que lo mataría lo deja en 1 y empieza el final (te traga)
	if phase >= 3 and not final_victory and hp - dmg <= 0:
		hp = 1
		hp_changed.emit(hp, MAX_HP)
		_start_final()
		return
	hp = maxi(0, hp - dmg)
	body.hurt_wobble()
	hp_changed.emit(hp, MAX_HP)
	GameFeel.flash(body, 0.1 + 0.02 * dmg, Color(1.0, 1.0, 1.0))
	GameFeel.hit_stop(get_tree(), 0.03 + 0.02 * mini(dmg, 3))
	var num := BossFx.DmgNumber.new()
	num.text = str(dmg) + ("!" if tank_open or dazed else "")
	num.big = tank_open or dazed
	num.color = ACCENT.lightened(0.4) if tank_open or dazed else Color(1, 1, 1)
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
	_release_hooks()
	tank_open = false
	_poise = 0
	var tok := _tok
	state = "transition"
	body.mood = 0
	phase_changed.emit(n, phase_title(n - 1))
	_say(phase_title(n - 1), ACCENT, 1.4)
	if n == 2:
		if not await _break_tank(tok):
			return
	elif n == 3:
		if not await _inflate(tok):
			return
	else:
		body.mood = 2
		if not await _wait(1.0, tok):
			return
		body.mood = 0
	# lluvia de ataques del cambio de fase (inmune hasta que termine), como los demás jefes
	if not await Barrage.run(self, n, tok):
		return
	state = "idle"
	_cd = 0.6


## 1 -> 2: golpea el vidrio dos veces (morph_bump_0), lo revienta (morph_burst_0), vuelan vidrios y
## agua, el tanque queda roto y la sala empieza a inundarse.
func _break_tank(tok: int) -> bool:
	emerged = false
	_look("peek", 0.2)
	body.pose = "morph_bump_0"
	for i in 2:
		_tw(body, "reach", Vector2(0, 16), 0.12)
		if not await _wait(0.18, tok):
			return false
		_tw(body, "reach", Vector2.ZERO, 0.2)
		if is_instance_valid(tank):
			tank.bump(1.0)
			Epic.ring(get_parent(), tank.global_position + Vector2(0, -tank.rim() * 0.55), Color(0.8, 0.95, 1.0), 120.0 + 60.0 * i, 0.3, 4.0)
		_shake(4.0 + 3.0 * i, 0.2)
		GameFeel.flash(body, 0.08, Color(0.8, 0.95, 1.0))
		if not await _wait(0.42, tok):
			return false
	# ¡revienta!
	body.pose = "morph_burst_0"
	_look_burst()
	var base := tank.global_position if is_instance_valid(tank) else global_position
	if is_instance_valid(tank):
		tank.shatter()
	_spawn_glass(base)
	Epic.flash(get_parent(), Color(0.75, 0.95, 1.0), 0.3, 0.35)
	Epic.burst(get_parent(), base + Vector2(0, -120), ACCENT, 26, 420.0, 0.7, 0.8)
	_shake(10.0, 0.45)
	_start_flood()
	if not await _wait(0.55, tok):
		return false
	# sale nadando al frente del tanque roto
	body.pose = ""
	_look("swim", 0.45)
	_tw(self, "global_position", _clamp_arena(global_position + Vector2(0, 90), 90.0), 0.45)
	emerged = true
	return await _wait(0.5, tok)


func _look_burst() -> void:
	_tw(body, "squeeze", 1.0, 0.12)
	_tw(body, "hover", OUT_HOVER * 0.7, 0.12)
	_tw(body, "lure_glow", 0.0, 0.12)


func _spawn_glass(base: Vector2) -> void:
	var parent := get_parent()
	for i in 16:
		var d := Fx.Debris.new()
		d.tex_name = "p_glass_l" if i % 3 == 0 else "p_glass_s"
		d.size = randf_range(34.0, 52.0) if d.tex_name == "p_glass_l" else randf_range(20.0, 32.0)
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		d.vel = Vector2.from_angle(a) * randf_range(260.0, 520.0)
		d.spin = randf_range(-9.0, 9.0)
		d.life = randf_range(0.9, 1.4)
		d.floor_y = base.y + randf_range(-30.0, 70.0)
		parent.add_child(d)
		d.global_position = base + Vector2(randf_range(-50, 50), -tank_mid())
	for i in 3:
		var s := Fx.Debris.new()
		s.tex_name = "p_splash"
		s.size = 64.0 + 22.0 * i
		s.gravity = 0.0
		s.grow = 0.8
		s.life = 0.6 + 0.15 * i
		parent.add_child(s)
		s.global_position = base + Vector2((i - 1) * 60.0, 6.0)


func tank_mid() -> float:
	return tank.rim() * 0.55 if is_instance_valid(tank) else 120.0


## La sala se inunda en FLOOD_TIME s (no lo cancelan las interrupciones; sí el reintento, que recarga la escena).
func _start_flood() -> void:
	if _flood_tw and _flood_tw.is_valid():
		return
	_flood_tw = create_tween()
	_flood_tw.tween_property(self, "water_level", 1.0, FLOOD_TIME).from(water_level)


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
	_cd = 0.5 if phase > 1 else 1.2
	body.mood = 0


func _clear_world() -> void:
	for h in get_tree().get_nodes_in_group("boss_hazard"):
		h.queue_free()


# --- Aparición ---------------------------------------------------------------------------

func start_intro(skip: bool) -> void:
	state = "intro"
	# el tanque va un poco más abajo que el centro para que el pez asomado entre en pantalla
	position += Vector2(0, 190)
	_spawn_props.call_deferred()
	body.pose = ""
	body.squeeze = IN_SQUEEZE
	body.hover = HIDE_HOVER
	body.lure_glow = 1.0
	if skip:
		await get_tree().create_timer(0.6).timeout
		intro_finished.emit()
		return
	# dentro del tanque solo se ve la luz del señuelo; asoma, saluda y se vuelve a esconder
	modulate = Color(1, 1, 1, 0.0)
	_say("> enlace sospechoso: phishing.exe", Color(1, 0.4, 0.35), 1.6)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.8)
	await tw.finished
	await get_tree().create_timer(0.8).timeout
	_look("peek", 0.3)
	await get_tree().create_timer(0.4).timeout
	_look("out", 0.25)
	body.mood = 1
	body.windup(0.6)
	_say("¿Quieres un premio? Haz clic aquí.", ACCENT, 1.4)
	await get_tree().create_timer(1.4).timeout
	body.mood = 0
	_look("hidden", 0.35)
	await get_tree().create_timer(0.4).timeout
	intro_finished.emit()


func begin_fight() -> void:
	if phase == 1:
		_go_hide()
		_cd = 1.2
	else:
		state = "idle"
		_cd = 0.9


func pause_ai() -> void:
	_interrupt()
	_release_hooks()
	_clear_cinema()
	if state != "dead":
		state = "paused"


func _die() -> void:
	_interrupt()
	state = "dead"
	tank_open = false
	body.pose = "dead_0"
	body.squeeze = 1.0
	body.lure_glow = 0.0
	remove_from_group("enemies")
	dark = false          ## vuelven las luces
	_release_hooks()
	_clear_world()
	_apply_water()
	defeated.emit()
