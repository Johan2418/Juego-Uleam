extends CharacterBody2D
## Boss de la Historia nº 3: ROOTKIT (Invernadero, Agropecuaria).
## Una planta del invernadero que la corrupción del servidor convirtió en un rootkit vivo: lo que se ve
## (el brote) es solo la superficie; el núcleo de verdad vive bajo la tierra y manda desde ahí.
## Pone a prueba la BÚSQUEDA (regar para encontrar lo escondido).
## Diseño: docs/superpowers/specs/2026-12-04-boss-rootkit-design.md
##
## Fases: 1 USER (brote, núcleo escondido) · 2 ADMIN (florece e infecta los cultivos) ·
##        3 ROOT (la planta entera toma el invernadero).
## Fase 1 (Task 3): el NÚCLEO viaja bajo tierra entre los 6 canteros pintados del fondo; el brote sale en el
## cantero del núcleo, ataca (latigazo, semillas, emboscada) y se hunde. Bajo tierra solo se ve la pista:
## grietas que tiemblan sobre el camino y el cantero que "respira". El brote recibe el 25 % del daño; el
## núcleo expuesto (al final del latigazo y la emboscada, o regando su cantero), el 100 %.
## Riego (Task 4): la manguera del tanque (abajo a la derecha) reemplaza el especial (K) por un chorro;
## la tierra mojada muestra raíces brillando hacia el núcleo; regar su cantero lo expone aturdido 3 s.
## Sin class_name: cargar con preload.

