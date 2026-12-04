# Genera referencias_animacion/GROKBOT_BOSS_LEAK.md y PROMPTS_BOSS_LEAK.md (re-ejecutable: no pisa las marcas [x]).
import os, re, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "referencias_animacion"

STYLE = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp 1-pixel black outline, "
         "hard square pixels, no anti-aliasing, no blur, no gradients, no painterly shading. Flat solid mint green background "
         "(#A0EFA5) everywhere, no ground, no shadows, no scenery.")
BOSS = ("The boss is called MEMORY LEAK: a runaway program that escaped from the university computer lab server and became a "
        "humanoid made entirely of LIQUID METAL, in the spirit of the liquid-metal assassin robot of 90s sci-fi movies (homage, "
        "NOT a copy of any actor or character). Its whole body is polished GREY CHROME / MERCURY (cool greys from very dark "
        "#2a2c33 to bright #f4f6fa highlights, NO other colors on the body), smooth and slightly dripping, with soft rippling "
        "wave highlights on the chest and a few drips falling from the arms. Tall, athletic, intimidating, slightly bigger than a "
        "person. The head is smooth and FACELESS except two thin glowing eye slits (pale white-blue; red when it attacks). Under its "
        "feet there is always a small puddle of the same liquid metal.")
SAME = ("SAME CHARACTER RULE: copy the EXACT body, proportions, chrome palette, pixel size and SCALE of the boss in the first "
        "attached image; its standing height must be the SAME in every pose.")
HOMAGE = ("HOMAGE RULE: the weapons and accessories are made of the SAME grey liquid metal as the body (no colors, no logos, "
          "no symbols, no faces of real characters); they must be recognizable only by their SHAPE.")
GRID8 = ("Exactly 8 full-body poses of the SAME character in ONE image, arranged in a grid of 4 columns and 2 rows (read left "
         "to right, top row first), all the same size and scale, all in a three-quarter FRONT view facing the viewer, feet on the "
         "same baseline in each row, lots of empty space between them, nothing touching the image edges. Landscape image (3:2).")
NOTXT = "No text, no letters, no numbers, no logos, no brand marks, no UI, no frame borders, no speech bubbles, no motion lines, no glow halos, no particle effects."

