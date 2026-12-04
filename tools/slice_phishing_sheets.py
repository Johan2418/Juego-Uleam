"""Slices the approved sheets of story boss 2, PHISHING (deep-sea anglerfish).

Usage:  python tools/slice_phishing_sheets.py [--src <dir>] [--verify-only]
Reads   <src>/bosses/boss_phishing_<sheet>.png, phishing_portraits3.png
        <src>/arenas/arena_phishing(_caos|_whale).png
        (<src> defaults to referencias_animacion/_entregas_runway; the sheets are not in git, so a
        worktree passes the main checkout's folder.)
Writes  assets/sprites/bosses/phishing/boss_phishing_<pose>.png   (feet bottom-center, facing LEFT)
        assets/sprites/bosses/phishing/boss_phishing_<item>.png   (centered, 1 px transparent margin)
        assets/sprites/portraits/phishing_<mood>.png
        assets/sprites/arenas/arena_phishing(_caos|_whale).png    (1672x941)
Reuses the helpers of tools/slice_sudo_sheets.py (numpy + PIL only, no scipy).
"""
from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import slice_sudo_sheets as S  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SRC = ROOT / "referencias_animacion" / "_entregas_runway"
OUT = ROOT / "assets" / "sprites" / "bosses" / "phishing"
PORTRAIT_OUT = ROOT / "assets" / "sprites" / "portraits"
ARENA_OUT = ROOT / "assets" / "sprites" / "arenas"

## In-game height of the boss's first pose of each sheet (lure tip to lowest hook).
STAND_H = 178
## Components smaller than this fraction of the cell's largest one are dropped (bubbles near the mouth).
BUBBLE_FRAC = 0.02
ARENA_SIZE = (1672, 941)

## 4x2 pose sheets, in reading order. Every sheet is scaled so its first pose is STAND_H tall.
POSE_SHEETS = {
    "base8": ["idle_0", "idle_1", "swim_0", "swim_1", "hide_0", "peek_0", "hurt_0", "dazed_0"],
    "atk8": ["wind_0", "bite_0", "snap_0", "lure_0", "cast_0", "spit_0", "spear_0", "ram_0"],
    "whale8": ["whale_idle_0", "whale_swim_0", "whale_inhale_0", "whale_gulp_0",
               "whale_tail_0", "whale_full_0", "whale_spit_0", "whale_hurt_0"],
    "morph8": ["morph_bump_0", "morph_burst_0", "morph_shake_0", "morph_inf1_0",
               "morph_inf2_0", "morph_roar_0", "morph_dark_0", "dead_0"],
}

## 4x2 item sheets: (name, longest side in px).
ITEM_SHEETS = {
    "lures8": [("heart_real", 28), ("heart_fake", 40), ("orb_real", 22), ("orb_fake", 40),
               ("help_fake", 48), ("hook_shadow", 34), ("line_bobber", 40), ("fake_rot", 46)],
    "proj8": [("p_harpoon", 56), ("p_bubble", 30), ("p_bubbles", 40), ("p_wave", 96),
              ("p_splash", 64), ("p_glass_s", 36), ("p_glass_l", 52), ("p_jaws", 96)],
    "props8": [("aquarium_on", 120), ("aquarium_off", 120), ("fishswarm", 80), ("tank", 110),
               ("tank_broken", 100), ("organ", 72), ("organ_cracked", 72), ("acid", 64)],
}

PORTRAITS = ["neutral", "angry", "hurt"]
ARENAS = ["arena_phishing.png", "arena_phishing_caos.png", "arena_phishing_whale.png"]


def _load(path: Path) -> tuple[np.ndarray, np.ndarray]:
    rgb = np.asarray(Image.open(path).convert("RGB"))
    return rgb, ~S.bg_mask(rgb)


def _labels(m: np.ndarray) -> tuple[np.ndarray, int]:
    """8-connected labels at FULL resolution (S.components works at 1/4 and merges bubbles that sit
    a few px from the lure into it)."""
    lab = np.zeros(m.shape, dtype=np.int32)
    h, w = m.shape
    n = 0
    for y0, x0 in zip(*np.nonzero(m)):
        if lab[y0, x0]:
            continue
        n += 1
        lab[y0, x0] = n
        stack = [(y0, x0)]
        while stack:
            y, x = stack.pop()
            for yy in (y - 1, y, y + 1):
                if 0 <= yy < h:
                    for xx in (x - 1, x, x + 1):
                        if 0 <= xx < w and m[yy, xx] and not lab[yy, xx]:
                            lab[yy, xx] = n
                            stack.append((yy, xx))
    return lab, n


def _drop_bubbles(m: np.ndarray) -> np.ndarray:
    if not m.any():
        return m
    x0, y0, x1, y1 = S.main_box(m)
    lab, n = _labels(m[y0:y1, x0:x1])
    areas = np.bincount(lab.ravel(), minlength=n + 1)
    areas[0] = 0
    keep = areas >= areas.max() * BUBBLE_FRAC
    keep[0] = False
    out = np.zeros_like(m)
    out[y0:y1, x0:x1] = keep[lab]
    return out


def _feet_canvas(rgb: np.ndarray, m: np.ndarray, k: float) -> np.ndarray:
    box = S.main_box(m)
    fx = S.feet_x(m, box)
    img = S.clean_halo(S.shrink(rgb, m, box, k))
    h, w = img.shape[:2]
    ax = (fx - box[0]) * k
    half = int(np.ceil(max(ax, w - ax))) + 1
    canvas = np.zeros((h, half * 2, 4), dtype=np.uint8)
    ox = int(round(half - ax))
    canvas[:, ox:ox + w] = img
    return canvas


