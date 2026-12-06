extends Node
## PHISHING (Historia, boss 2): bot de pruebas. Por ahora (Task 2) solo el esqueleto: la arena carga,
## presentación -> escondido en el tanque, HUD propio, nombres de fase, daño, ataques de las fases 1-2,
## vidrio roto e inundación (Task 3), cambio de fase y muerte.
## Uso: [xvfb-run] godot --path . res://ztest/phishing_test.tscn -- [frames]
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const BossHud := preload("res://scripts/combat/boss_hud.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const SudoHelp := preload("res://scripts/combat/sudo_help.gd")
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const INTERIOR_SCENE := "res://scenes/story/fcvt_interior.tscn"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
var capture := false
var _frame := 0
var _cap := 0
var _res: Array = []
const SaveGuard := preload("res://ztest/save_guard.gd")
var _guard := {}


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	capture = args.has("frames")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_phishing/"))
	GameState.setup_coop(false)
	# el machaque automático de los QTE (EpicAuto) pulsa cuando fmod(t, 0.06) < dt: a 140 FPS casi nunca
	# coincide y el QTE "ganado" se pierde por tiempo. A 60 FPS se comporta como en el juego.
	Engine.max_fps = 60
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


func _process(_d: float) -> void:
	_frame += 1
	if capture and _frame % 3 == 0:
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(640, 360)
			img.save_jpg("res://ztest/frames_phishing/f_%05d.jpg" % _cap, 0.8)
			_cap += 1


func _check(n: String, ok: bool) -> void:
	_res.append(ok)
	print(("PASS " if ok else "FAIL ") + n)


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _wait_scene(path: String, limit: float = 30.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path:
			return cs
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null


func _wait_state(boss: Node, states: Array, limit: float) -> bool:
	var t := 0.0
	while t < limit:
		if not is_instance_valid(boss):
			return false
		if str(boss.get("state")) in states:
			return true
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return false


func _god(arena: Node) -> void:
	for p in arena.get("players"):
		if is_instance_valid(p):
			p.set("invulnerable", true)


func _run() -> void:
	_guard = SaveGuard.take()  # no depende de la partida real; se devuelve intacta en _finish
	Dialogue.auto_choice = 0
	# --- arena con el jefe (fuera de la historia: la victoria no se guarda en esta prueba)
	ArenaScript.boss_kind = "phishing"
	ArenaScript.story = false
	ArenaScript.retry = false
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.3)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	_check("arena carga con boss_kind = phishing", arena != null and arena.get("boss") != null)
	if arena == null:
		_finish()
		return
	var boss: Node = arena.get("boss")
	_god(arena)
	_check("sprites recortados disponibles", Spr.tex("boss_phishing_idle_0") != null and Spr.tex("boss_phishing_bite_0") != null)
	_check("presentación -> escondido en el tanque (hidden)", await _wait_state(boss, ["hidden"], 25.0))
	var tank: Node = boss.get("tank")
	_check("tanque en el centro de la arena", tank != null and is_instance_valid(tank) and not bool(tank.get("broken")))
	boss.set("_cd", 99.0)
	var hh := int(boss.get("hp"))
	boss.call("take_hit", 5, boss.global_position + Vector2(0, 60))
	_check("escondido: un golpe no le baja vida", int(boss.get("hp")) == hh)
	var hud: Node = arena.get("_boss_hud")
	_check("HUD = Phishing", hud is BossHud.Phishing)
	_check("HUD con nombres de fase", hud != null and str(hud.get("phase_names")[2]) == "WHALING")
	_check("phase_title(2) == WHALING", str(boss.call("phase_title", 2)) == "WHALING")
	_check("phase_title(0..1)", str(boss.call("phase_title", 0)) == "PHISHING" and str(boss.call("phase_title", 1)) == "SPEAR PHISHING")
	_check("accent = 4fe3f0", (boss.call("accent") as Color).is_equal_approx(Color("4fe3f0")))
	# música: cada parte que pide el código (fases, final, épico, victoria) tiene su stream; p1 hace loop desde la intro
	var parts := ["p1", "p2", "p3", "final1", "final2", "epic", "win"]
	var missing: Array = []
	for part in parts:
		if arena.call("_music_stream", part, true, 0.0) == null:
			missing.append(part)
	_check("música: existen phishing_%s (faltan: %s)" % ["/".join(parts), str(missing)], missing.is_empty())
	var st1: AudioStream = arena.call("_music_stream", "p1", true, float(ArenaScript.MUSIC_INTRO.get("phishing", 0.0)))
	_check("música: p1 hace loop desde la intro (%.2f s)" % float(ArenaScript.MUSIC_INTRO.get("phishing", 0.0)),
		st1 is AudioStreamOggVorbis and (st1 as AudioStreamOggVorbis).loop and float(ArenaScript.MUSIC_INTRO["phishing"]) > 0.0
		and float(ArenaScript.MUSIC_INTRO["phishing"]) < st1.get_length())
	# --- asoma y muerde: termina fuera del tanque
	boss.call("start_attack", "peek_bite")
	_check("peek_bite empieza", str(boss.get("state")) == "attack")
	_check("peek_bite termina asomado (idle, fuera del tanque)", await _wait_state(boss, ["idle"], 6.0) and bool(boss.get("emerged")))
	# --- daño (solo asomado)
	boss.set("_cd", 99.0)
	var h0 := int(boss.get("hp"))
	boss.call("take_hit", 10, boss.global_position + Vector2(80, 0))
	_check("take_hit(10) asomado baja 10 de vida", int(boss.get("hp")) == h0 - 10)
	await _wait_state(boss, ["idle"], 3.0)
	# --- cada ataque de la fase 1 corre y vuelve a idle
	var pool: Dictionary = boss.get("POOL")
	for a in pool[1]:
		await _run_attack(boss, str(a))
	await _lures(arena, boss)
	await _aquariums(arena, boss)
	# --- cambio de fase
	var phases: Array = []
	boss.connect("phase_changed", func(p: int, title: String) -> void: phases.append([p, title]))
	boss.call("debug_next_phase")
	_check("F2 -> fase 2 SPEAR PHISHING", int(boss.get("phase")) == 2 and phases.size() == 1 and phases[0][1] == "SPEAR PHISHING")
	var t_phase := Time.get_ticks_msec()
	await _wait(3.0)
	_check("1->2: el tanque se rompe", bool(tank.get("broken")))
	_check("después del cambio de fase (y la lluvia) vuelve a pelear", await _wait_state(boss, ["idle", "attack"], 14.0))
	# --- cada ataque de la fase 2 corre y vuelve a idle (el jugador a un costado, para que la mira y el
	# arpón crucen la sala)
	var pl0: Node2D = arena.get("players")[0]
	for a in pool[2]:
		var bx: float = (boss as Node2D).global_position.x
		pl0.global_position = Vector2(clampf(bx + (-330.0 if bx > 0.0 else 330.0), -440.0, 440.0), 200.0)
		await _run_attack(boss, str(a))
	# --- inundación: 20 s después del vidrio roto el agua está llena y el jugador va al 85 %
	var left := 22.5 - (Time.get_ticks_msec() - t_phase) / 1000.0
	if left > 0.0:
		await _wait(left)
	var pl: Node = arena.get("players")[0]
	_check("agua llena a los 20 s (water_level >= 0.99)", float(boss.get("water_level")) >= 0.99)
	_check("en el agua el jugador va al 85 % (water_mult)", is_equal_approx(float(pl.get("water_mult")), 0.85) and is_equal_approx(float(pl.get("speed_mult")), 1.0))
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 5.0)
	boss.call("take_hit", int(boss.get("hp")) - int(int(boss.get("MAX_HP")) * float(boss.get("PHASE_AT")[1])) + 1, boss.global_position)
	_check("baja del umbral -> fase 3 WHALING", int(boss.get("phase")) == 3 and phases.size() == 2 and phases[1][1] == "WHALING")
	await _wait_state(boss, ["idle", "attack"], 16.0)
	await _phase3(arena, boss)
	# --- derrota en la fase 3 + reintento: todo vuelve a empezar (Review Focus 5)
	boss.call("spawn_lures", 2, 0)
	await _wait(0.3)
	_check("antes de perder: oscuro, con agua y señuelos", bool(boss.get("dark")) and float(boss.get("water_level")) > 0.5 and get_tree().get_nodes_in_group("phishing_lure").size() > 0)
	arena.call("_lose")
	await _wait(1.6)
	get_tree().reload_current_scene()
	await _wait(0.6)
	var arena2 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss2: Node = arena2.get("boss") if arena2 else null
	await _wait(0.8)
	var bd: Node = arena2.get("_backdrop") if arena2 else null
	var pl2: Node = arena2.get("players")[0] if arena2 else null
	_check("reintento: sin oscuridad, sin agua, sin señuelos, fondo normal, velocidad normal",
		boss2 != null and not bool(boss2.get("dark")) and float(boss2.get("water_level")) == 0.0
		and get_tree().get_nodes_in_group("phishing_lure").is_empty()
		and bd != null and float(bd.get("_mix")) == 0.0 and is_equal_approx(float(pl2.get("water_mult")), 1.0)
		and int(boss2.get("phase")) == 1 and is_equal_approx(float(boss2.get("body").get("scale_mult")), 1.0))
	# --- muerte: emite defeated (sin la pantalla de victoria, que guardaría la partida)
	_god(arena2)
	await _wait_state(boss2, ["hidden", "idle"], 6.0)
	boss2.set("water_level", 1.0)
	await _wait(0.2)
	var won := [false]
	arena2.call("_lock_player", true)
	boss2.disconnect("defeated", Callable(arena2, "_on_victory"))
	boss2.connect("defeated", func() -> void: won[0] = true)
	boss2.call("_interrupt")
	boss2.set("emerged", true)
	boss2.set("state", "idle")
	boss2.call("take_hit", int(boss2.get("hp")) + 5, (boss2 as Node2D).global_position)
	_check("vida a 0 -> defeated", won[0] and str(boss2.get("state")) == "dead" and int(boss2.get("hp")) == 0)
	_check("al morir el jugador recupera su velocidad", is_equal_approx(float(pl2.get("water_mult")), 1.0))
	await _coop_water()
	_finish()


