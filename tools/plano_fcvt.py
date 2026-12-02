# -*- coding: utf-8 -*-
"""Plano cenital simplificado de la Facultad de Ciencias de la Vida y Tecnologías (FCVT, ULEAM).

No es a escala: es la versión "de juego" de la facultad, reconocible pero compacta.
Unidad = 1 tile de 32 px en Godot (el personaje mide ~88 px, casi 3 tiles).
Norte arriba (como en la vista satelital). En la vista 3/4 solo se ven las fachadas SUR,
por eso todas las puertas principales miran al sur.

Uso (desde la carpeta del proyecto):  python tools/plano_fcvt.py
  -> referencias_facultad/mapa_historia/plano_fcvt.png + tools/fcvt_layout.json
Después: python tools/build_map_fcvt.py (convierte el JSON a scripts/story/fcvt_layout.gd y arma los suelos).
"""
import json
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H = 90, 64          # tiles
S = 14                 # px por tile en el plano

# ---------------------------------------------------------------- layout
# rect = [x, y, w, h] en tiles
LAYOUT = {
    "size": [W, H],
    "tile_px": 32,
    "spawn": [35, 4],
    "exit_to_coliseum": [34, 0, 4, 2],
    "roads": [
        {"name": "Calle Universidad", "rect": [34, 0, 4, 64]},
    ],
    "sidewalks": [[33, 0, 1, 64], [38, 0, 1, 64]],
    "crosswalks": [[33, 19, 6, 2], [33, 47, 6, 2]],
    "buildings": [
        {"id": "cdm", "name": "Ciencias del Mar (B-10)", "rect": [5, 3, 22, 9], "facade": 3,
         "accent": "lime", "doors": [{"fx": 0.47, "to": "lab_bio", "label": "Lab. de Biología"}]},
        {"id": "agro", "name": "Agropecuaria (B-15)", "rect": [11, 21, 20, 10], "facade": 4,
         "accent": "olive", "vcols": True, "doors": [{"fx": 0.48, "to": "aula_agro", "label": "Aulas (cerrado)"}]},
        {"id": "cesecca", "name": "Lab. CESECCA", "rect": [5, 42, 13, 7], "facade": 3,
         "accent": "olive", "doors": [{"fx": 0.52, "to": "lab_alimentos", "label": "Lab. de alimentos"}]},
        {"id": "facci", "name": "FACCI (B-16)", "rect": [43, 36, 30, 9], "facade": 3,
         "accent": "olive", "doors": [{"fx": 0.26, "to": "lab_comp", "label": "Lab. de cómputo"},
                                      {"fx": 0.69, "to": "auditorio", "label": "Auditorio"}]},
        {"id": "biblio", "name": "Biblioteca FACCI", "rect": [75, 38, 11, 7], "facade": 3,
         "accent": "olive", "doors": [{"fx": 0.29, "to": None, "label": "(decorado)"}]},
    ],
    "greenhouse": {"name": "Invernadero", "rect": [2, 21, 7, 7], "door_fx": 0.49, "to": "invernadero"},
    "plazas": [
        {"name": "Plaza de las astas", "rect": [5, 12, 22, 7]},
        {"name": "Plaza Agro", "rect": [11, 33, 21, 4]},
        {"name": "Plaza FACCI", "rect": [39, 45, 49, 8]},
        {"name": "Vereda", "rect": [2, 49, 31, 2]},
    ],
    "planters": [],  # Agropecuaria ya trae sus jardineras en el arte de grokbot
    "huerto": [2, 29, 7, 8],
    "forest": {"name": "El Bosque", "rect": [39, 2, 28, 32]},
    "clearing": [47, 13, 12, 9],
    "trails": [[52, 2, 2, 11], [52, 22, 2, 13], [52, 33, 23, 2], [73, 33, 2, 12], [39, 17, 8, 2], [59, 17, 8, 2]],
    "parkings": [
        {"name": "Parqueadero FACCI", "rect": [68, 4, 19, 28]},
        {"name": "Parqueadero CESECCA", "rect": [19, 40, 13, 9]},
    ],
    "kiosks": [
        {"name": "Comedor / Tasty", "rect": [4, 53, 9, 5]},
    ],
    "flags": [[11, 15], [16, 15], [21, 15]],
    "benches": [[7, 17], [24, 17], [44, 49], [58, 49], [72, 49], [27, 35], [50, 19]],
    "big_trees": [[6, 13], [26, 13], [42, 47], [56, 51], [84, 48], [31, 22], [10, 38],
                  [31, 44], [2, 40], [15, 52], [28, 53], [64, 50]],
    "stadium": {"name": "Estadio (fuera del mapa)", "rect": [39, 56, 24, 8]},
    "courts": {"name": "Canchas (fuera del mapa)", "rect": [66, 56, 21, 8]},
    # zonas de enemigos (exteriores) y salas interiores (escenas aparte)
    "zones": [
        {"id": "z_bosque", "name": "1 · El Bosque", "rect": [39, 2, 28, 32], "kind": "exterior"},
        {"id": "z_astas", "name": "2 · Plaza de las astas", "rect": [3, 12, 26, 8], "kind": "exterior"},
        {"id": "z_parq", "name": "3 · Parqueaderos", "rect": [68, 4, 19, 28], "kind": "exterior"},
        {"id": "z_facci", "name": "4 · Plaza FACCI", "rect": [39, 45, 49, 8], "kind": "exterior"},
        {"id": "z_huerto", "name": "5 · Huerto", "rect": [2, 28, 8, 9], "kind": "exterior"},
    ],
    "interiors": [
        {"id": "lab_comp", "name": "Lab. de cómputo", "from": "facci"},
        {"id": "auditorio", "name": "Auditorio FACCI", "from": "facci"},
        {"id": "invernadero", "name": "Invernadero", "from": "greenhouse"},
        {"id": "lab_bio", "name": "Lab. de biología marina (peceras)", "from": "cdm"},
    ],
}

