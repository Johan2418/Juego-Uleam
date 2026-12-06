extends Node
## Video de ROOTKIT (Historia): graba una pelea completa con un "jugador guiado" desde el invernadero:
## la intro del SISTEMA, fase 1 (la tierra delata al núcleo, sale el brote, la manguera y el agua lo exponen),
## fase 2 (canteros infectados, tomates que disparan, esporas, limpiar un cantero), fase 3 (forma ROOT,
## lluvia de vidrio, drenaje con chorros, escudo), el final (zambullida, persecución, tira y afloja, arrancado
## e "Integridad del sistema restaurada.") y la vuelta al invernadero con "ROOTKIT derrotado".
## Uso con sonido (recomendado): godot --path . --write-movie <salida.avi> --fixed-fps 30 res://ztest/rootkit_video.tscn
##   (Movie Maker graba imagen y audio del juego; luego ffmpeg -i salida.avi -c:v libx264 -c:a aac salida.mp4)
## Sin sonido: godot --path . res://ztest/rootkit_video.tscn   (cuadros en ztest/frames_rootkit_video/, 20 por segundo)
## Usa save_guard: el progreso del jugador queda byte a byte como estaba.
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const SaveGuard := preload("res://ztest/save_guard.gd")
const INTERIOR_SCENE := "res://scenes/story/fcvt_interior.tscn"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
const OUT := "res://ztest/frames_rootkit_video/"
## Cuánto queda cada línea de diálogo en pantalla, ya escrita (para que se pueda leer en el video).
const READ_TIME := 1.7
var _frame := 0
var _cap := 0
var _guard := {}
var _players: Array = []   ## jugadores de la arena: se mantienen con vida (el video no debe mostrar la derrota)
var _read := {}            ## id del diálogo -> [línea, segundos ya escrita]
## Movie Maker (--write-movie) ya graba la pantalla y el audio: no hace falta guardar cuadros.
var _movie := OS.has_feature("movie") or OS.get_cmdline_args().has("--write-movie")


func _ready() -> void:
	if not _movie:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	GameState.setup_coop(false)
	Engine.max_fps = 60
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


func _process(d: float) -> void:
	_frame += 1
	if not _movie and _frame % 3 == 0:
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(960, 540)
			img.save_jpg(OUT + "f_%05d.jpg" % _cap, 0.85)
			_cap += 1
	_pace_dialogues(d)
	for p in _players:
		if is_instance_valid(p):
			p.set("invulnerable", true)
			p.set("hp", 10)        # MAX_HP del jugador


## Avanza los diálogos a ritmo de lectura (Dialogue.auto_choice los pasaría cada 0.25 s).
func _pace_dialogues(d: float) -> void:
	for n in _all(get_tree().root):
		if not (n.has_signal("line_shown") and n.get("lines") is Array) or bool(n.get("_closing")):
			continue
		var i := int(n.get("_i"))
		var lines: Array = n.get("lines")
		if i >= lines.size():
			continue
		var key: int = n.get_instance_id()
		var full: bool = float(n.get("_shown")) >= float(str(n.call("_text", i)).length())
		if not _read.has(key) or int(_read[key][0]) != i:
			_read[key] = [i, 0.0]
		if full:
			_read[key][1] = float(_read[key][1]) + d
			if float(_read[key][1]) >= READ_TIME:
				n.call("_next")


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out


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
		await _wait(0.1)
		t += 0.1
	return false


func _walk(p: Node2D, to: Vector2, time: float) -> void:
	var tw := p.create_tween()
	tw.tween_property(p, "global_position", to, time).set_trans(Tween.TRANS_SINE)
	var d := to - p.global_position
	if p.has_method("_update_facing") and d.length() > 1.0:
		p.call("_update_facing", d.normalized())
	await tw.finished


## Golpe del jugador guiado: animación de ataque y daño al jefe (o a lo que esté golpeando).
func _hit(p: Node2D, target: Node, dmg: int, at: Vector2) -> void:
	Epic.act(p, "attack", at - p.global_position)
	if is_instance_valid(target):
		target.call("take_hit", dmg, p.global_position)


