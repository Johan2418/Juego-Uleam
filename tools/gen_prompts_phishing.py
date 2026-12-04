"""Generate the prompts and the task list for story boss 2: PHISHING (Ciencias del Mar).

Writes:
  referencias_animacion/PROMPTS_BOSS_PHISHING.md  (always rewritten)
  referencias_animacion/GROKBOT_BOSS_PHISHING.md  (created only if missing, so [x] marks survive)

Design: docs/superpowers/specs/2026-12-03-boss-phishing-design.md
Master sheet (approved by Johan, v1): _entregas_runway/bosses/boss_phishing_full.png
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "referencias_animacion"

STYLE = (
    "2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp 1-pixel "
    "black outline, hard square pixels, no anti-aliasing, no blur, no gradients, no painterly shading. "
    "Flat solid mint green background (#A0EFA5) everywhere, no ground, no shadows, no scenery."
)
BOSS = (
    " The boss is called PHISHING: a deep-sea ANGLERFISH from a university marine biology lab, corrupted "
    "by a runaway computer program. It FLOATS in the air as if swimming. Round heavy body in dark navy and "
    "deep violet (#141a33 to #3a3270) with a pale blue scaled belly, ragged violet fins with small holes, "
    "faint lighter-violet CIRCUIT-TRACE lines on its back, two big glassy blue round eyes (the left one "
    "smaller), a wide mouth full of long white needle teeth, two chin barbels ending in small metal FISHING "
    "HOOKS, and a long thin stalk growing from the top of its head that curves forward and ends in a "
    "glowing pale-cyan LURE shaped like a closed ENVELOPE (generic mail icon, no letters)."
)
SAME = (
    " SAME CHARACTER RULE: copy the EXACT design, palette, proportions, pixel size and SCALE of the boss in "
    "the first attached image; its size must be the SAME in every pose unless a pose says otherwise."
)
GRID8 = (
    " Exactly 8 full-body poses of the SAME character in ONE image, arranged in a grid of 4 columns and 2 "
    "rows (read left to right, top row first), all the same size and scale, all in a three-quarter FRONT "
    "view facing LEFT like the first attached image, each centered in its cell, lots of empty space between "
    "them, nothing touching the image edges. Landscape image (3:2)."
)
OBJ8 = (
    " Exactly 8 separate game OBJECTS in ONE image, arranged in a grid of 4 columns and 2 rows, each centered "
    "in its cell, lots of empty space, nothing touching the image edges. Landscape image (3:2)."
)
NO = (
    " No text, no letters, no numbers, no logos, no brand marks, no UI, no frame borders, no speech bubbles, "
    "no motion lines, no glow halos, no particle effects."
)
ARENA = (
    "2D pixel art top-down 3/4 view BOSS ARENA background for a 16-bit SNES style action-RPG, crisp pixels, "
    "no anti-aliasing, no characters, no text."
)
NO_ARENA = " Landscape image (16:9). No text, no letters, no logos, no UI, no characters, no creatures."

FULL = "_entregas_runway/bosses/boss_phishing_full.png"
BASE = "_entregas_runway/bosses/boss_phishing_base8.png"
PLAYER = "_entregas_runway/wadrid_idle_down.png"

# (group, file, image1, image2, note, prompt)
SHEETS = [
    ("B", "boss_phishing_base8.png", FULL, PLAYER,
     "Movimiento base + esconderse/asomar en el tanque + aturdido.",
     STYLE + BOSS + SAME + GRID8 +
     " Pose 1: idle floating, fins raised. Pose 2: idle floating, fins lowered (second idle frame). "
     "Pose 3: swimming forward, body tilted, tail fin bent. Pose 4: swimming, tail fin bent the other way. "
     "Pose 5: HIDING: sunk low, only the top of the head, the eyes and the lure stalk visible above an "
     "invisible line, the lower body cut flat as if under water. Pose 6: PEEKING up again, mouth closed, "
     "eyes narrowed. Pose 7: hurt, recoiling back, mouth twisted, one fin bent. Pose 8: DAZZLED and stunned: "
     "eyes turned plain white, mouth hanging open, lure drooping and dim, body tilted." + NO),
    ("B", "boss_phishing_atk8.png", FULL, BASE,
     "Ataques de las fases 1 y 2: mordida, lanzar el señuelo como caña, burbujas, arpón, embestida.",
     STYLE + BOSS + SAME + GRID8 +
     " Pose 1: BITE wind-up, body pulled back, mouth closed tight. Pose 2: BITE lunge, mouth opened "
     "extremely wide, teeth forward. Pose 3: BITE snap, jaws shut hard, body stretched forward. Pose 4: "
     "LURING: lure held far forward and low, swaying, mouth almost closed, sly eyes. Pose 5: CASTING the "
     "lure like a fishing rod, the stalk whipped forward in a long arc. Pose 6: spitting a stream of "
     "bubbles, cheeks puffed (draw only 3 bubbles). Pose 7: SPEAR aim: the lure stretched into a straight "
     "pointed HARPOON shape aimed forward, body still. Pose 8: RAM charge, body stretched long and flat, "
     "fins pressed back." + NO),
    ("B", "boss_phishing_whale8.png", FULL, BASE,
     "Fase 3 WHALING: inflado gigante.",
     STYLE + BOSS + SAME.replace("its size must be the SAME in every pose unless a pose says otherwise",
                                 "same pixel size, but in this sheet the boss is INFLATED") + GRID8 +
     " In EVERY pose of this sheet the boss is INFLATED like a balloon to about TWICE its normal size: "
     "a huge round sphere with tiny fins, stretched circuit lines and the lure even brighter (keep the "
     "same pixel size, it just takes more pixels). Pose 1: inflated idle. Pose 2: inflated swimming. "
     "Pose 3: INHALING: mouth gaping like a cave, body pulled back. Pose 4: SWALLOWING lunge forward, "
     "mouth wide open. Pose 5: tail SLAM, the body turned showing the big tail fin striking down. Pose 6: "
     "FULL belly after swallowing, mouth shut, belly bulging, smug. Pose 7: SPITTING something out, mouth "
     "wide, body shrinking a bit. Pose 8: hurt, wincing, one side dented." + NO),
    ("B", "boss_phishing_morph8.png", FULL, BASE,
     "Cambios de fase y derrota: romper el vidrio, inflarse, apagón, vencido.",
     STYLE + BOSS + SAME + GRID8 +
     " Pose 1: headbutting forward with eyes shut (hitting glass, the glass itself is NOT drawn). Pose 2: "
     "bursting forward through something, fins spread, mouth roaring. Pose 3: shaking water off, small "
     "drops flying from the body (draw only 4 drops). Pose 4: starting to INFLATE, body 1.3 times bigger. "
     "Pose 5: half inflated, 1.6 times bigger, straining. Pose 6: fully inflated, twice the size, ROARING "
     "upward. Pose 7: the lure flickering OFF, dark, the boss grinning in shadow (darker palette). Pose 8: "
     "DEFEATED: deflated, floating belly up, eyes closed, lure dim and limp." + NO),
    ("C", "boss_phishing_lures8.png", FULL, None,
     "Señuelos reales y falsos (orden: corazón real, corazón falso, orbe real, orbe falso, retrato de ayuda falso, sombra de anzuelo, hilo con boya, señuelo podrido).",
     STYLE + OBJ8 +
     " 1: a small floating red pixel HEART pickup, clean and steady. 2: the SAME heart but FAKE: its red is "
     "slightly too purple, a thin fishing line goes up from its top and a tiny metal hook pierces it. 3: a "
     "small golden glowing energy ORB pickup. 4: the SAME orb but FAKE: slightly greenish gold, with a thin "
     "fishing line and a tiny hook. 5: a round HELP BADGE: a circular ring frame with a blank pale cyan "
     "head-and-shoulders silhouette inside (no face), with a thin fishing line and hook on top (a FAKE "
     "help icon). 6: the dark flat SHADOW of a fishing hook lying on the floor, seen from above. 7: a short "
     "vertical piece of thin fishing line with a small red-and-white round float bobber. 8: a FAKE pickup "
     "ROTTING: a melting dark violet blob dripping, with the hook showing." + NO),
    ("C", "boss_phishing_proj8.png", FULL, None,
     "Proyectiles y efectos (orden: arpón-señuelo, burbuja grande, burbujas chicas, cresta de ola, salpicadura, vidrio roto chico, vidrio roto grande, mandíbula fantasma).",
     STYLE + OBJ8 +
     " Everything matches the palette of the anglerfish boss in the attached image. 1: a flying HARPOON "
     "made from the boss's lure: a long thin violet stalk with a sharp pointed pale-cyan envelope-shaped "
     "tip, pointing right. 2: one big translucent pale-blue BUBBLE with a white shine. 3: a cluster of 5 "
     "small bubbles. 4: a curling blue WATER WAVE crest, side view, white foam on top. 5: a flat water "
     "SPLASH puddle seen from above at an angle. 6: a few small sharp GLASS shards, pale blue-white. 7: one "
     "big broken curved GLASS panel piece. 8: a ghostly pair of violet JAWS with needle teeth closing (a "
     "bite effect), no body." + NO),
    ("C", "boss_phishing_props8.png", FULL, "../assets/sprites/map_fcvt/zona_pecera_grande.png",
     "Objetos de la arena (orden: pecera iluminada, pecera apagada, cardumen de luz, tanque entero, tanque roto, órgano de luz, órgano roto, charco de ácido). Imagen 2 = pecera de la sala para copiar su estilo.",
     STYLE + OBJ8 +
     " The second attached image is the aquarium used in this room: match its style. 1: a big rectangular "
     "AQUARIUM on a dark stand, full of water, glowing softly cyan inside with a few tiny fish. 2: the same "
     "aquarium DARK and almost empty, water low, recharging. 3: a SWARM of about 12 tiny glowing cyan "
     "BIOLUMINESCENT fish in a loose cloud. 4: a tall CYLINDRICAL glass specimen TANK on a metal base, full "
     "of dark blue water, empty inside, a few bubbles. 5: the same cylindrical tank SHATTERED: only the "
     "metal base and jagged glass edges, water spilled around. 6: a glowing pale-cyan LIGHT ORGAN shaped "
     "like a heart with an envelope pattern on it, fleshy violet veins around it. 7: the same light organ "
     "CRACKED, light leaking dim. 8: a flat puddle of sickly green STOMACH ACID with bubbles." + NO),
    ("D", "arena_phishing.png", "../referencias_facultad/fotos/cienciasdelmar_01.jpg", "_entregas_runway/arenas/arena_leak.png",
     "El lab de biología marina desde arriba (3/4). Imagen 1 = foto real; Imagen 2 = arena aprobada como guía de encuadre. Va en _entregas_runway/arenas/.",
     ARENA +
     " A university MARINE BIOLOGY LAB seen from above at a 3/4 angle: light cream ceramic tiled floor "
     "filling most of the image as an open EMPTY fighting area. The back wall at the top: pale blue-green "
     "wall with two fish anatomy posters (pictures only, no text), a steel sink in the middle and a shelf "
     "of specimen jars. Small aquariums along the left and right walls with faint cyan light. A few lab "
     "tables with microscopes pushed against the left and right edges, leaving the CENTER EMPTY (no tank "
     "in the center, no big aquariums: those are separate objects). Cool calm lighting. The first attached "
     "image is a photo of the real building (use only its colors and mood). Same framing, camera angle and "
     "proportions as the second attached image (the floor area must take the same place)." + NO_ARENA),
    ("D", "arena_phishing_caos.png", "_entregas_runway/arenas/arena_phishing.png", None,
     "La misma arena INUNDADA y A OSCURAS (fase 3).",
     ARENA +
     " EXACTLY the same marine biology lab as the attached image, same framing and floor position, but "
     "FLOODED and in a BLACKOUT: shallow dark water covers the whole floor with small ripples, the lights "
     "are off and everything is deep navy and violet, only the small wall aquariums give a faint cyan glow, "
     "specimen jars float on the water, papers drift, one red emergency light above the door. The central "
     "floor area must still be clear to fight on." + NO_ARENA),
    ("D", "arena_phishing_whale.png", "_entregas_runway/arenas/arena_phishing.png", FULL,
     "Interior de la ballena (mini-arena del final). Imagen 1 = encuadre; Imagen 2 = paleta del jefe.",
     ARENA +
     " The INSIDE of a giant anglerfish STOMACH, seen from above at the same 3/4 angle and framing as the "
     "first attached image: a roughly oval cavern of dark violet flesh walls with big curved white RIBS "
     "arching along the top and sides, faint circuit-trace lines glowing on the walls (palette of the "
     "second attached image), small cyan bioluminescent spots, a few green acid puddles near the edges. "
     "Floating STOLEN DATA drifts near the walls: blank plastic cards with no text, old keys, closed "
     "envelopes, padlocks. The center floor is a clear soft fleshy area to fight on. Creepy but readable." +
     NO_ARENA),
    ("E", "phishing_portraits3.png", FULL, None,
     "3 bustos 3x1: normal, furioso, herido. Van a assets/sprites/portraits/phishing_<neutral|angry|hurt>.png.",
     "2D pixel art dialogue PORTRAITS for a 16-bit SNES style RPG, crisp black outline, hard square pixels, "
     "no anti-aliasing, no blur. Flat solid mint green background (#A0EFA5), no frame, no box." + BOSS +
     " Exactly 3 BUST portraits (head, lure and front fins, bottom edge cut straight) of the SAME boss as "
     "the attached image in ONE image, in a row of 3, same size and framing, facing LEFT, much bigger and "
     "more detailed than the sprite but still pixel art, lots of empty space. Landscape image (3:1). "
     "1 NEUTRAL: sly, mouth slightly open, lure glowing calmly. 2 ANGRY: mouth wide open roaring, eyes "
     "narrowed, lure flaring bright. 3 HURT: wincing, a crack across the head, lure flickering dim." + NO),
]

GROUP_TITLES = {
    "B": "## B · Poses (hojas de 8 poses, 4x2)",
    "C": "## C · Señuelos, proyectiles y objetos (hojas 4x2, un objeto por celda)",
    "D": "## D · Arenas (van en _entregas_runway/arenas/)",
    "E": "## E · Retratos del diálogo",
}


def prompts_md() -> str:
    head = (REF / "PROMPTS_BOSS_PHISHING.md").read_text(encoding="utf-8")
    # keep the approved section A exactly as it is
    a_part = head.split("\n## B ")[0].rstrip() + "\n"
    out = [a_part.replace(
        "Las hojas B, C, D y E se escriben cuando Johan apruebe la hoja A (todas copian su diseño).",
        "Hoja A aprobada (v1). B, C, D y E copian su diseño. Generador: `tools/gen_prompts_phishing.py`.")]
    current = None
    for group, name, img1, img2, note, prompt in SHEETS:
        if group != current:
            out.append("\n" + GROUP_TITLES[group] + "\n")
            current = group
        imgs = f"- Imagen 1: `{img1}`" + (f" · Imagen 2: `{img2}`" if img2 else "")
        out.append(f"\n### `{name}`\n{imgs} ({note})\n```\n{prompt}\n```\n")
    return "".join(out)


def grokbot_md() -> str:
    lines = [
        "# TAREA PARA GROKBOT / CODEX — Boss 2 de la HISTORIA: PHISHING (12 hojas)",
        "",
        "Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo` (rutas relativas a `referencias_animacion/`).",
        "Prompts: `referencias_animacion/PROMPTS_BOSS_PHISHING.md`. Generador: `tools/gen_prompts_phishing.py` (no pisa las marcas).",
        "Diseño: `docs/superpowers/specs/2026-12-03-boss-phishing-design.md`.",
        "",
        "## Reglas clave",
        "- Conversación NUEVA por hoja; adjunta Imagen 1 y luego Imagen 2; pega el prompt completo sin cambios.",
        "- Fondo menta liso #A0EFA5. Pixel art duro. Sin texto, logos ni marcas.",
        "- Hojas B, C y E en `_entregas_runway/bosses/`; D en `_entregas_runway/arenas/`. Marca `[x]` al guardar; `[!]` con nota si falla.",
        "- `arena_phishing_caos.png` y `arena_phishing_whale.png` usan `arena_phishing.png`: hacerla primero.",
        "- No toques código, `assets/`, `scenes/` ni `scripts/`.",
        "",
        "## Progreso",
        "",
        "### A · Boss completo",
        "- [x] `boss_phishing_full.png` — aprobada por Johan (v1, generada por Codex).",
    ]
    current = None
    for group, name, _i1, _i2, note, _p in SHEETS:
        if group != current:
            lines += ["", "### " + GROUP_TITLES[group][3:]]
            current = group
        lines.append(f"- [ ] `{name}` — {note.split('. Imagen')[0]}")
    lines += ["", "## Notas", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    (REF / "PROMPTS_BOSS_PHISHING.md").write_text(prompts_md(), encoding="utf-8")
    g = REF / "GROKBOT_BOSS_PHISHING.md"
    if not g.exists():
        g.write_text(grokbot_md(), encoding="utf-8")
    print("ok:", len(SHEETS), "sheets")
