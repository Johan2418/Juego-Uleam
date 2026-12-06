extends Node2D
## AYUDAS (modo Historia): se desbloquean en el final de MEMORY LEAK (GameState.story "help_sudo";
## en Historia abierta están siempre). En cualquier pelea de jefe (menos contra el propio Sudo),
## pulsar {help} (H / LT) con la carga llena llama a SUDO: aparece con un rayo verde junto al jugador,
## lanza uno de sus ataques de los modelos GPT contra el jefe y se va.
##   TERRA  placas tectónicas: una grieta de lava corre hasta el jefe (4 de daño)
##   LUNA   tres lunas que orbitan y se estrellan contra el jefe (1 + 1 + 2)
##   SOL    llamarada: un chorro de fuego del Sol al jefe (2 + 2)
## Todo con arte generado: rayo/datos/cósmico/fuego/sol de Sudo y las grietas de lava ("forge").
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
	# durante el final de un jefe (su propia secuencia con Sudo) no se puede llamar
	if str(b.get("state")) == "final":
		if _hud:
			_hud.deny = 1.0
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
	sudo.pose = "arrive"
	_sfx("fxbolt", spot, 1.4, [4, 5, 6, 7], 12.0, true)
	await get_tree().create_timer(0.3).timeout
	sudo.pose = "shout"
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
	await get_tree().create_timer(0.6).timeout
	sudo.pose = "leave"
	await get_tree().create_timer(0.35).timeout
	# se va en su rayo verde (el rayo al revés) y una nube de datos
	if is_instance_valid(sudo):
		_sfx("fxbolt", sudo.global_position, 1.3, [4, 3, 2, 1, 0], 14.0, true)
		_sfx("fxdata", sudo.global_position + Vector2(0, -70), 0.9, [0, 1, 2, 4, 5, 6, 7], 14.0)
		var tw := sudo.create_tween()
		tw.tween_property(sudo, "modulate:a", 0.0, 0.25)
		tw.tween_callback(sudo.queue_free)
	busy = false


func _hit(b: Node2D, dmg: int, from: Vector2) -> void:
	if b != null and is_instance_valid(b) and b.has_method("take_hit"):
		b.call("take_hit", dmg, from)


func _core(b: Node2D) -> Vector2:
	if b.has_method("lock_point"):
		return b.call("lock_point")
	return b.global_position + Vector2(0, -80)


## Animación de un efecto de Sudo (boss_sudo_<prefix>_N) en la arena.
func _sfx(prefix: String, at: Vector2, k: float, frames: Array = [0, 1, 2, 3, 4, 5, 6, 7], fps: float = 14.0, ground: bool = false, rot: float = 0.0, z: int = 10) -> Node2D:
	var an := SudoFx.Anim.new()
	an.prefix = prefix
	an.frames = frames
	an.fps = fps
	an.k = k
	an.ground = ground
	an.rot = rot
	arena.add_child(an)
	an.z_index = z
	an.global_position = at
	return an


func _terra(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "slam")
	await get_tree().create_timer(0.25).timeout
	var from := sudo.global_position
	var to := b.global_position
	Epic.cam_punch(get_tree(), 0.04, 0.2)
	_sfx("fxfire", from + Vector2(0, -10), 0.6, [0, 1, 2, 3], 16.0)
	# la placa se abre: grietas de lava que hacen erupción una tras otra hasta el jefe
	for i in 8:
		var p := from.lerp(to, (i + 1) / 8.0) + Vector2(randf_range(-10, 10), randf_range(-6, 6))
		Fx.FxAnim.play(arena, "forge", p, 120.0 + i * 8.0, 0.55, true, 6)
		await get_tree().create_timer(0.05).timeout
	if is_instance_valid(b):
		_sfx("fxfire", b.global_position + Vector2(0, -50), 1.5, [1, 2, 3, 4, 5, 6, 7], 14.0)
		Fx.FxAnim.play(arena, "forge", b.global_position, 240.0, 0.6, true, 7)
		Epic.cam_punch(get_tree(), 0.06, 0.25)
		_hit(b, 4, from)
	await get_tree().create_timer(0.35).timeout


func _luna(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "invoke")
	var moons: Array = []
	var center := sudo.global_position + Vector2(0, -120)
	for i in 3:
		var m := Fx.Astro.new()
		m.kind = "luna"
		arena.add_child(m)
		m.global_position = center
		moons.append(m)
		_sfx("fxcosmic", center, 0.35, [0, 1, 2], 14.0)
	# las lunas salen y orbitan alrededor de Sudo antes de lanzarse
	var orbit := create_tween()
	orbit.tween_method(func(v: float) -> void:
		for j in moons.size():
			var mm: Node2D = moons[j]
			if is_instance_valid(mm):
				var ang := TAU * j / 3.0 + v * TAU * 1.2
				var rad := 70.0 * minf(1.0, v * 3.0)
				mm.global_position = center + Vector2(cos(ang) * rad, sin(ang) * rad * 0.45), 0.0, 1.0, 0.7)
	await orbit.finished
	for i in 3:
		var m: Node2D = moons[i]
		if not is_instance_valid(b) or not is_instance_valid(m):
			break
		sudo.set("pose", "throw")
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", _core(b), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await tw.finished
		_sfx("fxcosmic", m.global_position, 0.75 if i < 2 else 1.1, [2, 3, 4, 5, 6, 7], 16.0, false, 0.0, 11)
		m.queue_free()
		_hit(b, 2 if i == 2 else 1, sudo.global_position)
		await get_tree().create_timer(0.12).timeout
		sudo.set("pose", "invoke")
	for m in moons:
		if is_instance_valid(m):
			m.queue_free()


