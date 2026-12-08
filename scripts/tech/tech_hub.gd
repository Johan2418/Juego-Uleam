extends Node2D
## TECNOLOGÍA (casa abierta): the expo hub on the ULEAM campus. Five stands (one per AI boss), free order.
## Walk up to a stand and press interact to fight it; Sudo re-offers the optional practice duel;
## Esc / Start asks "¿Terminar visita?" and goes back to the title (the next mode pick resets the session).
## Modeled on scripts/combat/boss_hall.gd. Art: res://assets/sprites/tech/hub.png and logo_<kind>.png
## (Task 1) are used when present; until then the courtyard and stands are drawn in code.
## Scene: scenes/tech/tech_hub.tscn. No class_name.

const TechData := preload("res://scripts/tech/tech_data.gd")
const Arena := preload("res://scripts/combat/boss_arena.gd")
const Coop := preload("res://scripts/coop.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const SudoNpc := preload("res://scripts/story/sudo_npc.gd")
const Style := preload("res://scripts/ui/ui_style.gd")

const HUB_SCENE := "res://scenes/tech/tech_hub.tscn"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
const COLISEUM_SCENE := "res://scenes/story/coliseum.tscn"
const COLISEUM_SCRIPT := "res://scripts/story/story_coliseum.gd"
const TITLE_SCENE := "res://scenes/title.tscn"
## Open-house expo loop (tools/tech_music.py).
const MUSIC := "res://assets/audio/tech_hub.ogg"

const HALL := Rect2(-760, -400, 1520, 720)
const SPACING := 240.0          ## 5 stands fit in one 1280 px screen
const FEET_Y := -20.0          ## front edge of the stands (walkable floor starts here)
const NEAR_X := 100.0
const NEAR_Y := 130.0
const SUDO_HOME := Vector2(250, 190)
const TALK_DIST := 95.0

## Stand of the boss just fought: the player reappears in front of it.
static var last_kind: String = ""

var players: Array = []
var stands: Array = []          # Stand
var sudo: Node2D
var _focus: Stand = null
var _sudo_near := false
var _going := false
var _talking := false
var _talk_cd := 0.0
var _ui: HubUi
var _music: AudioStreamPlayer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(Backdrop.new())
	for i in TechData.ORDER.size():
		var kind: String = TechData.ORDER[i]
		var st := Stand.new()
		st.kind = kind
		st.boss_name = TechData.boss_name(kind)
		st.accent = TechData.accent(kind)
		st.logo = TechData.logo(kind)
		st.beaten = bool(GameState.story_get("beaten_" + kind, false))
		st.position = Vector2(_stand_x(i), FEET_Y)
		add_child(st)
		stands.append(st)
	_build_walls()
	sudo = SudoNpc.new()
	sudo.position = SUDO_HOME
	add_child(sudo)
	var from_arena := last_kind != "" and TechData.ORDER.has(last_kind)
	var spawn_at := Vector2(_stand_x(TechData.ORDER.find(last_kind)), FEET_Y + 80) if from_arena else Vector2(0, HALL.end.y - 90)
	last_kind = ""
	players = Coop.spawn(self, spawn_at, TITLE_SCENE)
	for pl in players:
		# no HP or meters here: nobody fights in the hub
		for c in pl.get_children():
			if c is CanvasLayer:
				(c as CanvasLayer).visible = false
		var cam := pl.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.zoom = Vector2.ONE
			cam.limit_left = int(HALL.position.x)
			cam.limit_right = int(HALL.end.x)
			cam.limit_top = int(HALL.position.y)
			cam.limit_bottom = int(HALL.end.y)
			cam.reset_smoothing()
	_ui = HubUi.new()
	_ui.hub = self
	add_child(_ui)
	if not from_arena:
		_ui.area_title(_beaten_count())
	_play_music()


func _play_music() -> void:
	if not ResourceLoader.exists(MUSIC):
		return
	var st: AudioStream = load(MUSIC)
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	_music = AudioStreamPlayer.new()
	_music.stream = st
	_music.volume_db = -40.0
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", -8.0, 1.5)


func _stand_x(i: int) -> float:
	return (i - (TechData.ORDER.size() - 1) * 0.5) * SPACING


func _beaten_count() -> int:
	var n := 0
	for k in TechData.ORDER:
		if bool(GameState.story_get("beaten_" + str(k), false)):
			n += 1
	return n


## Text shown in front of a stand.
func prompt_for(kind: String) -> String:
	return "Enfrentar a %s" % TechData.boss_name(kind)


func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	walls.collision_mask = 0
	add_child(walls)
	for r in [
		Rect2(HALL.position.x - 50, FEET_Y - 60, HALL.size.x + 100, 70),          # stands and back wall
		Rect2(HALL.position.x - 50, HALL.end.y - 20, HALL.size.x + 100, 60),      # bottom
		Rect2(HALL.position.x - 50, FEET_Y - 60, 60, HALL.end.y - FEET_Y + 120),  # left
		Rect2(HALL.end.x - 10, FEET_Y - 60, 60, HALL.end.y - FEET_Y + 120),       # right
	]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = (r as Rect2).size
		cs.shape = sh
		cs.position = (r as Rect2).get_center()
		walls.add_child(cs)


func _process(delta: float) -> void:
	_talk_cd = maxf(0.0, _talk_cd - delta)
	var best: Stand = null
	var best_d := INF
	_sudo_near = false
	for pl in players:
		if not is_instance_valid(pl):
			continue
		var pp: Vector2 = (pl as Node2D).global_position
		for st in stands:
			var s: Stand = st
			var dx := absf(pp.x - s.position.x)
			if dx < NEAR_X and pp.y - FEET_Y < NEAR_Y and dx < best_d:
				best_d = dx
				best = s
		_sudo_near = _sudo_near or pp.distance_to(sudo.global_position) < TALK_DIST
	if _going or _talking:
		best = null
	if best != _focus:
		if _focus:
			_focus.focused = false
		_focus = best
		if _focus:
			_focus.focused = true
	sudo.set("near", _sudo_near and _focus == null and not _talking and not _going)
	if _focus:
		_ui.prompt = "%s  %s" % [GameState.btn("interact"), prompt_for(_focus.kind)]
	elif _sudo_near and not _talking and not _going:
		_ui.prompt = "%s  Hablar con Sudo" % GameState.btn("interact")
	else:
		_ui.prompt = ""


func _input(event: InputEvent) -> void:
	# before the player: its "back" would leave straight to the title
	if _going or _talking or event.is_echo():
		return
	var start: bool = event is InputEventJoypadButton and event.pressed \
		and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if event.is_action_pressed("back") or start:
		get_viewport().set_input_as_handled()
		_end_visit()


func _unhandled_input(event: InputEvent) -> void:
	if _going or _talking or _talk_cd > 0.0 or event.is_echo() or not event.is_action_pressed("interact"):
		return
	if _focus:
		get_viewport().set_input_as_handled()
		_challenge(_focus.kind)
	elif _sudo_near:
		get_viewport().set_input_as_handled()
		_talk_sudo()


## Fight the boss of a stand. Sets the arena statics; the arena returns here.
func _challenge(kind: String) -> void:
	if _going:
		return
	Arena.retry = false
	Arena.boss_kind = kind
	Arena.story = false
	Arena.return_scene = HUB_SCENE
	last_kind = kind
	if not Arena.has_boss(kind):   # boss not built yet (Tasks 5-9)
		_ui.flash("%s  ·  PRÓXIMAMENTE" % TechData.boss_name(kind), TechData.accent(kind))
		return
	_going = true
	Dialogue.lock_players(get_tree(), true)
	var i := TechData.ORDER.find(kind)
	if i >= 0:
		(stands[i] as Stand).pulse = 1.0
	await get_tree().create_timer(0.7).timeout
	_leave(ARENA_SCENE, Color.WHITE)


## Sudo in the hub: the optional practice duel again (returns to the coliseum, like the first one).
func _talk_sudo() -> void:
	sudo.set_pose("talk")
	var c := await _say([["SUDO", "¿Practicamos un duelo antes de tu próxima IA? Es opcional.", "smile"]], ["Sí", "No"])
	sudo.set_pose("idle")
	if c != 0:
		return
	sudo.set_pose("point")
	await _say([["SUDO", "¡Eso! Te espero en el auditorio.", "proud"]])
	Arena.retry = false
	Arena.boss_kind = "sudo"
	Arena.story = true
	Arena.return_scene = COLISEUM_SCENE
	load(COLISEUM_SCRIPT).entry = "fled"
	_going = true
	Dialogue.lock_players(get_tree(), true)
	_leave(ARENA_SCENE, Color.WHITE)


## Esc / Start: end of this visitor's turn.
func _end_visit() -> void:
	var c := await _say([["SUDO", "¿Terminar visita?", "neutral"]], ["Sí", "No"])
	if c == 0:
		_going = true
		Dialogue.lock_players(get_tree(), true)
		_leave(TITLE_SCENE, Color.BLACK)


func _say(lines: Array, choices: Array = []) -> int:
	_talking = true
	Dialogue.lock_players(get_tree(), true)
	var d: Node = Dialogue.say(self, lines, choices)
	await d.finished
	var c: int = d.choice
	if not _going:
		Dialogue.lock_players(get_tree(), false)
	_talking = false
	_talk_cd = 0.35
	return c


func _leave(scene: String, col: Color) -> void:
	_going = true
	if _music:
		create_tween().tween_property(_music, "volume_db", -40.0, 0.6)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(col, 0.0)
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.5)
	if col != Color.BLACK:
		tw.tween_property(fade, "color", Color.BLACK, 0.3)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))


