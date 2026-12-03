extends Node2D
## Modo HISTORIA: mapa específico (interior) de una zona de la FCVT: Lab. de cómputo y Auditorio (FACCI),
## Invernadero (Agropecuaria) y Lab. de biología marina (Ciencias del Mar).
## Se entra por la puerta del edificio en el mapa general (fcvt_map.gd) y se sale caminando por la puerta de abajo:
## se vuelve al mapa delante de esa misma puerta.
## Datos: scripts/story/interiores_layout.gd (GENERADO desde tools/interiores_fcvt.py con tools/build_map_fcvt.py).
## Arte: assets/sprites/map_fcvt/ (pisos.png, pared_<sala>.png, zona_<pieza>.png). Lo que falte se dibuja provisional.
## Las zonas (data["zones"]) marcan dónde se pelea: ahí irán los enemigos de cada sala.
## Escena: scenes/story/fcvt_interior.tscn. Esc vuelve a la portada.
## JEFE del Lab. de cómputo: MEMORY LEAK (boss_leak.gd). Al acercarse al frente del aula (o a los racks) en el
## modo Historia sale el metal líquido del servidor y empieza la pelea en boss_arena.gd (story = true);
## al terminar se vuelve aquí (`entry` = "leak_win" / "leak_lose"). Ya vencido, la mancha de metal
## junto a los racks ofrece la revancha.

