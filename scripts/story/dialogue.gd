extends CanvasLayer
## Caja de diálogo estilo RPG con retrato (la usa el modo Historia: Sudo en el coliseo y en su arena).
##   var d := Dialogue.say(self, [["SUDO", "¡Hola!", "smile"], ...], ["Sí", "No"])
##   await d.finished      # d.choice = opción elegida (-1 si no había opciones)
## Cada línea: [quién, texto, ánimo]. Texto con {acción} -> botón ("[J]") vía GameState.btn.
## interact / ataque / Enter: completa el texto o pasa a la siguiente. Esc / Select: salta lo que queda
## (si hay opciones, va directo a ellas). Las opciones se eligen con arriba/abajo.
## Retratos: assets/sprites/portraits/<quién>_<ánimo>.png (grokbot, GROKBOT_SUDO_HISTORIA.md);
## si no existen, se recorta la cabeza de la pose de pie del boss.
## Sin class_name: cargar con preload.

signal finished
signal line_shown(index: int)

const Style := preload("res://scripts/ui/ui_style.gd")
const Spr := preload("res://scripts/combat/boss_sprites.gd")
const PORTRAIT := "res://assets/sprites/portraits/%s_%s.png"
const CPS := 48.0
const BOX := Rect2(190, 510, 940, 186)
## Color del nombre de cada personaje.
const NAME_COL := {"SUDO": Color(0.45, 1.0, 0.65)}

var lines: Array = []
var choices: Array = []
var choice := -1
## false = no se puede saltar con Esc.
var skippable := true
var _i := 0
var _shown := 0.0
var _sel := 0
var _t := 0.0
var _open := 0.0
var _closing := false
var _paint: Node2D
var _font: Font
static var _portraits: Dictionary = {}
## Pruebas: si es >= 0, avanza solo cada tantos segundos y elige esta opción.
static var auto_choice := -1


static func say(parent: Node, the_lines: Array, the_choices: Array = []) -> Node:
	var d = load("res://scripts/story/dialogue.gd").new()
	d.lines = the_lines
	d.choices = the_choices
	parent.add_child(d)
	return d


## Bloquea o suelta a los jugadores mientras se habla.
static func lock_players(tree: SceneTree, on: bool) -> void:
	for p in tree.get_nodes_in_group("player"):
		if not is_instance_valid(p):
			continue
		p.set_physics_process(not on)
		p.set_process_unhandled_input(not on)
		if on and p is CharacterBody2D:
			(p as CharacterBody2D).velocity = Vector2.ZERO


static func portrait(who: String, mood: String) -> Texture2D:
	var key := who + "_" + mood
	if _portraits.has(key):
		return _portraits[key]
	var id := who.to_lower()
	var t: Texture2D = null
	for m in [mood, "neutral"]:
		var path := PORTRAIT % [id, m]
		if ResourceLoader.exists(path):
			t = load(path)
			break
	if t == null and id == "sudo":
		# provisional: la cabeza de la pose de pie (106x214, cabeza arriba)
		var src := Spr.tex("boss_sudo_idle_0")
		if src:
			var at := AtlasTexture.new()
			at.atlas = src
			at.region = Rect2(18, 0, 66, 66)
			t = at
	_portraits[key] = t
	return t


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Segoe UI", "Arial", "Liberation Sans", "DejaVu Sans"])
	sf.font_weight = 600
	_font = sf
	_paint = Node2D.new()
	_paint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_paint.draw.connect(_draw_box)
	add_child(_paint)
	if lines.is_empty():
		_i = 0
	line_shown.emit(0)


func _text(i: int) -> String:
	if i >= lines.size():
		return ""
	return keys_in(str(lines[i][1]))


## {acción} -> [botón]
static func keys_in(text: String) -> String:
	var s := text
	var a := s.find("{")
	while a >= 0:
		var b := s.find("}", a)
		if b < 0:
			break
		var action := s.substr(a + 1, b - a - 1)
		var key := GameState.btn(action)
		if GameState.coop:
			var k1 := GameState.btn_for(1, action)
			var k2 := GameState.btn_for(2, action)
			key = k1 if k1 == k2 else "%s / %s" % [k1, k2]
		s = s.substr(0, a) + "[" + key + "]" + s.substr(b + 1)
		a = s.find("{")
	return s


func at_choices() -> bool:
	return _i >= lines.size() and not choices.is_empty()


func _process(delta: float) -> void:
	_t += delta
	_open = move_toward(_open, 0.0 if _closing else 1.0, delta * 6.0)
	if _closing and _open <= 0.0:
		finished.emit()
		queue_free()
		return
	if _i < lines.size():
		_shown = minf(_shown + delta * CPS, float(_text(_i).length()))
	if auto_choice >= 0 and not _closing and fmod(_t, 0.25) < delta:
		if at_choices():
			_sel = clampi(auto_choice, 0, choices.size() - 1)
			_pick()
		else:
			_next()
	_paint.queue_redraw()


func _input(event: InputEvent) -> void:
	if _closing or event.is_echo():
		return
	var accept: bool = event.is_action_pressed("interact") or event.is_action_pressed("action_primary") \
		or event.is_action_pressed("ui_accept") \
		or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	if at_choices():
		if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
			_sel = (_sel + choices.size() - 1) % choices.size()
		elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
			_sel = (_sel + 1) % choices.size()
		elif accept:
			_pick()
		elif not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
			return
		get_viewport().set_input_as_handled()
		return
	if accept:
		_next()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("back") and skippable:
		_i = lines.size()
		if choices.is_empty():
			_close()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		# nada más llega a los jugadores mientras se habla
		get_viewport().set_input_as_handled()


