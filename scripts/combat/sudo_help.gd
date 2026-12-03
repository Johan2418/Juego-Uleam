extends Node2D
## AYUDAS (modo Historia): se desbloquean en el final de MEMORY LEAK (GameState.story "help_sudo";
## en Historia abierta están siempre). En cualquier pelea de jefe (menos contra el propio Sudo),
## pulsar {help} (H / LT) con la carga llena llama a SUDO: aparece con un rayo verde junto al jugador,
## lanza uno de sus ataques de los modelos GPT contra el jefe y se va.
##   TERRA  placas tectónicas: una grieta de lava corre hasta el jefe (4 de daño)
##   LUNA   tres lunas que orbitan y se estrellan contra el jefe (1 + 1 + 2)
##   SOL    llamarada: un rayo de fuego del Sol al jefe (2 + 2)
## La carga se llena con el tiempo (COOLDOWN s) y un poco con cada golpe que das (`on_damage`).
## La arena (boss_arena.gd) lo crea con `SudoHelp.attach(arena)`. Sin class_name: cargar con preload.

const Fx := preload("res://scripts/combat/boss_leak_fx.gd")
const SudoFx := preload("res://scripts/combat/boss_sudo_fx.gd")
const Epic := preload("res://scripts/combat/epic_fx.gd")
const GameFeel := preload("res://scripts/combat/game_feel.gd")
const Dialogue := preload("res://scripts/story/dialogue.gd")

const COOLDOWN := 40.0
const GREEN := Color(0.45, 1.0, 0.65)
const ATTACKS := ["terra", "luna", "sol"]
const LINES := {
	"terra": "¡Terra! Placas tectónicas.",
	"luna": "¡Luna! A orbitar.",
	"sol": "¡Sol! Llamarada.",
}

var arena: Node
var charge := 0.5
var busy := false
var t := 0.0
var _hud: Hud
var _last := ""
var uses := 0


## ¿Están desbloqueadas las ayudas en el modo actual?
static func unlocked() -> bool:
	if GameState == null or not GameState.is_story():
		return false
	return GameState.all_unlocked() or bool(GameState.story_get("help_sudo", false))


static func attach(the_arena: Node) -> Node:
	var h = load("res://scripts/combat/sudo_help.gd").new()
	h.arena = the_arena
	the_arena.add_child(h)
	return h


func _ready() -> void:
	_hud = Hud.new()
	_hud.help = self
	add_child(_hud)


func ready_now() -> bool:
	return charge >= 1.0 and not busy


func _boss() -> Node2D:
	var b: Variant = arena.get("boss") if arena else null
	return b as Node2D if b != null and is_instance_valid(b) else null


func _can_call() -> bool:
	var b := _boss()
	if b == null or not ready_now():
		return false
	if arena and (bool(arena.get("_over")) or not bool(arena.get("_fighting"))):
		return false
	return str(b.get("state")) not in ["intro", "dead", "final", "paused", "transition"]


## Lo llama la arena al hacerle daño al jefe: la carga sube un poco más rápido.
func on_damage(amount: int) -> void:
	if not busy:
		charge = minf(1.0, charge + amount * 0.008)


func _process(delta: float) -> void:
	t += delta
	if not busy:
		charge = minf(1.0, charge + delta / COOLDOWN)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_action_pressed("help"):
		return
	if _can_call():
		get_viewport().set_input_as_handled()
		call_sudo()
	elif not ready_now() and _hud:
		_hud.deny = 1.0


