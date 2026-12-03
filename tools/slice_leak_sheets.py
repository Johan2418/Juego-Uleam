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
}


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


def copy_arenas() -> None:
    for n in ("arena_leak.png", "arena_leak_caos.png"):
        if (ARENA_SRC / n).exists():
            shutil.copy(ARENA_SRC / n, ARENA_OUT / n)
            print("arena", n)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    PORTRAIT_OUT.mkdir(parents=True, exist_ok=True)
    slice_poses()
    slice_items()
    slice_portraits()
    copy_arenas()
    slice_moves()
    slice_fx()
