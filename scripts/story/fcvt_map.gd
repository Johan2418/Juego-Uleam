extends Node2D
## Modo HISTORIA: mapa general de la Facultad de Ciencias de la Vida y Tecnologías (FCVT, ULEAM).
## Se llega desde la puerta "LA HISTORIA CONTINÚA" del coliseo y se vuelve por la Calle Universidad (arriba).
## Es el mapa para moverse entre zonas: cada puerta lleva (más adelante) a su zona/interior específico.
## Datos: scripts/story/fcvt_layout.gd (GENERADO desde tools/plano_fcvt.py con tools/build_map_fcvt.py).
## Arte: assets/sprites/map_fcvt/ (suelos.png = atlas de 8x8 tiles por material; edif_<id>.png y props_*
## de grokbot, ya al tamaño del juego: se dibujan a escala 1). Lo que falte se dibuja con figuras provisionales.
## Escena: scenes/story/fcvt_map.tscn. Esc vuelve a la portada.

const Layout := preload("res://scripts/story/fcvt_layout.gd")
const Coop := preload("res://scripts/coop.gd")
const Style := preload("res://scripts/ui/ui_style.gd")
const Col := preload("res://scripts/story/story_coliseum.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")
const COLISEUM_SCENE := "res://scenes/story/coliseum.tscn"
const INTERIOR_SCENE := "res://scenes/story/fcvt_interior.tscn"
const INTERIOR_SCRIPT := "res://scripts/story/fcvt_interior.gd"
const Interiors := preload("res://scripts/story/interiores_layout.gd")
const TITLE_SCENE := "res://scenes/title.tscn"
const ART := "res://assets/sprites/map_fcvt/"
const MUSIC := "res://assets/audio/hall/hall_ambient.ogg"
const T := 32.0
## Orden de materiales del atlas suelos.png (igual que MATS en tools/build_map_fcvt.py).
const MATS := ["pasto", "adoquin", "asfalto", "vereda", "tierra", "huerto", "parqueo", "bosque",
	"fuera", "pista", "cancha", "cesped"]
## Fila (en tiles) de la cerca del sur: lo de abajo (estadio, canchas) se ve pero no se pisa.
const FENCE_Y := 56
const DOOR_DIST := 56.0
## Tiles por lado de cada material en suelos.png (BLOCK / 32 en tools/build_map_fcvt.py).
const BLOCK_TILES := 8

## Cómo se llegó: "" desde el coliseo; o el id de un interior (fcvt_interior.gd) para aparecer en su puerta.
static var entry: String = ""

var L: Dictionary = Layout.LAYOUT
var players: Array = []
var ground: TileMapLayer
var objects: Node2D
var doors: Array = []          # [{pos, label, to}]
var zone := ""
var _walls: StaticBody2D
var _banner: Node
var _hud: Hud
var _going := false
var _door_cd := 0.0
var _zone_t := 0.0
var _music: AudioStreamPlayer


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ground()
	var marks := Marks.new()
	marks.map = self
	add_child(marks)
	objects = Node2D.new()
	objects.name = "Objetos"
	objects.y_sort_enabled = true
	add_child(objects)
	_walls = StaticBody2D.new()
	_walls.collision_layer = 1
	_walls.collision_mask = 0
	add_child(_walls)
	_build_borders()
	_build_buildings()
	_build_props()
	var sp: Array = L["spawn"]
	var at := Vector2((sp[0] + 0.5) * T, (sp[1] + 0.5) * T)
	for d in doors:
		if entry != "" and d["to"] == entry:
			at = d["pos"] + Vector2(0, 30)
	entry = ""
	players = Coop.spawn(objects, at, TITLE_SCENE)
	var size: Array = L["size"]
	for p in players:
		var cam := p.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.zoom = Vector2(1.15, 1.15)
			cam.limit_left = 0
			cam.limit_top = 0
			cam.limit_right = int(size[0] * T)
			cam.limit_bottom = int(size[1] * T)
			cam.reset_smoothing()
	_banner = Col.Banner.new()
	add_child(_banner)
	_hud = Hud.new()
	_hud.map = self
	add_child(_hud)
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
	create_tween().tween_property(_music, "volume_db", -12.0, 1.5)


