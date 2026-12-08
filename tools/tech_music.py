"""Music of the TECNOLOGÍA mode (open house): the five AI bosses and the expo hub.

Each boss has its own motif that matches the product; p2 is the same motif intensified after the 50 %
event (faster, denser, more percussion) so the overdrive feels like an escalation.

    chatgpt   clean bright synth (C major) with a typing-like arpeggio; p2 doubles it and adds a drive.
    claude    warm, calm, sunset chords (D major) that swell through the loop; p2 adds timpani and a pulse.
    gemini    twin arpeggios in two voices (A minor), left and right in unison; p2 splits them into
              call / response, one bar each.
    cursor    tight typing percussion and a blinking-cursor pulse (D dorian); p2 industrial, faster typing.
    supabase  heavy electric bass and a mechanical stomp (E minor); p2 chugs and stomps every beat.
    tech_hub  bright open-house expo loop (F major), not a fight.

Files: assets/audio/bosses/<kind>_{p1,p2,win,roar}.ogg and assets/audio/tech_hub.ogg.
Same engine as the other bosses (tools/boss_music.py Song + the layer helpers of tools/sudo_music.py):
loops come from the SECOND pass of each render, so the tails of the first pass enter at the start and
there is no click at the loop point; p1 has a 2-bar intro (its length goes to boss_arena.gd MUSIC_INTRO).
Loudness: same targets as phishing (-15.6 / -15.0 dB before Vorbis, about -13.5 dB decoded).
Usage: python tools/tech_music.py [--wav-dir <dir>]   (needs ffmpeg on PATH for the .ogg; numpy only)
"""
import os, sys, shutil, subprocess, tempfile
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boss_music as bm
import sudo_music as sm
from boss_music import SR, Track, Song, echo, lp, env, sw, hz, M, KICK, SNARE, HAT, OHAT, CRASH, METAL, TICK

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_BOSSES = os.path.join(ROOT, "assets", "audio", "bosses")
OUT_HUB = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(1207)

bars_of, halves = sm.bars_of, sm.halves


def chord(song, c, base=52):
    return song.chord_notes(c, base)


# ---------------------------------------------------------------- own sounds

def key_click(bright=1.0):
    """A keyboard key: a tiny noise tick with a short body."""
    n = int(0.035 * SR); t = np.arange(n) / SR
    nz = rng.uniform(-1, 1, n)
    hi = nz - lp(nz, 3)
    body = np.sin(2 * np.pi * (1800 + 400 * bright) * t) * np.exp(-t * 160)
    return (hi * 0.7 * bright + body * 0.5) * np.exp(-t * 90)


def blink(m=84, dur=0.12):
    """Blinking-cursor pulse: a soft square beep."""
    n = int(dur * SR); t = np.arange(n) / SR
    x = np.sign(np.sin(2 * np.pi * hz(m) * t)) * 0.5 + np.sin(2 * np.pi * hz(m) * t) * 0.5
    return lp(x, 3) * env(n, 0.003, 0.02, 0.7, 0.03, n - int(0.03 * SR))


def stomp():
    """Mechanical stomp: a deep thud plus a metal clank and a hiss of hydraulics."""
    n = int(0.7 * SR); t = np.arange(n) / SR
    thud = sm.boom(26, 0.7)[:n]
    clank = METAL[:n] if len(METAL) >= n else np.pad(METAL, (0, n - len(METAL)))
    hiss = lp(rng.uniform(-1, 1, n), 2) * np.exp(-((t - 0.12) ** 2) / 0.004) * 0.3
    return thud * 0.9 + clank * 0.35 + hiss


def zap(m=60, dur=0.25):
    """Electric zap: a buzzing saw that drops in pitch."""
    n = int(dur * SR); t = np.arange(n) / SR
    f = hz(m) * (1 + 1.5 * np.exp(-t * 25))
    x = np.tanh(sw(np.cumsum(f) / SR) * 3.0)
    return lp(x, 2) * np.exp(-t * 9)


