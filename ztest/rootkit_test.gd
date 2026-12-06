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
const SaveGuard := preload("res://ztest/save_guard.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const SudoHelp := preload("res://scripts/combat/sudo_help.gd")
const LeakFx := preload("res://scripts/combat/boss_leak_fx.gd")
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const INTERIOR_SCENE := "res://scenes/story/fcvt_interior.tscn"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
const FINAL_LINE := "Integridad del sistema restaurada."
var _sudo_seen := ""
var _watching := false
var _guard := {}
var _dlg_on := false
var _dlg_final := {}            ## id de cada diálogo que mostró FINAL_LINE
var _dlg_sudo := false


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
	_guard = SaveGuard.take()  # no depende de la partida real; se devuelve intacta en _finish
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
	# música propia: cada parte que pide el código es un stream; p1 entra en loop desde MUSIC_INTRO
	var missing: Array = []
	for part in ["p1", "p2", "p3", "final1", "final2", "win", "roar"]:
		if not ResourceLoader.exists("res://assets/audio/bosses/rootkit_%s.ogg" % part):
			missing.append(part)
	_check("música: rootkit_{p1,p2,p3,final1,final2,win,roar}.ogg (faltan %s)" % str(missing), missing.is_empty())
	var intro_at := float(ArenaScript.MUSIC_INTRO.get("rootkit", 0.0))
	var p1s: AudioStream = arena.call("_music_stream", "p1", true, intro_at)
	_check("música: p1 en loop desde MUSIC_INTRO (%.4f s)" % intro_at, p1s is AudioStreamOggVorbis and intro_at > 0.0
		and bool(p1s.get("loop")) and is_equal_approx(float(p1s.get("loop_offset")), intro_at)
		and intro_at < p1s.get_length())
	var mus: Variant = arena.get("_music")
	_check("música: suena rootkit_p1 en la pelea", mus is AudioStreamPlayer and (mus as AudioStreamPlayer).stream != null
		and (mus as AudioStreamPlayer).stream.resource_path.ends_with("rootkit_p1.ogg"))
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
	_check("después del cambio de fase vuelve a pelear", await _wait_state(boss, ["idle", "attack", "burrowed", "exposed"], 16.0))
	await _admin_checks(arena, boss)
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 5.0)
	# 4x el daño que falta (el brote recibe el 25 %): cruza el umbral de la fase 3
	var need := int(boss.get("hp")) - int(int(boss.get("MAX_HP")) * float(boss.get("PHASE_AT")[1])) + 1
	boss.call("take_hit", need * 4, boss.global_position)
	_check("baja del umbral -> fase 3 ROOT", int(boss.get("phase")) == 3 and phases.size() == 2 and phases[1][1] == "ROOT")
	await _wait_state(boss, ["idle", "attack"], 18.0)
	boss.set("_cd", 99.0)
	_check("fase 3 dibuja la forma ROOT a ~2x", str(boss.get("body").call("_sprite_name")).begins_with("root_") and float(boss.get("body").call("draw_scale")) > 1.1)
	await _root_checks(arena, boss)
	await _final_checks(arena, boss)
	await _reset_checks()
	await _coop_checks()
	await _coop_tug_checks()
	await _story()
	_finish()


## Vigila que nunca aparezca Sudo (ni Astra) durante el final.
func _sudo_watch() -> void:
	_watching = true
	while _watching and is_inside_tree():
		for n in get_tree().root.find_children("*", "", true, false):
			if n is LeakFx.SudoAlly or n is LeakFx.Astro or n is LeakFx.AstraOrb:
				_sudo_seen = str(n.get_script())
		await _wait(0.1)


