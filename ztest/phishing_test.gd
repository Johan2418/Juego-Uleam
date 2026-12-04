extends Node
## PHISHING (Historia, boss 2): bot de pruebas. Por ahora (Task 2) solo el esqueleto: la arena carga,
## presentación -> escondido en el tanque, HUD propio, nombres de fase, daño, ataques de las fases 1-2,
## vidrio roto e inundación (Task 3), cambio de fase y muerte.
## Uso: [xvfb-run] godot --path . res://ztest/phishing_test.tscn -- [frames]
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const BossHud := preload("res://scripts/combat/boss_hud.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
var capture := false
var _frame := 0
var _cap := 0
var _res: Array = []


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	capture = args.has("frames")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_phishing/"))
	GameState.setup_coop(false)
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
	# --- muerte: emite defeated (sin la pantalla de victoria, que guardaría la partida)
	var won := [false]
	arena.call("_lock_player", true)
	boss.disconnect("defeated", Callable(arena, "_on_victory"))
	boss.connect("defeated", func() -> void: won[0] = true)
	boss.set("state", "idle")
	boss.call("take_hit", int(boss.get("hp")) + 5, boss.global_position)
	_check("vida a 0 -> defeated", won[0] and str(boss.get("state")) == "dead" and int(boss.get("hp")) == 0)
	_check("al morir el jugador recupera su velocidad", is_equal_approx(float(pl.get("water_mult")), 1.0))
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
	get_tree().quit()