## Cantero más cercano al grifo del tanque (al alcance de la manguera).
func _bed_near_tank(boss: Node) -> int:
	var fa: Vector2 = boss.get("tank").call("faucet")
	var beds: Array = boss.get("beds")
	var best := 0
	for i in beds.size():
		if (beds[i].get("rect") as Rect2).get_center().distance_to(fa) < (beds[best].get("rect") as Rect2).get_center().distance_to(fa):
			best = i
	return best


## Riega el cantero del núcleo hasta exponerlo y le pega al núcleo mientras está afuera.
func _water_and_hit(p: Node2D, boss: Node, dmg: int, rounds: int, stop_phase: int) -> void:
	var hose: Node = boss.get("hose")
	for r in rounds:
		if not is_instance_valid(boss) or int(boss.get("phase")) >= stop_phase or str(boss.get("state")) == "final":
			return
		await _wait_state(boss, ["idle", "burrowed"], 6.0)
		var bed: Node = boss.get("beds")[int(boss.get("core_bed"))]
		var spot: Vector2 = (bed.get("rect") as Rect2).get_center()
		var fa: Vector2 = boss.get("tank").call("faucet")
		if hose.get("holder") != p:
			await _walk(p, fa + Vector2(-60, 10), 0.8)
			hose.call("grab", p)
			await _wait(0.2)
		var side := 1.0 if spot.x < fa.x else -1.0
		var stand := spot + Vector2(side * 110.0, 40.0)
		if stand.distance_to(fa) > float(hose.get("MAX_LEN")) - 20.0:
			stand = fa + (stand - fa).limit_length(float(hose.get("MAX_LEN")) - 20.0)
		await _walk(p, stand, 0.7)
		hose.call("spray", 0.9, (spot - p.global_position).normalized())
		await _wait(1.0)
		var t := 0.0
		while t < 3.5 and is_instance_valid(boss) and boss.get("core") != null and bool(boss.get("core").get("exposed")):
			var cp: Vector2 = boss.call("_core")
			await _walk(p, cp + Vector2(-70.0 * side, 20.0), 0.25)
			_hit(p, boss, dmg, cp)
			if str(boss.get("state")) == "final" or int(boss.get("phase")) >= stop_phase:
				return
			await _wait(0.45)
			t += 0.7
		await _wait(0.4)