static func rect_px(r: Array) -> Rect2:
	return Rect2(r[0] * T, r[1] * T, r[2] * T, r[3] * T)


static func tex(name: String) -> Texture2D:
	var p := ART + name + ".png"
	return load(p) if ResourceLoader.exists(p) else null


# --- Suelo (TileMapLayer con el atlas de materiales) -----------------------------------

func _build_ground() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	var src := TileSetAtlasSource.new()
	var atlas: Texture2D = tex("suelos")
	src.texture = atlas
	src.texture_region_size = Vector2i(32, 32)
	var cols := atlas.get_width() / 32 if atlas else 4 * BLOCK_TILES
	var rows := atlas.get_height() / 32 if atlas else 3 * BLOCK_TILES
	for y in rows:
		for x in cols:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	ground = TileMapLayer.new()
	ground.name = "Suelo"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ground)
	var size: Array = L["size"]
	var grid := []
	for y in size[1]:
		var row := []
		row.resize(size[0])
		row.fill("pasto")
		grid.append(row)
	var paint := func(r: Array, m: String) -> void:
		for y in range(r[1], r[1] + r[3]):
			for x in range(r[0], r[0] + r[2]):
				if y >= 0 and y < size[1] and x >= 0 and x < size[0]:
					grid[y][x] = m
	paint.call(L["forest"]["rect"], "bosque")
	for t in L["trails"]:
		paint.call(t, "tierra")
	paint.call(L["huerto"], "huerto")
	for p in L["plazas"]:
		paint.call(p["rect"], "adoquin")
	for p in L["parkings"]:
		paint.call(p["rect"], "parqueo")
	for r in L["sidewalks"]:
		paint.call(r, "vereda")
	for rd in L["roads"]:
		paint.call(rd["rect"], "asfalto")
	paint.call([0, FENCE_Y, size[0], size[1] - FENCE_Y], "fuera")
	var st: Array = L["stadium"]["rect"]
	paint.call([st[0] + 1, st[1] + 1, st[2] - 2, st[3] - 1], "pista")
	paint.call([st[0] + 3, st[1] + 2, st[2] - 6, st[3] - 2], "cesped")
	var ct: Array = L["courts"]["rect"]
	paint.call([ct[0] + 1, ct[1] + 1, ct[2] - 2, ct[3] - 1], "cancha")
	for rd in L["roads"]:  # la calle sigue al sur, tras la cerca
		paint.call(rd["rect"], "asfalto")
	for y in size[1]:
		for x in size[0]:
			var i: int = MATS.find(grid[y][x])
			var c := Vector2i((i % 4) * BLOCK_TILES + x % BLOCK_TILES, (i / 4) * BLOCK_TILES + y % BLOCK_TILES)
			ground.set_cell(Vector2i(x, y), 0, c)


# --- Colisiones --------------------------------------------------------------------------