const GameFeel := preload("res://scripts/combat/game_feel.gd")
const CoopBoss := preload("res://scripts/combat/coop_boss.gd")
const BossFx := preload("res://scripts/combat/boss_fx.gd")
const Fx := preload("res://scripts/combat/boss_rootkit_fx.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const Barrage := preload("res://scripts/combat/boss_barrage.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")

signal hp_changed(hp: int, max_hp: int)
signal phase_changed(phase: int, title: String)
signal stunned
signal staggered
signal intro_finished
signal defeated

const MAX_HP := 130
const PHASE_AT := [0.66, 0.33]
## Daño que recibe el brote (el núcleo expuesto recibe el 100 %).
const SPROUT_MULT := 0.25
const PHASE_NAMES := ["USER", "ADMIN", "ROOT"]
const ACCENT := Color("7be35a")
const PAUSE := [1.3, 1.1, 0.9]
const POISE := [10, 13, 16]
const CENTER := Vector2(0, -80)

## Ataques de cada fase (las fases 2 y 3 suman los suyos en las tareas 5 y 6).
const POOL := {
	1: ["whip", "seeds", "ambush"],
	2: ["whip", "seeds", "ambush", "root_sweep"],
	3: ["whip", "seeds", "root_sweep", "root_line", "glass_rain", "drain"],
}
const NAMES := {"whip": "LATIGAZO", "seeds": "SEMILLAS", "ambush": "¡DE ABAJO!", "root_sweep": "BARRIDO",
		"root_line": "RAÍCES", "glass_rain": "LLUVIA DE VIDRIO", "drain": "DRENAJE"}
## Pose del sprite al soltar cada ataque (boss_rootkit_<pose>) y al prepararlo.
## (atk8: lash_0 = semillas cargando con la flor cerrada, spore_0 = sale de golpe; ver slice_rootkit_sheets.py)
const ATK_POSE := {"whip": "whip_0", "seeds": "seed_0", "ambush": "spore_0", "root_sweep": "root_0", "root_line": "root_slam_0", "glass_rain": "root_roar_0", "drain": "root_drain_0"}
const WIND_POSE := {"whip": "wind_0", "seeds": "lash_0", "ambush": "sprout_sink_0", "root_sweep": "wind_0", "root_line": "root_roar_0", "glass_rain": "root_roar_0", "drain": "root_drain_0"}
const WHIP_DMG := 2
const SWEEP_DMG := 2
## Canteros tomados a la vez como máximo en cada fase (1, 2, 3) y cada cuánto intenta uno nuevo.
const MAX_INFECTED := [0, 2, 4]
const INFECT_EVERY := [3.5, 3.5, 2.8]
## Fase 3: con SHIELD_AT o más canteros infectados el núcleo tiene escudo (los golpes rebotan).
const SHIELD_AT := 3
## DRENAJE: se cura DRAIN_HEAL de vida por cantero infectado por segundo durante DRAIN_TIME s.
const DRAIN_TIME := 3.0
const DRAIN_HEAL := 2
const GLASS_DMG := 1
## Final: el corte del suelo vive lejos de la arena (como el interior de la ballena de PHISHING).
const SOIL_AT := Vector2(0, 2600)
const FINAL_LINE := "Integridad del sistema restaurada."
## El final ya mostró FINAL_LINE (la victoria de la historia no la repite).
var final_line_shown := false
const LINE_DMG := 2
const SEED_DMG := 1
const AMBUSH_DMG := 2
## Segundos entre mudanzas del núcleo (mientras el brote está afuera).
const MOVE_EVERY := [4.0, 7.0]
## Al final del latigazo y la emboscada el núcleo queda afuera este tiempo (Review Focus 1).
const EXPOSE_AFTER := 1.5
const HINT := "Lo que ves no es todo: riega la tierra para ver qué hay debajo."
## Regar el cantero del núcleo lo deja afuera y aturdido este tiempo.
const WATER_EXPOSE := 3.0
## Largo máximo del rastro de raíces brillantes hacia el núcleo.
const GLOW_REACH := 240.0
## Alcance del latigazo: hacia donde mira, hasta WHIP_REACH px y WHIP_BAND px arriba/abajo.
const WHIP_REACH := 230.0
const WHIP_BAND := 60.0

var hp: int = MAX_HP
var phase: int = 1
## intro | idle | attack | burrowed | exposed | transition | dazed | stunned | paused | final | dead
var state: String = "intro"
var arena_rect: Rect2 = Rect2(-520, -330, 1040, 660)
var player: CharacterBody2D
var body: Fx.Body
## Núcleo bajo tierra, canteros, tanque de agua y manguera (llegan en las tareas 3–5).
var core: Fx.Core = null
var beds: Array = []
## Cantero bajo el que está el núcleo (y donde sale el brote).
var core_bed: int = 0
var tank: Fx.Tank = null
var hose: Fx.Hose = null
var final_victory: bool = false
var tank_open: bool = false   ## (el HUD común y la arena lo leen; este jefe no lo usa)
var enraged: bool = false     ## (el HUD común lo lee; este jefe no tiene furia)

var _tok := 0
var _cd := 1.0
var _last := ""
var _poise := 0
var _t := 0.0
var _tweens: Array[Tween] = []
var _bubble: Fx.Bubble
var _victim: Node2D = null
var _hurt_shape: CollisionShape2D
var _body_shape: CollisionShape2D
var _move_t := 5.0
var _hinted := false          ## ya salió la línea del sistema de la primera vez bajo tierra
var _water_dazed := false     ## la exposición actual la causó el agua (estado "dazed")
var _glow_cd := 0.0
var _infect_t := 99.0
var _atk_count := 0           ## fase 3: el núcleo sale después de cada segundo ataque
var _bounce_cd := 0.0
var caos := false
var soil: Fx.SoilSection = null   ## final: el corte del suelo (persecución)
var tug: Fx.TugOfWar = null        ## final: el tira y afloja
var chase_restarts := 0
var _cams: Array = []
var _actors: Array = []
var _finale_nodes: Array = []             ## fase 3: el fondo destrozado (canteros, tanque y manguera lo siguen)         ## fase 2+: s hasta el próximo intento de infectar un cantero


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	z_index = 1
	collision_layer = 3
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_body_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(60, 16)
	_body_shape.shape = r
	_body_shape.position = Vector2(0, -8)
	add_child(_body_shape)
	var hurt := Area2D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 2
	hurt.collision_mask = 0
	hurt.monitoring = false
	_hurt_shape = CollisionShape2D.new()
	var hr := RectangleShape2D.new()
	hr.size = Vector2(120, 150)
	_hurt_shape.shape = hr
	_hurt_shape.position = Vector2(0, -80)
	hurt.add_child(_hurt_shape)
	add_child(hurt)
	GameFeel.add_shadow(self, Vector2(0, -2), Vector2(50, 10))
	body = Fx.Body.new()
	add_child(body)
	_bubble = Fx.Bubble.new()
	add_child(_bubble)
	_spawn_props.call_deferred()


## Canteros (sobre los pintados del fondo) y núcleo; el brote empieza en su cantero.
func _spawn_props() -> void:
	var parent := get_parent()
	if parent == null:
		return
	if beds.is_empty():
		for i in Fx.BED_PX.size():
			var b := Fx.Bed.new()
			b.boss = self
			b.setup(i, arena_rect)
			parent.add_child(b)
			beds.append(b)
	if not is_instance_valid(tank):
		tank = Fx.Tank.new()
		tank.setup(arena_rect)
		parent.add_child(tank)
	if not is_instance_valid(hose):
		hose = Fx.Hose.new()
		hose.tank = tank
		hose.boss = self
		parent.add_child(hose)
	if not is_instance_valid(core):
		core = Fx.Core.new()
		core.beds = beds
		parent.add_child(core)
		core.arrived.connect(_on_core_arrived)
		core.exposed_changed.connect(_on_core_exposed)
	core_bed = 1
	core.bed = core_bed
	global_position = beds[core_bed].spot(0.5)
	core.pos = global_position

func set_player(p: CharacterBody2D) -> void:
	player = p


func lock_point() -> Vector2:
	return global_position + CENTER * body.draw_scale()


func accent() -> Color:
	return ACCENT


func phase_title(i: int) -> String:
	return str(PHASE_NAMES[clampi(i, 0, PHASE_NAMES.size() - 1)])


## Sin variantes de música todavía: "" = el loop normal (rootkit_p<fase>.ogg si existe).
func music_variant(_part: String) -> String:
	return ""


# --- Bucle ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	_glow_cd = maxf(0.0, _glow_cd - delta)
	if _player_ok():
		z_index = 3 if _player_feet().y < global_position.y else 1
		var dx := _player_feet().x - global_position.x
		if absf(dx) > 12.0 and state != "attack":
			body.face = signf(dx)
	velocity = Vector2.ZERO
	if state in ["idle", "attack", "exposed"]:
		_move_t -= delta
	if state == "burrowed" and is_instance_valid(core) and core.moving:
		global_position = core.pos
	_spores_tick()
	_bounce_cd = maxf(0.0, _bounce_cd - delta)
	body.shield = shielded()
	if is_instance_valid(core):
		core.shield = shielded()
		core.bounce_t = maxf(0.0, core.bounce_t - delta)
	if phase >= 2 and state in ["idle", "attack", "burrowed", "exposed", "dazed"]:
		_infect_t -= delta
		if _infect_t <= 0.0:
			_infect_t = INFECT_EVERY[phase - 1]
			_auto_infect()
	match state:
		"idle":
			if body.pose != "":
				return
			if _move_t <= 0.0:
				move_core()
				return
			_cd -= delta
			if _cd <= 0.0:
				_choose_attack()


func _choose_attack() -> void:
	CoopBoss.retarget(self)
	var pool: Array = POOL.get(phase, POOL[1]).filter(func(a: String) -> bool:
		return a != _last and (a != "drain" or infected_count() > 0))
	var pick := str(pool[randi() % pool.size()])
	_last = pick
	start_attack(pick)


## Empieza un ataque concreto: pose, nombre en pantalla y la corrutina _atk_<pick>.
## (También lo usan las pruebas.)
func start_attack(pick: String) -> void:
	_tok += 1
	state = "attack"
	velocity = Vector2.ZERO
	body.mood = 1
	body.atk_pose = str(ATK_POSE.get(pick, "whip_0"))
	body.wind_pose = str(WIND_POSE.get(pick, "wind_0"))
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
	# fase 3: el núcleo sale más seguido (después de cada segundo ataque)
	if phase >= 3:
		_atk_count += 1
		if _atk_count % 2 == 0:
			_expose_after(tok)


# --- Núcleo bajo tierra -------------------------------------------------------------

## El brote se hunde y el núcleo se muda a otro cantero (después vuelve a salir allí).
func move_core(to_bed: int = -1) -> void:
	if not is_instance_valid(core):
		return
	_tok += 1
	var tok := _tok
	if to_bed < 0:
		var opts: Array = range(beds.size()).filter(func(i: int) -> bool: return i != core_bed)
		to_bed = int(opts[randi() % opts.size()])
	await _sink(tok)
	if tok != _tok:
		return
	core_bed = to_bed
	core.burrow_to(to_bed)
	if not _hinted:
		_hinted = true
		_system_hint()


## Se hunde en el suelo (pose sprout_sink_0) y queda bajo tierra.
func _sink(tok: int) -> void:
	state = "burrowed"
	body.mood = 0
	_pose_sink()
	await get_tree().create_timer(0.35).timeout
	if tok != _tok:
		return
	_set_buried(true)


## Pose de hundirse. En la forma ROOT (fase 3) nunca se ve el brote: ROOT se aplasta dentro del
## cantero (root_burst_0 al revés) levantando tierra.
func _pose_sink() -> void:
	if not body.root_form:
		body.pose = "sprout_sink_0"
		return
	body.pose = "root_burst_0"
	body.squeeze = 1.0
	_tw(body, "squeeze", 0.15, 0.35)
	GameFeel.dust(get_parent(), global_position, 8, Vector2(0, -50), 6.0, Vector2(80, 12))


## Pose de salir. En la forma ROOT revienta el piso (root_burst_0 con grava) y se estira.
func _pose_rise(stage: int) -> void:
	if not body.root_form:
		body.pose = "sprout_peek_0" if stage == 0 else "sprout_rise_0"
		return
	body.pose = "root_burst_0"
	if stage == 0:
		body.squeeze = 0.3
		_tw(body, "squeeze", 0.8, 0.35)
		var gb := Fx.GravelBurst.new()
		get_parent().add_child(gb)
		gb.global_position = global_position
		_shake(4.0, 0.3)
	else:
		_tw(body, "squeeze", 1.0, 0.3)


func _set_buried(on: bool) -> void:
	body.visible = not on
	_body_shape.set_deferred("disabled", on)
	if on:
		body.pose = ""
		body.squeeze = 1.0


## El núcleo llegó a su cantero: el brote asoma, sale a medias y queda entero.
func _on_core_arrived() -> void:
	if state != "burrowed":
		return
	_tok += 1
	var tok := _tok
	global_position = core.pos
	_surface(tok)


func _surface(tok: int) -> void:
	_set_buried(false)
	state = "idle"
	_cd = maxf(_cd, 1.2)
	_pose_rise(0)
	if not await _wait(0.35, tok):
		return
	_pose_rise(1)
	if not await _wait(0.3, tok):
		return
	body.pose = ""
	body.squeeze = 1.0
	_move_t = randf_range(MOVE_EVERY[0], MOVE_EVERY[1])
	_cd = maxf(_cd, PAUSE[phase - 1])


## El núcleo sale a la superficie (vulnerable): el brote se esconde mientras tanto.
func _on_core_exposed(on: bool) -> void:
	if state in ["dead", "final", "paused", "transition"]:
		return
	if on:
		_tok += 1
		state = "dazed" if _water_dazed else "exposed"
		body.mood = 0
		global_position = core.pos
		_set_buried(true)
		_body_shape.set_deferred("disabled", false)
		_say("¡NÚCLEO EXPUESTO!", Color(0.6, 1.0, 1.0), 1.0)
	elif state in ["exposed", "dazed"]:
		_water_dazed = false
		core.dazed = false
		# vuelve a esconderse: si quedó fuera de un cantero (emboscada), se va al más cercano
		var near := _nearest_bed(core.pos)
		if (beds[near].rect as Rect2).grow(10.0).has_point(core.pos):
			_tok += 1
			_surface(_tok)
		else:
			state = "burrowed"
			_set_buried(true)
			core_bed = near
			core.burrow_to(near)


func _nearest_bed(p: Vector2) -> int:
	var best := 0
	var bd := INF
	for i in beds.size():
		var d: float = (beds[i].rect as Rect2).get_center().distance_to(p)
		if d < bd:
			bd = d
			best = i
	return best


# --- Riego -------------------------------------------------------------------------

## El chorro de la manguera llega a `tip` (la manguera lo llama cada 0,12 s mientras riega).
## Un mismo chorro puede limpiar un cantero infectado Y exponer el núcleo que está debajo (Review Focus 3).
func water_hit(tip: Vector2, _from: Vector2 = Vector2.ZERO, _aim: Vector2 = Vector2.ZERO) -> void:
	if state in ["intro", "transition", "dead", "paused", "final"] or not is_instance_valid(core):
		return
	var hit_bed := -1
	for i in beds.size():
		if (beds[i].rect as Rect2).grow(16.0).has_point(tip):
			hit_bed = i
			break
	if hit_bed >= 0 and bool(beds[hit_bed].infected):
		beds[hit_bed].clean()
		_splash(tip)
	var ambushing := state == "attack" and not body.visible
	if hit_bed == core_bed and not core.moving and not core.exposed and not ambushing and state in ["idle", "attack", "burrowed"]:
		_water_expose()
		_splash(tip)
		return
	# tierra: se moja y las raíces brillan hacia donde está el núcleo
	if _glow_cd <= 0.0 and not core.exposed:
		_glow_cd = 0.3
		var g := Fx.RootGlow.new()
		var to := core.pos - tip
		g.toward = to.normalized() if to.length() > 1.0 else Vector2.ZERO
		g.reach = minf(to.length(), GLOW_REACH)
		get_parent().add_child(g)
		g.global_position = tip


## Regaron su cantero: el núcleo sale a la superficie aturdido (el brote se esconde).
func _water_expose() -> void:
	_tok += 1
	for tw in _tweens:
		if tw and tw.is_valid():
			tw.kill()
	_tweens.clear()
	if body.visible:
		core.pos = global_position
	core.face = body.face
	core.dazed = true
	_water_dazed = true
	core.expose(WATER_EXPOSE)


func _splash(at: Vector2) -> void:
	var sp := Fx.Splash.new()
	get_parent().add_child(sp)
	sp.global_position = at
	GameFeel.dust(get_parent(), at, 6, Vector2(0, -40), 4.0, Vector2(24, 8))


## Línea del sistema de la primera vez bajo tierra (se salta con ataque o se cierra sola).
func _system_hint() -> void:
	var a := get_parent()
	if a == null:
		return
	var d := Dialogue.say(a, [["SISTEMA", HINT, "neutral"]])
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(d) and d.has_method("_next"):
			d.call("_next"))


