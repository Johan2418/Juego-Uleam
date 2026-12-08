"""Slices the approved sheets of the TECNOLOGÍA bosses (one kind at a time) and the five logos.

Usage:  python tools/slice_tech_sheets.py --kind chatgpt [--src <dir>] [--verify-only]
        python tools/slice_tech_sheets.py --logos [--src <dir>] [--verify-only]
        python tools/slice_tech_sheets.py --verify-only            (reports every kind + logos)
Reads   <src>/boss_<kind>_{base8,atk8,rage8,proj8,portraits3}.png, <src>/arenas/arena_<kind>(_caos).png,
        <src>/tech_logos5.png   (<src> defaults to the main checkout's referencias_animacion/_entregas_runway/tech;
        the sheets are not in git). Sheet backgrounds are flat mint #A0EFA5; the logo strip is transparent.
Writes  assets/sprites/bosses/<kind>/boss_<kind>_<pose>.png  (the pose's ground anchor at the image CENTER)
        assets/sprites/bosses/<kind>/boss_<kind>_<item>.png  (centered, 1 px transparent margin)
        assets/sprites/portraits/<kind>_{neutral,angry,hurt}.png
        assets/sprites/arenas/arena_<kind>(_caos).png         (1672x941)
        assets/sprites/tech/logo_<kind>.png                   (for all five kinds)
Contact sheet: Claude outputs/tecnologia_cortes_<kind>.png in the main checkout.
Pose anchor: every pose has a small square marker under the tail; it is used as the ground point (so poses
don't jump between frames) and removed. Without a marker the bottom of the body is used.
Reuses tools/slice_sudo_sheets.py helpers where they fit (numpy + PIL only, no scipy). No despill: the
tech bosses are green by design, and the mint fringe is removed by colour distance instead.
"""
from __future__ import annotations

import argparse
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import slice_sudo_sheets as S  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
MAIN = Path("C:/Users/leopo/Documents/Juegos/Godot/prototipo")
DEFAULT_SRC = MAIN / "referencias_animacion" / "_entregas_runway" / "tech"
CONTACT_DIR = MAIN / "Claude outputs"
BOSS_OUT = ROOT / "assets" / "sprites" / "bosses"
PORTRAIT_OUT = ROOT / "assets" / "sprites" / "portraits"
ARENA_OUT = ROOT / "assets" / "sprites" / "arenas"
LOGO_OUT = ROOT / "assets" / "sprites" / "tech"

KINDS = ["chatgpt", "claude", "gemini", "cursor", "supabase"]
MINT = np.array([160, 239, 165], dtype=np.float32)
BG_DIST = 40.0          ## farther than this from mint = figure
FRINGE_DIST = 110.0     ## outer-ring pixels this close to mint are background blend
ARENA_SIZE = (1672, 941)
PORTRAIT_SIZE = S.PORTRAIT_SIZE
LOGO_SIZE = 128
## In-game height of base8 idle_0 (top of the head to the ground marker). One scale per kind.
STAND_H = {"chatgpt": 236, "claude": 240, "gemini": 240, "cursor": 240, "supabase": 230}
## Kinds with no ground marker: the anchor is the centre of the main star (or the midpoint of the two twin
## stars) dropped by STAR_DROP sheet px, so every pose shares the same ground point.
STAR_ANCHOR = {"gemini"}
STAR_DROP = 215.0