func add_wall(r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	cs.position = r.get_center()
	_walls.add_child(cs)


func add_post(at: Vector2, radius: float) -> void:
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = radius
	cs.shape = sh
	cs.position = at
	_walls.add_child(cs)


func _build_borders() -> void:
	var size: Array = L["size"]
	var w: float = size[0] * T
	add_wall(Rect2(-64, -64, w + 128, 64 - 8))           # arriba (la salida al coliseo se dispara antes)
	add_wall(Rect2(-64, 0, 64, size[1] * T))             # izquierda
	add_wall(Rect2(w, 0, 64, size[1] * T))               # derecha
	add_wall(Rect2(-64, FENCE_Y * T - 4, w + 128, 400))  # cerca del sur
	var f := Fence.new()
	f.position = Vector2(0, FENCE_Y * T)
	f.width = w
	f.art = tex("props_bordes_0")
	objects.add_child(f)


# --- Edificios -----------------------------------------------------------------------

## Edificio + su colisión. Con arte de grokbot, la parte sólida es lo dibujado (sin pasar de su rect).
func _add_building(data: Dictionary, art: Texture2D) -> void:
	var r: Array = data["rect"]
	var n := Building.new()
	n.data = data
	n.art = art
	n.position = Vector2(r[0] * T, (r[1] + r[3]) * T)
	objects.add_child(n)
	var solid: float = r[3] * T - 8.0
	if art:
		solid = minf(solid, art.get_height() * 0.82)
	add_wall(Rect2(r[0] * T + 2, n.position.y - solid - 4, r[2] * T - 4, solid))


func _build_buildings() -> void:
	for b in L["buildings"]:
		var r: Array = b["rect"]
		_add_building(b, tex("edif_" + str(b["id"])))
		for d in b["doors"]:
			var dp := Vector2((r[0] + float(d["fx"]) * r[2]) * T, (r[1] + r[3]) * T + 10)
			doors.append({"pos": dp, "label": str(d["label"]), "to": d["to"], "where": str(b["name"])})
	var gh: Dictionary = L["greenhouse"]
	var gr: Array = gh["rect"]
	_add_building({"id": "greenhouse", "name": gh["name"], "rect": gr, "facade": 3, "accent": "olive",
		"doors": [{"fx": gh["door_fx"], "to": gh["to"], "label": gh["name"]}], "glass": true}, tex("edif_greenhouse"))
	doors.append({"pos": Vector2((gr[0] + float(gh["door_fx"]) * gr[2]) * T, (gr[1] + gr[3]) * T + 10),
		"label": str(gh["name"]), "to": gh["to"], "where": "Agropecuaria"})
	for k in L["kiosks"]:
		_add_building({"id": "kiosk", "name": k["name"], "rect": k["rect"], "facade": 2, "accent": "awning", "doors": []},
			tex("edif_kiosk"))


# --- Objetos: árboles, bancas, astas, autos, jardineras --------------------------------

func _in_any(x: float, y: float, rects: Array, pad: float) -> bool:
	for r in rects:
		if x > r[0] - pad and x < r[0] + r[2] + pad and y > r[1] - pad and y < r[1] + r[3] + pad:
			return true
	return false


## kind: hoja props_arboles (0-1 árboles grandes, 2 mediano, 4 arbusto, 6 palmera). size escala el dibujo.
func _tree(at_tiles: Vector2, size: float, kind: int = 0) -> void:
	var n := MapTree.new()
	n.position = at_tiles * T
	n.size = size
	n.kind = kind
	n.art = tex("props_arboles_%d" % kind)
	objects.add_child(n)
	add_post(n.position + Vector2(0, -4), (5.0 if kind == 4 else 9.0) * size)


func _build_props() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	# bosque: árboles al azar fuera del claro y los senderos
	var fo: Array = L["forest"]["rect"]
	var cl: Array = L["clearing"]
	var avoid: Array = L["trails"].duplicate()
	avoid.append(cl)
	var placed: Array = []
	var tries := 0
	while placed.size() < 95 and tries < 3000:
		tries += 1
		var x := rnd.randf_range(fo[0] + 1.0, fo[0] + fo[2] - 1.0)
		var y := rnd.randf_range(fo[1] + 1.5, fo[1] + fo[3] - 0.5)
		if _in_any(x, y, avoid, 1.2):
			continue
		var ok := true
		for q in placed:
			if (q as Vector2).distance_to(Vector2(x, y)) < 2.1:
				ok = false
				break
		if ok:
			placed.append(Vector2(x, y))
			_tree(Vector2(x, y), rnd.randf_range(1.05, 1.35), [1, 2, 2, 2, 4][rnd.randi() % 5])
	for t in L["big_trees"]:
		_tree(Vector2(t[0], t[1]), 1.0, 0)
	_build_deco(rnd)
	for b in L["benches"]:
		var n := Prop.new()
		n.kind = "bench"
		n.art = tex("props_plaza_0")
		n.position = Vector2((b[0] + 1) * T, (b[1] + 0.4) * T)
		objects.add_child(n)
		add_wall(Rect2(n.position.x - 30, n.position.y - 10, 60, 12))
	for f in L["flags"]:
		var n := Prop.new()
		n.kind = "flag"
		n.art = tex("props_plaza_2")
		n.position = Vector2(f[0] * T, f[1] * T)
		objects.add_child(n)
		add_post(n.position, 5.0)
	for r in L["planters"]:
		var n := Prop.new()
		n.kind = "planter"
		n.art = tex("props_arboles_7")
		n.span = Vector2(r[2] * T, r[3] * T)
		n.position = Vector2(r[0] * T, (r[1] + r[3]) * T)
		objects.add_child(n)
		add_wall(Rect2(r[0] * T, r[1] * T + 10, r[2] * T, r[3] * T - 10))
	# autos estacionados (mismo azar siempre)
	var car_cols := [Color(0.92, 0.92, 0.9), Color(0.7, 0.72, 0.75), Color(0.75, 0.18, 0.16),
		Color(0.16, 0.26, 0.55), Color(0.12, 0.12, 0.14), Color(0.62, 0.38, 0.2)]
	for pk in L["parkings"]:
		var r: Array = pk["rect"]
		for yy in range(r[1] + 1, r[1] + r[3] - 2, 3):
			for xx in range(r[0] + 1, r[0] + r[2] - 2, 2):
				if rnd.randf() < 0.42:
					var n := Prop.new()
					n.kind = "car"
					var ci := rnd.randi() % car_cols.size()
					n.tint = car_cols[ci]
					var sheet_i := ci if rnd.randf() > 0.12 else (6 if rnd.randf() < 0.6 else 7)   # a veces la van o una moto
					n.art = tex("props_autos_%d" % sheet_i)
					n.position = Vector2((xx + 1) * T, (yy + 2) * T - 6)
					objects.add_child(n)
					add_wall(Rect2(n.position.x - 22, n.position.y - 44, 44, 44))


## Detalles: faroles en las veredas de la calle, basureros junto a las bancas, cajas junto al huerto,
## peceras afuera de Ciencias del Mar, bebedero y tablero en la plaza FACCI, palmeras en la plaza Agro.
func _build_deco(rnd: RandomNumberGenerator) -> void:
	var put := func(kind: String, art: String, at: Vector2, solid: Vector2) -> void:
		var n := Prop.new()
		n.kind = kind
		n.art = tex(art)
		n.position = at
		objects.add_child(n)
		if solid != Vector2.ZERO:
			add_wall(Rect2(at.x - solid.x * 0.5, at.y - solid.y, solid.x, solid.y))
	var y := 5
	while y < FENCE_Y - 2:
		put.call("lamp", "props_plaza_3", Vector2(33.5 * T, y * T), Vector2(10, 8))
		put.call("lamp", "props_plaza_3", Vector2(38.5 * T, (y + 4) * T), Vector2(10, 8))
		y += 9
	for b in L["benches"]:
		if rnd.randf() < 0.6:
			put.call("bin", "props_plaza_4", Vector2((b[0] + 2.8) * T, (b[1] + 0.4) * T), Vector2(18, 8))
	put.call("crates", "props_bordes_6", Vector2(9.5 * T, 37.6 * T), Vector2(60, 16))
	put.call("tanks", "props_bordes_7", Vector2(28.5 * T, 11.6 * T), Vector2(64, 14))
	put.call("tanks", "props_bordes_7", Vector2(3.5 * T, 11.6 * T), Vector2(64, 14))
	put.call("water", "props_plaza_5", Vector2(57 * T, 47 * T), Vector2(20, 8))
	put.call("board", "props_plaza_6", Vector2(68 * T, 47 * T), Vector2(50, 8))
	put.call("board", "props_plaza_6", Vector2(9 * T, 51 * T), Vector2(50, 8))
	for x in [12.5, 30.5]:
		_tree(Vector2(x, 36.6), 1.0, 6)


# --- Bucle: puertas, salida, zonas ------------------------------------------------------

func _process(delta: float) -> void:
	_door_cd = maxf(0.0, _door_cd - delta)
	if _going or players.is_empty():
		return
	for p in players:
		if is_instance_valid(p) and (p as Node2D).global_position.y < 1.2 * T:
			_go_coliseum()
			return
	_zone_t -= delta
	if _zone_t <= 0.0:
		_zone_t = 0.25
		_update_zone()


func near_door() -> Dictionary:
	for p in players:
		if not is_instance_valid(p):
			continue
		for d in doors:
			if (p as Node2D).global_position.distance_to(d["pos"]) < DOOR_DIST:
				return d
	return {}


func _unhandled_input(event: InputEvent) -> void:
	if _going or _door_cd > 0.0 or not event.is_action_pressed("interact"):
		return
	var d := near_door()
	if d.is_empty():
		return
	_door_cd = 2.8
	enter_door(d)


## Puerta con sala (interiores_layout.gd) -> esa sala; si no, aviso de cerrado / próximamente.
func enter_door(d: Dictionary) -> void:
	if d["to"] == null:
		_banner.show_text(d["where"].to_upper(), "Cerrado")
	elif Interiors.DATA["rooms"].has(d["to"]):
		_going = true
		Dialogue.lock_players(get_tree(), true)
		load(INTERIOR_SCRIPT).room_id = d["to"]
		if _music:
			create_tween().tween_property(_music, "volume_db", -40.0, 0.5)
		_hud.fade_to(INTERIOR_SCENE)
	else:
		_banner.show_text(d["label"].to_upper(), "Próximamente: esta zona sigue en construcción")


func _update_zone() -> void:
	var p: Node2D = players[0] if is_instance_valid(players[0]) else null
	if p == null:
		return
	var tile := p.global_position / T
	var now := ""
	for z in L["zones"]:
		var r: Array = z["rect"]
		if tile.x >= r[0] and tile.x < r[0] + r[2] and tile.y >= r[1] and tile.y < r[1] + r[3]:
			now = str(z["name"]).split("· ")[-1]
			break
	if now != zone:
		zone = now
		if now != "":
			_hud.area(now)


func _go_coliseum() -> void:
	_going = true
	Dialogue.lock_players(get_tree(), true)
	Col.entry = "from_map"
	if _music:
		create_tween().tween_property(_music, "volume_db", -40.0, 0.6)
	_hud.fade_to(COLISEUM_SCENE)


# ==================================================================================
## Marcas pintadas sobre el suelo: línea de la calle, pasos cebra, líneas del parqueadero, bordillos.
class Marks extends Node2D:
	var map: Node2D

	func _ready() -> void:
		z_index = 1

	func _draw() -> void:
		var L: Dictionary = map.L
		for rd in L["roads"]:
			var r: Rect2 = map.rect_px(rd["rect"])
			var cx := r.get_center().x
			var y := r.position.y + 8.0
			while y < r.end.y:
				draw_rect(Rect2(cx - 3, y, 6, 40), Color(0.95, 0.85, 0.35))
				y += 96.0
			draw_rect(Rect2(r.position.x, r.position.y, 4, r.size.y), Color(0.95, 0.85, 0.35))
			draw_rect(Rect2(r.end.x - 4, r.position.y, 4, r.size.y), Color(0.95, 0.85, 0.35))
		for c in L["crosswalks"]:
			var r: Rect2 = map.rect_px(c)
			var x := r.position.x + 2.0
			while x < r.end.x:
				draw_rect(Rect2(x, r.position.y + 4, 12, r.size.y - 8), Color(0.95, 0.95, 0.95))
				x += 24.0
		for pk in L["parkings"]:
			var r: Array = pk["rect"]
			for yy in range(r[1] + 1, r[1] + r[3] - 2, 3):
				for xx in range(r[0] + 1, r[0] + r[2] - 1, 2):
					draw_line(Vector2(xx * 32, yy * 32), Vector2(xx * 32, (yy + 2) * 32), Color(0.92, 0.92, 0.92), 2.0)
		for p in L["plazas"]:  # bordillo amarillo como en las fotos
			var r: Rect2 = map.rect_px(p["rect"])
			draw_rect(r, Color(0.92, 0.8, 0.25, 0.9), false, 3.0)
		var hu: Rect2 = map.rect_px(L["huerto"])
		draw_rect(hu, Color(0.45, 0.32, 0.2), false, 4.0)


## Edificio en vista 3/4: techo arriba y fachada sur con puertas. Origen = borde sur, esquina izquierda.
class Building extends Node2D:
	const OLIVE := Color(0.75, 0.70, 0.24)
	const LIME := Color(0.63, 0.77, 0.2)
	var data: Dictionary
	var art: Texture2D

	func _draw() -> void:
		var r: Array = data["rect"]
		var w: float = r[2] * 32.0
		var h: float = r[3] * 32.0
		draw_rect(Rect2(6, -6, w, 10), Color(0, 0, 0, 0.25))   # sombra al pie
		if art:
			var s := w / art.get_width()
			var th := art.get_height() * s
			draw_texture_rect(art, Rect2(0, -th, w, th), false)
			return
		var acc := OLIVE
		match str(data.get("accent", "olive")):
			"lime":
				acc = LIME
			"awning":
				acc = Color(0.8, 0.25, 0.25)
		var fh := maxf(float(data.get("facade", 3)), r[3] * 0.5) * 32.0
		var roof := Rect2(0, -h, w, h - fh)
		if data.get("glass", false):
			draw_rect(Rect2(0, -h, w, h), Color(0.72, 0.88, 0.86))
			var i := 16.0
			while i < w:
				draw_line(Vector2(i, -h), Vector2(i, 0), Color(0.5, 0.68, 0.66), 2.0)
				i += 16.0
			draw_rect(Rect2(0, -h, w, h), Color(0.35, 0.5, 0.5), false, 3.0)
			draw_rect(Rect2(0, -10, w, 10), acc)
		else:
			draw_rect(roof, Color(0.84, 0.84, 0.81))
			draw_rect(Rect2(roof.position, Vector2(w, 10)), acc)
			draw_rect(roof, Color(0.55, 0.55, 0.53), false, 3.0)
			var x := 24.0
			while x < w - 40:
				draw_rect(Rect2(x, -h + 26, 22, 14), Color(0.7, 0.7, 0.68))   # equipos de aire
				x += 110.0
			draw_rect(Rect2(0, -fh, w, fh), Color(0.96, 0.95, 0.92))
			draw_rect(Rect2(0, -fh, w, 12), acc)                              # franja de color
			if str(data.get("accent", "")) == "awning":
				var k := 0.0
				while k < w:
					draw_rect(Rect2(k, -fh, 16, 22), Color(0.82, 0.22, 0.22) if int(k / 16) % 2 == 0 else Color(0.97, 0.97, 0.97))
					k += 16.0
			var floors := maxi(1, int(fh / 58.0))
			for f in floors:
				var wy := -fh + 22 + f * (fh - 30) / floors
				var wx := 14.0
				while wx < w - 24:
					draw_rect(Rect2(wx, wy, 22, 18), Color(0.27, 0.36, 0.44))
					draw_rect(Rect2(wx, wy, 22, 4), Color(0.4, 0.5, 0.58))
					wx += 40.0
			if data.get("vcols", false):     # columnas en V de Agropecuaria
				var cx := 0.0
				while cx <= w:
					draw_line(Vector2(cx, 0), Vector2(cx + 24, -fh * 0.45), acc, 6.0)
					draw_line(Vector2(cx + 48, 0), Vector2(cx + 24, -fh * 0.45), acc, 6.0)
					cx += 96.0
			draw_rect(Rect2(0, -fh, w, fh), Color(0.45, 0.45, 0.43), false, 2.0)
		for d in data.get("doors", []):
			var dx: float = (d["x"] - r[0]) * 32.0
			draw_rect(Rect2(dx - 4, -50, 72 if not data.get("glass", false) else 40, 50), Color(0.2, 0.15, 0.1))
			draw_rect(Rect2(dx, -46, 64 if not data.get("glass", false) else 32, 46), Color(0.42, 0.62, 0.7) if d["to"] != null else Color(0.38, 0.28, 0.2))


## Árbol: copa redonda vista desde arriba y tronco corto. Origen = pie del tronco.
class MapTree extends Node2D:
	var size := 1.0
	var kind := 0
	var art: Texture2D

	func _draw() -> void:
		var r := (art.get_width() * 0.3 if art else 34.0) * size
		draw_set_transform(Vector2(0, 2), 0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, r * 0.8, Color(0, 0, 0, 0.25))
		draw_set_transform(Vector2.ZERO)
		if art:
			var sz := Vector2(art.get_width(), art.get_height()) * size
			draw_texture_rect(art, Rect2(-sz.x * 0.5, -sz.y + 2, sz.x, sz.y), false)
			return
		draw_rect(Rect2(-5 * size, -26 * size, 10 * size, 26 * size), Color(0.38, 0.27, 0.18))
		var c := Vector2(0, -26 * size - r * 0.8)
		var dark := Color(0.17, 0.36, 0.17) if kind == 0 else Color(0.22, 0.4, 0.2)
		var mid := Color(0.24, 0.47, 0.22) if kind == 0 else Color(0.32, 0.52, 0.24)
		draw_circle(c + Vector2(0, 4), r, Color(0.1, 0.22, 0.1))
		draw_circle(c, r, dark)
		draw_circle(c + Vector2(-r * 0.25, -r * 0.25), r * 0.68, mid)
		draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.3, mid.lightened(0.18))


