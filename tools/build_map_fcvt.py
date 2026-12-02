# -*- coding: utf-8 -*-
"""Arma los datos del mapa general de la FCVT (modo Historia) para Godot.

Uso (desde la carpeta del proyecto):  python tools/build_map_fcvt.py
  1. tools/fcvt_layout.json (lo escribe tools/plano_fcvt.py)  ->  scripts/story/fcvt_layout.gd
  2. Suelos -> assets/sprites/map_fcvt/suelos.png (atlas: un bloque de 8x8 tiles de 32 px por material).
     Si grokbot ya entregó referencias_animacion/_entregas_runway/mapa_fcvt/suelo_<material>.png se usa esa
     textura (reducida a 256 px; si los bordes no empalman se mezclan); si no, se dibuja una provisional.
  3. Edificios de grokbot (edif_*.png, fondo menta) -> assets/sprites/map_fcvt/edif_<id>.png recortados.
  4. Hojas de objetos de grokbot (props_*.png, 4x2) -> assets/sprites/map_fcvt/<hoja>_<i>.png.
Lo que falte se dibuja en el juego con figuras provisionales (scripts/story/fcvt_map.gd).
"""
import json
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "referencias_animacion", "_entregas_runway", "mapa_fcvt")
OUT = os.path.join(ROOT, "assets", "sprites", "map_fcvt")
BLOCK = 256  # 8x8 tiles de 32 px (en fcvt_map.gd: BLOCK_TILES = 8)
PROC = 128   # los suelos provisionales se dibujan a 128 y se agrandan x2

# orden del atlas (columna, fila) = índice % 4, índice // 4 ; debe coincidir con MATS en fcvt_map.gd
MATS = ["pasto", "adoquin", "asfalto", "vereda", "tierra", "huerto", "parqueo", "bosque",
        "fuera", "pista", "cancha", "cesped"]
GROK = {"pasto": "suelo_pasto", "adoquin": "suelo_adoquin", "asfalto": "suelo_asfalto",
        "vereda": "suelo_vereda", "tierra": "suelo_tierra", "huerto": "suelo_huerto",
        "parqueo": "suelo_parqueo", "bosque": "suelo_pasto"}
BUILD = {"cdm": "edif_ciencias_mar", "agro": "edif_agropecuaria", "cesecca": "edif_cesecca",
         "facci": "edif_facci", "biblio": "edif_biblioteca", "greenhouse": "edif_invernadero",
         "kiosk": "edif_comedor"}
PROPS = ["props_arboles", "props_plaza", "props_autos", "props_bordes"]
MINT = (160, 239, 165)


def write_layout():
    src = os.path.join(ROOT, "tools", "fcvt_layout.json")
    with open(src, encoding="utf-8") as f:
        data = json.load(f)
    gd = os.path.join(ROOT, "scripts", "story", "fcvt_layout.gd")
    with open(gd, "w", encoding="utf-8", newline="\n") as f:
        f.write("extends RefCounted\n## GENERADO por tools/build_map_fcvt.py desde tools/fcvt_layout.json (no editar a mano:\n"
                "## cambiar tools/plano_fcvt.py y volver a correr los dos scripts). Unidades = tiles de 32 px.\n\n")
        f.write("const LAYOUT := " + json.dumps(data, ensure_ascii=False, indent="\t") + "\n")
    print("layout ->", os.path.relpath(gd, ROOT))


# ------------------------------------------------------------------ suelos provisionales
def _shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def _noise_tile(base, shades, seed, px=2, density=0.35):
    rnd = random.Random(seed)
    img = Image.new("RGB", (PROC, PROC), base)
    d = ImageDraw.Draw(img)
    for y in range(0, PROC, px):
        for x in range(0, PROC, px):
            if rnd.random() < density:
                d.rectangle([x, y, x + px - 1, y + px - 1], fill=rnd.choice(shades))
    return img


