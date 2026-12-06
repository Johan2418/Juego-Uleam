# Boss ROOTKIT Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add story boss 3, ROOTKIT (a plant whose real core lives under the greenhouse soil), with the depth of MEMORY LEAK and PHISHING: 3 phases, a hidden core revealed by watering, infected crop beds, its own finale (soil cross-section, root chase, tug-of-war, no Sudo), story integration in `invernadero`, music and a bot test.

**Architecture:** A new boss pair, `scripts/combat/boss_rootkit.gd` (AI, state machine, attacks, finale) and `scripts/combat/boss_rootkit_fx.gd` (Body, Core, Bed, Hose, projectiles, soil cross-section), mirrors `boss_phishing.gd` / `boss_phishing_fx.gd` and plugs into the arena, HUD, sprite loader and the per-room `ROOM_BOSS` table of `fcvt_interior.gd` the same way PHISHING does. Art is cut by a new slicer based on `tools/slice_phishing_sheets.py`.

**Tech Stack:** Godot 4.6.2 (GDScript), Python 3 + Pillow + numpy (no scipy) for the slicer and the music, bot tests as scenes in `ztest/`.

**Spec:** `docs/superpowers/specs/2026-12-04-boss-rootkit-design.md`

## Global Constraints

- Godot 4.6.2. Console binary: `C:/Users/leopo/Downloads/Godot_v4.6.2-stable_win64.exe/Godot_v4.6.2-stable_win64_console.exe`.
- Bot command: `"<console binary>" --path . res://ztest/rootkit_test.tscn` (add `-- frames` to dump JPGs). Do NOT use `--fixed-fps`.
- New scripts: **no `class_name`**; load with `const X := preload("res://...")`.
- Python tools must not depend on scipy.
- No text, logos or brand marks in art; the boss name on screen is `ROOTKIT`.
- The finale never kills: chase and tug-of-war failures leave at least 1 HP.
- The finale has NO Sudo: do not use `_clash`, the press-help QTE, `SudoAlly`, `Astro` or `AstraOrb`. Sudo's help (H/LT) works in phases 1–3 and is blocked during `final`.
- Sprout takes 25 % damage; the exposed core takes 100 %.
- Water tank: one shared hose; tank drains from full to empty in about 12 s of spraying and refills on its own; holding the hose replaces the special (K) with the water jet, other actions unchanged.
- Leak and Phishing must not change: `ztest/leak_test.tscn` 31/31, `ztest/phishing_test.tscn` 105/105, `ztest/story_test.tscn` 26 tests 0 failures, `ztest/fcvt_interior_test.tscn` 24 tests 0 failures.
- Backups before editing `boss_arena.gd`, `fcvt_interior.gd`, `boss_hud.gd`, `player.gd`, `class_controller.gd`: copy to `Claude outputs/rootkit_backup_2026-12-04/`.
- Branch `boss-rootkit` (worktree `C:/Users/leopo/Documents/Juegos/Godot/prototipo_wt/boss-rootkit`); conventional commits, no AI attribution lines, no push.
- Source sheets are NOT in git: read them from `C:/Users/leopo/Documents/Juegos/Godot/prototipo/referencias_animacion/_entregas_runway` (`bosses/`, `arenas/`). Commit the cut assets and their `.import` files; commit `.uid` files of new scripts.

## Review Focus

1. **Lost core**: the player never waters and only hits the sprout. Expect: the fight still progresses (25 % damage), and the core is exposed by some attacks' recovery windows.
2. **Hose in co-op**: both players try to grab the hose, or the holder goes down (KO). Expect: one holder at a time; a KO or roll out of range drops it and the other can pick it up.
3. **Watering an infected bed under the core**: one jet covers both. Expect: the bed is cleaned AND the core is exposed.
4. **Losing the tug-of-war repeatedly**: Expect: restarts from the middle each time, HP never below 1, no soft-lock.
5. **Retry and Esc reset**: lose in phase 3 or press Esc during the chase. Expect: all beds healthy, tank full, hose back at the tank, normal backdrop, special restored to the class technique, camera and time scale normal.

---

### Task 1: Slice the sheets into game assets

**Files:**
- Create: `tools/slice_rootkit_sheets.py`
- Output: `assets/sprites/bosses/rootkit/*.png`, `assets/sprites/portraits/rootkit_<neutral|angry|hurt>.png`, `assets/sprites/arenas/arena_rootkit.png`, `arena_rootkit_caos.png`, `arena_rootkit_corte.png`

