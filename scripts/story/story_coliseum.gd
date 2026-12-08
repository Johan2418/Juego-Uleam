extends "res://scripts/combat/training.gd"
## Modo HISTORIA / HISTORIA ABIERTA: el coliseo de entrenamiento con SUDO de guía.
## 1. Primera vez (o hasta vencerlo): Sudo se presenta y ofrece el tutorial (se puede saltar).
## 2. Tutorial: las mismas 9 lecciones de training.gd, cada una presentada por Sudo. Hablarle a mitad
##    de camino permite saltar lo que queda.
## 3. Al terminar (o saltar): "te voy a poner a prueba" -> pelea contra Sudo (boss_arena.gd con story = true).
## 4. Al vencerlo NO desaparece: dice que estás listo y se vuelve aquí. Desde entonces el coliseo es el
##    punto de partida de la historia: hablarle = repetir el tutorial o volver a pelear; la puerta del fondo
##    sigue la historia (Historia abierta: abierta desde el principio).
## Escena: scenes/story/coliseum.tscn. Esc vuelve a la portada.
## TECNOLOGÍA (casa abierta): el mismo tutorial; al terminar (o saltar) el duelo con Sudo es opcional (Sí/No)
## y la puerta del fondo lleva a la expo (scenes/tech/tech_hub.tscn). El progreso vive en GameState.tech_session.

const Dialogue := preload("res://scripts/story/dialogue.gd")
const SudoNpc := preload("res://scripts/story/sudo_npc.gd")
const ARENA_SCRIPT := "res://scripts/combat/boss_arena.gd"
const ARENA_SCENE := "res://scenes/combat/boss_test.tscn"
const MAP_SCENE := "res://scenes/story/fcvt_map.tscn"
const HUB_SCENE := "res://scenes/tech/tech_hub.tscn"
## Cerca de donde aparece el jugador (0, 220), para que se vea desde el principio.
const SUDO_HOME := Vector2(140, 120)
const TALK_DIST := 95.0

## Cómo se llegó aquí: "" desde la portada, "after_win" / "after_lose" / "fled" desde la pelea con Sudo,
## "from_map" desde el mapa de la facultad (fcvt_map.gd).
static var entry: String = ""

var sudo: Node2D
## true mientras corre el tutorial guiado.
var _tutorial := false
var _talking := false
var _talk_cd := 0.0
var _sudo_near := false
var _banner: Banner


func _ready() -> void:
	super._ready()
	_done = false
	sudo = SudoNpc.new()
	sudo.position = SUDO_HOME
	add_child(sudo)
	_banner = Banner.new()
	add_child(_banner)
	# por defecto, coliseo libre (todas las lecciones "hechas", el sparring pega)
	_lesson = LESSONS.size()
	_sparring.set("attacks", true)
	var how := entry
	entry = ""
	if how == "from_map":   # vuelve por la puerta del fondo
		for i in players.size():
			(players[i] as Node2D).position = DOOR_POS + Vector2(-40.0 + 80.0 * i if players.size() == 2 else 0.0, 110.0)
			var cam := (players[i] as Node).get_node_or_null("Camera2D") as Camera2D
			if cam:
				cam.reset_smoothing()
	_start.call_deferred(how)


func _start(how: String) -> void:
	await get_tree().create_timer(0.5).timeout
	match how:
		"from_map":
			pass
		"after_win":
			sudo.set_pose("thumb")
			var win_line := "La expo te espera por la puerta del fondo. ¡Elige tu IA!" if GameState.is_tech() 					else "La historia sigue por la puerta del fondo. ¡Éxito allá afuera!"
			await _say([["SUDO", win_line, "proud"]])
			sudo.set_pose("idle")
		"after_lose", "fled":
			sudo.set_pose("arms")
			var c := await _say([
				["SUDO", "Tranquilo, nadie me gana a la primera." if how == "after_lose" else "¿Te fuiste a mitad de la prueba? Bueno, respira.", "smile"],
				["SUDO", "¿Qué hacemos?", "neutral"],
			], ["Pelear otra vez", "Repasar el tutorial", "Dar una vuelta"])
			sudo.set_pose("idle")
			if c == 0:
				_go_arena()
			elif c == 1:
				_begin_tutorial(true)
		_:
			if GameState.story_past_sudo() and bool(GameState.story_get("sudo_beaten", false)):
				sudo.set_pose("wave")
				await _say([["SUDO", "¡Volviste! Háblame si quieres repasar o medirte otra vez conmigo.", "smile"]])
				sudo.set_pose("idle")
			else:
				await _intro()