def swell(notes, dur, att=0.6):
    """Warm swelling pad (Claude): detuned saws, very filtered, slow attack."""
    n = int((dur + 0.4) * SR); t = np.arange(n) / SR
    x = sum(sw(hz(m) * d * t + d) for m in notes for d in (0.996, 1.0, 1.004)) / (3 * len(notes))
    return lp(x, 14) * env(n, att, 0.2, 0.85, 0.35, int(dur * SR))


STOMP = stomp()


def arp(tr, t0, step, notes, gain, pan, duty=0.125, m_off=0):
    for k, m in enumerate(notes):
        tr.add(t0 + k * step, bm.arp_note(m + m_off, step * 0.95, duty), pan, gain)


# ---------------------------------------------------------------- specs and motifs

CHATGPT = dict(
    bpm=[124, 140, 140], scale="C D E F G A B".split(), tonic=0, minor=False, lead="pulse", harm_lead="bell",
    rhythm="stab", stab_at=(0, 3, 6), bass="drive", bass_type="pick", drums="disco", signature=(), arp_from=9,
    intro_chord="C", intro_hits=[0, 3, 6], lead_gain=0.19, echo=1.5,
    A=M("C5:2 E5:1 G5:1 C6:2 B5:2 | A5:2 G5:1 E5:1 G5:4 | F5:2 A5:1 C6:1 B5:2 G5:2 | E5:4 D5:4 |"
        "C5:2 E5:1 G5:1 C6:2 D6:2 | E6:2 D6:1 C6:1 B5:4 | A5:2 C6:1 A5:1 G5:2 E5:2 | D5:4 G5:4"),
    B=M("E6:3 D6:1 C6:4 | A5:3 B5:1 C6:4 | D6:2 C6:2 B5:2 G5:2 | A5:6 r:2 |"
        "F5:2 A5:2 C6:2 F6:2 | E6:3 D6:1 C6:4 | B5:2 D6:2 G6:2 F6:2 | E6:8"),
    chA=["C", "C", "F", "G", "C", "Em", "F", "G"], chB=["Am", "F", "G", "Em", "F", "C", "G", "C"],
)
CHATGPT2 = dict(CHATGPT, drums="rock", rhythm="power", bass="oct")

CLAUDE = dict(
    bpm=[96, 112, 112], scale="D E F# G A B C#".split(), tonic=2, minor=False, lead="bell", harm_lead="bell",
    rhythm="pad", bass="pedal", bass_type="sub", drums="heart", signature=(), arp_from=9,
    intro_chord="D", intro_hits=[0], lead_gain=0.2, echo=2.0,
    A=M("F#5:4 A5:2 B5:2 | A5:4 F#5:4 | G5:4 B5:2 D6:2 | C#6:6 r:2 |"
        "D6:4 C#6:2 B5:2 | A5:4 F#5:2 A5:2 | B5:3 A5:1 G5:2 E5:2 | F#5:8"),
    B=M("B5:4 D6:2 E6:2 | F#6:4 E6:4 | D6:3 C#6:1 B5:2 A5:2 | B5:6 r:2 |"
        "G5:4 B5:2 D6:2 | A5:4 D6:4 | E6:2 D6:2 C#6:2 E6:2 | D6:8"),
    chA=["D", "D", "G", "A", "Bm", "D", "G", "D"], chB=["G", "D", "Em", "Bm", "G", "D", "A", "D"],
)
CLAUDE2 = dict(CLAUDE, rhythm="stab", stab_at=(0, 4), bass="oct", drums="march", lead="brass")

