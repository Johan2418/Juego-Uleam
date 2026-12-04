# Boss PHISHING Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add story boss 2, PHISHING (deep-sea anglerfish in `lab_bio`), with the same depth as MEMORY LEAK: 3 phases, fake lures, aquariums as counter-mechanic, a finale inside the whale, story integration and a bot test.

**Architecture:** A new boss pair, `scripts/combat/boss_phishing.gd` (AI, state machine, attacks, finale) and `scripts/combat/boss_phishing_fx.gd` (Body, props, projectiles, lures, darkness, whale interior), mirrors `boss_leak.gd` / `boss_leak_fx.gd` and plugs into the existing arena, HUD, sprite loader and FCVT interior through the same tables the leak uses. Art is cut from the approved sheets by a new slicer that reuses `slice_sudo_sheets.py` helpers.

**Tech Stack:** Godot 4.6.2 (GDScript), Python 3 + Pillow for the slicer (no scipy), bot tests as scenes in `ztest/`.

**Spec:** `docs/superpowers/specs/2026-12-03-boss-phishing-design.md`

## Global Constraints

- Godot 4.6.2. Console binary: `C:/Users/leopo/Downloads/Godot_v4.6.2-stable_win64.exe/Godot_v4.6.2-stable_win64_console.exe`.
- Bot command: `"<console binary>" --path . res://ztest/phishing_test.tscn` (add `-- frames` to dump JPGs). Do NOT use `--fixed-fps` (attack cooldowns use real time).
- New scripts referenced by others: **no `class_name`**; load them with `const X := preload("res://...")`.
- Python tools must not depend on scipy (the PC has none).
- No text, logos or brand marks in art; the boss name on screen is `PHISHING`.
- Story finale never kills the player: failures leave at least 1 HP (same rule as the leak).
- Hooked by a fake lure never kills from full HP.
- Water in phase 2+: player speed −15 %.
- Aquarium recharge: 12 s.
- Phase 3 darkness must always show: every player, the lure, and every incoming attack warning.
- Inflated (whale) sprites are drawn at 2× with nearest filtering (`whale8` was generated at normal size).
- Leak behavior must not change: `ztest/leak_test.tscn` must still give 31/31.
- Backups before editing big shared files (`boss_arena.gd`, `fcvt_interior.gd`, `boss_hud.gd`): copy to `Claude outputs/phishing_backup_2026-12-03/`.
- Work on branch `boss-phishing`; conventional commits, no AI attribution lines.
- The source sheets are NOT in git (`referencias_animacion/**/*.png` is ignored). The slicer takes `--src <dir>` and, in a worktree, must read them from `C:/Users/leopo/Documents/Juegos/Godot/prototipo/referencias_animacion/_entregas_runway` (subfolders `bosses/` and `arenas/`). The cut assets in `assets/` ARE committed.
- Godot generates `.import` / `.uid` files on first import: commit the `.import` files of the new assets, as the repo's `.gitignore` expects.

## Review Focus

1. **Co-op hook**: both players can be hooked at once; a partner's hit cuts the other's line. Expect: each hook resolves independently, no player stuck in the hooked state.
2. **Hook from low HP**: hooked with 1 HP and the QTE fails. Expect: follows the normal damage rule outside the finale (may die), but from full HP the player always survives.
3. **Light while standing on a fake**: an aquarium lights the room while a player is touching a fake lure. Expect: the fake dissolves without hooking.
4. **Sudo help while hooked or swallowed**: pressing H/LT then. Expect: blocked while `final`; allowed while hooked outside the finale, and it does not break the hook state.
5. **Retry and Esc reset**: lose in phase 3 or press Esc while swallowed, then fight again. Expect: no flood, no darkness, no leftover lures, full lights on the new attempt.

---

### Task 1: Slice the sheets into game assets

**Files:**
- Create: `tools/slice_phishing_sheets.py`
- Output: `assets/sprites/bosses/phishing/*.png`, `assets/sprites/portraits/phishing_<neutral|angry|hurt>.png`, `assets/sprites/arenas/arena_phishing.png`, `arena_phishing_caos.png`, `arena_phishing_whale.png`