## Primera vez: se presenta y ofrece el tutorial.
func _intro() -> void:
	sudo.set_pose("wave")
	var lines := [
		["SUDO", "¡Hola! Soy Sudo, líder del Club IA.", "smile"],
		["SUDO", "Antes de que salgas allá afuera quiero ver de qué estás hecho. Pero primero, lo básico.", "neutral"],
	]
	if GameState.all_unlocked():
		lines.append(["SUDO", "Modo historia abierta: todo está desbloqueado, pero el repaso nunca sobra.", "smile"])
	lines.append(["SUDO", "¿Te doy el tutorial?", "neutral"])
	var c := await _say(lines, ["Sí, enséñame", "Saltar tutorial"])
	sudo.set_pose("idle")
	if c == 0:
		_begin_tutorial(false)
	else:
		await _skip_to_test()


func _begin_tutorial(replay: bool) -> void:
	_tutorial = true
	_lesson = 0
	_progress = 0.0
	_roll_was.clear()
	_cd_was.clear()
	_sparring.set("attacks", false)
	await _lesson_started(lesson_id())
	if replay:
		pass


## Lo que dice Sudo al empezar cada lección.
const LESSON_LINES := {
	"move": [["SUDO", "Primero lo básico: camina con {move}. Sí, así de simple.", "smile"]],
	"roll": [["SUDO", "Pulsa {roll} para rodar. Mientras ruedas nada te toca: es tu mejor esquive.", "neutral"]],
	"run": [["SUDO", "Mantén {roll} con una dirección y corres. Ideal para escapar de... bueno, de todo.", "smile"]],
	"combo": [["SUDO", "Ahora pega: {action_primary} tres veces seguidas al muñeco y sale un combo con remate.", "neutral"]],
	"special": [["SUDO", "Tu especial va con {action_secondary}. Tiene enfriamiento: no lo malgastes.", "neutral"]],
	"lock": [["SUDO", "Fija al objetivo con {lock_on}. Tus golpes irán siempre hacia él.", "neutral"]],
	"parry": [["SUDO", "Lo más importante: el PARRY. El sparring brilla amarillo antes de pegar.", "serious"],
		["SUDO", "Pulsa {parry} justo a tiempo. Ojo: solo cubre tu frente.", "serious"]],
	"counter": [["SUDO", "Después de un buen parry tienes un instante: pulsa {action_primary} y contraatacas.", "smile"]],
	"ultimate": [["SUDO", "Te llené el medidor. Suelta tu ultimate con {ultimate}. ¡Con estilo!", "proud"]],
}
const LESSON_POSE := {"move": "talk", "roll": "explain", "run": "explain", "combo": "point", "special": "explain",
	"lock": "point", "parry": "arms", "counter": "talk", "ultimate": "clap"}


func _lesson_started(id: String) -> void:
	if not _tutorial or not LESSON_LINES.has(id):
		return
	await get_tree().create_timer(0.35).timeout
	sudo.set_pose(str(LESSON_POSE.get(id, "talk")))
	await _say(LESSON_LINES[id])
	sudo.set_pose("idle")