# --- Utilidades -----------------------------------------------------------------

func _victims() -> Array:
	return CoopBoss.targets(get_tree()) if is_inside_tree() else []


func _who() -> Node2D:
	return _victim if _victim != null else player


func _player_ok() -> bool:
	var w := _who()
	return w != null and is_instance_valid(w)


func _player_feet() -> Vector2:
	return _who().global_position + Vector2(0, 12)


func _core() -> Vector2:
	return global_position + CENTER * body.draw_scale()


func _tw(node: Object, prop: String, val: Variant, time: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(node, prop, val, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tweens.append(tw)
	return tw


func _wait(time: float, tok: int) -> bool:
	await get_tree().create_timer(time).timeout
	return tok == _tok and is_inside_tree()


func _say(text: String, col: Color = ACCENT, time: float = 1.1) -> void:
	if _bubble:
		# con el núcleo afuera el cuerpo está escondido: el globo va sobre el núcleo
		var core_out := is_instance_valid(core) and core.exposed
		_bubble.position.y = (-150.0 if core_out else -body.height() - 30.0)
		_bubble.show_text(text, col, time)


# --- Fase 2: canteros infectados ----------------------------------------------------

## Fase 3: el núcleo está protegido mientras haya SHIELD_AT o más canteros infectados.
func shielded() -> bool:
	return phase >= 3 and infected_count() >= SHIELD_AT


## El golpe rebota en la jaula de raíces del núcleo (no hace daño).
func _bounce(from: Vector2) -> void:
	if is_instance_valid(core):
		core.bounce()
	GameFeel.parry_burst(get_parent(), core.pos + Vector2(0, -52) if is_instance_valid(core) else from, 26.0)
	if _bounce_cd <= 0.0:
		_bounce_cd = 1.6
		_say("¡ESCUDO! LIMPIA LOS CANTEROS", Color(0.6, 1.0, 1.0), 1.2)


## Fase 3: el fondo, los canteros, el tanque y la manguera pasan al invernadero destrozado.
func _set_caos(on: bool) -> void:
	caos = on
	for b in beds:
		if is_instance_valid(b):
			b.set_caos(on)
	if is_instance_valid(tank):
		tank.set_caos(on)
	if is_instance_valid(hose):
		hose.set_caos(on)


func infected_count() -> int:
	var n := 0
	for b in beds:
		if is_instance_valid(b) and bool(b.infected):
			n += 1
	return n


## La red del núcleo toma el cantero `i`: las raíces entran desde el lado donde está el núcleo.
func infect(i: int) -> void:
	if i < 0 or i >= beds.size() or bool(beds[i].infected):
		return
	var b: Fx.Bed = beds[i]
	b.boss = self
	b.infect(core.pos.x if is_instance_valid(core) else global_position.x)


## Infecta un cantero libre (no el del núcleo) si hay menos de MAX_INFECTED.
func _auto_infect() -> void:
	if infected_count() >= int(MAX_INFECTED[phase - 1]):
		return
	var free: Array = []
	for i in beds.size():
		if not bool(beds[i].infected) and i != core_bed:
			free.append(i)
	if free.is_empty():
		return
	infect(int(free[randi() % free.size()]))


## Esporas: cada jugador va al 80 % dentro de la zona de una lechuga infectada (multiplicador propio).
func _spores_tick() -> void:
	var live := state not in ["dead", "paused", "final"]
	for v in get_tree().get_nodes_in_group("player"):
		var slow := false
		if live:
			var f: Vector2 = (v as Node2D).global_position
			for b in beds:
				if is_instance_valid(b) and b.in_spores(f):
					slow = true
					break
		elif state == "final" and is_instance_valid(soil):
			slow = soil.in_sap((v as Node2D).global_position + Vector2(0, 12))
		if "spore_mult" in v:
			v.spore_mult = Fx.Bed.SPORE_MULT if slow else 1.0


## Quita el frenado de esporas a todos los jugadores (muerte, pausa, salir de la arena).
func _clear_spores() -> void:
	if not is_inside_tree():
		return
	for v in get_tree().get_nodes_in_group("player"):
		if "spore_mult" in v:
			v.spore_mult = 1.0


func _exit_tree() -> void:
	# Esc o reintento en pleno final: tiempo, cámaras y control vuelven a la normalidad
	Engine.time_scale = 1.0
	_restore_cams()
	Epic.release(_actors)
	_clear_spores()


func _interrupt() -> void:
	_tok += 1
	for tw in _tweens:
		if tw and tw.is_valid():
			tw.kill()
	_tweens.clear()
	velocity = Vector2.ZERO
	body.pose = ""
	visible = true
	if is_instance_valid(core):
		core.stop()
		core.hide_now()
	if _body_shape:
		_set_buried(false)


func hurt_player(amount: int, from: Vector2, unblockable := false) -> void:
	if not _player_ok() or state in ["dead", "paused"]:
		return
	_who().call("take_hit", amount, from, unblockable)


## Ajusta la caja de golpe al tamaño de la forma actual (brote o ROOT).
func _fit_hurtbox() -> void:
	var k := Fx.ROOT_SCALE * 1.57 if body.root_form else 1.0
	(_hurt_shape.shape as RectangleShape2D).size = Vector2(120, 150) * k
	_hurt_shape.position = Vector2(0, -80) * k


# --- Ataques ------------------------------------------------------------------------

## LATIGAZO: se encoge, mira al jugador y barre hacia ese lado con la enredadera.
func _atk_whip(tok: int) -> void:
	if _player_ok():
		var dx := _player_feet().x - global_position.x
		if absf(dx) > 4.0:
			body.face = signf(dx)
	body.windup(0.55)
	if not await _wait(0.55, tok):
		return
	body.act(0.4)
	var reach := WHIP_REACH * body.draw_scale()
	for v in _victims():
		_victim = v
		var to := _player_feet() - global_position
		if signf(to.x) == body.face and absf(to.x) < reach and absf(to.y) < WHIP_BAND and CoopBoss.once(self, "whip%d" % tok, v):
			hurt_player(WHIP_DMG, global_position + Vector2(0, -40), false)
	_victim = null
	if not await _wait(0.5, tok):
		return
	_end_attack(tok)
	_expose_after(tok)


## Al terminar el ataque el núcleo queda afuera un rato (también se puede ganar sin regar).
func _expose_after(tok: int) -> void:
	if tok != _tok or not is_instance_valid(core) or state != "idle":
		return
	core.pos = global_position
	core.face = body.face
	core.expose(EXPOSE_AFTER)


## SEMILLAS: cierra la flor, la abre y dispara un abanico de semillas hacia el jugador.
func _atk_seeds(tok: int) -> void:
	body.windup(0.6)
	if not await _wait(0.6, tok):
		return
	body.act(0.5)
	var mouth := global_position + Vector2(body.face * 40.0, -120.0) * body.draw_scale()
	var aim := ((_player_feet() + Vector2(0, -30)) - mouth).angle() if _player_ok() else (PI if body.face < 0.0 else 0.0)
	var n := 3 + phase
	for i in n:
		var sd := Fx.Proj.new()
		sd.boss = self
		sd.player = player
		sd.tex_name = "p_seed"
		sd.size = 32.0
		sd.r = 12.0
		sd.dmg = SEED_DMG
		sd.life = 3.0
		sd.vel = Vector2.from_angle(aim + (i - (n - 1) * 0.5) * 0.22) * (250.0 + 20.0 * phase)
		get_parent().add_child(sd)
		sd.global_position = mouth
	if not await _wait(0.7, tok):
		return
	_end_attack(tok)


## BARRIDO DE RAÍCES: un carril a lo ancho a la altura del jugador (aviso 0,8 s) y una raíz lo
## cruza de golpe; se esquiva saliendo del carril o rodando.
func _atk_root_sweep(tok: int) -> void:
	body.windup(0.5)
	var y := _player_feet().y if _player_ok() else global_position.y + 60.0
	y = clampf(y, arena_rect.position.y + 40.0, arena_rect.end.y - 20.0)
	var sw := Fx.RootSweep.new()
	sw.boss = self
	sw.player = player
	sw.y = 0.0
	sw.x0 = arena_rect.position.x
	sw.x1 = arena_rect.end.x
	sw.dir = 1.0 if global_position.x < 0.0 else -1.0
	sw.dmg = SWEEP_DMG
	get_parent().add_child(sw)
	sw.global_position = Vector2(0.0, y)
	if not await _wait(0.5, tok):
		return
	body.act(0.7)
	if not await _wait(sw.warn + sw.travel - 0.2, tok):
		return
	if not await _wait(0.5, tok):
		return
	_end_attack(tok)


## Sacude la cámara de cada jugador.
func _shake(strength: float, time: float) -> void:
	for v in _victims():
		var cam := (v as Node).get_node_or_null("Camera2D") as Camera2D
		if cam == null:
			continue
		var tw := cam.create_tween()
		var steps := maxi(2, int(time / 0.035))
		for k in steps:
			var st := strength * (1.0 - float(k) / steps)
			tw.tween_property(cam, "offset", Vector2(randf_range(-st, st), randf_range(-st, st)), 0.035)
		tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)


## LÍNEA DE RAÍCES (fase 3): un carril marcado hacia el jugador y raíces gigantes que brotan a lo largo.
func _atk_root_line(tok: int) -> void:
	body.windup(0.7)
	var target := _player_feet() if _player_ok() else global_position + Vector2(body.face * 300.0, 0)
	var dir := (target - global_position)
	dir = Vector2(body.face, 0) if dir.length() < 1.0 else dir.normalized()
	var ln := Fx.RootLine.new()
	ln.boss = self
	ln.player = player
	ln.dir = dir
	ln.dmg = LINE_DMG
	ln.length = 760.0
	get_parent().add_child(ln)
	ln.global_position = global_position + dir * 40.0
	if not await _wait(ln.warn, tok):
		return
	body.act(0.6)
	_shake(5.0, 0.4)
	if not await _wait(ln._segs() * ln.every + 0.5, tok):
		return
	_end_attack(tok)


## LLUVIA DE VIDRIO (fase 3): el techo se rompe; cada vidrio marca su sombra en el piso antes de caer.
func _atk_glass_rain(tok: int) -> void:
	body.windup(0.5)
	if not await _wait(0.5, tok):
		return
	body.act(0.8)
	_shake(4.0, 0.5)
	var spots: Array = []
	for v in _victims():
		var f: Vector2 = (v as Node2D).global_position + Vector2(0, 12)
		spots.append(f)
		for i in 3:
			spots.append(f + Vector2(randf_range(-150, 150), randf_range(-90, 90)))
	for i in 5:
		spots.append(Vector2(randf_range(arena_rect.position.x + 40, arena_rect.end.x - 40), randf_range(arena_rect.position.y + 60, arena_rect.end.y - 30)))
	var i2 := 0
	for at in spots:
		var g := Fx.GlassShard.new()
		g.boss = self
		g.player = player
		g.dmg = GLASS_DMG
		g.delay = i2 * 0.11
		get_parent().add_child(g)
		g.global_position = _clamp_floor(at)
		i2 += 1
	if not await _wait(0.95 + i2 * 0.11 + 0.3, tok):
		return
	_end_attack(tok)


## DRENAJE (fase 3): chupa energía de cada cantero infectado y se cura. Limpiar un cantero corta su
## chorro; si no queda ninguno, el drenaje se corta.
func _atk_drain(tok: int) -> void:
	body.pose = "root_drain_0"
	var cap := int(MAX_HP * PHASE_AT[1])
	for b in beds:
		if bool(b.infected):
			var st := Fx.DrainStream.new()
			st.bed = b
			st.boss = self
			st.tok = tok
			get_parent().add_child(st)
	var tt := 0.0
	var acc := 0.0
	var shown := 0
	while tt < DRAIN_TIME:
		if not await _wait(0.1, tok):
			return
		tt += 0.1
		var live := infected_count()
		if live <= 0:
			_say("DRENAJE CORTADO", Color(0.6, 1.0, 0.8), 1.0)
			break
		acc += DRAIN_HEAL * live * 0.1
		var add := int(acc)
		if add > 0:
			acc -= add
			var before := hp
			hp = mini(cap, hp + add)
			shown += hp - before
			if hp != before:
				hp_changed.emit(hp, MAX_HP)
		if shown > 0 and fmod(tt + 0.001, 1.0) < 0.1:
			var num := BossFx.DmgNumber.new()
			num.text = "+%d" % shown
			num.color = Color(0.5, 1.0, 0.6)
			get_parent().add_child(num)
			num.global_position = lock_point() + Vector2(0, -60)
			shown = 0
	body.pose = ""
	_tok += 1  # corta los chorros que queden
	var t2 := _tok
	state = "attack"
	_end_attack(t2)


## EMBOSCADA: se hunde, la tierra se levanta bajo el jugador (0,7 s de aviso) y sale de golpe.
## Al final el núcleo queda expuesto ahí mismo.
func _atk_ambush(tok: int) -> void:
	body.mood = 0
	_pose_sink()
	if not await _wait(0.35, tok):
		return
	_set_buried(true)
	var at := global_position
	if _player_ok():
		at = _clamp_floor(_player_feet() + Vector2(0, -12))
	var m := Fx.Mound.new()
	m.boss = self
	m.player = player
	m.dmg = AMBUSH_DMG
	get_parent().add_child(m)
	m.global_position = at
	core.pos = at
	if not await _wait(m.warn, tok):
		return
	global_position = at
	_set_buried(false)
	body.mood = 1
	body.atk_pose = "spore_0"
	body.act(0.5)
	if not await _wait(0.6, tok):
		return
	state = "idle"
	body.mood = 0
	_cd = PAUSE[phase - 1]
	core.pos = global_position
	core.face = body.face
	core.expose(EXPOSE_AFTER)


func _clamp_floor(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, arena_rect.position.x + 70.0, arena_rect.end.x - 70.0),
		clampf(p.y, arena_rect.position.y + 150.0, arena_rect.end.y - 30.0))


