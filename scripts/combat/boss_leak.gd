extends CharacterBody2D
## Boss de la Historia nº 1: MEMORY LEAK (Lab. de cómputo de la FACCI, Facultad de Ciencias de la Vida y Tecnologías).
## Un proceso que se escapó del servidor del laboratorio: metal líquido GRIS que copia todo lo que ve
## (homenaje al robot de metal líquido del cine). No se convierte en nadie: con su metal arma las armas
## y movimientos de héroes que "leyó" en las computadoras del lab.
##
## 6 FORMAS (cada pelea elige 3 al azar, en orden al azar; una por fase):
##   heroe     HÉROE DEL BOSQUE   espada + escudo, giro, rayo de espada, bumerán, bombas      (homenaje: Zelda)
##   agente    AGENTE TÁCTICO     cuchillos, viento de cola, rifle de precisión, anclas, trampa (homenaje: Jett y Chamber)
##   campeon   CAMPEONES          atadura de luz, chispa final, kunai, velo, resplandor de gema, fisura y carnero de la forja (homenaje: Lux, Akali, Taric, Ornn)
##   aguijon   AGUJA Y CLAVO      aguja con hilo, embestida, tormenta de seda, descenso, alma  (homenaje: Hornet y el caballerito)
##   vengador  VENGADOR           martillo del trueno, escudo que rebota, rayo del pecho, telarañas (homenaje: Marvel)
##   bio       ARMA BIOLÓGICA     lanzacohetes, lengua, garra del tirano, tentáculos, horda   (homenaje: Resident Evil)
## Todas: FILTRACIÓN (se derrite, viaja como charco bajo el jugador y sale con púas).
## Cambio de fase: se derrite, el metal fluye en espiral por el piso, vuelve a subir, BRILLA y lanza el
## ATAQUE DE FASE de la nueva forma.
##
## LO ÚNICO: CONGELAR. Hay dos extintores de CO2 en el lab: golpéalos y lanzan un bote a donde está él.
## Si la nube lo atrapa queda CONGELADO (daño x2 + golpe crítico). Pégale 6 de daño congelado y se HACE AÑICOS
## (daño extra) y se tiene que volver a armar. Además, cada 8 de daño se le escapa una GOTA de memoria:
## si llega de vuelta a él, lo cura 2. Destrúyela o písala antes.
##
## FINAL (como los demás jefes, una secuencia con QTE):
##   1. CHOQUE DE PUÑOS: 5 golpes; pulsa ataque justo cuando su puño viene. Acierto = choque que agrieta la
##      dimensión; fallo = te pega (no te mata). Al quinto la dimensión se rompe.
##   2. LLUVIA DE POLVO ESTELAR: solo puedes MANTENER EL BLOQUEO (parry sostenido)...
##   3. ...hasta que se te pide AYUDA ({help}): llega SUDO, frena la lluvia, dice lo suyo y lanza su ASTRA.
##      Esto DESBLOQUEA la mecánica de las ayudas (sudo_help.gd) para el resto de la historia.
## Sin class_name: cargar con preload.

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Fx := preload("res://scripts/combat/boss_leak_fx.gd")
const SudoFx := preload("res://scripts/combat/boss_sudo_fx.gd")
const Final := preload("res://scripts/combat/boss_final.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int, title: String)
signal stunned
signal staggered
signal intro_finished
signal defeated

const MAX_HP := 110
const PHASE_AT := [0.66, 0.33]
const MOVE_SPEED := 95.0
const KEEP_DIST := 210.0
const PAUSE := [1.05, 0.9, 0.75]
const POISE := [10, 13, 16]
const FREEZE_TIME := 3.6
const SHATTER_DMG := 6
const SHATTER_BONUS := 4
const DROP_EVERY := 8
const DROP_HEAL := 2
const CENTER := Vector2(0, -80)

const FORMS := ["heroe", "agente", "campeon", "aguijon", "vengador", "bio"]
const FORM_NAMES := {
	"heroe": "HÉROE DEL BOSQUE", "agente": "AGENTE TÁCTICO", "campeon": "CAMPEONES DE LA GRIETA",
	"aguijon": "AGUJA Y CLAVO", "vengador": "VENGADOR", "bio": "ARMA BIOLÓGICA",
}
## Color del brillo de cada forma (el metal siempre es gris).
const FORM_COL := {
	"heroe": Color(0.55, 1.0, 0.6), "agente": Color(0.55, 0.9, 1.0), "campeon": Color(1.0, 0.9, 0.5),
	"aguijon": Color(1.0, 0.55, 0.6), "vengador": Color(0.55, 0.7, 1.0), "bio": Color(0.95, 0.35, 0.3),
}
const POOL := {
	"heroe": ["tajo_giratorio", "rayo_espada", "bumeran", "bombas"],
	"agente": ["cuchillos", "viento", "francotirador", "anclas", "trampa"],
	"campeon": ["atadura", "kunai", "velo", "resplandor", "singularidad", "fisura", "carnero"],
	"aguijon": ["aguja", "embestida", "seda", "descenso", "espiritu"],
	"vengador": ["martillo", "escudo", "rayo_pecho", "telarana"],
	"bio": ["cohete", "lengua", "garra", "tentaculos", "horda"],
}
const NAMES := {
	"tajo_giratorio": "ATAQUE GIRATORIO", "rayo_espada": "RAYO DE ESPADA", "bumeran": "BUMERÁN", "bombas": "BOMBAS",
	"cuchillos": "RÁFAGA DE CUCHILLOS", "viento": "VIENTO DE COLA", "francotirador": "DISPARO DE PRECISIÓN", "anclas": "ANCLAS", "trampa": "TRAMPA",
	"atadura": "ATADURA DE LUZ", "kunai": "KUNAI", "velo": "VELO DEL CREPÚSCULO", "resplandor": "RESPLANDOR CÓSMICO", "singularidad": "SINGULARIDAD", "fisura": "FISURA VOLCÁNICA", "carnero": "LLAMADO DE LA FORJA",
	"aguja": "AGUJA", "embestida": "EMBESTIDA", "seda": "TORMENTA DE SEDA", "descenso": "DESCENSO", "espiritu": "ALMA VENGATIVA",
	"martillo": "MARTILLO DEL TRUENO", "escudo": "ESCUDO REBOTADOR", "rayo_pecho": "RAYO DEL PECHO", "telarana": "TELARAÑAS",
	"cohete": "LANZACOHETES", "lengua": "LENGUA", "garra": "GARRA DEL TIRANO", "tentaculos": "TENTÁCULOS", "horda": "HORDA",
	"filtracion": "FILTRACIÓN",
}
## Pose del sprite de grokbot que usa cada ataque (boss_leak_<forma>_atk_N, N = pose 4..7 de su hoja).
const ATK_POSE := {
	"tajo_giratorio": 1, "rayo_espada": 1, "bumeran": 3, "bombas": 0,
	"cuchillos": 0, "viento": 1, "francotirador": 2, "anclas": 3, "trampa": 3,
	"atadura": 0, "kunai": 1, "velo": 1, "resplandor": 2, "singularidad": 0, "fisura": 3, "carnero": 3,
	"aguja": 0, "embestida": 1, "seda": 2, "descenso": 3, "espiritu": 0,
	"martillo": 0, "escudo": 1, "rayo_pecho": 2, "telarana": 3,
	"cohete": 0, "garra": 1, "lengua": 2, "tentaculos": 3, "horda": 3,
}
## Pose para PREPARAR el golpe cuando la hoja tiene una que sirve (si no, respira agitado con los cuadros de idle).
const WIND_POSE := {"rayo_espada": 2, "heroe": 2}
const PHASE_POSE := {"heroe": 1, "agente": 0, "campeon": 0, "aguijon": 2, "vengador": 0, "bio": 0}

const PHASE_ATK := {
	"heroe": "GIRO DEL HÉROE", "agente": "TORMENTA DE FILOS", "campeon": "CHISPA FINAL",
	"aguijon": "TORMENTA DE SEDA", "vengador": "TORMENTA DE TRUENO", "bio": "BOMBARDEO",
}

var hp: int = MAX_HP
var phase: int = 1
var state: String = "intro"
var arena_rect: Rect2 = Rect2(-520, -330, 1040, 660)
var player: CharacterBody2D
var tank_open: bool = false
var enraged: bool = false   ## (el HUD común lo lee; este jefe no tiene furia)
var final_victory: bool = false
## Las 3 formas de esta pelea (en orden) y la actual.
var forms: Array = []
var form := "base"
var frozen_left := 0.0
var drops_leaked := 0

var _tok := 0
var _cd := 1.0
var _last := ""
var _poise := 0
var _t := 0.0
var _tweens: Array[Tween] = []
var _dashing := false
var _dash_dmg := 2
var _frozen_dmg := 0
var _dmg_acc := 0
var _shield := false
var _melted := false
var _cinema: Array = []
var _clash_home := Vector2.ZERO          ## dónde se para el jefe en el choque de puños
var _actor_home: Array = []              ## dónde se para el grupo en el choque
var extinguishers: Array = []
var body: Fx.Body
var _bubble: Bubble
var _ally: Node2D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	z_index = 1
	collision_layer = 3
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 18)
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
	hr.size = Vector2(76, 170)
	hs.shape = hr
	hs.position = Vector2(0, -85)
	hurt.add_child(hs)
	add_child(hurt)
	GameFeel.add_shadow(self, Vector2(0, -2), Vector2(38, 10))
	body = Fx.Body.new()
	add_child(body)
	_bubble = Bubble.new()
	add_child(_bubble)
	var pool := FORMS.duplicate()
	pool.shuffle()
	forms = pool.slice(0, 3)


func set_player(p: CharacterBody2D) -> void:
	player = p


func lock_point() -> Vector2:
	return global_position + Vector2(0, -90)


func form_title(i: int) -> String:
	return str(FORM_NAMES.get(forms[i], "?")) if i < forms.size() else "?"


func accent() -> Color:
	return FORM_COL.get(form, Color(0.85, 0.9, 1.0))