## Cooperativo: los dos van al 85 % en el agua; otro freno sobre uno no le quita el del agua; reintentar lo quita.
func _coop_water() -> void:
	GameState.setup_coop(true)
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss: Node = arena.get("boss") if arena else null
	var ps: Array = arena.get("players") if arena else []
	_check("co-op: arena con 2 jugadores", boss != null and ps.size() == 2)
	if boss == null or ps.size() < 2:
		GameState.setup_coop(false)
		return
	_god(arena)
	boss.set("water_level", 1.0)
	await _wait(0.2)
	_check("co-op: los dos jugadores al 85 % en el agua", is_equal_approx(float(ps[0].get("water_mult")), 0.85) and is_equal_approx(float(ps[1].get("water_mult")), 0.85))
	ps[0].set("speed_mult", 0.45)
	await _wait(0.2)
	_check("co-op: otro freno en el jugador 1 no le quita el del agua", is_equal_approx(float(ps[0].get("water_mult")), 0.85) and is_equal_approx(float(ps[0].get("speed_mult")), 0.45))
	ps[0].set("speed_mult", 1.0)
	await _wait(0.2)
	_check("co-op: al terminar ese freno sigue el del agua", is_equal_approx(float(ps[0].get("water_mult")), 0.85) and is_equal_approx(float(ps[1].get("water_mult")), 0.85))
	# reintento: la escena se recarga sin agua
	get_tree().reload_current_scene()
	await _wait(0.6)
	var arena2 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var ps2: Array = arena2.get("players") if arena2 else []
	var dry := ps2.size() == 2
	for p2 in ps2:
		dry = dry and is_equal_approx(float(p2.get("water_mult")), 1.0)
	_check("reintento: sin agua y velocidad normal", dry and float(arena2.get("boss").get("water_level")) == 0.0)
	await _coop_hooks(arena2)
	await _coop_final(arena2)
	await _finale()
	await _esc_swallowed()
	await _story()
	GameState.setup_coop(false)


