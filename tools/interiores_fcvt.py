# -*- coding: utf-8 -*-
"""Mapas específicos (interiores) de la FCVT para el modo Historia.

Cada interior es una sala en vista 3/4: pared del fondo arriba (WALL filas, se pinta con la tira de pared de
grokbot), paredes laterales e inferior finas, puerta abajo al centro que vuelve al mapa general.
Unidad = tile de 32 px. Objetos: [tipo, x, y, w, h] (rect en tiles; los de y < WALL van colgados en la pared del fondo; el tipo nombra la pieza de la hoja de
grokbot de esa sala, ver PIEZAS). Zonas: áreas donde pelear / donde aparecerán enemigos.

Uso (desde la carpeta del proyecto):  python tools/interiores_fcvt.py
  -> referencias_facultad/mapa_historia/plano_interiores.png + tools/interiores_layout.json
Después: python tools/build_map_fcvt.py (genera scripts/story/interiores_layout.gd y el arte).
"""
import json
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WALL = 3

# pieza -> (hoja de grokbot, índice 0-7, sólida, color provisional)
PIEZAS = {
    # lab de cómputo
    "mesa_pc": ("props_lab_comp", 0, True, (120, 130, 150)),
    "silla": ("props_lab_comp", 1, False, (60, 60, 70)),
    "escritorio_profe": ("props_lab_comp", 2, True, (140, 100, 60)),
    "rack": ("props_lab_comp", 3, True, (40, 44, 52)),
    "impresora": ("props_lab_comp", 5, True, (200, 200, 200)),  # grokbot dibujó la pizarra antes que la impresora
    "pizarra": ("props_lab_comp", 4, False, (240, 240, 240)),
    "planta": ("props_lab_comp", 6, True, (60, 140, 60)),
    "aire": ("props_lab_comp", 7, False, (220, 220, 220)),
    # auditorio
    "butacas": ("props_auditorio", 0, True, (170, 40, 40)),
    "podio": ("props_auditorio", 1, True, (130, 85, 45)),
    "bandera_ec": ("props_auditorio", 2, True, (240, 200, 40)),
    "bandera_u": ("props_auditorio", 3, True, (40, 120, 60)),
    "parlante": ("props_auditorio", 4, True, (30, 30, 30)),
    "pantalla": ("props_auditorio", 5, False, (30, 40, 60)),
    "mesa_panel": ("props_auditorio", 6, True, (110, 70, 40)),
    "maceta": ("props_auditorio", 7, True, (60, 140, 60)),
    # invernadero
    "cama_lechuga": ("props_invernadero", 0, True, (90, 160, 70)),
    "cama_tomate": ("props_invernadero", 1, True, (190, 70, 50)),
    "mesa_plantines": ("props_invernadero", 2, True, (120, 160, 90)),
    "tanque_agua": ("props_invernadero", 3, True, (70, 120, 190)),
    "estante_herr": ("props_invernadero", 4, True, (110, 90, 70)),
    "sacos": ("props_invernadero", 5, True, (190, 170, 120)),
    "carretilla": ("props_invernadero", 6, True, (200, 80, 50)),
    "manguera": ("props_invernadero", 7, False, (60, 150, 80)),
    # lab de biología marina
    "pecera_grande": ("props_lab_bio", 0, True, (80, 170, 210)),
    "tanque_cilindro": ("props_lab_bio", 1, True, (70, 160, 200)),
    "mesa_micro": ("props_lab_bio", 2, True, (200, 200, 205)),
    "lavabo": ("props_lab_bio", 3, True, (180, 190, 200)),
    "estante_frascos": ("props_lab_bio", 4, True, (150, 120, 90)),
    "cartel_peces": ("props_lab_bio", 5, False, (240, 230, 200)),
    "peceras_chicas": ("props_lab_bio", 6, True, (90, 180, 200)),
    "esqueleto": ("props_lab_bio", 7, True, (230, 225, 210)),
}


def rows(kind, xs, ys, w, h):
    return [[kind, x, y, w, h] for y in ys for x in xs]