# --- Daño y fases -------------------------------------------------------------------

func take_hit(amount: int, from: Vector2) -> void:
	if state == "final" or final_victory:
		return
	if state in ["intro", "transition", "dead", "paused", "final", "burrowed"] and not (is_instance_valid(core) and core.exposed):
		GameFeel.flash(body, 0.06, Color(0.7, 0.9, 0.6))
		return
	# el brote solo es la superficie: recibe el 25 %; el núcleo expuesto, todo
	var exposed := is_instance_valid(core) and core.exposed
	if exposed and shielded():
		_bounce(from)
		return
	var dmg := amount if exposed else maxi(1, ceili(amount * SPROUT_MULT))
	var toward := from - _core()
	toward = Vector2.DOWN if toward.length() < 0.01 else toward.normalized()
	hp = maxi(0, hp - dmg)
	body.hurt_wobble()
	hp_changed.emit(hp, MAX_HP)
	GameFeel.flash(body, 0.1 + 0.02 * dmg, Color(1.0, 1.0, 1.0))
	GameFeel.hit_stop(get_tree(), 0.03 + 0.02 * mini(dmg, 3))
	var num := BossFx.DmgNumber.new()
	num.text = str(dmg) + ("!" if exposed else "")
	num.big = exposed
	num.color = ACCENT.lightened(0.4) if exposed else Color(0.85, 0.9, 0.8)
	get_parent().add_child(num)
	num.global_position = _core() + toward * 50.0 + Vector2(0, -40)
	if hp <= 0:
		# en la fase 3 el golpe letal no lo mata: empieza el final (arrancarlo de raíz)
		if phase >= 3:
			_start_final()
			return
		_die()
		return
	if _check_phase():
		return
	if state in ["idle", "attack"] and not exposed:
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
	_poise = 0
	var tok := _tok
	state = "transition"
	body.mood = 2
	phase_changed.emit(n, phase_title(n - 1))
	_say(phase_title(n - 1), ACCENT, 1.4)
	if is_instance_valid(core):
		core.pos = global_position
		core.bed = core_bed
	if n == 2:
		# 1 -> 2: crece y florece (grow_0, grow_1, bloom_0, bloom_1), luego la lluvia de la fase
		body.mood = 0
		for ps in ["grow_0", "grow_1", "bloom_0", "bloom_1"]:
			body.pose = ps
			if not await _wait(0.4, tok):
				return
		body.pose = ""
		body.bloom = true
		if not await Barrage.run(self, n, tok):
			return
		_infect_t = 1.0
	elif n == 3:
		# 2 -> 3: rompe el piso (grava volando, temblor), ruge y el invernadero queda destrozado
		body.mood = 0
		body.bloom = false
		body.root_form = true
		_fit_hurtbox()
		body.pose = "root_burst_0"
		var gb := Fx.GravelBurst.new()
		get_parent().add_child(gb)
		gb.global_position = global_position
		_shake(9.0, 0.6)
		GameFeel.dust(get_parent(), global_position, 10, Vector2(0, -60), 7.0, Vector2(70, 14))
		if not await _wait(0.8, tok):
			return
		body.pose = "root_roar_0"
		_say("ROOT", Color(1, 0.35, 0.35), 1.2)
		_shake(6.0, 0.9)
		if not await _wait(1.0, tok):
			return
		_set_caos(true)
		body.pose = ""
		if not await Barrage.run(self, n, tok):
			return
		_infect_t = 0.8
	else:
		if not await _wait(1.2, tok):
			return
	body.mood = 0
	state = "idle"
	_cd = 0.6
	_move_t = randf_range(MOVE_EVERY[0], MOVE_EVERY[1])