## Lanza un ataque con la IA en pausa (sin elegir otro) y espera que vuelva a idle (máx. 6 s).
func _run_attack(boss: Node, a: String) -> void:
	await _wait_state(boss, ["idle", "hidden"], 4.0)
	boss.set("_cd", 99.0)
	boss.call("start_attack", a)
	var started := str(boss.get("state")) == "attack"
	var t0 := Time.get_ticks_msec()
	var back := await _wait_state(boss, ["idle"], 6.0)
	_check("ataque %s corre y vuelve a idle (%.1f s)" % [a, (Time.get_ticks_msec() - t0) / 1000.0], started and back)
	boss.set("_cd", 99.0)


func _finish() -> void:
	var ok := _res.count(true)
	print("RESULTADO %d/%d" % [ok, _res.size()])
	SaveGuard.give_back(_guard)
	get_tree().quit()


## Señuelos (Task 4) en 1 jugador: falso -> enganchado; QTE ganado / perdido; corazón real; exponer; Sudo.
func _lures(arena: Node, boss: Node) -> void:
	var pl: Node2D = arena.get("players")[0]
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle", "hidden"], 4.0)
	boss.set("_cd", 99.0)
	pl.set("invulnerable", false)
	var hooked: Dictionary = boss.get("hooked")
	# (para las capturas) el pez escondido en el tanque y un par real/falso uno al lado del otro
	boss.call("_go_hide")
	boss.set("_cd", 99.0)
	var staged: Array = []
	var c := Vector2(-420, 20)    ## lejos del jugador (si no, lo pisa y queda enganchado)
	for i in 4:
		staged.append(boss.call("_make_lure", "heart" if i < 2 else "orb", i % 2 == 1, c + Vector2(i * 56.0 + (20.0 if i >= 2 else 0.0), 0)))
	await _wait(1.6)
	_check("escondido: estado hidden con la luz del señuelo encendida", str(boss.get("state")) == "hidden" and float(boss.get("body").get("lure_glow")) > 0.9)
	for l in staged:
		if is_instance_valid(l):
			l.queue_free()
	# 1 falso + 1 real
	for l in get_tree().get_nodes_in_group("phishing_lure"):
		l.queue_free()
	await _wait(0.05)
	boss.call("spawn_lures", 1, 1)
	await _wait(0.7)
	var lures := get_tree().get_nodes_in_group("phishing_lure")
	var fakes := lures.filter(func(l: Node) -> bool: return bool(l.get("fake")))
	_check("spawn_lures(1, 1): 2 señuelos, 1 falso", lures.size() == 2 and fakes.size() == 1)
	_check("primer señuelo: Sudo da la pista", bool(boss.get("_hinted")))
	# agarrar el falso (pisándolo) -> enganchado; con el QTE ganado se corta sin daño
	Epic.EpicAuto.v = 1
	var hp0 := int(pl.get("hp"))
	if fakes.size() == 1:
		pl.global_position = (fakes[0] as Node2D).global_position + Vector2(0, -12)
		var t := 0.0
		while t < 1.0 and not hooked.has(pl):
			await _wait(0.02)
			t += 0.02
	_check("pisar el falso -> enganchado (hooked)", hooked.has(pl))
	# (el machaque automático llena la barra en ~0.7 s)
	var tw := 0.0
	while tw < 2.0 and hooked.has(pl):
		await _wait(0.05)
		tw += 0.05
	_check("QTE ganado: hilo cortado y sin daño", not hooked.has(pl) and int(pl.get("hp")) == hp0)
	# QTE perdido desde la vida llena: muerde 3 pero el jugador sobrevive
	pl.set("hp", 10)
	Epic.EpicAuto.v = -1
	await _wait(0.8)
	boss.call("spawn_lures", 1, 0)
	await _wait(0.7)
	var f2 := get_tree().get_nodes_in_group("phishing_lure").filter(func(l: Node) -> bool: return bool(l.get("fake")))
	if f2.size() > 0:
		f2[0].call("collect", pl)
	var tl := 0.0
	while tl < 3.0 and hooked.has(pl):
		await _wait(0.05)
		tl += 0.05
	_check("QTE perdido desde la vida llena: muerde pero sobrevive (hp %d)" % int(pl.get("hp")), not hooked.has(pl) and int(pl.get("hp")) > 0 and int(pl.get("hp")) < 10)
	Epic.EpicAuto.v = 0
	# corazón real: +2
	await _wait(0.8)
	pl.set("hp", 5)
	var reals := get_tree().get_nodes_in_group("phishing_lure").filter(func(l: Node) -> bool: return not bool(l.get("fake")) and str(l.get("kind")) == "heart")
	if reals.is_empty():
		var lure := boss.call("_make_lure", "heart", false, (boss as Node2D).global_position + Vector2(160, 120)) as Node
		await _wait(0.7)
		reals = [lure]
	reals[0].call("collect", pl)
	_check("corazón real: +2 de vida", int(pl.get("hp")) == 7)
	# exponer un falso: se pudre y desaparece
	boss.call("spawn_lures", 1, 0)
	await _wait(0.7)
	var f3 := get_tree().get_nodes_in_group("phishing_lure").filter(func(l: Node) -> bool: return bool(l.get("fake")))
	if f3.size() > 0:
		f3[0].call("expose")
	await _wait(1.0)
	_check("expose(): el falso se deshace", f3.size() > 0 and not is_instance_valid(f3[0]))
	# Sudo mientras está enganchado: no suelta el anzuelo
	var help: Node = arena.get("_help")
	if help == null:
		help = SudoHelp.attach(arena)
	boss.call("hook", pl)
	help.set("charge", 1.0)
	help.call("call_sudo", "terra")
	await _wait(0.6)
	_check("Sudo con el jugador enganchado: sigue enganchado", hooked.has(pl))
	boss.call("cut_hook", pl)
	_check("cut_hook lo suelta", not hooked.has(pl))
	await _wait(3.0)
	for l in get_tree().get_nodes_in_group("phishing_lure"):
		l.queue_free()
	_god(arena)
	pl.set("hp", 10)