FORMS = [
    ("heroe", "HÉROE DEL BOSQUE (homenaje: el héroe de la espada en el bosque)",
     "it has copied the look of a legendary elf swordsman hero: a long pointed floppy CAP hanging back, a broad straight double-edged SWORD with a wide crossguard in its RIGHT hand (the hand on the LEFT side of the image), a tall kite SHIELD with a small embossed triangle in its LEFT hand",
     "Pose 1: idle guard, sword low, shield up. Pose 2: walking, left leg forward. Pose 3: walking, right leg forward. Pose 4: SPIN ATTACK wind-up, sword pulled back behind the body. Pose 5: SPIN ATTACK, body twisted, sword sweeping horizontally. Pose 6: sword raised high pointing up, charging energy (no glow drawn). Pose 7: throwing a curved BOOMERANG with the shield hand. Pose 8: hurt, recoiling back, metal splashing a little."),
    ("agente", "AGENTE TÁCTICO (homenaje: la agente del viento y el tirador elegante)",
     "it has copied two tactical shooter agents: a short ponytail and a tight high collar, a THROWING KNIFE in its RIGHT hand (left side of the image), and a long elegant bolt-action SNIPER RIFLE that it can form with the LEFT arm",
     "Pose 1: idle, knife ready. Pose 2: walking. Pose 3: walking, other leg. Pose 4: throwing a fan of 5 knives (arm extended). Pose 5: DASHING forward low, leaning, wind tail behind (no effect drawn, only the pose). Pose 6: aiming the long sniper rifle at the viewer, one eye slit closed. Pose 7: kneeling and placing a small round TRAP device on the floor. Pose 8: hurt, recoiling back."),
    ("campeon", "CAMPEONES DE LA GRIETA (homenaje: la maga de luz, la ninja, el caballero de las gemas y el dios de la forja)",
     "it has copied four fantasy arena champions: a short hood over the head, a slim MAGIC WAND topped with a round orb in the RIGHT hand (left side of the image), a curved KAMA blade in the LEFT hand, three small diamond GEMS floating around the shoulders, and it can form a massive blacksmith FORGE HAMMER and curled RAM HORNS",
     "Pose 1: idle with the wand. Pose 2: walking. Pose 3: walking, other leg. Pose 4: casting a huge straight laser with the wand held with both hands forward. Pose 5: throwing 3 KUNAI with the kama hand. Pose 6: arms spread wide with the floating gems forming a protective dome (no glow drawn). Pose 7: smashing a giant FORGE HAMMER into the floor, RAM HORNS on the head. Pose 8: hurt, recoiling back."),
    ("aguijon", "AGUJA Y CLAVO (homenaje: la guardiana de la aguja y el pequeño caballero del reino bajo tierra)",
     "it has copied two insect-kingdom heroes: a smooth MASK with two long curved HORNS on the head, a long NEEDLE weapon tied to a thin thread in its RIGHT hand (left side of the image), and a short blunt NAIL sword in its LEFT hand",
     "Pose 1: idle, needle held low. Pose 2: walking. Pose 3: walking, other leg. Pose 4: throwing the needle forward, the thread trailing from the hand. Pose 5: LUNGING forward very low and long. Pose 6: spinning with arms spread, threads whirling around (draw only 3 thin grey threads). Pose 7: diving down from the air, nail pointing down, legs up. Pose 8: hurt, recoiling back."),
    ("vengador", "VENGADOR (homenaje: los superhéroes más llamativos)",
     "it has copied the most iconic comic superheroes: a winged helmet and a long CAPE, a short-handled square WAR HAMMER in its RIGHT hand (left side of the image), a ROUND SHIELD with a star in its LEFT hand, and a round glowing REACTOR shape on the chest (grey, not colored)",
     "Pose 1: idle, hammer and shield ready. Pose 2: walking, cape flowing. Pose 3: walking, other leg. Pose 4: raising the hammer to the sky summoning thunder. Pose 5: throwing the round shield like a disc. Pose 6: both arms back, chest pushed forward firing a beam from the chest reactor (no beam drawn). Pose 7: shooting a WEB line from the wrist with two fingers folded. Pose 8: hurt, recoiling back."),
    ("bio", "ARMA BIOLÓGICA (homenaje: los monstruos de la mansión y del laboratorio)",
     "it has copied bio-weapon horror monsters: a bulky deformed hulking body, one huge eye on one side of the head, long CLAWS on the RIGHT hand (left side of the image), a heavy ROCKET LAUNCHER on the LEFT shoulder, and three TENTACLES coming out of its back",
     "Pose 1: idle, hunched and menacing. Pose 2: heavy walking. Pose 3: heavy walking, other leg. Pose 4: firing the rocket launcher at the viewer. Pose 5: charging forward with the claw raised. Pose 6: a long thin TONGUE lashing out of the head. Pose 7: tentacles stabbing down into the floor. Pose 8: hurt, recoiling back."),
]

items = []  # (sección, archivo, img1, img2, nota, prompt)

items.append(("A · Boss completo (hacer primero y revisar con Johan)", "boss_leak_full.png",
    "bosses/leak_referencia_t1000.png", "_entregas_runway/wadrid_idle_down.png",
    "Primera y más importante: las demás hojas copian esta. Imagen 1 = la referencia del metal líquido que mandó Johan (guárdala con ese nombre). Imagen 2 = escala del jugador.",
    f"{STYLE} {BOSS} The first attached image is only a mood reference for the liquid metal look (do NOT copy the person); the second attached image is the player character: the boss must be about 1.6 times taller than him. ONE single big full-body front view of the boss standing in a menacing pose, arms slightly apart, puddle under the feet, centered with lots of empty space around it. Portrait image (3:4). {NOTXT}"))