# --- Bucle ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	if frozen_left > 0.0:
		frozen_left -= delta
	if _player_ok():
		z_index = 3 if _player_feet().y < global_position.y else 1
		var dx := _player_feet().x - global_position.x
		if absf(dx) > 12.0 and state != "attack":
			body.face = signf(dx)
	if _dashing:
		for v in _victims():
			_victim = v
			if _player_body().distance_to(global_position + Vector2(0, -60)) < 56.0 and CoopBoss.once(self, "dash%d" % _tok, v):
				hurt_player(_dash_dmg, global_position + Vector2(0, -60), false)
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
	global_position.x = clampf(global_position.x, arena_rect.position.x + 70.0, arena_rect.end.x - 70.0)
	global_position.y = clampf(global_position.y, arena_rect.position.y + 210.0, arena_rect.end.y - 30.0)


func _choose_attack() -> void:
	CoopBoss.retarget(self)
	var pick := ""
	if randf() < 0.14 and _last != "filtracion":
		pick = "filtracion"
	else:
		var bag: Array = []
		for a in POOL.get(form, []):
			if a != _last:
				bag.append(a)
		if bag.is_empty():
			bag = ["filtracion"]
		pick = str(bag[randi() % bag.size()])
	if pick == "horda" and get_tree().get_nodes_in_group("boss_minion").size() >= 4:
		pick = "tentaculos"
	_last = pick
	start_attack(pick)


## Empieza un ataque concreto: pose/animación del cuerpo, nombre en pantalla y la corrutina.
## (También lo usan las pruebas para lanzar cada ataque con su animación.)
func start_attack(pick: String) -> void:
	_tok += 1
	state = "attack"
	velocity = Vector2.ZERO
	body.mood = 1
	body.atk = int(ATK_POSE.get(pick, randi() % 4))
	body.atk_name = pick
	body.wind_atk = int(WIND_POSE.get(pick, -1))
	body.windup(0.3)
	_say(str(NAMES.get(pick, pick.to_upper())), accent(), 1.0)
	call("_atk_" + pick, _tok)


func _end_attack(tok: int) -> void:
	if tok != _tok:
		return
	state = "idle"
	body.mood = 0
	body.recover(0.4)
	_rest()
	_cd = PAUSE[phase - 1]


# --- Utilidades -----------------------------------------------------------------

var _victim: Node2D = null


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


func _aim(from: Vector2) -> Vector2:
	if not _player_ok():
		return Vector2.DOWN
	var d := _player_body() - from
	return Vector2.DOWN if d.length() < 0.01 else d.normalized()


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


func _hand_r() -> Vector2:
	return global_position + body.hand_r()


func _hand_l() -> Vector2:
	return global_position + body.hand_l()


func _core() -> Vector2:
	return global_position + CENTER


func _say(text: String, col: Color = Color(0.85, 0.9, 1.0), time: float = 1.1) -> void:
	if _bubble:
		_bubble.show_text(text, col, time)


func _rest() -> void:
	_tw(body, "arm_r", 0.15, 0.25)
	_tw(body, "arm_l", -0.15, 0.25)
	_tw(body, "lean", 0.0, 0.25)


## Brazo derecho apuntando a `at` (ángulo del cuerpo: 0 = abajo).
func _point_r(at: Vector2, time: float = 0.15) -> void:
	var d := at - (global_position + Vector2(26, -118))
	_tw(body, "arm_r", -(d.angle() - PI * 0.5), time)


func _point_l(at: Vector2, time: float = 0.15) -> void:
	var d := at - (global_position + Vector2(-26, -118))
	_tw(body, "arm_l", -(d.angle() - PI * 0.5), time)


func _windup(tok: int, time: float = 0.35) -> bool:
	_tw(body, "arm_r", PI * 0.85, time)
	body.windup(time)
	_charge_fx(_hand_r(), time, 90.0)
	return await _wait(time, tok)


## Carga de energía con arte (orbe del rayo, cuadros 0-3) en vez de círculos de código.
func _charge_fx(at: Vector2, time: float, size: float = 110.0) -> void:
	Fx.FxAnim.play(get_parent(), "beam", at, size, maxf(0.2, time), false, 9, Vector2i(0, 3))


## Mira hacia `at` (voltea la pose) y suelta el golpe durante `d` s.
func _act_toward(at: Vector2, d: float = 0.3) -> void:
	if absf(at.x - global_position.x) > 8.0:
		body.face = signf(at.x - global_position.x)
	body.act(d)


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
	body.invisible = 0.0
	body.shield_up = 0.0
	body.glow = 0.0
	_shield = false
	if _melted:
		_melted = false
		body.melt = 0.0
	visible = true


func hurt_player(amount: int, from: Vector2, unblockable: bool = false) -> void:
	if not _player_ok() or state in ["dead", "paused"]:
		return
	_who().call("take_hit", amount, from, unblockable)


func _proj(kind: String, at: Vector2, vel: Vector2, o: Dictionary = {}) -> Node2D:
	if at.distance_to(global_position) < 260.0:
		_act_toward(at + vel * 0.3 if vel.length() > 1.0 else (_player_body() if _player_ok() else at), 0.28)
	else:
		_act_toward(at, 0.24)
	var p := Fx.Proj.new()
	p.boss = self
	p.player = player
	p.kind = kind
	p.vel = vel
	p.arena = arena_rect
	for k in o.keys():
		p.set(k, o[k])
	get_parent().add_child(p)
	p.global_position = at
	return p


func _zone(style: String, at: Vector2, o: Dictionary = {}) -> Node2D:
	if o.get("follow", null) == self:
		body.windup(float(o.get("warn", 0.4)))
		_launch_act(float(o.get("warn", 0.4)), float(o.get("active", 0.3)) + 0.15)
	else:
		_act_toward(at, 0.3)
	var z := Fx.Zone.new()
	z.boss = self
	z.player = player
	z.style = style
	for k in o.keys():
		z.set(k, o[k])
	get_parent().add_child(z)
	z.global_position = at
	return z


func _beam(style: String, at: Vector2, angle: float, o: Dictionary = {}) -> Node2D:
	if absf(cos(angle)) > 0.2:
		body.face = signf(cos(angle))
	var ch := float(o.get("charge", 0.6))
	body.windup(ch)
	_launch_act(ch, float(o.get("dur", 0.3)) + 0.2)
	var b := Fx.Beam.new()
	b.boss = self
	b.player = player
	b.style = style
	b.angle = angle
	for k in o.keys():
		b.set(k, o[k])
	get_parent().add_child(b)
	b.global_position = at
	return b


func _field(style: String, at: Vector2, o: Dictionary = {}) -> Node2D:
	_act_toward(at, 0.4)
	var f := Fx.SlowField.new()
	f.boss = self
	f.player = player
	f.style = style
	for k in o.keys():
		f.set(k, o[k])
	get_parent().add_child(f)
	f.global_position = at
	return f


## Suelta el golpe cuando termina la carga (rayos, giros que siguen al jefe).
func _launch_act(delay: float, d: float) -> void:
	var tok := _tok
	get_tree().create_timer(maxf(0.01, delay)).timeout.connect(func() -> void:
		if tok == _tok and is_instance_valid(body) and body.mood == 1:
			body.act(d))


## Embestida: se desliza hasta `dest` haciendo daño al tocar (con estela).
func _dash_to(dest: Vector2, time: float, tok: int, dmg: int = 2) -> bool:
	_dashing = true
	_dash_dmg = dmg
	_act_toward(dest, time + 0.1)
	var tw := _tw(self, "global_position", _clamp_arena(dest), time)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var ghosts := int(time / 0.05)
	for i in ghosts:
		if tok != _tok:
			break
		Fx.LFx.burst(get_parent(), global_position + Vector2(0, -60), Color(accent(), 0.6), 2, 80.0, 0.2, 0.3)
		await get_tree().create_timer(0.05).timeout
	_dashing = false
	return tok == _tok


## Viaje como charco (filtración / teletransporte): invulnerable mientras está derretido.
func _flow_to(dest: Vector2, time: float, tok: int) -> bool:
	_melted = true
	_tw(body, "melt", 1.0, 0.22)
	if not await _wait(0.22, tok):
		return false
	var trail := Fx.FlowTrail.new()
	get_parent().add_child(trail)
	var from := global_position
	var to := _clamp_arena(dest)
	var steps := maxi(4, int(time / 0.04))
	for i in steps:
		if tok != _tok:
			return false
		global_position = from.lerp(to, float(i + 1) / steps) + Vector2(0, sin(float(i) / steps * PI) * 10.0)
		trail.add(global_position)
		await get_tree().create_timer(time / steps).timeout
	_tw(body, "melt", 0.0, 0.25)
	if not await _wait(0.25, tok):
		return false
	_melted = false
	return true


# --- Ataques: HÉROE DEL BOSQUE (homenaje: espada, escudo, bumerán y bombas) -----------------------

func _atk_tajo_giratorio(tok: int) -> void:
	if _player_ok() and _player_feet().distance_to(global_position) > 150.0:
		var dest := _player_feet() + (global_position - _player_feet()).normalized() * 110.0
		if not await _dash_to(dest, 0.35, tok, 1):
			return
	_tw(body, "arm_r", -PI * 0.6, 0.35)
	_charge_fx(_core(), 0.45, 150.0)
	_zone("spin", global_position, {"r": 160.0, "warn": 0.5, "active": 0.3, "dmg": 2, "follow": self, "col": accent()})
	if not await _wait(0.5, tok):
		return
	for i in 6:
		body.arm_r = -PI * 0.6 + i * TAU / 6.0
		await get_tree().create_timer(0.05).timeout
	Fx.LFx.ring(get_parent(), global_position, accent(), 220.0, 0.4, 10.0)
	if await _wait(0.4, tok):
		_end_attack(tok)


func _atk_rayo_espada(tok: int) -> void:
	for i in 3:
		if not _player_ok():
			break
		_tw(body, "arm_r", PI * 0.8, 0.18)
		if not await _wait(0.22, tok):
			return
		var d := _aim(_hand_r())
		_point_r(_player_body(), 0.08)
		_proj("beam_sword", _hand_r(), d * 560.0, {"dmg": 1, "r": 14.0, "col": accent().lightened(0.4), "life": 2.5})
		if not await _wait(0.32, tok):
			return
	_end_attack(tok)