func _training_complete() -> void:
	if not _tutorial:
		return
	_tutorial = false
	GameState.story_set("tutorial_done", true)
	await get_tree().create_timer(0.9).timeout
	sudo.set_pose("clap")
	if bool(GameState.story_get("sudo_beaten", false)):
		var c := await _say([["SUDO", "¡Repaso completo! ¿Lo pruebas otra vez contra mí?", "smile"]], ["¡Vamos!", "Ahora no"])
		sudo.set_pose("idle")
		if c == 0:
			_go_arena()
		return
	await _say([["SUDO", "Nada mal. Ya sabes lo básico.", "smile"]])
	await _test_speech()


## Saltar el tutorial: igual te pone a prueba (en TECNOLOGÍA la prueba es opcional y la puerta se abre).
func _skip_to_test() -> void:
	_tutorial = false
	if GameState.is_tech():
		GameState.story_set("tutorial_skipped", true)
	_lesson = LESSONS.size()
	_sparring.set("attacks", true)
	sudo.set_pose("arms")
	await _say([["SUDO", "¿Saltarlo? Muy bien, confías en ti. Me gusta.", "smile"]])
	await _test_speech()


## "Te voy a poner a prueba" -> pelea. En TECNOLOGÍA, el duelo es opcional.
func _test_speech() -> void:
	if GameState.is_tech():
		await _offer_duel()
		return
	sudo.set_pose("point")
	await _say([
		["SUDO", "Pero saber no es lo mismo que estar listo. Voy a ponerte a prueba.", "serious"],
		["SUDO", "sudo ./prueba --modo=serio. ¡Te espero en el auditorio!", "proud"],
	])
	_go_arena()


## TECNOLOGÍA: duelo de práctica opcional. No -> la puerta a la expo ya está abierta.
func _offer_duel() -> void:
	sudo.set_pose("talk")
	var c := await _say([["SUDO", "Ya estás listo. ¿Querés practicar un duelo conmigo? Es opcional.", "smile"]], ["Sí", "No"])
	if c == 0:
		sudo.set_pose("point")
		await _say([["SUDO", "¡Eso! Te espero en el auditorio.", "proud"]])
		_go_arena()
		return
	sudo.set_pose("thumb")
	await _say([["SUDO", "Perfecto. La expo está por la puerta del fondo: ¡elige tu IA favorita!", "smile"]])
	sudo.set_pose("idle")


## Habla con Sudo fuera del tutorial (o a mitad, para saltarlo).
func _talk() -> void:
	if _tutorial:
		sudo.set_pose("think")
		var c := await _say([["SUDO", "¿Seguimos con el tutorial?", "neutral"]], ["Seguir", "Saltar lo que queda"])
		sudo.set_pose("idle")
		if c == 1:
			await _skip_to_test()
		return
	sudo.set_pose("talk")
	var opts := ["Repetir el tutorial", "Pelear contra Sudo", "Nada por ahora"]
	var line := "¿Repasamos o me enfrentas?" if bool(GameState.story_get("sudo_beaten", false)) else "¿Listo para la prueba?"
	var c2 := await _say([["SUDO", line, "smile"]], opts)
	sudo.set_pose("idle")
	if c2 == 0:
		_begin_tutorial(true)
	elif c2 == 1:
		sudo.set_pose("point")
		await _say([["SUDO", "¡Eso! Te espero en el auditorio.", "proud"]])
		_go_arena()


## Muestra un diálogo con los jugadores quietos; devuelve la opción elegida (-1 sin opciones).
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


func _process(delta: float) -> void:
	super._process(delta)
	_talk_cd = maxf(0.0, _talk_cd - delta)
	_sudo_near = false
	for p in players:
		if is_instance_valid(p) and (p as Node2D).global_position.distance_to(sudo.global_position) < TALK_DIST:
			_sudo_near = true
	sudo.set("near", _sudo_near and not _talking and not _going)


func _unhandled_input(event: InputEvent) -> void:
	if not _going and not _talking and _talk_cd <= 0.0 and _sudo_near and not event.is_echo() and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_talk()
		return
	if _talking:
		return
	super._unhandled_input(event)


# --- Puerta: la historia sigue -------------------------------------------------------

