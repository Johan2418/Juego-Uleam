extends Node
## ROOTKIT (Historia, boss 3): bot de pruebas. Por ahora (Task 2) solo el esqueleto: la arena carga,
## presentación -> idle, HUD propio, nombres de fase, daño al brote (25 %), latigazo, cambio de fase y muerte.
## Uso: [xvfb-run] godot --path . res://ztest/rootkit_test.tscn -- [frames]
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
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_rootkit/"))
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
			img.save_jpg("res://ztest/frames_rootkit/f_%05d.jpg" % _cap, 0.8)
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


## Captura de pantalla completa (1280x720) para revisar a ojo: res://ztest/frames_rootkit/<name>.jpg
func _shot(name: String) -> void:
	if not capture:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_jpg("res://ztest/frames_rootkit/%s.jpg" % name, 0.9)


func _run() -> void:
	Dialogue.auto_choice = 0
	# --- arena con el jefe (fuera de la historia: la victoria no se guarda en esta prueba)
	ArenaScript.boss_kind = "rootkit"
	ArenaScript.story = false
	ArenaScript.retry = false
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.3)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	_check("arena carga con boss_kind = rootkit", arena != null and arena.get("boss") != null)
	if arena == null or arena.get("boss") == null:
		_finish()
		return
	var boss: Node = arena.get("boss")
	_god(arena)
	_check("sprites recortados disponibles", Spr.tex("boss_rootkit_sprout_idle_0") != null and Spr.tex("boss_rootkit_whip_0") != null)
	_check("presentación -> idle", await _wait_state(boss, ["idle"], 25.0))
	var hud: Node = arena.get("_boss_hud")
	_check("HUD = Rootkit", hud is BossHud.Rootkit)
	_check("HUD con nombres de fase", hud != null and str(hud.get("phase_names")[2]) == "ROOT")
	_check("phase_title(2) == ROOT", str(boss.call("phase_title", 2)) == "ROOT")
	_check("phase_title(0..1)", str(boss.call("phase_title", 0)) == "USER" and str(boss.call("phase_title", 1)) == "ADMIN")
	_check("accent = 7be35a", (boss.call("accent") as Color).is_equal_approx(Color("7be35a")))
	_check("MAX_HP 130 y SPROUT_MULT 0.25", int(boss.get("MAX_HP")) == 130 and is_equal_approx(float(boss.get("SPROUT_MULT")), 0.25))
	# --- el brote en idle (para la captura)
	boss.set("_cd", 99.0)
	await _wait(1.0)
	_check("brote en idle usa sprout_idle_*", str(boss.get("body").call("_sprite_name")).begins_with("sprout_idle_"))
	await _shot("rootkit_t2_idle")
	# --- Task 3: canteros, núcleo escondido y ataques de la fase 1
	var beds: Array = boss.get("beds")
	_check("6 canteros (3 por lado del pasillo)", beds.size() == 6 and beds.filter(func(b: Node) -> bool: return (b.get("rect") as Rect2).get_center().x < 0.0).size() == 3)
	_check("el brote sale en el cantero del núcleo", (beds[int(boss.get("core_bed"))].get("rect") as Rect2).grow(10.0).has_point(boss.global_position))
	var bed0 := int(boss.get("core_bed"))
	var moved := false
	var shot_tell := false
	var tt := 0.0
	while tt < 8.0:
		boss.set("_cd", 99.0)
		if str(boss.get("state")) == "burrowed" and not shot_tell and bool(boss.get("core").get("moving")):
			await _wait(0.45)
			await _shot("rootkit_t3_tell")
			shot_tell = true
		if int(boss.get("core_bed")) != bed0:
			moved = true
		if moved and str(boss.get("state")) == "idle":
			break
		await _wait(0.1)
		tt += 0.1
	_check("el núcleo cambia de cantero en menos de 8 s", moved)
	_check("primera vez bajo tierra: línea del sistema", bool(boss.get("_hinted")))
	_check("vuelve a salir (idle) en el cantero nuevo", await _wait_state(boss, ["idle"], 6.0) and (beds[int(boss.get("core_bed"))].get("rect") as Rect2).grow(10.0).has_point(boss.global_position))
	boss.set("_cd", 99.0)
	var hb := int(boss.get("hp"))
	boss.call("take_hit", 8, boss.global_position)
	_check("golpe al brote: 25 % (8 -> 2)", int(boss.get("hp")) == hb - 2)
	await _wait_state(boss, ["idle"], 3.0)
	boss.get("core").call("expose", 2.0)
	await _wait(0.1)
	hb = int(boss.get("hp"))
	boss.call("take_hit", 8, boss.global_position)
	_check("núcleo expuesto: daño completo (8 -> 8)", int(boss.get("hp")) == hb - 8)
	_check("después de exponerse vuelve a idle", await _wait_state(boss, ["idle"], 5.0))
	# emboscada: aviso bajo el jugador, sale de golpe y deja el núcleo expuesto
	boss.set("_cd", 99.0)
	boss.call("start_attack", "ambush")
	var exp_seen := false
	tt = 0.0
	while tt < 4.0:
		if bool(boss.get("core").get("exposed")):
			exp_seen = true
			await _wait(0.3)
			await _shot("rootkit_t3_exposed")
			break
		await _wait(0.05)
		tt += 0.05
	_check("después de la emboscada el núcleo queda expuesto", exp_seen)
	_check("emboscada vuelve a idle", await _wait_state(boss, ["idle"], 8.0))
	for a in boss.get("POOL")[1]:
		boss.set("_cd", 99.0)
		await _wait_state(boss, ["idle"], 6.0)
		var t0 := Time.get_ticks_msec()
		boss.call("start_attack", a)
		var started := str(boss.get("state")) in ["attack", "burrowed"]
		var back := await _wait_state(boss, ["idle"], 6.0)
		_check("ataque %s vuelve a idle en < 6 s (%.1f s)" % [a, (Time.get_ticks_msec() - t0) / 1000.0], started and back)
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 6.0)
	await _water_checks(arena, boss)
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 8.0)
	# --- daño: un golpe al brote solo hace el 25 %
	boss.call("pause_ai")
	boss.set("state", "idle")
	boss.set("_cd", 99.0)
	var h0 := int(boss.get("hp"))
	boss.call("take_hit", 10, boss.global_position + Vector2(80, 0))
	_check("take_hit(10) al brote baja ceil(10 * 0.25) = 3", int(boss.get("hp")) == h0 - int(ceil(10 * 0.25)))
	# --- latigazo: ataca y vuelve a idle
	await _wait_state(boss, ["idle"], 3.0)
	boss.call("start_attack", "whip")
	_check("latigazo empieza", str(boss.get("state")) == "attack")
	_check("latigazo termina y vuelve a idle", await _wait_state(boss, ["idle"], 5.0))
	# --- cambio de fase
	var phases: Array = []
	boss.connect("phase_changed", func(p: int, title: String) -> void: phases.append([p, title]))
	boss.call("debug_next_phase")
	_check("F2 -> fase 2 ADMIN", int(boss.get("phase")) == 2 and phases.size() == 1 and phases[0][1] == "ADMIN")
	_check("después del cambio de fase vuelve a pelear", await _wait_state(boss, ["idle", "attack"], 6.0))
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 5.0)
	# 4x el daño que falta (el brote recibe el 25 %): cruza el umbral de la fase 3
	var need := int(boss.get("hp")) - int(int(boss.get("MAX_HP")) * float(boss.get("PHASE_AT")[1])) + 1
	boss.call("take_hit", need * 4, boss.global_position)
	_check("baja del umbral -> fase 3 ROOT", int(boss.get("phase")) == 3 and phases.size() == 2 and phases[1][1] == "ROOT")
	await _wait_state(boss, ["idle", "attack"], 6.0)
	_check("fase 3 dibuja la forma ROOT a ~2x", str(boss.get("body").call("_sprite_name")).begins_with("root_") and float(boss.get("body").call("draw_scale")) > 1.1)
	# --- muerte: emite defeated (sin la pantalla de victoria, que guardaría la partida)
	var won := [false]
	arena.call("_lock_player", true)
	boss.disconnect("defeated", Callable(arena, "_on_victory"))
	boss.connect("defeated", func() -> void: won[0] = true)
	boss.set("state", "idle")
	boss.call("take_hit", (int(boss.get("hp")) + 5) * 4, boss.global_position)
	_check("vida a 0 -> defeated", won[0] and str(boss.get("state")) == "dead" and int(boss.get("hp")) == 0)
	await _coop_checks()
	_finish()