# ---------------------------------------------------------------- colores (sacados de las fotos)
C = {
    "grass": (118, 164, 84), "grass2": (104, 150, 74), "dirt": (176, 148, 104),
    "road": (92, 94, 100), "line": (235, 225, 150), "walk": (196, 192, 182),
    "paver": (176, 104, 92), "paver2": (160, 92, 82), "roof": (214, 214, 208),
    "roof_edge": (150, 150, 146), "wall": (244, 242, 236), "olive": (190, 178, 60),
    "lime": (160, 196, 50), "window": (70, 92, 112), "door": (90, 60, 40),
    "tree": (52, 104, 52), "tree_hi": (78, 132, 64), "trunk": (96, 70, 46),
    "park": (120, 122, 128), "park_line": (230, 230, 230), "glass": (190, 225, 225),
    "soil": (122, 86, 58), "crop": (90, 150, 60), "awning": (200, 70, 70),
    "outside": (70, 76, 70), "text": (20, 20, 20),
}
ZONE_COL = [(230, 60, 60), (240, 140, 30), (60, 120, 230), (170, 60, 200), (40, 170, 120)]


def font(sz, bold=True):
    p = "/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else "")
    return ImageFont.truetype(p, sz)


def R(r):
    x, y, w, h = r
    return [x * S, y * S, (x + w) * S - 1, (y + h) * S - 1]


def label(d, xy, text, f, fill=(255, 255, 255), outline=(0, 0, 0), anchor="mm"):
    d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=3, stroke_fill=outline)


def tree(d, cx, cy, r):
    d.ellipse([cx - r, cy - r + 4, cx + r, cy + r + 4], fill=(40, 70, 40))
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=C["tree"])
    d.ellipse([cx - r * 0.6, cy - r * 0.7, cx + r * 0.3, cy], fill=C["tree_hi"])