## Llama a Sudo (también lo usan las pruebas).
func call_sudo(kind: String = "") -> void:
	var b := _boss()
	if b == null or busy:
		return
	busy = true
	charge = 0.0
	uses += 1
	if kind == "":
		var bag := ATTACKS.duplicate()
		bag.erase(_last)
		kind = str(bag[randi() % bag.size()])
	_last = kind
	var pl: Node2D = arena.get("player") as Node2D
	var base := pl.global_position if pl and is_instance_valid(pl) else Vector2(0, 200)
	var side := -1.0 if base.x > 0.0 else 1.0
	var arect: Rect2 = arena.get("ARENA") if arena.get("ARENA") != null else Rect2(-520, -330, 1040, 660)
	var spot := Vector2(clampf(base.x + side * 90.0, arect.position.x + 60.0, arect.end.x - 60.0), clampf(base.y, arect.position.y + 120.0, arect.end.y - 30.0))
	# llega con su rayo verde
	var bolt := SudoFx.Bolt.new()
	bolt.harmless = true
	bolt.warn = 0.25
	bolt.r = 40.0
	arena.add_child(bolt)
	bolt.global_position = spot
	await get_tree().create_timer(0.27).timeout
	var sudo := Fx.SudoAlly.new()
	arena.add_child(sudo)
	sudo.global_position = spot
	sudo.pose = "shout"
	Epic.ring(arena, spot, GREEN, 200.0, 0.45, 8.0)
	var bubble := Bubble.new()
	bubble.text = str(LINES[kind])
	sudo.add_child(bubble)
	await get_tree().create_timer(0.45).timeout
	b = _boss()
	if b != null:
		match kind:
			"terra":
				await _terra(sudo, b)
			"luna":
				await _luna(sudo, b)
			_:
				await _sol(sudo, b)
	sudo.pose = "thumb"
	await get_tree().create_timer(0.5).timeout
	var tw := sudo.create_tween()
	tw.tween_property(sudo, "modulate:a", 0.0, 0.35)
	tw.tween_callback(sudo.queue_free)
	Epic.burst(arena, spot + Vector2(0, -60), GREEN, 14, 200.0)
	busy = false


func _hit(b: Node2D, dmg: int, from: Vector2) -> void:
	if b != null and is_instance_valid(b) and b.has_method("take_hit"):
		b.call("take_hit", dmg, from)


func _core(b: Node2D) -> Vector2:
	if b.has_method("lock_point"):
		return b.call("lock_point")
	return b.global_position + Vector2(0, -80)


func _terra(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "slam")
	var from := sudo.global_position
	var to := b.global_position
	Epic.cam_punch(get_tree(), 0.04, 0.2)
	for i in 8:
		var p := from.lerp(to, (i + 1) / 8.0)
		Epic.burst(arena, p, Color(1, 0.5, 0.15), 10, 260.0)
		Epic.scorch(arena, p, Color(1, 0.45, 0.1), 30.0, 1.6)
		GameFeel.dust(arena, p, 4, Vector2.ZERO, 5.0, Vector2(20, 5))
		await get_tree().create_timer(0.05).timeout
	if is_instance_valid(b):
		Epic.ring(arena, b.global_position, Color(1, 0.55, 0.2), 200.0, 0.4, 10.0)
		_hit(b, 4, from)
	await get_tree().create_timer(0.3).timeout


func _luna(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "invoke")
	var moons: Array = []
	for i in 3:
		var m := Fx.Astro.new()
		m.kind = "luna"
		arena.add_child(m)
		m.global_position = sudo.global_position + Vector2(cos(TAU * i / 3.0) * 50.0, -120 + sin(TAU * i / 3.0) * 25.0)
		moons.append(m)
	await get_tree().create_timer(0.5).timeout
	for i in 3:
		var m: Node2D = moons[i]
		if not is_instance_valid(b) or not is_instance_valid(m):
			break
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", _core(b), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		Epic.burst(arena, m.global_position, Color(0.85, 0.85, 1.0), 12, 260.0)
		m.queue_free()
		_hit(b, 2 if i == 2 else 1, sudo.global_position)
		await get_tree().create_timer(0.12).timeout
	for m in moons:
		if is_instance_valid(m):
			m.queue_free()