## Task 7: el final propio (arrancar de raíz, sin Sudo).
func _final_checks(arena: Node, boss: Node) -> void:
	var won := [false]
	boss.disconnect("defeated", Callable(arena, "_on_victory"))
	boss.connect("defeated", func() -> void: won[0] = true)
	var p: Node2D = arena.get("player")
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	_sudo_watch()
	# golpe letal en la fase 3 -> 1 PV y final
	boss.call("take_hit", (int(boss.get("hp")) + 5) * 4, boss.global_position)
	_check("golpe letal en la fase 3 -> hp 1 y state final", int(boss.get("hp")) == 1 and str(boss.get("state")) == "final")
	await _wait(1.25)
	var dive: Node = null
	for n in boss.get("_finale_nodes"):
		if is_instance_valid(n) and n.get("_cracks") != null:
			dive = n
	_check("dive: pozo en pixel art (grilla, montículos, terrones, polvo)", dive != null and dive.get("P") != null
		and (dive.get("_mounds") as Array).size() >= 6 and (dive.get("_chunks") as Array).size() > 0
		and (dive.get("_puffs") as Array).size() > 0)
	await _shot("rootkit_t7_dive")
	var tt := 0.0
	while tt < 6.0 and boss.get("soil") == null:
		await _wait(0.1)
		tt += 0.1
	var soil: Node = boss.get("soil")
	_check("la cámara baja al corte del suelo (SoilSection)", soil != null)
	_check("música: la zambullida toca final1", _music_is(arena, "rootkit_final1.ogg"))
	if soil == null:
		_watching = false
		return
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	_check("cámara con los límites del corte", cam != null and cam.limit_bottom > 2000)
	# la ayuda de Sudo está bloqueada en el final
	var help: Node = arena.get("_help")
	if help == null:
		help = SudoHelp.attach(arena)
	help.set("charge", 1.0)
	help.call("call_sudo", "terra")
	_check("final: la ayuda de Sudo está bloqueada", not bool(help.get("busy")))
	await _wait(0.1)
	var hhud: Node = help.get("_hud")
	_check("final: el icono de Sudo se dibuja BLOQUEADA (no ¡LISTA!)", hhud != null and hhud.get("locked") == true
		and str(hhud.get("sub_text")) == "BLOQUEADA")
	# persecución: la savia y las raíces dañan pero nunca de 1 PV
	await _wait(0.7)
	soil.set("running", false)  # la persecución espera mientras se prueba la savia
	p.set("invulnerable", false)
	p.set("hp", 1)
	var min_hp := 99
	tt = 0.0
	var saps: Array = soil.get("_saps")
	while tt < 2.5:
		p.global_position = soil.global_position + (saps[0] as Vector2) - Vector2(0, 12)
		p.set("_iframes_left", 0.0)
		min_hp = mini(min_hp, int(p.get("hp")))
		await _wait(0.05)
		tt += 0.05
	_check("persecución: en la savia la vida nunca baja de 1 (min %d)" % min_hp, min_hp == 1)
	p.set("hp", int(p.get("max_hp")) if p.get("max_hp") != null else 10)
	_god(arena)
	soil.call("reset_chase")
	soil.set("running", true)
	# si se escapa (nadie cerca), la persecución vuelve a empezar
	var r0 := int(boss.get("chase_restarts"))
	tt = 0.0
	while tt < 25.0 and int(boss.get("chase_restarts")) == r0:
		p.global_position = soil.call("entrance")
		await _wait(0.1)
		tt += 0.1
	_check("el núcleo se escapa -> restart_chase()", int(boss.get("chase_restarts")) > r0 and not bool(soil.get("done")))
	# foto de la persecución: el jugador detrás del núcleo
	await _wait(1.2)
	p.global_position = (soil.call("core_global") as Vector2) + Vector2(-150, 60)
	await _wait(0.25)
	await _shot("rootkit_t7_chase")
	# lo alcanza -> tira y afloja
	tt = 0.0
	while tt < 10.0 and boss.get("tug") == null:
		if is_instance_valid(soil) and bool(soil.get("running")):
			p.global_position = (soil.call("core_global") as Vector2) + Vector2(-40, 0)
		await _wait(0.05)
		tt += 0.05
	var tug: Node = boss.get("tug")
	_check("alcanzar al núcleo -> tira y afloja", tug != null)
	_check("música: el tira y afloja toca final2", _music_is(arena, "rootkit_final2.ogg"))
	if tug == null:
		_watching = false
		return
	# pierde: la barra llega a -1, lo arrastra y vuelve a 0 (sin bajar de 1 PV)
	Epic.EpicAuto.v = -1
	p.set("invulnerable", false)
	min_hp = 99
	tt = 0.0
	while tt < 20.0 and int(tug.get("resets")) == 0:
		min_hp = mini(min_hp, int(p.get("hp")))
		await _wait(0.1)
		tt += 0.1
	await _wait(1.4)
	min_hp = mini(min_hp, int(p.get("hp")))
	_check("tira y afloja perdido: la barra vuelve a 0 (%.2f) y vida >= 1" % float(tug.get("bar")), int(tug.get("resets")) >= 1 and absf(float(tug.get("bar"))) < 0.2 and min_hp >= 1)
	_god(arena)
	# gana: la barra sube a +1, sale la planta entera y se seca
	Epic.EpicAuto.v = 1
	var shot_tug := false
	var shot_up := false
	tt = 0.0
	while tt < 40.0 and not won[0]:
		if not shot_tug and is_instance_valid(tug) and float(tug.get("bar")) > 0.45:
			shot_tug = true
			await _shot("rootkit_t7_tug")
		var ups := get_tree().get_nodes_in_group("rootkit_uprooted")
		if not shot_up and ups.size() > 0 and float(ups[0].get("rise")) >= 0.98 and str(ups[0].get("pose")) == "uprooted_0":
			shot_up = true
			await _wait(0.3)
			await _shot("rootkit_t7_uproot")
		await _wait(0.05)
		tt += 0.05
	Epic.EpicAuto.v = 0
	_check("ganar el tira y afloja -> sale la planta, defeated y final_victory", won[0] and bool(boss.get("final_victory")) and shot_up)
	_check("cámara de vuelta en el invernadero", cam != null and cam.limit_bottom < 1500)
	_watching = false
	await _wait(0.2)
	_check("sin Sudo ni Astra en todo el final (%s)" % (_sudo_seen if _sudo_seen != "" else "ok"), _sudo_seen == "")