## Objetos chicos: banca con techito, asta, jardinera, auto. Origen = base.
class Prop extends Node2D:
	var kind := ""
	var art: Texture2D
	var tint := Color.WHITE
	var span := Vector2.ZERO

	func _draw() -> void:
		if art and kind == "planter":
			var n := maxi(1, roundi(span.x / art.get_width()))
			var wpart := span.x / n
			var hpart := art.get_height() * wpart / art.get_width()
			for i in n:
				draw_texture_rect(art, Rect2(i * wpart, -hpart, wpart, hpart), false)
			return
		if art:
			draw_texture(art, Vector2(-art.get_width() * 0.5, -art.get_height()))
			return
		match kind:
			"bench":
				draw_rect(Rect2(-30, -6, 60, 8), Color(0.5, 0.34, 0.2))
				draw_rect(Rect2(-28, -44, 4, 40), Color(0.35, 0.3, 0.28))
				draw_rect(Rect2(24, -44, 4, 40), Color(0.35, 0.3, 0.28))
				draw_rect(Rect2(-36, -56, 72, 14), Color(0.72, 0.24, 0.2))
				draw_rect(Rect2(-36, -56, 72, 4), Color(0.85, 0.36, 0.3))
			"flag":
				draw_rect(Rect2(-2, -110, 4, 110), Color(0.92, 0.92, 0.92))
				draw_colored_polygon(PackedVector2Array([Vector2(2, -110), Vector2(36, -102), Vector2(2, -92)]), Color(0.95, 0.78, 0.15))
			"planter":
				draw_rect(Rect2(0, -span.y, span.x, span.y), Color(0.6, 0.6, 0.56))
				draw_rect(Rect2(4, -span.y + 4, span.x - 8, span.y - 12), Color(0.28, 0.52, 0.24))
				var x := 6.0
				var i := 0
				while x < span.x - 10:
					draw_circle(Vector2(x + 4, -span.y + 14 + (i % 2) * 14), 5, [Color(0.86, 0.24, 0.24), Color(0.95, 0.8, 0.24), Color(0.36, 0.64, 0.3)][i % 3])
					x += 9.0
					i += 1
			"car":
				draw_rect(Rect2(-22, -48, 44, 46), Color(0.08, 0.08, 0.08))
				draw_rect(Rect2(-20, -46, 40, 42), tint)
				draw_rect(Rect2(-16, -38, 32, 12), Color(0.3, 0.42, 0.5))
				draw_rect(Rect2(-16, -22, 32, 10), tint.darkened(0.15))
				draw_rect(Rect2(-20, -8, 8, 4), Color(0.9, 0.2, 0.2))
				draw_rect(Rect2(12, -8, 8, 4), Color(0.9, 0.2, 0.2))