**Interfaces:**
- Consumes: `slice_sudo_sheets.bg_mask`, `cells(fg, 4, 2, min_area)`, `shrink`, `clean_halo` (as `slice_leak_sheets.py` uses them).
- Produces (names every later task loads through `Spr.tex("boss_phishing_" + name)`):
  - Poses (`STAND_H = 178`, feet anchored bottom-center, facing LEFT as drawn): `base8` → `idle_0, idle_1, swim_0, swim_1, hide_0, peek_0, hurt_0, dazed_0`; `atk8` → `wind_0, bite_0, snap_0, lure_0, cast_0, spit_0, spear_0, ram_0`; `whale8` → `whale_idle_0, whale_swim_0, whale_inhale_0, whale_gulp_0, whale_tail_0, whale_full_0, whale_spit_0, whale_hurt_0`; `morph8` → `morph_bump_0, morph_burst_0, morph_shake_0, morph_inf1_0, morph_inf2_0, morph_roar_0, morph_dark_0, dead_0`.
  - Items: `lures8` → `heart_real, heart_fake, orb_real, orb_fake, help_fake, hook_shadow, line_bobber, fake_rot`; `proj8` → `p_harpoon, p_bubble, p_bubbles, p_wave, p_splash, p_glass_s, p_glass_l, p_jaws`; `props8` → `aquarium_on, aquarium_off, fishswarm, tank, tank_broken, organ, organ_cracked, acid`.
  - Arenas copied as-is; `arena_phishing_caos.png` resized to 1672×941 (nearest).
  - Portraits cut 3×1; crop the hooks below the straight cut.

- [ ] **Step 1: Write the check** — at the end of the script, `verify()` asserts that all 32 pose files, 24 item files, 3 portraits and 3 arenas exist, that every arena is 1672×941, and that the corner pixel of every cut PNG has alpha 0. It exits non-zero listing the missing ones.
- [ ] **Step 2: Run it before implementing** — `python tools/slice_phishing_sheets.py --verify-only`. Expected: FAIL listing 62 missing files.
- [ ] **Step 3: Implement the slicer** with the tables above (`POSE_SHEETS`, `ITEM_SHEETS`, `PORTRAITS`, `ARENAS`). Remove the near-mouth bubbles from poses: drop connected components smaller than 2 % of the cell's largest component.
- [ ] **Step 4: Run it** — `python tools/slice_phishing_sheets.py`. Expected: `verify: 62/62 ok`. Make a contact sheet `Claude outputs/phishing_cortes.png` (all cuts on a grid) and look at it.
- [ ] **Step 5: Commit** — `git add tools/slice_phishing_sheets.py assets/sprites/bosses/phishing assets/sprites/portraits/phishing_* assets/sprites/arenas/arena_phishing*` → `feat(phishing): slice boss sheets into game assets`.

### Task 2: Register the boss and fight a skeleton

**Files:**
- Create: `scripts/combat/boss_phishing.gd`, `scripts/combat/boss_phishing_fx.gd`, `ztest/phishing_test.gd`, `ztest/phishing_test.tscn`
- Modify: `scripts/combat/boss_arena.gd` (`BOSSES` :25-96, `ACCENT` :18, `MUSIC_INTRO` :108, `CRIT_RADIUS` :649, `TIPS` :828, `_end_keys` :921), `scripts/combat/boss_arena_fx.gd` (`FLOOR_FRAC` :12, `AMBIENT` :31), `scripts/combat/boss_sprites.gd` (`DIR_PHISHING` next to `DIR_LEAK` :16 and its branch :42), `scripts/combat/boss_hud.gd` (`make` :15 and a new `class Phishing extends Base`)

