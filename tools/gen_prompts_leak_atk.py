# Genera referencias_animacion/GROKBOT_BOSS_LEAK_ATK.md y PROMPTS_BOSS_LEAK_ATK.md (re-ejecutable: no pisa las marcas [x]).
# Ronda 3 de MEMORY LEAK: animación cuadro a cuadro de CADA ataque (preparar → soltar → seguir → guardia)
# y la cúpula del escudo de Sudo. El juego usa boss_leak_<forma>_<ataque>_0..3 si existen.
import os, re, sys
OUT = sys.argv[1] if len(sys.argv) > 1 else "referencias_animacion"

PIX = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp black outline, hard square pixels, "
       "no anti-aliasing, no blur, no smooth gradients, no painterly shading.")
MINT = "Flat solid mint green background (#A0EFA5) everywhere, no ground, no shadows, no scenery."
MAG = ("Flat solid pure MAGENTA background (#FF00FF) everywhere, no ground, no shadows, no scenery (the magenta is only the "
       "background: do NOT use magenta or pink anywhere in the effect).")
BOSS_IMG = "_entregas_runway/bosses/boss_leak_full.png"

FORMS = {
    "heroe": ("boss_leak_heroe8.png", "the forest hero form (pointed cap, sword in the right hand, kite shield on the left arm)"),
    "agente": ("boss_leak_agente8.png", "the tactical agent form (ponytail, knife, sniper rifle when aiming)"),
    "campeon": ("boss_leak_campeon8.png", "the arena champions form (hood, mace-wand, kama, three floating gems; the ram-horn helmet and forge hammer only in the hammer attacks)"),
    "aguijon": ("boss_leak_aguijon8.png", "the needle-and-nail form (horned mask, long needle with thread, nail blade)"),
    "vengador": ("boss_leak_vengador8.png", "the avenger form (winged helmet, cape, war hammer, round shield)"),
    "bio": ("boss_leak_bio8.png", "the bio-weapon form (hulking body, big claws, rocket launcher, tentacles on the back)"),
}