## Task 6: ROOT toma el invernadero (fondo caos, drenaje, escudo del núcleo, raíces y lluvia de vidrio).
func _root_checks(arena: Node, boss: Node) -> void:
	var beds: Array = boss.get("beds")
	var bd: Node = arena.get("_backdrop")
	await _wait(1.0)
	_check("fase 3: el fondo pasa a _caos (y los canteros lo siguen)", bd != null and float(bd.get("_mix")) > 0.9 and bool(boss.get("caos")) and bool(beds[0].get("caos")))
	# fotos: ROOT en el cantero de abajo a la derecha (lejos del HUD) y el jugador frente a él
	# Fix H: en la fase 3 hundirse, viajar y salir usan la forma ROOT (nunca el brote)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	var dest := 5 if int(boss.get("core_bed")) != 5 else 4
	boss.call("move_core", dest)
	var seen_sprout := ""
	var tt := 0.0
	var arrived := false
	while tt < 8.0:
		var sn := str(boss.get("body").call("_sprite_name"))
		if bool(boss.get("body").visible) and sn.begins_with("sprout_"):
			seen_sprout = sn
		if int(boss.get("core_bed")) == dest and str(boss.get("state")) == "idle":
			arrived = true
		if arrived and str(boss.get("body").get("pose")) == "":
			break
		await _wait(0.03)
		tt += 0.03
	_check("fase 3: se hunde y sale como ROOT, nunca el brote (%s)" % (seen_sprout if seen_sprout != "" else "ok"), arrived and seen_sprout == "")
	if dest != 5:
		boss.call("move_core", 5)
		await _wait_state(boss, ["idle"], 8.0)
		var t2 := 0.0
		while t2 < 2.0 and str(boss.get("body").get("pose")) != "":
			await _wait(0.05)
			t2 += 0.05
	boss.set("_move_t", 999.0)
	boss.set("_cd", 99.0)
	var p: Node2D = arena.get("player")
	p.global_position = boss.global_position + Vector2(-330, -40)
	await _wait(0.6)
	await _shot("rootkit_t6_root")
	boss.set("_infect_t", 99.0)
	for b in beds:
		b.call("clean")
	await _wait(0.3)
	# DRENAJE: cura mientras haya canteros infectados; limpiarlos lo corta
	var tom: Array = []
	for i in beds.size():
		if i != int(boss.get("core_bed")):
			tom.append(i)
	boss.call("infect", tom[0])
	boss.call("infect", tom[1])
	await _wait(1.1)
	boss.set("hp", 20)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	boss.call("start_attack", "drain")
	await _wait(1.2)
	var streams := get_tree().get_nodes_in_group("rootkit_drain").size()
	_check("drenaje: un chorro por cantero infectado (%d)" % streams, streams == 2)
	_check("drenaje: cura mientras hay canteros infectados (20 -> %d)" % int(boss.get("hp")), int(boss.get("hp")) > 20)
	beds[tom[0]].call("clean")
	beds[tom[1]].call("clean")
	await _wait(0.3)
	var h1 := int(boss.get("hp"))
	await _wait(0.8)
	_check("drenaje: limpiar los canteros lo corta (sin curar más)", int(boss.get("hp")) == h1 and get_tree().get_nodes_in_group("rootkit_drain").filter(func(n: Node) -> bool: return bool(n.call("live"))).is_empty())
	_check("drenaje vuelve a idle", await _wait_state(boss, ["idle", "exposed"], 4.0))
	boss.set("_cd", 99.0)
	# ESCUDO: con 3+ canteros infectados el núcleo expuesto no recibe daño
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	boss.set("_move_t", 99.0)
	for k in 3:
		boss.call("infect", tom[k])
	await _wait(1.1)
	boss.get("core").call("expose", 3.0)
	await _wait(0.2)
	var hs := int(boss.get("hp"))
	boss.call("take_hit", 8, boss.global_position)
	_check("escudo: con 3 canteros infectados el núcleo no recibe daño", int(boss.get("hp")) == hs and bool(boss.get("core").get("shield")))
	await _wait(0.1)
	await _shot("rootkit_t6_shield")
	beds[tom[2]].call("clean")
	await _wait(0.1)
	boss.call("take_hit", 8, boss.global_position)
	_check("escudo: con 2 infectados vuelve a recibir daño", int(boss.get("hp")) < hs)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	# foto: drenaje con 3 chorros y el escudo alrededor de ROOT
	boss.call("infect", tom[2])
	await _wait(1.1)
	boss.set("hp", 20)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("_cd", 99.0)
	boss.call("start_attack", "drain")
	await _wait(1.0)
	await _shot("rootkit_t6_drain")
	await _wait_state(boss, ["idle", "exposed"], 5.0)
	boss.set("_cd", 99.0)
	for b in beds:
		b.call("clean")
	# ataques de la fase 3
	_check("POOL[3] tiene root_line, glass_rain y drain", ["root_line", "glass_rain", "drain"].all(func(a: String) -> bool: return a in boss.get("POOL")[3]))
	for a in boss.get("POOL")[3]:
		boss.set("_cd", 99.0)
		await _wait_state(boss, ["idle"], 8.0)
		var t0 := Time.get_ticks_msec()
		boss.call("start_attack", a)
		if a == "glass_rain":
			await _wait(1.0)
			var shards := get_tree().get_nodes_in_group("boss_hazard").filter(func(h: Node) -> bool: return "spin" in h).size()
			_check("lluvia de vidrio: sombras en el piso (%d)" % shards, shards >= 5)
			await _wait(0.3)
			await _shot("rootkit_t6_glass")
		var back := await _wait_state(boss, ["idle", "exposed"], 7.0)
		_check("fase 3: %s vuelve a idle (%.1f s)" % [a, (Time.get_ticks_msec() - t0) / 1000.0], back)
	boss.set("_cd", 99.0)