## Cooperativo: un golpe del compañero en el hilo libera al enganchado; dos enganchados se resuelven por separado.
func _coop_hooks(arena: Node) -> void:
	var boss: Node = arena.get("boss")
	var ps: Array = arena.get("players")
	if boss == null or ps.size() < 2:
		_check("co-op: anzuelos (sin arena)", false)
		return
	await _wait_state(boss, ["hidden", "idle"], 5.0)
	boss.set("_cd", 99.0)
	_god(arena)
	# icono de la ayuda de Sudo con 2 paneles de jugador: no tapa ninguno
	var help: Node = arena.get("_help")
	if help == null:
		help = SudoHelp.attach(arena)
	await _wait(0.5)
	var spot: Vector2 = help.get("_hud").get("PANEL_SPOT")
	_check("co-op: el icono de Sudo no tapa los paneles de los jugadores", spot.x - 38.0 > 14.0 + 380.0 and spot.x + 200.0 < 1280.0 - 14.0 - 380.0)
	Epic.EpicAuto.v = 0
	var hooked: Dictionary = boss.get("hooked")
	boss.call("hook", ps[0])
	await _wait(0.2)
	var line: Node = hooked.get(ps[0])
	_check("co-op: el hilo tiene caja de golpe (capa 2)", line != null and line.get_node_or_null("Hurtbox") != null)
	if line:
		line.call("take_hit", 1, (ps[0] as Node2D).global_position)
	_check("co-op: el propio enganchado no corta su hilo a golpes", hooked.has(ps[0]))
	if line and is_instance_valid(line):
		line.call("take_hit", 1, (ps[1] as Node2D).global_position + Vector2(0, 1))
	_check("co-op: el golpe del compañero en el hilo lo libera", not hooked.has(ps[0]))
	# los dos a la vez
	boss.call("hook", ps[0])
	boss.call("hook", ps[1])
	await _wait(0.3)
	_check("co-op: los dos enganchados a la vez", hooked.has(ps[0]) and hooked.has(ps[1]))
	boss.call("cut_hook", ps[0])
	_check("co-op: soltar a uno no suelta al otro", not hooked.has(ps[0]) and hooked.has(ps[1]))
	Epic.EpicAuto.v = -1
	var tc := 0.0
	while tc < 3.0 and not hooked.is_empty():
		await _wait(0.05)
		tc += 0.05
	_check("co-op: el otro se resuelve solo (QTE perdido) y nadie queda enganchado", hooked.is_empty())
	Epic.EpicAuto.v = 0


