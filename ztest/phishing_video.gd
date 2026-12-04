extends Node
## Video de PHISHING (Historia): graba una pelea completa con un "jugador guiado" desde el disparo en lab_bio:
## 3 fases (tanque, vidrio roto e inundación, ballena a oscuras), peceras, señuelos y anzuelo, el final dentro
## de la ballena (órgano, choque de mandíbulas, AYUDA, Sudo) y la vuelta a lab_bio.
## Uso con sonido (recomendado): godot --path . --write-movie <salida.avi> --fixed-fps 30 res://ztest/phishing_video.tscn
##   (Movie Maker graba imagen y audio del juego; luego ffmpeg -i salida.avi -c:v libx264 -c:a aac salida.mp4)
## Sin sonido: godot --path . res://ztest/phishing_video.tscn   (cuadros en ztest/frames_phishing_video/, 20 por segundo)
##   y ffmpeg -framerate 20 -i ztest/frames_phishing_video/f_%05d.jpg -c:v libx264 -pix_fmt yuv420p salida.mp4
## Guarda y devuelve el progreso del jugador (historia, jefes vencidos) como estaba.
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const INTERIOR_SCENE := "res://scenes/story/fcvt_interior.tscn"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
const OUT := "res://ztest/frames_phishing_video/"
var _frame := 0
var _cap := 0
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


func _process(_d: float) -> void:
	_frame += 1
	if not _movie and _frame % 3 == 0:
		var img := get_viewport().get_texture().get_image()
		if img:
			img.resize(960, 540)
			img.save_jpg(OUT + "f_%05d.jpg" % _cap, 0.85)
			_cap += 1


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


func _run() -> void:
	var saved_story: Dictionary = GameState.story.duplicate(true)
	var saved_defeated: Dictionary = GameState.bosses_defeated.duplicate(true)
	var saved_last: String = GameState.last_won
	var saved_mode: String = GameState.mode
	GameState.mode = "story"
	GameState.story_set("phishing_beaten", false)
	Dialogue.auto_choice = 0
	Epic.EpicAuto.v = 1
	# 1) lab_bio: el jugador camina hasta el tanque
	Interior.room_id = "lab_bio"
	Interior.entry = ""
	get_tree().change_scene_to_file(INTERIOR_SCENE)
	await _wait(0.4)
	var lab := await _wait_scene(INTERIOR_SCENE, 10.0)
	await _wait(1.2)
	var pl: Node2D = lab.get("players")[0]
	var marker: Node2D = lab.get("_stain")
	await _walk(pl, marker.global_position + Vector2(0, 100), 2.5)
	var arena := await _wait_scene(ARENA_SCENE, 30.0)
	if arena == null:
		_end(saved_story, saved_defeated, saved_last, saved_mode)
		return
	var boss: Node = arena.get("boss")
	pl = arena.get("players")[0]
	for p in arena.get("players"):
		p.set("invulnerable", true)
	var t := 0.0
	while t < 30.0 and str(boss.get("state")) in ["intro"]:
		await _wait(0.2)
		t += 0.2
	await _wait(0.8)
	# 2) fase 1: el tanque. Golpes cuando asoma, una pecera y un señuelo falso
	var tank_front := (boss as Node2D).global_position + Vector2(-70, 60)
	await _walk(pl, tank_front, 1.0)
	var aqs: Array = boss.get("aquariums")
	t = 0.0
	var aq_done := false
	var lure_done := false
	while int(boss.get("phase")) == 1 and t < 40.0:
		if t > 5.0 and not aq_done:
			aq_done = true
			await _walk(pl, (aqs[0] as Node2D).global_position + Vector2(40, 40), 1.0)
			_hit(pl, aqs[0], 1, (aqs[0] as Node2D).global_position)
			await _wait(0.4)
			await _walk(pl, tank_front, 0.8)
		if t > 11.0 and not lure_done:
			lure_done = true
			boss.call("spawn_lures", 1, 1)
			await _wait(0.8)
			for l in get_tree().get_nodes_in_group("phishing_lure"):
				if bool(l.get("fake")):
					await _walk(pl, (l as Node2D).global_position + Vector2(0, -10), 0.8)
					break
			await _wait(1.6)
			await _walk(pl, tank_front, 0.8)
		if bool(boss.get("emerged")) and str(boss.get("state")) in ["idle", "attack", "dazed", "stunned"]:
			_hit(pl, boss, 4, (boss as Node2D).global_position)
		await _wait(0.7)
		t += 0.7
	# 3) fase 2: vidrio roto, la sala se inunda; golpes al pez nadando, otra pecera
	t = 0.0
	while str(boss.get("state")) == "transition" and t < 20.0:
		await _wait(0.2)
		t += 0.2
	t = 0.0
	aq_done = false
	while int(boss.get("phase")) == 2 and t < 45.0:
		var bp := (boss as Node2D).global_position
		if t > 7.0 and not aq_done:
			aq_done = true
			await _walk(pl, (aqs[1] as Node2D).global_position + Vector2(-40, 40), 1.0)
			_hit(pl, aqs[1], 1, (aqs[1] as Node2D).global_position)
			await _wait(0.4)
		elif str(boss.get("state")) in ["idle", "dazed", "stunned", "attack"]:
			var side := -1.0 if pl.global_position.x < bp.x else 1.0
			await _walk(pl, bp + Vector2(side * 95.0, 10.0), 0.35)
			_hit(pl, boss, 3, bp)
		await _wait(0.5)
		t += 0.85
	# 4) fase 3: la ballena a oscuras; se aleja, mira un par de ataques y le pega hasta que lo traga
	t = 0.0
	while str(boss.get("state")) == "transition" and t < 25.0:
		await _wait(0.2)
		t += 0.2
	await _wait(5.0)
	aqs[0].set("charge", 1.0)
	await _walk(pl, (aqs[0] as Node2D).global_position + Vector2(40, 40), 1.2)
	_hit(pl, aqs[0], 1, (aqs[0] as Node2D).global_position)
	t = 0.0
	while str(boss.get("state")) != "final" and t < 40.0:
		var bp3 := (boss as Node2D).global_position
		if str(boss.get("state")) in ["idle", "dazed", "attack", "stunned"]:
			var side3 := -1.0 if pl.global_position.x < bp3.x else 1.0
			await _walk(pl, bp3 + Vector2(side3 * 170.0, 20.0), 0.4)
			_hit(pl, boss, 4, bp3)
		await _wait(0.5)
		t += 0.9
	# 5) final: dentro de la ballena rompe el órgano; QTE y Sudo solos (EpicAuto)
	t = 0.0
	while boss.get("interior") == null and t < 6.0:
		await _wait(0.2)
		t += 0.2
	await _wait(1.5)
	var wi: Node = boss.get("interior")
	if wi:
		var organ: Node2D = wi.get("organ")
		await _walk(pl, organ.global_position + Vector2(-80, 30), 1.2)
		for i in 11:
			if not is_instance_valid(organ) or bool(organ.get("broken")):
				break
			_hit(pl, organ, 3, organ.global_position)
			await _wait(0.45)
	var back := await _wait_scene(INTERIOR_SCENE, 60.0)
	if back:
		await _wait(3.5)
	_end(saved_story, saved_defeated, saved_last, saved_mode)


func _end(st: Dictionary, defeated: Dictionary, last: String, mode: String) -> void:
	Epic.EpicAuto.v = 0
	GameState.story = st
	GameState.bosses_defeated = defeated
	GameState.last_won = last
	GameState.mode = mode
	GameState.save_progress()
	print("VIDEO cuadros=%d" % _cap)
	get_tree().quit()