## Review Focus 5: perder en la fase 3 y reintentar, y salir con Esc: todo vuelve a empezar.
func _reset_checks() -> void:
	get_tree().reload_current_scene()
	await _wait(0.6)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	if arena == null:
		_check("reintento: arena carga", false)
		return
	var boss: Node = arena.get("boss")
	_god(arena)
	await _wait_state(boss, ["idle"], 25.0)
	await _dirty(arena, boss, 3)
	_check("antes de perder: fase 3, caos, manguera tomada, esporas", int(boss.get("phase")) == 3 and bool(boss.get("caos")) and boss.get("hose").get("holder") != null)
	arena.call("_lose")
	await _wait(1.6)
	get_tree().reload_current_scene()
	await _wait(0.6)
	var arena2 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	await _fresh("reintento", arena2)
	# Esc: sale de la arena; al volver a entrar todo está como nuevo
	var boss2: Node = arena2.get("boss")
	_god(arena2)
	await _wait_state(boss2, ["idle"], 25.0)
	await _dirty(arena2, boss2, 3)
	# Esc en plena persecución del final
	boss2.set("_cd", 99.0)
	await _wait_state(boss2, ["idle"], 6.0)
	boss2.call("debug_next_phase")
	var t3 := 0.0
	while t3 < 6.0 and boss2.get("soil") == null:
		await _wait(0.1)
		t3 += 0.1
	_check("Esc: en plena persecución del final", str(boss2.get("state")) == "final" and boss2.get("soil") != null)
	var ev := InputEventAction.new()
	ev.action = "back"
	ev.pressed = true
	Input.parse_input_event(ev)
	var tt := 0.0
	while tt < 6.0 and is_instance_valid(arena2) and get_tree().current_scene == arena2:
		await _wait(0.1)
		tt += 0.1
	await _wait(0.3)
	_check("Esc: sale de la arena sin dejar peligros ni chorros", not is_instance_valid(arena2) and get_tree().get_nodes_in_group("boss_hazard").is_empty() and get_tree().get_nodes_in_group("rootkit_drain").is_empty())
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena3 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	await _fresh("Esc", arena3)
	ArenaScript.retry = false


## Deja la pelea "sucia": fase `to`, canteros infectados, manguera tomada y el jugador en las esporas.
func _dirty(arena: Node, boss: Node, to: int) -> void:
	while int(boss.get("phase")) < to:
		boss.call("debug_next_phase")
		await _wait_state(boss, ["idle", "attack", "burrowed", "exposed"], 18.0)
	boss.set("_cd", 99.0)
	boss.set("_infect_t", 99.0)
	var beds: Array = boss.get("beds")
	# la lechuga más cerca del tanque (con la manguera en la mano)
	var fa: Vector2 = boss.get("tank").call("faucet")
	var li := -1
	for i in beds.size():
		if str(beds[i].get("kind")) == "lettuce" and i != int(boss.get("core_bed")):
			if li < 0 or (beds[i].call("spore_center") as Vector2).distance_to(fa) < (beds[li].call("spore_center") as Vector2).distance_to(fa):
				li = i
	boss.call("infect", li)
	await _wait(1.1)
	var p: Node2D = arena.get("player")
	var hose: Node = boss.get("hose")
	p.global_position = (boss.get("tank").call("faucet") as Vector2) + Vector2(-60, 10)
	await _wait(0.1)
	hose.call("grab", p)
	p.global_position = beds[li].call("spore_center")
	await _wait(0.2)
	_check("sucio (fase %d): esporas 0.8 y especial = chorro " % to, is_equal_approx(float(p.get("spore_mult")), 0.8) and (p.get("class_controller").get("special_override") as Callable).is_valid())