## Peceras (Task 5): golpear una cargada ilumina la sala y encandila al jefe (x1.5); recarga de 12 s;
## la luz deshace los señuelos falsos, también el que pisa un jugador (y no lo engancha).
func _aquariums(arena: Node, boss: Node) -> void:
	var pl: Node2D = arena.get("players")[0]
	var aqs: Array = boss.get("aquariums")
	_check("2 peceras con caja de golpe (capa 2)", aqs.size() == 2 and aqs.all(func(a: Node) -> bool:
		var h := a.get_node_or_null("Hurtbox") as Area2D
		return h != null and h.collision_layer == 2))
	if aqs.size() < 2:
		return
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle", "hidden"], 4.0)
	boss.call("_go_hide")
	boss.set("_cd", 99.0)
	# (para las capturas) señuelos falsos por la sala antes de la luz
	boss.call("spawn_lures", 3, 0)
	await _wait(0.9)
	var fakes := get_tree().get_nodes_in_group("phishing_lure").filter(func(l: Node) -> bool: return bool(l.get("fake")))
	var aq: Node = aqs[0]
	_check("pecera cargada al empezar", float(aq.get("charge")) >= 1.0)
	var t_hit := Time.get_ticks_msec()
	aq.call("take_hit", 1, pl.global_position)
	await _wait(0.1)
	_check("pecera cargada golpeada -> sala iluminada (lit)", bool(boss.get("lit")))
	_check("escondido + luz -> sale ENCANDILADO (dazed)", str(boss.get("state")) == "dazed" and bool(boss.get("emerged")))
	var h0 := int(boss.get("hp"))
	boss.call("take_hit", 10, (boss as Node2D).global_position + Vector2(80, 0))
	_check("encandilado recibe x1.5 (10 -> 15)", h0 - int(boss.get("hp")) == 15)
	await _wait(1.0)
	_check("la luz deshace los señuelos falsos", fakes.size() == 3 and fakes.filter(func(l: Variant) -> bool: return is_instance_valid(l)).is_empty())
	await _wait(3.5)
	_check("a los 4 s la luz se apaga y el aturdimiento terminó", not bool(boss.get("lit")) and str(boss.get("state")) != "dazed")
	aq.call("take_hit", 1, pl.global_position)
	await _wait(0.1)
	_check("segundo golpe antes de 12 s: no hace nada", not bool(boss.get("lit")) and float(aq.get("charge")) < 1.0)
	# señuelo falso justo debajo del jugador cuando llega la luz (Review Focus 3)
	boss.set("_cd", 99.0)
	var under: Node = boss.call("_make_lure", "heart", true, pl.global_position, false)
	boss.call("light_up", 4.0)
	await _wait(1.0)
	_check("falso bajo el jugador: la luz lo deshace y no lo engancha", not is_instance_valid(under) and not (boss.get("hooked") as Dictionary).has(pl))
	var left := 12.3 - (Time.get_ticks_msec() - t_hit) / 1000.0
	if left > 0.0:
		await _wait(left)
	_check("a los 12 s la pecera vuelve a estar cargada", float(aq.get("charge")) >= 1.0)
	await _wait_state(boss, ["idle", "hidden"], 6.0)
	boss.set("_cd", 99.0)


