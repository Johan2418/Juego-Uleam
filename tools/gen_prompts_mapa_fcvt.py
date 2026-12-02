# -*- coding: utf-8 -*-
"""Genera GROKBOT_MAPA_FCVT.md y PROMPTS_MAPA_FCVT.md (mapa general de la FCVT, modo Historia).
Uso: python tools/gen_prompts_mapa_fcvt.py (escribe en referencias_animacion/). Re-ejecutable: conserva las marcas [x]/[!] que ya tenga GROKBOT_MAPA_FCVT.md."""
import os, re
HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "referencias_animacion")
OUT = "referencias_animacion/_entregas_runway/mapa_fcvt"
FOT = "referencias_facultad/fotos"
STYLE = "referencias_animacion/_entregas_runway/arenas/arena_deadbeef.png"
SCALE = "referencias_animacion/_entregas_runway/wadrid_idle_down.png"

BASE = ("2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style like the overworld "
        "of A Link to the Past and Minish Cap, crisp 1-pixel dark outlines, hard square pixels, no anti-aliasing, "
        "no blur, no gradients, no painterly shading, no photo texture. ")
NOTXT = " No text, no letters, no numbers, no logos, no signs with writing, no UI, no people, no characters, no animals."
MINT = ("Flat solid mint green background (#A0EFA5) everywhere around the objects, with a wide empty margin; "
        "nothing touches the image edges; no ground, no shadows painted on the background. ")
CAM = ("Camera: classic top-down three-quarter view (we see the ROOF from above AND the FRONT/SOUTH facade below it, "
       "like the houses in A Link to the Past), the front facade faces the viewer, perfectly straight and centered, "
       "NOT isometric, NOT rotated, NO perspective vanishing lines. ")
REAL = ("The first attached image is a REAL PHOTO of the building: copy its shape, colors, stripes, columns, windows "
        "and proportions as faithfully as possible, but redraw it as clean pixel art in the camera described. ")
STY = ("Copy the pixel size, outline thickness and color style of the second attached image (style reference only: "
       "do NOT copy its content). ")
SC = ("Scale: one floor of the building is about 1.3 times as tall as the student in the third attached image "
      "(scale reference only: do NOT draw him). ")

TEX = ("Seamless TILEABLE top-down ground texture seen straight from above, filling the WHOLE square image edge to "
       "edge (no background, no border, no frame, no vignette). The pattern must repeat perfectly when tiled: the left "
       "edge continues into the right edge and the top into the bottom. Low contrast and calm so characters stay "
       "readable on top of it; no big objects, no single focal detail, no lighting changes across the image. "
       "Scale: the student in the LAST attached image would be about 3 small pattern units tall (scale reference only: "
       "do NOT draw him). Square image (1:1). ")

A = [  # suelos: (archivo, descripción, imágenes)
 ("suelo_pasto.png", "Material: short tropical lawn grass, medium green with a few slightly darker and lighter tufts and tiny dry yellow-green patches (dry coastal Manabí climate).", [SCALE]),
 ("suelo_adoquin.png", "Material: reddish terracotta interlocking paving bricks (adoquín) in a herringbone / running bond pattern like the plazas of the photo, warm brick red with slightly darker joints and a few lighter bricks; the first attached image is a real photo of the paving (copy its color and pattern), the second is the scale reference.", [FOT + "/campus_07.jpg", SCALE]),
 ("suelo_asfalto.png", "Material: dark grey asphalt road surface with very subtle speckles; NO painted lines.", [SCALE]),
 ("suelo_vereda.png", "Material: light grey concrete sidewalk slabs in a square grid with thin joints, a few subtle stains.", [SCALE]),
 ("suelo_tierra.png", "Material: packed light brown dirt path with small pebbles and a few dry leaves, like a trail in a dry tropical forest.", [SCALE]),
 ("suelo_huerto.png", "Material: dark brown tilled farm soil in horizontal furrows with rows of small green crop seedlings (lettuce / corn sprouts), seen from above.", [SCALE]),
 ("suelo_parqueo.png", "Material: medium grey asphalt parking lot; NO painted lines (they are added in-game).", [SCALE]),
]