# forma → [(ataque, qué hace en el juego, los 4 cuadros)]
ATK = {
    "heroe": [
        ("tajo_giratorio", "giro con la espada",
         "1 ANTICIPATION: crouched low, sword pulled back behind the body, shield forward, body twisted. 2 RELEASE: spinning, the sword swung "
         "all the way around at waist height, body turned sideways, cap and drips flying. 3 FOLLOW-THROUGH: spin finished, sword extended to the "
         "other side, one knee bent. 4 GUARD: recovering to a ready stance, sword up in front, shield raised."),
        ("rayo_espada", "alza la espada y la apunta lanzando un rayo",
         "1 ANTICIPATION: sword raised high straight up over the head, the blade shining, leaning back. 2 RELEASE: sword thrust straight "
         "FORWARD toward the viewer's right, arm fully extended, front foot stepping forward. 3 FOLLOW-THROUGH: still thrusting, body "
         "leaning forward, back foot lifting. 4 GUARD: sword back at the side, shield in front, ready."),
        ("bumeran", "lanza un bumerán con la mano izquierda",
         "1 ANTICIPATION: left arm cocked back behind the head holding a curved boomerang, body twisted. 2 RELEASE: left arm whipped "
         "forward, hand open, boomerang just leaving the hand. 3 FOLLOW-THROUGH: left arm across the body, weight on the front foot, hand "
         "empty. 4 GUARD: watching, hand open ready to catch, sword low."),
        ("bombas", "lanza bombas por encima",
         "1 ANTICIPATION: crouched, right hand behind the back holding a round bomb with a lit fuse. 2 RELEASE: overhand lob, arm high "
         "and forward, the bomb leaving the hand. 3 FOLLOW-THROUGH: arm down in front, body bent forward. 4 GUARD: straightening up, "
         "reaching to the belt for the next bomb."),
        ("fase", "ataque de fase: carga la espada y gira",
         "1 ANTICIPATION: sword held up with both hands, the blade glowing white, knees bent, drips rising. 2 RELEASE: huge spin, sword "
         "swung at full reach. 3 FOLLOW-THROUGH: landing from the spin, cape of liquid metal swirling. 4 GUARD: sword pointed forward, "
         "glowing, ready."),
    ],
    "agente": [
        ("cuchillos", "abanico de cuchillos con la mano derecha",
         "1 ANTICIPATION: right arm crossed over the chest holding 5 knives fanned between the fingers. 2 RELEASE: arm swept outward to "
         "the right, the knives leaving the hand in a fan. 3 FOLLOW-THROUGH: arm extended out, hand open, body turned. 4 GUARD: new knives "
         "forming from liquid metal in the hand, ready stance."),
        ("viento", "impulso rápido hacia adelante",
         "1 ANTICIPATION: crouched like a sprinter, one hand on the floor. 2 RELEASE: bursting forward horizontally, body almost flat, "
         "ponytail and drips trailing behind. 3 FOLLOW-THROUGH: sliding to a stop, one foot forward, hand touching the floor. 4 GUARD: "
         "standing up, knife ready."),
        ("francotirador", "apunta y dispara el rifle",
         "1 ANTICIPATION: kneeling on one knee, raising the long sniper rifle to the shoulder. 2 RELEASE: firing, rifle kicking UP from "
         "the recoil, a small muzzle flash, head tilted back. 3 FOLLOW-THROUGH: rifle coming down, working the bolt. 4 GUARD: aiming "
         "again, steady, eye to the scope."),
        ("anclas", "lanza anclas que se clavan en el piso",
         "1 ANTICIPATION: arms crossed low holding two small metal anchors on chains. 2 RELEASE: both arms flung forward and up, the "
         "anchors flying. 3 FOLLOW-THROUGH: arms forward, chains taut. 4 GUARD: pulling the chains back, braced."),
        ("trampa", "coloca una trampa en el piso",
         "1 ANTICIPATION: kneeling down, reaching to the belt. 2 RELEASE: slamming a round disc trap onto the floor with one hand. "
         "3 FOLLOW-THROUGH: hand still on the trap, a ripple on the floor. 4 GUARD: standing up and stepping back, knife ready."),
        ("fase", "ataque de fase: tormenta de filos y rifle",
         "1 ANTICIPATION: both arms crossed over the chest full of knives, rifle on the back. 2 RELEASE: both arms flung wide, knives "
         "leaving in all directions. 3 FOLLOW-THROUGH: arms wide open, chest out. 4 GUARD: swinging the rifle around to aim."),
    ],
    "campeon": [
        ("atadura", "lanza una atadura de luz con la varita",
         "1 ANTICIPATION: mace-wand pulled back over the shoulder, gems orbiting fast. 2 RELEASE: wand swung forward and pointed, the "
         "free hand open. 3 FOLLOW-THROUGH: wand pointed, leaning in. 4 GUARD: wand held across the chest, gems orbiting."),
        ("kunai", "lanza kunais",
         "1 ANTICIPATION: crouched, kama in one hand, the other hand behind the back holding kunai. 2 RELEASE: quick sidearm throw, arm "
         "extended, body low. 3 FOLLOW-THROUGH: spinning on one foot after the throw. 4 GUARD: low ninja stance, kama forward."),
        ("velo", "se cubre de humo y desaparece",
         "1 ANTICIPATION: crouching, hood pulled down, kama crossed over the face. 2 RELEASE: spinning in place, body starting to blur "
         "into liquid streaks. 3 FOLLOW-THROUGH: half the body dissolved into chrome drops. 4 GUARD: reforming low and ready."),
        ("resplandor", "alza los brazos y levanta un escudo de gemas",
         "1 ANTICIPATION: arms crossed in front of the chest, gems pulled close. 2 RELEASE: both arms raised wide up to the sky, the gems "
         "flying up and shining. 3 FOLLOW-THROUGH: arms up, head back. 4 GUARD: arms lowering, palms open, gems orbiting wide."),
        ("singularidad", "atrae con las dos manos hacia un punto",
         "1 ANTICIPATION: both hands pulled back to the hip, cupped together. 2 RELEASE: both hands pushed forward, palms open. "
         "3 FOLLOW-THROUGH: hands forward, fingers curled as if pulling something toward him. 4 GUARD: hands open in front, leaning back."),
        ("fisura", "martillazo de forja contra el piso",
         "1 ANTICIPATION: ram-horn helmet, huge forge hammer raised high over the head with both hands. 2 RELEASE: hammer slammed onto "
         "the floor in front, knees bent. 3 FOLLOW-THROUGH: hammer head on the floor, body bent over it. 4 GUARD: lifting the hammer to "
         "the shoulder."),
        ("carnero", "invoca un carnero de la forja con el martillo",
         "1 ANTICIPATION: ram-horn helmet, forge hammer swung back low behind the body. 2 RELEASE: big upward sweep of the hammer forward. "
         "3 FOLLOW-THROUGH: hammer high in front, one leg lifted. 4 GUARD: hammer resting on the shoulder, stomping."),
        ("fase", "ataque de fase: chispa final, rayo enorme con las dos manos",
         "1 ANTICIPATION: both hands together at the hip charging, gems spinning around them, knees bent. 2 RELEASE: both arms thrust "
         "forward, palms open, leaning into it. 3 FOLLOW-THROUGH: arms forward, body shaking, feet sliding back. 4 GUARD: arms lowering, "
         "steam-like drips."),
    ],
    "aguijon": [
        ("aguja", "lanza la aguja con su hilo",
         "1 ANTICIPATION: needle held back like a javelin over the shoulder, thread hanging. 2 RELEASE: javelin throw, arm forward, "
         "the needle leaving the hand with the thread trailing. 3 FOLLOW-THROUGH: arm forward, holding the thread taut. 4 GUARD: pulling "
         "the thread back, ready."),
        ("embestida", "embestida con el clavo",
         "1 ANTICIPATION: crouched low, nail blade held back, cloak of metal spread. 2 RELEASE: dashing forward horizontally with the nail "
         "pointed forward. 3 FOLLOW-THROUGH: skidding, nail extended, cloak flowing back. 4 GUARD: standing, nail at the side."),
        ("seda", "gira lanzando seda",
         "1 ANTICIPATION: arms crossed, needle and thread wound tight. 2 RELEASE: spinning like a top with the thread whipping in a circle. "
         "3 FOLLOW-THROUGH: spin ending, thread loose around him. 4 GUARD: low stance, needle forward."),
        ("descenso", "salta y cae en picada",
         "1 ANTICIPATION: deep crouch ready to jump. 2 RELEASE: in the air, curled up, nail pointing DOWN. 3 FOLLOW-THROUGH: landed in a "
         "crouch, nail stuck in the floor, splash under the feet. 4 GUARD: pulling the nail out, standing."),
        ("espiritu", "lanza un espíritu de la mano",
         "1 ANTICIPATION: one hand pulled back to the chest, glowing. 2 RELEASE: hand thrust forward, palm open. 3 FOLLOW-THROUGH: hand "
         "forward, body leaning, cloak blown back. 4 GUARD: hand closing, ready."),
        ("fase", "ataque de fase: tormenta de seda",
         "1 ANTICIPATION: arms wide holding the thread between the needle and the nail. 2 RELEASE: whipping both arms in a big X. "
         "3 FOLLOW-THROUGH: arms crossed low, thread flying. 4 GUARD: arms wide again, ready."),
    ],
    "vengador": [
        ("martillo", "lanza el martillo",
         "1 ANTICIPATION: war hammer raised behind the head, body twisted, cape flowing. 2 RELEASE: overhand throw, arm forward, hammer "
         "leaving the hand. 3 FOLLOW-THROUGH: arm extended, hand open, leaning forward. 4 GUARD: hand open raised to call the hammer back."),
        ("escudo", "lanza el escudo",
         "1 ANTICIPATION: round shield pulled across the body to the opposite shoulder. 2 RELEASE: sidearm frisbee throw, arm whipped out. "
         "3 FOLLOW-THROUGH: arm extended, body turned. 4 GUARD: arm open ready to catch, hammer up."),
        ("rayo_pecho", "dispara un rayo desde el pecho",
         "1 ANTICIPATION: arms pulled back, chest pushed out, the chest glowing. 2 RELEASE: arms spread wide back, chest forward firing, "
         "head back. 3 FOLLOW-THROUGH: braced, feet sliding back, cape blown back. 4 GUARD: arms coming forward, chest dimming."),
        ("telarana", "dispara telaraña de la muñeca",
         "1 ANTICIPATION: arm pulled back, wrist bent, two fingers folded. 2 RELEASE: arm thrust forward, wrist flicked, palm up. "
         "3 FOLLOW-THROUGH: arm forward, leaning. 4 GUARD: arm up in front, ready."),
        ("fase", "ataque de fase: alza el martillo y llama al trueno",
         "1 ANTICIPATION: kneeling, hammer held low with both hands. 2 RELEASE: standing tall, hammer raised straight UP to the sky. "
         "3 FOLLOW-THROUGH: hammer up, body shaking with power, cape lifted. 4 GUARD: hammer brought down to the shoulder."),
    ],
    "bio": [
        ("cohete", "dispara el lanzacohetes",
         "1 ANTICIPATION: lifting the rocket launcher onto the shoulder, aiming. 2 RELEASE: firing, launcher kicking back, back blast. "
         "3 FOLLOW-THROUGH: staggered back one step, launcher smoking. 4 GUARD: launcher reloading by itself (metal flowing into it)."),
        ("lengua", "latigazo con la lengua",
         "1 ANTICIPATION: head pulled back, mouth opening, hunched. 2 RELEASE: head thrust forward, mouth open wide. 3 FOLLOW-THROUGH: "
         "head forward, neck stretched. 4 GUARD: head back up, claws ready."),
        ("garra", "zarpazo",
         "1 ANTICIPATION: big claw raised high back over the head. 2 RELEASE: claw swiped diagonally down across the body. "
         "3 FOLLOW-THROUGH: claw low on the other side, body bent. 4 GUARD: both claws up in front."),
        ("tentaculos", "clava los tentáculos en el piso",
         "1 ANTICIPATION: back tentacles raised high like scorpion tails, claws on the floor. 2 RELEASE: tentacles stabbed down into the "
         "floor in front. 3 FOLLOW-THROUGH: tentacles stuck in the floor, body hunched. 4 GUARD: tentacles pulling out, curling up."),
        ("horda", "invoca la horda con los brazos abiertos",
         "1 ANTICIPATION: arms crossed over the chest, hunched. 2 RELEASE: arms flung wide open, roaring, chest out. 3 FOLLOW-THROUGH: "
         "arms wide, drips falling from the hands. 4 GUARD: arms lowering, claws open."),
        ("fase", "ataque de fase: bombardeo",
         "1 ANTICIPATION: launcher aimed UP at the sky, crouched. 2 RELEASE: firing straight up, recoil pushing him down. "
         "3 FOLLOW-THROUGH: firing again, the launcher glowing. 4 GUARD: launcher lowered, smoking."),
    ],
}