# ==================================================================================
## Campus courtyard dressed as an open-house expo (placeholder until hub.png exists).
class Backdrop extends Node2D:
	var _art: Texture2D

	func _ready() -> void:
		z_index = -10
		if ResourceLoader.exists(TechData.HUB_ART):
			_art = load(TechData.HUB_ART)

	func _draw() -> void:
		var r := HALL
		if _art:
			draw_texture_rect(_art, r, false)
			return
		# facade of the faculty building
		var top := Rect2(r.position.x, r.position.y, r.size.x, 230)
		draw_rect(top, Color(0.86, 0.83, 0.75))
		draw_rect(Rect2(top.position.x, top.end.y - 26, top.size.x, 26), Color(0.13, 0.42, 0.27))
		for wx in range(int(r.position.x) + 40, int(r.end.x) - 60, 120):
			for wy in [r.position.y + 70, r.position.y + 140]:
				draw_rect(Rect2(wx, wy, 70, 44), Color(0.36, 0.5, 0.62))
				draw_rect(Rect2(wx, wy, 70, 44), Color(0.25, 0.24, 0.22), false, 3.0)
		# floor: concrete tiles and a lighter central path
		var floor := Rect2(r.position.x, top.end.y, r.size.x, r.end.y - top.end.y)
		draw_rect(floor, Color(0.6, 0.57, 0.52))
		draw_rect(Rect2(-140, floor.position.y, 280, floor.size.y), Color(0.68, 0.65, 0.59))
		var line := Color(0.5, 0.47, 0.43, 0.6)
		for x in range(int(floor.position.x), int(floor.end.x), 64):
			draw_line(Vector2(x, floor.position.y), Vector2(x, floor.end.y), line, 1.0)
		for y in range(int(floor.position.y), int(floor.end.y), 48):
			draw_line(Vector2(floor.position.x, y), Vector2(floor.end.x, y), line, 1.0)
		# planters at the sides
		for px in [r.position.x + 60, r.end.x - 60]:
			draw_rect(Rect2(px - 40, 150, 80, 40), Color(0.45, 0.32, 0.22))
			draw_circle(Vector2(px, 130), 46, Color(0.2, 0.5, 0.25))
			draw_circle(Vector2(px - 18, 112), 30, Color(0.28, 0.6, 0.3))
		# bunting in the five accents
		var y0 := r.position.y + 8
		for i in 30:
			var x0 := r.position.x + i * (r.size.x / 30.0)
			var col: Color = TechData.accent(TechData.ORDER[i % TechData.ORDER.size()])
			draw_colored_polygon(PackedVector2Array([Vector2(x0 + 6, y0), Vector2(x0 + 44, y0), Vector2(x0 + 25, y0 + 30)]), col)
		draw_line(Vector2(r.position.x, y0), Vector2(r.end.x, y0), Color(0.2, 0.2, 0.2), 2.0)
		# banner
		var banner := Rect2(-330, r.position.y + 44, 660, 50)
		draw_rect(banner, Color(0.08, 0.1, 0.16))
		draw_rect(banner, Color(1.0, 0.85, 0.35), false, 3.0)
		Style.title(self, Vector2(0, banner.position.y + 37), "CASA ABIERTA  ·  EXPO TECNOLOGÍA", 28,
				Color(1.0, 0.92, 0.4), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 640)