## Task 4: tanque, manguera y riego.
func _water_checks(arena: Node, boss: Node) -> void:
	var tank: Node = boss.get("tank")
	var hose: Node = boss.get("hose")
	_check("tanque y manguera existen", tank != null and hose != null)
	if tank == null or hose == null:
		return
	var p: Node2D = arena.get("player")
	var cc: Node = p.get("class_controller")
	var tank_at: Vector2 = tank.call("faucet")
	# interactuar junto al tanque: agarra la manguera
	p.global_position = tank_at + Vector2(-60, 10)
	await _wait(0.2)
	_check("junto al tanque se ve el aviso de interactuar", bool(hose.call("can_grab", p)))
	var ev := InputEventAction.new()
	ev.action = str(p.call("act", "interact"))
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.2)
	var ev2 := InputEventAction.new()
	ev2.action = ev.action
	ev2.pressed = false
	Input.parse_input_event(ev2)
	_check("interactuar junto al tanque -> holder = jugador", hose.get("holder") == p)
	_check("con la manguera el especial es el chorro", (cc.get("special_override") as Callable).is_valid())
	# regar gasta agua y después se recarga sola
	var w0 := float(tank.get("water"))
	hose.call("spray", 1.0, Vector2.LEFT)
	await _wait(1.1)
	var w1 := float(tank.get("water"))
	_check("regar baja el agua (%.2f -> %.2f)" % [w0, w1], w1 < w0 - 0.05)
	await _wait(1.0)
	_check("sin regar se recarga (%.2f -> %.2f)" % [w1, float(tank.get("water"))], float(tank.get("water")) > w1 + 0.05)
	# regar el cantero del núcleo lo expone (aturdido)
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 8.0)
	boss.set("_move_t", 99.0)
	var bed: Node = boss.get("beds")[int(boss.get("core_bed"))]
	var spot: Vector2 = (bed.get("rect") as Rect2).get_center()
	var side := 1.0 if spot.x < (tank_at.x) else -1.0
	var want := spot + Vector2(-side * 90.0, 30.0)
	if want.distance_to(tank_at) <= float(hose.get("MAX_LEN")) - 10.0:
		p.global_position = want
	else:
		# cantero lejos del tanque: se usa el más cercano al tanque
		var best := 0
		for i in boss.get("beds").size():
			if (boss.get("beds")[i].get("rect") as Rect2).get_center().distance_to(tank_at) < (boss.get("beds")[best].get("rect") as Rect2).get_center().distance_to(tank_at):
				best = i
		boss.call("move_core", best)
		await _wait_state(boss, ["idle"], 8.0)
		boss.set("_cd", 99.0)
		boss.set("_move_t", 99.0)
		bed = boss.get("beds")[best]
		spot = (bed.get("rect") as Rect2).get_center()
		p.global_position = spot + Vector2(90.0, 30.0)
	hose.call("spray", 0.8, (spot - p.global_position).normalized())
	var ex := false
	var tt := 0.0
	while tt < 1.2:
		if bool(boss.get("core").get("exposed")):
			ex = true
			break
		await _wait(0.05)
		tt += 0.05
	_check("regar el cantero del núcleo lo expone (aturdido)", ex and str(boss.get("state")) == "dazed")
	await _wait(0.3)
	await _shot("rootkit_t4_exposed")
	hose.call("spray", 0.0, Vector2.ZERO)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	# regar la tierra: se moja y brillan las raíces hacia el núcleo
	# de costado, debajo del núcleo: el rastro de raíces sube hacia él al lado del chorro
	var cp: Vector2 = boss.get("core").get("pos")
	p.global_position = Vector2(cp.x + 80.0, cp.y + 120.0)
	if p.global_position.distance_to(tank_at) > float(hose.get("MAX_LEN")) - 20.0:
		p.global_position = tank_at + Vector2(-260, -60)
	hose.call("spray", 1.2, Vector2.LEFT)
	await _wait(0.9)
	_check("regar la tierra deja raíces brillando", get_tree().get_nodes_in_group("rootkit_glow").size() > 0)
	await _shot("rootkit_t4_spray")
	await _wait(0.5)
	# alejarse más que MAX_LEN suelta la manguera; el especial vuelve a ser la técnica
	p.global_position = tank_at + Vector2(-float(hose.get("MAX_LEN")) - 40.0, -40)
	await _wait(0.3)
	_check("pasar MAX_LEN suelta la manguera", hose.get("holder") == null)
	_check("al soltarla el especial vuelve a ser la técnica", not (cc.get("special_override") as Callable).is_valid())