func debug_next_phase() -> void:
	if state in ["intro", "transition", "dead", "paused", "final"]:
		return
	if phase >= 3:
		hp = 1
		take_hit(4, global_position)
		return
	hp = int(MAX_HP * PHASE_AT[phase - 1])
	hp_changed.emit(hp, MAX_HP)
	_enter_phase(phase + 1)


func _stagger() -> void:
	_interrupt()
	var tok := _tok
	state = "stunned"
	body.mood = 2
	if body.root_form:
		body.pose = "root_dazed_0"
	_say("ERR: PERMISO DENEGADO", Color(1, 0.6, 0.4))
	staggered.emit()
	if not await _wait(0.9, tok):
		return
	body.pose = ""
	state = "idle"
	_cd = 0.5
	body.mood = 0


func _set_breath_off() -> void:
	for b in beds:
		if is_instance_valid(b):
			b.set("breathing", false)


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
	# brota: primero asoma la flor, luego sale a medias y al final entero
	body.pose = "sprout_peek_0"
	_say("> proceso oculto: rootkit.sys", Color(1, 0.4, 0.35), 1.6)
	await get_tree().create_timer(1.0).timeout
	body.pose = "sprout_rise_0"
	await get_tree().create_timer(0.6).timeout
	body.pose = ""
	body.mood = 1
	body.windup(0.5)
	_say("Aquí no hay nada que ver.", ACCENT, 1.4)
	await get_tree().create_timer(1.4).timeout
	body.mood = 0
	intro_finished.emit()


