extends Node
## PHISHING (Historia, boss 2): bot de pruebas. Por ahora (Task 2) solo el esqueleto: la arena carga,
## presentación -> idle, HUD propio, nombres de fase, daño, mordida, cambio de fase y muerte.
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
	_check("presentación -> idle", await _wait_state(boss, ["idle"], 25.0))
	var hud: Node = arena.get("_boss_hud")
	_check("HUD = Phishing", hud is BossHud.Phishing)
	_check("HUD con nombres de fase", hud != null and str(hud.get("phase_names")[2]) == "WHALING")
	_check("phase_title(2) == WHALING", str(boss.call("phase_title", 2)) == "WHALING")
	_check("phase_title(0..1)", str(boss.call("phase_title", 0)) == "PHISHING" and str(boss.call("phase_title", 1)) == "SPEAR PHISHING")
	_check("accent = 4fe3f0", (boss.call("accent") as Color).is_equal_approx(Color("4fe3f0")))
	# --- daño
	boss.call("pause_ai")
	boss.set("state", "idle")
	boss.set("_cd", 99.0)
	var h0 := int(boss.get("hp"))
	boss.call("take_hit", 10, boss.global_position + Vector2(80, 0))
	_check("take_hit(10) baja 10 de vida", int(boss.get("hp")) == h0 - 10)
	# --- mordida: ataca y vuelve a idle
	await _wait_state(boss, ["idle"], 3.0)
	boss.call("start_attack", "bite")
	_check("mordida empieza", str(boss.get("state")) == "attack")
	_check("mordida termina y vuelve a idle", await _wait_state(boss, ["idle"], 5.0))
	# --- cambio de fase
	var phases: Array = []
	boss.connect("phase_changed", func(p: int, title: String) -> void: phases.append([p, title]))
	boss.call("debug_next_phase")
	_check("F2 -> fase 2 SPEAR PHISHING", int(boss.get("phase")) == 2 and phases.size() == 1 and phases[0][1] == "SPEAR PHISHING")
	_check("después del cambio de fase vuelve a pelear", await _wait_state(boss, ["idle", "attack"], 6.0))
	boss.set("_cd", 99.0)
	await _wait_state(boss, ["idle"], 5.0)
	boss.call("take_hit", int(boss.get("hp")) - int(int(boss.get("MAX_HP")) * float(boss.get("PHASE_AT")[1])) + 1, boss.global_position)
	_check("baja del umbral -> fase 3 WHALING", int(boss.get("phase")) == 3 and phases.size() == 2 and phases[1][1] == "WHALING")
	await _wait_state(boss, ["idle", "attack"], 6.0)
	# --- muerte: emite defeated (sin la pantalla de victoria, que guardaría la partida)
	var won := [false]
	arena.call("_lock_player", true)
	boss.disconnect("defeated", Callable(arena, "_on_victory"))
	boss.connect("defeated", func() -> void: won[0] = true)
	boss.set("state", "idle")
	boss.call("take_hit", int(boss.get("hp")) + 5, boss.global_position)
	_check("vida a 0 -> defeated", won[0] and str(boss.get("state")) == "dead" and int(boss.get("hp")) == 0)
	_finish()


func _finish() -> void:
	var ok := _res.count(true)
	print("RESULTADO %d/%d" % [ok, _res.size()])
	get_tree().quit()