POSES = {
    "base8": ["idle_0", "idle_1", "move_0", "move_1", "cast_0", "hurt_0", "dazed_0", "taunt_0"],
    "atk8": ["atk_a_0", "atk_a_1", "atk_b_0", "atk_b_1", "atk_c_0", "atk_c_1", "atk_heavy_0", "atk_heavy_1"],
    "rage8": ["od_0", "od_1", "od_2", "od_idle_0", "od_idle_1", "fin_0", "fin_1", "fin_2"],
}
## proj8 per kind: (name, longest side in px), names as in tools/gen_prompts_tecnologia.py.
ITEMS = {
    "chatgpt": [("bubble", 44), ("text_wall", 120), ("regen_icon", 72), ("token", 24),
                ("clone_glitch", 200), ("cursor_blink", 26), ("error_box", 150), ("spark", 28)],
    "claude": [("fan_ray", 90), ("artifact", 120), ("artifact_shadow", 130), ("thinking", 74),
               ("lead_marker", 64), ("ray_heavy", 130), ("farewell_panel", 220), ("paper_fragment", 34)],
    "cursor": [("ghost_tab", 60), ("ghost_burst", 50), ("diff_remove", 110), ("diff_add", 110),
               ("mini_cursor", 78), ("pointer", 90), ("accept_icon", 84), ("code_fragment", 64)],
    "supabase": [("table_wall", 80), ("row_slide", 150), ("realtime_bolt", 64), ("shield_segment", 92),
                 ("lock", 40), ("open_side", 70), ("table_fragment", 56), ("disconnect_spark", 44)],
    "gemini": [("image_tile", 56), ("audio_ring", 64), ("video_strip", 150), ("mode_image", 48),
               ("mode_audio", 48), ("mode_video", 48), ("twin_spark", 40), ("supernova", 90)],
}
PORTRAITS = ["neutral", "angry", "hurt"]
## Items drawn feet-down in game: their own ground marker is removed like a pose's.
ANCHORED_ITEMS = {"clone_glitch", "mini_cursor"}
NEAREST_MARKER = {"cursor"}
_nearest = False
## Kinds with no green of their own: the dark outline ring blended with the mint gets its green pulled
## down (2 px band next to the background). Not for green bosses (chatgpt, supabase).
RING_DESPILL = {"claude", "gemini"}
_despill = False
_star = False


# --- masks ---------------------------------------------------------------------------------

