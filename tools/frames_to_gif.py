"""Builds an animated GIF from numbered PNG frames (Pillow only).

Usage: python tools/frames_to_gif.py <frames dir> <out.gif> [--fps 12] [--max-seconds 8]
Frames are read in name order (f_0000.png, f_0001.png, ...). Used for the bots' GIF proofs
(e.g. ztest/tech_chatgpt_test.gd -- gif).
"""
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("frames", type=Path)
    ap.add_argument("out", type=Path)
    ap.add_argument("--fps", type=float, default=12.0)
    ap.add_argument("--max-seconds", type=float, default=8.0)
    ap.add_argument("--width", type=int, default=480)
    args = ap.parse_args()
    files = sorted(args.frames.glob("*.png"))[: int(args.fps * args.max_seconds)]
    if not files:
        raise SystemExit(f"no frames in {args.frames}")
    frames = []
    for f in files:
        im = Image.open(f).convert("RGB")
        if im.width > args.width:
            im = im.resize((args.width, round(im.height * args.width / im.width)), Image.LANCZOS)
        frames.append(im.quantize(colors=128, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE))
    frames[0].save(args.out, save_all=True, append_images=frames[1:], duration=int(1000 / args.fps), loop=0, optimize=True)
    print(f"{args.out}: {len(frames)} frames at {args.fps:g} fps")