INTERIORES = {
    "lab_comp": {
        "name": "Lab. de cómputo", "building": "FACCI", "size": [34, 24], "floor": "piso_lab",
        "wall": "pared_lab_comp",
        "objects": (
            [["escritorio_profe", 15, 4, 4, 2], ["pizarra", 15, 0, 4, 3], ["aire", 5, 0, 2, 1], ["aire", 26, 0, 2, 1], ["impresora", 2, 4, 2, 1],
             ["rack", 27, 3, 2, 2], ["rack", 29, 3, 2, 2], ["rack", 31, 3, 2, 2],
             ["planta", 1, 21, 1, 1], ["planta", 32, 21, 1, 1], ["planta", 13, 4, 1, 1]]
            + rows("mesa_pc", [3, 8, 20, 25], [9, 13, 17], 5, 2)
            + rows("silla", [4, 6, 9, 11, 21, 23, 26, 28], [11, 15, 19], 1, 1)),
        "zones": [["Pasillo central", 14, 8, 6, 13], ["Frente del aula", 2, 5, 30, 3]],
        "spawn_note": "La puerta da al pasillo central.",
    },
    "auditorio": {
        "name": "Auditorio FACCI", "building": "FACCI", "size": [36, 28], "floor": "piso_alfombra",
        "wall": "pared_auditorio", "stage": [5, 3, 26, 6], "stage_floor": "piso_madera",
        "objects": (
            [["podio", 9, 4, 2, 2], ["mesa_panel", 15, 4, 6, 2], ["bandera_ec", 25, 3, 1, 2], ["bandera_u", 27, 3, 1, 2],
             ["parlante", 5, 3, 1, 2], ["parlante", 30, 3, 1, 2], ["pantalla", 16, 0, 4, 3],
             ["maceta", 1, 25, 1, 1], ["maceta", 34, 25, 1, 1]]
            + rows("butacas", [4, 20], [11, 13, 15, 17, 19, 21], 12, 1)),
        "zones": [["Escenario", 5, 3, 26, 6], ["Pasillos", 2, 10, 32, 13], ["Entrada", 2, 23, 32, 4]],
        "spawn_note": "Tarima arriba con podio y banderas; butacas rojas con pasillo al centro.",
    },
    "invernadero": {
        "name": "Invernadero", "building": "Agropecuaria", "size": [32, 22], "floor": "piso_grava",
        "wall": "pared_invernadero", "path": [14, 3, 4, 19],
        "objects": (
            [["mesa_plantines", 4, 3, 8, 1], ["mesa_plantines", 20, 3, 8, 1], ["tanque_agua", 28, 16, 2, 2],
             ["estante_herr", 2, 17, 3, 1], ["sacos", 6, 18, 2, 1], ["carretilla", 23, 18, 2, 1], ["manguera", 26, 18, 1, 1]]
            + [["cama_lechuga", 3, 6, 9, 2], ["cama_tomate", 3, 10, 9, 2], ["cama_lechuga", 3, 14, 9, 2],
               ["cama_tomate", 20, 6, 9, 2], ["cama_lechuga", 20, 10, 9, 2], ["cama_tomate", 20, 14, 9, 2]]),
        "zones": [["Camino central", 14, 3, 4, 18], ["Entre camas", 2, 5, 28, 12]],
        "spawn_note": "Camino de concreto al centro, camas de cultivo a los lados.",
    },
    "lab_bio": {
        "name": "Lab. de biología marina", "building": "Ciencias del Mar", "size": [34, 24], "floor": "piso_ceramica",
        "wall": "pared_lab_bio",
        "objects": (
            [["pecera_grande", 2, 4, 7, 2], ["pecera_grande", 25, 4, 7, 2], ["lavabo", 12, 4, 4, 1], ["cartel_peces", 9, 0, 2, 2], ["cartel_peces", 23, 0, 2, 2],
             ["estante_frascos", 18, 3, 3, 2], ["tanque_cilindro", 15, 11, 4, 3], ["esqueleto", 15, 16, 4, 2],
             ["peceras_chicas", 1, 9, 1, 4], ["peceras_chicas", 32, 9, 1, 4]]
            + rows("mesa_micro", [4, 22], [10, 15], 8, 2)),
        "zones": [["Alrededor del tanque", 12, 8, 10, 12], ["Frente de las peceras", 2, 6, 30, 3]],
        "spawn_note": "Peceras grandes al fondo, tanque cilíndrico al centro.",
    },
}

FLOOR_COL = {"piso_lab": (205, 208, 212), "piso_alfombra": (120, 40, 44), "piso_madera": (176, 124, 72),
             "piso_grava": (170, 160, 140), "piso_ceramica": (232, 236, 238), "vereda": (196, 192, 182)}
WALL_COL = {"pared_lab_comp": (236, 236, 228), "pared_auditorio": (200, 190, 170),
            "pared_invernadero": (190, 230, 220), "pared_lab_bio": (220, 236, 240)}