def _load(path: Path) -> tuple[np.ndarray, np.ndarray]:
    rgb = np.asarray(Image.open(path).convert("RGB"))
    dist = np.sqrt(((rgb.astype(np.float32) - MINT) ** 2).sum(axis=2))
    fg = dist > BG_DIST
    # outer ring blended with the mint background
    near = np.zeros(fg.shape, dtype=bool)
    bg = np.pad(~fg, 1, constant_values=True)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            near |= bg[1 + dy:1 + dy + fg.shape[0], 1 + dx:1 + dx + fg.shape[1]]
    fg &= ~(near & (dist < FRINGE_DIST))
    if _despill:
        band = np.zeros(fg.shape, dtype=bool)
        bgp = np.pad(~fg, 2, constant_values=True)
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                band |= bgp[2 + dy:2 + dy + fg.shape[0], 2 + dx:2 + dx + fg.shape[1]]
        out = rgb.astype(np.int32).copy()
        r, g, b = out[..., 0], out[..., 1], out[..., 2]
        spill = fg & band & (g > np.maximum(r, b) + 6) & ((r * 3 + g * 6 + b) // 10 < 170)
        g[spill] = np.maximum(r, b)[spill]
        rgb = out.clip(0, 255).astype(np.uint8)
    return rgb, fg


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


def _grid(fg: np.ndarray, cols: int, rows: int) -> list[tuple[int, int, np.ndarray]]:
    """(x offset, y offset, cell mask) per grid cell; components go to the cell of their centre."""
    h, w = fg.shape
    out = [np.zeros(fg.shape, dtype=bool) for _ in range(cols * rows)]
    for _box, m, (cx, cy) in S.components(fg, 1):
        c = min(cols - 1, int(cx / (w / cols)))
        r = min(rows - 1, int(cy / (h / rows)))
        out[r * cols + c] |= m
    return [(0, 0, m) for m in out]


def _anchor(m: np.ndarray) -> tuple[float, float, np.ndarray]:
    """Ground marker of a pose: a small solid square below the body. Returns (x, y, mask without it)."""
    x0, y0, x1, y1 = S.main_box(m)
    sub = m[y0:y1, x0:x1]
    lab, n = _labels(sub)
    areas = np.bincount(lab.ravel(), minlength=n + 1)
    areas[0] = 0
    if _star:
        order = np.argsort(areas)[::-1]
        a, b = int(order[0]), int(order[1]) if n > 1 else 0
        pts = [np.nonzero(lab == a)]
        if b and areas[b] > areas[a] * 0.6:
            pts.append(np.nonzero(lab == b))
        cx = float(np.mean([p[1].mean() for p in pts]))
        cy = float(np.mean([p[0].mean() for p in pts]))
        return x0 + cx, y0 + cy + STAR_DROP, m
    body = int(areas.argmax())
    body_bottom = np.nonzero((lab == body).any(axis=1))[0].max()
    body_cx = float(np.nonzero(lab == body)[1].mean())
    best = None
    for i in range(1, n + 1):
        if not 60 <= areas[i] <= 420:
            continue
        ys, xs = np.nonzero(lab == i)
        bw, bh = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
        # a small square (chatgpt) or diamond (claude) marker
        if not (8 <= bw <= 26 and 8 <= bh <= 26 and abs(bw - bh) <= 4):
            continue
        if ys.min() < body_bottom - 40:
            continue
        # NEAREST_MARKER kinds: the marker closest to the bottom centre of the body (cursor's overdrive cells
        # have mini agents below it, each with its own marker); the others keep the lowest one
        d = abs(xs.mean() - body_cx) + abs(ys.min() - body_bottom) if _nearest else -float(ys.max())
        if best is None or d < best[3]:
            best = (xs.mean(), ys.max(), i, d)
    if best is not None:
        out = m.copy()
        out[y0:y1, x0:x1] &= lab != best[2]
        return x0 + best[0], y0 + best[1], out
    ys, xs = np.nonzero(lab == body)
    bottom = ys.max()
    band = xs[ys >= bottom - 12]
    return x0 + band.mean(), y0 + bottom + 12, m


def _cut(rgb: np.ndarray, m: np.ndarray, box: tuple[int, int, int, int], k: float) -> np.ndarray:
    """Crop, remove the background and scale (premultiplied BOX, hard alpha, like S.shrink without despill)."""
    x0, y0, x1, y1 = box
    rgba = np.dstack([rgb[y0:y1, x0:x1], np.where(m[y0:y1, x0:x1], 255, 0).astype(np.uint8)]).astype(np.float32)
    rgba[..., :3] *= rgba[..., 3:4] / 255.0
    small = Image.fromarray(rgba.astype(np.uint8), "RGBA").resize(
        (max(1, round((x1 - x0) * k)), max(1, round((y1 - y0) * k))), Image.BOX)
    s = np.asarray(small).astype(np.float32)
    a = s[..., 3:4]
    s[..., :3] = np.where(a > 0, s[..., :3] * 255.0 / np.maximum(a, 1), 0)
    s[..., 3] = np.where(s[..., 3] >= 110, 255, 0)
    s[s[..., 3] == 0, :3] = 0
    return s.clip(0, 255).astype(np.uint8)


def _centered_on(img: np.ndarray, ax: float, ay: float) -> np.ndarray:
    """Pads img so the point (ax, ay) is the exact centre of the result."""
    h, w = img.shape[:2]
    half_w = int(np.ceil(max(ax, w - ax))) + 1
    half_h = int(np.ceil(max(ay, h - ay))) + 1
    canvas = np.zeros((half_h * 2, half_w * 2, 4), dtype=np.uint8)
    ox = int(round(half_w - ax))
    oy = int(round(half_h - ay))
    canvas[oy:oy + h, ox:ox + w] = img
    return canvas


def _pad(img: np.ndarray) -> np.ndarray:
    return np.pad(img, ((1, 1), (1, 1), (0, 0)))


# --- one kind ------------------------------------------------------------------------------

def _scale(src: Path, kind: str) -> float:
    rgb, fg = _load(src / f"boss_{kind}_base8.png")
    _ox, _oy, m = _grid(fg, 4, 2)[0]
    ax, ay, m = _anchor(m)
    top = S.main_box(m)[1]
    return STAND_H.get(kind, 236) / float(ay - top)


def slice_poses(src: Path, kind: str) -> None:
    out = BOSS_OUT / kind
    k = _scale(src, kind)
    for sheet, names in POSES.items():
        path = src / f"boss_{kind}_{sheet}.png"
        if not path.exists():
            print("missing", path)
            continue
        rgb, fg = _load(path)
        cells = _grid(fg, 4, 2)
        for i, pose in enumerate(names):
            m = cells[i][2]
            if not m.any():
                print("  empty", sheet, i)
                continue
            ax, ay, m = _anchor(m)
            box = S.main_box(m)
            img = _cut(rgb, m, box, k)
            canvas = _centered_on(img, (ax - box[0]) * k, (ay - box[1]) * k)
            Image.fromarray(canvas, "RGBA").save(out / f"boss_{kind}_{pose}.png")
        print(f"{sheet}: scale {k:.3f}")


def slice_items(src: Path, kind: str) -> None:
    path = src / f"boss_{kind}_proj8.png"
    if not path.exists():
        print("missing", path)
        return
    rgb, fg = _load(path)
    cells = _grid(fg, 4, 2)
    for i, (name, size) in enumerate(ITEMS[kind]):
        m = cells[i][2]
        if not m.any():
            print("  empty proj8", i)
            continue
        if name in ANCHORED_ITEMS:
            _ax, _ay, m = _anchor(m)
        box = S.main_box(m)
        side = max(box[2] - box[0], box[3] - box[1])
        Image.fromarray(_pad(_cut(rgb, m, box, size / side)), "RGBA").save(BOSS_OUT / kind / f"boss_{kind}_{name}.png")
    print("proj8: done")


def slice_portraits(src: Path, kind: str) -> None:
    path = src / f"boss_{kind}_portraits3.png"
    if not path.exists():
        print("missing", path)
        return
    rgb, fg = _load(path)
    cells = _grid(fg, 3, 1)
    inner = PORTRAIT_SIZE - 2
    for i, mood in enumerate(PORTRAITS):
        m = cells[i][2]
        if not m.any():
            print("  empty portrait", i)
            continue
        box = S.main_box(m)
        k = inner / float(max(box[2] - box[0], box[3] - box[1]))
        img = _cut(rgb, m, box, k)[:inner, :inner]
        h, w = img.shape[:2]
        canvas = np.zeros((PORTRAIT_SIZE, PORTRAIT_SIZE, 4), dtype=np.uint8)
        ox = (PORTRAIT_SIZE - w) // 2
        canvas[PORTRAIT_SIZE - 1 - h:PORTRAIT_SIZE - 1, ox:ox + w] = img
        Image.fromarray(canvas, "RGBA").save(PORTRAIT_OUT / f"{kind}_{mood}.png")
    print("portraits: done")


def copy_arenas(src: Path, kind: str) -> None:
    for n in (f"arena_{kind}.png", f"arena_{kind}_caos.png"):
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


def slice_logos(src: Path) -> None:
    path = src / "tech_logos5.png"
    if not path.exists():
        print("missing", path)
        return
    rgba = np.asarray(Image.open(path).convert("RGBA"))
    fg = rgba[..., 3] >= 128
    h, w = fg.shape
    for i, kind in enumerate(KINDS):
        m = np.zeros(fg.shape, dtype=bool)
        for _box, cm, (cx, _cy) in S.components(fg, 40):
            if int(cx / (w / 5)) == i:
                m |= cm
        if not m.any():
            print("  empty logo", kind)
            continue
        x0, y0, x1, y1 = S.main_box(m)
        k = (LOGO_SIZE - 2) / float(max(x1 - x0, y1 - y0))
        img = _cut(rgba[..., :3], m, (x0, y0, x1, y1), k)
        Image.fromarray(_pad(img), "RGBA").save(LOGO_OUT / f"logo_{kind}.png")
    print("logos: done")


# --- contact sheet and verify -----------------------------------------------------------------

def contact(kind: str) -> Path:
    files = [BOSS_OUT / kind / f"boss_{kind}_{p}.png" for names in POSES.values() for p in names]
    files += [BOSS_OUT / kind / f"boss_{kind}_{n}.png" for n, _ in ITEMS.get(kind, [])]
    files += [PORTRAIT_OUT / f"{kind}_{m}.png" for m in PORTRAITS]
    files += [LOGO_OUT / f"logo_{k}.png" for k in KINDS]
    tiles = []
    for f in files:
        if f.exists():
            tiles.append((f.stem.replace(f"boss_{kind}_", ""), Image.open(f).convert("RGBA")))
    cell = 300
    cols = 8
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + 20)), (58, 62, 74))
    d = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(tiles):
        x, y = (i % cols) * cell, (i // cols) * (cell + 20)
        # checker so transparent / mint fringe is visible
        for cy in range(0, cell, 20):
            for cx in range(0, cell, 20):
                if (cx + cy) // 20 % 2:
                    d.rectangle([x + cx, y + cy, x + cx + 19, y + cy + 19], fill=(72, 76, 90))
        s = min(1.0, (cell - 10) / max(im.size))
        t = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.NEAREST)
        sheet.paste(t, (x + (cell - t.width) // 2, y + (cell - t.height) // 2), t)
        if name.startswith(("idle", "move", "cast", "hurt", "dazed", "taunt", "atk", "od", "fin")):
            d.line([x + cell // 2 - 6, y + cell // 2, x + cell // 2 + 6, y + cell // 2], fill=(255, 60, 60))
        d.text((x + 4, y + cell + 3), f"{name} {im.width}x{im.height}", fill=(230, 230, 230))
    CONTACT_DIR.mkdir(parents=True, exist_ok=True)
    out = CONTACT_DIR / f"tecnologia_cortes_{kind}.png"
    sheet.save(out)
    print("contact", out)
    return out


def expected(kind: str) -> tuple[list[Path], list[Path]]:
    cuts = [BOSS_OUT / kind / f"boss_{kind}_{p}.png" for names in POSES.values() for p in names]
    cuts += [BOSS_OUT / kind / f"boss_{kind}_{n}.png" for n, _ in ITEMS.get(kind, [("?", 0)] * 8)]
    cuts += [PORTRAIT_OUT / f"{kind}_{m}.png" for m in PORTRAITS]
    return cuts, [ARENA_OUT / f"arena_{kind}.png", ARENA_OUT / f"arena_{kind}_caos.png"]


def _check(cuts: list[Path], arenas: list[Path]) -> list[str]:
    bad = []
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
            bad.append(f"wrong size {p.relative_to(ROOT)}")
    return bad


def verify(kinds: list[str], logos: bool) -> int:
    fails = 0
    for kind in kinds:
        cuts, arenas = expected(kind)
        bad = _check(cuts, arenas)
        total = len(cuts) + len(arenas)
        print(f"verify {kind}: {total - len(bad)}/{total} {'ok' if not bad else 'FAIL'}")
        for b in bad[:6]:
            print("  " + b)
        if len(bad) > 6:
            print(f"  ... {len(bad) - 6} more")
        fails += bool(bad)
    if logos:
        bad = _check([LOGO_OUT / f"logo_{k}.png" for k in KINDS], [])
        print(f"verify logos: {5 - len(bad)}/5 {'ok' if not bad else 'FAIL'}")
        for b in bad:
            print("  " + b)
        fails += bool(bad)
    return 1 if fails else 0


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", type=Path, default=DEFAULT_SRC)
    ap.add_argument("--kind", choices=KINDS)
    ap.add_argument("--logos", action="store_true")
    ap.add_argument("--verify-only", action="store_true")
    args = ap.parse_args()
    if not args.verify_only:
        if args.kind:
            _despill = args.kind in RING_DESPILL
            _star = args.kind in STAR_ANCHOR
            _nearest = args.kind in NEAREST_MARKER
            for d in (BOSS_OUT / args.kind, PORTRAIT_OUT, ARENA_OUT):
                d.mkdir(parents=True, exist_ok=True)
            slice_poses(args.src, args.kind)
            slice_items(args.src, args.kind)
            slice_portraits(args.src, args.kind)
            copy_arenas(args.src, args.kind)
        if args.logos:
            LOGO_OUT.mkdir(parents=True, exist_ok=True)
            slice_logos(args.src)
        if args.kind:
            contact(args.kind)
    if args.verify_only and not args.kind and not args.logos:
        sys.exit(verify(KINDS, True))
    sys.exit(verify([args.kind] if args.kind else [], args.logos))