func _atk_bumeran(tok: int) -> void:
	_tw(body, "arm_l", PI * 0.7, 0.25)
	if not await _wait(0.3, tok):
		return
	var d := _aim(_hand_l())
	for s in [-0.4, 0.4]:
		_proj("boomerang", _hand_l(), d.rotated(s) * 470.0, {"dmg": 1, "ret_after": 0.75, "spin": 20.0, "life": 3.2, "parryable": false})
	_point_l(_player_body(), 0.1)
	if await _wait(1.4, tok):
		_end_attack(tok)


func _atk_bombas(tok: int) -> void:
	for i in 3:
		if not _player_ok():
			break
		_tw(body, "arm_l", PI * 0.9, 0.12)
		var at := _clamp_arena(_player_feet() + Vector2(randf_range(-50, 50), randf_range(-30, 30)) * (0.3 + i * 0.5))
		_zone("bomb", at, {"r": 74.0, "warn": 1.3, "active": 0.2, "dmg": 2})
		if not await _wait(0.35, tok):
			return
		_tw(body, "arm_l", -0.15, 0.12)
	if await _wait(1.0, tok):
		_end_attack(tok)


# --- Ataques: AGENTE TÁCTICO (homenaje: cuchillos y viento / rifle, anclas y trampa) ----------------

func _atk_cuchillos(tok: int) -> void:
	for w in 2:
		_tw(body, "arm_r", PI * 0.7, 0.18)
		if not await _wait(0.28, tok):
			return
		var d := _aim(_hand_r())
		for i in 5:
			_proj("knife", _hand_r(), d.rotated((i - 2) * 0.16) * 620.0, {"dmg": 1, "r": 10.0, "life": 2.0})
		_point_r(_player_body(), 0.06)
		if not await _wait(0.4, tok):
			return
	_end_attack(tok)


func _atk_viento(tok: int) -> void:
	for i in 2:
		if not _player_ok():
			break
		var target := _player_feet()
		var dest := target + (target - global_position).normalized() * 140.0
		_zone("line", global_position, {"shape": "line", "to": _clamp_arena(dest) - global_position, "width": 50.0, "warn": 0.42, "active": 0.05, "dmg": 0, "col": Color(0.6, 0.9, 1.0)})
		if not await _wait(0.42, tok):
			return
		Epic.speed_lines(get_parent(), 0.25, Color(0.8, 0.95, 1.0, 0.4))
		if not await _dash_to(dest, 0.2, tok, 2):
			return
		GameFeel.dust(get_parent(), global_position, 8, Vector2.ZERO, 6.0, Vector2(30, 6))
		if not await _wait(0.25, tok):
			return
	_end_attack(tok)


func _atk_francotirador(tok: int) -> void:
	for i in 2:
		if not _player_ok():
			break
		_point_l(_player_body(), 0.2)
		var b := _beam("sniper", _hand_l(), (_player_body() - _hand_l()).angle(), {"charge": 1.05, "dur": 0.12, "width": 18.0, "dmg": 3, "aim": player, "unblockable": false})
		if not await _wait(1.1, tok):
			return
		_shake(4.0, 0.15)
		Epic.flash(get_parent(), Color(1, 0.95, 0.85), 0.15, 0.15)
		if is_instance_valid(b):
			_point_l(b.global_position + Vector2.RIGHT.rotated(float(b.get("angle"))) * 200.0, 0.05)
		if not await _wait(0.45, tok):
			return
	_end_attack(tok)


func _atk_anclas(tok: int) -> void:
	var a := _clamp_arena(Vector2(arena_rect.position.x + 200.0, randf_range(arena_rect.position.y + 260.0, arena_rect.end.y - 140.0)))
	var b := _clamp_arena(Vector2(arena_rect.end.x - 200.0, randf_range(arena_rect.position.y + 260.0, arena_rect.end.y - 140.0)))
	for at in [a, b]:
		Fx.LFx.ring(get_parent(), at, Color(0.5, 0.9, 1.0), 60.0, 0.6, 4.0)
	for at in [a, b]:
		if not await _flow_to(at, 0.35, tok):
			return
		for i in 3:
			if not _player_ok():
				break
			_point_l(_player_body(), 0.06)
			_proj("bullet", _hand_l(), _aim(_hand_l()) * 700.0, {"dmg": 1, "r": 9.0, "life": 2.0})
			if not await _wait(0.22, tok):
				return
	_end_attack(tok)