func _sol(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "charge")
	var sun := Fx.Astro.new()
	sun.kind = "sol"
	arena.add_child(sun)
	sun.global_position = sudo.global_position + Vector2(0, -150)
	Epic.charge(arena, sun.global_position, Color(1, 0.7, 0.2), 0.5, 90.0)
	await get_tree().create_timer(0.5).timeout
	var beam := FlareLine.new()
	beam.a = sun.global_position
	beam.target = b
	arena.add_child(beam)
	for i in 2:
		await get_tree().create_timer(0.3).timeout
		if is_instance_valid(b):
			_hit(b, 2, sun.global_position)
			Epic.burst(arena, _core(b), Color(1, 0.6, 0.2), 14, 300.0)
	await get_tree().create_timer(0.25).timeout
	beam.queue_free()
	sun.queue_free()


class FlareLine extends Node2D:
	var a := Vector2.ZERO
	var target: Node2D
	var t := 0.0

	func _ready() -> void:
		z_index = 8

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if target == null or not is_instance_valid(target):
			return
		var b: Vector2 = target.global_position + Vector2(0, -80)
		var w := 26.0 + sin(t * 50.0) * 4.0
		draw_line(a - global_position, b - global_position, Color(1, 0.5, 0.1, 0.5), w * 1.8)
		draw_line(a - global_position, b - global_position, Color(1, 0.8, 0.3, 0.9), w)
		draw_line(a - global_position, b - global_position, Color(1, 1, 0.9), w * 0.35)


class Bubble extends Node2D:
	var text := ""
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -190)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		var a := clampf(t / 0.15, 0.0, 1.0)
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.03, 0.08, 0.05, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.45, 1.0, 0.65, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.75, 1.0, 0.85, a))


## Icono de la ayuda (abajo a la izquierda): retrato de Sudo, anillo de carga y el botón.
class Hud extends CanvasLayer:
	var help: Node
	var deny := 0.0
	var _c: Control
	var _face: Texture2D

	func _ready() -> void:
		layer = 6
		_c = Control.new()
		_c.size = Vector2(1280, 720)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_paint)
		add_child(_c)
		_face = Dialogue.portrait("SUDO", "smile")

	func _process(delta: float) -> void:
		deny = maxf(0.0, deny - delta * 2.5)
		_c.queue_redraw()

	func _paint() -> void:
		if help == null:
			return
		var c := Vector2(54, 640) + Vector2(sin(deny * 30.0) * 5.0 * deny, 0)
		var k: float = help.charge
		var full: bool = help.ready_now()
		var t: float = help.t
		_c.draw_circle(c, 34, Color(0.03, 0.06, 0.05, 0.9))
		if _face:
			var sz := Vector2(52, 52)
			_c.draw_texture_rect(_face, Rect2(c - sz * 0.5, sz), false, Color(1, 1, 1, 1.0 if full else 0.45))
		else:
			_c.draw_string(ThemeDB.fallback_font, c + Vector2(-30, 6), "SUDO", HORIZONTAL_ALIGNMENT_CENTER, 60, 14, GREEN)
		_c.draw_arc(c, 34, -PI * 0.5, -PI * 0.5 + TAU * k, 40, GREEN if full else Color(0.3, 0.6, 0.4), 4.0)
		if full:
			_c.draw_arc(c, 38 + 3 * sin(t * 6.0), 0, TAU, 40, Color(GREEN, 0.5), 2.0)
		var f := ThemeDB.fallback_font
		var label := "%s  AYUDA" % GameState.btn("help") if GameState else "AYUDA"
		_c.draw_string_outline(f, Vector2(c.x + 42, c.y + 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.85))
		_c.draw_string(f, Vector2(c.x + 42, c.y + 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GREEN if full else Color(0.7, 0.8, 0.75))
		var sub := "¡LISTA!" if full else ("en camino..." if help.busy else "%d %%" % int(k * 100.0))
		_c.draw_string(f, Vector2(c.x + 42, c.y + 24), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
