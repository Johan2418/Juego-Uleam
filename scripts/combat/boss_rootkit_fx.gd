extends RefCounted
## Efectos y cuerpo del boss de la Historia nº 3: ROOTKIT (planta del invernadero con el núcleo bajo tierra).
## Sprites recortados con tools/slice_rootkit_sheets.py: assets/sprites/bosses/rootkit/boss_rootkit_<pose>.png
## (pies = la línea del suelo, abajo al centro; dibujados mirando a la IZQUIERDA).
## Sin class_name: cargar con preload("res://scripts/combat/boss_rootkit_fx.gd").

const Spr := preload("res://scripts/combat/boss_sprites.gd")

## Colores del jefe (tallo verde, flor morada, núcleo cian).
const STEM := Color(0.36, 0.55, 0.2)
const PETAL := Color(0.62, 0.45, 0.78)
const CORE := Color(0.5, 0.95, 0.95)
const LINE := Color(0.05, 0.06, 0.04)
const DANGER := Color(1.0, 0.25, 0.2)
## Las poses root_* (forma ROOT, fase 3) se recortaron a la misma escala de píxel que el brote y miden
## ~1.57x; el diseño la quiere ~2x, así que se dibujan agrandadas (filtro nearest).
const ROOT_SCALE := 1.27


