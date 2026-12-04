extends RefCounted
## Efectos y cuerpo del boss de la Historia nº 2: PHISHING (pez abisal del lab de biología marina).
## Sprites recortados con tools/slice_phishing_sheets.py: assets/sprites/bosses/phishing/boss_phishing_<pose>.png
## (pies = el anzuelo más bajo, abajo al centro; dibujados mirando a la IZQUIERDA).
## Sin class_name: cargar con preload("res://scripts/combat/boss_phishing_fx.gd").

const Spr := preload("res://scripts/combat/boss_sprites.gd")

## Colores del jefe (piel morada, luz cian del señuelo).
const SKIN := Color(0.24, 0.18, 0.42)
const BELLY := Color(0.42, 0.55, 0.78)
const LURE := Color("4fe3f0")
const LINE := Color(0.04, 0.03, 0.08)
const DANGER := Color(1.0, 0.25, 0.2)


## Cuerpo del pez. Mismo contrato que Body del leak: act / windup / atk_phase / recover / hurt_wobble.
class Body extends Node2D:
	var mood := 0            ## 0 normal, 1 ataque, 2 dolor
	var walk := 0.0          ## 0..1.5 nadando (velocidad)
	var lean := 0.0
	var face := -1.0         ## 1 mira a la derecha, -1 a la izquierda (como está dibujado)
	var pose := ""           ## pose forzada ("hide_0", "dazed_0"...); "" = automática
	var atk_pose := "bite_0" ## pose al soltar el ataque actual (ATK_POSE en boss_phishing.gd)
	var wind_pose := "wind_0"
	var scale_mult := 1.0    ## 1.0, o 2.0 inflado (ballena: whale8 se dibujó a tamaño normal)
	var hover := 14.0        ## flota: alto sobre su sombra
	var t := 0.0
	var _cur := ""
	var _old_tex: Texture2D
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

	## Pose del sprite (sin el prefijo "boss_phishing_").
	func _sprite_name() -> String:
		var n := ""
		if pose != "":
			n = pose
		elif mood == 2:
			n = "hurt_0"
		elif mood == 1:
			match atk_phase():
				"wind":
					n = wind_pose
				"act", "follow":
					n = atk_pose
				_:
					n = "idle_%d" % (int(t * 6.0) % 2)
		elif walk > 0.25:
			n = "swim_%d" % (int(t * 5.0) % 2)
		else:
			n = "idle_%d" % (int(t * 2.5) % 2)
		if scale_mult > 1.0 and not n.begins_with("whale_") and not n.begins_with("morph_"):
			var w := "whale_" + ("idle_0" if n.begins_with("idle") else ("swim_0" if n.begins_with("swim") else ("hurt_0" if n == "hurt_0" else "idle_0")))
			if Spr.tex("boss_phishing_" + w) != null:
				n = w
		return n

	func _flip() -> bool:
		return face > 0.0

	func _draw() -> void:
		var n := _sprite_name()
		var tex: Texture2D = Spr.tex("boss_phishing_" + n)
		if tex == null:
			n = "idle_0"
			tex = Spr.tex("boss_phishing_idle_0")
		if tex == null:
			_draw_fallback()
			return
		if n != _cur:
			var same_group := _cur.rstrip("0123456789") == n.rstrip("0123456789")
			_old_tex = Spr.tex("boss_phishing_" + _cur) if _cur != "" else null
			_blend = 1.0 if _snap else (0.35 if same_group else 0.0)
			_snap = false
			if not same_group:
				_pop = 1.0
			_cur = n
		# flota: vaivén suave; se encoge al prepararse y se estira al morder
		var bob := sin(t * 2.2) * 4.0
		var sx := 1.0 + _pop * _pop * 0.1 - _hit * 0.1
		var sy := 1.0 - _pop * _pop * 0.08 + _hit * 0.08 + sin(t * 2.2 + 0.6) * 0.02
		var off := Vector2(0, -hover + bob)
		if mood == 1:
			var ph := atk_phase()
			if ph == "wind":
				var coil := 0.35 + 0.65 * (1.0 if _wind <= 0.0 else clampf(1.0 - _wind / _wind_d, 0.0, 1.0))
				sx += coil * 0.05
				sy -= coil * 0.07
				off.x += -face * coil * 9.0 + sin(t * 55.0) * 1.6 * coil
			elif ph == "act":
				off.x += face * 14.0
				sx += 0.08
		if _hit > 0.0:
			off.x += sin(t * 70.0) * 4.0 * _hit
		var sc := Vector2(sx, sy) * scale_mult
		_tex_feet(tex, off, sc, Color.WHITE)
		if _old_tex and _blend < 1.0:
			_tex_feet(_old_tex, off, sc, Color(1, 1, 1, 1.0 - _blend))

	func _tex_feet(tex: Texture2D, off: Vector2, sc: Vector2, col: Color) -> void:
		var fx := -1.0 if _flip() else 1.0
		draw_set_transform(off, lean * 0.3, Vector2(sc.x * fx, sc.y))
		draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height()), col)
		draw_set_transform(Vector2.ZERO)

	## Sin PNG (aún no importado): un pez simple por código.
	func _draw_fallback() -> void:
		var c := Vector2(0, -90 - hover + sin(t * 2.2) * 4.0) * scale_mult
		var r := 62.0 * scale_mult
		draw_circle(c, r + 3.0, LINE)
		draw_circle(c, r, SKIN)
		draw_circle(c + Vector2(0, r * 0.35), r * 0.6, BELLY)
		draw_circle(c + Vector2(face * r * 1.25, -r * 0.6), 9.0 * scale_mult, LURE)
		draw_circle(c + Vector2(face * r * 0.35, -r * 0.25), 8.0 * scale_mult, Color.WHITE)


## Texto sobre la cabeza (nombre del ataque, frases).
class Bubble extends Node2D:
	var text := ""
	var col := Color.WHITE
	var life := 0.0
	var t := 0.0

	func _ready() -> void:
		z_index = 30
		position = Vector2(0, -215)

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
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(0.02, 0.05, 0.08, 0.85 * a))
		draw_rect(Rect2(-w * 0.5, -22, w, 28), Color(col, a), false, 2.0)
		draw_string(f, Vector2(-w * 0.5 + 10, -3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col, a))