**Interfaces:**
- Consumes: the helpers `slice_phishing_sheets.py` uses (`bg_mask`, `cells`, `shrink`, `clean_halo`).
- Produces (loaded through `Spr.tex("boss_rootkit_" + name)`; the pose order MUST follow the cell order in `tools/gen_prompts_rootkit.py`; if a sheet differs, keep these names and map them to the right cells, and report it):
  - `base8` → `sprout_idle_0, sprout_idle_1, sprout_rise_0, sprout_sink_0, sprout_peek_0, sprout_hurt_0, sprout_dazed_0, sprout_wilt_0`
  - `core8` → `core_idle_0, core_idle_1, core_exposed_0, core_dazed_0, core_hurt_0, core_burrow_0, core_flee_0, core_flee_1`
  - `atk8` → `wind_0, whip_0, lash_0, seed_0, spore_0, root_0, slam_0, drain_0`
  - `morph8` (as generated: growth, bloom, wither, uprooted) → `grow_0, grow_1, bloom_0, bloom_1, bloom_big_0, wither_0, wither_1, uprooted_0`
  - `root8` (extra sheet, phase-3 ROOT form, drawn about 2x the sprout) → `root_idle_0, root_idle_1, root_burst_0, root_roar_0, root_slam_0, root_drain_0, root_hurt_0, root_dazed_0`
  - Items: `beds8` → `bed_lettuce, bed_tomato, bed_lettuce_inf, bed_tomato_inf, turret_tomato, spore_lettuce, bed_clean_fx, bed_dead`; `proj8` → `p_seed, p_tomato, p_spore, p_glass, p_sap, p_water, p_splash, p_root_tip`; `props8` → `tank_full, tank_empty, hose, crack, root_glow, main_root, root_grip, roots_close`.
  - Arenas resized to 1672×941 (nearest). Portraits cut 3×1.

- [ ] **Step 1:** `verify()` asserts all 40 poses, 24 items, 3 portraits, 3 arenas exist, arenas are 1672×941, cut PNG corners have alpha 0; exits non-zero listing missing files.
- [ ] **Step 2:** `python tools/slice_rootkit_sheets.py --verify-only` → FAIL, 70 missing.
- [ ] **Step 3:** Implement with `POSE_SHEETS`, `ITEM_SHEETS`, `PORTRAITS`, `ARENAS` tables.
- [ ] **Step 4:** Run it → `verify: 70/70 ok`; contact sheet `Claude outputs/rootkit_cortes.png`, look at it.
- [ ] **Step 5:** Commit → `feat(rootkit): slice boss sheets into game assets`.

### Task 2: Register the boss and fight a skeleton

**Files:**
- Create: `scripts/combat/boss_rootkit.gd`, `scripts/combat/boss_rootkit_fx.gd`, `ztest/rootkit_test.gd`, `ztest/rootkit_test.tscn`
- Modify: `boss_arena.gd` (`BOSSES`, `ACCENT`, `MUSIC_INTRO` (0.0 until Task 9), `CRIT_RADIUS`, `TIPS`, `_end_keys`), `boss_arena_fx.gd` (`FLOOR_FRAC`, `AMBIENT`), `boss_sprites.gd` (`DIR_ROOTKIT`), `boss_hud.gd` (`make` + `class Rootkit extends Base`). Add `"rootkit"` everywhere `"phishing"` was added in commit 35b5eb5.

**Interfaces:**
- Produces (`boss_rootkit.gd`, `extends CharacterBody2D`):
  - Signals: `hp_changed, phase_changed, stunned, staggered, intro_finished, defeated`.
  - `const MAX_HP := 130`, `const PHASE_AT := [0.66, 0.33]`, `const SPROUT_MULT := 0.25`.
  - Vars: `hp, phase, state` (`intro|idle|attack|burrowed|exposed|transition|dazed|stunned|paused|final|dead`), `arena_rect, player, body, core, beds: Array, tank, hose, final_victory: bool`.
  - Same method names as PHISHING: `set_player, start_intro, begin_fight, pause_ai, take_hit(amount, from), hurt_player, start_attack(pick), debug_next_phase, music_variant, accent() -> Color, phase_title(i) -> String` (`USER`, `ADMIN`, `ROOT`).