**Interfaces:**
- Produces (`boss_phishing.gd`, `extends CharacterBody2D`, no `class_name`):
  - Signals: `hp_changed, phase_changed, stunned, staggered, intro_finished, defeated`.
  - `const MAX_HP := 120`, `const PHASE_AT := [0.66, 0.33]`.
  - Vars: `hp: int`, `phase: int`, `state: String` (`intro|idle|attack|hidden|transition|dazed|stunned|paused|final|dead`), `arena_rect: Rect2`, `player`, `body`, `aquariums: Array`, `water_level: float` (0..1), `dark: bool`, `final_victory: bool`.
  - Methods with the leak's names and signatures: `set_player(p)`, `start_intro(skip: bool)`, `begin_fight()`, `pause_ai()`, `take_hit(amount: int, from: Vector2)`, `hurt_player(amount: int, from: Vector2, unblockable := false)`, `start_attack(pick: String)`, `debug_next_phase()`, `music_variant(part: String)`, `accent() -> Color`, `phase_title(i: int) -> String` (returns `PHISHING`, `SPEAR PHISHING`, `WHALING`).
  - `boss_phishing_fx.gd`: `class Body` with `act(d := 0.3)`, `windup(d := 0.35)`, `atk_phase() -> String`, `recover(d)`, `hurt_wobble()`, `_sprite_name() -> String`, `scale_mult: float` (1.0, or 2.0 when inflated).
- Arena row: `"phishing": {script, name: "PHISHING", title: ["PHISHING", "SPEAR PHISHING", "WHALING"], win, floor: "lab"}`, accent `Color("4fe3f0")`.

- [ ] **Step 1: Write the bot skeleton** — `phishing_test.gd` copies the leak bot helpers (`_check`, `_wait`, `_wait_scene`, `_wait_state`, `_god`, `_finish`). First checks: arena loads with `boss_kind = "phishing"`; `boss.state == "idle"` after the intro; the HUD is `Phishing`; `boss.phase_title(2) == "WHALING"`; `take_hit(10, ...)` lowers `hp` by 10.
- [ ] **Step 2: Run** — expected FAIL (script missing).
- [ ] **Step 3: Implement the registration rows and the skeleton** — idle float with `idle_0/idle_1`, a single bite attack, `take_hit` with `_check_phase()`, `_die()` emits `defeated`. HUD `Phishing` with `_theme()` (accent and phase names) only; `_mech` comes in Task 5.
- [ ] **Step 4: Run** — bot checks pass; `ztest/leak_test.tscn` still 31/31.
- [ ] **Step 5: Commit** — `feat(phishing): register boss, skeleton AI and bot test`.

### Task 3: Phases 1–2 — tank, attacks, flooding

**Files:** Modify `boss_phishing.gd`, `boss_phishing_fx.gd`, `ztest/phishing_test.gd`.

**Interfaces:**
- Produces: `class Tank` (fx, prop at arena center, `broken: bool`), attacks `_atk_<name>(tok)` for `bite, peek_bite, bubbles, cast, spear, ram`, `POOL := {1: [...], 2: [...], 3: [...]}`, `ATK_POSE` like the leak, `_wait(t, tok) -> bool` token cancellation.
- Phase 1: state `hidden` inside the tank (only the lure is drawn above `hide_0`); emerges with `peek_0` → `peek_bite`; damage only while emerged (`take_hit` returns early while `hidden`).
- 1→2 transition: `morph_bump_0` ×2 → `morph_burst_0` + `p_glass_*` + `tank.broken = true` + phase lluvia; `water_level` rises to 1.0 over 20 s; players get `speed *= 0.85` while `water_level > 0.3`.
- Spear: red reticle on the player for 0.6 s, then `p_harpoon` at high speed along the locked line.

- [ ] **Step 1: Bot checks** — boss starts `hidden`; a hit while hidden does not lower `hp`; `start_attack("peek_bite")` ends with the boss emerged; every attack in `POOL[1] + POOL[2]` runs and returns to `idle` within 6 s; after `debug_next_phase()` `tank.broken == true`; after 20 s `water_level >= 0.99` and the player's speed is 85 % of base.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS; leak bot 31/31.
- [ ] **Step 5: Commit** — `feat(phishing): tank phase, attacks and flooding`.

### Task 4: Lures (real and fake) and the hook

**Files:** Modify `boss_phishing.gd`, `boss_phishing_fx.gd`, `ztest/phishing_test.gd`.