func _sol(sudo: Node2D, b: Node2D) -> void:
	sudo.set("pose", "charge")
	var sun := Fx.Astro.new()
	sun.kind = "sol"
	arena.add_child(sun)
	sun.global_position = sudo.global_position + Vector2(0, -150)
	# el Sol crece y se enciende (cuadros 0-4 del sol de Sudo) antes de escupir la llamarada
	var grow := _sfx("fxsun", sun.global_position, 0.8, [0, 1, 2, 3, 4, 3, 4], 12.0, false, 0.0, 11)
	sun.size = 10.0
	create_tween().tween_property(sun, "size", 26.0, 0.5)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(grow):
		grow.queue_free()
	sudo.set("pose", "throw")
	var beam := Fx.FlareStream.new()
	beam.a = sun.global_position
	beam.target = b
	arena.add_child(beam)
	for i in 2:
		await get_tree().create_timer(0.3).timeout
		if is_instance_valid(b):
			_hit(b, 2, sun.global_position)
			_sfx("fxfire", _core(b), 1.0, [2, 3, 4, 5, 6, 7], 16.0, false, 0.0, 11)
	await get_tree().create_timer(0.25).timeout
	beam.queue_free()
	_sfx("fxsun", sun.global_position, 0.9, [7, 6, 5], 10.0)
	sun.queue_free()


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
	## Centro del icono: a la derecha del panel del jugador 1 (14 + 380 + 14 + radio 38), centrado en su alto.
	const PANEL_SPOT := Vector2(446, 654)
	var help: Node
	var deny := 0.0
	var locked := false      ## el jefe está en su final: la ayuda se dibuja deshabilitada
	var sub_text := ""       ## lo último que dice debajo de AYUDA (lo leen las pruebas)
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
		# justo a la derecha del panel del jugador 1 (player_hud.gd: x 14, ancho 380, alto 104, abajo a la
		# izquierda); el panel del jugador 2 (cooperativo) está abajo a la derecha, así que no se tapan.
		var c := PANEL_SPOT + Vector2(sin(deny * 30.0) * 5.0 * deny, 0)
		var k: float = help.charge
		# en el final de cualquier jefe call_sudo está bloqueado: no prometer una ayuda que no llega
		var b: Node2D = help.call("_boss")
		locked = b != null and str(b.get("state")) == "final"
		var full: bool = help.ready_now() and not locked
		var t: float = help.t
		var grey := Color(0.42, 0.44, 0.43)
		_c.draw_circle(c, 34, Color(0.05, 0.05, 0.05, 0.9) if locked else Color(0.03, 0.06, 0.05, 0.9))
		if _face:
			var sz := Vector2(52, 52)
			var tint := Color(0.3, 0.3, 0.3, 0.7) if locked else Color(1, 1, 1, 1.0 if full else 0.45)
			_c.draw_texture_rect(_face, Rect2(c - sz * 0.5, sz), false, tint)
		else:
			_c.draw_string(ThemeDB.fallback_font, c + Vector2(-30, 6), "SUDO", HORIZONTAL_ALIGNMENT_CENTER, 60, 14, grey if locked else GREEN)
		if locked:
			_c.draw_arc(c, 34, 0, TAU, 40, grey, 4.0)
			_c.draw_line(c + Vector2(-22, 22), c + Vector2(22, -22), Color(0.6, 0.62, 0.6, 0.85), 4.0)
		else:
			_c.draw_arc(c, 34, -PI * 0.5, -PI * 0.5 + TAU * k, 40, GREEN if full else Color(0.3, 0.6, 0.4), 4.0)
		if full:
			_c.draw_arc(c, 38 + 3 * sin(t * 6.0), 0, TAU, 40, Color(GREEN, 0.5), 2.0)
		var f := ThemeDB.fallback_font
		var label := "%s  AYUDA" % GameState.btn("help") if GameState else "AYUDA"
		_c.draw_string_outline(f, Vector2(c.x + 42, c.y + 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.85))
		_c.draw_string(f, Vector2(c.x + 42, c.y + 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, grey if locked else (GREEN if full else Color(0.7, 0.8, 0.75)))
		var sub := "BLOQUEADA" if locked else ("¡LISTA!" if full else ("en camino..." if help.busy else "%d %%" % int(k * 100.0)))
		sub_text = sub
		_c.draw_string(f, Vector2(c.x + 42, c.y + 24), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.7))
