# TAREA PARA GROKBOT — Modo Historia: SUDO como guía (2 hojas)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_SUDO_HISTORIA.md`. Sudo ya existe como boss 9 (`GROKBOT_BOSS_9.md`, `GROKBOT_BOSS_9_EPICO.md`, todas integradas).

## Qué se pide
En los modos Historia, Sudo es el GUÍA del tutorial: habla en una caja de diálogo con retrato y hace gestos de profesor en el coliseo. Al vencerlo en su prueba levanta la palma (¡ALTO!) y dice que estás listo.
- G: poses de guía (1 hoja de 8 poses, 4x2): hablar (2 cuadros), explicar con el dedo, aplaudir (2 cuadros), brazos cruzados, pulgar arriba, ¡ALTO! con la palma.
- R: retratos de diálogo (1 hoja de 6 bustos, 3x2): neutral, sonrisa, serio, orgulloso, sorprendido, cansado.
Hacer primero R y avisar: Johan revisa que la cara se parezca.

## Reglas clave
- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- Mismo SUDO de `boss_sudo_full.png` (cara, barba, pelo, ropa). G: la MISMA estatura que en `boss_sudo_idle_walk8.png`; clicker en la mano del lado IZQUIERDO de la imagen y reloj en la muñeca del lado DERECHO.
- R: los 6 bustos del MISMO tamaño y encuadre, corte de abajo recto, sin marco ni caja (el marco lo pone el juego).
- Fondo menta liso #A0EFA5, sin sombra. Pixel art duro, sin difuminado. Sin texto, números, logos ni globos de diálogo.
- Si ChatGPT falla 2 veces (no se parece, cambia ropa, pone texto, desordena la rejilla), probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
`referencias_animacion/_entregas_runway/bosses/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.
Integración (la hace Claude): `python tools/slice_sudo_sheets.py` -> `assets/sprites/bosses/sudo/boss_sudo_<pose>_<i>.png` y `assets/sprites/portraits/sudo_<ánimo>.png`. Mientras no estén, el juego usa poses del boss y la cabeza recortada de la pose de pie.

## Progreso

### R · Retratos del diálogo (hacer primero y revisar con Johan)
- [x] `sudo_portraits6.png` — 6 bustos 3x2: neutral, sonrisa, serio, orgulloso, sorprendido, cansado.

### G · Poses de guía (8 poses, 4x2)
- [x] `boss_sudo_guide8.png` — hablar x2, explicar, aplaudir x2, brazos cruzados, pulgar arriba, ¡ALTO! con la palma. Misma escala que las poses anteriores.

## Notas de grokbot

- 2026-12-02: `sudo_portraits6.png` generado en ChatGPT (1er intento, 1536x1024). Gemini falló 2 veces antes (figuras fantasma). Pendiente revisión de parecido por Johan.
- 2026-12-02: `boss_sudo_guide8.png` generado en ChatGPT (1er intento, 1536x1024, 4x2). Clicker en la mano izquierda de la imagen (no visible en aplaudir 1 y brazos cruzados); reloj en la muñeca derecha de la imagen. Sin texto ni globos.
(resumen al terminar: herramienta usada en cada hoja y qué falló)
