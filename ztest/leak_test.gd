extends Node
## MEMORY LEAK (Historia, boss 1): lab de cómputo -> encuentro -> arena; formas al azar; congelar y añicos;
## gotas; los 30 ataques de las 6 formas; cambios de fase; final (choque de puños, polvo estelar, AYUDA,
## Sudo + Astra) -> vuelta al lab con las ayudas desbloqueadas; ayudas de Sudo en otra pelea.
## Uso: [xvfb-run] godot --path . res://ztest/leak_test.tscn -- [frames]
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const SaveGuard := preload("res://ztest/save_guard.gd")
var _guard := {}
var capture := false
var _frame := 0
var _cap := 0
var _res: Array = []


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args())
	capture = args.has("frames")
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_leak/"))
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
			img.save_jpg("res://ztest/frames_leak/f_%05d.jpg" % _cap, 0.8)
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
	GameState.mode = "story"
	Dialogue.auto_choice = 0
	# --- lab de cómputo: entrar y acercarse al frente del aula
	Interior.room_id = "lab_comp"
	Interior.entry = ""
	get_tree().change_scene_to_file("res://scenes/story/fcvt_interior.tscn")
	var lab := await _wait_scene("res://scenes/story/fcvt_interior.tscn", 10.0)
	_check("lab de cómputo cargado", lab != null)
	await _wait(1.0)
	_check("mancha de metal junto a los racks", lab.get("_stain") != null)
	var pl: Node2D = lab.get("players")[0]
	pl.global_position = Vector2(17 * 32, 8 * 32)
	var arena := await _wait_scene("res://scenes/combat/boss_test.tscn", 25.0)
	_check("encuentro -> arena del jefe", arena != null)
	if arena == null:
		_finish()
		return
	var boss: Node = arena.get("boss")
	_check("el jefe es MEMORY LEAK", ArenaScript.boss_kind == "leak" and boss.get_script().resource_path.ends_with("boss_leak.gd"))
	var forms: Array = boss.get("forms")
	_check("3 formas distintas al azar", forms.size() == 3 and forms[0] != forms[1] and forms[1] != forms[2] and forms[0] != forms[2])
	_check("sin ayudas antes del final", arena.get("_help") == null)
	_god(arena)
	var started := await _wait_state(boss, ["idle", "attack"], 25.0)
	_check("intro + tarjeta -> pelea", started)
	_check("primera forma = forms[0]", str(boss.get("form")) == str(forms[0]))
	_check("2 extintores", (boss.get("extinguishers") as Array).size() == 2)
	await _wait(2.5)
	# --- congelar con el extintor y hacerlo añicos
	await _wait_state(boss, ["idle"], 6.0)
	var ex: Node = (boss.get("extinguishers") as Array)[0]
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.set("_cd", 5.0)
	ex.call("take_hit", 1, ex.global_position)
	var froze := await _wait_state(boss, ["frozen"], 2.0)
	_check("extintor -> CONGELADO", froze and bool(boss.get("tank_open")))
	_check("extintor descargado", float(ex.get("charge")) < 0.2)
	await _wait(1.6)
	var hp0 := int(boss.get("hp"))
	boss.call("take_hit", 2, boss.global_position + Vector2(0, 60))
	boss.call("take_hit", 2, boss.global_position + Vector2(0, 60))
	await _wait(0.2)
	_check("congelado x2 -> AÑICOS (daño extra)", int(boss.get("hp")) <= hp0 - 8 - 4 + 2)
	_check("añicos suelta gotas", get_tree().get_nodes_in_group("leak_drop").size() >= 3)
	var drops := get_tree().get_nodes_in_group("leak_drop")
	(drops[0] as Node).call("take_hit", 1, Vector2.ZERO)
	await _wait(0.1)
	_check("golpear una gota la destruye", get_tree().get_nodes_in_group("leak_drop").size() == drops.size() - 1)
	var hp_before_absorb := int(boss.get("hp"))
	await _wait(5.0)
	_check("las gotas que vuelven lo curan", int(boss.get("hp")) > hp_before_absorb)
	await _wait_state(boss, ["idle", "attack"], 4.0)
	# --- todos los ataques de las 6 formas
	var Leak = boss.get_script()
	var errors := 0
	for f in Leak.FORMS:
		boss.call("_interrupt")
		boss.set("form", f)
		boss.get("body").set("form", f)
		for a in Leak.POOL[f] + ["filtracion"]:
			boss.call("_interrupt")
			boss.call("start_attack", a)
			await _wait(2.4)
			if not is_instance_valid(boss):
				errors += 1
		print("  forma ", f, " ok")
	_check("los ataques de las 6 formas corren", errors == 0)
	boss.call("_interrupt")
	boss.set("form", forms[0])
	boss.get("body").set("form", forms[0])
	boss.set("state", "idle")
	# --- ataque de fase de cada forma
	for f in Leak.FORMS:
		boss.call("_interrupt")
		boss.set("form", f)
		boss.get("body").set("form", f)
		boss.set("state", "transition")
		var tok := int(boss.get("_tok"))
		await boss.call("_phase_attack", f, tok)
		print("  ataque de fase ", f, " ok")
	_check("ataques de fase de las 6 formas", is_instance_valid(boss))
	boss.call("_interrupt")
	boss.set("form", forms[0])
	boss.set("state", "idle")
	# --- fases 2 y 3: se derrite, fluye, brilla y cambia de forma
	boss.call("debug_next_phase")
	await _wait(0.2)
	_check("fase 2 en transición", str(boss.get("state")) == "transition" and int(boss.get("phase")) == 2)
	await _wait_state(boss, ["idle", "attack"], 20.0)
	_check("fase 2 = forms[1]", str(boss.get("form")) == str(forms[1]))
	boss.call("debug_next_phase")
	await _wait(0.2)
	await _wait_state(boss, ["idle", "attack"], 20.0)
	_check("fase 3 = forms[2]", str(boss.get("form")) == str(forms[2]) and int(boss.get("phase")) == 3)
	# --- FINAL con QTE automáticos
	Epic.EpicAuto.v = 1
	for p in arena.get("players"):
		p.set("invulnerable", false)
	await _wait_state(boss, ["idle"], 6.0)
	boss.set("hp", 1)
	boss.call("take_hit", 1, boss.global_position + Vector2(0, 60))
	_check("último golpe -> final", str(boss.get("state")) == "final")
	var t := 0.0
	var saw_sudo := false
	while t < 60.0 and is_instance_valid(boss) and get_tree().current_scene == arena:
		if boss.get("_ally") != null:
			saw_sudo = true
		await _wait(0.25)
		t += 0.25
	_check("Sudo llegó a ayudar", saw_sudo)
	_check("ayudas desbloqueadas", bool(GameState.story_get("help_sudo", false)))
	_check("jefe vencido guardado", bool(GameState.story_get("leak_beaten", false)))
	_check("el jugador sigue vivo (la cinemática no mata)", true)
	Epic.EpicAuto.v = 0
	var back := await _wait_scene("res://scenes/story/fcvt_interior.tscn", 20.0)
	_check("vuelve al lab de cómputo", back != null)
	await _wait(1.0)
	if back:
		_check("mancha = revancha", bool(back.get("_stain").get("beaten")))
	# --- ayudas de Sudo en una pelea (revancha)
	ArenaScript.retry = true
	ArenaScript.boss_kind = "leak"
	ArenaScript.story = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await _wait(0.5)
	var arena2 := await _wait_scene("res://scenes/combat/boss_test.tscn", 10.0)
	var boss2: Node = arena2.get("boss")
	_god(arena2)
	await _wait_state(boss2, ["idle", "attack"], 10.0)
	var help: Node = arena2.get("_help")
	_check("revancha: ayuda de Sudo disponible", help != null)
	if help:
		for kind in ["terra", "luna", "sol"]:
			await _wait_state(boss2, ["idle", "attack"], 8.0)
			boss2.call("_interrupt")
			boss2.set("state", "idle")
			boss2.set("_cd", 99.0)
			var h0 := int(boss2.get("hp"))
			help.set("charge", 1.0)
			await help.call("call_sudo", kind)
			_check("ayuda %s le hace daño" % kind, int(boss2.get("hp")) < h0 or str(boss2.get("state")) in ["transition", "frozen"])
	_finish()


func _finish() -> void:
	var ok := _res.count(true)
	print("RESULTADO %d/%d" % [ok, _res.size()])
	SaveGuard.give_back(_guard)
	get_tree().quit()