## Fase 3 (Task 6): ballena inflada a 2x, sala a oscuras con el fondo _caos; cada ataque se revela antes de pegar;
## la luz de una pecera despeja la oscuridad.
func _phase3(arena: Node, boss: Node) -> void:
	var bd: Node = arena.get("_backdrop")
	_check("fase 3: oscuro (dark)", bool(boss.get("dark")))
	_check("fase 3: inflado x2", is_equal_approx(float(boss.get("body").get("scale_mult")), 2.0))
	_check("fase 3: fondo _caos", bd != null and bd.get("_b") != null and float(bd.get("_mix")) >= 0.99)
	var dk: Node = boss.get("darkness")
	_check("fase 3: oscuridad en el mundo (debajo de los HUD) y debajo de los textos (z < 30)", dk != null and dk is Node2D and not (dk as Node2D).z_as_relative and (dk as Node2D).z_index < 30 and float(dk.get("alpha")) > 0.5)
	var bub: Node2D = boss.get("_bubble")
	_check("fase 3: el nombre del ataque se dibuja encima de la oscuridad", dk != null and bub != null and (boss as Node2D).z_index + bub.z_index > (dk as Node2D).z_index)
	var pl: Node2D = arena.get("players")[0]
	var pool: Dictionary = boss.get("POOL")
	for a in pool[3]:
		var bx: float = (boss as Node2D).global_position.x
		pl.global_position = Vector2(clampf(bx + (-300.0 if bx > 0.0 else 300.0), -440.0, 440.0), 230.0)
		await _wait_state(boss, ["idle"], 5.0)
		boss.set("_cd", 99.0)
		var t0 := Time.get_ticks_msec()
		boss.call("start_attack", str(a))
		var back := await _wait_state(boss, ["idle"], 7.0)
		var rv := int(dk.get("last_reveal_ms"))
		var hit := int(boss.get("_last_strike_ms"))
		_check("fase 3: %s se revela en la oscuridad antes de pegar (y vuelve a idle)" % a, back and rv >= t0 and hit >= rv)
		boss.set("_cd", 99.0)
	# la luz de una pecera despeja la oscuridad
	var aq: Node = (boss.get("aquariums") as Array)[0]
	aq.set("charge", 1.0)
	aq.call("take_hit", 1, pl.global_position)
	await _wait(0.6)
	_check("fase 3: con la pecera encendida la oscuridad se despeja", float(dk.get("alpha")) < 0.1)
	await _wait(4.2)
	_check("fase 3: al apagarse la luz vuelve la oscuridad", float(dk.get("alpha")) > 0.5)
	await _wait_state(boss, ["idle"], 5.0)
	boss.set("_cd", 99.0)


## Atajo: el jefe pasa a la fase 3 inflado (sin la animación ni la lluvia) y recibe un golpe mortal -> final.
func _force_final(boss: Node) -> void:
	boss.call("_interrupt")
	boss.set("phase", 3)
	boss.get("body").set("scale_mult", 2.0)
	boss.set("emerged", true)
	boss.set("state", "idle")
	boss.set("hp", 5)
	boss.call("take_hit", 20, (boss as Node2D).global_position)


## Co-op: uno queda tragado y el otro afuera; su golpe a una pecera hace entrar luz (squeeze - 0.15).
func _coop_final(arena: Node) -> void:
	var boss: Node = arena.get("boss")
	var ps: Array = arena.get("players")
	_god(arena)
	await _wait_state(boss, ["hidden", "idle"], 6.0)
	_force_final(boss)
	await _wait(2.5)
	var wi: Node = boss.get("interior")
	var sw: Node = boss.get("swallowed")
	_check("co-op final: uno tragado, el otro afuera", wi != null and sw != null and ps.has(sw) and wi.get("rect").has_point((sw as Node2D).global_position)
		and not wi.get("rect").has_point((ps[1 - ps.find(sw)] as Node2D).global_position))
	if wi == null:
		return
	wi.set("squeeze", 0.5)
	var aq: Node = (boss.get("aquariums") as Array)[0]
	aq.set("charge", 1.0)
	aq.call("take_hit", 1, (ps[1 - ps.find(sw)] as Node2D).global_position)
	await _wait(0.1)
	_check("co-op final: la pecera de afuera hace entrar luz (squeeze 0.5 -> 0.35)", absf(float(wi.get("squeeze")) - 0.35) < 0.02)