def font(sz, bold=True):
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), sz)


def render_room(key, S=16):
    R = INTERIORES[key]
    W, H = R["size"]
    img = Image.new("RGB", (W * S, H * S + 30), (30, 32, 38))
    d = ImageDraw.Draw(img)
    oy = 30
    d.text((6, 6), "%s  (%s)  %d×%d tiles" % (R["name"], R["building"], W, H), font=font(15), fill="white")
    d.rectangle([0, oy, W * S - 1, oy + H * S - 1], fill=FLOOR_COL[R["floor"]])
    for x in range(W):
        for y in range(H):
            if (x + y) % 2 == 0:
                c = tuple(max(0, v - 10) for v in FLOOR_COL[R["floor"]])
                d.rectangle([x * S, oy + y * S, x * S + S - 1, oy + y * S + S - 1], fill=c)
    if "stage" in R:
        x, y, w, h = R["stage"]
        d.rectangle([x * S, oy + y * S, (x + w) * S - 1, oy + (y + h) * S - 1], fill=FLOOR_COL[R["stage_floor"]])
        d.rectangle([x * S, oy + (y + h) * S - 5, (x + w) * S - 1, oy + (y + h) * S - 1], fill=(90, 60, 30))
    if "path" in R:
        x, y, w, h = R["path"]
        d.rectangle([x * S, oy + y * S, (x + w) * S - 1, oy + (y + h) * S - 1], fill=FLOOR_COL["vereda"])
    # paredes
    d.rectangle([0, oy, W * S - 1, oy + WALL * S - 1], fill=WALL_COL[R["wall"]], outline=(80, 80, 80), width=2)
    d.rectangle([0, oy, S // 2, oy + H * S - 1], fill=(90, 90, 90))
    d.rectangle([W * S - S // 2, oy, W * S - 1, oy + H * S - 1], fill=(90, 90, 90))
    d.rectangle([0, oy + H * S - S // 2, W * S - 1, oy + H * S - 1], fill=(90, 90, 90))
    dx = W // 2 - 2
    d.rectangle([dx * S, oy + H * S - S // 2, (dx + 4) * S, oy + H * S - 1], fill=(250, 220, 80))
    d.text(((dx + 2) * S, oy + H * S - 12), "▼ salida", font=font(11), fill=(30, 30, 30), anchor="mm")
    # zonas
    for z in R["zones"]:
        n, x, y, w, h = z
        d.rectangle([x * S, oy + y * S, (x + w) * S - 1, oy + (y + h) * S - 1], outline=(230, 60, 60), width=2)
        d.text((x * S + 4, oy + (y + h) * S - 14), n, font=font(10), fill=(230, 60, 60))
    # objetos
    done = set()
    for o in R["objects"]:
        k, x, y, w, h = o
        col = PIEZAS[k][3]
        d.rectangle([x * S + 1, oy + y * S + 1, (x + w) * S - 2, oy + (y + h) * S - 2], fill=col, outline=(20, 20, 20))
        if k not in done or w * h >= 4:
            d.text(((x + w / 2) * S, oy + (y + h / 2) * S), k.replace("_", " "), font=font(9), fill="white",
                   anchor="mm", stroke_width=2, stroke_fill="black")
            done.add(k)
    return img


def main():
    rooms = [render_room(k) for k in INTERIORES]
    Wt = max(r.width for r in rooms)
    cw, ch = Wt + 20, max(r.height for r in rooms) + 20
    sheet = Image.new("RGB", (cw * 2, ch * 2 + 40), (30, 32, 38))
    d = ImageDraw.Draw(sheet)
    d.text((10, 10), "Mapas específicos de la FCVT (interiores) — rojo: zonas para pelear", font=font(18), fill="white")
    for i, r in enumerate(rooms):
        sheet.paste(r, ((i % 2) * cw + 10, 40 + (i // 2) * ch))
    out = os.path.join(ROOT, "referencias_facultad", "mapa_historia")
    os.makedirs(out, exist_ok=True)
    sheet.save(os.path.join(out, "plano_interiores.png"))
    data = {"wall_rows": WALL, "pieces": {k: [v[0], v[1], v[2], "#%02x%02x%02x" % v[3]] for k, v in PIEZAS.items()}, "rooms": INTERIORES}
    with open(os.path.join(ROOT, "tools", "interiores_layout.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    print("ok")


if __name__ == "__main__":
    main()
