# Genera referencias_animacion/GROKBOT_BOSS_LEAK_FINAL.md y PROMPTS_BOSS_LEAK_FINAL.md (re-ejecutable: no pisa las marcas [x]).
# Final de MEMORY LEAK rehecho con las referencias de Johan (referencias_animacion/bosses/final_ref_*.jpg):
# choque del puño del jefe contra el ataque del personaje, la dimensión que se agrieta y rompe como vidrio
# morado con rayos, y la lluvia estelar en el espacio.
import os, re, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "referencias_animacion"

PIX = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp black outline, hard square pixels, "
       "no anti-aliasing, no blur, no smooth gradients, no painterly shading.")
MINT = "Flat solid mint green background (#A0EFA5) everywhere, no ground, no shadows, no scenery."
MAG = ("Flat solid pure MAGENTA background (#FF00FF) everywhere, no ground, no shadows, no scenery (the magenta is only the "
       "background: do NOT use magenta or pink anywhere in the effect).")
REF = ("The second attached image is a MOOD reference from an anime game (only for the energy, the composition and the colors of "
       "the effect): do NOT copy any character, logo, text or UI from it, and redraw everything as original 16-bit pixel art.")
STYLE = ("Copy the pixel size, outline thickness and bold style of the effect in the first attached image (style reference only: "
         "do NOT copy its colors or shapes).")
G8 = ("Exactly 8 animation FRAMES of the SAME effect in ONE image, arranged in a grid of 4 columns and 2 rows, in time order "
      "(read left to right, top row first), every frame centered in its own cell at the SAME scale and the SAME center point, "
      "lots of empty space between cells, nothing touching the image edges or crossing into another cell. Landscape image (3:2).")
G4 = ("Exactly 4 FRAMES in ONE image, arranged in a grid of 2 columns and 2 rows, in time order (read left to right, top row "
      "first), each frame fills its own cell as a wide 16:9 picture, with a thin empty gap between cells. Landscape image (3:2).")
END = "No text, no letters, no numbers, no symbols, no logos, no UI, no frame borders, no characters, no people, no hands, no blood."
FIRE = "_entregas_runway/bosses/boss_sudo_fx_fire8.png"
R = "bosses/"