B = [  # edificios: (archivo, foto, aspecto, descripción)
 ("edif_ciencias_mar.png", "cienciasdelmar_01.jpg", "wide landscape (about 5:2)",
  "Building: 'Facultad Ciencias del Mar', a 2-to-3 storey white university block with LIME-GREEN horizontal bands and lime-green trim, rows of windows with dark glass and small air-conditioner units, a flat roof with a low parapet seen from above (light grey with some AC boxes and a water tank), one clear ENTRANCE DOOR (double glass door with a small awning) in the middle of the front facade at ground level."),
 ("edif_agropecuaria.png", "agropecuaria_01.jpg", "wide landscape (about 2:1)",
  "Building: 'Facultad Agropecuaria', a 3-storey white block with OLIVE-YELLOW horizontal bands, the ground floor is a porch supported by OLIVE-YELLOW V-SHAPED COLUMNS (very important, they are its signature), dark windows in long rows, a flat light grey roof seen from above with AC boxes, one clear main ENTRANCE DOOR in the middle of the ground floor, between the V columns."),
 ("edif_cesecca.png", "lab_cesecca_06.jpg", "landscape (about 2:1)",
  "Building: a 2-storey white laboratory (CESECCA) with OLIVE-YELLOW curved trim and bands, a rounded corner, small windows with dark curtains, a metal roller shutter on one side, a flat roof seen from above, one clear ENTRANCE DOOR in the middle with two small palm plants in pots beside it."),
 ("edif_facci.png", "facci_04.jpg", "very wide landscape (about 3:1)",
  "Building: 'Facultad de Ciencias Informáticas' (FACCI), a long 2-storey white block with OLIVE-YELLOW bands and a darker grey section in the middle, many windows with dark glass, AC units, a flat roof seen from above with AC boxes and antennas, TWO clear ENTRANCE DOORS on the ground floor of the front facade: one at about one quarter of the width (computer labs) and a bigger double door at about two thirds of the width (auditorium)."),
 ("edif_biblioteca.png", "facci_04.jpg", "landscape (about 3:2)",
  "Building: a small 2-storey white library annex in the same style as the photo (olive-yellow bands), big glass windows on the ground floor showing bookshelves inside, flat roof seen from above, one clear glass ENTRANCE DOOR in the middle."),
 ("edif_invernadero.png", "agropecuaria_03.jpg", "square (1:1)",
  "Building: a small university GREENHOUSE: white metal frame with translucent light-green-tinted plastic/glass panels and an arched roof seen from above, green plants visible through the panels, one clear DOOR in the middle of the front side. The photo is only a reference for the faculty's white/olive colors (use olive-yellow on the frame base)."),
 ("edif_comedor.png", "lab_cesecca_04.jpg", "landscape (about 3:2)",
  "Building: a small one-storey campus food stand / cafeteria (comedor): white walls, a striped RED-and-WHITE fabric awning over the front counter, a few plastic tables and chairs under the awning, a flat roof seen from above. The photo shows similar red awnings in the background."),
]