const Layout := preload("res://scripts/story/interiores_layout.gd")
const MapScript := preload("res://scripts/story/fcvt_map.gd")
const Coop := preload("res://scripts/coop.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const MAP_SCENE := "res://scenes/story/fcvt_map.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"
const ART := "res://assets/sprites/map_fcvt/"
const T := 32.0
const BLOCK_TILES := 8
## Orden del atlas pisos.png (FLOORS en tools/build_map_fcvt.py).
const FLOORS := ["piso_lab", "piso_alfombra", "piso_madera", "piso_grava", "piso_ceramica", "vereda"]

## Sala a cargar (la pone fcvt_map.gd antes de cambiar de escena).
static var room_id: String = "lab_comp"
## Cómo se llega: "" (desde el mapa) o "<boss>_win" / "<boss>_lose" (vuelta de la arena del jefe).
static var entry: String = ""
const ArenaScript := preload("res://scripts/combat/boss_arena.gd")
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
## Jefe de cada sala (por ahora solo el Lab. de cómputo).
const ROOM_BOSS := {"lab_comp": "leak"}
## Dónde está la mancha de metal (en tiles) y desde qué fila se dispara el encuentro.
const STAIN_TILE := Vector2(29.5, 6.2)
const TRIGGER_ROW := 8.5
var _stain: Node2D
var _encounter := false

var data: Dictionary
var pieces: Dictionary
var players: Array = []
var ground: TileMapLayer
var objects: Node2D
var size := Vector2i.ZERO
var wall_rows := 3
var _walls: StaticBody2D
var _hud: Node
var _going := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var all: Dictionary = Layout.DATA
	if not all["rooms"].has(room_id):
		room_id = "lab_comp"
	data = all["rooms"][room_id]
	pieces = all["pieces"]
	wall_rows = int(all["wall_rows"])
	size = Vector2i(int(data["size"][0]), int(data["size"][1]))
	_build_floor()
	var back := BackWall.new()
	back.room = self
	add_child(back)
	objects = Node2D.new()
	objects.name = "Objetos"
	objects.y_sort_enabled = true
	add_child(objects)
	_walls = StaticBody2D.new()
	_walls.collision_layer = 1
	_walls.collision_mask = 0
	add_child(_walls)
	_build_room_walls()
	_build_objects()
	var frame := Frame.new()
	frame.room = self
	add_child(frame)
	var spawn := Vector2(size.x * T * 0.5, (size.y - 2.6) * T)
	var back_from := entry
	entry = ""
	if ROOM_BOSS.has(room_id):
		_stain = Stain.new()
		_stain.position = STAIN_TILE * T
		objects.add_child(_stain)
		if back_from != "":
			spawn = Vector2(size.x * T * 0.5, (TRIGGER_ROW + 2.0) * T)
	players = Coop.spawn(objects, spawn, TITLE_SCENE)
	for p in players:
		var cam := p.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.zoom = Vector2(1.2, 1.2)
			cam.limit_left = -32
			cam.limit_top = -64
			cam.limit_right = int(size.x * T + 32)
			cam.limit_bottom = int(size.y * T + 32)
			cam.reset_smoothing()
	_hud = MapScript.Hud.new()
	_hud.map = self
	add_child(_hud)
	_hud.area("%s · %s" % [data["name"], data["building"]])
	if back_from.ends_with("_win"):
		_hud.area("MEMORY LEAK derrotado · AYUDAS desbloqueadas (%s)" % GameState.btn("help"))
	_update_stain()


func boss_beaten() -> bool:
	return bool(GameState.story_get(ROOM_BOSS.get(room_id, "") + "_beaten", false))


func _update_stain() -> void:
	if _stain:
		_stain.set("beaten", boss_beaten())


## El jefe de la sala sale del servidor (primera vez) o se acepta la revancha.
func _start_encounter(first: bool) -> void:
	if _encounter:
		return
	_encounter = true
	Dialogue.lock_players(get_tree(), true)
	if first:
		_stain.set("boil", true)
		var cams := get_tree().get_nodes_in_group("player")
		for p in cams:
			var cam := (p as Node).get_node_or_null("Camera2D") as Camera2D
			if cam:
				var tw := cam.create_tween()
				for k in 10:
					tw.tween_property(cam, "offset", Vector2(randf_range(-6, 6), randf_range(-6, 6)), 0.05)
				tw.tween_property(cam, "offset", Vector2.ZERO, 0.05)
		var d: Node = Dialogue.say(self, [
			["SISTEMA", "> ALERTA: proceso desconocido en el servidor del laboratorio.", "neutral"],
			["SISTEMA", "> uso de memoria: 97%... 99%... 100%", "neutral"],
			["???", "...COPIANDO... COPIANDO... USUARIO DETECTADO.", "neutral"],
		])
		await d.finished
	_go_boss()


func _go_boss() -> void:
	ArenaScript.retry = false
	ArenaScript.boss_kind = str(ROOM_BOSS[room_id])
	ArenaScript.story = true
	ArenaScript.return_scene = scene_file_path if scene_file_path != "" else "res://scenes/story/fcvt_interior.tscn"
	_going = true
	_hud.fade_to(ARENA_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if _going or _encounter or _stain == null or not boss_beaten() or not event.is_action_pressed("interact"):
		return
	if not bool(_stain.get("near")):
		return
	get_viewport().set_input_as_handled()
	_encounter = true
	Dialogue.lock_players(get_tree(), true)
	var d: Node = Dialogue.say(self, [["SISTEMA", "> Quedan restos de memory_leak.exe en el servidor. ¿Volver a enfrentarlo?", "neutral"]], ["Sí, revancha", "Ahora no"])
	await d.finished
	if int(d.get("choice")) == 0:
		_encounter = false
		_start_encounter(false)
	else:
		_encounter = false
		Dialogue.lock_players(get_tree(), false)


static func tex(name: String) -> Texture2D:
	var p := ART + name + ".png"
	return load(p) if ResourceLoader.exists(p) else null


func _build_floor() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	var src := TileSetAtlasSource.new()
	var atlas: Texture2D = tex("pisos")
	src.texture = atlas
	src.texture_region_size = Vector2i(32, 32)
	for y in atlas.get_height() / 32:
		for x in atlas.get_width() / 32:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	ground = TileMapLayer.new()
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)
	var mat_at := func(x: int, y: int) -> String:
		for k in ["stage", "path"]:
			if data.has(k):
				var r: Array = data[k]
				if x >= r[0] and x < r[0] + r[2] and y >= r[1] and y < r[1] + r[3]:
					return str(data["stage_floor"]) if k == "stage" else "vereda"
		return str(data["floor"])
	for y in range(wall_rows, size.y):
		for x in size.x:
			var i: int = FLOORS.find(mat_at.call(x, y))
			ground.set_cell(Vector2i(x, y), 0, Vector2i((i % 4) * BLOCK_TILES + x % BLOCK_TILES, (i / 4) * BLOCK_TILES + y % BLOCK_TILES))


func add_wall(r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	_walls.add_child(cs)


func _build_room_walls() -> void:
	var w := size.x * T
	var h := size.y * T
	add_wall(Rect2(-64, -64, w + 128, wall_rows * T + 64 - 6))  # pared del fondo
	add_wall(Rect2(-64, 0, 64 + 12, h))                       # izquierda
	add_wall(Rect2(w - 12, 0, 64 + 12, h))                    # derecha
	add_wall(Rect2(-64, h - 10, w + 128, 64))                 # abajo (la salida se dispara antes)


func _build_objects() -> void:
	for o in data["objects"]:
		var k: String = o[0]
		var r := Rect2(o[1] * T, o[2] * T, o[3] * T, o[4] * T)
		var info: Array = pieces[k]
		var n := Piece.new()
		n.kind = k
		n.rect_size = r.size
		n.art = tex("zona_" + k)
		n.tint = Color(str(info[3]))
		n.on_wall = int(o[2]) + int(o[4]) <= wall_rows
		n.position = Vector2(r.position.x, r.end.y)
		if n.on_wall:
			add_child(n)          # cuadros, pizarra y pantallas: sobre la pared, sin orden por Y
		else:
			objects.add_child(n)
		if bool(info[2]) and not n.on_wall:
			var solid := maxf(minf(r.size.y * 0.7, r.size.y - 8.0), 14.0)
			add_wall(Rect2(r.position.x + 3, r.end.y - solid, r.size.x - 6, solid - 2))
	if data.has("stage"):
		var edge := StageEdge.new()
		edge.r = data["stage"]
		add_child(edge)


func near_door() -> Dictionary:
	return {}


func _process(_delta: float) -> void:
	if _going:
		return
	if _stain and not _encounter:
		var near := false
		for p in players:
			if is_instance_valid(p) and (p as Node2D).global_position.distance_to(_stain.global_position) < 90.0:
				near = true
		_stain.set("near", near and boss_beaten())
		if not boss_beaten() and GameState.is_story():
			for p in players:
				if is_instance_valid(p) and ((p as Node2D).global_position.y < TRIGGER_ROW * T or near):
					_start_encounter(true)
					return
	var door_x := size.x * T * 0.5
	for p in players:
		if not is_instance_valid(p):
			continue
		var at := (p as Node2D).global_position
		if at.y > size.y * T - 36 and absf(at.x - door_x) < 2.2 * T:
			_leave()
			return


func _leave() -> void:
	_going = true
	Dialogue.lock_players(get_tree(), true)
	MapScript.entry = room_id
	_hud.fade_to(MAP_SCENE)


# ==================================================================================
## Pared del fondo: tira de grokbot (96 px de alto) repetida en horizontal. Va debajo de los muebles
## (se agrega antes que ellos), así lo que está pegado a la pared se dibuja encima.
class BackWall extends Node2D:
	var room: Node2D
	var art: Texture2D   # guardada en el nodo: si se suelta al salir de _draw, Godot la pinta blanca

	func _ready() -> void:
		art = room.tex(str(room.data["wall"]))

	func _draw() -> void:
		var w: float = room.size.x * 32.0
		var wh: float = room.wall_rows * 32.0
		if art:
			var x := 0.0
			while x < w:
				var cw := minf(art.get_width(), w - x)
				draw_texture_rect_region(art, Rect2(x, 0, cw, wh), Rect2(0, 0, cw, art.get_height()))
				x += art.get_width()
		else:
			draw_rect(Rect2(0, 0, w, wh), Color(0.9, 0.9, 0.86))
			draw_rect(Rect2(0, wh * 0.45, w, 10), Color(0.75, 0.7, 0.24))
			draw_rect(Rect2(0, wh - 8, w, 8), Color(0.35, 0.35, 0.35))


## Marcos laterales/inferior y la puerta de salida (encima de todo lo del cuarto).
class Frame extends Node2D:
	var room: Node2D

	func _ready() -> void:
		z_index = 2

	func _draw() -> void:
		var w: float = room.size.x * 32.0
		var h: float = room.size.y * 32.0
		draw_rect(Rect2(-40, -40, w + 80, 40), Color(0.12, 0.12, 0.14))
		draw_rect(Rect2(-40, -40, 52, h + 80), Color(0.18, 0.18, 0.2))
		draw_rect(Rect2(w - 12, -40, 52, h + 80), Color(0.18, 0.18, 0.2))
		draw_rect(Rect2(-40, h - 10, w + 80, 50), Color(0.18, 0.18, 0.2))
		var dx := w * 0.5
		draw_rect(Rect2(dx - 2 * 32, h - 12, 4 * 32, 14), Color(0.95, 0.82, 0.3))
		draw_rect(Rect2(dx - 2 * 32 + 6, h - 6, 4 * 32 - 12, 8), Color(0.12, 0.1, 0.08))


## Borde de la tarima del auditorio.
class StageEdge extends Node2D:
	var r: Array

	func _ready() -> void:
		z_index = 1

	func _draw() -> void:
		var y: float = (r[1] + r[3]) * 32.0
		draw_rect(Rect2(r[0] * 32.0, y - 8, r[2] * 32.0, 10), Color(0.32, 0.2, 0.1))
		draw_rect(Rect2(r[0] * 32.0, y - 8, r[2] * 32.0, 3), Color(0.55, 0.38, 0.2))


## Mueble u objeto. Origen = borde inferior izquierdo de su rect. Con arte: copias a escala 1 repartidas en el ancho.
class Piece extends Node2D:
	var kind := ""
	var art: Texture2D
	var tint := Color.GRAY
	var rect_size := Vector2(32, 32)
	var on_wall := false

	func _draw() -> void:
		if art:
			var n := maxi(1, roundi(rect_size.x / art.get_width()))
			var vertical := rect_size.y > rect_size.x * 1.5 and n == 1
			if vertical:   # pieza alta y angosta (rack de peceras): se apila hacia arriba
				var m := maxi(1, roundi(rect_size.y / art.get_height()))
				for j in m:
					draw_texture(art, Vector2((rect_size.x - art.get_width()) * 0.5, -art.get_height() * (j + 1)))
				return
			var step := rect_size.x / n
			for i in n:
				draw_texture(art, Vector2(i * step + (step - art.get_width()) * 0.5, -art.get_height()))
			return
		var top := -rect_size.y - (0.0 if on_wall else 18.0)
		draw_rect(Rect2(2, top, rect_size.x - 4, -top), tint.darkened(0.25))
		draw_rect(Rect2(2, top, rect_size.x - 4, -top - 14), tint)
		draw_rect(Rect2(2, top, rect_size.x - 4, -top), Color(0.08, 0.08, 0.1), false, 2.0)
		if kind == "butacas" or kind == "mesa_pc":
			var x := 6.0
			while x < rect_size.x - 10:
				draw_rect(Rect2(x, top + 4, 20, 12), tint.lightened(0.25) if kind == "butacas" else Color(0.2, 0.3, 0.4))
				x += 32.0



## Mancha de metal líquido junto a los racks (el jefe salió de ahí). Antes de vencerlo burbujea;
## después queda quieta y ofrece la revancha.
class Stain extends Node2D:
	const STAIN_PNG := "res://assets/sprites/bosses/leak/boss_leak_stain.png"
	var beaten := false
	var near := false
	var boil := false
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w := 30.0 + (sin(t * 3.0) * 3.0 if not beaten else 0.0) + (10.0 * sin(t * 20.0) if boil else 0.0)
		# mancha de grokbot (boss_leak_stain) si existe
		var tex: Texture2D = load(STAIN_PNG) if ResourceLoader.exists(STAIN_PNG) else null
		if tex:
			var k := w / 30.0 * 0.75
			var sz := tex.get_size()
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k * (1.0 if not boil else 0.9 + 0.1 * sin(t * 20.0))))
			draw_texture(tex, -sz * 0.5)
			draw_set_transform(Vector2.ZERO)
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(Vector2(cos(a) * (w + 4), sin(a) * 9))
		if tex == null:
			draw_colored_polygon(pts, Color(0.08, 0.08, 0.1))
			for i in 24:
				pts[i] = Vector2(cos(TAU * i / 24.0) * w, sin(TAU * i / 24.0) * 7)
			draw_colored_polygon(pts, Color(0.55, 0.58, 0.64))
			draw_circle(Vector2(-w * 0.3, -2), 4, Color(0.95, 0.97, 1.0))
		if not beaten:
			for i in 3:
				var k := fmod(t * 0.8 + i * 0.33, 1.0)
				draw_circle(Vector2(-12 + i * 12, -4 - k * 14), 3 * (1.0 - k), Color(0.8, 0.84, 0.9, 1.0 - k))
		if near:
			var f := ThemeDB.fallback_font
			var txt := "%s  revancha: MEMORY LEAK" % GameState.btn("interact")
			draw_string_outline(f, Vector2(-120, -40), txt, HORIZONTAL_ALIGNMENT_CENTER, 240, 14, 4, Color(0, 0, 0, 0.9))
			draw_string(f, Vector2(-120, -40), txt, HORIZONTAL_ALIGNMENT_CENTER, 240, 14, Color(0.85, 0.9, 1.0))