GEMINI = dict(
    bpm=[118, 134, 134], scale="A B C D E F G#".split(), tonic=9, lead="cold", harm_lead="cold",
    rhythm="pad", bass="pedal", bass_type="sub", drums="funk", signature=(), arp_from=9,
    intro_chord="Am", intro_hits=[0, 4], lead_gain=0.17, echo=1.5,
    A=M("A5:2 C6:2 E6:2 C6:2 | B5:2 G5:2 E5:4 | F5:2 A5:2 C6:2 A5:2 | G5:4 E5:4 |"
        "A5:2 E6:2 D6:2 C6:2 | B5:2 C6:2 D6:4 | E6:2 C6:2 A5:2 G5:2 | A5:8"),
    B=M("C6:3 B5:1 A5:4 | D6:3 C6:1 B5:4 | E6:2 D6:2 C6:2 B5:2 | A5:6 r:2 |"
        "F5:2 A5:2 C6:2 F6:2 | E6:4 B5:4 | C6:2 D6:2 E6:2 G6:2 | E6:8"),
    chA=["Am", "Em", "F", "C", "Am", "G", "F", "Am"], chB=["F", "G", "Am", "Am", "F", "Em", "C", "E"],
)
GEMINI2 = dict(GEMINI, rhythm="stab", stab_at=(0, 3, 6), bass="drive", bass_type="pick", drums="rock")

CURSOR = dict(
    bpm=[132, 150, 150], scale="D E F G A B C".split(), tonic=2, lead="pulse", harm_lead="pulse",
    rhythm="stab", stab_at=(0, 3, 6), bass="slap", bass_type="slap", drums="funk", signature=("ticker",),
    arp_from=9, intro_chord="Dm", intro_hits=[0, 3, 6], lead_gain=0.17, echo=1.5,
    A=M("D5:1 F5:1 A5:2 G5:2 F5:2 | E5:2 C5:2 D5:4 | D5:1 F5:1 A5:2 C6:2 A5:2 | G5:4 E5:4 |"
        "F5:2 A5:2 D6:2 C6:2 | A5:2 G5:2 F5:4 | E5:2 G5:2 A5:2 E5:2 | D5:8"),
    B=M("A5:3 G5:1 F5:4 | G5:3 F5:1 E5:4 | F5:2 E5:2 D5:2 C5:2 | D5:6 r:2 |"
        "D6:2 C6:2 A5:2 F5:2 | G5:2 A5:2 C6:4 | B5:2 A5:2 G5:2 E5:2 | A5:8"),
    chA=["Dm", "C", "Dm", "C", "F", "Dm", "C", "Dm"], chB=["F", "C", "Dm", "Dm", "F", "C", "G", "A"],
)
CURSOR2 = dict(CURSOR, drums="industrial", bass="drive", bass_type="pick", rhythm="chug")

SUPABASE = dict(
    bpm=[104, 124, 124], scale="E F# G A B C D#".split(), tonic=4, lead="brass", harm_lead="brass",
    rhythm="power", bass="oct", bass_type="pick", drums="rock", signature=("metal",), arp_from=9,
    intro_chord="Em", intro_hits=[0, 4], lead_gain=0.18, echo=1.0,
    A=M("E4:4 G4:2 A4:2 | B4:4 A4:2 G4:2 | E4:2 G4:2 B4:2 D5:2 | B4:8 |"
        "E5:3 D5:1 B4:4 | C5:3 B4:1 A4:4 | G4:2 A4:2 B4:2 G4:2 | E4:8"),
    B=M("C5:4 B4:2 A4:2 | B4:4 G4:4 | A4:2 B4:2 C5:2 E5:2 | D5:6 r:2 |"
        "E5:4 D5:2 C5:2 | B4:4 A4:4 | G4:2 A4:2 B4:2 D5:2 | E5:8"),
    chA=["Em", "G", "Em", "B", "Em", "Am", "G", "Em"], chB=["C", "G", "Am", "D", "C", "G", "D", "Em"],
)
SUPABASE2 = dict(SUPABASE, rhythm="chug", drums="industrial", signature=("metal", "stack"))