func _next() -> void:
	if _i < lines.size() and _shown < float(_text(_i).length()):
		_shown = float(_text(_i).length())
		return
	_i += 1
	_shown = 0.0
	if _i >= lines.size():
		if choices.is_empty():
			_close()
	else:
		line_shown.emit(_i)


func _pick() -> void:
	choice = _sel
	_close()


func _close() -> void:
	_closing = true


## Sin retrato (SISTEMA y otras voces sin cara): un prompt de terminal ">_" con el cursor parpadeando,
## en el color del borde de la caja.
func _draw_prompt_icon(ci: CanvasItem, pr: Rect2, col: Color) -> void:
	var c := pr.get_center() + Vector2(-8, 0)
	var w := 7.0
	var chev := PackedVector2Array([c + Vector2(-38, -26), c + Vector2(-8, 0), c + Vector2(-38, 26)])
	ci.draw_polyline(chev, col, w, false)
	if fmod(_t, 1.0) < 0.6:
		ci.draw_rect(Rect2(c + Vector2(4, 16), Vector2(34, w)), col)


func _draw_box() -> void:
	var ci := _paint
	var k := _open
	if k <= 0.01:
		return
	var idx := mini(_i, lines.size() - 1)
	if idx < 0:
		return
	var line: Array = lines[idx]
	var who := str(line[0])
	var mood := str(line[2]) if line.size() > 2 else "neutral"
	var r := Rect2(BOX.position + Vector2(0, (1.0 - k) * 60.0), BOX.size)
	var col_edge := Color(0.45, 1.0, 0.65, k) if who == "SUDO" else Color(1.0, 0.85, 0.35, k)
	ci.draw_colored_polygon(Style.slanted(r, 22), Color(0.03, 0.05, 0.08, 0.93 * k))
	ci.draw_polyline(Style.slanted(r, 22) + PackedVector2Array([Style.slanted(r, 22)[0]]), col_edge, 4.0)
	# retrato
	var pr := Rect2(r.position + Vector2(30, 18), Vector2(150, 150))
	ci.draw_rect(pr, Color(0.1, 0.14, 0.2, k))
	var tex := portrait(who, mood)
	if tex:
		var ts := tex.get_size()
		var sc := minf(pr.size.x / ts.x, pr.size.y / ts.y)
		var sz := ts * sc
		var bob := sin(_t * 9.0) * 1.5 if (_i < lines.size() and _shown < float(_text(_i).length())) else 0.0
		ci.draw_texture_rect(tex, Rect2(pr.position + (pr.size - sz) * 0.5 + Vector2(0, bob), sz), false, Color(1, 1, 1, k))
	else:
		_draw_prompt_icon(ci, pr, col_edge)
	ci.draw_rect(pr, col_edge, false, 3.0)
	# nombre
	Style.title(ci, r.position + Vector2(210, 42), who, 30, NAME_COL.get(who, Color(1.0, 0.9, 0.4)) * Color(1, 1, 1, k), Color(0.02, 0.03, 0.05, k), HORIZONTAL_ALIGNMENT_LEFT, -1)
	# texto (máquina de escribir)
	var full := _text(idx) if _i < lines.size() else _text(lines.size() - 1)
	var vis := full.substr(0, int(_shown)) if _i < lines.size() else full
	ci.draw_multiline_string(_font, r.position + Vector2(212, 82), vis, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 260, 22, -1, Color(0.95, 0.97, 1.0, k))
	# indicador / ayuda
	if _i < lines.size() and _shown >= float(full.length()):
		var ay := r.end.y - 22 + sin(_t * 7.0) * 3.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(r.end.x - 60, ay - 6), Vector2(r.end.x - 44, ay - 6), Vector2(r.end.x - 52, ay + 4)]), col_edge)
	if skippable and not at_choices():
		Style.title(ci, Vector2(r.end.x - 70, r.position.y - 8), "%s saltar" % GameState.btn("back"), 15, Color(0.8, 0.85, 0.95, 0.8 * k), Color(0.02, 0.03, 0.05, k), HORIZONTAL_ALIGNMENT_RIGHT, -1, 0.0)
	# opciones
	if at_choices():
		var n := choices.size()
		for i in n:
			var cr := Rect2(r.end.x - 430, r.position.y - 14 - (n - i) * 52, 400, 44)
			var on := i == _sel
			ci.draw_colored_polygon(Style.slanted(cr, 14), Color(0.05, 0.03, 0.12, 0.92 * k) if on else Color(0.03, 0.03, 0.06, 0.8 * k))
			ci.draw_polyline(Style.slanted(cr, 14) + PackedVector2Array([Style.slanted(cr, 14)[0]]), Color(1.0, 0.85, 0.3, k) if on else Color(0.4, 0.4, 0.55, k), 3.0 if on else 2.0)
			if on:
				var ax := cr.position.x - 20.0 + sin(_t * 8.0) * 4.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(ax, cr.position.y + 12), Vector2(ax + 14, cr.position.y + 22), Vector2(ax, cr.position.y + 32)]), Color(1.0, 0.85, 0.3, k))
			Style.title(ci, cr.position + Vector2(cr.size.x * 0.5, 32), str(choices[i]), 24 if on else 21,
				Color(1.0, 0.92, 0.35, k) if on else Color(0.75, 0.75, 0.88, k), Color(0.05, 0.03, 0.1, k), HORIZONTAL_ALIGNMENT_CENTER, cr.size.x - 20)