items.append(("B · Poses (hojas de 8 poses, 4x2)", "boss_leak_base8.png", "_entregas_runway/bosses/boss_leak_full.png", "_entregas_runway/wadrid_idle_down.png",
    "Forma base (sin copiar a nadie) + el derretirse y volver a subir.",
    f"{STYLE} {BOSS} {SAME} {GRID8} Pose 1: idle, standing tall, fists closed. Pose 2: walking, left leg forward. Pose 3: walking, right leg forward. Pose 4: MELTING: the body half melted down into the puddle, only chest and head above a wide puddle. Pose 5: almost fully melted: a wide flat puddle with a small bump. Pose 6: RISING back out of the puddle, half height, arms still forming. Pose 7: one arm turned into a long sharp metal BLADE stabbing forward. Pose 8: hurt, the chest splashed open with a hole that is closing. {NOTXT}"))

for fid, name, look, poses in FORMS:
    items.append(("B · Poses (hojas de 8 poses, 4x2)", f"boss_leak_{fid}8.png", "_entregas_runway/bosses/boss_leak_full.png", "_entregas_runway/bosses/boss_leak_base8.png",
        f"Forma {name}.",
        f"{STYLE} {BOSS} {SAME} In this sheet {look}. {HOMAGE} {GRID8} {poses} {NOTXT}"))

items.append(("B · Poses (hojas de 8 poses, 4x2)", "boss_leak_legend8.png", "_entregas_runway/bosses/boss_leak_full.png", "_entregas_runway/bosses/boss_leak_base8.png",
    "Forma definitiva del final (SIN LÍMITE DE MEMORIA): más grande y musculosa, pelo en punta, aura de llamas plateadas. Para el choque de puños y la lluvia de polvo estelar.",
    f"{STYLE} {BOSS} {SAME} In this sheet it is in its FINAL form: 25% bigger and hugely muscular like a legendary berserker warrior, spiky upswept hair made of liquid metal, a silver flame-like aura drawn as solid grey-white pixel flames hugging the body. {HOMAGE} {GRID8} Pose 1: idle, arms tensed, fists clenched. Pose 2: roaring with the head back. Pose 3: pulling the RIGHT fist far back to punch (wind-up). Pose 4: punching forward toward the viewer with a GIANT fist. Pose 5: pulling the LEFT fist back. Pose 6: punching with the left fist. Pose 7: flying in the air with both arms raised, hands open, about to rain stars. Pose 8: hit and kneeling, cracks of light all over the body. {NOTXT}"))

items.append(("C · Proyectiles y objetos (hojas 4x2, un objeto por celda)", "boss_leak_proj8.png", "_entregas_runway/bosses/boss_leak_full.png", "",
    "Orden: rayo de espada, cuchillo, kunai, aguja, bumerán, escudo redondo, martillo, cohete.",
    f"{STYLE} Exactly 8 separate game OBJECTS (projectiles) in ONE image, arranged in a grid of 4 columns and 2 rows, each centered in its cell, all pointing to the RIGHT, lots of empty space, nothing touching the image edges. Landscape image (3:2). All made of the same polished GREY LIQUID METAL as the boss in the attached image (cool greys with bright white highlights, no other colors except where said). {HOMAGE} 1: a flying SWORD BEAM shaped like a sword blade made of pale light. 2: a slim THROWING KNIFE. 3: a KUNAI with a ring on the handle. 4: a long thin NEEDLE with a short thread. 5: a curved BOOMERANG. 6: a ROUND SHIELD with a star, seen from the front. 7: a short-handled square WAR HAMMER. 8: a ROCKET with a small orange flame at the back. {NOTXT}"))

items.append(("C · Proyectiles y objetos (hojas 4x2, un objeto por celda)", "boss_leak_proj8b.png", "_entregas_runway/bosses/boss_leak_full.png", "",
    "Orden: telaraña, alma fantasma, estrella, orbe de luz, carnero de la forja, bala, zombi de metal (2 cuadros caminando).",
    f"{STYLE} Exactly 8 separate game OBJECTS in ONE image, arranged in a grid of 4 columns and 2 rows, each centered in its cell, all pointing or facing to the RIGHT, lots of empty space, nothing touching the image edges. Landscape image (3:2). All made of the same polished GREY LIQUID METAL as the boss in the attached image unless said. {HOMAGE} 1: a round sticky SPIDER WEB net. 2: a flying GHOST SPIRIT head with a wispy tail (white-grey). 3: a five-pointed STAR projectile (pale gold-white). 4: a round ORB of white light with two thin rings. 5: a big charging RAM HEAD with curled horns, the horns glowing hot orange. 6: a small BULLET with a short trail. 7: a small shambling ZOMBIE made of liquid metal, arms forward, walking (frame 1). 8: the same zombie, other leg forward (frame 2). {NOTXT}"))

