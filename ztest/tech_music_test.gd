extends Node
## TECNOLOGÍA music (tools/tech_music.py): every stream loads, each boss starts on <kind>_p1 with its
## MUSIC_INTRO loop point, switches to <kind>_p2 at the overdrive (and plays its roar), plays <kind>_win at
## victory, and the expo hub plays tech_hub.ogg in a loop. No write to user://progress.cfg.
## Usage: godot --headless --path . res://ztest/tech_music_test.tscn
const SaveGuard := preload("res://ztest/save_guard.gd")
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")
const ARENA := "res://scenes/combat/boss_test.tscn"
const HUB := "res://scenes/tech/tech_hub.tscn"
const DIR := "res://assets/audio/bosses/"
const Dialogue := preload("res://scripts/story/dialogue.gd")
var _res: Array = []
var _guard: Dictionary = {}


func _ready() -> void:
	_guard = SaveGuard.take()
	GameState.setup_coop(false)
	Dialogue.auto_choice = 0   # the overdrive lines advance on their own
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()


func _check(n: String, ok: bool) -> void:
	_res.append(ok)
	print(("PASS " if ok else "FAIL ") + n)


func _wait_scene(path: String, limit: float = 15.0) -> Node:
	var t := 0.0
	while t < limit:
		var cs := get_tree().current_scene
		if cs and cs.scene_file_path == path and cs.is_node_ready():
			return cs
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	return null


func _save_bytes() -> PackedByteArray:
	if not FileAccess.file_exists(GameState.PROGRESS_PATH):
		return "<none>".to_utf8_buffer()
	return FileAccess.get_file_as_bytes(GameState.PROGRESS_PATH)


## Paths of every stream an AudioStreamPlayer under `n` is playing.
func _playing(n: Node) -> Array:
	var out: Array = []
	for p in n.find_children("*", "AudioStreamPlayer", true, false):
		var ap := p as AudioStreamPlayer
		if ap.stream and ap.playing:
			out.append(ap.stream.resource_path)
	return out


func _has(list: Array, suffix: String) -> bool:
	return list.any(func(s: String) -> bool: return s.ends_with(suffix))


func _run() -> void:
	GameState.mode = "tecnologia"
	GameState.tech_reset()
	var before := _save_bytes()
	for kind in TechData.ORDER:
		var ok := true
		for part in ["p1", "p2", "win", "roar"]:
			var path: String = DIR + "%s_%s.ogg" % [kind, part]
			ok = ok and ResourceLoader.exists(path) and load(path) is AudioStream
		_check("%s: p1, p2, win and roar load" % kind, ok)
		_check("%s: MUSIC_INTRO set" % kind, float(ArenaScript.MUSIC_INTRO.get(kind, 0.0)) > 1.0)
		await _boss(kind)
	_check("hub: tech_hub.ogg loads and loops", ResourceLoader.exists("res://assets/audio/tech_hub.ogg") and (load("res://assets/audio/tech_hub.ogg") as AudioStreamOggVorbis) != null)
	get_tree().change_scene_to_file(HUB)
	await get_tree().create_timer(0.3).timeout
	var hub := await _wait_scene(HUB)
	await get_tree().create_timer(0.5).timeout
	var hm: AudioStreamPlayer = hub.get("_music") if hub else null
	_check("hub: plays tech_hub.ogg in a loop", hm != null and hm.playing and hm.stream.resource_path.ends_with("tech_hub.ogg") and bool((hm.stream as AudioStreamOggVorbis).loop))
	_check("no_progress_write: progress.cfg byte-identical", _save_bytes() == before)
	_finish()


func _boss(kind: String) -> void:
	ArenaScript.boss_kind = kind
	ArenaScript.story = false
	ArenaScript.retry = true
	ArenaScript.return_scene = HUB
	get_tree().change_scene_to_file(ARENA)
	await get_tree().create_timer(0.3).timeout
	var a := await _wait_scene(ARENA)
	var t := 0.0
	while a and not bool(a.get("_fighting")) and t < 10.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	await get_tree().create_timer(0.3).timeout
	var m: AudioStreamPlayer = a.get("_music")
	var p1_ok := m != null and m.playing and m.stream.resource_path.ends_with("%s_p1.ogg" % kind)
	_check("%s: fight starts on %s_p1 looping from its intro point" % [kind, kind], p1_ok and is_equal_approx(float((m.stream as AudioStreamOggVorbis).loop_offset), float(ArenaScript.MUSIC_INTRO[kind])))
	var boss: Node = a.get("boss")
	for p in a.get("players"):
		p.set("invulnerable", true)
	boss.set("hp", int(int(boss.get("max_hp")) * 0.55))
	boss.call("_interrupt")
	boss.set("state", "idle")
	boss.call("take_hit", 999, (boss as Node2D).global_position + Vector2(0, 80))
	await get_tree().create_timer(0.5).timeout
	m = a.get("_music")
	_check("%s: switches to %s_p2 at the overdrive" % [kind, kind], m != null and m.stream.resource_path.ends_with("%s_p2.ogg" % kind) and int(a.get("_music_phase")) == 2)
	_check("%s: roar at the overdrive" % kind, _has(_playing(a), "%s_roar.ogg" % kind))
	t = 0.0
	while str(boss.get("state")) == "overdrive" and t < 15.0:
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	boss.set("hp", 1)
	var at: Vector2 = boss.call("open_point") if boss.has_method("open_point") else (boss as Node2D).global_position + Vector2(0, 80)
	boss.call("take_hit", 5, at)
	# the sting plays when the finale ends, together with the facts card
	t = 0.0
	while not _has(_playing(a), "%s_win.ogg" % kind) and t < 15.0:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	var sting := _has(_playing(a), "%s_win.ogg" % kind)
	var t2 := 0.0
	while a.get("_facts_card") == null and t2 < 3.0:
		await get_tree().create_timer(0.1).timeout
		t2 += 0.1
	_check("%s: win sting at victory (%.1f s after the hit), still playing under the facts card" % [kind, t],
		sting and a.get("_facts_card") != null and _has(_playing(a), "%s_win.ogg" % kind))


func _finish() -> void:
	var fails := _res.count(false)
	print("RESULTADO tech_music_test: %d/%d PASS, %d FAIL" % [_res.size() - fails, _res.size(), fails])
	Dialogue.auto_choice = -1
	SaveGuard.give_back(_guard)
	get_tree().quit(1 if fails > 0 else 0)