def render(path_png):
    LEG = 420
    img = Image.new("RGB", (W * S + LEG, H * S), C["grass"])
    d = ImageDraw.Draw(img)
    # pasto con textura de cuadros suaves
    for y in range(H):
        for x in range(W):
            if (x * 7 + y * 13) % 5 == 0:
                d.rectangle(R([x, y, 1, 1]), fill=C["grass2"])
    # fuera del mapa
    for k in ("stadium", "courts"):
        z = LAYOUT[k]
        d.rectangle(R(z["rect"]), fill=C["outside"])
    sx, sy, sw, sh = LAYOUT["stadium"]["rect"]
    d.rounded_rectangle(R([sx + 2, sy + 1, sw - 4, sh + 4]), radius=60, fill=(170, 80, 60))
    d.rounded_rectangle(R([sx + 4, sy + 3, sw - 8, sh + 2]), radius=40, fill=(90, 150, 70))
    cx, cy, cw, ch = LAYOUT["courts"]["rect"]
    d.rectangle(R([cx + 1, cy + 1, cw - 2, ch - 1]), fill=(70, 120, 170))
    d.line([R([cx + 1, cy + 1, 0, 0])[0], (cy + 4) * S, (cx + cw - 1) * S, (cy + 4) * S], fill="white", width=2)
    # cerca del borde sur
    d.line([0, 56 * S, W * S, 56 * S], fill=(60, 60, 60), width=3)
    for x in range(0, W * S, 10):
        d.line([x, 56 * S - 4, x, 56 * S + 4], fill=(60, 60, 60), width=1)
    # veredas, calle, pasos cebra
    for r in LAYOUT["sidewalks"]:
        d.rectangle(R(r), fill=C["walk"])
    for rd in LAYOUT["roads"]:
        d.rectangle(R(rd["rect"]), fill=C["road"])
        x, y, w, h = rd["rect"]
        for yy in range(y, y + h, 3):
            d.rectangle([(x + w / 2) * S - 2, yy * S + 4, (x + w / 2) * S + 2, yy * S + S * 2 - 4], fill=C["line"])
    for r in LAYOUT["crosswalks"]:
        x, y, w, h = r
        for i in range(w * 2):
            if i % 2 == 0:
                d.rectangle([x * S + i * S / 2, y * S, x * S + (i + 1) * S / 2 - 1, (y + h) * S - 1], fill="white")
    # plazas adoquinadas
    for p in LAYOUT["plazas"]:
        x, y, w, h = p["rect"]
        d.rectangle(R(p["rect"]), fill=C["paver"])
        for yy in range(y * S, (y + h) * S, 7):
            off = 0 if (yy // 7) % 2 else 6
            for xx in range(x * S - off, (x + w) * S, 12):
                d.line([max(xx, x * S), yy, max(xx, x * S), yy + 6], fill=C["paver2"])
            d.line([x * S, yy, (x + w) * S - 1, yy], fill=C["paver2"])
    # parqueaderos
    for pk in LAYOUT["parkings"]:
        x, y, w, h = pk["rect"]
        d.rectangle(R(pk["rect"]), fill=C["park"])
        for yy in range(y + 1, y + h - 1, 3):
            for xx in range(x + 1, x + w - 1, 2):
                d.line([xx * S, yy * S, xx * S, (yy + 2) * S], fill=C["park_line"], width=1)
        import random
        rnd = random.Random(x * 31 + y)
        cars = [(200, 40, 40), (230, 230, 230), (40, 80, 160), (160, 160, 160), (30, 30, 30)]
        for yy in range(y + 1, y + h - 2, 3):
            for xx in range(x + 1, x + w - 2, 2):
                if rnd.random() < 0.45:
                    d.rounded_rectangle([xx * S + 3, yy * S + 3, (xx + 2) * S - 3, (yy + 2) * S - 2], radius=4,
                                        fill=rnd.choice(cars), outline=(20, 20, 20))
        label(d, ((x + w / 2) * S, y * S + 12), pk["name"], font(11))
    # bosque
    fo = LAYOUT["forest"]
    d.rectangle(R(fo["rect"]), fill=(96, 132, 70))
    cl = LAYOUT["clearing"]
    d.ellipse(R(cl), fill=C["dirt"])
    for t in LAYOUT["trails"]:
        d.rectangle(R(t), fill=C["dirt"])
    import random
    rnd = random.Random(7)
    fx, fy, fw, fh = fo["rect"]
    for _ in range(170):
        tx = rnd.uniform(fx + 1, fx + fw - 1)
        ty = rnd.uniform(fy + 1, fy + fh - 1)
        if cl[0] - 1 < tx < cl[0] + cl[2] + 1 and cl[1] - 1 < ty < cl[1] + cl[3] + 1:
            continue
        if any(t[0] - 1 < tx < t[0] + t[2] + 1 and t[1] - 1 < ty < t[1] + t[3] + 1 for t in LAYOUT["trails"]):
            continue
        tree(d, tx * S, ty * S, rnd.uniform(14, 24))
    # huerto e invernadero
    hx, hy, hw, hh = LAYOUT["huerto"]
    d.rectangle(R(LAYOUT["huerto"]), fill=C["soil"])
    for yy in range(hy, hy + hh):
        d.rectangle([hx * S + 4, yy * S + 4, (hx + hw) * S - 5, yy * S + 9], fill=C["crop"])
    gh = LAYOUT["greenhouse"]
    d.rectangle(R(gh["rect"]), fill=C["glass"], outline=(90, 130, 130), width=2)
    gx, gy, gw, ghh = gh["rect"]
    for i in range(1, gw):
        d.line([(gx + i) * S, gy * S, (gx + i) * S, (gy + ghh) * S], fill=(120, 170, 170))
    gdx = gx + gh["door_fx"] * gw - 0.5
    d.rectangle([gdx * S, (gy + ghh) * S - 8, (gdx + 1) * S, (gy + ghh) * S], fill=C["door"])
    # jardineras
    for r in LAYOUT["planters"]:
        d.rectangle(R(r), fill=(150, 150, 140))
        d.rectangle([r[0] * S + 3, r[1] * S + 3, (r[0] + r[2]) * S - 4, (r[1] + r[3]) * S - 4], fill=(70, 130, 60))
        for i in range(r[2] * 2):
            d.ellipse([r[0] * S + i * 7, r[1] * S + 6, r[0] * S + i * 7 + 8, r[1] * S + 14],
                      fill=[(220, 60, 60), (240, 200, 60), (80, 160, 70)][i % 3])
    # kioscos con toldo
    for k in LAYOUT["kiosks"]:
        x, y, w, h = k["rect"]
        d.rectangle(R(k["rect"]), fill=C["wall"], outline=(80, 80, 80))
        for i in range(w * 2):
            d.rectangle([x * S + i * 7, y * S, x * S + i * 7 + 6, (y + 2) * S], fill=C["awning"] if i % 2 else (240, 240, 240))
        label(d, ((x + w / 2) * S, (y + h - 1) * S), k["name"], font(10))
    # edificios (techo + fachada sur en 3/4)
    for b in LAYOUT["buildings"]:
        x, y, w, h = b["rect"]
        fh_ = b["facade"]
        acc = C[b["accent"]]
        d.rectangle(R([x, y + 1, w, h]), fill=(60, 60, 60))  # sombra
        d.rectangle(R([x, y, w, h - fh_]), fill=C["roof"], outline=C["roof_edge"], width=2)
        d.rectangle(R([x, y, w, 1]), fill=acc)
        for i in range(2, w - 2, 4):
            d.rectangle(R([x + i, y + 2, 2, 1]), fill=(180, 180, 175))  # aires acondicionados
        fy = y + h - fh_
        d.rectangle(R([x, fy, w, fh_]), fill=C["wall"], outline=(120, 120, 120))
        d.rectangle(R([x, fy, w, 1]), fill=acc)  # franja amarillo-oliva
        for i in range(1, w - 1, 2):
            d.rectangle([(x + i) * S + 2, (fy + 1) * S + 2, (x + i + 1) * S - 2, (fy + 2) * S - 2], fill=C["window"])
        if b.get("vcols"):
            for i in range(0, w + 1, 3):
                bx = (x + i) * S
                d.line([bx, (y + h) * S, bx + S, (fy + 2) * S], fill=acc, width=4)
                d.line([bx + 2 * S, (y + h) * S, bx + S, (fy + 2) * S], fill=acc, width=4)
        for door in b["doors"]:
            dx = x + door["fx"] * w - 1   # centro de la puerta (fracción del ancho, medida en el arte de grokbot)
            d.rectangle([dx * S - 2, (y + h - 1) * S, (dx + 2) * S + 2, (y + h) * S - 1], fill=C["door"], outline="black")
            if door.get("to"):
                label(d, ((dx + 1) * S, (y + h) * S + 9), "▼ " + door["label"], font(10), fill=(255, 240, 120))
        label(d, ((x + w / 2) * S, (y + (h - fh_) / 2) * S + 3), b["name"], font(14))
    # astas, bancas, árboles grandes
    for fx_, fy_ in LAYOUT["flags"]:
        d.line([fx_ * S, fy_ * S, fx_ * S, (fy_ - 2.5) * S], fill=(230, 230, 230), width=3)
        d.polygon([(fx_ * S, (fy_ - 2.5) * S), (fx_ * S + 16, (fy_ - 2.2) * S), (fx_ * S, (fy_ - 1.9) * S)], fill=(240, 200, 30))
    for bx, by in LAYOUT["benches"]:
        d.rectangle([bx * S - 4, by * S - 6, (bx + 2) * S + 4, by * S + 2], fill=(180, 60, 50), outline="black")  # techito
        d.rectangle([bx * S, by * S + 4, (bx + 2) * S, by * S + 9], fill=(130, 90, 50))
    for tx, ty in LAYOUT["big_trees"]:
        tree(d, tx * S, ty * S, 26)
    # entrada / salida al coliseo + spawn
    ex = LAYOUT["exit_to_coliseum"]
    d.rectangle(R(ex), fill=(250, 220, 80), outline="black", width=2)
    label(d, ((ex[0] + ex[2] / 2) * S, (ex[1] + ex[3]) * S + 12), "▲ al Coliseo", font(12), fill=(255, 240, 120))
    spx, spy = LAYOUT["spawn"]
    d.ellipse([spx * S - 7, spy * S + 10, spx * S + 7, spy * S + 24], fill=(255, 255, 255), outline="black", width=2)
    # zonas de enemigos (contorno punteado)
    for i, z in enumerate(LAYOUT["zones"]):
        col = ZONE_COL[i % len(ZONE_COL)]
        x0, y0, x1, y1 = R(z["rect"])
        for a, b_ in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
            L = max(abs(b_[0] - a[0]), abs(b_[1] - a[1]))
            for s in range(0, int(L), 14):
                t0, t1 = s / L, min(1, (s + 8) / L)
                d.line([a[0] + (b_[0] - a[0]) * t0, a[1] + (b_[1] - a[1]) * t0,
                        a[0] + (b_[0] - a[0]) * t1, a[1] + (b_[1] - a[1]) * t1], fill=col, width=4)
        label(d, (x0 + 6, y1 - 12), z["name"], font(13), fill=col, outline=(255, 255, 255), anchor="lm")
    # nombre de la calle y bosque
    tl = Image.new("RGBA", (260, 24), (0, 0, 0, 0))
    ImageDraw.Draw(tl).text((130, 12), "Calle Universidad", font=font(15), fill="white", anchor="mm", stroke_width=3, stroke_fill="black")
    tl = tl.rotate(90, expand=True)
    img.paste(tl, (int(36 * S - 12), int(25 * S)), tl)
    label(d, ((cl[0] + cl[2] / 2) * S, (cl[1] + cl[3] / 2) * S), "Claro", font(12))
    for k in ("stadium", "courts"):
        z = LAYOUT[k]
        x, y, w, h = z["rect"]
        label(d, ((x + w / 2) * S, (y + 4) * S), z["name"], font(11), fill=(220, 220, 220))
    # brújula
    d.polygon([(W * S - 40, 20), (W * S - 50, 50), (W * S - 30, 50)], fill="white", outline="black")
    label(d, (W * S - 40, 62), "N", font(14))

    # ---- leyenda
    lx = W * S + 16
    d.rectangle([W * S, 0, W * S + LEG, H * S], fill=(30, 32, 38))
    y = 18
    f1, f2, f3 = font(20), font(14), font(13, False)
    d.text((lx, y), "Plano FCVT — modo Historia", font=f1, fill="white"); y += 32
    d.text((lx, y), "Simplificado, no a escala. Norte arriba.", font=f3, fill=(200, 200, 200)); y += 18
    d.text((lx, y), "%d×%d tiles de 32 px (≈%d×%d px)" % (W, H, W * 32, H * 32), font=f3, fill=(200, 200, 200)); y += 30
    d.text((lx, y), "Edificios (puertas al sur)", font=f2, fill=(255, 240, 120)); y += 22
    for t in ["Ciencias del Mar (B-10): blanco y verde limón,", "   astas y bancas con techito al frente",
              "Agropecuaria (B-15): 3 pisos, columnas en V,", "   franjas amarillo-oliva, jardinera",
              "Invernadero + huerto (de Agropecuaria)",
              "Lab. CESECCA + parqueadero + comedor",
              "FACCI (B-16): labs y auditorio",
              "Biblioteca FACCI (decorado)"]:
        d.text((lx, y), t, font=f3, fill="white"); y += 18
    y += 14
    d.text((lx, y), "Zonas de enemigos (exteriores)", font=f2, fill=(255, 240, 120)); y += 22
    for i, z in enumerate(LAYOUT["zones"]):
        col = ZONE_COL[i % len(ZONE_COL)]
        d.rectangle([lx, y + 3, lx + 12, y + 15], fill=col)
        d.text((lx + 20, y), z["name"], font=f3, fill="white"); y += 20
    y += 14
    d.text((lx, y), "Interiores (escenas aparte, ▼ = puerta)", font=f2, fill=(255, 240, 120)); y += 22
    for it in LAYOUT["interiors"]:
        d.text((lx, y), "• " + it["name"], font=f3, fill="white"); y += 18
    y += 14
    d.text((lx, y), "Recorrido", font=f2, fill=(255, 240, 120)); y += 22
    for t in ["Llegas desde el Coliseo por la Calle", "Universidad (punto blanco, arriba).",
              "Oeste: Ciencias del Mar, Agropecuaria,", "CESECCA. Este: el Bosque, parqueadero", "y FACCI con su plaza.",
              "Abajo: estadio y canchas se ven tras", "la cerca (fuera del mapa)."]:
        d.text((lx, y), t, font=f3, fill="white"); y += 18
    y += 14
    d.text((lx, y), "Basado en el letrero del campus y la", font=f3, fill=(170, 170, 170)); y += 17
    d.text((lx, y), "vista satelital (posiciones reales:", font=f3, fill=(170, 170, 170)); y += 17
    d.text((lx, y), "CdM al norte, Agro al centro-oeste,", font=f3, fill=(170, 170, 170)); y += 17
    d.text((lx, y), "FACCI al sureste junto al bosque).", font=f3, fill=(170, 170, 170)); y += 17
    img.save(path_png)


if __name__ == "__main__":
    out = os.path.join(ROOT, "referencias_facultad", "mapa_historia")
    os.makedirs(out, exist_ok=True)
    render(os.path.join(out, "plano_fcvt.png"))
    with open(os.path.join(ROOT, "tools", "fcvt_layout.json"), "w", encoding="utf-8") as f:
        json.dump(LAYOUT, f, ensure_ascii=False, indent=1)
    print("ok")