HUB = dict(
    bpm=[112, 112, 112], scale="F G A Bb C D E".split(), tonic=5, minor=False, lead="bell", harm_lead="musicbox",
    rhythm="piano", bass="walk", bass_type="sub", drums="funk", signature=(), arp_from=9,
    intro_chord="F", intro_hits=[0], lead_gain=0.17, echo=1.5,
    A=M("F5:2 A5:2 C6:2 A5:2 | Bb5:2 G5:2 E5:4 | F5:2 A5:2 C6:2 F6:2 | E6:4 C6:4 |"
        "D6:2 C6:2 Bb5:2 A5:2 | G5:2 A5:2 Bb5:4 | A5:2 G5:2 F5:2 E5:2 | F5:8"),
    B=M("A5:3 Bb5:1 C6:4 | D6:3 C6:1 Bb5:4 | A5:2 C6:2 F6:2 E6:2 | D6:6 r:2 |"
        "Bb5:2 D6:2 F6:2 D6:2 | C6:2 A5:2 F5:4 | G5:2 A5:2 Bb5:2 E5:2 | F5:8"),
    chA=["F", "C", "F", "C", "Bb", "C", "F", "F"], chB=["F", "Bb", "F", "Gm", "Bb", "F", "C", "F"],
)


# ---------------------------------------------------------------- layers

def layer_chatgpt(level):
    def lay(tr, song, E8, t0, secs, power=1.0):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 64)
            tones = (notes[:3] + [notes[0] + 12])
            # typing arpeggio: 16ths running up the chord with key clicks under it
            step = E8 / 2
            for i in range(BAR * 2):
                if level == 1 and i % 4 == 3:
                    continue
                tr.add(tb + i * step, bm.arp_note(tones[i % 4] + (12 if level == 2 and i >= BAR else 0), step * 0.9, 0.25), 0.35 if i % 2 else -0.35, 0.05)
                tr.add(tb + i * step + 0.004, key_click(0.8), 0.6 if i % 2 else -0.6, 0.06 if level == 2 else 0.04)
            if level == 2 and first:
                tr.add(tb, CRASH, 0, 0.18)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.05 * level)
    return lay


def layer_claude(level):
    def lay(tr, song, E8, t0, secs, power=1.0):
        BAR = song.bar
        bars = bars_of(secs)
        for k, (ch, first, last) in enumerate(bars):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 52)
            grow = 0.6 + 0.4 * (k % 8) / 7.0                      # the chords grow through each half
            tr.add(tb, swell(notes[:3] + [notes[0] + 12], BAR * E8 * 0.98, 0.9), 0, 0.13 * grow)
            tr.add(tb, sm.choir([n + 12 for n in notes[:3]], BAR * E8 * 0.98, att=0.6), 0, 0.06 * grow)
            if level == 2:
                tr.add(tb, sm.timpani(root - 12 if root >= 50 else root, 0.9), 0, 0.22)
                tr.add(tb + 4 * E8, sm.timpani(root - 12 if root >= 50 else root, 0.6), 0, 0.14)
                for i in range(0, BAR, 2):
                    tr.add(tb + i * E8, bm.arp_note(notes[(i // 2) % 3] + 12, E8 * 1.6, 0.5), 0.3, 0.035)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.04 * level)
    return lay


def layer_gemini(level):
    def lay(tr, song, E8, t0, secs, power=1.0):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 64)
            up = notes[:3] + [notes[0] + 12]
            down = [notes[0] + 12, notes[2], notes[1], notes[0]]
            step = E8 / 2
            if level == 1:
                # twins in unison: the blue voice up (left) and the pink voice a third above (right)
                for i in range(BAR * 2):
                    tr.add(tb + i * step, bm.arp_note(up[i % 4], step * 0.9, 0.125), -0.65, 0.04)
                    tr.add(tb + i * step, bm.arp_note(up[i % 4] + 4, step * 0.9, 0.25), 0.65, 0.03)
            else:
                # call / response: one bar the blue twin (left, up), the next the pink twin (right, down)
                blue = k % 2 == 0
                seq = up if blue else down
                for i in range(BAR * 2):
                    tr.add(tb + i * step, bm.arp_note(seq[i % 4] + (0 if blue else 12), step * 0.9, 0.125 if blue else 0.25),
                           -0.75 if blue else 0.75, 0.05)
                tr.add(tb, bm.inst_lead("bell", root + 24, E8 * 2), -0.6 if blue else 0.6, 0.04)
            if first:
                tr.add(tb, sm.boom(33, 1.2), 0, 0.12 * level)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.05 * level)
    return lay


def layer_cursor(level):
    def lay(tr, song, E8, t0, secs, power=1.0):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 64)
            # tight typing: bursts of key clicks (denser and steadier in p2)
            n_keys = BAR * (3 if level == 2 else 2)
            for i in range(n_keys):
                if level == 1 and rng.random() < 0.3:
                    continue
                at = tb + i * BAR * E8 / n_keys + float(rng.uniform(0, 0.012))
                tr.add(at, key_click(float(rng.uniform(0.6, 1.2))), float(rng.uniform(-0.6, 0.6)), 0.08)
            # blinking cursor: on/off on the beat (beats 2 and 4; p2 every beat)
            for i in (range(0, BAR, 2) if level == 2 else (2, 6)):
                tr.add(tb + i * E8, blink(notes[0] + 24, E8 * 0.7), 0.25, 0.06)
            if level == 2 and k % 2 == 1:
                tr.add(tb + 6 * E8, zap(root + 12, 0.2), -0.3, 0.06)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.04 * level)
    return lay