items.append(("C · Proyectiles y objetos (hojas 4x2, un objeto por celda)", "boss_leak_props8.png", "_entregas_runway/bosses/boss_leak_full.png", "",
    "Orden: extintor CO2 listo, extintor vacío, gota de metal, charco/mancha, puño gigante, bote de CO2, bloque de hielo (congelado), carnero de cuerpo entero.",
    f"{STYLE} Exactly 8 separate game OBJECTS in ONE image, arranged in a grid of 4 columns and 2 rows, each centered in its cell, lots of empty space, nothing touching the image edges. Landscape image (3:2). 1: a red CO2 FIRE EXTINGUISHER standing upright with a black hose and a white label without text. 2: the same extinguisher looking empty and frosted, darker. 3: a small DROPLET of grey liquid metal crawling (like a tiny slime). 4: a flat irregular PUDDLE of grey liquid metal seen from above at an angle. 5: a GIANT clenched FIST of grey liquid metal punching to the right. 6: a small white CO2 canister spinning. 7: a translucent ICE crust shaped like a person (to overlay on the frozen boss), pale blue. 8: a full-body charging RAM made of glowing grey metal with hot orange horns. {NOTXT}"))

items.append(("D · Arena (va en _entregas_runway/arenas/)", "arena_leak.png", "../referencias_facultad/fotos/<foto del lab de cómputo>", "_entregas_runway/arenas/arena_sudo.png",
    "El lab de cómputo de la FACCI visto desde arriba (3/4), como las otras arenas. Imagen 2 = una arena aprobada como guía de encuadre. Si no hay foto del lab, mandar solo la Imagen 2.",
    "2D pixel art top-down 3/4 view BOSS ARENA background for a 16-bit SNES style action-RPG, crisp pixels, no anti-aliasing, no characters, no text. A university COMPUTER LAB seen from above at a 3/4 angle: light grey tiled floor filling most of the image as an open empty fighting area, the back wall at the top with a whiteboard in the center, two wall screens, an air conditioner, and on the right a row of tall black SERVER RACKS with green and red lights, from which a few puddles of grey liquid metal are leaking onto the floor. A few desks with computers pushed against the left and right edges, leaving the center EMPTY. Same framing, camera angle and proportions as the second attached image (the floor area must take the same place). Landscape image (16:9). No text, no letters, no logos, no UI."))

items.append(("D · Arena (va en _entregas_runway/arenas/)", "arena_leak_caos.png", "_entregas_runway/arenas/arena_leak.png", "",
    "La misma arena con la DIMENSIÓN ROTA (fase final): grietas, vacío con estrellas, rayos.",
    "2D pixel art top-down 3/4 view BOSS ARENA background for a 16-bit SNES style action-RPG, crisp pixels, no anti-aliasing, no characters, no text. EXACTLY the same computer lab as the attached image, same framing and floor position, but the DIMENSION IS BREAKING: huge black CRACKS split the walls and the floor, through the cracks you see a dark starry void with green, blue and purple lightning, pieces of the floor float upward, the server racks are bent and spill liquid metal everywhere, the light is dim and purple. The central floor area must still be clear to fight on. Landscape image (16:9). No text, no letters, no logos, no UI."))

items.append(("E · Retrato del diálogo", "leak_portraits3.png", "_entregas_runway/bosses/boss_leak_full.png", "",
    "3 bustos 3x1: normal, atacando (ojos rojos), dañado. Van a assets/sprites/portraits/memory leak_<ánimo>.png.",
    f"2D pixel art dialogue PORTRAITS for a 16-bit SNES style RPG, crisp black outline, hard square pixels, no anti-aliasing, no blur. Flat solid mint green background (#A0EFA5), no frame, no box. {BOSS} Exactly 3 BUST portraits (head and shoulders, bottom edge cut straight) of the SAME boss as the attached image in ONE image, in a row of 3, same size and framing, facing the viewer, much bigger and more detailed than the sprite but still pixel art, lots of empty space. Landscape image (3:1). 1 NEUTRAL: calm, cold white-blue eye slits, chrome reflections. 2 ATTACKING: red glowing eye slits, the face rippling, threatening. 3 DAMAGED: cracked and dripping, one side melting, eyes flickering. {NOTXT}"))

