"""Recorta las hojas de grokbot del boss de la Historia MEMORY LEAK (GROKBOT_BOSS_LEAK.md).

Uso:  python tools/slice_leak_sheets.py
Lee   referencias_animacion/_entregas_runway/bosses/boss_leak_*.png, leak_portraits3.png
      referencias_animacion/_entregas_runway/arenas/arena_leak(_caos).png
Crea  assets/sprites/bosses/leak/boss_leak_<forma>_<pose>.png  (pies abajo al centro del lienzo)
      assets/sprites/bosses/leak/boss_leak_<objeto>.png         (centrados, apuntando a la derecha)
      assets/sprites/portraits/memory leak_<ánimo>.png
      assets/sprites/arenas/arena_leak(_caos).png
Usa las funciones de tools/slice_sudo_sheets.py (solo numpy + PIL).
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import slice_sudo_sheets as S  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "referencias_animacion" / "_entregas_runway" / "bosses"
ARENA_SRC = ROOT / "referencias_animacion" / "_entregas_runway" / "arenas"
OUT = ROOT / "assets" / "sprites" / "bosses" / "leak"
PORTRAIT_OUT = ROOT / "assets" / "sprites" / "portraits"
ARENA_OUT = ROOT / "assets" / "sprites" / "arenas"

## Alto en el juego del boss de pie (charco a coronilla). El cuerpo por código medía ~175.
STAND_H = 178
## La forma definitiva ya se agranda x1.25 en el juego (body.scale_k).
LEGEND_H = 170

## Poses 4-7 de cada forma = atk_0..3 (qué ataque usa cuál: ATK_POSE en boss_leak.gd); pose 8 = hurt_0.
FORM = ["idle_0", "walk_0", "walk_1", "atk_0", "atk_1", "atk_2", "atk_3", "hurt_0"]
POSE_SHEETS = {
    "base": ["idle_0", "walk_0", "walk_1", "melt_0", "melt_1", "rise_0", "atk_0", "hurt_0"],
    "heroe": FORM, "agente": FORM, "campeon": FORM, "aguijon": FORM, "vengador": FORM, "bio": FORM,
    "legend": ["idle_0", "roar_0", "punch_0", "punch_1", "punch_2", "punch_3", "fly_0", "hurt_0"],
}

## Hojas de objetos 4x2: nombres y lado mayor final (px).
ITEM_SHEETS = {
    "boss_leak_proj8": [("p_beam_sword", 58), ("p_knife", 30), ("p_kunai", 34), ("p_needle", 56),
                        ("p_boomerang", 34), ("p_shield", 38), ("p_hammer", 44), ("p_rocket", 46)],
    "boss_leak_proj8b": [("p_web", 56), ("p_spirit", 40), ("p_star", 30), ("p_bind", 32),
                         ("p_ram", 64), ("p_bullet", 22), ("zombie_0", 66), ("zombie_1", 66)],
    "boss_leak_props8": [("extinguisher", 64), ("extinguisher_empty", 64), ("drop", 22), ("stain", 92),
                         ("fist", 84), ("canister", 24), ("ice", 178), ("ram_full", 96)],
}

PORTRAITS = ["neutral", "angry", "hurt"]

## Ronda 2 (GROKBOT_BOSS_LEAK_FX.md): cuadros extra para animar fluido. Reemplazan idle_0 / walk_0-1.
MOVE_SHEETS = {f: ["idle_0", "idle_1", "idle_2", "idle_3", "walk_0", "walk_1", "walk_2", "walk_3"]
               for f in ("base", "heroe", "agente", "campeon", "aguijon", "vengador", "bio")}
MOVE_SHEETS["legend"] = ["idle_0", "idle_1", "idle_2", "idle_3", "fly_0", "fly_1", "fly_2", "fly_3"]

## Efectos animados: hoja -> (nombre corto, fondo magenta, grupos de cuadros [(cuadros, ancla)]).
## Cada grupo se escala para que su cuadro más grande mida FX_SIZE px (en el juego: U.fx(..., size) con FX_BASE = FX_SIZE).
## Ancla "center" = centro del lienzo; "ground" = abajo al centro.
FX_SIZE = 256
ALL = [(range(8), "center")]
FX_SHEETS = {
    "boss_leak_fx_warn8": ("warn", True, ALL),
    "boss_leak_fx_boom8": ("boom", False, ALL),
    "boss_leak_fx_slam8": ("slam", False, ALL),
    "boss_leak_fx_bolt8": ("bolt", True, [(range(8), "ground")]),
    "boss_leak_fx_spikes8": ("spikes", False, [(range(8), "ground")]),
    "boss_leak_fx_slash8": ("slash", True, ALL),
    "boss_leak_fx_beam8": ("beam", True, [(range(4), "center"), (range(4, 8), "center")]),
    "boss_leak_fx_forge8": ("forge", False, [(range(8), "ground")]),
    "boss_leak_fx_frost8": ("frost", True, ALL),
    "boss_leak_fx_web8": ("web", True, ALL),
    "boss_leak_fx_void8": ("void", True, [(range(4), "center"), (range(4, 8), "center")]),
    "boss_leak_fx_splash8": ("splash", False, ALL),
    "boss_leak_fx_clash8": ("clash", True, [(range(4), "center"), (range(4, 8), "ground")]),
    # final rehecho (GROKBOT_BOSS_LEAK_FINAL.md)
    "boss_leak_fx_impact8": ("impact", True, ALL),
    "boss_leak_fx_glass8": ("glass", False, ALL),
    "boss_leak_fx_starfall8": ("starfall", True, [(range(4), "ground"), (range(4, 8), "center")]),
}
## Efectos de pantalla completa (rejilla 2x2): cada celda entera, con el fondo transparente, a FULL_W px de ancho.
FULL_SHEETS = {"boss_leak_fx_speed4": ("speed", True), "boss_leak_fx_crack4": ("crack", False)}
FULL_W = 960


def slice_moves() -> None:
    for form, names in MOVE_SHEETS.items():
        path = SRC / f"boss_leak_{form}_move8.png"
        if not path.exists():
            continue
        rgb = np.asarray(Image.open(path).convert("RGB"))
        fg = ~S.bg_mask(rgb)
        masks = S.cells(fg, 4, 2, 600)
        ref = S.main_box(masks[0])
        k = (LEGEND_H if form == "legend" else STAND_H) / float(ref[3] - ref[1])
        for i, pose in enumerate(names):
            m = masks[i]
            if not m.any():
                print("  vacía", form, "move", i)
                continue
            box = S.main_box(m)
            fx = S.feet_x(m, box)
            img = S.clean_halo(S.shrink(rgb, m, box, k))
            h, w = img.shape[:2]
            ax = (fx - box[0]) * k
            half = int(np.ceil(max(ax, w - ax))) + 1
            canvas = np.zeros((h, half * 2, 4), dtype=np.uint8)
            ox = int(round(half - ax))
            canvas[:, ox:ox + w] = img
            Image.fromarray(canvas, "RGBA").save(OUT / f"boss_leak_{form}_{pose}.png")
        print(f"{form} move8: factor {k:.3f}")


def slice_fx() -> None:
    for sheet, (short, magenta, groups) in FX_SHEETS.items():
        path = SRC / f"{sheet}.png"
        if not path.exists():
            continue
        rgb = np.asarray(Image.open(path).convert("RGB"))
        fg = ~S.bg_mask(rgb)
        masks = S.cells(fg, 4, 2, 12)
        boxes = [S.main_box(m) if m.any() else None for m in masks]
        for frames, anchor in groups:
            frames = list(frames)
            sizes = [max(boxes[i][2] - boxes[i][0], boxes[i][3] - boxes[i][1]) for i in frames if boxes[i]]
            if not sizes:
                continue
            k = FX_SIZE / max(sizes)
            for i in frames:
                box = boxes[i]
                if box is None:
                    print("  vacío", sheet, i)
                    continue
                img = S.shrink(rgb, masks[i], box, k, magenta)
                h, w = img.shape[:2]
                if anchor == "ground":
                    ax = (S.feet_x(masks[i], box) - box[0]) * k
                    hx = int(np.ceil(max(ax, w - ax))) + 1
                    canvas = np.zeros((h, hx * 2, 4), dtype=np.uint8)
                    ox = int(round(hx - ax))
                    canvas[:, ox:ox + w] = img
                else:
                    canvas = img
                Image.fromarray(canvas, "RGBA").save(OUT / f"boss_leak_fx{short}_{i}.png")
        print(f"{sheet}: listo")


def slice_poses() -> None:
    for form, names in POSE_SHEETS.items():
        path = SRC / f"boss_leak_{form}8.png"
        if not path.exists():
            print("falta", path)
            continue
        rgb = np.asarray(Image.open(path).convert("RGB"))
        fg = ~S.bg_mask(rgb)
        masks = S.cells(fg, 4, 2, 600)
        ref = S.main_box(masks[0])
        k = (LEGEND_H if form == "legend" else STAND_H) / float(ref[3] - ref[1])
        for i, pose in enumerate(names):
            m = masks[i]
            if not m.any():
                print("  vacía", form, i)
                continue
            box = S.main_box(m)
            fx = S.feet_x(m, box)
            img = S.clean_halo(S.shrink(rgb, m, box, k))
            h, w = img.shape[:2]
            ax = (fx - box[0]) * k
            half = int(np.ceil(max(ax, w - ax))) + 1
            canvas = np.zeros((h, half * 2, 4), dtype=np.uint8)
            ox = int(round(half - ax))
            canvas[:, ox:ox + w] = img
            Image.fromarray(canvas, "RGBA").save(OUT / f"boss_leak_{form}_{pose}.png")
        print(f"{form}: factor {k:.3f}")


def slice_items() -> None:
    for sheet, items in ITEM_SHEETS.items():
        path = SRC / f"{sheet}.png"
        if not path.exists():
            print("falta", path)
            continue
        rgb = np.asarray(Image.open(path).convert("RGB"))
        fg = ~S.bg_mask(rgb)
        masks = S.cells(fg, 4, 2, 60)
        for i, (name, size) in enumerate(items):
            m = masks[i]
            if not m.any():
                print("  vacía", sheet, i)
                continue
            box = S.main_box(m)
            side = max(box[2] - box[0], box[3] - box[1])
            img = S.clean_halo(S.shrink(rgb, m, box, size / side))
            Image.fromarray(img, "RGBA").save(OUT / f"boss_leak_{name}.png")
        print(f"{sheet}: {sum(1 for m in masks if m.any())} objetos")


def slice_portraits() -> None:
    path = SRC / "leak_portraits3.png"
    if not path.exists():
        print("falta", path)
        return
    rgb = np.asarray(Image.open(path).convert("RGB"))
    fg = ~S.bg_mask(rgb)
    masks = S.cells(fg, 3, 1, 600)
    size = S.PORTRAIT_SIZE
    for i, mood in enumerate(PORTRAITS):
        m = masks[i]
        if not m.any():
            continue
        box = S.main_box(m)
        k = size / float(max(box[2] - box[0], box[3] - box[1]))
        img = S.clean_halo(S.shrink(rgb, m, box, k))
        h, w = img.shape[:2]
        canvas = np.zeros((size, size, 4), dtype=np.uint8)
        ox = (size - w) // 2
        canvas[size - h:, ox:ox + w] = img[:size, :size]
        Image.fromarray(canvas, "RGBA").save(PORTRAIT_OUT / f"memory leak_{mood}.png")
    print("retratos listos")


# Ronda 3: animación de cada ataque (4 cuadros por ataque: preparar, soltar, seguir, guardia).
# Hoja boss_leak_<forma>_atk_<a>[_<b>].png: fila 1 = a, fila 2 = b. Escala: la guardia (cuadro 4) mide
# lo mismo que el idle_0 ya recortado de esa forma (misma escala para toda la hoja).
ATK_FORMS = ["heroe", "agente", "campeon", "aguijon", "vengador", "bio"]
SUDO_OUT = ROOT / "assets" / "sprites" / "bosses" / "sudo"


def _atk_names(form: str, stem: str) -> list[str]:
    rest = stem[len(f"boss_leak_{form}_atk_"):]
    known = ["tajo_giratorio", "rayo_espada", "rayo_pecho", "bumeran", "bombas", "fase"]
    names = []
    while rest:
        for k in known:
            if rest.startswith(k):
                names.append(k)
                rest = rest[len(k):].lstrip("_")
                break
        else:
            part, _, rest = rest.partition("_")
            names.append(part)
    return names


def slice_atk() -> None:
    for form in ATK_FORMS:
        idle = OUT / f"boss_leak_{form}_idle_0.png"
        target = Image.open(idle).getbbox() if idle.exists() else None
        target_h = (target[3] - target[1]) if target else STAND_H
        for path in sorted(SRC.glob(f"boss_leak_{form}_atk_*.png")):
            names = _atk_names(form, path.stem)
            rows = len(names)
            rgb = np.asarray(Image.open(path).convert("RGB"))
            fg = ~S.bg_mask(rgb)
            masks = S.cells(fg, 4, rows, 400)
            guards = [masks[r * 4 + 3] for r in range(rows) if masks[r * 4 + 3].any()]
            hs = sorted(S.main_box(m)[3] - S.main_box(m)[1] for m in guards)
            k = target_h / float(hs[len(hs) // 2])
            for r, name in enumerate(names):
                for i in range(4):
                    m = masks[r * 4 + i]
                    if not m.any():
                        print("  vacía", path.name, r, i)
                        continue
                    box = S.main_box(m)
                    fx = S.feet_x(m, box)
                    img = S.clean_halo(S.shrink(rgb, m, box, k))
                    h, w = img.shape[:2]
                    ax = (fx - box[0]) * k
                    half = int(np.ceil(max(ax, w - ax))) + 1
                    canvas = np.zeros((h, half * 2, 4), dtype=np.uint8)
                    ox = int(round(half - ax))
                    canvas[:, ox:ox + w] = img
                    Image.fromarray(canvas, "RGBA").save(OUT / f"boss_leak_{form}_{name}_{i}.png")
            print(f"{path.name}: {names} factor {k:.3f}")
    # cúpula del escudo de Sudo (fondo magenta, 8 cuadros, misma escala)
    path = SRC / "boss_sudo_fx_shield8.png"
    if path.exists():
        rgb = np.asarray(Image.open(path).convert("RGB"))
        fg = ~S.bg_mask(rgb)
        masks = S.cells(fg, 4, 2, 12)
        boxes = [S.main_box(m) if m.any() else None for m in masks]
        k = FX_SIZE / max(max(b[2] - b[0], b[3] - b[1]) for b in boxes if b)
        for i, b in enumerate(boxes):
            if b is None:
                continue
            img = S.shrink(rgb, masks[i], b, k, True)
            # todos los cuadros con el mismo ancho y base abajo (el anillo del piso no salta)
            h, w = img.shape[:2]
            W = int(np.ceil((b[2] - b[0]) * k)) if False else None
            Image.fromarray(img, "RGBA").save(SUDO_OUT / f"boss_sudo_fxshield_{i}.png")
        print("boss_sudo_fx_shield8: listo")


def slice_full() -> None:
    for sheet, (short, magenta) in FULL_SHEETS.items():
        path = SRC / f"{sheet}.png"
        if not path.exists():
            continue
        rgb = np.asarray(Image.open(path).convert("RGB"))
        h, w = rgb.shape[:2]
        fg_all = ~S.bg_mask(rgb)
        for i in range(4):
            cx, cy = i % 2, i // 2
            x0, y0, x1, y1 = cx * w // 2 + 6, cy * h // 2 + 6, (cx + 1) * w // 2 - 6, (cy + 1) * h // 2 - 6
            m = np.zeros_like(fg_all)
            m[y0:y1, x0:x1] = fg_all[y0:y1, x0:x1]
            k = FULL_W / float(x1 - x0)
            img = S.shrink(rgb, m, (x0, y0, x1, y1), k, magenta)
            Image.fromarray(img, "RGBA").save(OUT / f"boss_leak_fx{short}_{i}.png")
        print(f"{sheet}: listo")


## Forma definitiva lanzándose al choque (4x1): misma escala que su idle_0 (el cuadro 3, forcejeando de pie).
def slice_clash() -> None:
    path = SRC / "boss_leak_legend_clash4.png"
    if not path.exists():
        return
    rgb = np.asarray(Image.open(path).convert("RGB"))
    fg = ~S.bg_mask(rgb)
    masks = S.cells(fg, 4, 1, 400)
    idle = Image.open(OUT / "boss_leak_legend_idle_0.png").getbbox()
    ref = S.main_box(masks[2])
    k = (idle[3] - idle[1]) * 0.95 / float(ref[3] - ref[1])
    for i, m in enumerate(masks):
        if not m.any():
            continue
        box = S.main_box(m)
        fx = S.feet_x(m, box)
        img = S.clean_halo(S.shrink(rgb, m, box, k))
        h, w = img.shape[:2]
        ax = (fx - box[0]) * k
        half = int(np.ceil(max(ax, w - ax))) + 1
        canvas = np.zeros((h, half * 2, 4), dtype=np.uint8)
        ox = int(round(half - ax))
        canvas[:, ox:ox + w] = img
        Image.fromarray(canvas, "RGBA").save(OUT / f"boss_leak_legend_clash_{i}.png")
    print(f"legend clash4: factor {k:.3f}")


def copy_arenas() -> None:
    for n in ("arena_leak.png", "arena_leak_caos.png", "arena_leak_cosmos.png"):
        if (ARENA_SRC / n).exists():
            shutil.copy(ARENA_SRC / n, ARENA_OUT / n)
            print("arena", n)


if __name__ == "__main__":
    if sys.argv[1:] == ["atk"]:
        slice_atk()
        sys.exit(0)
    if sys.argv[1:] == ["final"]:
        slice_fx()
        slice_full()
        slice_clash()
        copy_arenas()
        sys.exit(0)
    OUT.mkdir(parents=True, exist_ok=True)
    PORTRAIT_OUT.mkdir(parents=True, exist_ok=True)
    slice_poses()
    slice_items()
    slice_portraits()
    copy_arenas()
    slice_moves()
    slice_fx()
    slice_atk()
    slice_full()
    slice_clash()
