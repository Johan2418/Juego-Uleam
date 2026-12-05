"""Generate all 12 ROOTKIT art prompts and a non-destructive checklist.

Design: docs/superpowers/specs/2026-12-04-boss-rootkit-design.md
Only sheet A may be generated until Johan selects its master version.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "referencias_animacion"

STYLE = (
    "2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, crisp black "
    "outline, hard square pixels, no anti-aliasing, blur, gradients or painterly shading. "
    "Flat solid mint green background (#A0EFA5), no scenery or cast shadows. "
)
BOSS = (
    "ROOTKIT is a corrupted greenhouse plant. Above soil only a slender dark-green sprout with "
    "ragged leaves and a violet flower appears. Its true body is an enormous underground bulb-core: "
    "dark-purple woody husks enclosing a cyan-white heart, branching roots with luminous cyan "
    "circuit-like veins. Render light as hard pixel clusters, never blurred halos. "
)
SAME = (
    "SAME CHARACTER RULE: copy the selected master in image 1 exactly, including its flower shape, "
    "bulb silhouette, palette, proportions and pixel size. The selected image overrides descriptive "
    "details. Keep scale constant except explicit growth poses. "
)
GRID8 = (
    "Exactly 8 poses of the SAME character or specified body part in ONE landscape (3:2) image, "
    "4 columns and 2 rows, read left to right then top to bottom. Three-quarter front-left view, "
    "each centered in its cell with generous spacing and nothing touching image edges. "
)
OBJ8 = (
    "Exactly 8 separate game OBJECTS in ONE landscape (3:2) image, 4 columns and 2 rows, read "
    "left to right then top to bottom. Each centered, generous spacing, nothing touching edges. "
)
NO = " No text, letters, numbers, logos, real brands or characters, UI, borders or speech bubbles."
ARENA = (
    "2D pixel art top-down 3/4 boss arena for a 16-bit SNES action-RPG, crisp square pixels. "
    "Match arena_phishing's camera, broad readable floor, low perimeter walls and restrained "
    "stepped shading; depict a greenhouse, not its marine laboratory contents. "
)
NO_ARENA = " Landscape (16:9), full painted environment, no mint backdrop. No characters, text, logos or UI."
LAYOUT = (
    "Preserve the invernadero room layout from tools/interiores_fcvt.py: 32 by 22 tile footprint, "
    "gravel floor, central concrete path at x14 y3 width4 height19 running toward the bottom exit. "
    "Exactly SIX crop beds, three each side: left lettuce/tomato/lettuce at x3 y6/10/14, "
    "right tomato/lettuce/tomato at x20 y6/10/14, each 9 by 2 tiles. Water tank at bottom-right "
    "x28 y16, hose nearby x26 y18. Seedling tables at back left and right, tools and sacks "
    "bottom-left, wheelbarrow bottom-right. Pale green glass walls, metal greenhouse supports. "
    "Keep the central concrete path and gaps between beds readable and traversable. "
)

FULL = "_entregas_runway/bosses/boss_rootkit_full.png"
BASE = "_entregas_runway/bosses/boss_rootkit_base8.png"
PLAYER = "_entregas_runway/wadrid_idle_down.png"
HEALTHY = "_entregas_runway/arenas/arena_rootkit.png"

# (group, file, image1, image2, note, prompt)
SHEETS = [
    ("A", "boss_rootkit_full.png", "_entregas_runway/bosses/boss_phishing_full.png",
     "_entregas_runway/bosses/boss_leak_full.png", "Master design; generate two alternatives, then wait for Johan.",
     STYLE + BOSS +
     "ONE whole boss, portrait (3:4), centered with margin. Both references are style only. Show "
     "a narrow horizontal cutaway soil strip: sprout and flower ABOVE, connecting stem, entire "
     "bulb and all roots BELOW, fully visible against mint. This thin soil strip is the only ground. "
     "An 88px player would be one third the sprout height (264 game pixels); do not draw a player. "
     "Underground body and roots are larger than the visible sprout. Version 1: round onion bulb, "
     "open star flower, broad root fan. Alternative version 2: elongated bulb, drooping bell flower, "
     "twisted main taproot; save separately as boss_rootkit_full_v2.png, never combine versions." + NO),
    ("B", "boss_rootkit_base8.png", FULL, PLAYER, "Sprout movement and stun; underground core omitted.",
     STYLE + BOSS + SAME + GRID8 +
     "Draw ONLY the aboveground sprout, cut clean at an invisible soil line, no soil or core. "
     "Pose 1: idle upright. Pose 2: idle swaying. Pose 3: flower tip peeking. Pose 4: halfway emerging. "
     "Pose 5: fully emerging, leaves opening. Pose 6: sinking, stem compressed. Pose 7: hurt recoil. "
     "Pose 8: stunned, drooping flower and limp leaves. Full sprout is three times an 88px player." + NO),
    ("B", "boss_rootkit_core8.png", FULL, BASE, "Exposed bulb, stun, and fleeing core for the finale.",
     STYLE + BOSS + SAME + GRID8 +
     "Draw ONLY bulb-core and attached roots, no flower or soil. Pose 1: exposed idle. Pose 2: "
     "exposed pulsing bright. Pose 3: stunned after watering, roots slack. Pose 4: hurt, husks cracked. "
     "Pose 5: retreating, roots folding around bulb. Pose 6: fleeing left, roots stretched behind. "
     "Pose 7: fleeing left second frame, roots curled forward. Pose 8: fleeing toward the main root, "
     "bulb leaning forward with grasping root tips. Fleeing sprites must read in a top-down chase." + NO),
    ("B", "boss_rootkit_atk8.png", FULL, BASE, "Vine whip, seeds, emerging strike, roots and draining cocoon.",
     STYLE + BOSS + SAME + GRID8 +
     "Pose 1: sprout winding up vine whip. Pose 2: vine whip fully extended left. Pose 3: seed spit "
     "wind-up, flower closed. Pose 4: flower opened to fire seeds, no detached projectiles. Pose 5: "
     "surprise emergence thrust. Pose 6: long root sweeping horizontally. Pose 7: giant root thrusting "
     "upward. Pose 8: protective closed cocoon with feeding roots extended toward crop beds; no beds." + NO),
    ("B", "boss_rootkit_morph8.png", FULL, BASE, "Growth, ROOT, drying defeat; last pose is the whole uprooted giant.",
     STYLE + BOSS + SAME + GRID8 +
     "Growth and whole-body poses are explicit scale exceptions: fit complete silhouettes inside cells "
     "without changing pixel size. Pose 1: sprout begins growing. Pose 2: taller ADMIN stem. Pose 3: "
     "flower opening. Pose 4: thickening stem forces upward. Pose 5: huge ROOT flower fully open. "
     "Pose 6: wilted brown flower and dry stem. Pose 7: drying body breaking into a few detached leaves. "
     "Pose 8 LAST: ENTIRE GIANT PLANT freshly UPROOTED, flower, connecting stem, enormous bulb and "
     "complete dangling root network all visible, no soil; this pose will be enlarged in code." + NO),
    ("C", "boss_rootkit_beds8.png", FULL, None, "Healthy/infected beds, tomato turrets and spore lettuce.",
     STYLE + OBJ8 +
     "Same wood-bordered rectangular crop bed footprint in all cells. 1: healthy lettuce bed. "
     "2: healthy tomato bed. 3: infected lettuce, purple veins. 4: infected tomatoes, purple roots. "
     "5: tomato turret aiming, hollow tomato muzzle. 6: tomato turret firing pose without projectile. "
     "7: spore lettuce opening swollen leaves. 8: cleansed wet bed, fresh green leaves and dark soil. "
     "Corruption palette follows attached master." + NO),
    ("C", "boss_rootkit_proj8.png", FULL, None, "Seeds, spores, glass, sap and water jet.",
     STYLE + OBJ8 +
     "1: one pointed corrupted seed. 2: three seeds in a fan. 3: compact violet spore cluster. "
     "4: flat spore cloud hazard with hard pixel edges. 5: small pale-blue glass shard cluster. "
     "6: one large falling glass shard. 7: hanging amber sap sac obstacle. 8: short cyan water "
     "jet cone with hard white splash pixels. No soft transparency; use mint around every object." + NO),
    ("C", "boss_rootkit_props8.png", FULL, None, "Tank, hose, clues, gripped main root and closing roots.",
     STYLE + OBJ8 +
     "1: blue water tank with full gauge, no digits. 2: same tank empty, same scale. 3: coiled "
     "green hose with nozzle. 4: raised cracked soil mound marking hidden movement. 5: wet dark "
     "soil patch with revealed cyan glowing roots. 6: thick main root stretched taut with a "
     "clear grip segment. 7: same MAIN ROOT BEING GRIPPED, two generic gloved hands only, no "
     "player body, compressed bark at grip. 8: pair of hooked tunnel roots CLOSING inward with "
     "a narrow gap as a chase obstacle. Objects match the master palette and top-down camera." + NO),
    ("D", "arena_rootkit.png", "_entregas_runway/arenas/arena_phishing.png", None,
     "Healthy greenhouse; save in _entregas_runway/arenas/.",
     ARENA + LAYOUT + "Healthy plants, intact glass, calm daylight, no corruption." + NO_ARENA),
    ("D", "arena_rootkit_caos.png", HEALTHY, FULL, "Same greenhouse in phase 3; preserve all anchors.",
     ARENA + LAYOUT +
     "EXACT same framing and object positions as healthy arena. Broken gravel and concrete edges, "
     "purple vines blocking the exit, shattered overhead glass and warning shadows, infected "
     "beds. Leave central travel space visible; no boss or player baked into background." + NO_ARENA),
    ("D", "arena_rootkit_corte.png", HEALTHY, FULL, "Soil cutaway for a TOP-DOWN chase, not a side-scroller.",
     ARENA + LAYOUT +
     "Same greenhouse footprint and camera. Reveal earth BELOW the floor as a top-down cutaway: "
     "surface rim preserves six bed positions and bottom-right tank, central path opens into a "
     "clear tunnel route. Large branching roots connect all six bed footprints to a broad main "
     "root destination. Visible soil strata at cut edges communicate depth without switching "
     "to a side-on camera. Keep chase corridors open for normal top-down player sprites. Do not "
     "paint moving core, closing-root obstacles or players into background; those are sprites." + NO_ARENA),
    ("E", "rootkit_portraits3.png", FULL, None, "Three portraits: neutral, angry, hurt.",
     STYLE + BOSS + SAME +
     "Exactly 3 dialogue busts in one row (3:1), same framing facing left, flower and upper stem "
     "only, enlarged but still crisp pixel art. 1: NEUTRAL, calm flower. 2: ANGRY, petals flared "
     "and leaves tense. 3: HURT, torn petals and drooping leaves. No soil, roots or frames." + NO),
]

GROUP_TITLES = {
    "A": "## A · Master design (select before generating other sheets)",
    "B": "## B · Poses (8 poses, 4x2)",
    "C": "## C · Beds, projectiles and props (4x2)",
    "D": "## D · Arenas (_entregas_runway/arenas/)",
    "E": "## E · Dialogue portraits",
}


def prompts_md() -> str:
    out = [
        "# STORY BOSS 3: ROOTKIT — ART PROMPTS (12 sheets)\n\n",
        "Design: `docs/superpowers/specs/2026-12-04-boss-rootkit-design.md`.\n",
        "Generator: `tools/gen_prompts_rootkit.py`. References are relative to `referencias_animacion/`.\n",
        "Generate ONLY the two sheet A alternatives now. Johan must select a master before B–E.\n",
        "After selection, use that image as `boss_rootkit_full.png` for every later sheet.\n",
    ]
    current = None
    for group, name, img1, img2, note, prompt in SHEETS:
        if group != current:
            out.append("\n" + GROUP_TITLES[group] + "\n")
            current = group
        imgs = f"- Image 1: `{img1}`" + (f" · Image 2: `{img2}`" if img2 else "")
        out.append(f"\n### `{name}`\n{imgs} ({note})\n```\n{prompt}\n```\n")
    return "".join(out)


def grokbot_md() -> str:
    lines = [
        "# GROKBOT / CODEX TASK — Story boss 3: ROOTKIT (12 sheets)", "",
        "Prompts: `referencias_animacion/PROMPTS_BOSS_ROOTKIT.md`.",
        "Generator: `tools/gen_prompts_rootkit.py` (preserves existing checklist marks).",
        "Design: `docs/superpowers/specs/2026-12-04-boss-rootkit-design.md`.", "",
        "## Rules",
        "- New conversation per sheet; attach Image 1 then Image 2; use the complete prompt.",
        "- Only A now: save v1 and boss_rootkit_full_v2.png, then WAIT for Johan's selection.",
        "- Selection is not implied by generation. Never generate B–E before approval.",
        "- A/B/C/E go in _entregas_runway/bosses/; D in _entregas_runway/arenas/.",
        "- Flat mint #A0EFA5 for sprites; arenas are full environments. No text or logos.",
        "- Generate arena_rootkit.png before its chaos and cutaway variants.",
        "- Mark [x] when saved, [!] with a note on failure; record master approval separately.",
        "- Do not modify game code, assets/, scenes/ or scripts/.", "", "## Progress",
    ]
    current = None
    for group, name, _i1, _i2, note, _prompt in SHEETS:
        if group != current:
            lines += ["", "### " + GROUP_TITLES[group][3:]]
            current = group
        lines.append(f"- [ ] `{name}` — {note}")
    lines += ["", "## Notes", "Master selection: pending Johan.", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    REF.mkdir(parents=True, exist_ok=True)
    (REF / "PROMPTS_BOSS_ROOTKIT.md").write_text(prompts_md(), encoding="utf-8", newline="\n")
    checklist = REF / "GROKBOT_BOSS_ROOTKIT.md"
    if not checklist.exists():
        checklist.write_text(grokbot_md(), encoding="utf-8", newline="\n")
    print("ok:", len(SHEETS), "sheets")