## Cuerpo de la planta. Mismo contrato que Body de PHISHING: act / windup / atk_phase / recover / hurt_wobble.
class Body extends Node2D:
	var mood := 0            ## 0 normal, 1 ataque, 2 dolor
	var lean := 0.0
	var face := -1.0         ## 1 mira a la derecha, -1 a la izquierda (como está dibujado)
	var pose := ""           ## pose forzada ("sprout_peek_0", "wither_1"...); "" = automática
	var atk_pose := "whip_0" ## pose al soltar el ataque actual (ATK_POSE en boss_rootkit.gd)
	var wind_pose := "wind_0"
	var root_form := false   ## fase 3: forma ROOT (poses root_*)
	var squeeze := 1.0
	var t := 0.0
	var _cur := ""
	var _old_tex: Texture2D
	var _old_scale := 1.0
	var _blend := 1.0
	var _pop := 0.0
	var _hit := 0.0
	var _snap := false
	var _act := 0.0
	var _act_d := 0.3
	var _wind := 0.0
	var _wind_d := 0.3
	var _since_act := 9.0
	var _recover := 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Suelta el golpe durante `d` s (pose de ataque, sin fundido).
	func act(d := 0.3) -> void:
		_act = maxf(_act, d)
		_act_d = maxf(d, 0.12)
		_wind = 0.0
		_since_act = 0.0
		_snap = true
		_pop = 1.0

	## Se prepara (se encoge y tiembla) durante `d` s.
	func windup(d := 0.35) -> void:
		if _act > 0.05:
			return
		_wind = d
		_wind_d = maxf(d, 0.1)

	## "wind", "act", "follow" o "ready".
	func atk_phase() -> String:
		if _wind > 0.0:
			return "wind"
		if _act > 0.0:
			return "act" if (_act_d - _act) < maxf(0.2, _act_d * 0.55) else "follow"
		if _since_act < 0.4:
			return "follow"
		return "ready"

	## Al terminar el ataque: unos instantes en guardia.
	func recover(d := 0.4) -> void:
		_recover = d

	func hurt_wobble() -> void:
		_hit = 1.0

	func _process(delta: float) -> void:
		t += delta
		_act = maxf(0.0, _act - delta)
		_wind = maxf(0.0, _wind - delta)
		_since_act += delta
		_recover = maxf(0.0, _recover - delta)
		if mood != 1:
			_act = 0.0
			_wind = 0.0
		_blend = minf(1.0, _blend + delta / 0.12)
		_pop = move_toward(_pop, 0.0, delta * 5.0)
		_hit = move_toward(_hit, 0.0, delta * 3.0)
		queue_redraw()

	## Pose del sprite (sin el prefijo "boss_rootkit_").
	func _sprite_name() -> String:
		if pose != "":
			return pose
		if root_form:
			if mood == 2:
				return "root_hurt_0"
			if mood == 1:
				match atk_phase():
					"wind":
						return "root_roar_0"
					"act", "follow":
						return "root_slam_0"
			return "root_idle_%d" % (int(t * 2.5) % 2)
		if mood == 2:
			return "sprout_hurt_0"
		if mood == 1:
			match atk_phase():
				"wind":
					return wind_pose
				"act", "follow":
					return atk_pose
		return "sprout_idle_%d" % (int(t * 2.5) % 2)

	## Escala de dibujo de la pose actual (la forma ROOT se agranda; ver ROOT_SCALE).
	func draw_scale() -> float:
		return _scale_of(_sprite_name())

	func _scale_of(n: String) -> float:
		return ROOT_SCALE if n.begins_with("root_") else 1.0

	## Alto en px de la pose actual tal como se dibuja (para el globo de texto y la caja de golpe).
	func height() -> float:
		var tex: Texture2D = Spr.tex("boss_rootkit_" + _sprite_name())
		return (tex.get_height() if tex else 160.0) * draw_scale()

	func _flip() -> bool:
		return face > 0.0

	func _draw() -> void:
		var n := _sprite_name()
		var tex: Texture2D = Spr.tex("boss_rootkit_" + n)
		if tex == null:
			n = "sprout_idle_0"
			tex = Spr.tex("boss_rootkit_sprout_idle_0")
		if tex == null:
			_draw_fallback()
			return
		if n != _cur:
			var same_group := _cur.rstrip("0123456789") == n.rstrip("0123456789")
			_old_tex = Spr.tex("boss_rootkit_" + _cur) if _cur != "" else null
			_old_scale = _scale_of(_cur)
			_blend = 1.0 if _snap else (0.35 if same_group else 0.0)
			_snap = false
			if not same_group:
				_pop = 1.0
			_cur = n
		# planta: se mece desde la base; se encoge al prepararse y se estira al golpear
		var sway := sin(t * 1.8) * 0.025
		var sx := 1.0 + _pop * _pop * 0.08 - _hit * 0.1
		var sy := 1.0 - _pop * _pop * 0.06 + _hit * 0.06 + sin(t * 1.8 + 0.6) * 0.015
		var off := Vector2.ZERO
		if mood == 1:
			var ph := atk_phase()
			if ph == "wind":
				var coil := 0.35 + 0.65 * (1.0 if _wind <= 0.0 else clampf(1.0 - _wind / _wind_d, 0.0, 1.0))
				sx += coil * 0.04
				sy -= coil * 0.08
				off.x += sin(t * 55.0) * 1.4 * coil
			elif ph == "act":
				sx += 0.06
		if _hit > 0.0:
			off.x += sin(t * 70.0) * 4.0 * _hit
		var k := _scale_of(n)
		_tex_feet(tex, off, Vector2(sx, sy * squeeze) * k, sway, Color.WHITE)
		if _old_tex and _blend < 1.0:
			_tex_feet(_old_tex, off, Vector2(sx, sy * squeeze) * _old_scale, sway, Color(1, 1, 1, 1.0 - _blend))

	## Dibuja con los pies en el origen; `sway` inclina desde la base (como un tallo).
	func _tex_feet(tex: Texture2D, off: Vector2, sc: Vector2, sway: float, col: Color) -> void:
		var fx := -1.0 if _flip() else 1.0
		draw_set_transform(off, lean * 0.3 + sway, Vector2(sc.x * fx, sc.y))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()), col)
		draw_set_transform(Vector2.ZERO)

	## Sin PNG (aún no importado): un brote simple por código.
	func _draw_fallback() -> void:
		var h := 150.0 * (ROOT_SCALE * 1.57 if root_form else 1.0)
		draw_line(Vector2.ZERO, Vector2(0, -h), LINE, 10.0)
		draw_line(Vector2.ZERO, Vector2(0, -h), STEM, 6.0)
		draw_circle(Vector2(face * 18.0, -h), 26.0, LINE)
		draw_circle(Vector2(face * 18.0, -h), 22.0, PETAL)
		draw_circle(Vector2(face * 18.0, -h + 10.0), 6.0, CORE)


## Texto sobre la cabeza (nombre del ataque, frases).
class Bubble extends Node2D:
	var text := ""
	var col := Color.WHITE
	var life := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -190)

	func show_text(s: String, c: Color, time: float) -> void:
		text = s
		col = c
		life = time
		t = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		if t > life + 0.3 or text == "":
			return
		var a := 1.0 if t < life else clampf(1.0 - (t - life) / 0.3, 0.0, 1.0)
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 20.0
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.03, 0.06, 0.02, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(col, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))