## Todo como nuevo: canteros sanos, tanque lleno, manguera en el tanque, fondo normal, especial y velocidad.
func _fresh(tag: String, arena: Node) -> void:
	if arena == null:
		_check("%s: arena carga" % tag, false)
		return
	var boss: Node = arena.get("boss")
	await _wait(0.5)
	var p: Node2D = arena.get("player")
	var beds: Array = boss.get("beds")
	_check("%s: canteros sanos" % tag, beds.size() == 6 and beds.all(func(b: Node) -> bool: return not bool(b.get("infected")) and not bool(b.get("caos"))))
	_check("%s: tanque lleno y manguera en el tanque" % tag, is_equal_approx(float(boss.get("tank").get("water")), 1.0) and boss.get("hose").get("holder") == null)
	var bd: Node = arena.get("_backdrop")
	_check("%s: fondo normal (fase 1)" % tag, int(boss.get("phase")) == 1 and not bool(boss.get("caos")) and (bd == null or float(bd.get("_mix")) == 0.0))
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	_check("%s: cámara y tiempo normales" % tag, (cam == null or cam.limit_bottom < 1500) and is_equal_approx(Engine.time_scale, 1.0))
	_check("%s: especial de la clase y velocidad normal" % tag, not (p.get("class_controller").get("special_override") as Callable).is_valid() and is_equal_approx(float(p.get("spore_mult")), 1.0))


## Task 5: ADMIN infecta los canteros (torretas de tomate, lechugas con esporas, barrido de raíces).
func _admin_checks(arena: Node, boss: Node) -> void:
	var beds: Array = boss.get("beds")
	var count := func() -> int: return beds.filter(func(b: Node) -> bool: return bool(b.get("infected"))).size()
	_check("fase 2 usa bloom_big_0 en idle", await _wait_state(boss, ["idle"], 8.0) and (str(boss.get("body").call("_sprite_name")) == "bloom_big_0" or str(boss.get("body").get("pose")) != ""))
	var most := 0
	var tt := 0.0
	while tt < 10.0:
		boss.set("_cd", 99.0)
		most = maxi(most, count.call())
		if most >= 1 and tt > 4.0:
			break
		await _wait(0.2)
		tt += 0.2
	_check("fase 2: se infectan canteros, nunca más de 2 a la vez (máx %d)" % most, most >= 1 and most <= 2)
	boss.set("_infect_t", 99.0)
	for b in beds:
		b.call("clean")
	await _wait(0.8)
	var p: Node2D = arena.get("player")
	# torreta: un tomate infectado apunta y dispara
	var ti := -1
	var li := -1
	for i in beds.size():
		if str(beds[i].get("kind")) == "tomato" and ti < 0:
			ti = i
		if str(beds[i].get("kind")) == "lettuce" and li < 0:
			li = i
	boss.call("infect", ti)
	boss.call("infect", li)
	_check("infectar: los canteros quedan infectados (y el HUD los cuenta)", bool(beds[ti].get("infected")) and bool(beds[li].get("infected")))
	p.global_position = (beds[ti].get("rect") as Rect2).get_center() + Vector2(0, 160)
	var fired := false
	var aimed := false
	tt = 0.0
	while tt < 4.0:
		boss.set("_cd", 99.0)
		if float(beds[ti].get("aim")) > 0.0:
			aimed = true
		for h in get_tree().get_nodes_in_group("boss_hazard"):
			if str(h.get("tex_name")) == "p_tomato":
				fired = true
		if fired:
			break
		await _wait(0.05)
		tt += 0.05
	_check("la torreta apunta (línea de aviso) y dispara un tomate", aimed and fired)
	# esporas: dentro de la zona frena al 80 %, al salir vuelve
	var zc: Vector2 = beds[li].call("spore_center")
	p.global_position = zc
	await _wait(0.3)
	_check("esporas: dentro frena al 80 %% (spore_mult %.2f)" % float(p.get("spore_mult")), is_equal_approx(float(p.get("spore_mult")), 0.8))
	if capture:
		# foto: la torreta apuntando (línea de aviso) y una bocanada de esporas sobre su zona
		var rz := beds[li].call("spore_radius") as Vector2
		var st := 0.0
		while st < 6.0:
			p.global_position = zc + Vector2(-rz.x * 0.45, 4.0)
			if float(beds[ti].get("aim")) > 0.25 and get_tree().get_nodes_in_group("rootkit_spore").size() > 0:
				break
			await _wait(0.05)
			st += 0.05
		await _shot("rootkit_t5_infected")
	p.global_position = zc + Vector2(0, 260)
	await _wait(0.3)
	_check("esporas: al salir vuelve a la velocidad normal", is_equal_approx(float(p.get("spore_mult")), 1.0))
	# a golpes: 6 golpes limpian un cantero
	for k in 6:
		beds[ti].call("take_hit", 3, (beds[ti].get("rect") as Rect2).get_center())
	_check("6 golpes limpian el cantero", not bool(beds[ti].get("infected")))
	# con agua: el chorro limpia el cantero de lechuga
	var hose: Node = boss.get("hose")
	var fa: Vector2 = boss.get("tank").call("faucet")
	var ri := -1
	for i in beds.size():
		if (beds[i].get("rect") as Rect2).get_center().x > 0.0 and str(beds[i].get("kind")) == "lettuce":
			ri = i
	beds[li].call("clean")
	boss.call("infect", ri)
	await _wait(1.2)
	p.global_position = fa + Vector2(-60, 10)
	await _wait(0.1)
	hose.call("grab", p)
	var rr: Rect2 = beds[ri].get("rect")
	p.global_position = Vector2(rr.get_center().x + 60.0, rr.end.y + 48.0)
	hose.call("spray", 1.5, Vector2(-0.25, -1.0))
	tt = 0.0
	var cleaned := false
	while tt < 1.5:
		if not bool(beds[ri].get("infected")):
			cleaned = true
			break
		await _wait(0.05)
		tt += 0.05
	await _wait(0.2)
	await _shot("rootkit_t5_clean")
	_check("el agua limpia un cantero infectado", cleaned)
	hose.call("drop")
	# ataques de la fase 2 (incluye el barrido de raíces)
	_check("POOL[2] incluye root_sweep", "root_sweep" in boss.get("POOL")[2])
	for a in boss.get("POOL")[2]:
		boss.set("_cd", 99.0)
		await _wait_state(boss, ["idle"], 8.0)
		var t0 := Time.get_ticks_msec()
		boss.call("start_attack", a)
		var back := await _wait_state(boss, ["idle"], 6.0)
		_check("fase 2: %s vuelve a idle (%.1f s)" % [a, (Time.get_ticks_msec() - t0) / 1000.0], back)
	for b in beds:
		b.call("clean")
	boss.set("_cd", 99.0)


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
	p2.global_position = fa + Vector2(-60, 10)  # el P2 vuelve junto al grifo (al caer, el P1 lo empuja)
	await _wait(0.05)
	hose.call("grab", p2)
	_check("coop: ahora la agarra el P2", hose.get("holder") == p2)
	GameState.setup_coop(false)