func begin_fight() -> void:
	state = "idle"
	_cd = 1.0
	_move_t = randf_range(MOVE_EVERY[0], MOVE_EVERY[1])


func pause_ai() -> void:
	_interrupt()
	if is_instance_valid(hose):
		hose.drop()
	_clear_spores()
	if is_instance_valid(tug):
		tug.stop()
	if is_instance_valid(soil):
		soil.running = false
	if state != "dead":
		state = "paused"


func _die() -> void:
	_interrupt()
	state = "dead"
	body.pose = "wither_1"
	if is_instance_valid(core):
		core.stop()
		core.hide_now()
		_set_breath_off()
	remove_from_group("enemies")
	if is_instance_valid(hose):
		hose.drop()
	for b in beds:
		if is_instance_valid(b):
			b.clean()
	_clear_spores()
	_clear_world()
	defeated.emit()


# --- FINAL: ARRANCAR DE RAÍZ (sin Sudo) ------------------------------------------------

## Golpe letal en la fase 3: queda con 1 PV y empieza el final propio.
func _start_final() -> void:
	_interrupt()
	var tok := _tok
	state = "final"
	hp = 1
	hp_changed.emit(hp, MAX_HP)
	_infect_t = 99.0
	_clear_world()
	if is_instance_valid(hose):
		hose.drop()
	_boss_hud_visible(false)
	_music("final1")
	# 1) se hunde entero y el piso tiembla
	global_position = beds[core_bed].spot(0.5)
	body.visible = true
	body.mood = 0
	_pose_sink()
	_say("¡NO ME VAN A ARRANCAR!", Color(1, 0.4, 0.35), 1.2)
	_shake(8.0, 1.6)
	if not await _wait(0.45, tok):
		return
	_set_buried(true)
	# 2) el piso se abre alrededor de su cantero y la cámara se zambulle en el pozo
	var crack := Fx.SoilCrack.new()
	crack.rect = beds[core_bed].rect
	get_parent().add_child(crack)
	_finale_nodes.append(crack)
	Epic.cam_focus(get_tree(), (beds[core_bed].rect as Rect2).get_center())
	Epic.cam_zoom(get_tree(), 1.55, 1.1)
	if not await _wait(1.15, tok):
		return
	Epic.speed_lines(get_parent(), 0.5, Color(0.6, 1.0, 1.0, 0.5))
	Epic.flash(get_parent(), Color(0.04, 0.02, 0.02), 0.95, 0.35)
	if not await _wait(0.2, tok):
		return
	# 3) el corte del suelo: la persecución
	soil = Fx.SoilSection.new()
	soil.boss = self
	soil.position = SOIL_AT
	get_parent().add_child(soil)
	_finale_nodes.append(soil)
	if is_instance_valid(crack):
		crack.queue_free()
	Epic.cam_reset(get_tree(), 0.0)
	_place_in_soil()
	soil.escaped.connect(restart_chase)
	soil.caught.connect(_on_caught)
	Epic.word(get_parent(), soil.core_global() + Vector2(0, -150), "¡ATRÁPALO!", Color(0.6, 1.0, 1.0), 34, 1.0)
	if not await _wait(0.6, tok):
		return
	soil.start()