## Final dentro de la ballena (1 jugador): golpe mortal en la fase 3 -> hp 1 y final; adentro el ácido nunca
## mata; Sudo no se puede llamar; órgano roto + QTE ganados -> Sudo remata, defeated y final_victory.
func _finale() -> void:
	GameState.setup_coop(false)
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss: Node = arena.get("boss")
	var pl: Node2D = arena.get("players")[0]
	_god(arena)
	await _wait_state(boss, ["hidden"], 6.0)
	boss.set("_cd", 99.0)
	boss.call("debug_next_phase")
	await _wait_state(boss, ["idle", "attack"], 16.0)
	boss.call("debug_next_phase")
	await _wait_state(boss, ["idle", "attack"], 18.0)
	boss.set("_cd", 99.0)
	_check("final: fase 3 inflado", int(boss.get("phase")) == 3 and is_equal_approx(float(boss.get("body").get("scale_mult")), 2.0))
	var won := [false]
	boss.disconnect("defeated", Callable(arena, "_on_victory"))
	boss.connect("defeated", func() -> void: won[0] = true)
	await _wait_state(boss, ["idle"], 5.0)
	boss.call("take_hit", int(boss.get("hp")) + 10, pl.global_position)
	_check("final: golpe mortal en la fase 3 deja hp 1 y estado final", int(boss.get("hp")) == 1 and str(boss.get("state")) == "final")
	await _wait(2.5)
	var wi: Node = boss.get("interior")
	_check("final: existe el interior de la ballena con el órgano", wi != null and wi.get("organ") != null)
	_check("final: el jugador está adentro", wi != null and wi.get("rect").has_point(pl.global_position))
	# el ácido de las paredes no mata
	var min_hp := [99]
	var poll := func() -> void: min_hp[0] = mini(min_hp[0], int(pl.get("hp")))
	pl.set("invulnerable", false)
	pl.set("hp", 2)
	if wi:
		wi.set("squeeze", 0.9)
		pl.global_position = (wi.get("rect") as Rect2).position + Vector2(20, 20)
	for i in 40:
		await _wait(0.05)
		poll.call()
	_check("final: en el ácido la vida baja pero nunca de 1 (min %d)" % min_hp[0], min_hp[0] == 1)
	# Sudo bloqueado durante el final
	var help: Node = arena.get("_help")
	if help == null:
		help = SudoHelp.attach(arena)
	help.set("charge", 1.0)
	help.call("call_sudo", "terra")
	_check("final: la ayuda de Sudo está bloqueada", not bool(help.get("busy")) and float(help.get("charge")) >= 1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var hhud: Node = help.get("_hud")
	_check("final: el icono de Sudo se dibuja BLOQUEADA (no ¡LISTA!)", hhud != null and hhud.get("locked") == true
		and str(hhud.get("sub_text")) == "BLOQUEADA")
	# romper el órgano y ganar los QTE
	Epic.EpicAuto.v = 1
	pl.global_position = (wi.get("rect") as Rect2).get_center() + Vector2(0, 60)
	var organ: Node = wi.get("organ")
	organ.call("take_hit", 15, pl.global_position)
	_check("final: órgano agrietado bajo el 50 %", bool(organ.get("cracked")))
	organ.call("take_hit", 20, pl.global_position)
	var t := 0.0
	while t < 40.0 and not won[0]:
		await _wait(0.1)
		poll.call()
		t += 0.1
	Epic.EpicAuto.v = 0
	_check("final: Sudo lo remata -> defeated y final_victory", won[0] and bool(boss.get("final_victory")))
	_check("final: el jugador nunca bajó de 1 de vida", min_hp[0] >= 1 and int(pl.get("hp")) >= 1)
	_check("final: el jugador vuelve a la arena", ArenaScript.ARENA.has_point(pl.global_position))
	_check("final: la línea de Sudo", str(boss.get("SUDO_LINE")) == "Regla número uno: no hagas clic en el enlace.")
	_check("final: el tiempo vuelve a la normalidad", is_equal_approx(Engine.time_scale, 1.0))


## Esc mientras está tragado: vuelve limpio y el siguiente intento empieza de cero (Review Focus 5).
func _esc_swallowed() -> void:
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss: Node = arena.get("boss")
	_god(arena)
	await _wait_state(boss, ["hidden", "idle"], 6.0)
	_force_final(boss)
	await _wait(2.5)
	_check("esc: tragado", boss.get("interior") != null and boss.get("swallowed") != null)
	var ev := InputEventAction.new()
	ev.action = "back"
	ev.pressed = true
	Input.parse_input_event(ev)
	var hall := await _wait_scene(ArenaScript.CAMPUS_SCENE, 10.0)
	_check("esc: vuelve al salón", hall != null)
	await _wait(0.5)
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena2 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss2: Node = arena2.get("boss")
	await _wait(1.0)
	var pl2: Node2D = arena2.get("players")[0]
	_check("esc: el siguiente intento empieza limpio",
		boss2 != null and int(boss2.get("phase")) == 1 and boss2.get("interior") == null and not bool(boss2.get("dark"))
		and ArenaScript.ARENA.has_point(pl2.global_position) and is_equal_approx(Engine.time_scale, 1.0)
		and get_tree().get_nodes_in_group("phishing_lure").is_empty())


## Historia (Task 8): en lab_bio, acercarse al tanque empieza el encuentro con PHISHING; al ganar se guarda
## phishing_beaten (y NO sudo_beaten ni leak_beaten), se vuelve a lab_bio, no se vuelve a disparar y el tanque
## ofrece la revancha. Al final se devuelve el progreso del jugador como estaba.
func _story() -> void:
	var saved_story: Dictionary = GameState.story.duplicate(true)
	var saved_defeated: Dictionary = GameState.bosses_defeated.duplicate(true)
	var saved_last: String = GameState.last_won
	var saved_mode: String = GameState.mode
	GameState.setup_coop(false)
	GameState.mode = "story"
	GameState.story_set("phishing_beaten", false)
	var sudo0: Variant = GameState.story_get("sudo_beaten", null)
	var leak0: Variant = GameState.story_get("leak_beaten", null)
	Dialogue.auto_choice = 0
	Interior.room_id = "lab_bio"
	Interior.entry = ""
	get_tree().change_scene_to_file(INTERIOR_SCENE)
	await _wait(0.5)
	var lab := await _wait_scene(INTERIOR_SCENE, 10.0)
	await _wait(0.8)
	var marker: Node2D = lab.get("_stain") if lab else null
	_check("historia: lab_bio con la luz del señuelo en el tanque", lab != null and marker != null and str(lab.call("boss_kind")) == "phishing")
	if marker == null:
		_restore_story(saved_story, saved_defeated, saved_last, saved_mode)
		return
	var pl: Node2D = lab.get("players")[0]
	pl.global_position = marker.global_position + Vector2(0, 96)
	var arena := await _wait_scene(ARENA_SCENE, 25.0)
	_check("historia: cerca del tanque -> arena con PHISHING (story)", arena != null and ArenaScript.boss_kind == "phishing" and ArenaScript.story)
	if arena == null:
		_restore_story(saved_story, saved_defeated, saved_last, saved_mode)
		return
	var boss: Node = arena.get("boss")
	_god(arena)
	await _wait_state(boss, ["hidden", "idle"], 25.0)
	boss.call("_die")
	var back := await _wait_scene(INTERIOR_SCENE, 30.0)
	await _wait(1.0)
	_check("historia: al ganar vuelve a lab_bio", back != null and Interior.room_id == "lab_bio")
	_check("historia: guarda phishing_beaten", bool(GameState.story_get("phishing_beaten", false)))
	_check("historia: no toca sudo_beaten ni leak_beaten", GameState.story_get("sudo_beaten", null) == sudo0 and GameState.story_get("leak_beaten", null) == leak0)
	if back == null:
		_restore_story(saved_story, saved_defeated, saved_last, saved_mode)
		return
	# ya vencido: acercarse al tanque no vuelve a empezar la pelea; ofrece la revancha
	var pl2: Node2D = back.get("players")[0]
	var m2: Node2D = back.get("_stain")
	pl2.global_position = m2.global_position + Vector2(0, 96)
	await _wait(2.0)
	_check("historia: vencido, el tanque no vuelve a disparar la pelea", get_tree().current_scene == back and not bool(back.get("_encounter")))
	_check("historia: junto al tanque se ofrece la revancha", bool(m2.get("near")))
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	var arena2 := await _wait_scene(ARENA_SCENE, 15.0)
	_check("historia: revancha -> arena con PHISHING", arena2 != null and ArenaScript.boss_kind == "phishing")
	if arena2:
		# Esc desde la pelea de la historia vuelve a lab_bio
		await _wait(1.0)
		var esc := InputEventAction.new()
		esc.action = "back"
		esc.pressed = true
		Input.parse_input_event(esc)
		var back2 := await _wait_scene(INTERIOR_SCENE, 10.0)
		_check("historia: Esc en la pelea vuelve a lab_bio", back2 != null and Interior.room_id == "lab_bio")
	_restore_story(saved_story, saved_defeated, saved_last, saved_mode)


func _restore_story(st: Dictionary, defeated: Dictionary, last: String, mode: String) -> void:
	GameState.story = st
	GameState.bosses_defeated = defeated
	GameState.last_won = last
	GameState.mode = mode
	GameState.save_progress()
