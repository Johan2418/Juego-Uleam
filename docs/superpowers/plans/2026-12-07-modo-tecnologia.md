# Modo TECNOLOGÍA Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the open-house mode TECNOLOGÍA: per-visitor session, the Sudo tutorial with an optional practice duel, a campus "expo" hub with 5 logo stands, and 5 bosses (ChatGPT, Claude, Gemini, Cursor, Supabase) with one HP bar, a one-time 50% event, a unique finale and a facts card.

**Architecture:** A shared base `scripts/tech/tech_boss.gd` (HP, single 50% "overdrive" event, state machine, arena/HUD contract identical to existing bosses) that each boss extends by path (`extends "res://scripts/tech/tech_boss.gd"`) with its own `_fx.gd`. Static data (order, names, accents, facts, spots) lives in `scripts/tech/tech_data.gd`. Session state is in-memory in `GameState` and routed through the existing `story_get/story_set` so the reused coliseum works unchanged. The hub mirrors `scripts/combat/boss_hall.gd`.

**Tech Stack:** Godot 4.6.2 GDScript; Python 3 + Pillow + numpy (no scipy) for prompts, slicer and music; headless bot scenes in `ztest/`.

**Spec:** `docs/superpowers/specs/2026-12-07-modo-tecnologia-design.md`

## Global Constraints

- Godot console binary: `C:/Users/leopo/Downloads/Godot_v4.6.2-stable_win64.exe/Godot_v4.6.2-stable_win64_console.exe`. Bot: `"<bin>" --headless --path . res://ztest/<name>.tscn` (`-- frames` dumps JPGs). No `--fixed-fps`.
- Every bot uses `ztest/save_guard.gd` (take/give_back) and ends with `ztest/save_guard_check.sh`. TECNOLOGÍA itself **never writes** `user://progress.cfg` (no `record_victory`, no `[defeated]`, no story sections).
- Mode id `"tecnologia"`, display `"TECNOLOGÍA"`. Boss kinds: `chatgpt`, `claude`, `gemini`, `cursor`, `supabase`. On-screen names: `CHATGPT`, `CLAUDE`, `GEMINI`, `CURSOR`, `SUPABASE`.
- Real logos ARE allowed in this mode's art (owner decision); playful, never insulting copy.
- One HP bar, **no phase ticks**; one overdrive event at `hp <= MAX_HP * 0.5`, fires exactly once.
- Fight length target 2–4 min for an average player; start `MAX_HP := 120`, tune per boss.
- Each boss has its own finale (spec table); never reuse `_clash`, the press-help QTE or another boss's finale.
- New scripts: no `class_name`; `preload` by path. Commit `.uid` of new scripts and `.import` of new assets; never commit line-ending-only `.import` noise.
- Other modes unchanged: existing bots `story_test` 26/0, `leak_test` 31/31, `phishing_test` 106/106 (if present on this base) stay green.
- Backups before editing `boss_arena.gd`, `boss_hud.gd`, `boss_arena_fx.gd`, `game_state.gd`, `story_coliseum.gd`, `title_screen.gd`, `player_select.gd`: copy to `Claude outputs/tecnologia_backup_2026-12-07/`.
- Branch `modo-tecnologia`, worktree `C:/Users/leopo/Documents/Juegos/Godot/prototipo_wt/modo-tecnologia`; conventional commits authored Johan2418, no AI attribution lines, no push.
- Source art is NOT in git: `C:/Users/leopo/Documents/Juegos/Godot/prototipo/referencias_animacion/_entregas_runway/tech/`.

## Review Focus

1. **Next visitor**: visitor A beats 3 bosses and the Sudo duel, staff returns to title, visitor B picks TECNOLOGÍA. Expect: tutorial offered again, no stand lit, `progress.cfg` byte-identical. → Task 2 test `test_reset_between_visitors`.
2. **Overkill across 50%**: a single hit takes HP from 55% to 0 (crit/special). Expect: HP clamps to `floor(MAX_HP*0.5)`, overdrive plays, fight continues. → Task 4 test `test_overdrive_not_skipped`.
3. **Retry/Esc after overdrive**: lose or Esc after the 50% event. Expect: no clones/twins/mini-cursors/shields left, normal backdrop, p1 music, `overdrive_done == false` on retry. → Task 4 `test_reset_after_overdrive` + each boss test.
4. **Two players**: co-op in hub and fights. Expect: both walk the hub; lead targeting / RLS side / homing pick the nearest living player; no crash when one is down. → each boss test `test_two_players`.
5. **Input during cinematics**: attacks/H/Esc pressed during intro, overdrive beat or finale. Expect: no damage taken or dealt, no double overdrive, Esc during finale returns cleanly to hub. → Task 4 `test_locked_during_overdrive`.

---