def slug(s):
    return s

grok = [f"# TAREA PARA GROKBOT — Boss 1 de la HISTORIA: MEMORY LEAK ({len(items)} hojas)",
"",
"Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo` (rutas relativas a `referencias_animacion/`).",
"Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK.md`. Generador: `tools/gen_prompts_leak.py` (re-ejecutable, no pisa las marcas).",
"",
"## Qué se pide",
"MEMORY LEAK es el primer jefe del modo Historia (Lab. de cómputo de la FACCI): un programa que se escapó del servidor y se volvió un humanoide de METAL LÍQUIDO GRIS (homenaje al robot de metal líquido del cine). Copia armas y movimientos de héroes de videojuegos y cómics con su metal, pero NO se convierte en ellos: todo es gris y sin logos.",
"- A: boss completo (base). Johan lo revisa antes de seguir.",
"- B: 8 hojas de poses 4x2: base (derretirse/subir), 6 formas (héroe, agente, campeones con Ornn, aguja y clavo, vengador, arma biológica) y la forma definitiva del final.",
"- C: 3 hojas de objetos (proyectiles, objetos, extintor, puño, zombi).",
"- D: 2 arenas (lab de cómputo normal y con la dimensión rota).",
"- E: retratos del diálogo (3).",
"",
"## Reglas clave",
"- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.",
"- Imagen 1 de A: guarda la imagen del T-1000 que mandó Johan como `referencias_animacion/bosses/leak_referencia_t1000.png` (solo referencia del metal líquido: NO copiar al actor).",
"- TODO el boss y sus armas en gris cromado. Sin colores, logos, emblemas ni caras de personajes reales. Las armas se reconocen solo por la FORMA.",
"- Misma estatura del boss en todas las hojas B (la de `boss_leak_full.png`). Fondo menta liso #A0EFA5. Pixel art duro, sin difuminado. Sin texto.",
"- Si ChatGPT falla 2 veces (colores, logos, se convierte en el personaje, desordena la rejilla), probar Gemini. Si falla otra vez, `[!]` con nota.",
"",
"## Guardado",
"Hojas A, B, C, E en `referencias_animacion/_entregas_runway/bosses/`; D en `_entregas_runway/arenas/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.",
"Integración (la hace Claude): recorte a `assets/sprites/bosses/leak/boss_leak_<forma>_<pose>.png`, `boss_leak_p_<proyectil>.png`, `boss_leak_extinguisher.png`, `boss_leak_zombie_0/1.png`; arenas a `assets/sprites/arenas/arena_leak(_caos).png`. Mientras no estén, el juego dibuja todo por código.",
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

pr = [f"# PROMPTS BOSS DE LA HISTORIA 1: MEMORY LEAK ({len(items)} hojas)", "",
      "Cada bloque: archivo a guardar, Imagen 1 e Imagen 2 (rutas dentro de `referencias_animacion/`) y el prompt.", ""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        pr += ["", f"## {sec}", ""]
        cur = sec
    imgs = f"Imagen 1: `{i1}`" + (f" · Imagen 2: `{i2}`" if i2 else "")
    pr += [f"### `{f}`", f"- {imgs} ({note})", "```", p, "```", ""]

gpath = os.path.join(OUT, "GROKBOT_BOSS_LEAK.md")
if os.path.exists(gpath):
    old = open(gpath, encoding="utf-8").read()
    for m in re.finditer(r"- \[(x|!)\] `([^`]+)`(.*)", old):
        for i, line in enumerate(grok):
            if line.startswith(f"- [ ] `{m.group(2)}`"):
                grok[i] = f"- [{m.group(1)}] `{m.group(2)}`{m.group(3)}"
open(gpath, "w", encoding="utf-8").write("\n".join(grok))
open(os.path.join(OUT, "PROMPTS_BOSS_LEAK.md"), "w", encoding="utf-8").write("\n".join(pr))
print("ok", len(items))