## Cerca de malla del sur (detrás se ven el estadio y las canchas).
class Fence extends Node2D:
	var width := 0.0
	var art: Texture2D

	func _draw() -> void:
		if art:
			var x0 := 0.0
			while x0 < width:
				draw_texture(art, Vector2(x0, -art.get_height()))
				x0 += art.get_width() - 2
			return
		draw_rect(Rect2(0, -30, width, 30), Color(0.5, 0.55, 0.55, 0.35))
		var x := 0.0
		while x <= width:
			draw_rect(Rect2(x - 2, -34, 4, 34), Color(0.3, 0.32, 0.32))
			x += 48.0
		draw_line(Vector2(0, -34), Vector2(width, -34), Color(0.3, 0.32, 0.32), 3.0)
		var y := -28.0
		while y < 0:
			draw_line(Vector2(0, y), Vector2(width, y), Color(0.55, 0.6, 0.6, 0.5), 1.0)
			y += 6.0


## HUD del mapa: nombre del área al entrar, aviso de la puerta cercana, fundido de salida.
class Hud extends CanvasLayer:
	const St := preload("res://scripts/ui/ui_style.gd")
	var map: Node
	var _area := ""
	var _area_t := 0.0
	var _fade := 0.0
	var _fading := false
	var _node: Node2D

	func _ready() -> void:
		layer = 6
		_node = Node2D.new()
		_node.draw.connect(_paint)
		add_child(_node)
		area("Facultad de Ciencias de la Vida y Tecnologías")

	func area(name: String) -> void:
		_area = name
		_area_t = 2.6

	func fade_to(scene: String) -> void:
		_fading = true
		var tw := create_tween()
		tw.tween_property(self, "_fade", 1.0, 0.7)
		tw.tween_callback(func() -> void: get_tree().change_scene_to_file(scene))

	func _process(delta: float) -> void:
		_area_t = maxf(0.0, _area_t - delta)
		_node.queue_redraw()

	func _paint() -> void:
		if _area_t > 0.0:
			var a := minf(1.0, _area_t * 1.5)
			_node.draw_rect(Rect2(0, 96, 1280, 56), Color(0, 0, 0, 0.45 * a))
			St.title(_node, Vector2(640, 134), _area, 30, Color(1.0, 0.92, 0.6, a), Color(0.08, 0.05, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, 1200)
		var d: Dictionary = map.near_door() if map else {}
		if not d.is_empty() and not _fading:
			var txt := "%s  %s" % [GameState.btn("interact"), d["label"] if d["to"] != null else d["where"]]
			_node.draw_rect(Rect2(440, 600, 400, 44), Color(0, 0, 0, 0.6))
			St.title(_node, Vector2(640, 630), txt, 22, Color(1, 1, 1), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 390, 0.0)
		if _fade > 0.0:
			_node.draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, _fade))