## Cooperativo en el tira y afloja: la barra no tapa los paneles de P1/P2 ni el ícono de Sudo.
func _coop_tug_checks() -> void:
	GameState.setup_coop(true, -1, 0)
	ArenaScript.boss_kind = "rootkit"
	ArenaScript.story = false
	ArenaScript.retry = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	if arena == null:
		_check("coop tira y afloja: arena carga", false)
		GameState.setup_coop(false)
		return
	var boss: Node = arena.get("boss")
	await _wait_state(boss, ["idle"], 25.0)
	_god(arena)
	await _dirty(arena, boss, 3)
	boss.call("debug_next_phase")
	var tt := 0.0
	while tt < 8.0 and boss.get("soil") == null:
		await _wait(0.1)
		tt += 0.1
	var soil: Node = boss.get("soil")
	var players: Array = arena.get("players")
	tt = 0.0
	while tt < 12.0 and boss.get("tug") == null and soil != null and is_instance_valid(soil):
		if bool(soil.get("running")):
			for i in players.size():
				(players[i] as Node2D).global_position = (soil.call("core_global") as Vector2) + Vector2(-40, 30 * i)
		await _wait(0.05)
		tt += 0.05
	var tug: Node = boss.get("tug")
	_check("coop: los dos tiran juntos", tug != null and (tug.get("players") as Array).size() == 2)
	if tug == null:
		GameState.setup_coop(false)
		return
	# fila del HUD: paneles de P1 y P2 desde y = 720 - 118; ícono de Sudo con su aro (radio ~41)
	var bar: Rect2 = (tug.get("BAR_RECT") as Rect2).grow(10.0)
	var sudo_top := float(SudoHelp.Hud.PANEL_SPOT.y) - 41.0
	_check("tira y afloja: la barra no tapa el HUD ni el ícono de Sudo (fondo %.0f)" % bar.end.y,
		bar.end.y < 720.0 - 118.0 and bar.end.y < sudo_top and bar.end.x < 1000.0 - 120.0)
	# los dos aros del QTE: separados, sin tapar el panel del P2 y con el botón de cada uno (no "p2_...")
	var qs: Array = []
	var qt := 0.0
	while qt < 4.0 and qs.size() < 2:
		qs.clear()
		for q in (tug.get("_qtes") as Dictionary).values():
			if is_instance_valid(q):
				qs.append(q)
		await _wait(0.05)
		qt += 0.05
	var qok := qs.size() == 2
	if qok:
		var c0: Vector2 = qs[0].get("center")
		var c1: Vector2 = qs[1].get("center")
		qok = c0.distance_to(c1) > 200.0 and maxf(c0.y, c1.y) + 120.0 < 720.0 - 118.0
		for q in qs:
			qok = qok and not str(q.call("_key", str(q.get("action")))).begins_with("p")
	_check("coop: un aro de QTE por jugador, separados y con su botón", qok)
	Epic.EpicAuto.v = 1
	tt = 0.0
	while tt < 10.0 and is_instance_valid(tug) and float(tug.get("bar")) < 0.45:
		await _wait(0.05)
		tt += 0.05
	await _shot("rootkit_t7_tug_coop")
	Epic.EpicAuto.v = 0
	GameState.setup_coop(false)