func _atk_trampa(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	_tw(body, "arm_l", PI * 0.5, 0.2)
	_field("trap", _player_feet(), {"r": 85.0, "life": 4.0, "slow": 0.4})
	if not await _wait(0.5, tok):
		return
	for i in 3:
		_point_l(_player_body(), 0.06)
		_proj("bullet", _hand_l(), _aim(_hand_l()) * 640.0, {"dmg": 1, "r": 9.0})
		if not await _wait(0.3, tok):
			return
	_end_attack(tok)


# --- Ataques: CAMPEONES (homenaje: luz, kunai y gemas) -------------------------------------------

func _atk_atadura(tok: int) -> void:
	_tw(body, "arm_r", PI * 0.75, 0.3)
	if not await _wait(0.4, tok):
		return
	var d := _aim(_hand_r())
	for s in [-0.25, 0.25]:
		_proj("bind", _hand_r(), d.rotated(s) * 380.0, {"dmg": 1, "r": 15.0, "root": 1.1, "life": 3.0, "parryable": false})
	if await _wait(0.8, tok):
		_end_attack(tok)


func _atk_kunai(tok: int) -> void:
	for w in 3:
		_tw(body, "arm_l", PI * 0.6, 0.12)
		if not await _wait(0.2, tok):
			return
		var d := _aim(_hand_l())
		for i in 3:
			_proj("kunai", _hand_l(), d.rotated((i - 1) * 0.22) * 700.0, {"dmg": 1, "r": 10.0, "life": 2.0})
		if not await _wait(0.25, tok):
			return
	_end_attack(tok)


func _atk_velo(tok: int) -> void:
	_field("smoke", global_position, {"r": 110.0, "life": 1.8})
	_tw(body, "invisible", 1.0, 0.3)
	if not await _wait(0.6, tok):
		return
	if _player_ok():
		var side := Vector2(-1.0 if randf() < 0.5 else 1.0, 0.0)
		global_position = _clamp_arena(_player_feet() + side * 80.0 + Vector2(0, -12))
	if not await _wait(0.35, tok):
		return
	_tw(body, "invisible", 0.0, 0.12)
	_point_l(_player_body(), 0.08)
	_zone("claw", global_position + Vector2(0, -6), {"r": 95.0, "warn": 0.32, "active": 0.15, "dmg": 2, "shape": "circle"})
	if await _wait(0.7, tok):
		_end_attack(tok)


func _atk_resplandor(tok: int) -> void:
	_shield = true
	_tw(body, "shield_up", 1.0, 0.25)
	_tw(body, "arm_r", PI, 0.3)
	_tw(body, "arm_l", -PI, 0.3)
	for ring_i in 2:
		if not await _wait(0.65, tok):
			return
		for i in 10:
			var a := TAU * i / 10.0 + ring_i * 0.31
			_proj("star", _core(), Vector2.RIGHT.rotated(a) * 290.0, {"dmg": 1, "r": 12.0, "life": 3.0})
		Fx.LFx.ring(get_parent(), _core(), Color(0.8, 1.0, 1.0), 200.0, 0.4, 6.0)
	if not await _wait(0.6, tok):
		return
	_shield = false
	_tw(body, "shield_up", 0.0, 0.3)
	_end_attack(tok)


func _atk_singularidad(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	_tw(body, "arm_r", PI * 0.7, 0.25)
	var at := _player_feet()
	_field("singular", at, {"r": 95.0, "life": 1.5, "slow": 0.5})
	_zone("boom", at, {"r": 95.0, "warn": 1.5, "active": 0.2, "dmg": 2, "col": Color(1, 0.9, 0.5)})
	if await _wait(1.0, tok):
		_end_attack(tok)


## Fisura volcánica (homenaje a Ornn): martillazo al piso y una grieta de lava avanza hacia el jugador.
func _atk_fisura(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	_tw(body, "arm_r", PI, 0.3)
	if not await _wait(0.35, tok):
		return
	_tw(body, "arm_r", -0.3, 0.08)
	_shake(5.0, 0.2)
	var d := (_player_feet() - global_position).normalized()
	for i in 6:
		var at := _clamp_arena(global_position + d * (70.0 + i * 70.0))
		_zone("forge", at, {"r": 52.0, "warn": 0.35 + i * 0.07, "active": 0.2, "dmg": 2, "col": Color(1, 0.5, 0.15)})
	if await _wait(1.1, tok):
		_end_attack(tok)


## Llamado de la forja (homenaje a Ornn): un carnero gigante de metal cruza la arena embistiendo.
## Si lo golpeas con parry se da vuelta y lo embiste a ÉL.
func _atk_carnero(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	_tw(body, "arm_r", PI, 0.3)
	_tw(body, "arm_l", -PI, 0.3)
	_say("¡VEN, CARNERO!", Color(1, 0.6, 0.25), 1.0)
	var left := _player_feet().x > 0.0
	var y := _player_feet().y - 30.0
	var x0 := arena_rect.position.x + 20.0 if left else arena_rect.end.x - 20.0
	_zone("line", Vector2(x0, y + 30.0), {"shape": "line", "to": Vector2((arena_rect.size.x - 40.0) * (1.0 if left else -1.0), 0), "width": 90.0, "warn": 0.9, "active": 0.05, "dmg": 0, "col": Color(1, 0.55, 0.2)})
	if not await _wait(0.9, tok):
		return
	_proj("ram", Vector2(x0, y), Vector2(620.0 * (1.0 if left else -1.0), 0), {"dmg": 2, "r": 40.0, "life": 2.2, "k": 1.0})
	_shake(4.0, 1.0)
	if await _wait(1.0, tok):
		_end_attack(tok)


# --- Ataques: AGUJA Y CLAVO (homenaje: aguja con hilo y clavo) -----------------------------------

func _atk_aguja(tok: int) -> void:
	_tw(body, "arm_r", PI * 0.9, 0.25)
	if not await _wait(0.35, tok):
		return
	_point_r(_player_body(), 0.06)
	_proj("needle", _hand_r(), _aim(_hand_r()) * 720.0, {"dmg": 2, "r": 12.0, "ret_after": 0.5, "life": 2.2})
	if await _wait(1.1, tok):
		_end_attack(tok)


func _atk_embestida(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	var dest := _player_feet() + (_player_feet() - global_position).normalized() * 120.0
	_zone("line", global_position, {"shape": "line", "to": _clamp_arena(dest) - global_position, "width": 56.0, "warn": 0.5, "active": 0.05, "dmg": 0})
	_tw(body, "lean", 0.4 * signf(dest.x - global_position.x), 0.4)
	if not await _wait(0.5, tok):
		return
	if not await _dash_to(dest, 0.22, tok, 2):
		return
	if await _wait(0.4, tok):
		_end_attack(tok)


func _atk_seda(tok: int) -> void:
	if _player_ok():
		if not await _flow_to(_player_feet() + Vector2(randf_range(-60, 60), -40), 0.45, tok):
			return
	_tw(body, "arm_r", PI, 0.2)
	_tw(body, "arm_l", -PI, 0.2)
	_zone("spin", global_position, {"shape": "ring", "r": 140.0, "warn": 0.55, "active": 0.55, "dmg": 2, "follow": self, "col": Color(1, 0.55, 0.6)})
	if not await _wait(0.55, tok):
		return
	for i in 10:
		var a := TAU * i / 10.0 + _t
		var z := _zone("silk", global_position, {"shape": "line", "to": Vector2.RIGHT.rotated(a) * 140.0, "width": 14.0, "warn": 0.0, "active": 0.4, "dmg": 0})
		z.z_index = 4
	if await _wait(0.9, tok):
		_end_attack(tok)


func _atk_descenso(tok: int) -> void:
	_tw(body, "position", Vector2(0, -420), 0.35)
	body.melt = 0.0
	if not await _wait(0.35, tok):
		return
	visible = false
	var at := _player_feet() if _player_ok() else global_position
	var mark := _zone("slam", at, {"r": 110.0, "warn": 1.0, "active": 0.2, "dmg": 2})
	for i in 10:
		if tok != _tok:
			return
		if _player_ok() and i < 7:
			at = at.lerp(_player_feet(), 0.35)
			mark.global_position = at
		await get_tree().create_timer(0.1).timeout
	global_position = _clamp_arena(at)
	visible = true
	body.position = Vector2(0, -420)
	_tw(body, "position", Vector2.ZERO, 0.1)
	if not await _wait(0.12, tok):
		return
	_shake(8.0, 0.3)
	_zone("shriek", global_position, {"shape": "ring", "r": 230.0, "r_in": 115.0, "warn": 0.05, "active": 0.2, "dmg": 1})
	if await _wait(0.6, tok):
		_end_attack(tok)


func _atk_espiritu(tok: int) -> void:
	for i in 2:
		_tw(body, "arm_r", PI * 0.55, 0.18)
		if not await _wait(0.3, tok):
			return
		_proj("spirit", _hand_r(), _aim(_hand_r()) * 520.0, {"dmg": 2, "r": 15.0, "life": 2.5})
		Fx.LFx.burst(get_parent(), _hand_r(), Color(0.9, 0.9, 1.0), 8, 160.0)
		if not await _wait(0.4, tok):
			return
	_end_attack(tok)


# --- Ataques: VENGADOR (homenaje: martillo, escudo, rayo del pecho y telarañas) ----------------------

func _atk_martillo(tok: int) -> void:
	_tw(body, "arm_r", PI, 0.3)
	body.windup(0.4)
	_charge_fx(_hand_r(), 0.4, 100.0)
	if not await _wait(0.4, tok):
		return
	_proj("hammer", _hand_r(), _aim(_hand_r()) * 560.0, {"dmg": 2, "r": 18.0, "k": 1.3, "ret_after": 0.75, "spin": 16.0, "life": 3.0, "parryable": false})
	body.weapon_out = false
	if _player_ok():
		for i in 3:
			_zone("bolt", _clamp_arena(_player_feet() + Vector2(randf_range(-90, 90), randf_range(-50, 50)) * (1.0 if i else 0.0)), {"r": 58.0, "warn": 0.9 + i * 0.15, "active": 0.15, "dmg": 2})
	if not await _wait(1.6, tok):
		body.weapon_out = true
		return
	body.weapon_out = true
	_end_attack(tok)


func _atk_escudo(tok: int) -> void:
	_tw(body, "arm_l", PI * 0.6, 0.25)
	if not await _wait(0.35, tok):
		return
	_proj("shield", _hand_l(), _aim(_hand_l()) * 540.0, {"dmg": 1, "r": 18.0, "bounces": 3, "life": 4.5, "ret_after": 3.0, "spin": 10.0})
	if await _wait(1.2, tok):
		_end_attack(tok)


func _atk_rayo_pecho(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	var a := (_player_body() - _core()).angle()
	var s := 0.55 if randf() < 0.5 else -0.55
	_tw(body, "arm_r", -PI * 0.5, 0.3)
	_tw(body, "arm_l", PI * 0.5, 0.3)
	_beam("unibeam", _core() + Vector2(0, -10), a - s * 0.5, {"charge": 0.9, "dur": 1.0, "sweep": s, "width": 56.0, "dmg": 2})
	if not await _wait(0.9, tok):
		return
	_shake(5.0, 1.0)
	if await _wait(1.2, tok):
		_end_attack(tok)


func _atk_telarana(tok: int) -> void:
	for i in 3:
		if not _player_ok():
			break
		_point_r(_player_body(), 0.1)
		_proj("web", _hand_r(), _aim(_hand_r()).rotated((i - 1) * 0.18) * 480.0, {"dmg": 1, "r": 14.0, "slow": 2.0, "life": 2.5, "parryable": false})
		if not await _wait(0.3, tok):
			return
	if _player_ok():
		_field("web", _player_feet() + Vector2(randf_range(-40, 40), 0), {"r": 80.0, "life": 4.0, "slow": 0.5})
	if await _wait(0.5, tok):
		_end_attack(tok)


# --- Ataques: ARMA BIOLÓGICA (homenaje: los monstruos de las mansiones y los laboratorios) ---------------

func _atk_cohete(tok: int) -> void:
	for i in 2:
		if not _player_ok():
			break
		_tw(body, "arm_l", PI * 0.15, 0.2)
		if not await _wait(0.35, tok):
			return
		var from := global_position + body.hand_l() + Vector2(18, -36)
		_proj("rocket", from, _aim(from) * 330.0, {"dmg": 2, "r": 16.0, "homing": 1.3, "explode_r": 84.0, "life": 2.8, "parryable": false})
		GameFeel.dust(get_parent(), from, 6, Vector2(-60, 0), 4.0, Vector2(10, 4))
		if not await _wait(0.55, tok):
			return
	_end_attack(tok)


func _atk_lengua(tok: int) -> void:
	for i in 2:
		if not _player_ok():
			break
		var from := global_position + Vector2(0, -140)
		var d := _aim(from)
		_zone("tongue", from, {"shape": "line", "to": d * 400.0, "width": 34.0, "warn": 0.55, "active": 0.15, "dmg": 2})
		if not await _wait(0.85, tok):
			return
	_end_attack(tok)


func _atk_garra(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	var dest := _player_feet() + (_player_feet() - global_position).normalized() * 40.0
	_zone("line", global_position, {"shape": "line", "to": _clamp_arena(dest) - global_position, "width": 60.0, "warn": 0.55, "active": 0.05, "dmg": 0})
	_tw(body, "arm_r", PI * 0.9, 0.4)
	if not await _wait(0.55, tok):
		return
	if not await _dash_to(dest, 0.3, tok, 2):
		return
	_tw(body, "arm_r", -0.4, 0.1)
	_zone("claw", global_position + Vector2(0, -10), {"r": 110.0, "warn": 0.25, "active": 0.15, "dmg": 2, "to": Vector2(120, -20)})
	if await _wait(0.6, tok):
		_end_attack(tok)


func _atk_tentaculos(tok: int) -> void:
	for i in 4:
		if not _player_ok():
			break
		_zone("tentacle", _player_feet(), {"r": 58.0, "warn": 0.6, "active": 0.3, "dmg": 2})
		if not await _wait(0.38, tok):
			return
	if await _wait(0.5, tok):
		_end_attack(tok)


func _atk_horda(tok: int) -> void:
	_tw(body, "arm_r", PI * 0.9, 0.3)
	_tw(body, "arm_l", -PI * 0.9, 0.3)
	body.windup(0.4)
	if not await _wait(0.4, tok):
		return
	for i in 3:
		body.act(0.3)
		var z := Fx.Zombie.new()
		z.boss = self
		z.arena = arena_rect
		get_parent().add_child(z)
		z.global_position = _clamp_arena(global_position + Vector2(-120 + i * 120, 90 + (i % 2) * 40))
		Fx.LFx.burst(get_parent(), z.global_position, Fx.M_LIGHT, 10, 160.0)
		await get_tree().create_timer(0.18).timeout
	if await _wait(0.5, tok):
		_end_attack(tok)


# --- Todas las formas: FILTRACIÓN ------------------------------------------------------------

func _atk_filtracion(tok: int) -> void:
	if not _player_ok():
		_end_attack(tok)
		return
	if not await _flow_to(_player_feet(), 0.9, tok):
		return
	_melted = true
	body.melt = 1.0
	_zone("spike", global_position, {"r": 72.0, "warn": 0.45, "active": 0.2, "dmg": 2})
	if not await _wait(0.45, tok):
		return
	_tw(body, "melt", 0.0, 0.15)
	_melted = false
	if await _wait(0.5, tok):
		_end_attack(tok)


# --- Cambio de fase: se derrite, fluye, sube con la nueva forma y BRILLA ------------------------------

func _morph(new_form: String, tok: int) -> bool:
	_melted = true
	body.mood = 0
	_tw(body, "melt", 1.0, 0.35)
	GameFeel.dust(get_parent(), global_position, 8, Vector2.ZERO, 5.0, Vector2(40, 8))
	if not await _wait(0.35, tok):
		return false
	# el charco recorre una espiral por el piso
	var trail := Fx.FlowTrail.new()
	get_parent().add_child(trail)
	var c := global_position
	for i in 18:
		if tok != _tok:
			return false
		var a := TAU * i / 18.0
		global_position = _clamp_arena(c + Vector2(cos(a) * 70.0, sin(a) * 35.0) * (1.0 - i / 24.0))
		trail.add(global_position)
		await get_tree().create_timer(0.04).timeout
	global_position = c
	form = new_form
	body.form = new_form
	_tw(body, "melt", 0.0, 0.45)
	if not await _wait(0.45, tok):
		return false
	_melted = false
	# brilla
	body.glow = 1.0
	_tw(body, "glow", 0.0, 0.9)
	Epic.flash(get_parent(), Color(1, 1, 1), 0.35, 0.35)
	Fx.LFx.ring(get_parent(), _core() + Vector2(0, 80), accent(), 300.0, 0.6, 12.0)
	Fx.LFx.burst(get_parent(), _core(), accent().lightened(0.4), 30, 420.0)
	Epic.word(get_parent(), _core() + Vector2(0, -110), str(FORM_NAMES.get(new_form, "")), accent().lightened(0.3), 30, 1.2)
	_shake(6.0, 0.4)
	return await _wait(0.6, tok)


func _enter_phase(n: int) -> void:
	phase = n
	_interrupt()
	tank_open = false
	frozen_left = 0.0
	body.frozen = 0.0
	_poise = 0
	var tok := _tok
	state = "transition"
	_clear_world(false)
	var f: String = forms[mini(n - 1, forms.size() - 1)]
	phase_changed.emit(n, str(FORM_NAMES.get(f, "")))
	if not await _morph(f, tok):
		return
	if not await _phase_attack(f, tok):
		return
	_rest()
	state = "idle"
	_cd = 0.6


## ATAQUE DE FASE de cada forma (justo después de brillar).
func _phase_attack(f: String, tok: int) -> bool:
	Final.title(self, str(PHASE_ATK.get(f, "")), accent(), "", 1.2)
	body.mood = 1
	body.atk = int(PHASE_POSE.get(f, 0))
	body.atk_name = "fase"
	body.wind_atk = int(WIND_POSE.get(f, -1))
	body.windup(0.5)
	match f:
		"heroe":
			_tw(body, "arm_r", PI, 0.3)
			_charge_fx(_hand_r(), 1.0, 170.0)
			_zone("spin", global_position, {"r": 250.0, "warn": 1.15, "active": 0.35, "dmg": 2, "follow": self, "col": accent()})
			if not await _wait(1.5, tok):
				return false
			for w in 4:
				for i in 8:
					var a := TAU * i / 8.0 + w * 0.2
					_proj("beam_sword", _core(), Vector2.RIGHT.rotated(a) * 420.0, {"dmg": 1, "r": 14.0, "col": accent().lightened(0.4), "life": 2.6})
				if not await _wait(0.55, tok):
					return false
		"agente":
			for w in 4:
				if not _player_ok():
					break
				var d := _aim(_hand_r())
				for i in 5:
					_proj("knife", _hand_r(), d.rotated((i - 2) * 0.13) * 660.0, {"dmg": 1, "r": 10.0, "life": 2.0})
				if not await _wait(0.45, tok):
					return false
			for i in 2:
				if not _player_ok():
					break
				_beam("sniper", _hand_l(), (_player_body() - _hand_l()).angle(), {"charge": 0.9, "dur": 0.12, "width": 22.0, "dmg": 3, "aim": player, "unblockable": false})
				if not await _wait(1.2, tok):
					return false
		"campeon":
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				var a0 := PI * 0.5 + side * 1.1
				_tw(body, "arm_r", PI * 0.6, 0.3)
				_beam("spark", _core(), a0, {"charge": 1.0, "dur": 1.5, "sweep": -side * 2.0, "width": 92.0, "dmg": 2})
				if not await _wait(2.7, tok):
					return false
			# y dos carneros de la forja que cruzan la arena
			for i in 2:
				if not _player_ok():
					break
				var lf := i == 0
				var yy := _player_feet().y - 30.0
				var xx := arena_rect.position.x + 20.0 if lf else arena_rect.end.x - 20.0
				_zone("line", Vector2(xx, yy + 30.0), {"shape": "line", "to": Vector2((arena_rect.size.x - 40.0) * (1.0 if lf else -1.0), 0), "width": 90.0, "warn": 0.8, "active": 0.05, "dmg": 0, "col": Color(1, 0.55, 0.2)})
				var ram := _proj("ram", Vector2(xx, yy), Vector2.ZERO, {"dmg": 2, "r": 40.0, "life": 3.0})
				_launch_later(ram, Vector2(640.0 * (1.0 if lf else -1.0), 0), 0.8)
				if not await _wait(1.3, tok):
					return false
		"aguijon":
			for i in 3:
				if not _player_ok():
					break
				if not await _flow_to(_player_feet() + Vector2(0, -30), 0.35, tok):
					return false
				_zone("spin", global_position, {"shape": "ring", "r": 135.0, "warn": 0.45, "active": 0.4, "dmg": 2, "follow": self, "col": Color(1, 0.55, 0.6)})
				if not await _wait(0.75, tok):
					return false
			for i in 6:
				var y := arena_rect.position.y + 120.0 + i * 85.0
				var left := i % 2 == 0
				var x := arena_rect.position.x + 10.0 if left else arena_rect.end.x - 10.0
				_zone("line", Vector2(x, y), {"shape": "line", "to": Vector2((arena_rect.size.x - 20.0) * (1.0 if left else -1.0), 0), "width": 26.0, "warn": 0.7, "active": 0.05, "dmg": 0})
				var p := _proj("needle", Vector2(x, y), Vector2(0, 0), {"dmg": 2, "r": 12.0, "life": 3.0})
				p.set("vel", Vector2(0, 0))
				_launch_later(p, Vector2(900.0 * (1.0 if left else -1.0), 0), 0.7)
				if not await _wait(0.18, tok):
					return false
			if not await _wait(1.0, tok):
				return false
		"vengador":
			_tw(body, "arm_r", PI, 0.3)
			for i in 16:
				var at := _player_feet() if (i % 2 == 0 and _player_ok()) else Vector2(randf_range(arena_rect.position.x + 60, arena_rect.end.x - 60), randf_range(arena_rect.position.y + 120, arena_rect.end.y - 40))
				_zone("bolt", _clamp_arena(at), {"r": 60.0, "warn": 0.8, "active": 0.15, "dmg": 2})
				if not await _wait(0.2, tok):
					return false
			_proj("shield", _hand_l(), _aim(_hand_l()) * 560.0, {"dmg": 1, "r": 18.0, "bounces": 4, "life": 4.0, "ret_after": 3.2, "spin": 10.0})
			if not await _wait(1.0, tok):
				return false
		"bio":
			_tw(body, "arm_l", PI * 0.2, 0.3)
			for i in 10:
				var at2 := _player_feet() if (i % 3 == 0 and _player_ok()) else Vector2(randf_range(arena_rect.position.x + 60, arena_rect.end.x - 60), randf_range(arena_rect.position.y + 120, arena_rect.end.y - 40))
				_zone("bomb", _clamp_arena(at2), {"r": 80.0, "warn": 1.0, "active": 0.2, "dmg": 2})
				if not await _wait(0.22, tok):
					return false
			for i in 3:
				if _player_ok():
					_zone("tentacle", _player_feet(), {"r": 58.0, "warn": 0.6, "active": 0.3, "dmg": 2})
				if not await _wait(0.4, tok):
					return false
	body.mood = 0
	return await _wait(0.5, tok)


func _launch_later(p: Node2D, vel: Vector2, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(p):
		p.set("vel", vel)


# --- CONGELAR (extintores de CO2) y GOTAS ------------------------------------------------------

## Adonde apunta el bote de CO2: donde está ahora (si está viajando como charco, donde va a salir).
func frost_target() -> Vector2:
	return global_position


## La nube de CO2 lo atrapa. Devuelve true si se congeló.
func try_freeze() -> bool:
	if state not in ["idle", "attack"] or _melted or _shield or frozen_left > 0.0 or body.position.y < -50.0:
		return false
	_interrupt()
	var tok := _tok
	state = "frozen"
	tank_open = true
	frozen_left = FREEZE_TIME
	_frozen_dmg = 0
	_tw(body, "frozen", 1.0, 0.2)
	_say("...T-TEMPERATURA CRÍTICA", Fx.ICE, 1.4)
	Epic.word(get_parent(), _core() + Vector2(0, -90), "¡CONGELADO!", Fx.ICE, 34)
	Fx.LFx.burst(get_parent(), _core(), Fx.ICE, 24, 300.0)
	_shake(4.0, 0.25)
	stunned.emit()
	_thaw_later(tok)
	return true


func _thaw_later(tok: int) -> void:
	if not await _wait(FREEZE_TIME, tok):
		return
	# se descongela solo
	tank_open = false
	_tw(body, "frozen", 0.0, 0.4)
	Fx.LFx.shards(get_parent(), _core(), Fx.ICE, 10, 220.0, 5.0)
	if not await _wait(0.4, tok):
		return
	state = "idle"
	_cd = 0.5


## Congelado y golpeado fuerte: se hace añicos, suelta gotas y se vuelve a armar.
func _shatter() -> void:
	_interrupt()
	var tok := _tok
	state = "transition"
	tank_open = false
	frozen_left = 0.0
	Fx.FxAnim.play(get_parent(), "frost", _core(), 260.0, 0.35, false, 10, Vector2i(6, 7))
	Fx.FxAnim.play(get_parent(), "splash", global_position, 200.0, 0.6, false, 9)
	Fx.LFx.shards(get_parent(), _core(), Fx.ICE, 30, 480.0, 8.0)
	Fx.LFx.shards(get_parent(), _core(), Fx.M_LIGHT, 24, 420.0, 6.0)
	Epic.flash(get_parent(), Color(0.85, 0.95, 1.0), 0.35, 0.35)
	Epic.word(get_parent(), _core() + Vector2(0, -80), "¡AÑICOS!", Color(0.85, 0.95, 1.0), 44)
	Epic.cam_punch(get_tree(), 0.06, 0.3)
	GameFeel.hit_stop(get_tree(), 0.12)
	body.frozen = 0.0
	body.melt = 1.0
	_melted = true
	hp = maxi(1, hp - SHATTER_BONUS)
	hp_changed.emit(hp, MAX_HP)
	for i in 5:
		_spawn_drop(Vector2.RIGHT.rotated(TAU * i / 5.0 + randf()) * randf_range(180, 260))
	if not await _wait(1.7, tok):
		return
	_tw(body, "melt", 0.0, 0.5)
	_say("RECONSTRUYENDO...", Color(0.8, 0.85, 0.95), 1.0)
	if not await _wait(0.5, tok):
		return
	_melted = false
	_check_phase()
	if state == "transition" and tok == _tok:
		state = "idle"
		_cd = 0.5


func _spawn_drop(vel: Vector2) -> void:
	var d := Fx.Droplet.new()
	d.boss = self
	d.vel = vel
	get_parent().add_child(d)
	d.global_position = global_position + Vector2(randf_range(-10, 10), -4)
	drops_leaked += 1


## Una gota volvió: se cura (sin pasar el tope de la fase actual).
func absorb_drop() -> void:
	if state in ["dead", "final"]:
		return
	var cap := MAX_HP if phase == 1 else int(MAX_HP * PHASE_AT[phase - 2])
	var before := hp
	hp = mini(cap, hp + DROP_HEAL)
	if hp != before:
		hp_changed.emit(hp, MAX_HP)
		var num := BossFx.DmgNumber.new()
		num.text = "+%d" % (hp - before)
		num.color = Color(0.6, 1.0, 0.7)
		get_parent().add_child(num)
		num.global_position = _core() + Vector2(0, -50)
		GameFeel.flash(body, 0.1, Color(0.7, 1.0, 0.8))


# --- Daño -----------------------------------------------------------------------------

func take_hit(amount: int, from: Vector2) -> void:
	if state in ["intro", "transition", "dead", "paused", "final"] or _melted:
		GameFeel.flash(body, 0.06, Color(0.6, 0.6, 0.7))
		return
	if _shield:
		Epic.word(get_parent(), _core() + Vector2(0, -70), "BLOQUEADO", Color(0.8, 1.0, 1.0), 18, 0.5)
		GameFeel.flash(body, 0.06, Color(0.7, 1.0, 1.0))
		return
	var dmg := amount * (2 if tank_open else 1)
	var toward := from - _core()
	toward = Vector2.DOWN if toward.length() < 0.01 else toward.normalized()
	if phase >= 3 and not final_victory and hp - dmg <= 0:
		hp = 1
		hp_changed.emit(hp, MAX_HP)
		_start_final()
		return
	hp = maxi(0, hp - dmg)
	body.hurt_wobble()
	Fx.FxAnim.play(get_parent(), "splash", _core() + toward * 34.0, 70.0 + 14.0 * dmg, 0.45, false, 9)
	hp_changed.emit(hp, MAX_HP)
	GameFeel.flash(body, 0.1 + 0.02 * dmg, Color(1.0, 1.0, 1.0))
	GameFeel.hit_stop(get_tree(), 0.03 + 0.02 * mini(dmg, 3))
	var num := BossFx.DmgNumber.new()
	num.text = str(dmg) + ("!" if tank_open else "")
	num.big = tank_open
	num.color = Color(0.7, 0.95, 1.0) if tank_open else Color(1, 1, 1)
	get_parent().add_child(num)
	num.global_position = _core() + toward * 40.0 + Vector2(0, -40)
	# salpica metal
	Fx.LFx.burst(get_parent(), _core() + toward * 30.0, Fx.M_LIGHT, 4 + dmg, 200.0, 0.4, 0.4)
	if hp <= 0:
		_die()
		return
	_dmg_acc += dmg
	if _dmg_acc >= DROP_EVERY:
		_dmg_acc -= DROP_EVERY
		_spawn_drop(toward * -1.0 * 200.0 + Vector2(randf_range(-80, 80), randf_range(-40, 40)))
	if state == "frozen":
		_frozen_dmg += dmg
		if _frozen_dmg >= SHATTER_DMG:
			_shatter()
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


func pull_toward(_dest: Vector2) -> void:
	GameFeel.flash(body, 0.06, Color(0.7, 0.7, 0.8))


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
	_say("ERR: SEGMENTO INVÁLIDO", Color(1, 0.6, 0.4))
	_tw(body, "lean", 0.25 * (1.0 if randf() < 0.5 else -1.0), 0.12)
	_tw(body, "melt", 0.3, 0.15)
	staggered.emit()
	if not await _wait(0.9, tok):
		return
	_tw(body, "melt", 0.0, 0.2)
	_rest()
	state = "idle"
	_cd = 0.5
	body.mood = 0


func _clear_world(minions: bool = true) -> void:
	for h in get_tree().get_nodes_in_group("boss_hazard"):
		h.queue_free()
	if minions:
		for m in get_tree().get_nodes_in_group("boss_minion"):
			if m.has_method("die"):
				m.call("die")
			else:
				m.queue_free()
	for d in get_tree().get_nodes_in_group("leak_drop"):
		if minions:
			d.call("pop", false)


func _spawn_extinguishers() -> void:
	for x in [arena_rect.position.x + 64.0, arena_rect.end.x - 64.0]:
		var e := Fx.Extinguisher.new()
		e.boss = self
		get_parent().add_child(e)
		e.global_position = Vector2(x, arena_rect.position.y + 250.0)
		extinguishers.append(e)


# --- Aparición ---------------------------------------------------------------------------

func start_intro(skip: bool) -> void:
	state = "intro"
	if extinguishers.is_empty():
		_spawn_extinguishers.call_deferred()
	if skip:
		form = forms[0]
		body.form = form
		await get_tree().create_timer(0.6).timeout
		intro_finished.emit()
		return
	var home := position
	# 1. un charco de metal se filtra desde el fondo (el servidor) y baja hasta su lugar
	body.melt = 1.0
	position = home + Vector2(0, -170)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	_say("> proceso desconocido: memory_leak.exe", Color(1, 0.4, 0.35), 1.6)
	var trail := Fx.FlowTrail.new()
	get_parent().add_child(trail)
	for i in 30:
		position = home + Vector2(sin(i * 0.4) * 30.0, -170.0 * (1.0 - i / 29.0))
		trail.add(global_position)
		await get_tree().create_timer(0.045).timeout
	position = home
	# 2. se levanta: figura sin rostro
	create_tween().tween_property(body, "melt", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.0).timeout
	# 3. escanea al jugador
	body.mood = 1
	_say("ESCANEANDO...", Color(1, 0.35, 0.3), 1.1)
	if _player_ok():
		_beam("sniper", _core() + Vector2(0, -20), (_player_body() - _core()).angle(), {"charge": 1.3, "dur": 0.01, "width": 4.0, "dmg": 0, "aim": player})
	await get_tree().create_timer(1.3).timeout
	_say("3 PATRONES COPIADOS: %s · %s · %s" % [form_title(0), form_title(1), form_title(2)], Color(0.85, 0.9, 1.0), 2.2)
	await get_tree().create_timer(1.2).timeout
	# 4. primera forma
	_tok += 1
	await _morph(forms[0], _tok)
	_say("COPIA COMPLETA.", accent(), 1.0)
	body.mood = 0
	intro_finished.emit()


func begin_fight() -> void:
	state = "idle"
	_cd = 0.9


func pause_ai() -> void:
	_interrupt()
	if state != "dead":
		state = "paused"
	_clear_cinema()


func _die() -> void:
	_interrupt()
	state = "dead"
	tank_open = false
	remove_from_group("enemies")
	_clear_world()
	defeated.emit()


# =====================================================================================
# FINAL: choque de puños -> la dimensión se rompe -> lluvia de polvo estelar -> AYUDA -> SUDO + ASTRA
# =====================================================================================

const CLASHES := 5
const CLASH_DUR := [1.0, 0.92, 0.85, 0.78, 0.72]

var _actors: Array = []
var _rift: Fx.DimensionRift
var _void: Fx.VoidRealm


func _arena() -> Node:
	var a := get_parent()
	return a if a != null and a.has_method("music_cue") else null


## La arena pregunta qué loop tocar: cada fase usa la capa de la forma que tomó el metal
## (leak_p<fase>_<forma>.ogg, de tools/leak_music.py). "" = el loop normal.
func music_variant(part: String) -> String:
	if part.length() == 2 and part[0] == "p" and part[1].is_valid_int():
		var n := int(part[1])
		if n >= 1 and n <= forms.size():
			return "%s_%s" % [part, forms[n - 1]]
	return ""


func _music(part: String) -> void:
	var a := _arena()
	if a:
		a.call("music_cue", part)


func _boss_hud_visible(on: bool) -> void:
	var a := get_parent()
	if a == null:
		return
	var h: Variant = a.get("_boss_hud")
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


## Daño de la cinemática: nunca mata (deja al menos 1 PV).
func _cine_hurt(amount: int, from: Vector2) -> void:
	for a in _actors:
		var pl := a as Node2D
		if pl == null or not is_instance_valid(pl):
			continue
		var php := int(pl.get("hp"))
		var d := mini(amount, php - 1)
		if d <= 0:
			GameFeel.flash(pl.get("anim"), 0.15, Color(1, 0.5, 0.5))
			continue
		pl.set("_iframes_left", 0.0)
		pl.set("invulnerable", false)
		pl.set("_shield_left", 0.0)
		pl.call("take_hit", d, from, true)
		var pref := pl
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if is_instance_valid(pref):
				pref.set("_lock_anim", false)
				pref.set("_hurt_left", 0.0)
				pref.set("_iframes_left", 0.0)
				pref.set("_hurt_vel", Vector2.ZERO)
				Epic.face(pref, Vector2.UP))


func _screen(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * p


func _start_final() -> void:
	_interrupt()
	var tok := _tok
	state = "final"
	tank_open = false
	frozen_left = 0.0
	body.frozen = 0.0
	_clear_world()
	_boss_hud_visible(false)
	_music("final1")
	var bars := Epic.cinema(get_parent())
	_cinema.append(bars)
	_actors = Epic.grab(get_tree())
	# toma la forma definitiva
	_tw(self, "global_position", Vector2(0.0, arena_rect.position.y + 300.0), 0.6)
	_say("ERROR... ERROR... MEMORIA AL 100%", Color(1, 0.35, 0.3), 1.6)
	if not await _wait(0.7, tok):
		return
	form = "legend"
	body.melt = 0.0
	_tw(body, "melt", 0.85, 0.35)
	if not await _wait(0.4, tok):
		return
	body.form = "legend"
	body.weapon_out = false
	body.scale_k = 1.25
	body.pose = "roar_0"
	_tw(body, "melt", 0.0, 0.5)
	body.glow = 1.0
	_tw(body, "glow", 0.0, 1.0)
	Epic.flash(get_parent(), Color.WHITE, 0.4, 0.4)
	Fx.LFx.ring(get_parent(), global_position, Color(0.85, 0.9, 1.0), 420.0, 0.7, 14.0)
	_shake(10.0, 0.8)
	Final.title(self, "SIN LÍMITE DE MEMORIA", Color(0.85, 0.9, 1.0), "copió el poder más grande que encontró", 1.8)
	if not await _wait(1.4, tok):
		return
	# frente a frente de lado (como en la referencia): el jefe a la izquierda, el grupo a la derecha
	var cy := arena_rect.get_center().y + 60.0
	_clash_home = Vector2(arena_rect.get_center().x - 230.0, cy)
	_tw(self, "global_position", _clash_home, 0.5)
	body.face = 1.0
	var meet := Vector2(arena_rect.get_center().x + 230.0, cy)
	await Epic.run_group(_actors, _col_spots(meet), 520.0)
	if tok != _tok:
		return
	_actor_home = []
	for a in _actors:
		if is_instance_valid(a):
			_actor_home.append((a as Node2D).global_position)
			Epic.face(a, Vector2.LEFT)
	Epic.cam_zoom(get_tree(), 1.25, 0.4)
	Epic.cam_focus(get_tree(), Vector2(arena_rect.get_center().x, cy - 70.0))
	body.pose = ""
	_say("¡CHOQUE!", Color(1, 0.4, 0.3), 1.0)
	_rift = Fx.DimensionRift.new()
	get_parent().add_child(_rift)
	_cinema.append(_rift)
	_void = Fx.VoidRealm.new()
	_void.arena = arena_rect
	get_parent().add_child(_void)
	# 1) CHOQUE DE PUÑOS
	for i in CLASHES:
		if not await _clash(i, tok):
			return
	# la dimensión se rompe
	_rift.shatter()
	Epic.whiteout(get_parent(), Color.WHITE, 0.8, 0.1)
	create_tween().tween_property(_void, "k", 1.0, 0.6)
	_shake(14.0, 0.8)
	Final.title(self, "¡LA DIMENSIÓN SE ROMPIÓ!", Color(0.7, 0.85, 1.0), "", 1.6)
	if not await _wait(1.8, tok):
		return
	# 2) LLUVIA DE POLVO ESTELAR
	_music("final2")
	await _stardust(tok)


## El grupo en columna (uno detrás de otro hacia la derecha) para el choque de lado.
func _col_spots(at: Vector2) -> Array:
	var out: Array = []
	for i in _actors.size():
		out.append(at + Vector2(i * 46.0, (i % 2) * 40.0 - 20.0 * float(i > 0)))
	return out


## Pose del choque: usa boss_leak_legend_clash_N (grokbot) o la de golpe más parecida.
func _clash_pose(n: int) -> String:
	if Fx.Spr.tex("boss_leak_legend_clash_%d" % n) != null:
		return "clash_%d" % n
	return ["punch_0", "punch_1", "punch_1", "roar_0"][n]


## Onda del choque en el punto de contacto (arte "impact"; si no existe, la explosión de choque).
func _impact_fx(at: Vector2, i: int, push: float) -> void:
	if Fx.U.has_fx("impact"):
		Fx.FxAnim.play(get_parent(), "impact", at, 300.0 + i * 30.0, 0.16, false, 12, Vector2i(0, 3))
		get_tree().create_timer(0.16).timeout.connect(func() -> void:
			Fx.FxAnim.play(get_parent(), "impact", at, 340.0 + i * 30.0, push, false, 12, Vector2i(4, 5))
			get_tree().create_timer(push).timeout.connect(func() -> void:
				Fx.FxAnim.play(get_parent(), "impact", at, 360.0 + i * 30.0, 0.25, false, 12, Vector2i(6, 7))))
		return
	var cf := Fx.ClashFx.new()
	get_parent().add_child(cf)
	cf.global_position = at
	Fx.LFx.ring(get_parent(), at, Color(0.85, 0.9, 1.0), 380.0 + i * 60.0, 0.5, 12.0)


## Un choque: el jefe se lanza con el puño y el personaje con su ataque; chocan EN EL MEDIO.
## Acierto = empuje con la onda (aros y anillos), grietas en la realidad y ambos salen despedidos.
## Fallo = el puño del jefe pasa y golpea al grupo.
func _clash(i: int, tok: int) -> bool:
	var home := _clash_home
	var front: Vector2 = _actor_home[0] if not _actor_home.is_empty() else home + Vector2(460, 0)
	var mid := (home + front) * 0.5
	var contact := mid + Vector2(0, -70)          # a la altura de los puños
	# preparación: el jefe se agacha con el puño atrás; el grupo se pone en guardia
	body.face = 1.0
	body.pose = _clash_pose(0)
	_charge_fx(_core() + Vector2(-30, 10), 0.4, 120.0)
	for a in _actors:
		if is_instance_valid(a):
			Epic.face(a, Vector2.LEFT)
	if not await _wait(0.35, tok):
		return false
	var dur: float = CLASH_DUR[i]
	var q := Epic.qte(get_parent(), "timing", "action_primary", "¡CHOCA EL PUÑO! %d/%d" % [i + 1, CLASHES],
		{"dur": dur, "win_from": 0.6, "win_to": 0.9, "col": Color(0.85, 0.9, 1.0), "sub": "Golpea cuando el aro llegue al verde"})
	_cinema.append(q)
	Engine.time_scale = 0.5
	# los dos se lanzan a la vez y llegan al medio justo en la ventana del QTE
	var reach_t := dur * 0.75 * 0.5
	body.pose = _clash_pose(1)
	var ftw := create_tween()
	ftw.tween_property(self, "global_position", mid + Vector2(-70, 0), reach_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tweens.append(ftw)
	var dests: Array = []
	for k in _actor_home.size():
		dests.append(mid + Vector2(44.0 + k * 40.0, (_actor_home[k] as Vector2).y - front.y))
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
		# CONTACTO: congelado, onda con aros y anillos, líneas de velocidad, zoom y grietas
		global_position = mid + Vector2(-70, 0)
		body.pose = _clash_pose(2)
		for a in _actors:
			if is_instance_valid(a):
				Epic.act(a, "attack", Vector2.LEFT)
		var push := 0.45 + i * 0.05
		_impact_fx(contact, i, push)
		Epic.flash(get_parent(), Color.WHITE, 0.5, 0.25)
		if Fx.ScreenFx.play(get_parent(), "speed", push + 0.3, 0.85) == null:
			Epic.speed_lines(get_parent(), push + 0.3, Color(1, 1, 1, 0.55))
		Epic.word(get_parent(), contact + Vector2(0, -110), "¡CHOQUE!", Color(1, 1, 0.8), 38 + i * 4)
		GameFeel.hit_stop(get_tree(), 0.16)
		Epic.cam_zoom(get_tree(), 1.45 + i * 0.04, 0.12)
		Epic.cam_focus(get_tree(), contact)
		if is_instance_valid(_rift):
			_rift.crack(_screen(contact), 3 + i)
		# empuje: los dos forcejean (temblor), el metal vibra
		var t0 := 0.0
		while t0 < push:
			if tok != _tok:
				return false
			_shake(5.0 + i * 1.5, 0.06)
			body.hurt_wobble()
			await get_tree().create_timer(0.06).timeout
			t0 += 0.06
		# salen despedidos hacia atrás
		body.pose = _clash_pose(3)
		Epic.cam_punch(get_tree(), 0.07 + i * 0.01, 0.3)
		_shake(10.0 + i * 2.0, 0.4)
		var back := create_tween()
		back.tween_property(self, "global_position", home, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_tweens.append(back)
		Epic.run_group(_actors, _actor_home, 1300.0, true)
		Epic.cam_zoom(get_tree(), 1.25, 0.35)
		Epic.cam_focus(get_tree(), Vector2(mid.x, mid.y - 70.0))
	else:
		# el puño del jefe pasa de largo y le pega al grupo
		var through := create_tween()
		through.tween_property(self, "global_position", mid + Vector2(40, 0), 0.1)
		_tweens.append(through)
		await get_tree().create_timer(0.1).timeout
		Epic.big_hit(get_parent(), contact + Vector2(80, 30), Color(1, 0.4, 0.3), 6.0)
		Epic.word(get_parent(), contact + Vector2(80, -40), "¡AUCH!", Color(1, 0.45, 0.4), 34)
		_cine_hurt(2, _core())
		_shake(6.0, 0.3)
		Epic.run_group(_actors, _actor_home, 900.0, true)
		var ret := create_tween()
		ret.tween_property(self, "global_position", home, 0.4).set_delay(0.15)
		_tweens.append(ret)
	await get_tree().create_timer(0.45).timeout
	body.pose = ""
	return tok == _tok


func _stardust(tok: int) -> void:
	_tw(self, "global_position", global_position + Vector2(0, -60), 0.5)
	_tw(body, "arm_r", PI, 0.4)
	_tw(body, "arm_l", -PI, 0.4)
	body.pose = "fly_0"
	_say("¡LLUVIA DE POLVO ESTELAR!", Color(0.9, 0.95, 1.0), 1.6)
	Final.title(self, "LLUVIA DE POLVO ESTELAR", Color(0.9, 0.95, 1.0), "", 1.5)
	if not await _wait(0.8, tok):
		return
	var center := Vector2.ZERO
	for a in _actors:
		if is_instance_valid(a):
			center += (a as Node2D).global_position
	center = center / maxf(1.0, _actors.size())
	var rain := Fx.StarRain.new()
	get_parent().add_child(rain)
	rain.global_position = Vector2.ZERO
	rain.from = _core() + Vector2(0, -60)
	rain.target = center + Vector2(0, -30)
	_cinema.append(rain)
	Epic.cam_focus(get_tree(), center + Vector2(0, -80))
	# 2a) MANTENER EL BLOQUEO (si sueltas, la guardia se rompe y vuelve a empezar)
	var held := false
	while not held:
		if tok != _tok:
			return
		var q := Epic.qte(get_parent(), "hold", "parry", "¡MANTÉN EL BLOQUEO!", {"limit": 3.2, "col": Color(0.85, 0.9, 1.0), "sub": "Mantén pulsado: no sueltes"})
		_cinema.append(q)
		var guard := func() -> void:
			while is_instance_valid(q) and int(q.result) == 0:
				rain.blocked = bool(q.get("holding"))
				if rain.blocked:
					for a in _actors:
						if is_instance_valid(a):
							Epic.act(a, "parry", rain.from - (a as Node2D).global_position)
				await get_tree().create_timer(0.3).timeout
		guard.call()
		held = await q.done
		if tok != _tok:
			return
		if not held:
			rain.blocked = false
			Epic.word(get_parent(), center + Vector2(0, -90), "¡GUARDIA ROTA!", Color(1, 0.45, 0.4), 32)
			_cine_hurt(2, rain.from)
			if not await _wait(0.8, tok):
				return
	rain.blocked = true
	rain.rate = 70.0
	_shake(3.0, 1.0)
	Epic.word(get_parent(), center + Vector2(0, -100), "LA GUARDIA NO AGUANTA...", Color(1, 0.8, 0.5), 24, 1.2)
	if not await _wait(0.6, tok):
		return
	# 2b) PIDE AYUDA ({help})
	var asked := false
	while not asked:
		if tok != _tok:
			return
		var q2 := Epic.qte(get_parent(), "press", "help", "¡PIDE AYUDA!", {"limit": 4.0, "col": Color(0.45, 1.0, 0.65), "sub": "Nueva mecánica: AYUDAS"})
		_cinema.append(q2)
		asked = await q2.done
		if tok != _tok:
			return
		if not asked:
			_cine_hurt(1, rain.from)
	if GameState and GameState.has_method("story_set"):
		GameState.story_set("help_sudo", true)
	await _sudo_rescue(tok, rain, center)


## Llega SUDO: rayo verde, escudo, su diálogo y el ASTRA que lo termina.
func _sudo_rescue(tok: int, rain: Node2D, center: Vector2) -> void:
	var spot := _clamp_arena(center + Vector2(110, 10))
	var bolt := SudoFx.Bolt.new()
	bolt.harmless = true
	bolt.warn = 0.3
	bolt.r = 46.0
	get_parent().add_child(bolt)
	bolt.global_position = spot
	await get_tree().create_timer(0.32).timeout
	if tok != _tok:
		return
	_ally = Fx.SudoAlly.new()
	get_parent().add_child(_ally)
	_ally.global_position = spot
	_ally.set("pose", "arrive")
	Epic.flash(get_parent(), Color(0.6, 1.0, 0.75), 0.35, 0.3)
	_sudo_anim("fxbolt", spot, 1.7, [4, 5, 6, 7], 12.0, true)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(_ally):
			_ally.set("pose", "halt"))
	var shield := Fx.SudoShield.new()
	get_parent().add_child(shield)
	shield.global_position = center
	_cinema.append(shield)
	create_tween().tween_property(shield, "k", 1.0, 0.3)
	rain.set("target", center + Vector2(0, -150))
	_music("epic")
	await get_tree().create_timer(0.5).timeout
	if tok != _tok:
		return
	_ally.set("pose", "talk")
	var d: Node = Dialogue.say(get_parent(), [
		["SUDO", "¿Alguien pidió ayuda? Tranquilo, este escudo lo pongo yo.", "smile"],
		["SUDO", "Pedir ayuda no es perder. Es saber cuándo no puedes solo.", "serious"],
		["MEMORY LEAK", "...USUARIO SIN PERMISOS. PROCESO NO AUTORIZADO.", "angry"],
		["SUDO", "¿Sin permisos? Escribiste mal el comando. Se escribe: sudo.", "proud"],
		["SUDO", "Terra, Luna, Sol... ¡ASTRA!", "serious"],
	])
	await d.finished
	if tok != _tok:
		return
	rain.set("on", false)
	# ASTRA: los tres astros se alinean sobre Sudo, se funden en una estrella y la espiral la carga
	_ally.set("pose", "charge")
	var astros: Array = []
	for k in ["terra", "luna", "sol"]:
		var a := Fx.Astro.new()
		a.kind = k
		get_parent().add_child(a)
		a.global_position = spot + Vector2(0, -40)
		astros.append(a)
		_cinema.append(a)
	var offs := [Vector2(-70, -230), Vector2(0, -260), Vector2(70, -230)]
	for i in 3:
		create_tween().tween_property(astros[i], "global_position", spot + offs[i], 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Final.title(self, "ASTRA", Color(0.8, 0.75, 1.0), "sudo: permiso concedido", 1.6)
	await get_tree().create_timer(1.0).timeout
	var spiral := Fx.Galaxy.new()
	get_parent().add_child(spiral)
	spiral.global_position = spot + Vector2(0, -250)
	_cinema.append(spiral)
	create_tween().tween_property(spiral, "grow", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	for a in astros:
		create_tween().tween_property(a, "global_position", spot + Vector2(0, -250), 0.5)
	_ally.set("pose", "invoke")
	await get_tree().create_timer(0.55).timeout
	var ball := Fx.AstraOrb.new()
	ball.r = 18.0
	get_parent().add_child(ball)
	ball.global_position = spot + Vector2(0, -250)
	_cinema.append(ball)
	for a in astros:
		if is_instance_valid(a):
			a.queue_free()
	Epic.flash(get_parent(), Color(0.85, 0.8, 1.0), 0.45, 0.35)
	create_tween().tween_property(ball, "r", 64.0, 1.1)
	create_tween().tween_property(spiral, "collapse", 1.0, 1.1).set_delay(0.4)
	await get_tree().create_timer(1.3).timeout
	if is_instance_valid(spiral):
		spiral.queue_free()
	_ally.set("pose", "throw")
	var hit := create_tween()
	hit.tween_property(ball, "global_position", _core(), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await hit.finished
	if tok != _tok:
		return
	# impacto y remate: el metal se separa en gotas que se evaporan en luz
	final_victory = true
	var a2 := _arena()
	if a2:
		a2.call("music_final", "win")
	Epic.whiteout(get_parent(), Color.WHITE, 1.1, 0.2)
	_shake(14.0, 0.9)
	ball.queue_free()
	if is_instance_valid(shield):
		shield.queue_free()
	await _finisher()
	_ally.set("pose", "thumb")
	_clear_cinema()
	Epic.cam_reset(get_tree(), 0.5)
	if is_instance_valid(_rift):
		_rift.queue_free()
	if is_instance_valid(_void):
		create_tween().tween_property(_void, "k", 0.0, 1.2)
	Epic.release(_actors)
	hp = 0
	hp_changed.emit(hp, MAX_HP)
	_die()


## Efecto animado de Sudo (boss_sudo_<prefix>_N).
func _sudo_anim(prefix: String, at: Vector2, k: float, frames: Array, fps: float = 14.0, ground: bool = false) -> Node2D:
	var an := SudoFx.Anim.new()
	an.prefix = prefix
	an.frames = frames
	an.fps = fps
	an.k = k
	an.ground = ground
	get_parent().add_child(an)
	an.global_position = at
	_cinema.append(an)
	return an


func _finisher() -> void:
	state = "dead"
	body.mood = 2
	body.pose = ""
	_say("MEMORIA... LIBERADA...", Color(0.85, 0.9, 1.0), 1.6)
	Fx.LFx.shards(get_parent(), _core(), Fx.M_SHINE, 30, 360.0, 6.0)
	for i in 8:
		var dp := Fx.Droplet.new()
		dp.boss = null
		dp.vel = Vector2.RIGHT.rotated(TAU * i / 8.0) * 220.0
		get_parent().add_child(dp)
		dp.global_position = global_position
	var dust := SudoFx.StarDust.new()
	dust.area = Rect2(-40, -180, 80, 180)
	add_child(dust)
	var fade := create_tween()
	fade.tween_property(body, "modulate", Color(2.0, 2.0, 2.2, 1.0), 0.5)
	fade.tween_property(body, "modulate", Color(1.6, 1.6, 2.0, 0.0), 1.4)
	Final.title(self, "MEMORIA LIBERADA", Color(0.75, 0.9, 1.0), "proceso terminado por sudo", 2.2)
	await get_tree().create_timer(2.4).timeout


# =====================================================================================

## Globo de texto sobre la cabeza.
class Bubble extends Node2D:
	var text := ""
	var col := Color.WHITE
	var life := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -200)

	func show_text(s: String, c: Color, time: float) -> void:
		text = s
		col = c
		life = time
		t = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if t > life + 0.3 or text == "":
			return
		var a := 1.0 if t < life else clampf(1.0 - (t - life) / 0.3, 0.0, 1.0)
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.04, 0.05, 0.07, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(col, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))
