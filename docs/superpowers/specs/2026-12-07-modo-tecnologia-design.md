# Game mode "TECNOLOGÍA" — design

Date: 2026-12-07 · Branch: `modo-tecnologia` (from `origin/main` 5f86856)

## Intent

A new title-screen mode for a university **open house** ("casa abierta"). A
visitor plays the Sudo tutorial, then walks up to **their favorite AI / dev
tool** and fights it as a boss. After the fight, the staff talk with the
visitor or ask questions about that tool. So each boss must be **instantly
recognizable** (real logos) and each fight short and self-contained.

Non-commercial, not published or distributed — real logos are an explicit
owner decision (Johan, 2026-12-07).

## Goals

- Mode `tecnologia` ("TECNOLOGÍA") in the title-screen `MODES` list.
- Reuse the story tutorial with Sudo unchanged; afterwards the **Sudo duel is
  optional** (practice), never a gate.
- A hub where the visitor freely picks one of 5 bosses, in any order.
- 5 bosses: **ChatGPT, Claude, Gemini, Cursor, Supabase**.
- Each boss: **one full HP bar, no phase cuts**, plus **one special event at
  50% HP** (anger / transformation) that changes how the fight plays.
- Attacks mirror what the real product does, so the fight itself is a talking
  point afterwards.
- Full art pipeline (approach A): painted boss sheets, portraits and a painted
  ULEAM-campus arena per boss, with the logo prominent.

## Non-goals

- No story progression, no unlock order, no ranking between the 5.
- No changes to story / story_open / lost_stars behavior.
- No in-game quiz (the talk happens with real people after the fight).

## Anti-goals

- A boss that doesn't read as its product at a glance.
- Fights long enough to block a queue of visitors: target **~2–4 min** for an
  average player.
- Mocking/defamatory content about the companies: playful, never insulting.
- Reusing another boss's finale (project rule: every boss has a unique finale).

## Approaches considered

| | Approach | Trade-off |
|---|---|---|
| **A (chosen)** | Full pipeline like story bosses: Codex sheets (base, attacks, transformation, portraits) + painted arena per boss | Most epic; slowest (×5) |
| B | Pixel-art logo body + short sheet, reused campus zones, FX via shaders | ~half the work; less unique arenas |
| C | Logo PNG + shaders/particles only | Fastest; looks like a prototype next to story bosses |

Johan chose **A**.

## Flow

```
Title → TECNOLOGÍA → player select → coliseum (Sudo tutorial, skippable)
  → Sudo offers an optional duel ("¿Practicamos?")  yes → Sudo fight → back
  → door opens immediately → TECH HUB (5 logo stands) → pick → arena → back to hub
```

- Coliseum: reuse `story_coliseum.gd`. For `tecnologia`, `_test_speech` asks
  instead of forcing `_go_arena`; `door_open()` is true once the tutorial is
  done or skipped; the door leads to the tech hub, not `fcvt_map`.
- Hub (my call): a new scene modeled on `boss_hall.gd` (`ORDER`, statues,
  `_challenge`, return-to-last-statue, gold on beaten), themed as an
  **open-house expo on the ULEAM campus**: 5 logo stands/totems instead of
  statues. Talking to Sudo in the hub re-offers the practice duel.
- After victory: back to the hub, that stand lights up. The victory screen
  shows 2–3 short **facts about the tool** (my call) to seed the conversation.

## Bosses

Single HP bar. At 50% HP: one-time special event (cinematic beat, music
switch, new attack set). Each has its own finale.

| Boss | Base attacks (product mechanic) | 50% event |
|---|---|---|
| **ChatGPT** (spiral logo) | Homing chat bubbles, walls of text; "Regenerate" abruptly swaps the attack pattern | **Hallucinates**: fake copies appear, only the real one takes damage |
| **Claude** (orange asterisk/sunburst) | Fan rays from its sunburst body; "artifact" panels fall as blocks | **Thinks**: a "Thinking…" beat, then it aims where the player *will be* (lead targeting) |
| **Gemini** (4-point star) | Attacks rotate between image / audio / video modes, each its own pattern | **Twins**: splits into two stars sharing one HP bar |
| **Cursor** (cube/arrow) | Ghost autocomplete text traces the player's path then detonates; red/green diff lines sweep the floor | **Agent mode**: spawns mini cursors acting on their own |
| **Supabase** (green bolt) | Tables assemble into walls, rows slide across, "realtime" bolts | **Row Level Security**: shields; only hits from the correct side deal damage |

Each fights in a different painted campus spot with its logo visible (spots
chosen during art briefing).

### Finales (my call — proposal, owner may change)

| Boss | Unique finale |
|---|---|
| ChatGPT | Starts an endless reply, freezes on "Something went wrong. Regenerate?" and crumbles into tokens |
| Claude | Writes a farewell in an artifact panel ("You're absolutely right."), its sunburst rays fold inward and go out |
| Gemini | The twins re-merge; the 4 points collapse into a small supernova |
| Cursor | A giant diff overwrites it: `- cursor` red, `+ jugador` green, "Accept all" |
| Supabase | `DROP TABLE boss;` — its tables collapse, "connection lost", the bolt short-circuits |

### Loss (my call)

Reuse the existing CRASH screen: R = retry same boss, Esc = back to the hub
(`return_scene` = hub). No difficulty scaling.

### Logos (my call)

Codex recreates each logo in pixel art **baked into the boss sheets**, plus a
separate clean logo sprite per boss for the hub stands and the victory/facts
screen.

## Technical constraints (from the codebase)

- Mode plumbing: `autoload/game_state.gd` `MODE_NAMES` (37), `load_progress`
  section list (173), `is_story()`/`story_get`/`story_set`; `player_select.gd:190`
  routing; `sudo_help.gd:39`.
- **Progress resets per visitor (owner decision)**: entering TECNOLOGÍA from
  the title starts clean — tutorial, Sudo duel and the 5 beaten stands. State
  lives in memory for the session (or a `[tecnologia]` section wiped on mode
  entry); it must never touch other save sections. Bots must use
  `ztest/save_guard.gd`.
- Boss registration: `boss_arena.gd` `BOSSES`/`ACCENT`/`MUSIC_INTRO`/`TIPS`,
  `BossHud.make` match case + `Base` subclass.
- **HUD phase ticks are hard-coded** (`boss_hud.gd:12` `PHASE_AT := [0.6, 0.3]`,
  also `boss_arena.gd:332`). Needs per-boss ticks; tech bosses draw **none**.
- Phase API: tech bosses emit `phase_changed(2, name)` once at 50% so the
  arena's existing `_on_phase` banner/music/FX path is reused.
- Arena art: `assets/sprites/arenas/arena_<kind>.png` (+ `_caos` used after
  the 50% event). Music `assets/audio/bosses/<kind>_p1/_p2/_win` (no p3).
- Logos: official logo assets supplied/recreated as pixel art in the sheets.
- Headless bots per boss in `ztest/` (pattern of existing boss tests).

## Left to the builder / plan

- Exact attack numbers (HP, damage, timings) tuned to the 2–4 min target.
- Order of implementation (suggest: mode + coliseum + hub first, then one boss
  end-to-end, then the other four).
- Codex prompt sheets per boss, following `tools/gen_prompts_*.py`.
- Base branch is `origin/main`; `boss-rootkit` (PR #6) and `boss-deepfake`
  also touch `boss_arena.gd` — expect merge conflicts there.