## Mira todos los diálogos abiertos: cuáles muestran la línea final y si habla Sudo.
func _dlg_watch() -> void:
	_dlg_on = true
	_dlg_final.clear()
	_dlg_sudo = false
	while _dlg_on:
		for n in _all_nodes(get_tree().root):
			var ls: Variant = n.get("lines")
			if n.has_signal("line_shown") and ls is Array:
				for l in ls:
					if l is Array and l.size() >= 2:
						if str(l[1]) == FINAL_LINE:
							_dlg_final[n.get_instance_id()] = true
						if str(l[0]) == "SUDO":
							_dlg_sudo = true
		await get_tree().process_frame


func _all_nodes(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all_nodes(c))
	return out


## Historia (Task 8): en el invernadero, acercarse al brote raro empieza el encuentro con ROOTKIT; al ganar se
## guarda rootkit_beaten (y NO sudo_beaten, leak_beaten ni phishing_beaten), la línea del sistema sale UNA vez,
## se vuelve al invernadero, no se vuelve a disparar y el brote ofrece la revancha; Esc en la pelea vuelve.
func _story() -> void:
	GameState.setup_coop(false)
	var saved_mode: String = GameState.mode
	GameState.mode = "story"
	GameState.story_set("rootkit_beaten", false)
	GameState.story_set("sudo_beaten", true)
	GameState.story_set("leak_beaten", true)
	GameState.story_set("phishing_beaten", true)
	var cfg: Dictionary = Interior.ROOM_BOSS.get("invernadero", {})
	var intro: Array = cfg.get("intro", [])
	_check("historia: ROOM_BOSS[invernadero] = rootkit con brote, radio 110 y vuelta en la fila 18.5",
		str(cfg.get("kind", "")) == "rootkit" and str(cfg.get("marker", "")) == "sprout"
		and is_equal_approx(float(cfg.get("trigger_radius", 0.0)), 110.0) and is_equal_approx(float(cfg.get("return_row", 0.0)), 18.5))
	_check("historia: intro y revancha son líneas del SISTEMA",
		intro.size() >= 2 and intro.all(func(l: Array) -> bool: return str(l[0]) == "SISTEMA" and str(l[1]).begins_with(">"))
		and str(cfg.get("rematch", "")).begins_with(">"))
	Dialogue.auto_choice = -1
	Interior.room_id = "invernadero"
	Interior.entry = ""
	get_tree().change_scene_to_file(INTERIOR_SCENE)
	await _wait(0.5)
	var room := await _wait_scene(INTERIOR_SCENE, 10.0)
	await _wait(0.8)
	var marker: Node2D = room.get("_stain") if room else null
	_check("historia: invernadero con el brote raro y las grietas", room != null and marker != null
		and str(room.call("boss_kind")) == "rootkit" and str(marker.get("style")) == "sprout"
		and (marker.get("sprout_at") as Vector2).length() > 40.0 and room.get_node_or_null("GrietasBrote") != null)
	if marker == null:
		_story_end(saved_mode)
		return
	# el brote está sobre un cantero (no en el camino)
	var at: Vector2 = (marker.global_position + (marker.get("sprout_at") as Vector2)) / 32.0
	var on_bed := false
	for o in Interior.Layout.DATA["rooms"]["invernadero"]["objects"]:
		if str(o[0]).begins_with("cama_") and Rect2(float(o[1]), float(o[2]), float(o[3]), float(o[4])).has_point(at):
			on_bed = true
	_check("historia: el brote está dentro del cantero más cercano", on_bed)
	var pl: Node2D = room.get("players")[0]
	pl.global_position = marker.global_position + Vector2(0, 96)
	await _wait(1.6)
	await _shot("rootkit_t8_room")
	Dialogue.auto_choice = 0
	var arena := await _wait_scene(ARENA_SCENE, 25.0)
	_check("historia: cerca del brote -> arena con ROOTKIT (story)", arena != null and ArenaScript.boss_kind == "rootkit" and ArenaScript.story)
	if arena == null:
		_story_end(saved_mode)
		return
	var boss: Node = arena.get("boss")
	_god(arena)
	await _wait_state(boss, ["idle"], 25.0)
	# 1) ganó con el final completo: el final ya mostró la línea -> la victoria NO la repite
	_dlg_watch()
	boss.set("final_line_shown", true)
	boss.call("_die")
	var back := await _wait_scene(INTERIOR_SCENE, 30.0)
	_dlg_on = false
	await _wait(1.0)
	_check("historia: al ganar vuelve al invernadero", back != null and Interior.room_id == "invernadero")
	_check("historia: guarda rootkit_beaten", bool(GameState.story_get("rootkit_beaten", false)))
	_check("historia: no toca sudo_beaten, leak_beaten ni phishing_beaten",
		GameState.story_get("sudo_beaten", null) == true and GameState.story_get("leak_beaten", null) == true
		and GameState.story_get("phishing_beaten", null) == true)
	_check("historia: si el final ya la mostró, la línea no se repite", _dlg_final.is_empty())
	_check("historia: sin líneas de Sudo", not _dlg_sudo)
	if back == null:
		_story_end(saved_mode)
		return
	# ya vencido: acercarse no vuelve a empezar la pelea; ofrece la revancha
	var pl2: Node2D = back.get("players")[0]
	var m2: Node2D = back.get("_stain")
	_check("historia: vuelve fuera del disparo (fila 18.5)", pl2.global_position.distance_to(m2.global_position) > 110.0)
	pl2.global_position = m2.global_position + Vector2(0, 96)
	await _wait(2.0)
	_check("historia: vencido, el brote no vuelve a disparar la pelea", get_tree().current_scene == back and not bool(back.get("_encounter")))
	_check("historia: junto al brote se ofrece la revancha", bool(m2.get("near")) and bool(m2.get("beaten")))
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	_release("interact")
	var arena2 := await _wait_scene(ARENA_SCENE, 15.0)
	_check("historia: revancha -> arena con ROOTKIT", arena2 != null and ArenaScript.boss_kind == "rootkit")
	if arena2 == null:
		_story_end(saved_mode)
		return
	# 2) ganó sin pasar por el final: la victoria muestra la línea (una sola vez)
	var boss2: Node = arena2.get("boss")
	_god(arena2)
	await _wait_state(boss2, ["idle"], 25.0)
	_dlg_watch()
	boss2.call("_die")
	var back2 := await _wait_scene(INTERIOR_SCENE, 30.0)
	_dlg_on = false
	_check("historia: sin el final, la victoria muestra la línea del sistema una vez (%d)" % _dlg_final.size(), back2 != null and _dlg_final.size() == 1)
	if back2 == null:
		_story_end(saved_mode)
		return
	# 3) Esc desde la pelea de la historia vuelve al invernadero
	await _wait(1.0)
	var pl3: Node2D = back2.get("players")[0]
	pl3.global_position = (back2.get("_stain") as Node2D).global_position + Vector2(0, 96)
	await _wait(2.0)
	var ev3 := InputEventAction.new()
	ev3.action = "interact"
	ev3.pressed = true
	Input.parse_input_event(ev3)
	_release("interact")
	var arena3 := await _wait_scene(ARENA_SCENE, 15.0)
	var got3 := arena3 != null and ArenaScript.boss_kind == "rootkit"
	if arena3:
		await _wait(1.0)
		var esc := InputEventAction.new()
		esc.action = "back"
		esc.pressed = true
		Input.parse_input_event(esc)
		_release("back")
	var back3: Node = null
	if arena3:
		back3 = await _wait_scene(INTERIOR_SCENE, 10.0)
	_check("historia: Esc en la pelea vuelve al invernadero", got3 and back3 != null and Interior.room_id == "invernadero")
	_story_end(saved_mode)


func _release(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)


func _story_end(mode: String) -> void:
	_dlg_on = false
	Dialogue.auto_choice = 0
	GameState.mode = mode


func _music_is(arena: Node, file: String) -> bool:
	var mus: Variant = arena.get("_music")
	return mus is AudioStreamPlayer and is_instance_valid(mus) and (mus as AudioStreamPlayer).stream != null 		and (mus as AudioStreamPlayer).stream.resource_path.ends_with(file)

func _finish() -> void:
	var ok := _res.count(true)
	print("RESULTADO %d/%d" % [ok, _res.size()])
	SaveGuard.give_back(_guard)
	get_tree().quit()