- Arena row: `"rootkit": {script, name: "ROOTKIT", title: ["USER","ADMIN","ROOT"], win, floor: "invernadero"}`, accent `Color("7be35a")`, title card `["> ALERTA: ROOTKIT", "Lo que no ves es lo que manda", "Agropecuaria · Invernadero"]`.

- [ ] **Step 1:** Bot skeleton copying `phishing_test.gd` helpers; checks: arena loads `boss_kind = "rootkit"`; `state == "idle"` after intro; HUD is `Rootkit`; `phase_title(2) == "ROOT"`; a hit on the sprout lowers `hp` by `ceil(10 * 0.25)`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement rows and skeleton (sprout idle with `sprout_idle_0/1`, one whip attack, `_check_phase`, `_die`).
- [ ] **Step 4:** Run → PASS; leak 31/31, phishing 105/105.
- [ ] **Step 5:** Commit → `feat(rootkit): register boss, skeleton AI and bot test`.

### Task 3: Phase 1 — the hidden core and the sprout

**Files:** Modify `boss_rootkit.gd`, `boss_rootkit_fx.gd`, `ztest/rootkit_test.gd`.

**Interfaces:**
- Produces: `class Core` (fx): `pos: Vector2`, `exposed: bool`, `expose(t: float)`, `burrow_to(bed_index: int)`, draws nothing while buried except the **soil tell** (`crack` sprites trembling along its path, the bed it is under "breathes": scale pulse). `class Bed` (fx, 6 instances at the arena positions of the room's beds, 3 per side of the central path): `kind` (`lettuce|tomato`), `infected: bool`, `hp: int`, `clean()`.
- Boss: `core_bed: int`, `move_core()` every 4–7 s; sprout surfaces at `core_bed`, attacks, sinks. Attacks: `_atk_whip`, `_atk_seeds` (fan of `p_seed`), `_atk_ambush` (soil rises under a player for 0.7 s warning, then the sprout bursts up).
- `take_hit`: on the sprout → `SPROUT_MULT`; on the exposed core → full. Some attacks (`ambush`, `whip`) end with `core.expose(1.5)` (Review Focus 1).
- First burrow → one system line, skippable: `"Lo que ves no es todo: riega la tierra para ver qué hay debajo."`

- [ ] **Step 1:** Bot checks: 6 beds exist; the core moves between beds within 8 s; a hit on the sprout deals 25 %; `core.expose(2)` then a hit deals 100 %; after `ambush` the core is exposed; every attack in `POOL[1]` returns to `idle` within 6 s.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS + leak/phishing green.
- [ ] **Step 5:** Commit → `feat(rootkit): hidden core, sprout and phase 1 attacks`.

### Task 4: The hose and the water tank

**Files:** Modify `boss_rootkit.gd`, `boss_rootkit_fx.gd`, `boss_hud.gd` (`Rootkit._mech`), `scripts/player.gd` and/or `class_controller.gd` (only a minimal hook to override the special), `ztest/rootkit_test.gd`.

**Interfaces:**
- Produces: `class Tank` (fx, at the bottom-right like the room): `water: float` (0..1), `DRAIN_PER_S := 1.0 / 12.0`, `REFILL_PER_S := 1.0 / 8.0` when not spraying. `class Hose` (fx): `holder` (player or null), `grab(p)`, `drop()`, `MAX_LEN := 520.0` px from the tank (drawn as a stretched hose); out of range → `drop()`.
- Player hook: `special_override: Callable` (empty = class technique). While holding, K sprays a short cone (`p_water`, 140 px, 50°) while `water > 0`.
- Water effects: on soil → `root_glow` along the core's path for 3 s; on the core's bed → `core.expose(3.0)` + state `dazed`; on an infected bed → `clean()` (Review Focus 3: both in one jet).
- HUD `_mech`: phase box, tank level bar, 6 bed icons (healthy/infected).

- [ ] **Step 1:** Bot checks: interacting at the tank makes the player `hose.holder`; spraying lowers `water` and it refills after; spraying the core's bed exposes the core; spraying past `MAX_LEN` drops the hose; co-op: player 2 cannot grab while player 1 holds; KO of the holder drops it (Review Focus 2); after `drop()` the special is the class technique again.
- [ ] **Step 2:** FAIL. **Step 3:** Implement (backups first). **Step 4:** PASS + all other bots green.
- [ ] **Step 5:** Commit → `feat(rootkit): water tank, hose and root reveal`.

### Task 5: Phase 2 — ADMIN infects the beds

**Files:** Modify `boss_rootkit.gd`, `boss_rootkit_fx.gd`, `ztest/rootkit_test.gd`.

**Interfaces:**
- 1→2 transition: `grow_0` → `grow_1` → `bloom_0` → `bloom_1` + phase rain; phase-2 idle uses `bloom_big_0` with code sway.
- Boss: `infect(bed_index)`; up to 2 infected beds at once in phase 2. Infected tomato → `turret_tomato`, fires `p_tomato` at the nearest player every 2.2 s. Infected lettuce → `spore_lettuce`, leaves a `p_spore` zone (players' `speed_mult` × 0.8 while inside, its own multiplier like `water_mult`).
- Beds clean by water (Task 4) or by hits (`hp := 6`).
- New attack `_atk_root_sweep`: roots cross the central path (warning lane, then a sweep that a roll avoids).

- [ ] **Step 1:** Bot checks: after `debug_next_phase()` at most 2 beds are infected within 10 s; an infected tomato fires; standing in spores slows to 80 % and leaving restores it; 6 hits clean a bed; `POOL[2]` attacks return to `idle`.
- [ ] **Step 2–4:** FAIL → implement → PASS.
- [ ] **Step 5:** Commit → `feat(rootkit): admin phase infects the crop beds`.

### Task 6: Phase 3 — ROOT takes the greenhouse

**Files:** Modify `boss_rootkit.gd`, `boss_rootkit_fx.gd`, `ztest/rootkit_test.gd`.

**Interfaces:**
- 2→3 transition: `root_burst_0` (gravel flying) → `root_roar_0`, backdrop swaps to `arena_rootkit_caos`, idle `root_idle_0/1`; attacks use `root_slam_0` and `root_drain_0`, hurt `root_hurt_0`, dazed `root_dazed_0`.
- Up to 4 infected beds. Attacks: `_atk_root_line` (giant roots erupt along a telegraphed line), `_atk_glass_rain` (`p_glass` falls on shadows), `_atk_drain` (the boss heals 2 HP per infected bed per second for 3 s; cleaning a bed during it interrupts it).
- The core shows more often (exposed after every second attack) but is shielded while 3+ beds are infected (hits on it bounce).

- [ ] **Step 1:** Bot checks: after two `debug_next_phase()` the backdrop is `_caos`; `drain` heals only while beds are infected and stops when they are cleaned; the core ignores hits while 3+ beds are infected; after a loss and retry everything is reset (Review Focus 5: beds healthy, tank full, hose at the tank, normal backdrop, special restored).
- [ ] **Step 2–4:** FAIL → implement → PASS.
- [ ] **Step 5:** Commit → `feat(rootkit): root phase takes the greenhouse`.

### Task 7: The finale — uprooting (no Sudo)

**Files:** Modify `boss_rootkit.gd`, `boss_rootkit_fx.gd`, `ztest/rootkit_test.gd`.

**Interfaces:**
- Produces: `class SoilSection` (fx, full-screen world layer like PHISHING's `WhaleInterior`, backdrop `arena_rootkit_corte.png`, loaded in `_ready`): a top-down tunnel course; the core (`core_flee_0/1`) runs ahead toward `main_root`; obstacles `roots_close` (timed gates) and `p_sap` pools (1 damage, clamped at 1 HP). `restart_chase()`.
- `class TugOfWar` (fx): `bar: float` (−1 boss … +1 player, starts 0), rhythm QTE beats via `Epic.qte(arena, "timing", "attack", "¡ARRÁNCALO!", ...)`; hit = +0.18, miss = −0.12, boss pull −0.05/s. Reaching −1 → player knocked back, bar to 0, restart (Review Focus 4). Reaching +1 → win. Co-op: both players' hits add.
- Trigger: in phase 3 a lethal hit sets `hp = 1`, `state = "final"`, the boss sinks, camera drops into `SoilSection`. Chase end → `TugOfWar` → win: camera rises, the whole plant `uprooted_0` drawn large leaves the ground, then `wither_0` → `wither_1`, leaves burst → system line `"Integridad del sistema restaurada."` → `final_victory = true` → `music_final("win")` → `_die()`.
- `call_sudo` blocked during `final` (reuse the guard PHISHING added in `sudo_help.gd`; add `"rootkit"` if it is boss-specific).

- [ ] **Step 1:** Bot checks: lethal hit in phase 3 → `hp == 1`, `state == "final"`, `SoilSection` exists; the player's HP never drops below 1 in the chase; the core escaping calls `restart_chase()`; with `EpicAuto.v = -1` the tug bar reaches −1 and restarts at 0 without HP loss below 1; with `EpicAuto.v = 1` the boss emits `defeated` and `final_victory == true`; no `SudoAlly` node exists at any point; Esc during the chase returns cleanly and the next attempt starts at phase 1 (Review Focus 5).
- [ ] **Step 2–4:** FAIL → implement → PASS + all other bots green.
- [ ] **Step 5:** Commit → `feat(rootkit): uprooting finale`.

### Task 8: Story integration in the greenhouse

**Files:** Modify `scripts/story/fcvt_interior.gd` (`ROOM_BOSS` table), `scripts/combat/boss_arena.gd` (`_story_victory_rootkit`), `ztest/rootkit_test.gd`.

**Interfaces:**
- `ROOM_BOSS["invernadero"] = {kind: "rootkit", anchor: <center of the "Entre camas" zone, tile (16, 11)>, trigger_radius: 110, return_row: <row below the beds, 18.5>, name: "ROOTKIT", win_msg: "ROOTKIT derrotado", intro: [system line(s)], rematch: [...], marker: glowing cracks + a strange sprout in a bed}`; same fields PHISHING's entry uses.
- `_story_victory_rootkit()` saves only `rootkit_beaten`, shows the system line, `entry = "rootkit_win"`, returns to `invernadero`. No Sudo lines.

- [ ] **Step 1:** Bot checks: in story mode the trigger in `invernadero` loads `boss_kind == "rootkit"`; victory saves `rootkit_beaten` and leaves `sudo_beaten`, `leak_beaten`, `phishing_beaten` untouched; return to `invernadero`; no retrigger after victory; rematch prompt works; Esc returns to `invernadero`; the bot saves and restores the player's story data.
- [ ] **Step 2–4:** FAIL → implement (backup) → PASS; story 26/26, fcvt_interior 24/24, leak 31/31, phishing 105/105.
- [ ] **Step 5:** Commit → `feat(rootkit): story encounter in the greenhouse`.

### Task 9: Music

**Files:** Create `tools/rootkit_music.py`; output `assets/audio/bosses/rootkit_{p1,p2,p3,final1,final2,win,roar}.ogg` (+ `.import`); modify `boss_arena.gd` `MUSIC_INTRO["rootkit"]`, `ztest/rootkit_test.gd`.

- Same engine and approach as `tools/phishing_music.py`; original music, no copied melodies. p1: organic, curious, plucked strings and wooden percussion, something growing underneath; p2: the same theme in a mechanical/infected groove (botnet pulse); p3: heavy, rooted, low drones and cracking; final1: the chase (driving, fast); final2: the tug-of-war (rhythmic, every beat a pull, rising); win: short sting; roar: a deep creaking/rumbling growl. Seamless loops; loudness in line with the phishing tracks.
- [ ] **Step 1:** Bot check that every part the code requests (`p1, p2, p3, final1, final2, win`) resolves to a stream and p1 loops from `MUSIC_INTRO`.
- [ ] **Step 2–4:** FAIL → implement → PASS.
- [ ] **Step 5:** Commit → `feat(rootkit): original boss music and roar`.

### Task 10: Full run, video and docs

**Files:** Create `ztest/rootkit_video.gd/.tscn` (like `phishing_video`); modify `CONTEXTO_PROYECTO.md`, `referencias_animacion/GUIA_BOSSES.md` ("Historia 3. ROOTKIT").

- [ ] **Step 1:** All bots on the final tree: rootkit n/n, phishing 105/105, leak 31/31, story 26/0, fcvt_interior 24/0.
- [ ] **Step 2:** Video with game audio (`--write-movie`) `Claude outputs/rootkit_combate.mp4`: trigger in the greenhouse, 3 phases, watering, infected beds, the soil section chase, the tug-of-war, the uprooting and the return.
- [ ] **Step 3:** Docs in their existing Spanish style.
- [ ] **Step 4:** Commit → `docs(rootkit): document story boss 3`. No push, no PR (the coordinator does them after Johan confirms).