# ==================================================================================
## One expo stand: back panel with the logo, a table with the name; glows gold once beaten.
class Stand extends Node2D:
	var kind := ""
	var boss_name := ""
	var accent := Color.WHITE
	var logo: Texture2D
	var beaten := false
	var focused := false
	var pulse := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		pulse = maxf(0.0, pulse - delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var gold := Color(1.0, 0.82, 0.3)
		if beaten:
			var a := 0.25 + 0.12 * sin(_t * 3.0)
			draw_circle(Vector2(0, -150), 112, Color(gold, a * 0.6))
			draw_circle(Vector2(0, -150), 92, Color(gold, a))
		# back panel
		var panel := Rect2(-92, -236, 184, 176)
		draw_rect(panel, Color(0.08, 0.09, 0.13))
		draw_rect(Rect2(panel.position, Vector2(panel.size.x, 12)), accent)
		var edge := gold if beaten else accent
		if focused:
			edge = edge.lerp(Color.WHITE, 0.4 + 0.3 * sin(_t * 8.0))
		draw_rect(panel, edge, false, 4.0 if focused or beaten else 2.0)
		# logo (art) or placeholder emblem
		var c := Vector2(0, -150)
		if logo:
			var s := 112.0 / maxf(logo.get_width(), logo.get_height())
			var sz := Vector2(logo.get_width(), logo.get_height()) * s
			draw_texture_rect(logo, Rect2(c - sz * 0.5, sz), false)
		else:
			draw_circle(c, 56, Color(accent, 0.25))
			draw_arc(c, 56, 0, TAU, 48, accent, 4.0)
			Style.title(self, c + Vector2(0, 22), boss_name.substr(0, 1), 64, accent, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 120, 0.0)
		# table
		draw_rect(Rect2(-104, -62, 208, 62), Color(0.93, 0.92, 0.88))
		draw_rect(Rect2(-104, -62, 208, 14), accent)
		draw_rect(Rect2(-104, -62, 208, 62), Color(0.2, 0.2, 0.22), false, 2.0)
		Style.title(self, Vector2(0, -16), boss_name, 24, gold if beaten else Color(0.12, 0.12, 0.16),
				Color(0.05, 0.03, 0.1) if beaten else Color(0.93, 0.92, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 200, 0.0)
		if beaten:
			Style.title(self, Vector2(0, -246), "✓ VENCIDO", 18, gold, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 200, 0.0)
		if pulse > 0.0:
			draw_rect(panel.grow(10.0 * (1.0 - pulse)), Color(1, 1, 1, pulse), false, 3.0)


# ==================================================================================
## Area title, the interact prompt and the controls hint.
class HubUi extends CanvasLayer:
	var hub: Node
	var prompt := ""
	var _title := 0.0
	var _count := 0
	var _flash_text := ""
	var _flash_col := Color.WHITE
	var _flash := 0.0
	var _paint: Node2D

	func _ready() -> void:
		layer = 6
		_paint = Node2D.new()
		_paint.draw.connect(_draw_ui)
		add_child(_paint)

	func area_title(beaten: int) -> void:
		_count = beaten
		_title = 4.0

	func flash(text: String, col: Color) -> void:
		_flash_text = text
		_flash_col = col
		_flash = 2.2

	func _process(delta: float) -> void:
		_title = maxf(0.0, _title - delta)
		_flash = maxf(0.0, _flash - delta)
		_paint.queue_redraw()

	func _draw_ui() -> void:
		var ci := _paint
		if _title > 0.0:
			var a := clampf(minf(_title, 4.0 - _title) * 1.5, 0.0, 1.0)
			Style.title(ci, Vector2(640, 470), "EXPO TECNOLOGÍA", 54, Color(1.0, 0.92, 0.4, a), Color(0.05, 0.03, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 1000)
			Style.title(ci, Vector2(640, 512), "Elige tu IA favorita  ·  %d / %d vencidas" % [_count, TechData.ORDER.size()], 20,
					Color(0.9, 0.93, 1.0, a), Color(0.05, 0.03, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 1000, 0.0)
		if _flash > 0.0:
			var a2 := clampf(_flash * 2.0, 0.0, 1.0)
			Style.title(ci, Vector2(640, 470), _flash_text, 40, Color(_flash_col, a2), Color(0.05, 0.03, 0.1, a2), HORIZONTAL_ALIGNMENT_CENTER, 1100)
		if prompt != "":
			Style.title(ci, Vector2(640, 640), prompt, 24, Color(1.0, 0.92, 0.35), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 900, 0.0)
		var hint := "Acércate a un stand y pulsa %s  ·  Sudo: duelo de práctica  ·  %s terminar visita" % [GameState.btn("interact"), GameState.btn("back")]
		Style.title(ci, Vector2(640, 706), hint, 14, Color(0.8, 0.82, 0.9), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 1200, 0.0)