C = [  # hojas de objetos: (archivo, grid, descripción, foto)
 ("props_arboles.png", "4x2", "Exactly 8 separate vegetation objects in a 4x2 grid, all in the same top-down 3/4 view (we see the round leafy crown from above and a short trunk below it): 1-2 big wide tropical shade trees (samán / algarrobo style, very wide flat crowns, the first one the biggest), 3 a medium leafy tree, 4 a small young tree in a round concrete ring, 5 a round dark green bush, 6 a dry-climate shrub with small leaves, 7 a small fan palm, 8 a long rectangular concrete planter full of red and yellow flowers and green plants. The first attached image is a real photo of the campus trees and planters.", FOT + "/agropecuaria_01.jpg"),
 ("props_plaza.png", "4x2", "Exactly 8 separate street-furniture objects in a 4x2 grid, all in the same top-down 3/4 view: 1 a campus BENCH WITH A SMALL ROOF (a wooden bench under a little red tiled roof on two posts, like in the photo), 2 a plain wooden park bench, 3 a tall white FLAGPOLE with a plain yellow flag (no emblem), 4 a tall street lamp post, 5 a green trash bin, 6 a blue drinking-water station (bebedero), 7 a blank notice board on two legs (no writing), 8 a short concrete bollard. The first attached image is a real photo of the bench with roof and the flagpoles.", FOT + "/cienciasdelmar_04.jpg"),
 ("props_autos.png", "4x2", "Exactly 8 separate vehicles in a 4x2 grid, all seen from the same top-down 3/4 view, all parked FACING UP (we see the roof and the rear): 1 a white sedan, 2 a silver sedan, 3 a red hatchback, 4 a dark blue pickup truck, 5 a black SUV, 6 an old orange-brown 80s sedan, 7 a small white university van, 8 a motorcycle. The first attached image is a real photo of the campus parking lot (style of cars).", FOT + "/campus_14.jpg"),
 ("props_bordes.png", "4x2", "Exactly 8 separate border pieces in a 4x2 grid, all in the same top-down 3/4 view, each piece a straight horizontal segment so it can be repeated side by side: 1 a chain-link metal fence segment with posts, 2 a low white concrete wall with an olive-yellow top band, 3 a yellow-and-white painted curb segment, 4 a low hedge segment, 5 a road crosswalk stripe block (white stripes on grey), 6 a metal entrance gate (open), 7 a stack of wooden crates and seed sacks (agricultural), 8 a rack of empty fish tanks / aquarium boxes outside a lab. The first attached image is a real photo for the yellow curbs and white walls.", FOT + "/cienciasdelmar_01.jpg"),
]


def prompt_tex(desc):
    return BASE + TEX + desc + NOTXT


def prompt_build(desc, aspect):
    return (BASE + "ONE single building, isolated. " + MINT + CAM + REAL + STY + SC + desc +
            " The door must be clearly visible and centered on its spot, at ground level. Tropical coastal Ecuador campus, sunny. "
            "Image aspect: " + aspect + "." + NOTXT)


def prompt_props(desc):
    return (BASE + MINT + "All objects at the SAME scale, each one centered in its own grid cell with lots of empty space "
            "between them, none touching or overlapping. Every object drawn in the classic top-down three-quarter view of "
            "A Link to the Past, NOT isometric. " + STY.replace("second", "second") + 
            "Scale: the student in the third attached image (scale reference only: do NOT draw him) is about as tall as a bench. " +
            desc + " Landscape image (3:2)." + NOTXT)