items = [
    ("A · Choque de puños", "boss_leak_legend_clash4.png", "_entregas_runway/bosses/boss_leak_legend8.png", R + "final_ref_choque1.jpg",
     "Forma definitiva del jefe lanzándose a chocar el puño (4 poses, 4x1).",
     f"{PIX} {MINT} SAME CHARACTER RULE: copy EXACTLY the final form of the liquid-metal boss in the first attached image (huge "
     f"muscles, spiky liquid-metal hair, silver flame aura drawn as solid grey-white pixel flames): same body, chrome palette, pixel "
     f"size and SCALE. {REF} Exactly 4 full-body frames of the SAME character in ONE image, in ONE row (read left to right), all the "
     f"same scale, lots of empty space between them, nothing touching the image edges. Wide landscape image (2:1). All frames face "
     f"the viewer's RIGHT in a three-quarter view. Frame 1: crouched, right fist pulled far back at the hip, aura flaring, about to "
     f"launch. Frame 2: flying FORWARD horizontally to the right, body stretched, right fist fully extended forward, legs trailing, "
     f"drips flying back. Frame 3: the CLASH: right fist forward, body straining against an invisible force, teeth clenched, aura and "
     f"drips blown backward, feet sliding. Frame 4: knocked back, arm flung back, body bent backward, drips splashing. No text, no "
     f"letters, no logos, no UI, no frame borders, no speech bubbles, no motion lines, no glow halos, no particle effects."),
    ("A · Choque de puños", "boss_leak_fx_impact8.png", FIRE, R + "final_ref_choque1.jpg",
     "Onda del choque en el punto de contacto: aros de luz cruzados y anillos dorados (8 cuadros).",
     f"{PIX} {MAG} {STYLE} {REF} {G8} The effect is the SHOCKWAVE of two fists colliding at the center of each cell: a blinding "
     f"white-blue flash at the center, a huge thin translucent pale-blue ELLIPTICAL SHOCK RING standing diagonally (like a glass "
     f"blade ring crossing the point of impact), two big swirling GOLDEN energy rings orbiting around it, short white impact lines "
     f"and sparks bursting outward. Frame 1: a small white star flash. Frame 2: the flash bigger, the first diagonal shock ring "
     f"appears. Frame 3: the shock ring wide and bright, golden rings start to spin. Frame 4: biggest: two crossed shock rings, "
     f"golden rings wide, sparks everywhere. Frames 5 and 6: the rings keep spinning and pulsing (loop while the fighters push). "
     f"Frame 7: the rings break apart into sparks. Frame 8: fading sparks and a faint ring. {END}"),
    ("A · Choque de puños", "boss_leak_fx_speed4.png", FIRE, R + "final_ref_choque2.jpg",
     "Líneas de velocidad radiales de anime para toda la pantalla (4 cuadros en bucle).",
     f"{PIX} {MAG} {STYLE} {REF} {G4} Each frame is an anime SPEED LINES overlay for a full screen: many sharp white and pale "
     f"cyan streaks pointing from the edges toward the CENTER of the picture, thick at the edges and thin toward the middle, the "
     f"center area left EMPTY (magenta). The 4 frames are the same idea with the lines in different positions, for a fast "
     f"flickering loop. {END}"),
    ("B · La dimensión se rompe", "boss_leak_fx_crack4.png", FIRE, R + "final_ref_dimension.jpg",
     "Pantalla agrietándose como vidrio morado con rayos, en 4 etapas (la última se rompe).",
     f"{PIX} {MINT} {STYLE} {REF} {G4} Each frame is a full screen overlay of REALITY CRACKING LIKE GLASS from an impact point at "
     f"the center: jagged crack lines glowing violet, lavender and white with electric lightning running along them, a bright white "
     f"light at the impact point. Between the cracks the background stays EMPTY (mint green), only the crack lines and lightning are "
     f"drawn. Frame 1: a few short cracks from the center. Frame 2: longer cracks branching toward the edges, more lightning. Frame "
     f"3: a full web of cracks covering the whole picture, strong violet glow. Frame 4: the glass BREAKS: the web turns into many "
     f"separate violet-blue glass shards with glowing edges flying outward from the center, lightning between them. {END}"),
    ("B · La dimensión se rompe", "boss_leak_fx_glass8.png", FIRE, R + "final_ref_dimension.jpg",
     "8 pedazos sueltos de vidrio dimensional morado que salen volando.",
     f"{PIX} {MINT} {STYLE} {REF} Exactly 8 different separate SHARDS of broken dimensional glass in ONE image, arranged in a grid "
     f"of 4 columns and 2 rows, each centered in its own cell with lots of empty space. Landscape image (3:2). Each shard is a sharp "
     f"irregular triangle or quadrilateral piece of glass, translucent deep blue-violet with a glowing lavender-white EDGE and a few "
     f"tiny lightning sparks inside, different sizes and shapes. {END}"),
    ("C · Lluvia estelar", "arena_leak_cosmos.png", "_entregas_runway/arenas/arena_leak.png", R + "final_ref_lluvia1.jpg",
     "Fondo del espacio cósmico tras romper la dimensión (va en _entregas_runway/arenas/).",
     f"{PIX} Copy the pixel size, top-down 3/4 camera and level of detail of the arena in the first attached image (style and camera "
     f"reference only). {REF} A single full game BACKGROUND, wide 16:9: the inside of a broken dimension, deep space with swirling "
     f"blue, indigo and violet nebula clouds, many long diagonal streaks of light flowing across the sky, small stars and sparkles, "
     f"floating chunks of a computer lab floor and broken desks drifting in the void, and in the CENTER a large flat floating "
     f"platform of cracked grey floor tiles (an oval, about half the width of the image) seen from the top-down 3/4 camera, where "
     f"the fighters will stand. Bright and dramatic, no black empty areas. No text, no letters, no logos, no UI, no characters, no "
     f"people."),
    ("C · Lluvia estelar", "boss_leak_fx_starfall8.png", FIRE, R + "final_ref_lluvia2.jpg",
     "1-4 rayo de luz que cae (bucle), 5-8 estallido cian al impactar.",
     f"{PIX} {MAG} {STYLE} {REF} {G8} Frames 1 to 4: a single falling STARDUST METEOR of light: a bright white-cyan core at the "
     f"BOTTOM of the cell with a long tapering trail of pale blue and violet light going straight UP behind it and a few sparkles, "
     f"each frame flickering differently (loop). Frames 5 to 8: the IMPACT BURST when it hits: frame 5 a white flash, frame 6 a big "
     f"spiky burst of cyan and white light rays shooting outward like a starburst, frame 7 the rays breaking into sparkles, frame 8 "
     f"fading sparkles. {END}"),
]

