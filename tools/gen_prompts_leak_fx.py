# Genera referencias_animacion/GROKBOT_BOSS_LEAK_FX.md y PROMPTS_BOSS_LEAK_FX.md (re-ejecutable: no pisa las marcas [x]).
# Ronda 2 de MEMORY LEAK: efectos animados (todos los ataques con arte propio) + cuadros extra para animar más fluido.
import os, re, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "referencias_animacion"

PIX = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp black outline, hard square pixels, "
       "no anti-aliasing, no blur, no smooth gradients, no painterly shading.")
MINT = "Flat solid mint green background (#A0EFA5) everywhere, no ground, no shadows, no scenery."
MAG = ("Flat solid pure MAGENTA background (#FF00FF) everywhere, no ground, no shadows, no scenery (the magenta is only the "
       "background: do NOT use magenta or pink anywhere in the effect).")
FXREF = ("Copy the pixel size, outline thickness and bold style of the effect in the first attached image (style reference only: "
         "do NOT copy its colors or shapes). The second attached image shows the boss only as a SIZE and PALETTE reference (do NOT "
         "draw him). Bold, bright, high-contrast and very dramatic, like the big boss attacks of Chrono Trigger and Secret of Mana. "
         "The boss is made of polished GREY LIQUID METAL (chrome greys with white highlights), so his effects mix liquid chrome, "
         "white light and pale ice-blue unless said otherwise.")
FRAMES = ("Exactly 8 animation FRAMES of the SAME effect in ONE image, arranged in a grid of 4 columns and 2 rows, in time order "
          "(read left to right, top row first: frame 1 is the start, frame 8 is the end). Every frame is centered in its own cell, "
          "all frames at the SAME scale and the SAME center point, lots of empty space between cells, nothing touching the image "
          "edges or crossing into another cell. Landscape image (3:2).")
END = "No text, no letters, no numbers, no symbols, no logos, no UI, no frame borders, no characters, no people, no hands, no blood."
STYLE_IMG = "_entregas_runway/bosses/boss_sudo_fx_fire8.png"
BOSS_IMG = "_entregas_runway/bosses/boss_leak_full.png"

