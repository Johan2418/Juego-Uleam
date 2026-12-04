# TAREA PARA GROKBOT — MEMORY LEAK: final rehecho (7 imágenes)

Proyecto: `C:\Users\leopo\Documents\Juegos\Godot\prototipo` (rutas relativas a `referencias_animacion/`).
Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_FINAL.md`. Generador: `tools/gen_prompts_leak_final.py`.

## Qué se pide
Johan mandó referencias de cómo quiere el final (`referencias_animacion/bosses/final_ref_*.jpg`): el puño del jefe chocando contra el ataque del personaje con ondas de choque y anillos, la dimensión rompiéndose como vidrio morado con rayos, y la lluvia estelar en el espacio con rayos de luz.
- A: el jefe lanzándose a chocar (4 poses), la onda del choque (8 cuadros) y líneas de velocidad (4).
- B: la pantalla agrietándose en 4 etapas y 8 pedazos de vidrio sueltos.
- C: el fondo del espacio (va en `_entregas_runway/arenas/`) y el rayo de luz que cae + su estallido (8 cuadros).

## Reglas clave
- Conversación NUEVA por imagen, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.
- La Imagen 2 (referencia de Johan) es solo para la energía y los colores: no copiar personajes, logos, texto ni la interfaz.
- Respetar el FONDO que pide cada prompt (menta o MAGENTA). En los de magenta no puede haber rosa/magenta en el efecto.
- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.

## Guardado
En `referencias_animacion/_entregas_runway/bosses/` (el fondo en `_entregas_runway/arenas/`). Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.

## Progreso

### A · Choque de puños
- [x] `boss_leak_legend_clash4.png` — Forma definitiva del jefe lanzándose a chocar el puño (4 poses, 4x1).
- [x] `boss_leak_fx_impact8.png` — Onda del choque en el punto de contacto: aros de luz cruzados y anillos dorados (8 cuadros).
- [x] `boss_leak_fx_speed4.png` — Líneas de velocidad radiales de anime para toda la pantalla (4 cuadros en bucle).
### B · La dimensión se rompe
- [x] `boss_leak_fx_crack4.png` — Pantalla agrietándose como vidrio morado con rayos, en 4 etapas (la última se rompe).
- [x] `boss_leak_fx_glass8.png` — 8 pedazos sueltos de vidrio dimensional morado que salen volando.
### C · Lluvia estelar
- [x] `arena_leak_cosmos.png` — Fondo del espacio cósmico tras romper la dimensión (va en _entregas_runway/arenas/).
- [x] `boss_leak_fx_starfall8.png` — 1-4 rayo de luz que cae (bucle), 5-8 estallido cian al impactar.

## Notas de grokbot
(resumen al terminar: herramienta usada en cada imagen y qué falló)
- legend_clash4, fx_impact8, fx_crack4, fx_glass8, arena_leak_cosmos y fx_starfall8: ChatGPT al primer intento.
- fx_speed4: ChatGPT al segundo intento (el primero tenía rosa/lila en las rayas sobre fondo magenta).
- No hizo falta Gemini ni hubo [!]. Ningún resultado copia personajes, logos, texto ni interfaz de la Imagen 2. Chats borrados.
- Detalles menores: impact8 tiene unos puntitos rosados en los últimos cuadros y starfall8 algunos píxeles violeta-magenta en los cuadros 7 y 8 (revisar el recorte por color). En crack4 el cuadro 1 es pequeño y las grietas grandes llegan al borde de su celda, como pide el prompt (llenan la pantalla).
