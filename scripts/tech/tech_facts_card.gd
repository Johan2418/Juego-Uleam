extends CanvasLayer
## TECNOLOGÍA: card after beating a tech boss (after its finale). Logo, name and three facts about the tool,
## to seed the talk with the staff. Enter / interact / Start closes it (`closed`); the arena then goes back
## to the expo hub. Esc is handled by the arena (same return).
## Logo: res://assets/sprites/tech/logo_<kind>.png, or a colored letter like the hub stands. No class_name.

signal closed

const Style := preload("res://scripts/ui/ui_style.gd")
const TechData := preload("res://scripts/tech/tech_data.gd")

var kind := ""
var boss_name := ""
var accent := Color.WHITE
var facts: Array = []
var _logo: Texture2D
var _t := 0.0
var _done := false
var _paint: Node2D


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_logo = TechData.logo(kind)
	_paint = Node2D.new()
	_paint.draw.connect(_draw_card)
	add_child(_paint)


func _process(delta: float) -> void:
	_t += delta
	_paint.queue_redraw()


func input_ready() -> bool:
	return _t > 0.8


func _input(event: InputEvent) -> void:
	if _done or event.is_echo() or not input_ready():
		return
	var accept: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") \
		or event.is_action_pressed("action_primary") \
		or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
	if accept:
		_done = true
		get_viewport().set_input_as_handled()
		closed.emit()


func _draw_card() -> void:
	var ci := _paint
	var k := clampf(_t / 0.4, 0.0, 1.0)
	ci.draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.05, 0.78 * k))
	var panel := Rect2(190, 90 + (1.0 - k) * 40.0, 900, 540)
	ci.draw_rect(panel, Color(0.07, 0.08, 0.12, k))
	ci.draw_rect(Rect2(panel.position, Vector2(panel.size.x, 14)), Color(accent, k))
	ci.draw_rect(panel, Color(accent.lightened(0.2), k), false, 4.0)
	# logo
	var c := panel.position + Vector2(160, 190)
	ci.draw_circle(c, 104, Color(accent, 0.18 * k))
	if _logo:
		var s := 170.0 / maxf(_logo.get_width(), _logo.get_height())
		var sz := Vector2(_logo.get_width(), _logo.get_height()) * s
		ci.draw_texture_rect(_logo, Rect2(c - sz * 0.5, sz), false, Color(1, 1, 1, k))
	else:
		ci.draw_arc(c, 84, 0, TAU, 56, Color(accent, k), 6.0)
		Style.title(ci, c + Vector2(0, 34), boss_name.substr(0, 1), 96, Color(accent, k), Color(0.05, 0.03, 0.1, k), HORIZONTAL_ALIGNMENT_CENTER, 200, 0.0)
	# name
	Style.title(ci, panel.position + Vector2(310, 120), "¡VENCISTE A", 26, Color(0.9, 0.92, 1.0, k), Color(0.05, 0.03, 0.1, k), HORIZONTAL_ALIGNMENT_LEFT)
	Style.title(ci, panel.position + Vector2(310, 196), boss_name + "!", 64, Color(accent.lightened(0.25), k), Color(0.05, 0.03, 0.1, k), HORIZONTAL_ALIGNMENT_LEFT)
	# facts
	Style.title(ci, panel.position + Vector2(60, 350), "¿SABÍAS QUE...?", 22, Color(1.0, 0.88, 0.4, k), Color(0.05, 0.03, 0.1, k), HORIZONTAL_ALIGNMENT_LEFT, -1, 0.0)
	var f := Style.font()
	for i in facts.size():
		var y := panel.position.y + 400 + i * 38
		ci.draw_circle(Vector2(panel.position.x + 70, y - 7), 5, Color(accent, k))
		ci.draw_string(f, Vector2(panel.position.x + 88, y), str(facts[i]), HORIZONTAL_ALIGNMENT_LEFT, 780, 20, Color(0.95, 0.95, 1.0, k))
	if input_ready() and fmod(_t, 1.0) < 0.75:
		Style.title(ci, Vector2(640, panel.end.y - 22), "Enter: volver a la expo", 20, Color(1.0, 0.92, 0.35), Color(0.05, 0.03, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 600, 0.0)