def layer_supabase(level):
    def lay(tr, song, E8, t0, secs, power=1.0):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 40)
            # mechanical stomp: beats 1 and 3 (p2: every beat)
            for i in (range(0, BAR, 2) if level == 2 else (0, 4)):
                tr.add(tb + i * E8, STOMP, 0, 0.32 if i in (0, 4) else 0.2)
            # heavy electric bass: a distorted saw pulse under the band's bass
            for i in range(0, BAR, 1 if level == 2 else 2):
                n = int(E8 * 0.9 * SR); tt = np.arange(n) / SR
                x = np.tanh(sw(hz(root - 12) * tt) * 4.0) * np.exp(-tt * 4)
                tr.add(tb + i * E8, lp(x, 3), 0, 0.12)
            if k % 2 == 1 or level == 2:
                tr.add(tb + 7 * E8, zap(root + 24, 0.25), 0.4, 0.07)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.05 * level)
    return lay


def layer_hub(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 64)
        for i in (1, 3, 5, 7):                                    # light off-beat sparkles
            tr.add(tb + i * E8, bm.arp_note(notes[(i // 2) % 3] + 12, E8 * 0.8, 0.25), 0.5 if i % 4 == 1 else -0.5, 0.025)
        if k % 4 == 0:
            tr.add(tb, sm.choir(notes[:3], BAR * E8 * 0.98, att=0.5), 0, 0.05)


# ---------------------------------------------------------------- stings and hits

def roar_hit(kind, spec):
    """Short hit for the intro card / overdrive: a boom with the boss's own colour on top."""
    tr = Track(2.4)
    tr.add(0, sm.boom(28, 1.8), 0, 0.8)
    tr.add(0, CRASH, 0, 0.35)
    song = Song(spec)
    root, notes = chord(song, spec["intro_chord"], 52)
    if kind == "chatgpt":
        for i in range(10):
            tr.add(0.05 + i * 0.035, key_click(1.2), 0.6 if i % 2 else -0.6, 0.3)
        tr.add(0.02, bm.inst_lead("pulse", root + 24, 0.6), 0, 0.25)
    elif kind == "claude":
        tr.add(0, swell(notes[:3] + [notes[0] + 12], 1.4, 0.05), 0, 0.5)
    elif kind == "gemini":
        tr.add(0, bm.inst_lead("bell", root + 24, 0.8), -0.7, 0.25)
        tr.add(0.12, bm.inst_lead("bell", root + 28, 0.8), 0.7, 0.25)
    elif kind == "cursor":
        for i in range(4):
            tr.add(i * 0.14, blink(root + 36, 0.1), 0.2, 0.35)
        tr.add(0.0, zap(root + 12, 0.4), 0, 0.3)
    elif kind == "supabase":
        tr.add(0, STOMP, 0, 0.9)
        tr.add(0.35, STOMP, 0, 0.7)
        tr.add(0.1, zap(root, 0.6), 0, 0.35)
    return echo(tr.L, tr.R, 0.16, 0.3, 0.2)


# ---------------------------------------------------------------- build

def seamless(L, R, start):
    """The loop body (from `start` s) ends exactly on its first sample: a 6 ms ramp removes the step that
    the random layers (key clicks, sparks) leave between the end of the second pass and its start."""
    s0 = int(round(start * SR))
    n = int(0.006 * SR)
    ramp = np.linspace(0.0, 1.0, n)
    for ch in (L, R):
        ch[-n:] += (ch[s0] - ch[-1]) * ramp
    return L, R


def build(out_wav):
    intros = {}
    order = lambda s: [(s["chA"], s["A"]), (s["chB"], s["B"])]
    jobs = [("chatgpt", CHATGPT, CHATGPT2, layer_chatgpt), ("claude", CLAUDE, CLAUDE2, layer_claude),
            ("gemini", GEMINI, GEMINI2, layer_gemini), ("cursor", CURSOR, CURSOR2, layer_cursor),
            ("supabase", SUPABASE, SUPABASE2, layer_supabase)]
    for kind, p1, p2, layer in jobs:
        L1, R1, intro = sm.render_phase(p1, 1, order(p1), 2, layer(1))
        L1, R1 = seamless(L1, R1, intro)
        intros[kind] = intro
        sm.save_at(out_wav, kind + "_p1", L1, R1, -15.6)
        L2, R2, _ = sm.render_phase(p2, 2, order(p2), 0, layer(2))
        L2, R2 = seamless(L2, R2, 0.0)
        sm.save_at(out_wav, kind + "_p2", L2, R2, -15.0)
        wl, wr = Song(p1).win()
        sm.save_at(out_wav, kind + "_win", wl, wr, -14.0)
        rl, rr = roar_hit(kind, p1)
        sm.save_at(out_wav, kind + "_roar", rl, rr, -13.0)
    hl, hr, _ = sm.render_phase(HUB, 1, order(HUB), 0, layer_hub)
    hl, hr = seamless(hl, hr, 0.0)
    sm.save_at(out_wav, "tech_hub", hl, hr, -16.5)
    return intros


def to_ogg(wav, ogg):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", ogg], check=True)


if __name__ == "__main__":
    keep = sys.argv[sys.argv.index("--wav-dir") + 1] if "--wav-dir" in sys.argv else None
    tmp = keep or tempfile.mkdtemp()
    os.makedirs(tmp, exist_ok=True)
    intros = build(tmp)
    if shutil.which("ffmpeg") is None:
        sys.exit("ffmpeg not found: .wav files left in " + tmp)
    for f in sorted(os.listdir(tmp)):
        if not f.endswith(".wav"):
            continue
        name = f[:-4]
        dest = os.path.join(OUT_HUB if name == "tech_hub" else OUT_BOSSES, name + ".ogg")
        to_ogg(os.path.join(tmp, f), dest)
    print("MUSIC_INTRO:", ", ".join('"%s": %.4f' % (k, v) for k, v in intros.items()))
    if not keep:
        shutil.rmtree(tmp, ignore_errors=True)