def _pad(img: np.ndarray) -> np.ndarray:
    return np.pad(img, ((1, 1), (1, 1), (0, 0)))


def slice_poses(src: Path) -> None:
    for sheet, names in POSE_SHEETS.items():
        path = src / "bosses" / f"boss_phishing_{sheet}.png"
        if not path.exists():
            print("missing", path)
            continue
        rgb, fg = _load(path)
        masks = [_drop_bubbles(m) for m in S.cells(fg, 4, 2, 600)]
        ref = S.main_box(masks[0])
        k = STAND_H / float(ref[3] - ref[1])
        for i, pose in enumerate(names):
            if not masks[i].any():
                print("  empty", sheet, i)
                continue
            Image.fromarray(_feet_canvas(rgb, masks[i], k), "RGBA").save(OUT / f"boss_phishing_{pose}.png")
        print(f"{sheet}: factor {k:.3f}")


def slice_items(src: Path) -> None:
    for sheet, items in ITEM_SHEETS.items():
        path = src / "bosses" / f"boss_phishing_{sheet}.png"
        if not path.exists():
            print("missing", path)
            continue
        rgb, fg = _load(path)
        masks = S.cells(fg, 4, 2, 20)
        for i, (name, size) in enumerate(items):
            m = masks[i]
            if not m.any():
                print("  empty", sheet, i)
                continue
            box = S.main_box(m)
            side = max(box[2] - box[0], box[3] - box[1])
            # no clean_halo: these items are pale/cyan/green by design (bubbles, glass, fish, acid,
            # fishing lines) and its "pale or greenish rim = halo" test eats up to half of them.
            img = S.shrink(rgb, m, box, size / side)
            Image.fromarray(_pad(img), "RGBA").save(OUT / f"boss_phishing_{name}.png")
        print(f"{sheet}: {sum(1 for m in masks if m.any())} items")


def _cut_below_bust(m: np.ndarray) -> np.ndarray:
    """The bust ends in a straight horizontal cut; the hooks dangle below it. Keep rows down to the cut."""
    rows = m.sum(axis=1)
    cut = int(np.nonzero(rows >= rows.max() * 0.5)[0].max())
    out = m.copy()
    out[cut + 1:] = False
    return out


def slice_portraits(src: Path) -> None:
    path = src / "bosses" / "phishing_portraits3.png"
    if not path.exists():
        print("missing", path)
        return
    rgb, fg = _load(path)
    masks = S.cells(fg, 3, 1, 600)
    size = S.PORTRAIT_SIZE
    inner = size - 2
    for i, mood in enumerate(PORTRAITS):
        if not masks[i].any():
            print("  empty portrait", i)
            continue
        m = _cut_below_bust(masks[i])
        box = S.main_box(m)
        k = inner / float(max(box[2] - box[0], box[3] - box[1]))
        img = S.clean_halo(S.shrink(rgb, m, box, k))[:inner, :inner]
        h, w = img.shape[:2]
        canvas = np.zeros((size, size, 4), dtype=np.uint8)
        ox = (size - w) // 2
        canvas[size - 1 - h:size - 1, ox:ox + w] = img
        Image.fromarray(canvas, "RGBA").save(PORTRAIT_OUT / f"phishing_{mood}.png")
    print("portraits done")


def copy_arenas(src: Path) -> None:
    for n in ARENAS:
        path = src / "arenas" / n
        if not path.exists():
            print("missing", path)
            continue
        im = Image.open(path)
        if im.size == ARENA_SIZE:
            shutil.copy(path, ARENA_OUT / n)
        else:
            im.resize(ARENA_SIZE, Image.NEAREST).save(ARENA_OUT / n)
        print("arena", n, im.size, "->", ARENA_SIZE)


def expected_files() -> tuple[list[Path], list[Path]]:
    cuts = [OUT / f"boss_phishing_{p}.png" for names in POSE_SHEETS.values() for p in names]
    cuts += [OUT / f"boss_phishing_{n}.png" for items in ITEM_SHEETS.values() for n, _ in items]
    cuts += [PORTRAIT_OUT / f"phishing_{m}.png" for m in PORTRAITS]
    return cuts, [ARENA_OUT / n for n in ARENAS]


def verify() -> int:
    cuts, arenas = expected_files()
    bad: list[str] = []
    for p in cuts:
        if not p.exists():
            bad.append(f"missing {p.relative_to(ROOT)}")
            continue
        a = np.asarray(Image.open(p).convert("RGBA"))[..., 3]
        if a[0, 0] or a[0, -1] or a[-1, 0] or a[-1, -1]:
            bad.append(f"opaque corner {p.relative_to(ROOT)}")
    for p in arenas:
        if not p.exists():
            bad.append(f"missing {p.relative_to(ROOT)}")
        elif Image.open(p).size != ARENA_SIZE:
            bad.append(f"wrong size {Image.open(p).size} {p.relative_to(ROOT)}")
    total = len(cuts) + len(arenas)
    for b in bad:
        print("  " + b)
    ok = total - len({b.split(" ", 1)[1].split(" ")[-1] for b in bad})
    print(f"verify: {ok}/{total} {'ok' if not bad else 'FAIL'}")
    return 1 if bad else 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", type=Path, default=DEFAULT_SRC)
    ap.add_argument("--verify-only", action="store_true")
    args = ap.parse_args()
    if not args.verify_only:
        for d in (OUT, PORTRAIT_OUT, ARENA_OUT):
            d.mkdir(parents=True, exist_ok=True)
        slice_poses(args.src)
        slice_items(args.src)
        slice_portraits(args.src)
        copy_arenas(args.src)
    sys.exit(verify())
