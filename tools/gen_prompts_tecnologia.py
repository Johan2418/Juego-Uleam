"""Generate TECNOLOGIA's 42 art briefs; preserve existing checklist marks.

Standard library only. Run from any directory. Johan approves masters before
production sheets; the preserved checklist records current approvals/checkpoints.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / "referencias_animacion"
SOURCE = Path("C:/Users/leopo/Documents/Juegos/Godot/prototipo/referencias_animacion/_entregas_runway")
DELIVERY = SOURCE / "tech"
PLAYER = SOURCE / "wadrid_idle_down.png"
ROOTKIT = SOURCE / "bosses/boss_rootkit_full.png"
# Approved v2 was promoted to this canonical filename (Deepfake checklist).
DEEPFAKE = SOURCE / "bosses/boss_deepfake_full.png"
ORDER = ("chatgpt", "claude", "gemini", "cursor", "supabase")
STYLE = (
    "2D pixel art game asset for a top-down 3/4 view action-RPG, 16-bit SNES style, "
    "crisp black outlines, hard square pixels, no anti-aliasing, blur, smooth gradients or painterly shading. "
    "Flat solid mint background (#A0EFA5), no texture, scenery or cast shadows. "
    "Use hard stepped color clusters within this boss's own palette. "
)
NO = (" Real product logos ARE required and must be faithful and recognizable. No labels, "
      "watermarks, borders or extra text; only explicitly requested functional glyphs. "
      "Do not draw cell names or product wordmarks.")
SAME = (
    "SAME CHARACTER RULE: copy the approved master silhouette, logo topology, palette, proportions "
    "and pixel density exactly. Master overrides prose. Use the 88-game-pixel player as scale "
    "reference; boss base height about 1.5 players. Do not draw the player in production sheets. "
    "Keep scale consistent; transformations/finale may change the silhouette only as specified. "
)
GRID8 = ("Exactly 8 complete poses in ONE landscape 3:2 image, 4 columns by 2 rows, "
         "left to right, top row then bottom row. Three-quarter front view, centered cells, "
         "generous mint gutters and margins, no overlap, no cropping. Names are metadata only. ")
BASE = (
    ("idle_0", "neutral idle"), ("idle_1", "second breathing/hover idle frame"),
    ("move_0", "moving first frame"), ("move_1", "moving second frame"),
    ("cast_0", "gathering power to cast"), ("hurt_0", "hurt recoil"),
    ("dazed_0", "stunned and dim"), ("taunt_0", "confident playful challenge"),
)
ATK_NAMES = ("atk_a_0", "atk_a_1", "atk_b_0", "atk_b_1", "atk_c_0", "atk_c_1", "atk_heavy_0", "atk_heavy_1")
RAGE_NAMES = ("od_0", "od_1", "od_2", "od_idle_0", "od_idle_1", "fin_0", "fin_1", "fin_2")

BOSSES = {
    "chatgpt": {
        "look": "Floating entity: faithful six-loop interlaced OpenAI knot is its head/core, green #10a37f, white and black; robes built from stacked blank chat bubbles; one blinking vertical text-cursor eye below the knot, never deform the knot to make a face. ",
        "overdrive": "Hallucination: same real entity with its cursor eye lit, three smaller glitchy false copies without cursor eyes orbit behind it, contained within its composition. ",
        "attacks": ("wind up homing chat bubbles", "release chat bubbles", "raise hands to build a text wall", "push the text wall forward", "gather regenerate circular-arrow energy", "snap hands to abruptly swap the pattern", "open robe for endless reply", "release an overwhelming bubble volley"),
        "finale": ("endless reply grows from robe", "reply stalls beside a blank error panel and regenerate arrow", "body crumbles into tiny square tokens"),
        "proj": (("bubble", "one homing blank chat bubble"), ("text_wall", "one wall panel of abstract horizontal text bars"), ("regen_icon", "one circular regenerate arrow"), ("token", "one compact square token"), ("clone_glitch", "one false boss copy with glitch edges, no cursor eye"), ("cursor_blink", "one bright vertical insertion caret"), ("error_box", "one blank error panel with warning icon"), ("spark", "one green-white hard pixel spark")),
        "spot": "ULEAM biblioteca: book stacks at left and right, librarian counter at top, open central tiled reading floor; big faithful OpenAI knot on the rear wall screen",
        "chaos": "books scattered at perimeter, tilted shelving, broken screen edges, green pixel glitches and ghost bubble traces; preserve visible knot and open floor",
    },
    "claude": {
        "look": "Calm wise floating figure: faithful irregular orange Claude sunburst/asterisk is its radiant head/core, #d97757 and warm cream; robes assembled from cream paper artifact panels, gentle open hands, hard pixel rays. ",
        "overdrive": "Thinking: sunburst intensifies with doubled hard orange rays, cream artifact panels unfold in a precise orbital fan, poised raised hands and a small three-dot thought bubble show predictive focus. ",
        "attacks": ("sunburst folds rays for a fan", "sunburst releases fan rays", "raise one artifact panel", "drop the artifact panel", "pause with three-dot thinking bubble", "aim rays at predicted player position", "gather a broad predictive fan", "release predictive fan with paper panels fanned out"),
        "finale": ("offer farewell on a blank cream artifact panel", "sunburst rays fold inward", "light extinguishes leaving folded cream paper"),
        "proj": (("fan_ray", "one tapered orange sunburst ray"), ("artifact", "one cream rectangular artifact panel"), ("artifact_shadow", "one hard-edged rectangular floor target marker"), ("thinking", "one cream thought bubble with exactly three orange dots"), ("lead_marker", "one orange prediction crosshair"), ("ray_heavy", "one thick orange-cream ray"), ("farewell_panel", "one unfurled blank cream farewell panel"), ("paper_fragment", "one folded paper fragment")),
        "spot": "ULEAM plaza central al atardecer: warm sunset paving, palms and benches around perimeter, low university buildings, big faithful orange Claude sunburst on a cream banner at top",
        "chaos": "benches displaced, cream artifact sheets scattered at edges, sunburst scorch patterns on paving, torn banner corners but logo intact; preserve open central space",
    },
    "gemini": {
        "look": "Crystalline four-point star figure built around the faithful Gemini concave four-point sparkle logo, blue to purple to pink in stepped pixel bands; orbiting little sparkles and faceted crystal limbs, no human face. ",
        "overdrive": "Twins: splits into exactly two distinct complete four-point star figures side by side, one blue-purple and one purple-pink, connected by a thin hard pixel energy tether; a single shared encounter silhouette. ",
        "attacks": ("gather image tile", "cast image tiles", "compress an audio ring", "release concentric audio waves", "gather video frame strip", "cast video frames", "star points draw inward", "multimodal starburst release"),
        "finale": ("twin stars re-merge", "four points collapse inward", "small compact four-point supernova"),
        "proj": (("image_tile", "one square picture tile with simple mountain pictogram"), ("audio_ring", "one hollow blue audio ring"), ("video_strip", "one strip of three empty video frames"), ("mode_image", "one mountain-in-square mode icon"), ("mode_audio", "one speaker mode icon"), ("mode_video", "one triangular play mode icon"), ("twin_spark", "one small four-point pink-blue sparkle"), ("supernova", "one compact four-point supernova")),
        "spot": "ULEAM cancha de noche con estrellas: outdoor sports court at night, perimeter fencing and benches, sparse starry sky above far building, huge faithful Gemini four-point star floor emblem near top of court",
        "chaos": "court split by twin crystalline fissures, blue and pink crystal debris at perimeter, bent fence, emblem still clear; keep central playable court open",
    },
    "cursor": {
        "look": "Dark gray and white figure: faithful 2025 Cursor hexagonal isometric cube forms the body/core, seen corner-on with vertices at top and bottom; charcoal and gray faces split into flat facets, a wide white upper facet and light-gray lower facet form an integrated wedge pointing diagonally upper-right. No media play triangle or separate pointer inside the logo. A giant separate mouse-pointer silhouette rises ABOVE the core, short trails of abstract code bars, angular hard faceted planes. Official shape reference: cursor.com/en-US/brand. ",
        "overdrive": "Agent mode: main cube-pointer figure opens its facets and commands exactly three smaller independent cube-pointer agents, short red/green diff trails, no extra assistants. ",
        "attacks": ("aim ghost autocomplete pointer", "trace ghost text path as short code bars", "wind up red deletion sweep", "release red and green diff lines", "raise pointer to call agents", "dispatch mini cursors", "charge giant replacement diff", "sweep giant pointer downward to accept diff"),
        "finale": ("body framed by red minus and green plus diff bars", "giant pointer accepts replacement", "cube-arrow dissolves into clean code squares"),
        "proj": (("ghost_tab", "one pale ghost autocomplete code-bar trail"), ("ghost_burst", "one white pixel detonation"), ("diff_remove", "one red horizontal diff bar with minus glyph"), ("diff_add", "one green horizontal diff bar with plus glyph"), ("mini_cursor", "one miniature faithful cube-pointer agent"), ("pointer", "one large white mouse pointer"), ("accept_icon", "one green checkmark accept icon"), ("code_fragment", "one gray code fragment with angle bracket glyphs")),
        "spot": "ULEAM campus computer lab at dusk/night: modern rectangular dark navy-blue room lit by rows of monitors on metal workstation benches along both sides, tucked-in office chairs, overhead cable trays, narrow rectangular dusk windows, large top-wall projector screen displaying the faithful faceted Cursor cube logo; broad open central tiled floor; no arched windows, wooden bookshelves, library desk or green board",
        "chaos": "cracked monitors show red/green diff glitches, chairs knocked over at sides, broken keyboards and torn exposed cables with sparks; preserve readable projector logo, camera and open central floor",
    },
    "supabase": {
        "look": "Stocky armored figure built from dark charcoal database table blocks with visible row divisions; faithful Supabase green #3ecf8e two-part angular lightning-bolt logo is its large chest/core, strong block arms and feet. ",
        "overdrive": "Row Level Security: rotating segmented table-block shield arcs surround the armor, one broad open wedge visibly exposes the bolt chest; one small lock icon marks the protected side. ",
        "attacks": ("lift database blocks to assemble wall", "plant table wall leaving exits", "pull one horizontal database row back", "slide row forward", "charge green lightning core", "fire realtime bolt", "raise segmented shield", "rotate shield and strike through the open wedge"),
        "finale": ("bolt core shorts while table seams separate", "table armor collapses into blocks", "empty disconnected blocks and extinguished bolt"),
        "proj": (("table_wall", "one table-block wall section with rows"), ("row_slide", "one long horizontal sliding database row"), ("realtime_bolt", "one faithful green two-part Supabase bolt"), ("shield_segment", "one curved charcoal-green table shield segment"), ("lock", "one closed padlock icon"), ("open_side", "one green open-wedge vulnerability marker"), ("table_fragment", "one broken database table block"), ("disconnect_spark", "one short-circuit green-white pixel spark")),
        "spot": "ULEAM university server room/data center: windowless industrial steel room, metal server racks with green status LEDs along walls, raised-floor access tiles and ventilation grilles, large cooling ducts overhead; faithful green two-part Supabase lightning bolt glows directly on main rear rack doors; broad clear central floor; no arched windows, wooden bookshelves, administrative desk, library or green board",
        "chaos": "racks toppled along edges, damaged cooling ducts, sparks, torn cables and green electric arcs, displaced floor panels near perimeter; preserve glowing bolt on main rack doors, camera and open central floor",
    },
}


def cell_text(cells):
    return " ".join(f"Cell {i} ({name}): {pose}." for i, (name, pose) in enumerate(cells, 1))


def make_sheets():
    sheets = []
    for kind, boss in BOSSES.items():
        master = DELIVERY / f"boss_{kind}_full.png"
        sheets.append(("A", master.name, (ROOTKIT, DEEPFAKE, PLAYER),
                       "Generate now; master approval pending Johan.",
                       STYLE + boss["look"] + "Landscape 3:2 master concept sheet. Left: one full base form. "
                       "Right: its complete overdrive composition. " + boss["overdrive"] +
                       "At far left include exactly ONE smaller full-body player copied from reference 3 "
                       "for scale: black curly hair, glasses, dark green polo, blue lanyard, jeans, brown shoes. "
                       "Player represents 88 game pixels; base boss about 1.5 player heights. Same pixel density. "
                       "References 1 and 2 are rendering style only; never copy their characters. "
                       "Ample mint space between the player, base form and overdrive group; no cropped limbs. " + NO))
        rage = tuple(zip(RAGE_NAMES, (
            "base begins overdrive", "half transformed, power gathering", "overdrive fully revealed",
            "overdrive idle first frame", "overdrive idle second frame", *boss["finale"],
        )))
        for name, cells in (("base8", BASE), ("atk8", tuple(zip(ATK_NAMES, boss["attacks"]))),
                            ("rage8", rage), ("proj8", boss["proj"])):
            is_item = name == "proj8"
            grid = GRID8.replace("8 complete poses", "8 isolated game items") if is_item else GRID8
            prompt = STYLE + boss["look"] + SAME + grid
            if name == "rage8":
                prompt += boss["overdrive"] + "All twins/clones/helpers must fit within their own cell. "
            if name == "atk8":
                prompt += "Show boss acting; no detached projectiles outside its cell. "
            if is_item:
                prompt += "Only the named item in each cell, not a full boss unless explicitly a clone/agent. "
            sheets.append(("B", f"boss_{kind}_{name}.png", (master, PLAYER),
                           "LOCKED until this master's approval; exact Task 1 cell order.",
                           prompt + cell_text(cells) + NO))
        sheets.append(("C", f"boss_{kind}_portraits3.png", (master,),
                       "LOCKED; neutral, angry, hurt in that order.",
                       STYLE + boss["look"] + SAME + "Exactly 3 dialogue busts in one row, 3:1 canvas. "
                       "Identical crop facing left; cell 1 neutral base, cell 2 angry overdrive, cell 3 hurt. "
                       "Keep logo fully visible in every bust; enlarged crisp pixels. " + NO))
        healthy = f"arenas/arena_{kind}.png"
        arena = ("2D pixel art top-down 3/4 boss arena, 16-bit SNES style, crisp square pixels, "
                 "hard stepped shading, no blur or smooth gradients. " + boss["spot"] + ". ")
        arena_end = (" Landscape 16:9, target game delivery 1672x941 using nearest-neighbor sizing. "
                     "Fully painted environment, no mint backdrop, no characters, people, bosses, player, "
                     "HUD or UI. Player reference is scale only; keep combat floor broadly open. "
                     "Logo big and readable, no signage text or product wordmarks.")
        sheets.append(("D", healthy, (master, PLAYER), "LOCKED; intact arena first.",
                       arena + "Intact campus location with clear floor and orderly perimeter. " + arena_end))
        sheets.append(("D", f"arenas/arena_{kind}_caos.png", (DELIVERY / healthy, master),
                       "LOCKED; preserve healthy arena camera, floor and architectural anchors.",
                       arena + "EXACT same framing and layout as intact reference 1, wrecked by overdrive: "
                       + boss["chaos"] + ". " + arena_end))
    sheets.append(("A", "tech_logos5.png", (), "Generate now; one clean logo per cell.",
                   STYLE.replace("Flat solid mint background (#A0EFA5), no texture, scenery or cast shadows. ",
                                 "Transparent background preferred; flat mint #A0EFA5 allowed. No texture, scenery or shadows. ")
                   + "Exactly five clean standalone real product logos in one horizontal row, 5x1 "
                   "equal square cells, centered with equal visual size and generous empty margins. "
                   "Left to right: OpenAI six-loop interlaced knot in #10a37f; Claude irregular orange "
                   "#d97757 sunburst asterisk; Gemini concave four-point star in stepped blue-purple-pink; "
                   "Cursor charcoal/gray hexagonal isometric cube with integrated light faceted wedge pointing upper-right, never a media play triangle; Supabase two-part angular green #3ecf8e bolt. "
                   "Use exact recognizable logo geometry, no bodies, props or shadows. " + NO))
    sheets.append(("D", "arenas/tech_hub.png", (PLAYER,), "LOCKED until masters approved; NO LOGOS in hub.",
                   "2D pixel art top-down 3/4 ULEAM campus courtyard as a university open-house expo. "
                   "SNES style, crisp black outlines and hard square pixels, stepped shading, no blur. "
                   "Exactly FIVE EMPTY exhibition stands/totems spaced along the upper perimeter, each "
                   "with a large completely blank inset panel for a logo drawn later in code. "
                   "Palm trees, campus facades, colorful plain bunting, benches at edges and broad "
                   "walkable center with a clear bottom entrance. Fully painted 16:9 environment, "
                   "target 1672x941 nearest-neighbor. Player reference only for architectural scale. "
                   "No characters, no people, no logos anywhere, no text, no mint backdrop, no UI."))
    return sheets


SHEETS = make_sheets()
GROUP_TITLES = {"A": "Masters and logos (generate now)", "B": "Pose/item sheets (4x2; locked)",
                "C": "Portraits (3x1; locked)", "D": "Campus arenas (16:9; locked)"}


def prompts_md():
    out = ["# TECNOLOGIA — art prompts (42 images)\n",
           "Generator: `tools/gen_prompts_tecnologia.py`.\n",
           "Design: `docs/superpowers/specs/2026-12-07-modo-tecnologia-design.md`.\n",
           "Cell order and locations: Task 1, `docs/superpowers/plans/2026-12-07-modo-tecnologia.md`.\n",
           f"Delivery root OUTSIDE git: `{DELIVERY.as_posix()}/`; all paths below are relative to it.\n",
           "Johan approves each master before production. Follow current approvals and checkpoint limits in GROKBOT_TECNOLOGIA.md.\n",
           "Real logos explicitly authorized. Deepfake approved v2 lives at boss_deepfake_full.png.\n",
           "Finale dialogue/text is drawn in code; art uses blank panels except specified functional glyphs.\n"]
    for group in GROUP_TITLES:
        out.append(f"\n## {group} — {GROUP_TITLES[group]}\n")
        for category, name, refs, note, prompt in SHEETS:
            if category != group:
                continue
            refs_text = " · ".join(f"Image {i}: `{p.as_posix()}`" for i, p in enumerate(refs, 1)) or "No references required."
            out.append(f"\n### `{name}`\n- {refs_text}\n- {note}\n```text\n{prompt}\n```\n")
    return "".join(out)


def grokbot_md():
    lines = ["# GROKBOT / CODEX — TECNOLOGIA (42 images)", "",
             "Prompts: `referencias_animacion/PROMPTS_TECNOLOGIA.md`.",
             "Generator: `tools/gen_prompts_tecnologia.py` (never overwrites an existing checklist).", "",
             "## Rules",
             "- One image per generation; attach listed references in order; use the full prompt.",
             "- Generate masters and logos first; then follow Johan's approvals and checkpoint limits recorded below.",
             "- A saved image is not approved. Never generate other sheets before master approval.",
             f"- Delivery root outside git: `{DELIVERY.as_posix()}/`; arenas go in its arenas/ subfolder.",
             "- Sprites: flat #A0EFA5 mint; SNES pixels; same player scale and density.",
             "- Real logos must be faithful. No extra text except explicitly requested functional glyphs.",
             "- Sheets: left to right then top to bottom; cell names are metadata, never painted.",
             "- Arenas: fully painted 16:9 without characters; healthy first, chaos preserves anchors.",
             "- Hub alone has exactly five EMPTY stands and NO logos (code adds them).",
             "- Mark [x] only when saved, [!] with failure note; approval is recorded separately.",
             "- Do not modify game code/assets or commit from this art workflow.", "", "## Progress"]
    for group, title in GROUP_TITLES.items():
        lines += ["", f"### {group} — {title}"]
        lines += [f"- [ ] `{name}` — {note}" for cat, name, refs, note, prompt in SHEETS if cat == group]
    lines += ["", "## Master approvals"]
    lines += [f"- {kind}: pending Johan." for kind in ORDER]
    lines += ["", "## Notes", "Deepfake style reference: approved v2 promoted to boss_deepfake_full.png.", ""]
    return "\n".join(lines)


def main():
    assert len(SHEETS) == 42 and len({s[1] for s in SHEETS}) == 42
    assert all(len(boss["proj"]) == len(boss["attacks"]) == 8 for boss in BOSSES.values())
    REF.mkdir(parents=True, exist_ok=True)
    (REF / "PROMPTS_TECNOLOGIA.md").write_text(prompts_md(), encoding="utf-8", newline="\n")
    checklist = REF / "GROKBOT_TECNOLOGIA.md"
    if not checklist.exists():
        checklist.write_text(grokbot_md(), encoding="utf-8", newline="\n")
    print(f"ok: {len(SHEETS)} briefs; existing checklist preserved with its approvals/checkpoint limits")


if __name__ == "__main__":
    main()