**Interfaces:**
- Produces: `class Lure` (fx, group `phishing_lure`): `kind: String` (`heart|orb|help`), `fake: bool`, `expose()` (fake → plays `fake_rot`, frees), `collect(p)`. Boss: `spawn_lures(n_fake: int, n_real: int)`, `hook(p)`, `cut_hook(p)`, `hooked: Dictionary` (player → line node).
- Tell: fake flickers irregularly (on/off 0.08–0.3 s random) and draws `hook_shadow` under it; the fishing line and hook from `lures8` are NOT drawn (spec anti-goal: not obvious).
- The first lure of the fight triggers a one-line Sudo hint (dialogue, 1 line, skippable).
- Hooked: line from player to mouth; pull 140 px/s toward the boss; `Epic.qte(arena, "mash", "attack", "¡CORTA EL HILO!", {limit: 2.2})`. Fail → `bite` for 3 damage, clamped so a player at full HP survives. A partner's attack on the line calls `cut_hook(p)`.
- Real lures heal 2 HP (heart) or add 25 % ultimate (orb) like normal pickups.

- [ ] **Step 1: Bot checks** — `spawn_lures(1, 1)` creates 2 nodes in `phishing_lure` with exactly one `fake`; collecting the fake puts the player in `hooked`; with `EpicAuto.v = 1` the hook is cut and `hp` unchanged; with `EpicAuto.v = -1` the player at full HP ends with `hp > 0`; collecting the real heart raises HP by 2; in co-op, a hit from player 2 on player 1's line frees player 1; both players hooked at once resolve independently (Review Focus 1); `call_sudo` while hooked does not clear `hooked` (Review Focus 4).
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** — `feat(phishing): fake lures and hook mechanic`.

### Task 5: Aquariums — light, exposure and dazzle

**Files:** Modify `boss_phishing.gd`, `boss_phishing_fx.gd`, `boss_hud.gd` (`Phishing._mech`), `ztest/phishing_test.gd`.

**Interfaces:**
- Produces: `class Aquarium` (fx, 2 instances at the back corners of the floor): `RELOAD := 12.0`, `charge: float`, `take_hit(...)` → if charged: spawns `fishswarm`, calls `boss.light_up(4.0)`, swaps to `aquarium_off`. Boss: `light_up(t: float)`, `lit: bool`, state `dazed` (sprite `dazed_0`, takes ×1.5 damage) for 3.0 s if the boss is inside the lit room.
- `light_up` exposes every fake lure (`expose()`), including one a player is touching (Review Focus 3).
- HUD `_mech`: phase box, two aquarium charge bars, water level bar.

- [ ] **Step 1: Bot checks** — hitting a charged aquarium sets `lit` and the boss `state == "dazed"`; a hit while dazed deals 1.5× damage; a second hit within 12 s does nothing; after 12 s it is charged again; a fake lure under the player is freed by `light_up` and the player is not hooked.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** — `feat(phishing): aquariums, light and dazzle`.

### Task 6: Phase 3 — whaling and darkness

**Files:** Modify `boss_phishing.gd`, `boss_phishing_fx.gd`, `boss_arena_fx.gd` (only if the `_caos` swap needs a hook), `ztest/phishing_test.gd`.

**Interfaces:**
- Produces: `class Darkness` (fx, CanvasLayer overlay): a full-screen dark layer with transparent circles of radius 90 px around each player, a 60 px circle on the lure, and circles over active attack warnings (`Darkness.reveal(pos: Vector2, r: float, t: float)`). It is cleared while `lit`.
- 2→3 transition: `morph_inf1_0` → `morph_inf2_0` → `morph_roar_0`, `body.scale_mult = 2.0` (nearest), `morph_dark_0`, the arena swaps to `_caos`, `dark = true`.
- Phase-3 attacks: `whale_inhale` (pulls players 90 px/s for 1.5 s), `swallow_line` (telegraphed lane, then a lunge), `wave` (`p_wave` sweeping one half of the floor), `fake_help` (spawns a `help` fake lure next to the player HUD corner).

- [ ] **Step 1: Bot checks** — after two `debug_next_phase()` calls, `dark == true`, `body.scale_mult == 2.0` and the backdrop is the `_caos` texture; each phase-3 attack shows a `Darkness.reveal` before it hits; after a loss and a retry, `dark == false`, `water_level == 0`, there are no `phishing_lure` nodes and the backdrop is normal (Review Focus 5).
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** — `feat(phishing): whaling phase and darkness`.

### Task 7: Finale inside the whale

**Files:** Modify `boss_phishing.gd`, `boss_phishing_fx.gd`, `ztest/phishing_test.gd`.