## Todos los jugadores (también en cooperativo) caen en la boca del túnel; la cámara se queda en el corte.
func _place_in_soil() -> void:
	var i := 0
	for p in get_tree().get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		var pl := p as Node2D
		pl.global_position = soil.entrance() + Vector2(i * 56.0, (i % 2) * 30.0)
		pl.set("velocity", Vector2.ZERO)
		_cam_to(pl, soil.view_rect())
		i += 1


## El núcleo llegó a la raíz principal sin nadie cerca: la persecución vuelve a empezar.
func restart_chase() -> void:
	chase_restarts += 1
	if not is_instance_valid(soil):
		return
	Epic.word(get_parent(), soil.root_point() + Vector2(0, -120), "¡SE ESCAPÓ!", Color(1, 0.45, 0.4), 32, 0.9)
	Epic.flash(get_parent(), Color(0.04, 0.02, 0.02), 0.6, 0.25)
	soil.reset_chase()
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p):
			(p as Node2D).global_position = soil.entrance() + Vector2(randf_range(-20, 40), 0)
	soil.running = true


## Lo alcanzaron: se aferra a la raíz principal y empieza el tira y afloja.
func _on_caught() -> void:
	var tok := _tok
	if not is_instance_valid(soil):
		return
	_music("final2")
	_shake(6.0, 0.4)
	_actors = Epic.grab(get_tree())
	var rp := soil.root_point()
	Epic.word(get_parent(), rp + Vector2(0, -130), "¡AGÁRRALO!", Color(0.6, 1.0, 0.7), 32, 0.9)
	var dests: Array = []
	for i in _actors.size():
		dests.append(rp + Vector2(-190.0 - i * 64.0, 86.0 + i * 34.0))
	await Epic.run_group(_actors, dests, 520.0)
	if tok != _tok or not is_instance_valid(soil):
		return
	for a in _actors:
		if is_instance_valid(a):
			Epic.face(a, Vector2.RIGHT)
	tug = Fx.TugOfWar.new()
	tug.boss = self
	tug.players = _actors
	soil.add_child(tug)
	tug.global_position = rp
	tug.won.connect(_uproot)
	tug.start()


