extends Node
## Captura corta de MEMORY LEAK peleando solo (para revisar la animación). Uso:
## xvfb-run godot --path . res://ztest/leak_anim_test.tscn -- [segundos]
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
var _frame := 0
var _cap := 0
var _on := false
var _boss: Node = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ztest/frames_anim/"))
	GameState.setup_coop(false)
	GameState.mode = "story"
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


func _process(_d: float) -> void:
	_frame += 1
	if _on and _frame % 2 == 0:
		var img := get_viewport().get_texture().get_image()
		if img and _boss and is_instance_valid(_boss) and _cap % 10 < 4:
			var sp: Vector2 = (_boss as Node2D).get_global_transform_with_canvas().origin
			var r := Rect2i(int(sp.x) - 120, int(sp.y) - 230, 240, 260).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			if r.size.x > 10 and r.size.y > 10:
				img.get_region(r).save_png("res://ztest/frames_anim/z_%05d.png" % _cap)
		if img:
			img.resize(640, 360)
			img.save_jpg("res://ztest/frames_anim/f_%05d.jpg" % _cap, 0.85)
			_cap += 1


func _run() -> void:
	var secs := 25.0
	for a in OS.get_cmdline_user_args():
		if str(a).is_valid_float():
			secs = float(a)
	ArenaScript.retry = true
	ArenaScript.boss_kind = "leak"
	ArenaScript.story = true
	get_tree().change_scene_to_file("res://scenes/combat/boss_test.tscn")
	await get_tree().create_timer(1.0).timeout
	var arena := get_tree().current_scene
	var boss: Node = arena.get("boss")
	while str(boss.get("state")) not in ["idle", "attack"]:
		await get_tree().create_timer(0.2).timeout
	for p in arena.get("players"):
		p.set("invulnerable", true)
	_boss = boss
	_on = true
	var t := 0.0
	while t < secs:
		# el jugador se mueve en círculo y a veces le pega
		for p in arena.get("players"):
			var c: Vector2 = boss.get("global_position")
			(p as Node2D).global_position = c + Vector2(cos(t * 0.8), sin(t * 0.8) * 0.6) * 190.0
		if fmod(t, 3.0) < 0.1:
			boss.call("take_hit", 1, boss.get("global_position") + Vector2(0, 40))
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	print("frames ", _cap)
	get_tree().quit()