FX = [
    ("boss_leak_fx_warn8", MAG, "Aviso en el piso antes de cada ataque (reemplaza los círculos rojos).",
     "The effect is a DANGER MARK ON THE FLOOR seen at a 3/4 angle (a wide flat ELLIPSE twice as wide as tall): a ring of bubbling "
     "liquid chrome with sharp red warning glints, like spilled mercury forming a target. Frame 1: a few small chrome drops on the "
     "floor. Frame 2: the drops join into a thin broken ring. Frame 3: a full thin ring. Frame 4: the ring thickens, red glints "
     "appear. Frame 5: inner second ring and short spikes pointing inward. Frame 6: the ring pulses brighter with red light. "
     "Frame 7: the whole mark glows white-red, about to burst. Frame 8: same as 7 but brighter (loop end). Flat on the floor, no "
     "height."),
    ("boss_leak_fx_boom8", MINT, "Explosión de metal y fuego (bombas, cohete, bombardeo).",
     "The effect is a LIQUID METAL EXPLOSION: a white-hot core, orange-yellow fire, and splashes of grey chrome droplets flying "
     "outward, with dark grey smoke. Frame 1: a bright white spark. Frame 2: a small fireball with chrome droplets. Frame 3: big "
     "orange blast, droplets flying out. Frame 4: full size explosion with a flat shockwave ring on the floor. Frame 5: fire "
     "breaking apart, chrome drops falling. Frame 6: dark smoke puffs with embers. Frame 7: grey smoke. Frame 8: thin smoke wisps."),
    ("boss_leak_fx_slam8", MINT, "Golpe contra el piso (martillazo, embestida, grito): onda, grietas y escombros.",
     "The effect is a GROUND SLAM IMPACT seen at a 3/4 angle: a flat white shockwave ellipse on the floor, the floor tiles cracking "
     "in a star pattern, chunks of grey floor and chrome splashes jumping up, dust. Frame 1: a small white flash on the floor. "
     "Frame 2: cracks start, small debris jumps. Frame 3: wide shockwave ellipse and big cracks. Frame 4: biggest: debris high in "
     "the air, dust ring. Frame 5: debris falling, shockwave thinning. Frame 6: dust cloud. Frame 7: cracks and settling dust. "
     "Frame 8: only faint cracks."),
    ("boss_leak_fx_bolt8", MAG, "Rayo que cae del cielo (tormenta de trueno del martillo).",
     "The effect is a THUNDER STRIKE falling from the sky onto the floor: a tall jagged pale-blue and white lightning bolt, very "
     "TALL and thin (each frame is a vertical bolt, the impact point at the BOTTOM of the cell), with a flat burst ellipse on the "
     "floor. Frame 1: a thin flicker from the top. Frame 2: a thin bolt reaching the floor. Frame 3: thick bright bolt, white core, "
     "floor burst. Frame 4: biggest bolt with side branches and electric sparks on the floor. Frame 5: the bolt splitting in two. "
     "Frame 6: thinner bolt, sparks jumping. Frame 7: fading bolt, small sparks. Frame 8: a few sparks on the floor."),
    ("boss_leak_fx_spikes8", MINT, "Púas y tentáculos de metal que salen del piso (tentáculos, púas, fisura).",
     "The effect is a cluster of sharp LIQUID CHROME SPIKES bursting out of a metal puddle on the floor (seen at a 3/4 angle, the "
     "puddle is a flat ellipse at the BOTTOM of the cell). Frame 1: a small bubbling puddle. Frame 2: tips of spikes poke out. "
     "Frame 3: 5 spikes shoot up halfway. Frame 4: full tall spikes, splashes around the base. Frame 5: spikes at full height, "
     "dripping. Frame 6: spikes melting down. Frame 7: short stubs and drips. Frame 8: just the puddle."),
    ("boss_leak_fx_slash8", MAG, "Corte en media luna (tajo giratorio, garra, corte rápido).",
     "The effect is a huge CRESCENT SLASH of white and pale ice-blue light seen from the front: a curved arc sweeping from the LEFT "
     "to the RIGHT with a sharp leading edge and a fading tail, with small chrome droplets. Frame 1: a thin white line on the left. "
     "Frame 2: a short curved arc. Frame 3: the arc grows across the cell. Frame 4: full wide crescent, brightest. Frame 5: full "
     "crescent with a second thinner arc inside. Frame 6: the crescent thinning, tail fading. Frame 7: thin broken arc pieces. "
     "Frame 8: a few sparkles."),
    ("boss_leak_fx_beam8", MAG, "Rayos largos (rifle, rayo del pecho, chispa final): 1-4 carga en la boca del rayo, 5-8 tramo del rayo.",
     "Frames 1 to 4 are a CHARGING ORB of white and pale-blue light (centered in each cell): frame 1 tiny, frame 2 bigger with "
     "sparks being sucked in, frame 3 big with crackling rings, frame 4 biggest, almost bursting. Frames 5 to 8 are a short "
     "STRAIGHT HORIZONTAL SECTION of a thick ENERGY BEAM going from the left edge of the cell to the right edge of the cell "
     "(the beam is perfectly horizontal and the same thickness along its length, white-hot core, pale blue and silver outer "
     "layers, flickering): frames 5 to 8 are 4 flickering versions of that beam section for a loop."),
    ("boss_leak_fx_forge8", MINT, "Fuego de forja y fisura de lava (martillo de la forja, fisura, carnero).",
     "The effect is a FORGE ERUPTION from a crack in the floor (seen at a 3/4 angle): molten orange-red lava, white-hot sparks, "
     "black-grey rock chunks, small flames. Frame 1: a thin glowing crack. Frame 2: the crack opens, sparks. Frame 3: lava bursts "
     "up in a short column. Frame 4: biggest: fire column, rocks and sparks flying. Frame 5: column falling, lava splashes. "
     "Frame 6: flames on the crack. Frame 7: glowing embers. Frame 8: a dark cooling crack."),
    ("boss_leak_fx_frost8", MAG, "Nube de CO2 del extintor y escarcha (congelar al jefe y hacerlo añicos).",
     "The effect is a burst of white CO2 FROST CLOUD with pale ice-blue ICE CRYSTALS: Frame 1: a small white puff. Frame 2: a "
     "growing round frost cloud with snowflake sparkles. Frame 3: a big cloud with jagged ice crystals growing at the bottom. "
     "Frame 4: full size cloud and a ring of ice crystals on the floor. Frame 5: the cloud swirling, crystals shining. Frame 6: "
     "thinner cloud, crystals cracking. Frame 7: ice SHATTERING into shards flying outward. Frame 8: small ice shards and mist."),
    ("boss_leak_fx_web8", MAG, "Telaraña y seda en el piso (telaraña, tormenta de seda, trampa).",
     "The effect is a sticky SILK WEB spreading flat on the floor (seen at a 3/4 angle, a wide flat ellipse), white-grey glossy "
     "threads with small chrome beads. Frame 1: a small knot of threads. Frame 2: 8 radial threads shoot out. Frame 3: the first "
     "circular thread. Frame 4: a full round web. Frame 5: full web shimmering. Frame 6: full web shimmering (other highlights). "
     "Frame 7: threads breaking. Frame 8: a few loose threads."),
    ("boss_leak_fx_void8", MAG, "1-4 humo oscuro del velo (bucle), 5-8 singularidad que atrae (bucle).",
     "Frames 1 to 4 are a loop of a dark purple-grey SMOKE CLOUD (thick rolling puffs, dark outline, a few chrome glints), each "
     "frame the puffs rolled a bit. Frames 5 to 8 are a loop of a small SINGULARITY: a bright white-gold core with a swirling "
     "spiral disk of light and dust being sucked in, seen at a 3/4 angle; each frame the spiral rotated a bit."),
    ("boss_leak_fx_splash8", MINT, "Salpicadura de metal líquido (golpe al jefe, añicos, gota que revienta).",
     "The effect is a LIQUID CHROME SPLASH: a crown splash of grey mercury with bright white highlights and round droplets. "
     "Frame 1: a small chrome drop. Frame 2: a splash ring rising. Frame 3: a crown splash with droplets flying up. Frame 4: "
     "biggest crown, droplets high. Frame 5: droplets falling. Frame 6: small splashes on the floor. Frame 7: a puddle with a few "
     "drops. Frame 8: a small flat puddle."),
    ("boss_leak_fx_clash8", MAG, "Choque de puños y polvo estelar del final.",
     "Frames 1 to 4 are a FIST CLASH ENERGY BURST: two waves of white-silver and pale-blue energy colliding in the center with "
     "lightning crackles and a starburst flash, growing from frame 1 to the biggest in frame 4. Frames 5 to 8 are 4 versions of "
     "a single falling STARDUST STAR projectile: a sharp four-pointed white-gold star with a short sparkling trail pointing DOWN "
     "(the star at the bottom of the cell, the trail going up), each frame twinkling differently."),
]