## Lo arrancaron: la cámara sube de golpe, el piso revienta y sale la planta entera, gigante.
func _uproot() -> void:
	var tok := _tok
	_shake(12.0, 0.6)
	Epic.whiteout(get_parent(), Color.WHITE, 0.8, 0.15)
	if not await _wait(0.3, tok):
		return
	Epic.speed_lines(get_parent(), 0.5, Color(1, 1, 1, 0.6))
	_restore_cams()
	var spot := Vector2((beds[core_bed].rect as Rect2).get_center().x, arena_rect.get_center().y + 210.0)
	spot.x = clampf(spot.x, arena_rect.position.x + 220.0, arena_rect.end.x - 220.0)
	for i in _actors.size():
		var a: Node2D = _actors[i]
		if is_instance_valid(a):
			a.global_position = spot + Vector2(-260.0 + (i % 2) * 520.0, 90.0)
			Epic.face(a, (spot - a.global_position).normalized())
	if is_instance_valid(tug):
		tug.stop()
	if is_instance_valid(soil):
		soil.queue_free()
	soil = null
	tug = null
	var up := Fx.Uprooted.new()
	get_parent().add_child(up)
	up.global_position = spot
	_finale_nodes.append(up)
	var gb := Fx.GravelBurst.new()
	get_parent().add_child(gb)
	gb.global_position = spot
	Epic.burst(get_parent(), spot, Color(0.4, 0.26, 0.12), 30, 520.0)
	Epic.cam_focus(get_tree(), spot + Vector2(0, -240))
	Epic.cam_zoom(get_tree(), 0.85, 0.3)
	_shake(14.0, 0.9)
	var tw := create_tween()
	tw.tween_property(up, "rise", 1.0, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tweens.append(tw)
	if not await _wait(0.6 + 1.0, tok):
		return
	# se seca y se deshace en hojas
	up.pose = "wither_0"
	Epic.flash(get_parent(), Color(0.8, 1.0, 0.7), 0.25, 0.3)
	if not await _wait(0.6, tok):
		return
	up.pose = "wither_1"
	up.leaves = true
	Epic.burst(get_parent(), spot + Vector2(0, -200), Color(0.4, 0.7, 0.25), 36, 420.0)
	if not await _wait(0.8, tok):
		return
	# cierre: línea del sistema (con el icono >_ de Fix F)
	final_line_shown = true
	var d := Dialogue.say(get_parent(), [["SISTEMA", FINAL_LINE, "neutral"]])
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if is_instance_valid(d) and d.has_method("_next"):
			d.call("_next"))
	var w := 0.0
	while w < 3.6 and is_instance_valid(d) and d.is_inside_tree():
		if not await _wait(0.1, tok):
			return
		w += 0.1
	final_victory = true
	var a2 := get_parent()
	if a2 and a2.has_method("music_final"):
		a2.call("music_final", "win")
	Epic.cam_reset(get_tree(), 0.5)
	Epic.release(_actors)
	_die()


## Daño del final: nunca mata (deja al menos 1 PV).
func final_hurt(p: Node, amount: int, from: Vector2) -> void:
	if not is_instance_valid(p):
		return
	var d := mini(amount, int(p.get("hp")) - 1)
	if d <= 0:
		return
	p.set("_iframes_left", 0.0)
	p.call("take_hit", d, from, true)


func _cam_to(p: Node2D, v: Rect2) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	_cams.append({"cam": cam, "l": cam.limit_left, "t": cam.limit_top, "r": cam.limit_right, "b": cam.limit_bottom})
	cam.limit_left = int(v.position.x)
	cam.limit_top = int(v.position.y)
	cam.limit_right = int(v.end.x)
	cam.limit_bottom = int(v.end.y)
	cam.reset_smoothing()


func _restore_cams() -> void:
	for c in _cams:
		var cam: Variant = c.get("cam")
		if cam is Camera2D and is_instance_valid(cam):
			(cam as Camera2D).limit_left = int(c["l"])
			(cam as Camera2D).limit_top = int(c["t"])
			(cam as Camera2D).limit_right = int(c["r"])
			(cam as Camera2D).limit_bottom = int(c["b"])
			(cam as Camera2D).reset_smoothing()
	_cams.clear()


func _music(part: String) -> void:
	var a := get_parent()
	if a and a.has_method("music_cue"):
		a.call("music_cue", part)


func _boss_hud_visible(on: bool) -> void:
	var a := get_parent()
	var h: Variant = a.get("_boss_hud") if a else null
	if h is Control and is_instance_valid(h):
		(h as Control).visible = on