COMMON = ("The metal is LIQUID: drips and ripples move between frames. The poses must read clearly as an animation: strong "
          "anticipation, a fast snappy release, a follow-through and a ready stance. Facing the viewer's RIGHT in a three-quarter front "
          "view in every frame (attacks go to the right). No text, no letters, no numbers, no logos, no brand marks, no UI, no frame "
          "borders, no speech bubbles, no motion lines, no glow halos, no particle effects, no projectiles (the game draws them).")

items = []
for form, atks in ATK.items():
    sheet, what = FORMS[form]
    for i in range(0, len(atks), 2):
        pair = atks[i:i + 2]
        rows = len(pair)
        grid = (f"Exactly {4 * rows} full-body frames of the SAME character in ONE image, arranged in a grid of 4 columns and {rows} "
                f"row{'s' if rows > 1 else ''} (read left to right{', top row first' if rows > 1 else ''}), all the same size and scale, "
                f"feet on the same baseline in each row, lots of empty space between them, nothing touching the image edges. "
                f"{'Landscape image (3:2).' if rows > 1 else 'Wide landscape image (2:1).'}")
        desc = []
        for r, (name, _, fr) in enumerate(pair):
            row = "TOP ROW" if (rows > 1 and r == 0) else ("BOTTOM ROW" if rows > 1 else "THE ROW")
            desc.append(f"{row} = one attack in 4 frames: {fr}")
        fname = f"boss_leak_{form}_atk_{'_'.join(n for n, _, _ in pair)}.png"
        note = f"Forma {form}: " + " · ".join(f"{n} ({w})" for n, w, _ in pair)
        prompt = (f"{PIX} {MINT} SAME CHARACTER RULE: copy EXACTLY {what} of the liquid-metal boss in the first attached image: same "
                  f"body, weapons, accessories, chrome palette, pixel size and SCALE (standing height the SAME as pose 1 of the first "
                  f"attached image). {grid} {' '.join(desc)} {COMMON}")
        items.append(("A · Animación de cada ataque (4 cuadros: preparar, soltar, seguir, guardia)", fname,
                      f"_entregas_runway/bosses/{sheet}", BOSS_IMG, note, prompt))