**Interfaces:**
- Produces: `class WhaleInterior` (fx, full-screen Node2D using `arena_phishing_whale.png`): `organ` (HP 30, sprites `organ` / `organ_cracked` below 50 %), `squeeze: float` (the walls close from 0 to 1 over 40 s; acid tiles at the edges deal 1 damage, clamped to leave 1 HP), `outside_light()` (called when the co-op partner hits an aquarium: `squeeze -= 0.15`).
- Trigger: in phase 3 a lethal hit sets `hp = 1` and calls `_start_final()` → `whale_gulp_0` swallows the target player → `WhaleInterior` is shown for that player; in co-op the other stays in the arena with the aquariums.
- Organ destroyed → `whale_spit_0`, the interior closes, full light → `Epic.qte(..., "timing", ...)` ×3 (jaws clash, like `_clash`) → `Epic.qte(..., "press", "help", ...)` → `SudoAlly` from `boss_leak_fx.gd` (preload, reuse) with the line `"Regla número uno: no hagas clic en el enlace."` → `final_victory = true` → `music_final("win")` → `_die()`.
- The finale never kills (Global Constraints). Esc while swallowed returns to the lab, and the next attempt starts clean (Review Focus 5).

- [ ] **Step 1: Bot checks** — a lethal hit in phase 3 leaves `hp == 1` and `state == "final"`; `WhaleInterior` exists; with `EpicAuto.v = 1` and the organ broken by the bot the boss emits `defeated` and `final_victory == true`; the swallowed player's HP never drops below 1; `call_sudo` is blocked during `final`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — PASS.
- [ ] **Step 5: Commit** — `feat(phishing): finale inside the whale`.

### Task 8: Story integration in the marine biology lab

**Files:** Modify `scripts/story/fcvt_interior.gd` (`ROOM_BOSS` :34, `STAIN_TILE` :36, `TRIGGER_ROW` :37, win message :80-104, trigger :257-261, rematch :150-165), `scripts/combat/boss_arena.gd` (`_story_victory` :862-904), `ztest/phishing_test.gd`.

**Interfaces:**
- Replace the leak-only constants with a per-room table: `const ROOM_BOSS := {"lab_comp": {kind: "leak", anchor: Vector2(29.5, 6.2), trigger_row: 8.5, name: "MEMORY LEAK", win_msg: "MEMORY LEAK derrotado · AYUDAS desbloqueadas"}, "lab_bio": {kind: "phishing", anchor: Vector2(17.0, 12.0), trigger_radius: 110, name: "PHISHING", win_msg: "PHISHING derrotado"}}`. The lab_bio anchor is the `tanque_cilindro` (15–18, 11–13); its idle marker is the `tank` sprite with the lure light moving inside.
- `_story_victory_phishing()` saves `story_set("phishing_beaten")`, shows a 2-line Sudo dialogue and sets `entry = "phishing_win"`.

- [ ] **Step 1: Bot checks** — in story mode, `room_id = "lab_bio"`, moving the player within 110 px of the tank starts the encounter and loads the arena with `boss_kind == "phishing"`; after victory `phishing_beaten` is saved and the player returns to `lab_bio`; interacting at the tank offers the rematch; the leak flow still works (`leak_test` 31/31).
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implement** (backup first).
- [ ] **Step 4: Run** — PASS, both bots.
- [ ] **Step 5: Commit** — `feat(phishing): story encounter in the marine biology lab`.

### Task 9: Full run, video and docs

**Files:** Modify `CONTEXTO_PROYECTO.md` (sections 5, 6 and the log), `referencias_animacion/GUIA_BOSSES.md`.

- [ ] **Step 1: Run the whole bot** with `-- frames` and build `Claude outputs/phishing_combate.mp4` from `ztest/frames_phishing/`. Expected: `RESULTADO n/n`.
- [ ] **Step 2: Run** `ztest/leak_test.tscn` and `ztest/story_test.tscn`. Expected: 31/31 and 26/26.
- [ ] **Step 3: Update the docs** with the boss summary, the files, the bot command and the pending items (music `phishing_p1..p3/_win/_roar.ogg`; until then use the leak's music via `music_variant`).
- [ ] **Step 4: Commit and push** the branch `boss-phishing`; open a PR titled "Boss 2 de Historia: PHISHING (Ciencias del Mar)".