### Task 1: Art prompts (Codex) and slicer

**Files:**
- Create: `tools/gen_prompts_tecnologia.py`, `referencias_animacion/PROMPTS/TECNOLOGIA.md` (generated), `tools/slice_tech_sheets.py`
- Output (after art arrives): `assets/sprites/bosses/<kind>/*.png`, `assets/sprites/portraits/<kind>_{neutral,angry,hurt}.png`, `assets/sprites/arenas/arena_<kind>.png`, `arena_<kind>_caos.png`, `assets/sprites/tech/logo_<kind>.png`, `assets/sprites/tech/hub.png`

**Interfaces:**
- Produces per boss (via `Spr.tex("boss_<kind>_" + name)`), 8-cell sheets:
  - `base8` → `idle_0, idle_1, move_0, move_1, cast_0, hurt_0, dazed_0, taunt_0`
  - `atk8` → `atk_a_0, atk_a_1, atk_b_0, atk_b_1, atk_c_0, atk_c_1, atk_heavy_0, atk_heavy_1`
  - `rage8` → `od_0, od_1, od_2, od_idle_0, od_idle_1, fin_0, fin_1, fin_2` (overdrive transformation + finale)
  - `proj8` → 8 projectiles/props named in the generator per boss (e.g. ChatGPT: `bubble, text_wall, regen_icon, token, clone_glitch, cursor_blink, error_box, spark`)
  - `portraits3` → neutral, angry, hurt. Arenas 1672×941 (nearest).