MOVE_FORMS = [("base", "boss_leak_base8.png", "the base form (no weapons)"),
              ("heroe", "boss_leak_heroe8.png", "the forest hero form (cap, sword, kite shield)"),
              ("agente", "boss_leak_agente8.png", "the tactical agent form (ponytail, knife)"),
              ("campeon", "boss_leak_campeon8.png", "the arena champions form (hood, wand, kama, floating gems)"),
              ("aguijon", "boss_leak_aguijon8.png", "the needle-and-nail form (horned mask, needle, nail)"),
              ("vengador", "boss_leak_vengador8.png", "the avenger form (winged helmet, cape, hammer, round shield)"),
              ("bio", "boss_leak_bio8.png", "the bio-weapon form (hulking, claws, rocket launcher, back tentacles)")]

items = []
for f, bg, note, desc in FX:
    items.append(("A · Efectos animados (8 cuadros, 4x2)", f + ".png", STYLE_IMG, BOSS_IMG, note,
                  f"{PIX} {bg} {FXREF} {FRAMES} {desc} {END}"))

GRIDM = ("Exactly 8 full-body frames of the SAME character in ONE image, arranged in a grid of 4 columns and 2 rows (read left to "
         "right, top row first), all the same size and scale, all in a three-quarter FRONT view facing the viewer, feet on the same "
         "baseline in each row, lots of empty space between them, nothing touching the image edges. Landscape image (3:2).")
for fid, sheet, what in MOVE_FORMS:
    items.append(("B · Cuadros extra para animar fluido (4 de respiración + 4 de caminata)", f"boss_leak_{fid}_move8.png",
                  f"_entregas_runway/bosses/{sheet}", BOSS_IMG,
                  f"Forma {fid}: respiración y caminata en 4 cuadros cada una.",
                  f"{PIX} {MINT} SAME CHARACTER RULE: copy EXACTLY {what} of the liquid-metal boss in the first attached image: same "
                  f"body, weapons, accessories, chrome palette, pixel size and SCALE (the standing height must be the SAME as pose 1 of "
                  f"the first attached image in every frame). The metal is LIQUID: in every frame the surface ripples and drips move a "
                  f"little, so the animation looks alive. {GRIDM} Frames 1 to 4: IDLE BREATHING loop: frame 1 neutral, frame 2 chest "
                  f"slightly up and shoulders raised, a wave of reflection moving down the body, frame 3 highest breath with a drip "
                  f"falling from one hand, frame 4 coming back down, the puddle under the feet rippling. Frames 5 to 8: WALK CYCLE "
                  f"loop: frame 5 left foot forward (contact), frame 6 passing (feet together, body highest), frame 7 right foot "
                  f"forward (contact), frame 8 passing (feet together); the arms swing opposite to the legs and the puddle stretches "
                  f"with each step. No text, no letters, no numbers, no logos, no brand marks, no UI, no frame borders, no speech "
                  f"bubbles, no motion lines, no glow halos, no particle effects."))