def main():
    P = ["# PROMPTS MAPA FCVT (mapa general del modo Historia)\n",
         "Rutas relativas a la carpeta del proyecto `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo`.",
         "Cada bloque: archivo a guardar en `%s/`, las imágenes a adjuntar EN ESE ORDEN y el prompt." % OUT,
         "Las fotos reales son solo referencia (derechos de sus autores): el resultado debe ser pixel art redibujado.\n"]
    tasks = []
    P.append("## A · Suelos (texturas que se repiten, 1:1)\n")
    for f, d, imgs in A:
        P.append("### `%s`" % f)
        P.append("- Adjuntar: " + " · ".join("Imagen %d: `%s`" % (i + 1, x) for i, x in enumerate(imgs)))
        P.append("```\n%s\n```\n" % prompt_tex(d))
        tasks.append(("A", f))
    P.append("## B · Edificios (uno por imagen, fondo menta)\n")
    for f, foto, asp, d in B:
        imgs = [FOT + "/" + foto, STYLE, SCALE]
        P.append("### `%s`" % f)
        P.append("- Adjuntar: " + " · ".join("Imagen %d: `%s`" % (i + 1, x) for i, x in enumerate(imgs)))
        P.append("```\n%s\n```\n" % prompt_build(d, asp))
        tasks.append(("B", f))
    P.append("## C · Hojas de objetos (4x2, fondo menta)\n")
    for f, g, d, foto in C:
        imgs = [foto, STYLE, SCALE]
        P.append("### `%s`" % f)
        P.append("- Adjuntar: " + " · ".join("Imagen %d: `%s`" % (i + 1, x) for i, x in enumerate(imgs)))
        P.append("```\n%s\n```\n" % prompt_props(d))
        tasks.append(("C", f))
    open(os.path.join(HERE, "PROMPTS_MAPA_FCVT.md"), "w", encoding="utf-8").write("\n".join(P))

    gpath = os.path.join(HERE, "GROKBOT_MAPA_FCVT.md")
    old = open(gpath, encoding="utf-8").read() if os.path.exists(gpath) else ""
    marks = dict(re.findall(r"- \[(.)\] `([^`]+)`", old))
    G = ["# TAREA PARA GROKBOT — Mapa general de la Facultad de Ciencias de la Vida y Tecnologías (%d imágenes)\n" % len(tasks),
         "Proyecto: `C:\\Users\\leopo\\Documents\\Juegos\\Godot\\prototipo`.",
         "Prompts: `referencias_animacion/PROMPTS_MAPA_FCVT.md`. Plano del mapa (solo para que entiendas qué se arma): `referencias_facultad/mapa_historia/plano_fcvt.png`.\n",
         "## Qué se pide",
         "Las piezas para armar el mapa general del modo Historia (vista de arriba 3/4, estilo A Link to the Past):",
         "- **A · Suelos (7):** texturas cuadradas que se repiten sin costuras (pasto, adoquín rojizo, asfalto, vereda, tierra, huerto, parqueadero). Llenan TODA la imagen.",
         "- **B · Edificios (7):** cada edificio de la facultad SOLO, sobre fondo menta, copiado de su foto real: se ve el techo desde arriba y la fachada del frente con su puerta.",
         "- **C · Objetos (4 hojas de 8):** árboles y jardineras, bancas con techito / astas / faroles, autos, cercas y bordes.\n",
         "## Reglas clave",
         "- Conversación NUEVA por imagen. Adjunta las imágenes en el orden que dice el prompt y pega el prompt completo sin cambios.",
         "- SIN TEXTO NI LETRAS en ningún lado (ni el nombre de la facultad en la fachada). Sin personas.",
         "- Vista 3/4 recta como Zelda: NO isométrica ni girada. En los edificios la puerta debe verse clara, al nivel del suelo.",
         "- Suelos: si la textura tiene un objeto grande en medio, un borde, un marco o una mancha de luz, rehacer.",
         "- Edificios y objetos: fondo menta (#A0EFA5) liso y con margen; nada toca los bordes. En las hojas C, objetos separados que no se toquen.",
         "- Si ChatGPT falla 2 veces, probar Gemini. Si falla otra vez, `[!]` con nota.\n",
         "## Guardado",
         "`%s/<nombre exacto>.png`. Marca `[x]` al guardar; `[!]` con nota si falla. No toques código, `assets/`, `scenes/` ni `scripts/`.\n" % OUT,
         "## Progreso\n"]
    sec = {"A": "### A · Suelos", "B": "### B · Edificios", "C": "### C · Objetos"}
    last = None
    for s, f in tasks:
        if s != last:
            G.append("\n" + sec[s]); last = s
        G.append("- [%s] `%s`" % (marks.get(f, " "), f))
    G.append("\n## Notas de grokbot\n(resumen al terminar: herramienta usada en cada imagen y qué falló)\n")
    open(gpath, "w", encoding="utf-8").write("\n".join(G))
    print(len(tasks), "tareas")


if __name__ == "__main__":
    main()
