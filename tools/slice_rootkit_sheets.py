"""Slices the approved sheets of story boss 3, ROOTKIT (greenhouse plant with a buried core).

Usage:  python tools/slice_rootkit_sheets.py [--src <dir>] [--verify-only] [--contact <png>]
Reads   <src>/bosses/boss_rootkit_<sheet>.png, rootkit_portraits3.png
        <src>/arenas/arena_rootkit(_caos|_corte).png
        (<src> defaults to the main checkout's referencias_animacion/_entregas_runway; the sheets
        are not in git.)
Writes  assets/sprites/bosses/rootkit/boss_rootkit_<pose>.png   (feet bottom-center, facing LEFT)
        assets/sprites/bosses/rootkit/boss_rootkit_<item>.png   (centered, 1 px transparent margin)
        assets/sprites/portraits/rootkit_<mood>.png
        assets/sprites/arenas/arena_rootkit(_caos|_corte).png    (1672x941)
Based on tools/slice_phishing_sheets.py (numpy + PIL only, no scipy). Differences:
- The boss is a GREEN plant on a mint backdrop, so the shared despill/clean_halo (which treat any
  greenish rim as halo) would grey the leaves. This file uses a mint-only test instead: mint has
  blue above red (b > r), while leaves, stems and the hose have blue at or below red.
- All pose sheets share ONE scale factor (the art has the same pixel size on every sheet), so the
  ROOT form and the uprooted plant keep their drawn size relative to the sprout.
- Some sheets were generated in a different cell order than the plan's names, and a few names have
  no drawn cell; see the comments on the tables and DERIVED.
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
DEFAULT_SRC = Path("C:/Users/leopo/Documents/Juegos/Godot/prototipo/referencias_animacion/_entregas_runway")
OUT = ROOT / "assets" / "sprites" / "bosses" / "rootkit"
PORTRAIT_OUT = ROOT / "assets" / "sprites" / "portraits"
ARENA_OUT = ROOT / "assets" / "sprites" / "arenas"

## In-game height of base8 cell 1 (the idle sprout). Every pose sheet uses the same factor.
STAND_H = 160
SCALE_REF = ("base8", 0)
## Background tolerance (RGB distance to the corner median). The mint has a light texture.
BG_TOL = 66.0
## Components smaller than this fraction of the cell's largest one are dropped (mint specks, debris).
SPECK_FRAC = 0.02
ARENA_SIZE = (1672, 941)

## 4x2 pose sheets: pose name -> cell index (reading order, 0-based).
POSE_SHEETS = {
    # Drawn: 1 idle, 2 sway, 3 peek, 4 half emerged, 5 fully emerged (same as idle), 6 sinking,
    # 7 hurt, 8 stunned/drooping. No wilt cell: wilt_0 reuses the drooping cell 8; cell 5 is unused.
    "base8": {"sprout_idle_0": 0, "sprout_idle_1": 1, "sprout_rise_0": 3, "sprout_sink_0": 5,
              "sprout_peek_0": 2, "sprout_hurt_0": 6, "sprout_dazed_0": 7, "sprout_wilt_0": 7},
    # Drawn: 1 idle, 2 pulsing bright, 3 stunned/slack, 4 hurt/cracked, 5 burrowing, 6-7 fleeing,
    # 8 lunging at the main root. No separate "exposed" cell: core_exposed_0 is the bright pulse;
    # cell 8 is kept as the extra core_grasp_0 (end of the finale chase).
    "core8": {"core_idle_0": 0, "core_idle_1": 1, "core_exposed_0": 1, "core_dazed_0": 2,
              "core_hurt_0": 3, "core_burrow_0": 4, "core_flee_0": 5, "core_flee_1": 6,
              "core_grasp_0": 7},
    # Drawn: 1 whip wind-up, 2 whip extended, 3 seed wind-up (closed flower), 4 seeds firing (open),
    # 5 emergence thrust, 6 horizontal root sweep, 7 giant root upward, 8 feeding cocoon.
    "atk8": {"wind_0": 0, "whip_0": 1, "lash_0": 2, "seed_0": 3, "spore_0": 4, "root_0": 5,
             "slam_0": 6, "drain_0": 7},
    # As generated: growth x2, bloom x2, big bloom, wither x2, uprooted (order matches).
    "morph8": {"grow_0": 0, "grow_1": 1, "bloom_0": 2, "bloom_1": 3, "bloom_big_0": 4,
               "wither_0": 5, "wither_1": 6, "uprooted_0": 7},
    # Extra sheet, phase-3 ROOT form (order matches).
    "root8": {"root_idle_0": 0, "root_idle_1": 1, "root_burst_0": 2, "root_roar_0": 3,
              "root_slam_0": 4, "root_drain_0": 5, "root_hurt_0": 6, "root_dazed_0": 7},
}

## 4x2 item sheets: name -> (cell index, longest side in px).
ITEM_SHEETS = {
    # Drawn: 1-4 healthy/infected beds, 5 turret aiming, 6 turret firing, 7 spore lettuce, 8 cleansed.
    "beds8": {"bed_lettuce": (0, 150), "bed_tomato": (1, 150), "bed_lettuce_inf": (2, 150),
              "bed_tomato_inf": (3, 150), "turret_tomato": (4, 150), "turret_tomato_fire": (5, 150),
              "spore_lettuce": (6, 150), "bed_clean_fx": (7, 150)},
    # Drawn: 1 seed, 2 seed fan, 3 spore cluster, 4 spore cloud, 5 small shards, 6 big shard,
    # 7 sap sac, 8 water jet.
    "proj8": {"p_seed": (0, 24), "p_seeds": (1, 44), "p_spore": (2, 30), "p_spore_cloud": (3, 96),
              "p_glass_s": (4, 34), "p_glass": (5, 40), "p_sap": (6, 48), "p_water": (7, 90)},
    # Order matches.
    "props8": {"tank_full": (0, 100), "tank_empty": (1, 100), "hose": (2, 70), "crack": (3, 64),
               "root_glow": (4, 120), "main_root": (5, 140), "root_grip": (6, 140),
               "roots_close": (7, 110)},
}
## Plan names with no drawn cell, cut from part of another cell:
## name -> (sheet, cell, crop box as fractions of the cell's bbox (x0, y0, x1, y1), longest side).
DERIVED = {
    "p_tomato": ("beds8", 1, (0.10, 0.18, 0.27, 0.62), 22),       # one tomato of the healthy bed
    "p_splash": ("proj8", 7, (0.0, 0.0, 1.0, 1.0), 48),           # the jet's loose drops (see _drops)
    "p_root_tip": ("props8", 7, (0.0, 0.0, 0.47, 1.0), 64),       # left hooked root of roots_close
}
## bed_dead has no cell either: the infected lettuce bed, recoloured dry (like morph8's wither).
DEAD_BED = ("beds8", 2, 150)

PORTRAITS = ["neutral", "angry", "hurt"]
ARENAS = ["arena_rootkit.png", "arena_rootkit_caos.png", "arena_rootkit_corte.png"]


def bg_mask(rgb: np.ndarray) -> np.ndarray:
    corners = np.concatenate([rgb[:10, :10].reshape(-1, 3), rgb[:10, -10:].reshape(-1, 3),
                              rgb[-10:, :10].reshape(-1, 3), rgb[-10:, -10:].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    rgbf = rgb.astype(np.float32)
    dist = np.sqrt(((rgbf - bg) ** 2).sum(axis=2))
    r, g, b = rgbf[..., 0], rgbf[..., 1], rgbf[..., 2]
    # light mint texture a bit past the tolerance: still mint-hued (green on top, blue over red)
    mintish = (dist < BG_TOL * 1.5) & (g > np.maximum(r, b) + 40) & (b > r + 3)
    return (dist < BG_TOL) | mintish


def _mint_tint(rgb: np.ndarray) -> np.ndarray:
    """Pixels blended with the mint backdrop: green on top AND blue above red. Leaves, stems and the
    hose have blue at or below red; cyan glow and water have blue near green."""
    c = rgb.astype(np.int32)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    return (g > np.maximum(r, b) + 12) & (b > r + 3)


def _near_bg(m: np.ndarray, band: int) -> np.ndarray:
    t = np.pad(~m, band, constant_values=True)
    near = np.zeros(m.shape, dtype=bool)
    h, w = m.shape
    for dy in range(-band, band + 1):
        for dx in range(-band, band + 1):
            near |= t[band + dy:band + dy + h, band + dx:band + dx + w]
    return near & m


def _despill(rgb: np.ndarray, m: np.ndarray, band: int = 4) -> np.ndarray:
    """Only mint-tinted pixels next to the backdrop lose their green excess."""
    out = rgb.astype(np.int32).copy()
    spill = _near_bg(m, band) & _mint_tint(out)
    out[..., 1] = np.where(spill, np.maximum(out[..., 0], out[..., 2]), out[..., 1])
    return out.clip(0, 255).astype(np.uint8)


def _shrink(rgb: np.ndarray, m: np.ndarray, box: tuple[int, int, int, int], k: float) -> np.ndarray:
    """S.shrink with the mint-only despill (crop, drop backdrop, BOX downscale, hard alpha)."""
    x0, y0, x1, y1 = box
    sub = _despill(rgb[y0:y1, x0:x1], m[y0:y1, x0:x1])
    mm = m[y0:y1, x0:x1]
    rgba = np.dstack([sub, np.where(mm, 255, 0).astype(np.uint8)]).astype(np.float32)
    rgba[..., :3] *= rgba[..., 3:4] / 255.0
    w, h = x1 - x0, y1 - y0
    small = Image.fromarray(rgba.astype(np.uint8), "RGBA").resize(
        (max(1, round(w * k)), max(1, round(h * k))), Image.BOX)
    s = np.asarray(small).astype(np.float32)
    a = s[..., 3:4]
    s[..., :3] = np.where(a > 0, s[..., :3] * 255.0 / np.maximum(a, 1), 0)
    s[..., 3] = np.where(s[..., 3] >= 110, 255, 0)
    s[s[..., 3] == 0, :3] = 0
    return _clean_rim(s.clip(0, 255).astype(np.uint8))


def _clean_rim(img: np.ndarray, passes: int = 2) -> np.ndarray:
    """Drops mint-tinted pixels from the outer ring (opaque pixels touching transparency)."""
    out = img.copy()
    for _ in range(passes):
        op = out[..., 3] > 0
        kill = _near_bg(op, 1) & _mint_tint(out[..., :3])
        if not kill.any():
            break
        out[kill] = 0
    return out


def _load(path: Path) -> tuple[np.ndarray, np.ndarray]:
    rgb = np.asarray(Image.open(path).convert("RGB"))
    return rgb, ~bg_mask(rgb)


def _labels(m: np.ndarray) -> tuple[np.ndarray, int]:
    """8-connected labels at full resolution."""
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


def _drop_specks(m: np.ndarray, frac: float = SPECK_FRAC) -> np.ndarray:
    if not m.any():
        return m
    x0, y0, x1, y1 = S.main_box(m)
    lab, n = _labels(m[y0:y1, x0:x1])
    areas = np.bincount(lab.ravel(), minlength=n + 1)
    areas[0] = 0
    keep = areas >= areas.max() * frac
    keep[0] = False
    out = np.zeros_like(m)
    out[y0:y1, x0:x1] = keep[lab]
    return out


def _feet_canvas(rgb: np.ndarray, m: np.ndarray, k: float) -> np.ndarray:
    box = S.main_box(m)
    fx = S.feet_x(m, box)
    img = _shrink(rgb, m, box, k)
    h, w = img.shape[:2]
    ax = (fx - box[0]) * k
    half = int(np.ceil(max(ax, w - ax))) + 1
    canvas = np.zeros((h + 1, half * 2, 4), dtype=np.uint8)
    ox = int(round(half - ax))
    canvas[:h, ox:ox + w] = img
    return canvas


def _pad(img: np.ndarray) -> np.ndarray:
    return np.pad(img, ((1, 1), (1, 1), (0, 0)))


def _sheet(src: Path, sheet: str, min_area: int, frac: float) -> tuple[np.ndarray, list[np.ndarray]] | None:
    path = src / "bosses" / f"boss_rootkit_{sheet}.png"
    if not path.exists():
        print("missing", path)
        return None
    rgb, fg = _load(path)
    return rgb, [_drop_specks(m, frac) for m in S.cells(fg, 4, 2, min_area)]


def slice_poses(src: Path) -> None:
    ref_sheet, ref_cell = SCALE_REF
    loaded = {s: _sheet(src, s, 600, SPECK_FRAC) for s in POSE_SHEETS}
    if loaded.get(ref_sheet) is None:
        return
    ref = S.main_box(loaded[ref_sheet][1][ref_cell])
    k = STAND_H / float(ref[3] - ref[1])
    print(f"pose factor {k:.3f}")
    for sheet, names in POSE_SHEETS.items():
        if loaded[sheet] is None:
            continue
        rgb, masks = loaded[sheet]
        for pose, i in names.items():
            if not masks[i].any():
                print("  empty", sheet, i)
                continue
            Image.fromarray(_feet_canvas(rgb, masks[i], k), "RGBA").save(OUT / f"boss_rootkit_{pose}.png")


def _save_item(rgb: np.ndarray, m: np.ndarray, size: int, name: str) -> np.ndarray:
    box = S.main_box(m)
    side = max(box[2] - box[0], box[3] - box[1])
    img = _pad(_shrink(rgb, m, box, size / side))
    Image.fromarray(img, "RGBA").save(OUT / f"boss_rootkit_{name}.png")
    return img


def _dry(img: np.ndarray) -> np.ndarray:
    """Withered recolour: greens and purples to dull browns, darker, keeping outline and wood."""
    out = img.astype(np.float32).copy()
    rgb = out[..., :3]
    lum = rgb @ np.array([0.30, 0.59, 0.11], dtype=np.float32)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    living = (g > r) | (b > r + 10)          # leaves, stems, purple veins, cyan nodes
    brown = np.stack([lum * 0.95 + 22, lum * 0.72 + 8, lum * 0.45], axis=-1) * 0.82
    rgb[living] = brown[living]
    return out.clip(0, 255).astype(np.uint8)


def slice_items(src: Path) -> None:
    loaded = {}
    for sheet, items in ITEM_SHEETS.items():
        # spore dots, seed speed lines and splash drops are part of the drawing: keep small pieces
        got = _sheet(src, sheet, 20, 0.002)
        loaded[sheet] = got
        if got is None:
            continue
        rgb, masks = got
        for name, (i, size) in items.items():
            if not masks[i].any():
                print("  empty", sheet, i)
                continue
            _save_item(rgb, masks[i], size, name)
    for name, (sheet, i, (fx0, fy0, fx1, fy1), size) in DERIVED.items():
        if loaded.get(sheet) is None:
            continue
        rgb, masks = loaded[sheet]
        x0, y0, x1, y1 = S.main_box(masks[i])
        w, h = x1 - x0, y1 - y0
        crop = np.zeros_like(masks[i])
        cx0, cy0 = x0 + int(w * fx0), y0 + int(h * fy0)
        cx1, cy1 = x0 + int(round(w * fx1)), y0 + int(round(h * fy1))
        crop[cy0:cy1, cx0:cx1] = masks[i][cy0:cy1, cx0:cx1]
        if name == "p_tomato":
            crop = _drop_specks(_tomato(rgb, crop), 0.05)
        elif name == "p_splash":
            crop = _drops(crop)
        _save_item(rgb, crop, size, name)
    sheet, i, size = DEAD_BED
    if loaded.get(sheet) is not None:
        rgb, masks = loaded[sheet]
        box = S.main_box(masks[i])
        side = max(box[2] - box[0], box[3] - box[1])
        img = _pad(_dry(_shrink(rgb, masks[i], box, size / side)))
        Image.fromarray(img, "RGBA").save(OUT / "boss_rootkit_bed_dead.png")
    print("items done")


def _tomato(rgb: np.ndarray, crop: np.ndarray) -> np.ndarray:
    """Keeps the largest red blob of the crop plus a 3 px ring (its dark outline)."""
    c = rgb.astype(np.int32)
    red = crop & (c[..., 0] > c[..., 1] + 50) & (c[..., 0] > c[..., 2] + 40)
    red = _drop_specks(red, 0.5)
    grown = red.copy()
    for _ in range(3):
        g = grown.copy()
        g[1:] |= grown[:-1]
        g[:-1] |= grown[1:]
        g[:, 1:] |= grown[:, :-1]
        g[:, :-1] |= grown[:, 1:]
        grown = g
    return grown & crop


def _drops(m: np.ndarray) -> np.ndarray:
    """Everything of the water-jet cell except its largest piece (the jet): the splash drops."""
    x0, y0, x1, y1 = S.main_box(m)
    lab, n = _labels(m[y0:y1, x0:x1])
    areas = np.bincount(lab.ravel(), minlength=n + 1)
    areas[0] = 0
    keep = (areas > 0) & (np.arange(n + 1) != areas.argmax())
    out = np.zeros_like(m)
    out[y0:y1, x0:x1] = keep[lab]
    return out


def slice_portraits(src: Path) -> None:
    path = src / "bosses" / "rootkit_portraits3.png"
    if not path.exists():
        print("missing", path)
        return
    rgb, fg = _load(path)
    masks = [_drop_specks(m) for m in S.cells(fg, 3, 1, 600)]
    size = S.PORTRAIT_SIZE
    inner = size - 2
    for i, mood in enumerate(PORTRAITS):
        if not masks[i].any():
            print("  empty portrait", i)
            continue
        box = S.main_box(masks[i])
        k = inner / float(max(box[2] - box[0], box[3] - box[1]))
        img = _shrink(rgb, masks[i], box, k)[:inner, :inner]
        h, w = img.shape[:2]
        canvas = np.zeros((size, size, 4), dtype=np.uint8)
        ox = (size - w) // 2
        canvas[size - 1 - h:size - 1, ox:ox + w] = img
        Image.fromarray(canvas, "RGBA").save(PORTRAIT_OUT / f"rootkit_{mood}.png")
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


def item_names() -> list[str]:
    names = [n for items in ITEM_SHEETS.values() for n in items]
    return names + list(DERIVED) + ["bed_dead"]


def expected_files() -> tuple[list[Path], list[Path]]:
    poses = list(dict.fromkeys(p for names in POSE_SHEETS.values() for p in names))
    cuts = [OUT / f"boss_rootkit_{p}.png" for p in poses]
    cuts += [OUT / f"boss_rootkit_{n}.png" for n in item_names()]
    cuts += [PORTRAIT_OUT / f"rootkit_{m}.png" for m in PORTRAITS]
    return cuts, [ARENA_OUT / n for n in ARENAS]


def verify() -> int:
    cuts, arenas = expected_files()
    bad: dict[Path, str] = {}
    for p in cuts:
        if not p.exists():
            bad[p] = "missing"
            continue
        a = np.asarray(Image.open(p).convert("RGBA"))[..., 3]
        if a[0, 0] or a[0, -1] or a[-1, 0] or a[-1, -1]:
            bad[p] = "opaque corner"
    for p in arenas:
        if not p.exists():
            bad[p] = "missing"
        elif Image.open(p).size != ARENA_SIZE:
            bad[p] = f"wrong size {Image.open(p).size}"
    total = len(cuts) + len(arenas)
    for p, why in bad.items():
        print(f"  {why} {p.relative_to(ROOT)}")
    print(f"verify: {total - len(bad)}/{total} {'ok' if not bad else 'FAIL'}")
    return 1 if bad else 0


def contact_sheet(dest: Path) -> None:
    """Every cut on a checkerboard (halos show against both light and dark squares), 2x."""
    cuts, _ = expected_files()
    tiles = [(p.stem.replace("boss_rootkit_", ""), Image.open(p).convert("RGBA")) for p in cuts if p.exists()]
    cell = 2 * max(max(im.size) for _, im in tiles) // 1 + 8
    cell = min(cell, 560)
    cols = 8
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 255))
    checker = (np.indices((cell, cell)) // 16).sum(axis=0) % 2
    bgtile = Image.fromarray(np.where(checker[..., None], [70, 70, 80, 255], [200, 200, 210, 255]).astype(np.uint8))
    from PIL import ImageDraw
    d = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(tiles):
        x, y = i % cols * cell, i // cols * cell
        sheet.paste(bgtile, (x, y))
        s = min(2.0, (cell - 20) / max(im.size))
        big = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.NEAREST)
        sheet.alpha_composite(big, (x + (cell - big.width) // 2, y + cell - 14 - big.height))
        d.rectangle((x, y + cell - 13, x + cell, y + cell), fill=(0, 0, 0, 255))
        d.text((x + 3, y + cell - 12), name, fill=(255, 255, 255, 255))
    dest.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(dest)
    print("contact sheet", dest)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", type=Path, default=DEFAULT_SRC)
    ap.add_argument("--verify-only", action="store_true")
    ap.add_argument("--contact", type=Path)
    args = ap.parse_args()
    if not args.verify_only:
        for d in (OUT, PORTRAIT_OUT, ARENA_OUT):
            d.mkdir(parents=True, exist_ok=True)
        slice_poses(args.src)
        slice_items(args.src)
        slice_portraits(args.src)
        copy_arenas(args.src)
    if args.contact:
        contact_sheet(args.contact)
    sys.exit(verify())