items.append(("B · Cuadros extra para animar fluido (4 de respiración + 4 de caminata)", "boss_leak_legend_move8.png",
              "_entregas_runway/bosses/boss_leak_legend8.png", BOSS_IMG,
              "Forma definitiva: aura en bucle (4) + volando en bucle (4).",
              f"{PIX} {MINT} SAME CHARACTER RULE: copy EXACTLY the final form (huge muscles, spiky liquid-metal hair, silver flame aura "
              f"drawn as solid grey-white pixel flames) of the boss in the first attached image: same body, palette, pixel size and SCALE. "
              f"{GRIDM} Frames 1 to 4: IDLE POWER loop: standing with fists clenched, the flame aura flickering and rising differently "
              f"in each frame, chest breathing, a few drips. Frames 5 to 8: FLYING loop with both arms raised and hands open (like pose 7 "
              f"of the first image), the aura and drips moving in each frame, the body floating slightly up and down. No text, no "
              f"letters, no numbers, no logos, no UI, no frame borders, no speech bubbles."))

grok = [f"# TAREA PARA GROKBOT — MEMORY LEAK ronda 2: efectos y animación fluida ({len(items)} hojas)",
"",
"Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo` (rutas relativas a `referencias_animacion/`).",
"Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_FX.md`. Generador: `tools/gen_prompts_leak_fx.py` (re-ejecutable, no pisa las marcas).",
"",
"## Qué se pide",
"Johan vio que los ataques de MEMORY LEAK todavía se dibujan con trazos simples (círculos, líneas, rectángulos) y que el boss se ve tieso. Esta ronda trae:",
"- A: 13 EFECTOS ANIMADOS de 8 cuadros (aviso en el piso, explosión, golpe al piso, rayo, púas, corte, rayo largo, forja, escarcha de CO2, telaraña, humo/singularidad, salpicadura de metal, choque de puños/estrella).",
"- B: 8 hojas de CUADROS EXTRA (4 de respiración + 4 de caminata por forma, y el aura/vuelo de la forma definitiva) para que se mueva fluido.",
"",
"## Reglas clave",
"- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.",
"- Efectos: respetar el FONDO que pide cada prompt (menta o MAGENTA). En los de fondo magenta no puede haber rosa/magenta en el efecto.",
"- Los 8 cuadros en orden de tiempo, mismo centro y misma escala en cada celda (rejilla 4x2 limpia, sin cuadros que se toquen).",
"- Hojas B: misma estatura, armas y paleta que la hoja de poses de esa forma (Imagen 1). Todo gris cromado, sin logos.",
"- Si ChatGPT falla 2 veces (rejilla desordenada, colores, fondo con degradado), probar Gemini. Si falla otra vez, `[!]` con nota.",
"",
"## Guardado",
"Todo en `referencias_animacion/_entregas_runway/bosses/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.",
"Integración (la hace Claude): `tools/slice_leak_sheets.py` → `assets/sprites/bosses/leak/boss_leak_fx<nombre>_<0-7>.png` y `boss_leak_<forma>_idle_0..3 / walk_0..3`.",
"",
"## Progreso",
""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        grok.append(f"### {sec}")
        cur = sec
    grok.append(f"- [ ] `{f}` — {note}")
grok += ["", "## Notas de grokbot", "(resumen al terminar: herramienta usada en cada hoja y qué falló)", ""]

pr = [f"# PROMPTS MEMORY LEAK ronda 2: efectos y animación fluida ({len(items)} hojas)", "",
      "Cada bloque: archivo a guardar, Imagen 1 e Imagen 2 (rutas dentro de `referencias_animacion/`) y el prompt.", ""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        pr += ["", f"## {sec}", ""]
        cur = sec
    pr += [f"### `{f}`", f"- Imagen 1: `{i1}` · Imagen 2: `{i2}` ({note})", "```", p, "```", ""]

gpath = os.path.join(OUT, "GROKBOT_BOSS_LEAK_FX.md")
if os.path.exists(gpath):
    old = open(gpath, encoding="utf-8").read()
    for m in re.finditer(r"- \[(x|!)\] `([^`]+)`(.*)", old):
        for i, line in enumerate(grok):
            if line.startswith(f"- [ ] `{m.group(2)}`"):
                grok[i] = f"- [{m.group(1)}] `{m.group(2)}`{m.group(3)}"
open(gpath, "w", encoding="utf-8").write("\n".join(grok))
open(os.path.join(OUT, "PROMPTS_BOSS_LEAK_FX.md"), "w", encoding="utf-8").write("\n".join(pr))
print("ok", len(items))