def procedural(mat):
    if mat == "pasto" or mat == "bosque" or mat == "cesped":
        base = {"pasto": (112, 160, 78), "bosque": (88, 128, 62), "cesped": (92, 156, 74)}[mat]
        img = _noise_tile(base, [_shade(base, 0.88), _shade(base, 1.1), _shade(base, 0.8)], sum(map(ord, mat)))
        d = ImageDraw.Draw(img)
        rnd = random.Random(5 + len(mat))
        for _ in range(26):  # matitas
            x, y = rnd.randrange(0, PROC, 2), rnd.randrange(0, PROC, 2)
            c = _shade(base, 0.72)
            d.rectangle([x, y, x + 1, y + 3], fill=c)
            d.rectangle([(x + 2) % PROC, y + 1, (x + 3) % PROC, y + 3], fill=c)
        if mat == "pasto":
            for _ in range(5):  # parches secos (clima de Manta)
                x, y = rnd.randrange(0, PROC - 10, 2), rnd.randrange(0, PROC - 8, 2)
                d.rectangle([x, y, x + 7, y + 3], fill=(150, 168, 86))
        if mat == "cesped":
            for y in range(0, PROC, 32):
                d.rectangle([0, y, PROC, y + 15], fill=_shade(base, 1.06))
        return img
    if mat == "adoquin":
        img = Image.new("RGB", (PROC, PROC), (124, 62, 54))
        d = ImageDraw.Draw(img)
        rnd = random.Random(11)
        cols = [(178, 98, 82), (168, 90, 76), (186, 108, 90), (158, 84, 72), (196, 124, 100)]
        for row in range(PROC // 8):
            off = 0 if row % 2 == 0 else 8
            for x in range(-16, PROC, 16):
                c = rnd.choice(cols)
                x0, y0 = x + off, row * 8
                d.rectangle([x0 + 1, y0 + 1, x0 + 15, y0 + 7], fill=c)
                d.line([x0 + 1, y0 + 1, x0 + 14, y0 + 1], fill=_shade(c, 1.12))
        return img
    if mat in ("asfalto", "parqueo"):
        base = (88, 90, 96) if mat == "asfalto" else (110, 112, 118)
        return _noise_tile(base, [_shade(base, 0.9), _shade(base, 1.1)], 21 if mat == "asfalto" else 22, 2, 0.3)
    if mat == "vereda":
        base = (196, 192, 182)
        img = _noise_tile(base, [_shade(base, 0.95), _shade(base, 1.03)], 31, 2, 0.25)
        d = ImageDraw.Draw(img)
        for i in range(0, PROC, 32):
            d.line([i, 0, i, PROC], fill=_shade(base, 0.8))
            d.line([0, i, PROC, i], fill=_shade(base, 0.8))
        return img
    if mat == "tierra":
        base = (176, 146, 102)
        img = _noise_tile(base, [_shade(base, 0.9), _shade(base, 1.08), (150, 124, 90)], 41, 2, 0.35)
        d = ImageDraw.Draw(img)
        rnd = random.Random(42)
        for _ in range(18):
            x, y = rnd.randrange(0, PROC - 3, 2), rnd.randrange(0, PROC - 3, 2)
            d.rectangle([x, y, x + 3, y + 1], fill=(132, 112, 88))
        return img
    if mat == "huerto":
        img = Image.new("RGB", (PROC, PROC), (112, 78, 52))
        d = ImageDraw.Draw(img)
        for y in range(0, PROC, 16):
            d.rectangle([0, y, PROC, y + 5], fill=(90, 62, 42))
            for x in range(4, PROC, 12):
                d.rectangle([x, y + 8, x + 5, y + 13], fill=(84, 150, 58))
                d.rectangle([x + 1, y + 8, x + 3, y + 9], fill=(120, 186, 80))
        return img
    if mat == "fuera":
        return _noise_tile((64, 70, 64), [(58, 64, 58), (72, 78, 72)], 51, 4, 0.3)
    if mat == "pista":
        return _noise_tile((176, 82, 62), [(166, 76, 58), (186, 92, 70)], 61, 2, 0.3)
    if mat == "cancha":
        return _noise_tile((70, 118, 168), [(66, 112, 160), (76, 124, 174)], 71, 2, 0.2)
    raise ValueError(mat)


def make_seamless(img):
    """Mezcla los bordes con la versión desplazada media vuelta para que la textura se repita."""
    w, h = img.size
    off = Image.new("RGB", (w, h))
    off.paste(img, (-w // 2, -h // 2))
    off.paste(img, (w // 2, -h // 2))
    off.paste(img, (-w // 2, h // 2))
    off.paste(img, (w // 2, h // 2))
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    band = w // 6
    for i in range(band):
        v = int(255 * (1 - i / band))
        md.rectangle([i, i, w - 1 - i, h - 1 - i], outline=v)
    return Image.composite(off, img, mask)


def from_grokbot(name):
    p = os.path.join(SRC, name + ".png")
    if not os.path.exists(p):
        return None
    im = Image.open(p).convert("RGB")
    s = min(im.size)
    im = im.crop(((im.width - s) // 2, (im.height - s) // 2, (im.width + s) // 2, (im.height + s) // 2))
    im = im.resize((BLOCK, BLOCK), Image.BOX)
    a = im.load()
    def diff(p, q):
        return sum(abs(p[k] - q[k]) for k in range(3)) / 3.0
    h = BLOCK // 2
    edge = sum(diff(a[0, y], a[BLOCK - 1, y]) + diff(a[y, 0], a[y, BLOCK - 1]) for y in range(BLOCK))
    inner = sum(diff(a[h - 1, y], a[h, y]) + diff(a[y, h - 1], a[y, h]) for y in range(BLOCK))
    return make_seamless(im) if edge > inner * 2.0 + BLOCK * 5 else im


def write_atlas():
    os.makedirs(OUT, exist_ok=True)
    atlas = Image.new("RGB", (BLOCK * 4, BLOCK * ((len(MATS) + 3) // 4)))
    used = []
    for i, m in enumerate(MATS):
        img = None
        if m in GROK:
            img = from_grokbot(GROK[m])
            if img is not None and m == "bosque":
                img = Image.eval(img, lambda v: int(v * 0.82))
        if img is None:
            img = procedural(m).resize((BLOCK, BLOCK), Image.NEAREST)
        else:
            used.append(m)
        atlas.paste(img, ((i % 4) * BLOCK, (i // 4) * BLOCK))
    atlas.save(os.path.join(OUT, "suelos.png"))
    print("suelos.png  (grokbot: %s)" % (", ".join(used) or "ninguno, provisionales"))


# ------------------------------------------------------------------ edificios y objetos de grokbot
def _cut_mint(im, tol=70, crop=True):
    """Quita el fondo menta rellenando desde los bordes (no toca verdes claros de adentro, p. ej. vidrios)."""
    rgb = im.convert("RGB")
    w, h = rgb.size
    mark = (255, 0, 255)
    for x in range(0, w, 8):
        for y in (0, h - 1):
            if sum(abs(a - b) for a, b in zip(rgb.getpixel((x, y)), MINT)) < tol:
                ImageDraw.floodfill(rgb, (x, y), mark, thresh=tol)
    for y in range(0, h, 8):
        for x in (0, w - 1):
            if sum(abs(a - b) for a, b in zip(rgb.getpixel((x, y)), MINT)) < tol:
                ImageDraw.floodfill(rgb, (x, y), mark, thresh=tol)
    out = im.convert("RGBA")
    po, pr = out.load(), rgb.load()
    for y in range(h):
        for x in range(w):
            if pr[x, y] == mark:
                po[x, y] = (0, 0, 0, 0)
    # borde: píxeles medio menta pegados al fondo -> fuera (sin halo verde)
    alpha = out.getchannel("A").filter(ImageFilter.MinFilter(3))
    for y in range(h):
        for x in range(w):
            r, g, b, a = po[x, y]
            if a and alpha.getpixel((x, y)) == 0 and g > r + 25 and g > b + 15 and g > 170:
                po[x, y] = (0, 0, 0, 0)
    if not crop:
        return out
    bb = out.getbbox()
    return out.crop(bb) if bb else out


def _blobs(sheet, n=8):
    """Recorta las n piezas de una hoja (fondo menta) por manchas conectadas, en orden de lectura
    (fila de arriba y luego la de abajo, de izquierda a derecha). Grokbot no siempre las deja
    centradas en la grilla 4x2, así que no se corta por celdas."""
    full = _cut_mint(sheet, crop=False)
    k = 4
    small = full.getchannel("A").resize((sheet.width // k, sheet.height // k), Image.BOX).filter(ImageFilter.MaxFilter(5))
    w, h = small.size
    px = small.load()
    seen = bytearray(w * h)
    boxes = []
    for y0 in range(h):
        for x0 in range(w):
            if px[x0, y0] < 20 or seen[y0 * w + x0]:
                continue
            st = [(x0, y0)]
            seen[y0 * w + x0] = 1
            x1 = x2 = x0
            y1 = y2 = y0
            cnt = 0
            while st:
                x, y = st.pop()
                cnt += 1
                x1, x2, y1, y2 = min(x1, x), max(x2, x), min(y1, y), max(y2, y)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny] >= 20:
                        seen[ny * w + nx] = 1
                        st.append((nx, ny))
            boxes.append((cnt, (x1 * k, y1 * k, (x2 + 1) * k, (y2 + 1) * k)))
    boxes = [b for _, b in sorted(boxes, reverse=True)[:n]]
    boxes.sort(key=lambda b: (0 if (b[1] + b[3]) / 2 < sheet.height / 2 else 1, b[0]))
    # menta encerrada (huecos dentro de una pieza, p. ej. entre las patas): fuera solo si es casi exacta
    po = full.load()
    for y in range(full.height):
        for x in range(full.width):
            r, g, b_, a = po[x, y]
            if a and abs(r - MINT[0]) + abs(g - MINT[1]) + abs(b_ - MINT[2]) < 36:
                po[x, y] = (0, 0, 0, 0)
    out = []
    for b in boxes:
        piece = full.crop(b)
        bb = piece.getbbox()
        out.append(piece.crop(bb) if bb else piece)
    return out


## Ancho final en píxeles del juego (se dibujan a escala 1, sin estirar en Godot).
PROP_W = {
    "props_arboles": [176, 160, 112, 60, 66, 66, 84, 112],
    "props_autos": [52, 52, 52, 56, 56, 52, 56, 30],
    "props_plaza": [86, 64, 110, 34, 28, 36, 60, 20],
    "props_bordes": [64, 64, 64, 64, 64, 96, 76, 76],
}


def _fit(im, width):
    h = max(1, round(im.height * width / im.width))
    return im.resize((width, h), Image.BOX)


def _fit_box(im, width, max_h=None):
    """Como _fit, pero si queda más alta que max_h se achica para no pasar esa altura."""
    out = _fit(im, width)
    if max_h and out.height > max_h:
        out = im.resize((max(1, round(im.width * max_h / im.height)), max_h), Image.BOX)
    return out


def _widths():
    with open(os.path.join(ROOT, "tools", "fcvt_layout.json"), encoding="utf-8") as f:
        L = json.load(f)
    w = {b["id"]: b["rect"][2] * 32 for b in L["buildings"]}
    w["greenhouse"] = L["greenhouse"]["rect"][2] * 32
    w["kiosk"] = L["kiosks"][0]["rect"][2] * 32
    return w


def write_buildings():
    n = 0
    widths = _widths()
    for bid, name in BUILD.items():
        p = os.path.join(SRC, name + ".png")
        if os.path.exists(p):
            _fit(_cut_mint(Image.open(p)), widths[bid]).save(os.path.join(OUT, "edif_%s.png" % bid))
            n += 1
    print("edificios de grokbot:", n)


def write_props():
    n = 0
    for name in PROPS:
        p = os.path.join(SRC, name + ".png")
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGB")
        cw, ch = im.width // 4, im.height // 2
        for i in range(8):
            cell = im.crop(((i % 4) * cw, (i // 4) * ch, (i % 4 + 1) * cw, (i // 4 + 1) * ch))
            _fit(_cut_mint(cell), PROP_W[name][i]).save(os.path.join(OUT, "%s_%d.png" % (name, i)))
            n += 1
    print("objetos de grokbot:", n)


# ------------------------------------------------------------------ interiores (mapas específicos)
ZSRC = os.path.join(ROOT, "referencias_animacion", "_entregas_runway", "zonas_fcvt")
## orden del atlas pisos.png (igual que FLOORS en scripts/story/fcvt_interior.gd)
FLOORS = ["piso_lab", "piso_alfombra", "piso_madera", "piso_grava", "piso_ceramica", "vereda"]
FLOOR_BASE = {"piso_lab": (204, 207, 212), "piso_alfombra": (120, 38, 44), "piso_madera": (172, 120, 70),
              "piso_grava": (168, 158, 138), "piso_ceramica": (232, 236, 238)}
WALLS = ["pared_lab_comp", "pared_auditorio", "pared_invernadero", "pared_lab_bio"]
## ancho de UNA copia de cada pieza en px del juego (las mesas largas o filas de butacas se repiten)
UNIT_W = {"butacas": 192, "peceras_chicas": 32}


def _proc_floor(m):
    base = FLOOR_BASE[m]
    img = _noise_tile(base, [_shade(base, 0.95), _shade(base, 1.04)], sum(map(ord, m)), 2, 0.25)
    d = ImageDraw.Draw(img)
    if m in ("piso_lab", "piso_ceramica"):
        for i in range(0, PROC, 32):
            d.line([i, 0, i, PROC], fill=_shade(base, 0.85))
            d.line([0, i, PROC, i], fill=_shade(base, 0.85))
    if m == "piso_madera":
        for y in range(0, PROC, 12):
            d.line([0, y, PROC, y], fill=_shade(base, 0.7))
    return img


def write_interiors():
    src = os.path.join(ROOT, "tools", "interiores_layout.json")
    with open(src, encoding="utf-8") as f:
        data = json.load(f)
    gd = os.path.join(ROOT, "scripts", "story", "interiores_layout.gd")
    with open(gd, "w", encoding="utf-8", newline="\n") as f:
        f.write("extends RefCounted\n## GENERADO por tools/build_map_fcvt.py desde tools/interiores_layout.json (no editar a mano:\n"
                "## cambiar tools/interiores_fcvt.py y volver a correr los dos scripts). Unidades = tiles de 32 px.\n\n")
        f.write("const DATA := " + json.dumps(data, ensure_ascii=False) + "\n")
    # pisos
    atlas = Image.new("RGB", (BLOCK * 4, BLOCK * 2))
    used = []
    for i, m in enumerate(FLOORS):
        img = None
        p = os.path.join(ZSRC, m + ".png") if m != "vereda" else os.path.join(SRC, "suelo_vereda.png")
        if os.path.exists(p):
            im = Image.open(p).convert("RGB")
            s = min(im.size)
            im = im.crop(((im.width - s) // 2, (im.height - s) // 2, (im.width + s) // 2, (im.height + s) // 2))
            img = im.resize((BLOCK, BLOCK), Image.BOX)
            used.append(m)
        elif m == "vereda":
            img = procedural("vereda").resize((BLOCK, BLOCK), Image.NEAREST)
        else:
            img = _proc_floor(m).resize((BLOCK, BLOCK), Image.NEAREST)
        atlas.paste(img, ((i % 4) * BLOCK, (i // 4) * BLOCK))
    atlas.save(os.path.join(OUT, "pisos.png"))
    # paredes: tira de 96 px de alto (3 tiles), repetible en horizontal (grokbot la entrega sin costuras)
    nw = 0
    for w in WALLS:
        p = os.path.join(ZSRC, w + ".png")
        if os.path.exists(p):
            im = Image.open(p).convert("RGB")
            im.resize((round(96 * im.width / im.height), 96), Image.BOX).convert("RGBA").save(os.path.join(OUT, w + ".png"))
            nw += 1
    # muebles: ancho de una copia = ancho de la primera aparición en el layout (o UNIT_W)
    unit = {}
    for room in data["rooms"].values():
        for o in room["objects"]:
            unit.setdefault(o[0], o[3] * 32)
    unit.update(UNIT_W)
    # alto máximo: las de pared caben en la pared; las del piso sobresalen hasta 2 tiles de su huella (vista 3/4)
    wall_rows = data["wall_rows"]
    max_h = {}
    for room in data["rooms"].values():
        for o in room["objects"]:
            if o[0] in max_h or o[0] in UNIT_W:
                continue
            max_h[o[0]] = o[4] * 32 - 4 if o[2] + o[4] <= wall_rows else o[4] * 32 + 64
    sheets = {}
    for k, v in data["pieces"].items():
        sheets.setdefault(v[0], {})[v[1]] = k
    npz = 0
    for sheet, items in sheets.items():
        p = os.path.join(ZSRC, sheet + ".png")
        if not os.path.exists(p):
            continue
        found = _blobs(Image.open(p).convert("RGB"))
        if len(found) < 8:
            print("  ! %s: solo %d piezas detectadas" % (sheet, len(found)))
        for idx, k in items.items():
            if idx < len(found):
                _fit_box(found[idx], unit[k], max_h.get(k)).save(os.path.join(OUT, "zona_%s.png" % k))
            npz += 1
    print("interiores: layout, pisos.png (grokbot: %s), paredes %d, muebles %d" % (", ".join(used) or "ninguno", nw, npz))


if __name__ == "__main__":
    write_layout()
    write_atlas()
    write_buildings()
    write_props()
    write_interiors()
