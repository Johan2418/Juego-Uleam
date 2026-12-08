#!/usr/bin/env bash
# Crash-safety check for ztest/save_guard.gd, without a special bot:
# simulate a bot that died before give_back() (progress.cfg left modified + a .guard holding the
# original bytes), run any bot (default fcvt_interior), then the save must be byte-identical again
# and the .guard file gone.
# Usage: ztest/save_guard_check.sh <godot binary> [bot scene name]
set -u
GD="${1:?godot binary}"
BOT="${2:-fcvt_interior}"
DIR="${APPDATA:-$HOME/.local/share}/Godot/app_userdata/Prototipo Campus"
SAVE="$DIR/progress.cfg"
GUARD="$SAVE.guard"
TMP="$(mktemp -d)"
cp "$SAVE" "$TMP/original.cfg"
# the "interrupted run": guard with header "1" + the original bytes, save left modified
{ printf '1'; cat "$TMP/original.cfg"; } > "$GUARD"
{ cat "$TMP/original.cfg"; printf '\n[save_guard_check]\n\ndamaged=true\n'; } > "$SAVE"
OUT="$("$GD" --headless --path . "res://ztest/${BOT}_test.tscn" 2>&1)"
echo "$OUT" | grep -E "save_guard:|RESUMEN|RESULTADO" || true
ok=0
if cmp -s "$SAVE" "$TMP/original.cfg"; then echo "save_guard_check: save byte-identical"; else echo "save_guard_check: FAIL save differs"; ok=1; fi
if [ -e "$GUARD" ]; then echo "save_guard_check: FAIL .guard left behind"; ok=1; else echo "save_guard_check: .guard removed"; fi
if ! echo "$OUT" | grep -q "save_guard: restored after an interrupted run"; then echo "save_guard_check: FAIL no restore message"; ok=1; fi
rm -rf "$TMP"
[ $ok -eq 0 ] && echo "save_guard_check: PASS" || echo "save_guard_check: FAIL"
exit $ok