items.append(("B · Escudo de Sudo (final)", "boss_sudo_fx_shield8.png", "_entregas_runway/bosses/boss_sudo_fx_fire8.png",
              "_entregas_runway/bosses/boss_sudo_fx_bolt8.png", "Cúpula verde de Sudo que protege al grupo de la lluvia de estrellas (bucle).",
              f"{PIX} {MAG} Copy the pixel size, outline thickness and bold style of the effect in the first attached image, and the "
              f"GREEN lightning colors of the second attached image (style and color reference only). Exactly 8 animation FRAMES of the "
              f"SAME effect in ONE image, arranged in a grid of 4 columns and 2 rows, in time order, every frame centered in its own "
              f"cell at the SAME scale and center, lots of empty space between cells. Landscape image (3:2). The effect is a "
              f"protective ENERGY DOME seen at a 3/4 angle: a half-sphere of translucent bright green hexagon-like light panels with a "
              f"glowing green ring on the floor, small green lightning crackles and tiny floating green data squares. Frame 1: only the "
              f"ring on the floor. Frame 2: the dome rising halfway from the ring. Frame 3: the full dome. Frames 4 to 8: the full dome "
              f"as a LOOP, the panels shimmering, crackles moving around the edge in each frame. The inside of the dome is mostly "
              f"empty/see-through (only the edges and panel lines are drawn). No text, no letters, no numbers, no symbols, no logos, "
              f"no UI, no characters."))

