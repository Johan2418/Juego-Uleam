# -*- coding: utf-8 -*-
"""Genera referencias_animacion/GROKBOT_ZONAS_FCVT.md y PROMPTS_ZONAS_FCVT.md: piezas de los 4 interiores
(mapas específicos) de la FCVT. Re-ejecutable: conserva las marcas [x]/[!] ya puestas.
Uso: python tools/gen_prompts_zonas_fcvt.py"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HERE = os.path.join(ROOT, "referencias_animacion")
OUT = "referencias_animacion/_entregas_runway/zonas_fcvt"
FOT = "referencias_facultad/fotos"
STYLE = "referencias_animacion/_entregas_runway/mapa_fcvt/edif_facci.png"
SCALE = "referencias_animacion/_entregas_runway/wadrid_idle_down.png"

BASE = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style like the dungeons and "
        "houses of A Link to the Past and Minish Cap, crisp 1-pixel dark outlines, hard square pixels, no anti-aliasing, "
        "no blur, no gradients, no painterly shading, no photo texture. ")
NOTXT = " No text, no letters, no numbers, no logos, no writing on screens or boards, no UI, no people, no characters, no animals."
MINT = ("Flat solid mint green background (#A0EFA5) everywhere around the objects, with a wide empty margin; "
        "nothing touches the image edges; no floor, no shadows painted on the background. ")
TEX = ("Seamless TILEABLE indoor floor texture seen straight from above, filling the WHOLE square image edge to edge "
       "(no background, no border, no frame, no vignette, no furniture). The pattern must repeat perfectly when tiled: "
       "the left edge continues into the right edge and the top into the bottom. Low contrast and calm so characters stay "
       "readable on top of it; no lighting changes across the image. Scale: the student in the LAST attached image would "
       "be about 3 floor tiles tall (scale reference only: do NOT draw him). Square image (1:1). ")
WALLP = ("ONE seamless horizontally TILEABLE strip of an indoor BACK WALL seen straight from the front (the wall at the top "
         "of a room in A Link to the Past), filling the whole image edge to edge: the left edge must continue perfectly "
         "into the right edge so it can repeat side by side. From top to bottom: a thin dark ceiling edge, the wall face, "
         "and a baseboard at the very bottom where it meets the floor. Plain repeating wall only: NO doors, NO windows "
         "that break the repetition, NO furniture, NO posters (they are added separately). Scale: the student in the LAST "
         "attached image is about as tall as the whole wall height (scale reference only: do NOT draw him). Square image (1:1). ")
STY = ("Copy the pixel size, outline thickness and color style of the FIRST attached image (style reference only: "
       "do NOT copy its content). ")


def sheet(desc):
    return (BASE + MINT + "Exactly 8 separate objects in a 4x2 grid, all at the SAME scale, each one centered in its own "
            "grid cell with lots of empty space between them, none touching or overlapping. Furniture is drawn in the classic "
            "top-down three-quarter view of A Link to the Past (we see the top and the front face), NOT isometric, NOT rotated, "
            "facing the viewer. Wall-hung items are drawn flat, seen straight from the front. " + STY +
            "Scale: the student in the LAST attached image (scale reference only: do NOT draw him) is about as tall as a "
            "chair plus a desk. " + desc + " Landscape image (3:2)." + NOTXT)


A = [  # pisos
    ("piso_lab.png", "Material: light grey speckled vinyl floor tiles in a square grid (about 2 tiles per student height), "
     "like a university computer lab, a few darker tiles at random.", [STYLE, SCALE]),
    ("piso_alfombra.png", "Material: dark red auditorium carpet with a subtle small repeating pattern of tiny darker dots.",
     [STYLE, FOT + "/facci_01.jpg", SCALE]),
    ("piso_madera.png", "Material: warm brown wooden stage floor boards running horizontally with thin dark joints and small knots.",
     [STYLE, FOT + "/facci_06.jpg", SCALE]),
    ("piso_grava.png", "Material: greenhouse floor of small grey-beige gravel and packed earth with a few tiny weeds.",
     [STYLE, SCALE]),
    ("piso_ceramica.png", "Material: clean white glossy ceramic lab floor tiles in a square grid with light grey grout and "
     "a few pale blue-grey tiles at random.", [STYLE, SCALE]),
]
B = [  # paredes
    ("pared_lab_comp.png", "Wall: white painted university wall with an OLIVE-YELLOW horizontal band at mid height and a dark "
     "grey baseboard, like the faculty building of the first image.", [STYLE, SCALE]),
    ("pared_auditorio.png", "Wall: auditorium wall with vertical wooden acoustic panels in warm brown over a cream wall, a "
     "small row of round ceiling spotlights at the top edge, dark baseboard. The attached photo shows the real auditorium.",
     [STYLE, FOT + "/facci_06.jpg", SCALE]),
    ("pared_invernadero.png", "Wall: the inside of a greenhouse wall: white metal frame posts and translucent light-green "
     "glass/plastic panels, with blurry green plants seen through the panels and a low olive-yellow concrete base.",
     [STYLE, SCALE]),
    ("pared_lab_bio.png", "Wall: clean laboratory wall with pale blue-white ceramic tiles up to mid height, white paint above, "
     "a thin teal band between them and a grey baseboard.", [STYLE, SCALE]),
]
C = [  # hojas de muebles 4x2
    ("props_lab_comp.png", "Computer lab furniture: 1 a long grey computer desk 5 times as wide as deep with 2 desktop "
     "computers (monitors, keyboards) on top, 2 a black office chair seen from behind, 3 a wooden teacher desk with a laptop "
     "and papers, 4 a tall black server rack with blinking green lights, 5 a WALL-HUNG whiteboard with a projector screen "
     "rolled above it (blank, no writing), 6 a laser printer on a small cabinet, 7 a potted indoor plant, 8 a WALL-HUNG white "
     "split air-conditioner unit.", [STYLE, FOT + "/campus_04.jpg", SCALE]),
    ("props_auditorio.png", "Auditorium furniture: 1 a long ROW of 6 red padded auditorium seats joined side by side seen from "
     "behind-above (red like the photo), 2 a wooden lectern / podium, 3 a flag on a stand with the colors of Ecuador "
     "(yellow, blue, red horizontal stripes, NO coat of arms), 4 a flag on a stand in green and white (no emblem), 5 a tall "
     "black loudspeaker on a stand, 6 a big WALL-HUNG flat TV screen (screen dark blue, blank), 7 a long wooden panel table "
     "with a white tablecloth and 3 microphones, 8 a potted plant in a big pot. The attached photo is the real auditorium.",
     [STYLE, FOT + "/facci_01.jpg", SCALE]),
    ("props_invernadero.png", "Greenhouse items: 1 a long raised wooden garden bed full of green LETTUCE, 2 a long raised "
     "wooden garden bed full of TOMATO plants with red tomatoes on stakes, 3 a long metal table with many small seedling "
     "trays, 4 a blue plastic water tank, 5 a wooden tool rack with a shovel, rake and hoe, 6 a stack of seed and fertilizer "
     "sacks, 7 a red wheelbarrow with soil, 8 a green garden hose on a reel.", [STYLE, SCALE]),
    ("props_lab_bio.png", "Marine biology lab items: 1 a BIG rectangular aquarium on a black stand, 3 times wider than tall, "
     "with tropical fish, corals and bubbles, 2 a tall CYLINDRICAL glass tank with water, a small shark-like fish and bubbles "
     "(a centerpiece), 3 a white lab bench with two microscopes and test tubes, 4 a steel lab sink bench, 5 a wooden shelf "
     "with specimen jars (fish and starfish in liquid), 6 a WALL-HUNG educational poster with a drawing of a fish and its "
     "bones (NO text), 7 a narrow metal rack with small fish tanks stacked vertically, 8 a museum display of a dolphin "
     "skeleton on a low stand.", [STYLE, SCALE]),
]


def imgs_line(imgs):
    return "- Adjuntar: " + " · ".join("Imagen %d: `%s`" % (i + 1, x) for i, x in enumerate(imgs))


def main():
    P = ["# PROMPTS ZONAS FCVT (interiores del modo Historia)\n",
         "Rutas relativas a la carpeta del proyecto `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo`.",
         "Cada bloque: archivo a guardar en `%s/`, las imágenes a adjuntar EN ESE ORDEN y el prompt." % OUT,
         "La primera imagen siempre es `edif_facci.png` (el estilo que ya tiene el mapa). Las fotos son solo referencia.\n"]
    tasks = []
    P.append("## A · Pisos (texturas que se repiten, 1:1)\n")
    for f, d, im in A:
        P += ["### `%s`" % f, imgs_line(im), "```\n%s\n```\n" % (BASE + STY + TEX + d + NOTXT)]
        tasks.append(("A", f))
    P.append("## B · Paredes del fondo (tira que se repite de lado a lado, 1:1)\n")
    for f, d, im in B:
        P += ["### `%s`" % f, imgs_line(im), "```\n%s\n```\n" % (BASE + STY + WALLP + d + NOTXT)]
        tasks.append(("B", f))
    P.append("## C · Muebles y objetos (hojas 4x2, fondo menta)\n")
    for f, d, im in C:
        P += ["### `%s`" % f, imgs_line(im), "```\n%s\n```\n" % sheet(d)]
        tasks.append(("C", f))
    open(os.path.join(HERE, "PROMPTS_ZONAS_FCVT.md"), "w", encoding="utf-8").write("\n".join(P))

    g = os.path.join(HERE, "GROKBOT_ZONAS_FCVT.md")
    old = open(g, encoding="utf-8").read() if os.path.exists(g) else ""
    marks = dict(re.findall(r"- \[(.)\] `([^`]+)`", old))
    G = ["# TAREA PARA GROKBOT — Interiores de la Facultad de Ciencias de la Vida y Tecnologías (%d imágenes)\n" % len(tasks),
         "Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo`.",
         "Prompts: `referencias_animacion/PROMPTS_ZONAS_FCVT.md`. Planos (solo para que entiendas qué se arma): "
         "`referencias_facultad/mapa_historia/plano_interiores.png`.\n",
         "## Qué se pide",
         "Las piezas de 4 salas: laboratorio de cómputo y auditorio (FACCI), invernadero (Agropecuaria) y laboratorio de biología marina (Ciencias del Mar).",
         "- **A · Pisos (5):** texturas cuadradas que se repiten sin costuras. Llenan TODA la imagen.",
         "- **B · Paredes (4):** tira de la pared del fondo que se repite de lado a lado (sin puertas, ventanas ni carteles).",
         "- **C · Muebles (4 hojas de 8):** muebles y objetos de cada sala sobre fondo menta.\n",
         "## Reglas clave",
         "- Conversación NUEVA por imagen. Adjunta las imágenes en el orden del prompt y pega el prompt completo sin cambios.",
         "- SIN TEXTO NI LETRAS en ningún lado (pantallas, pizarras y carteles en blanco o con dibujos). Sin personas.",
         "- Mismo estilo que el mapa (Imagen 1 = `edif_facci.png`). Vista 3/4 recta tipo Zelda, NO isométrica.",
         "- Pisos y paredes: si sale un borde, un marco, un mueble o una mancha de luz, rehacer. La pared debe empalmar de izquierda a derecha.",
         "- Hojas C: fondo menta liso, 8 objetos separados que no se toquen.",
         "- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.\n",
         "## Guardado",
         "`%s/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.\n" % OUT,
         "## Progreso\n"]
    sec = {"A": "### A · Pisos", "B": "### B · Paredes", "C": "### C · Muebles"}
    last = None
    for s, f in tasks:
        if s != last:
            G.append("\n" + sec[s])
            last = s
        G.append("- [%s] `%s`" % (marks.get(f, " "), f))
    G.append("\n## Notas de grokbot\n(resumen al terminar: herramienta usada en cada imagen y qué falló)\n")
    open(g, "w", encoding="utf-8").write("\n".join(G))
    print(len(tasks), "tareas")


if __name__ == "__main__":
    main()