func _run() -> void:
	_guard = SaveGuard.take()
	GameState.mode = "story"
	GameState.story_set("rootkit_beaten", false)
	Dialogue.auto_choice = -1
	Epic.EpicAuto.v = 1
	# 1) invernadero: el jugador camina hacia el brote raro; intro del SISTEMA
	Interior.room_id = "invernadero"
	Interior.entry = ""
	get_tree().change_scene_to_file(INTERIOR_SCENE)
	await _wait(0.4)
	var room := await _wait_scene(INTERIOR_SCENE, 10.0)
	await _wait(1.5)
	var pl: Node2D = room.get("players")[0]
	var marker: Node2D = room.get("_stain")
	await _walk(pl, marker.global_position + Vector2(0, 100), 2.5)
	var arena := await _wait_scene(ARENA_SCENE, 40.0)
	if arena == null:
		_end()
		return
	var boss: Node = arena.get("boss")
	pl = arena.get("players")[0]
	_players = arena.get("players")
	await _wait_state(boss, ["idle"], 30.0)
	await _wait(0.6)
	# 2) fase 1: la tierra delata al núcleo (cambia de cantero), sale el brote, golpes; manguera y agua
	var near := _bed_near_tank(boss)
	if int(boss.get("core_bed")) == near:
		near = (near + 3) % (boss.get("beds") as Array).size()
		boss.call("move_core", near)
		await _wait_state(boss, ["idle"], 8.0)
		near = _bed_near_tank(boss)
	boss.call("move_core", near)
	await _wait(1.2)
	await _wait_state(boss, ["idle"], 8.0)
	await _walk(pl, (boss as Node2D).global_position + Vector2(-90, 30), 0.9)
	for k in 3:
		_hit(pl, boss, 2, (boss as Node2D).global_position)
		await _wait(0.45)
	await _water_and_hit(pl, boss, 8, 8, 2)
	# 3) fase 2: canteros infectados (tomates que disparan, lechugas con esporas), limpiar uno con agua
	await _wait_state(boss, ["idle", "attack", "burrowed", "exposed"], 18.0)
	var beds: Array = boss.get("beds")
	for i in beds.size():
		if not bool(beds[i].get("infected")) and i != int(boss.get("core_bed")):
			boss.call("infect", i)
			if (boss as Node).call("infected_count") >= 2:
				break
	await _wait(4.0)        # las torretas apuntan y disparan; las esporas flotan
	var hose: Node = boss.get("hose")
	for i in beds.size():
		if bool(beds[i].get("infected")):
			var rr: Rect2 = beds[i].get("rect")
			var fa: Vector2 = boss.get("tank").call("faucet")
			if hose.get("holder") != pl:
				await _walk(pl, fa + Vector2(-60, 10), 0.8)
				hose.call("grab", pl)
			var stand := Vector2(rr.get_center().x + 60.0, rr.end.y + 48.0)
			if stand.distance_to(fa) > float(hose.get("MAX_LEN")) - 20.0:
				continue
			await _walk(pl, stand, 0.9)
			hose.call("spray", 1.5, (rr.get_center() - stand).normalized())
			await _wait(1.8)
			break
	await _water_and_hit(pl, boss, 8, 10, 3)
	# 4) fase 3: forma ROOT; lluvia de vidrio, drenaje con chorros, escudo
	await _wait_state(boss, ["idle", "attack", "burrowed", "exposed"], 25.0)
	boss.set("_cd", 99.0)
	await _wait(1.0)
	boss.call("start_attack", "glass_rain")
	await _wait_state(boss, ["idle", "exposed"], 8.0)
	await _wait(0.6)
	for i in beds.size():
		if not bool(beds[i].get("infected")) and i != int(boss.get("core_bed")) and int(boss.call("infected_count")) < 3:
			boss.call("infect", i)
	await _wait(1.0)
	boss.call("start_attack", "drain")
	await _wait(2.6)
	# el escudo: con 3 canteros infectados los golpes rebotan
	await _wait_state(boss, ["idle", "exposed"], 6.0)
	if boss.get("core") != null:
		var cp: Vector2 = boss.call("_core")
		await _walk(pl, cp + Vector2(-80, 20), 0.5)
		for k in 2:
			_hit(pl, boss, 4, cp)
			await _wait(0.5)
	for b in beds:
		if bool(b.get("infected")):
			b.call("clean")
			await _wait(0.35)
	boss.set("_cd", 1.5)
	# dos rondas de agua y golpes con el escudo ya bajo; después el golpe de gracia (como rootkit_test)
	await _water_and_hit(pl, boss, 10, 2, 99)
	if str(boss.get("state")) != "final":
		await _wait_state(boss, ["idle", "burrowed", "exposed"], 6.0)
		var cg: Vector2 = boss.call("_core") if boss.get("core") != null else (boss as Node2D).global_position
		await _walk(pl, cg + Vector2(-80, 20), 0.5)
		_hit(pl, boss, (int(boss.get("hp")) + 5) * 4, cg)
	var t := 0.0
	# 5) final: zambullida, persecución (el jugador corre detrás del núcleo), tira y afloja, arrancado
	t = 0.0
	while t < 15.0 and boss.get("soil") == null:
		await _wait(0.2)
		t += 0.2
	await _wait(1.5)
	t = 0.0
	while t < 40.0 and boss.get("tug") == null:
		var soil: Node = boss.get("soil")
		if soil != null and is_instance_valid(soil) and bool(soil.get("running")):
			var cg: Vector2 = soil.call("core_global")
			var d := cg - pl.global_position
			await _walk(pl, pl.global_position + d.limit_length(70.0) if d.length() > 80.0 else cg + Vector2(-40, 0), 0.25)
		else:
			await _wait(0.2)
		t += 0.25
	var back := await _wait_scene(INTERIOR_SCENE, 90.0)
	if back:
		await _wait(4.0)
	_end()


func _end() -> void:
	Epic.EpicAuto.v = 0
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	print("VIDEO cuadros=%d" % _cap)
	get_tree().quit()
