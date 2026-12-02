extends Node2D
## SUDO como personaje (no boss): el guía del modo Historia en el coliseo.
## Usa las poses de su boss (assets/sprites/bosses/sudo/boss_sudo_<pose>_<i>.png) más chico.
## Si existen las poses nuevas de grokbot (GROKBOT_SUDO_HISTORIA.md: talk, explain, clap, arms, thumb, halt)
## las usa; si no, cae en las del boss (POSE_FALLBACK).
## pose = "idle" | "walk" | "talk" | "point" | "wave" | "think" | "clap" | "arms" | "thumb" | "halt" | ...
## Sin class_name: cargar con preload.

const Spr := preload("res://scripts/combat/boss_sprites.gd")
const GameFeel := preload("res://scripts/combat/game_feel.gd")
const Style := preload("res://scripts/ui/ui_style.gd")

const SCALE := 0.56
## [imágenes, cuadros por segundo, bucle]
const ANIMS := {
	"idle": [["idle_0", "idle_1", "idle_2", "idle_3"], 3.5, true],
	"walk": [["walk_0", "walk_1", "walk_2", "walk_3"], 8.0, true],
	"wave": [["wave_0", "stand_0"], 4.0, true],
	"point": [["point_0", "point_1"], 3.0, true],
	"present": [["present_0"], 1.0, false],
	"think": [["think_0"], 1.0, false],
	"raise": [["raise_0", "raise_1"], 9.0, false],
	"laugh": [["laugh_0", "stand_0"], 5.0, true],
	"stand": [["stand_0"], 1.0, false],
	"victory": [["victory_0", "laugh_0"], 2.5, true],
	"kneel": [["kneel_0", "kneel_1"], 2.0, false],
	# poses nuevas (hoja de grokbot boss_sudo_guide8): si faltan, POSE_FALLBACK
	"talk": [["talk_0", "talk_1"], 4.0, true],
	"explain": [["explain_0"], 1.0, false],
	"clap": [["clap_0", "clap_1"], 6.0, true],
	"arms": [["arms_0"], 1.0, false],
	"thumb": [["thumb_0"], 1.0, false],
	"halt": [["halt_0"], 1.0, false],
}
const POSE_FALLBACK := {"talk": "present", "explain": "point", "clap": "laugh", "arms": "think", "thumb": "victory", "halt": "raise"}

var pose := "idle"
## Muestra el "!" y el botón para hablar.
var near := false
var _t := 0.0
var _since := 0.0
var _last := ""
var _walk_tw: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group("npc")
	GameFeel.add_shadow(self, Vector2(0, -1), Vector2(26, 7))
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(36, 14)
	cs.shape = sh
	cs.position = Vector2(0, -6)
	body.add_child(cs)
	add_child(body)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func set_pose(p: String) -> void:
	pose = p


## Camina hasta un punto (con la animación de caminar) y vuelve a "idle".
func walk_to(at: Vector2, speed: float = 120.0) -> Tween:
	if _walk_tw and _walk_tw.is_valid():
		_walk_tw.kill()
	pose = "walk"
	_walk_tw = create_tween()
	_walk_tw.tween_property(self, "position", at, maxf(0.1, position.distance_to(at) / speed))
	_walk_tw.tween_callback(func() -> void: pose = "idle")
	return _walk_tw


func frame_name() -> String:
	var p := pose
	if p != _last:
		_last = p
		_since = _t
	var a: Array = ANIMS.get(p, ANIMS["idle"])
	if Spr.tex("boss_sudo_" + str(a[0][0])) == null and POSE_FALLBACK.has(p):
		a = ANIMS[POSE_FALLBACK[p]]
	var frames: Array = a[0]
	var i := int((_t - _since) * float(a[1]))
	i = i % frames.size() if bool(a[2]) else mini(i, frames.size() - 1)
	return str(frames[i])


func _draw() -> void:
	var tex := Spr.tex("boss_sudo_" + frame_name())
	if tex:
		var sz := tex.get_size() * SCALE
		draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, -sz.y), sz), false)
	else:
		# figura provisional: camiseta negra, pantalón crema, cabeza con barba
		draw_rect(Rect2(-12, -48, 10, 48), Color(0.91, 0.89, 0.81))
		draw_rect(Rect2(2, -48, 10, 48), Color(0.91, 0.89, 0.81))
		draw_rect(Rect2(-18, -92, 36, 46), Color(0.09, 0.09, 0.1))
		draw_circle(Vector2(0, -106), 16, Color(0.79, 0.6, 0.46))
		draw_rect(Rect2(-14, -104, 28, 14), Color(0.1, 0.075, 0.065))
	if near:
		var y := -136.0 + sin(_t * 5.0) * 3.0
		draw_circle(Vector2(0, y - 10), 13, Color(0.1, 0.25, 0.15))
		draw_arc(Vector2(0, y - 10), 13, 0, TAU, 24, Color(0.45, 1.0, 0.65), 2.0)
		Style.title(self, Vector2(0, y - 1), "!", 22, Color(0.45, 1.0, 0.65), Color(0.02, 0.05, 0.03))
		Style.title(self, Vector2(0, 30), "%s  hablar" % GameState.btn("interact"), 16, Color.WHITE, Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 300, 0.0)