## Cooperativo: uno a la vez; si el que la tiene cae, se suelta y el otro la puede agarrar.
func _coop_checks() -> void:
	GameState.setup_coop(true, -1, 0)
	ArenaScript.boss_kind = "rootkit"
	ArenaScript.story = false
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	if arena == null:
		_check("coop: arena carga", false)
		return
	var boss: Node = arena.get("boss")
	await _wait_state(boss, ["idle"], 25.0)
	boss.call("pause_ai")
	var players: Array = arena.get("players")
	_check("coop: 2 jugadores", players.size() == 2)
	if players.size() < 2:
		return
	var hose: Node = boss.get("hose")
	var p1: Node2D = players[0]
	var p2: Node2D = players[1]
	var fa: Vector2 = boss.get("tank").call("faucet")
	p1.global_position = fa + Vector2(-60, 10)
	p2.global_position = fa + Vector2(-70, -30)
	await _wait(0.1)
	hose.call("grab", p1)
	hose.call("grab", p2)
	_check("coop: el P2 no la agarra mientras la tiene el P1", hose.get("holder") == p1)
	p1.set("invulnerable", false)
	var guard := 0
	while not bool(p1.get("coop_ko")) and guard < 20:
		p1.call("take_hit", 3, p1.global_position + Vector2(30, 0), true)
		p1.set("_iframes_left", 0.0)
		await _wait(0.05)
		guard += 1
	await _wait(0.2)
	_check("coop: el P1 cae (KO) y la manguera se suelta", bool(p1.get("coop_ko")) and hose.get("holder") == null)
	hose.call("grab", p2)
	_check("coop: ahora la agarra el P2", hose.get("holder") == p2)
	GameState.setup_coop(false)


func _finish() -> void:
	var ok := _res.count(true)
	print("RESULTADO %d/%d" % [ok, _res.size()])
	get_tree().quit()
