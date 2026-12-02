extends Node
## Captura cada sala entera (cámara alejada) para revisar el arte. Uso: xvfb-run godot --path . res://ztest/fcvt_interior_overview.tscn
const Interior := preload("res://scripts/story/fcvt_interior.gd")
const OUT := "res://ztest/frames_fcvt/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	GameState.setup_coop(false)
	get_parent().remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_run.call_deferred()

func _run() -> void:
	GameState.mode = "story_open"
	for room in ["lab_comp", "auditorio", "invernadero", "lab_bio"]:
		Interior.room_id = room
		get_tree().change_scene_to_file("res://scenes/story/fcvt_interior.tscn")
		await get_tree().create_timer(1.5).timeout
		var cs := get_tree().current_scene
		var sz: Vector2i = cs.get("size")
		var cam := Camera2D.new()
		cs.add_child(cam)
		cam.position = Vector2(sz) * 16.0
		var vp := get_viewport().get_visible_rect().size
		var z := minf(vp.x / (sz.x * 32.0 + 40), vp.y / (sz.y * 32.0 + 40))
		cam.zoom = Vector2(z, z)
		cam.make_current()
		for c in cs.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(OUT + "vista_%s.png" % room)
	get_tree().quit()