grok = [f"# TAREA PARA GROKBOT — MEMORY LEAK ronda 3: animación de cada ataque ({len(items)} hojas)",
"",
"Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo` (rutas relativas a `referencias_animacion/`).",
"Prompts: `referencias_animacion/PROMPTS_BOSS_LEAK_ATK.md`. Generador: `tools/gen_prompts_leak_atk.py` (re-ejecutable, no pisa las marcas).",
"",
"## Qué se pide",
"Johan vio que el boss se queda en una sola pose mientras lanza cosas. El juego ya lo anima con lo que hay (se prepara, suelta, vuelve a guardia), pero cada ataque necesita sus propios cuadros:",
"- A: por cada forma, cada ataque en 4 cuadros (PREPARAR → SOLTAR → SEGUIR → GUARDIA), 2 ataques por hoja (rejilla 4x2) o 1 (4x1).",
"- B: la cúpula verde del escudo de Sudo en el final (8 cuadros).",
"",
"## Reglas clave",
"- Conversación NUEVA por hoja, adjunta Imagen 1 y luego Imagen 2, pega el prompt completo sin cambios.",
"- Hojas A: misma estatura, armas y paleta que la hoja de poses de esa forma (Imagen 1). Todo gris cromado, sin logos. Mirando a la DERECHA.",
"- Sin proyectiles ni efectos dibujados (el juego los pone): solo el cuerpo.",
"- Si ChatGPT falla 2 veces (rejilla desordenada, otra estatura, fondo con degradado), probar Gemini. Si falla otra vez, `[!]` con nota.",
"",
"## Guardado",
"Todo en `referencias_animacion/_entregas_runway/bosses/`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.",
"Integración (la hace Claude): `tools/slice_leak_sheets.py` → `assets/sprites/bosses/leak/boss_leak_<forma>_<ataque>_0..3.png` y `assets/sprites/bosses/sudo/boss_sudo_fxshield_0..7.png`.",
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

pr = [f"# PROMPTS MEMORY LEAK ronda 3: animación de cada ataque ({len(items)} hojas)", "",
      "Cada bloque: archivo a guardar, Imagen 1 e Imagen 2 (rutas dentro de `referencias_animacion/`) y el prompt.", ""]
cur = None
for sec, f, i1, i2, note, p in items:
    if sec != cur:
        pr += ["", f"## {sec}", ""]
        cur = sec
    pr += [f"### `{f}`", f"- Imagen 1: `{i1}` · Imagen 2: `{i2}` ({note})", "```", p, "```", ""]

os.makedirs(OUT, exist_ok=True)
gpath = os.path.join(OUT, "GROKBOT_BOSS_LEAK_ATK.md")
if os.path.exists(gpath):
    old = open(gpath, encoding="utf-8").read()
    for m in re.finditer(r"- \[(x|!)\] `([^`]+)`(.*)", old):
        for i, line in enumerate(grok):
            if line.startswith(f"- [ ] `{m.group(2)}`"):
                grok[i] = f"- [{m.group(1)}] `{m.group(2)}`{m.group(3)}"
open(gpath, "w", encoding="utf-8").write("\n".join(grok))
open(os.path.join(OUT, "PROMPTS_BOSS_LEAK_ATK.md"), "w", encoding="utf-8").write("\n".join(pr))
print("ok", len(items))