func door_open() -> bool:
	if GameState.is_tech():
		return bool(GameState.story_get("tutorial_done", false)) or bool(GameState.story_get("tutorial_skipped", false))
	return GameState.story_past_sudo()


func door_title() -> String:
	return "EXPO DE TECNOLOGÍA" if GameState.is_tech() else "LA HISTORIA CONTINÚA"


func door_prompt() -> String:
	if GameState.is_tech():
		if door_open():
			return "%s  ir a la expo" % GameState.btn("interact")
		return "Termina o salta el tutorial para pasar"
	if door_open():
		return "%s  continuar la historia" % GameState.btn("interact")
	return "Supera la prueba de Sudo para seguir"


func _update_door(_delta: float) -> void:
	_skip = 0.0
	_door_near = false
	for p in players:
		if is_instance_valid(p) and (p as Node2D).global_position.distance_to(DOOR_POS + Vector2(0, 70)) < 110.0:
			_door_near = true
	if _door_near and door_open() and not _going and not _talking and _talk_cd <= 0.0 and Input.is_action_just_pressed("interact"):
		_continue_story()


## La historia sigue en la Facultad de Ciencias de la Vida y Tecnologías (mapa general: fcvt_map.gd).
func _continue_story() -> void:
	if _going:
		return
	_going = true
	_talk_cd = 3.0
	Dialogue.lock_players(get_tree(), true)
	if _music:
		create_tween().tween_property(_music, "volume_db", -40.0, 0.8)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.7)
	var target := HUB_SCENE if GameState.is_tech() else MAP_SCENE
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(target))


func instruction() -> String:
	if _tutorial or lesson().size() > 0:
		return super.instruction()
	var s := "{interact} junto a Sudo: repasar o pelear"
	if door_open():
		s += "  ·  puerta del fondo: " + ("la expo" if GameState.is_tech() else "la historia")
	return keys_in(s)


# --- Pelea contra Sudo ---------------------------------------------------------------

func _go_arena() -> void:
	if _going:
		return
	_going = true
	Dialogue.lock_players(get_tree(), true)
	var Arena = load(ARENA_SCRIPT)
	Arena.retry = false
	Arena.boss_kind = "sudo"
	Arena.story = true
	Arena.return_scene = scene_file_path if scene_file_path != "" else "res://scenes/story/coliseum.tscn"
	entry = "fled"
	if _music:
		create_tween().tween_property(_music, "volume_db", -40.0, 0.8)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(1, 1, 1, 0)
	fade.size = Vector2(1280, 720)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.7)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file(ARENA_SCENE))


# ==================================================================================
## Letrero grande a pantalla (capítulo / próximamente).
class Banner extends CanvasLayer:
	const St := preload("res://scripts/ui/ui_style.gd")
	var _title := ""
	var _sub := ""
	var _left := 0.0
	var _node: Node2D

	func _ready() -> void:
		layer = 25
		_node = Node2D.new()
		_node.draw.connect(_paint)
		add_child(_node)

	func show_text(title: String, sub: String, time: float = 2.6) -> void:
		_title = title
		_sub = sub
		_left = time

	func _process(delta: float) -> void:
		_left = maxf(0.0, _left - delta)
		_node.queue_redraw()

	func _paint() -> void:
		if _left <= 0.0:
			return
		var a := minf(1.0, _left * 2.0)
		_node.draw_rect(Rect2(0, 300, 1280, 120), Color(0, 0, 0, 0.7 * a))
		St.title(_node, Vector2(640, 362), _title, 54, Color(1.0, 0.85, 0.35, a), Color(0.1, 0.05, 0.02, a), HORIZONTAL_ALIGNMENT_CENTER, 1200)
		St.title(_node, Vector2(640, 400), _sub, 20, Color(0.9, 0.92, 1.0, a), Color(0.05, 0.03, 0.1, a), HORIZONTAL_ALIGNMENT_CENTER, 1200, 0.0)