grok = [f"# TAREA PARA GROKBOT — MEMORY LEAK: final rehecho ({len(items)} imágenes)",
"",
"Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo` (rutas relativas a `referencias_animacion/`).",
"Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_FINAL.md`. Generador: `tools/gen_prompts_leak_final.py`.",
"",
"## Qué se pide",
"Johan mandó referencias de cómo quiere el final (`referencias_animacion/bosses/final_ref_*.jpg`): el puño del jefe chocando contra el ataque del personaje con ondas de choque y anillos, la dimensión rompiéndose como vidrio morado con rayos, y la lluvia estelar en el espacio con rayos de luz.",
"- A: el jefe lanzándose a chocar (4 poses), la onda del choque (8 cuadros) y líneas de velocidad (4).",
"- B: la pantalla agrietándose en 4 etapas y 8 pedazos de vidrio sueltos.",
"- C: el fondo del espacio (va en `_entregas_runway/arenas/`) y el rayo de luz que cae + su estallido (8 cuadros).",
"",
"## Reglas clave",
"- Conversación NUEVA por imagen, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.",
"- La Imagen 2 (referencia de Johan) es solo para la energía y los colores: no copiar personajes, logos, texto ni la interfaz.",
"- Respetar el FONDO que pide cada prompt (menta o MAGENTA). En los de magenta no puede haber rosa/magenta en el efecto.",
"- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.",
"",
"## Guardado",
"En `referencias_animacion/_entregas_runway/bosses/` (el fondo en `_entregas_runway/arenas/`). Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.",
"",
"## Progreso",
""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        grok.append(f"### {sec}")
        cur = sec
    grok.append(f"- [ ] `{f}` — {note}")
grok += ["", "## Notas de grokbot", "(resumen al terminar: herramienta usada en cada imagen y qué falló)", ""]

pr = [f"# PROMPTS MEMORY LEAK: final rehecho ({len(items)} imágenes)", "",
      "Cada bloque: archivo a guardar, Imagen 1 e Imagen 2 (rutas dentro de `referencias_animacion/`) y el prompt.", ""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        pr += ["", f"## {sec}", ""]
        cur = sec
    pr += [f"### `{f}`", f"- Imagen 1: `{i1}` · Imagen 2: `{i2}` ({note})", "```", p, "```", ""]

os.makedirs(OUT, exist_ok=True)
gpath = os.path.join(OUT, "GROKBOT_BOSS_LEAK_FINAL.md")
if os.path.exists(gpath):
    old = open(gpath, encoding="utf-8").read()
    for m in re.finditer(r"- \[(x|!)\] `([^`]+)`(.*)", old):
        for i, line in enumerate(grok):
            if line.startswith(f"- [ ] `{m.group(2)}`"):
                grok[i] = f"- [{m.group(1)}] `{m.group(2)}`{m.group(3)}"
open(gpath, "w", encoding="utf-8").write("\n".join(grok))
open(os.path.join(OUT, "PROMPTS_BOSS_LEAK_FINAL.md"), "w", encoding="utf-8").write("\n".join(pr))
print("ok", len(items))