- Arena spots (my call, editable in the generator): ChatGPT → biblioteca; Claude → plaza central al atardecer; Gemini → cancha de noche con estrellas; Cursor → aula de programación; Supabase → archivo/secretaría con estantes. Hub → patio del campus decorado como expo de casa abierta (5 stands vacíos; logos se dibujan encima).
- [ ] **Step 1:** Generator writes one master-sheet prompt + the 4 sheets + portraits + 2 arenas per boss, plus `logos5` (5 clean logos, transparent) and `hub`. Logos described faithfully (ChatGPT spiral knot, Claude orange sunburst asterisk, Gemini 4-point gradient star, Cursor isometric cube/arrow, Supabase green bolt). Style block copied from `gen_prompts_deepfake.py`.
- [ ] **Step 2:** Run it; review `TECNOLOGIA.md`; commit → `docs(tecnologia): art prompts for the five tech bosses`.
- [ ] **Step 3 (after each boss's art is accepted):** slicer `verify()` asserts per boss 24 poses, 8 items, 3 portraits, 2 arenas, alpha-0 corners, plus 5 logos and hub; `--verify-only` before art → FAIL listing missing; after → `verify: N/N ok`; contact sheet `Claude outputs/tecnologia_cortes_<kind>.png`, look at it.
- [ ] **Step 4:** Commit per boss → `feat(tecnologia): slice <kind> sheets`.

### Task 2: Mode, per-visitor session and routing

**Files:** Modify `autoload/game_state.gd` (`MODE_NAMES`, session), `scripts/ui/title_screen.gd` (`MODES`), `scripts/ui/player_select.gd:190`, `scripts/combat/sudo_help.gd:39-41`. Create `ztest/tech_mode_test.gd/.tscn`.

**Interfaces:**
- `GameState`: `var tech_session: Dictionary = {}`; `func tech_reset() -> void`; `func is_tech() -> bool`; `story_get(key, default)` / `story_set(key, value)` read/write `tech_session` when `mode == "tecnologia"` (never disk); `is_story()` unchanged (false for tecnologia).
- Title `MODES` row: `["tecnologia", "TECNOLOGÍA", "Enfrenta a tu IA favorita. Sudo te enseña lo básico primero."]`; choosing it calls `GameState.tech_reset()`.
- `player_select` routes tecnologia → `scenes/story/coliseum.tscn`.
- [ ] **Step 1:** Tests: `test_mode_listed`, `test_story_get_set_in_memory` (set `tutorial_done`, file unchanged), `test_reset_between_visitors`, `test_other_modes_untouched` (story_set in `story` mode still writes `[story_story]`).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implement. **Step 4:** Run → PASS + `story_test` green.
- [ ] **Step 5:** Commit → `feat(tecnologia): mode entry with per-visitor session`.

### Task 3: Coliseum with optional Sudo duel, and the hub

**Files:** Modify `scripts/story/story_coliseum.gd` (`_test_speech`, `door_open`, door target), `scripts/combat/boss_arena.gd` (`_story_victory` / return for tecnologia). Create `scripts/tech/tech_data.gd`, `scripts/tech/tech_hub.gd`, `scenes/tech/tech_hub.tscn`. Extend `ztest/tech_mode_test.gd`.

**Interfaces:**
- `tech_data.gd`: `const ORDER := ["chatgpt","claude","gemini","cursor","supabase"]`; `const INFO := {kind: {name, accent: Color, spot, facts: Array[String]}}` with accents ChatGPT `10a37f`, Claude `d97757`, Gemini `4285f4`, Cursor `e0e0e0`, Supabase `3ecf8e`, and the facts below (exact copy).
- Coliseum in tecnologia: after the tutorial (or skip) Sudo says `"Ya estás listo. ¿Querés practicar un duelo conmigo? Es opcional."` with `Sí` / `No`; `door_open()` → `story_get("tutorial_done") or story_get("tutorial_skipped")`; door → `res://scenes/tech/tech_hub.tscn`. Duel win/lose returns to the coliseum with the door open.
- Hub (`tech_hub.gd`, pattern of `boss_hall.gd`): 5 stands with `logo_<kind>.png`, prompt "Enfrentar a <NAME>"; `_challenge(kind)` sets `Arena.boss_kind`, `story=false`, `return_scene` = hub, `last_kind`; beaten stands glow (`story_get("beaten_<kind>")`); Sudo NPC re-offers the duel; Esc → "¿Terminar visita?" → title.
- Facts (exact):
  - chatgpt: "Lo creó OpenAI y salió en noviembre de 2022." / "GPT significa Generative Pre-trained Transformer." / "Llegó a unos 100 millones de usuarios en solo dos meses."
  - claude: "Lo creó Anthropic, una empresa fundada en 2021." / "Se entrena con un método llamado Constitutional AI." / "Su nombre suele asociarse a Claude Shannon, padre de la teoría de la información."
  - gemini: "Lo creó Google DeepMind y se presentó en diciembre de 2023." / "Es multimodal: entiende texto, imágenes, audio y video." / "Reemplazó a Bard como el asistente de Google."
  - cursor: "Es un editor de código con IA creado por Anysphere." / "Está construido sobre VS Code." / "Su autocompletado 'Tab' intenta predecir tu siguiente edición."
  - supabase: "Es una alternativa open source a Firebase." / "Está construido sobre PostgreSQL." / "Incluye autenticación, almacenamiento, realtime y edge functions."
- [ ] **Step 1:** Tests: `test_duel_optional` (say No → door open, no arena), `test_duel_yes_returns` , `test_hub_five_stands`, `test_challenge_sets_arena`, `test_beaten_stand_glows`, `test_end_visit_to_title`.
- [ ] **Step 2–4:** FAIL → implement (placeholder stand/hub drawing until Task 1 art) → PASS.
- [ ] **Step 5:** Commit → `feat(tecnologia): optional Sudo duel and expo hub`.

### Task 4: Shared tech boss base, HUD without ticks, facts card

**Files:** Create `scripts/tech/tech_boss.gd`, `ztest/tech_base_test.gd/.tscn` (uses a minimal `ztest/tech_dummy_boss.gd`). Modify `boss_hud.gd` (`PHASE_AT` → per-HUD `phase_ticks() -> Array`, default `[0.6, 0.3]`; `class Tech extends Base` returns `[]`), `boss_arena.gd:332` (legacy bar uses the same ticks; skip `record_victory` when `GameState.is_tech()`; victory → facts card → hub), `boss_arena_fx.gd` (`caos` backdrop from phase 2 for tech kinds).

**Interfaces:**
- `tech_boss.gd extends CharacterBody2D`: signals `hp_changed, phase_changed, stunned, staggered, intro_finished, defeated`; `const OVERDRIVE_AT := 0.5`; vars `hp, max_hp, phase (1|2), state (intro|idle|attack|overdrive|dazed|stunned|paused|final|dead), overdrive_done: bool, players: Array`; public API same as existing bosses (`set_player, start_intro, begin_fight, pause_ai, take_hit(amount, from), hurt_player, start_attack(pick), debug_next_phase, music_variant, accent(), phase_title(i)`).
- Hooks for subclasses: `func kind() -> String`, `func attacks(phase: int) -> Array[String]`, `func _do_attack(name: String) -> void` (await-able), `func _overdrive() -> void` (await-able cinematic), `func _finale() -> void` (await-able), `func _cleanup() -> void` (remove spawned helpers), `func target() -> Node2D` (nearest living player).
- `take_hit` clamps so one hit can't skip the threshold; at threshold: `state = "overdrive"`, invulnerable, emits `phase_changed(2, overdrive_title())`, awaits `_overdrive()`, resumes with `attacks(2)`.
- Facts card: `boss_arena` shows name, logo and the 3 `facts` from `tech_data`, "Enter: volver a la expo", sets `story_set("beaten_<kind>", true)`.
- [ ] **Step 1:** Tests with the dummy: `test_no_phase_ticks`, `test_overdrive_once`, `test_overdrive_not_skipped`, `test_locked_during_overdrive`, `test_reset_after_overdrive`, `test_no_progress_write`, `test_facts_card_then_hub`, `test_old_hud_ticks_unchanged` (leak HUD still `[0.6,0.3]`).
- [ ] **Step 2–4:** FAIL → implement → PASS, other bots green.
- [ ] **Step 5:** Commit → `feat(tecnologia): shared tech boss base and facts card`.

### Tasks 5–9: One boss each (ChatGPT, Claude, Gemini, Cursor, Supabase)

Same shape for each; do them in this order, one task (and one review) per boss.

**Files:** Create `scripts/tech/boss_<kind>.gd` (extends `tech_boss.gd`), `scripts/tech/boss_<kind>_fx.gd`, `ztest/tech_<kind>_test.gd/.tscn`. Modify `boss_arena.gd` (`BOSSES`, `ACCENT`, `MUSIC_INTRO`, `TIPS`), `boss_sprites.gd` (`DIR_<KIND>`), `boss_hud.gd` (`make` → `Tech`).

**Interfaces / content** (attacks and overdrive per spec table):

| Kind | Phase 1 attacks | Overdrive (`overdrive_title`) | Phase 2 adds | Finale |
|---|---|---|---|---|
| chatgpt | `bubbles` (homing), `text_wall` (gap to slip through), `regenerate` (cancels current pattern, starts another) | `ALUCINACIÓN` | 3 glitchy clones; only the real one takes damage (tell: real one blinks a cursor) | endless reply → "Something went wrong. Regenerate?" → crumbles into tokens |
| claude | `fan_rays` (sunburst), `artifact_drop` (panels fall, telegraphed) | `PENSANDO…` | lead targeting: aims at player pos + velocity × 0.6 s; "Thinking…" bubble telegraphs each volley | farewell in an artifact panel "You're absolutely right." → rays fold inward, light goes out |
| gemini | modes rotate `image` (tiles), `audio` (ring waves), `video` (frame strips) with a mode icon | `GEMELOS` | splits into 2 stars sharing one HP pool; each uses a different mode | twins re-merge → 4 points collapse into a small supernova |
| cursor | `ghost_tab` (ghost text traces player path, detonates 1 s later), `diff_sweep` (red/green lines sweep floor) | `AGENT MODE` | 3 mini cursors with simple own AI (chase/ghost_tab), respawn after 8 s | giant diff `- cursor` / `+ jugador`, "Accept all" |
| supabase | `table_walls` (walls assemble, leave exits), `row_slide`, `realtime_bolts` | `ROW LEVEL SECURITY` | rotating shield; damage only from the open side (marked with a lock icon) | `DROP TABLE boss;` → tables collapse, "connection lost", bolt short-circuits |

Arena row: `{script, name: "<NAME>", title: ["<NAME>", "<OVERDRIVE>"], win, floor: <spot>}`; title card `["> CONECTANDO: <NAME>", <tagline>, "ULEAM · <spot>"]`.

- [ ] **Step 1:** Bot: arena loads kind; idle after intro; each phase-1 attack runs and can hurt; HP to 50% triggers overdrive once with its mechanic present (clones / lead aim / 2 twins / 3 mini cursors / shield); the overdrive's damage rule holds (fake clone takes 0, shielded side takes 0…); `test_two_players`; Esc after overdrive cleans helpers; win → finale → facts card → hub.
- [ ] **Step 2–4:** FAIL → implement → PASS; dump frames, look at intro, overdrive and finale.
- [ ] **Step 5:** Commit → `feat(tecnologia): <kind> boss`.

### Task 10: Music

**Files:** Create `tools/tech_music.py`; output `assets/audio/bosses/<kind>_{p1,p2,win,roar}.ogg` for the 5 kinds + `assets/audio/tech_hub.ogg`; set `MUSIC_INTRO`; hub plays `tech_hub.ogg`.
- [ ] **Step 1:** Each boss gets a motif matching its product (ChatGPT clean synth, Claude warm, Gemini twin arpeggios, Cursor typing percussion, Supabase electric bass); p2 is the same motif intensified. Export a `Claude outputs/tecnologia_music_preview.mp3` for Johan.
- [ ] **Step 2:** Bots assert the streams load. Commit → `feat(tecnologia): music`.

### Task 11: Full run, video and docs

**Files:** Create `ztest/tech_video.gd/.tscn` (save_guard; title → tutorial skip → hub → each boss with debug win → back to hub → end visit). Modify `CONTEXTO_PROYECTO.md`, `referencias_animacion/GUIA_BOSSES.md` (section "Modo TECNOLOGÍA").
- [ ] **Step 1:** Run full video; all bots green; `progress.cfg` identical before/after.
- [ ] **Step 2:** Commit → `docs(tecnologia): mode overview and full-run video`.
