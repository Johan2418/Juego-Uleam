# TAREA PARA GROKBOT — MEMORY LEAK ronda 2: efectos y animación fluida (21 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_FX.md`. Generador: `tools/gen_prompts_leak_fx.py` (re-ejecutable, no pisa las marcas).

## Qué se pide
Johan vio que los ataques de MEMORY LEAK todavía se dibujan con trazos simples (círculos, líneas, rectángulos) y que el boss se ve tieso. Esta ronda trae:
- A: 13 EFECTOS ANIMADOS de 8 cuadros (aviso en el piso, explosión, golpe al piso, rayo, púas, corte, rayo largo, forja, escarcha de CO2, telaraña, humo/singularidad, salpicadura de metal, choque de puños/estrella).
- B: 8 hojas de CUADROS EXTRA (4 de respiración + 4 de caminata por forma, y el aura/vuelo de la forma definitiva) para que se mueva fluido.

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- Efectos: respetar el FONDO que pide cada prompt (menta o MAGENTA). En los de fondo magenta no puede haber rosa/magenta en el efecto.
- Los 8 cuadros en orden de tiempo, mismo centro y misma escala en cada celda (rejilla 4x2 limpia, sin cuadros que se toquen).
- Hojas B: misma estatura, armas y paleta que la hoja de poses de esa forma (Imagen 1). Todo gris cromado, sin logos.
- Si ChatGPT falla 2 veces (rejilla desordenada, colores, fondo con degradado), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
Todo en `referencias_animacion/_entregas_runway/bosses/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.
Integración (la hace Claude): `tools/slice_leak_sheets.py` → `assets/sprites/bosses/leak/boss_leak_fx<nombre>_<0-7>.png` y `boss_leak_<forma>_idle_0..3 / walk_0..3`.

## Progreso

### A · Efectos animados (8 cuadros, 4x2)
- [ ] `boss_leak_fx_warn8.png` — Aviso en el piso antes de cada ataque (reemplaza los círculos rojos).
- [ ] `boss_leak_fx_boom8.png` — Explosión de metal y fuego (bombas, cohete, bombardeo).
- [ ] `boss_leak_fx_slam8.png` — Golpe contra el piso (martillazo, embestida, grito): onda, grietas y escombros.
- [ ] `boss_leak_fx_bolt8.png` — Rayo que cae del cielo (tormenta de trueno del martillo).
- [ ] `boss_leak_fx_spikes8.png` — Púas y tentáculos de metal que salen del piso (tentáculos, púas, fisura).
- [ ] `boss_leak_fx_slash8.png` — Corte en media luna (tajo giratorio, garra, corte rápido).
- [ ] `boss_leak_fx_beam8.png` — Rayos largos (rifle, rayo del pecho, chispa final): 1-4 carga en la boca del rayo, 5-8 tramo del rayo.
- [ ] `boss_leak_fx_forge8.png` — Fuego de forja y fisura de lava (martillo de la forja, fisura, carnero).
- [ ] `boss_leak_fx_frost8.png` — Nube de CO2 del extintor y escarcha (congelar al jefe y hacerlo añicos).
- [ ] `boss_leak_fx_web8.png` — Telaraña y seda en el piso (telaraña, tormenta de seda, trampa).
- [ ] `boss_leak_fx_void8.png` — 1-4 humo oscuro del velo (bucle), 5-8 singularidad que atrae (bucle).
- [ ] `boss_leak_fx_splash8.png` — Salpicadura de metal líquido (golpe al jefe, añicos, gota que revienta).
- [ ] `boss_leak_fx_clash8.png` — Choque de puños y polvo estelar del final.
### B · Cuadros extra para animar fluido (4 de respiración + 4 de caminata)
- [ ] `boss_leak_base_move8.png` — Forma base: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_heroe_move8.png` — Forma heroe: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_agente_move8.png` — Forma agente: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_campeon_move8.png` — Forma campeon: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_aguijon_move8.png` — Forma aguijon: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_vengador_move8.png` — Forma vengador: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_bio_move8.png` — Forma bio: respiración y caminata en 4 cuadros cada una.
- [ ] `boss_leak_legend_move8.png` — Forma definitiva: aura en bucle (4) + volando en bucle (4).

## Notas de grokbot
(resumen al terminar: herramienta usada en cada hoja y qué falló)
