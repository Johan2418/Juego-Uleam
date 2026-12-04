"""Música adaptativa del boss 1 de la Historia, MEMORY LEAK (metal líquido gris).

Idea: un mismo tema en Re menor armónico (el "leak") que nunca cambia de tonalidad ni de tempo, y encima
una capa que cambia según la FORMA que tomó el metal en esa fase. Como cada pelea saca 3 de las 6 formas
al azar, la música siempre encaja con lo que se ve:

    heroe     aventura: flauta, arpa en semicorcheas y destellos de campana
    agente    táctico: sintetizador con compuerta, clics de aro y chispazos
    campeon   forja: metales, yunque en 1 y 3, coro grave y redobles de tom
    aguijon   reino subterráneo: cuerdas tristes, pizzicato y caja de música
    vengador  héroe de cómic: trompas, redoble de marcha y timbales
    bio       horror: piano desafinado, notas disonantes, latido y sirena grave

Base común (todas las formas): bajo líquido que ondula, gotas metálicas, y bips de memoria que se ACUMULAN
compás a compás (la memoria se llena y nunca se libera: 1, 2, 3... 8 bips y vuelve a empezar). Desde la
fase 2 entra el yunque en 3+3+2 (golpe industrial), y en la fase 3 coro y redobles de timbal.

Genera en <carpeta>:
    leak_p1/p2/p3_<forma>.wav   18 loops (fase x forma); boss_leak.gd elige el de la forma actual
    leak_p1/p2/p3.wav           versión sin forma (respaldo, usa "heroe")
    leak_final1.wav             choque de puños (timbales, coro, yunque, cada vez más tenso)
    leak_final2.wav             lluvia de polvo estelar (coro cósmico y campanas que caen)
    leak_epic.wav               llegan Sudo y Astra (cierre épico en Re mayor)
    leak_win.wav                victoria
Uso: python tools/leak_music.py <carpeta_salida>   (luego .ogg con ffmpeg -c:a libvorbis -q:a 6)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boss_music as bm
import boss_final_music as bfm
import sudo_music as sm
from boss_music import (SR, Track, Song, echo, inst_chord, arp_note, lp, env, sw, tri, sq, hz, phase_of,
                        KICK, SNARE, HAT, CRASH, METAL, ECG, M)

rng = np.random.default_rng(1)

# ---------------------------------------------------------------- instrumentos nuevos

_orig_lead = bm.inst_lead


def inst_lead(kind, m, dur):
    if kind not in ("flute", "strings", "horn", "piano", "synth"):
        return _orig_lead(kind, m, dur)
    tail = {"piano": 0.8, "strings": 0.25}.get(kind, 0.12)
    n = int((dur + tail) * SR)
    t = np.arange(n) / SR
    f = hz(m)
    sus = int(dur * SR)
    if kind == "flute":      # flauta: seno con soplo y vibrato tardío
        ph = phase_of(f, t, 0.014, 0.18, 5.2)
        x = np.sin(2 * np.pi * ph) + 0.18 * np.sin(4 * np.pi * ph) + 0.05 * np.sin(6 * np.pi * ph)
        x += 0.06 * lp(rng.uniform(-1, 1, n), 4) * np.exp(-t * 6)
        return x * env(n, 0.04, 0.1, 0.85, 0.1, sus)
    if kind == "strings":    # sección de cuerdas: sierras desafinadas, filtradas, arco lento
        ph = phase_of(f, t, 0.012, 0.25, 5.0)
        x = sw(ph) + sw(ph * 1.004 + 0.3) + sw(ph * 0.997 + 0.6)
        return lp(x, 7) * env(n, 0.09, 0.1, 0.9, 0.25, sus) / 2.2
    if kind == "horn":       # trompa: redonda, con brillo que abre al atacar
        ph = phase_of(f, t, 0.008, 0.25, 5.0)
        x = np.tanh((sw(ph) + 0.5 * sw(ph * 1.003)) * 0.9)
        x = 0.6 * lp(x, 9) + 0.4 * lp(x, 3) * np.exp(-t * 5)
        return x * env(n, 0.05, 0.12, 0.85, 0.12, sus)
    if kind == "piano":      # piano viejo y desafinado (horror)
        x = sum(a * np.sin(2 * np.pi * f * h * (1 + 0.0009 * h * h) * t + h) * np.exp(-t * (1.6 + h))
                for h, a in ((1, 1.0), (2, 0.5), (3, 0.3), (4, 0.15)))
        x += 0.5 * np.sin(2 * np.pi * f * 1.012 * t) * np.exp(-t * 2.2)
        return x * env(n, 0.002, 0.02, 1.0, 0.3, sus + int(0.5 * SR)) * 0.8
    if kind == "synth":      # sintetizador táctico: sierra + pulso con filtro que se cierra
        ph = phase_of(f, t, 0.006)
        x = sw(ph) + 0.6 * sq(ph * 1.005, 0.3)
        x = 0.55 * lp(x, 2) * np.exp(-t * 7) + 0.45 * lp(x, 6)
        return x * env(n, 0.004, 0.08, 0.75, 0.06, sus)


bm.inst_lead = bfm.inst_lead = sm.inst_lead = inst_lead


def drip(m):
    """Gota de metal líquido: tono que sube de golpe y se apaga."""
    n = int(0.35 * SR); t = np.arange(n) / SR
    f = hz(m) * (0.55 + 0.45 * (1 - np.exp(-t * 45)))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 16) * 0.8


def blip(m):
    n = int(0.06 * SR); t = np.arange(n) / SR
    return sq(hz(m) * t, 0.25) * np.exp(-t * 50) * 0.5


def liquid(notes, dur, wob):
    """Colchón líquido: sierras graves cuyo brillo ondula (como mercurio que se mueve)."""
    n = int((dur + 0.15) * SR); t = np.arange(n) / SR
    x = sum(sw(hz(m) * d * t + d) for m in notes for d in (0.994, 1.0, 1.006)) / (3 * len(notes))
    k = 0.5 + 0.5 * np.sin(2 * np.pi * wob * t - np.pi / 2)
    y = lp(x, 30) * (1 - k) + lp(x, 5) * k
    return y * env(n, 0.06, 0.1, 0.9, 0.15, int(dur * SR))


def pluck(m, dur=0.6, bright=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    f = hz(m)
    x = sum(np.sin(2 * np.pi * f * h * t) * np.exp(-t * (2.5 + h * 2.2 / bright)) / h for h in range(1, 7))
    return x * env(n, 0.002, 0.01, 1.0, 0.05, n)


def rim():
    n = int(0.05 * SR); t = np.arange(n) / SR
    x = rng.uniform(-1, 1, n)
    return (x - lp(x, 6)) * np.exp(-t * 90) + 0.4 * np.sin(2 * np.pi * 1700 * t) * np.exp(-t * 70)


RIM = rim()

# ---------------------------------------------------------------- tema

SCALE = "D E F G A Bb C#".split()
BASE = dict(
    bpm=[144, 144, 152], scale=SCALE, tonic=2, lead="horn", harm_lead="cold",
    rhythm="power", bass="oct", bass_type="sub", drums="industrial", signature=("hex",),
    arp_from=2, intro_chord="Dm", lead_gain=0.21, echo=1.5,
    A=M("D5:2 A4:1 D5:1 F5:2 E5:2 | D5:1 C#5:1 D5:1 E5:1 A4:4 | Bb4:2 D5:1 F5:1 A5:2 G5:2 | F5:2 E5:2 C#5:4 |"
        "D5:2 A4:1 D5:1 F5:2 A5:2 | Bb5:3 A5:1 G5:2 F5:2 | E5:2 G5:2 Bb5:2 A5:2 | A5:1 G#5:1 G5:1 F#5:1 F5:2 E5:2"),
    B=M("F5:3 G5:1 A5:2 D6:2 | C#6:4 A5:4 | Bb5:3 A5:1 G5:2 F5:2 | E5:2 F5:2 G5:4 |"
        "A5:2 Bb5:2 C#6:2 E6:2 | F6:3 E6:1 D6:2 A5:2 | Bb5:2 G5:2 E5:2 C#5:2 | D5:4 A5:2 C#6:2"),
    chA=["Dm", "Dm", "Bb", "A", "Dm", "Gm", "C", "A"],
    chB=["Bb", "A", "Gm", "C", "A", "Dm", ("Gm", "A"), "A"],
)

FORMS = {
    "heroe":    dict(lead="flute", harm_lead="bell", rhythm="piano", drums="rock", bass="oct", lead_gain=0.24),
    "agente":   dict(lead="synth", harm_lead="cold", rhythm="stab", stab_at=(0, 3, 6), drums="industrial",
                     bass="drive", lead_gain=0.2),
    "campeon":  dict(lead="horn", harm_lead="brass", rhythm="power", drums="rock", bass="oct", bass_type="pick",
                     lead_gain=0.22),
    "aguijon":  dict(lead="strings", harm_lead="musicbox", rhythm="pad", drums="baroque", bass="pedal",
                     lead_gain=0.27, double=True),
    "vengador": dict(lead="horn", harm_lead="brass", rhythm="power", drums="march", bass="drive",
                     bass_type="pick", lead_gain=0.22),
    "bio":      dict(lead="piano", harm_lead="cold", rhythm="pad", drums="heart", bass="pedal", lead_gain=0.26,
                     double=False),
}


def spec_for(form):
    s = dict(BASE)
    s.update(FORMS[form])
    return s


bars_of, halves = sm.bars_of, sm.halves


def chord(song, c, base=52):
    return song.chord_notes(c, base)


# ---------------------------------------------------------------- capa base (el leak)

def base_layer(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 48)
        # colchón líquido que ondula
        tr.add(tb, liquid([root - 12, root - 5], BAR * E8, 0.5 + 0.25 * phase), 0, 0.09)
        # memoria que se llena: k+1 bips por compás (vuelve a 1 en cada sección)
        cnt = (k % 8) + 1
        hi = [n + 36 for n in notes] + [notes[0] + 48]
        for j in range(cnt):
            pos = BAR * 2 - cnt + j                      # se apilan hacia el final del compás
            tr.add(tb + pos * E8 / 2, blip(hi[(j * 2 + k) % len(hi)]), (-0.6 if j % 2 else 0.6), 0.016 + 0.003 * cnt)
        # gotas de metal
        for _ in range(1 + (phase >= 2)):
            pos = int(rng.integers(0, BAR * 2))
            tr.add(tb + pos * E8 / 2, drip(int(rng.choice(hi)) - 12), rng.uniform(-0.8, 0.8), 0.06)
        if first:
            tr.add(tb, sm.boom(root - 24 if root - 24 >= 28 else root - 12, 1.6), 0, 0.3)
            tr.add(tb, CRASH, 0.3, 0.1)
        # yunque industrial en 3+3+2 desde la fase 2
        if phase >= 2:
            for i in (0, 3, 6):
                tr.add(tb + i * E8, METAL, -0.3 if i == 3 else 0.3, 0.05 if i else 0.07)
        if phase >= 3:
            tr.add(tb, sm.choir(notes[:3], BAR * E8 * 0.98), 0, 0.13)
        if last:
            tr.add(tb, sm.riser(BAR * E8), 0, 0.05 + 0.03 * phase)
            if phase >= 3:
                tl = root - 12 if root - 12 >= 36 else root
                for r in range(16):
                    tr.add(tb + 4 * E8 + r * E8 / 4, sm.timpani(tl, 0.3), 0, 0.1 + 0.022 * r)


# ---------------------------------------------------------------- capas por forma

def layer_heroe(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        for h, c in enumerate(halves(ch)):
            root, notes = chord(song, c, 60)
            seq = notes + [notes[0] + 12, notes[1] + 12, notes[0] + 12] + notes[::-1][:2]
            for i in range(BAR):                          # arpa en semicorcheas (medio compás)
                tr.add(tb + h * BAR * E8 / 2 + i * E8 / 2, pluck(seq[i % len(seq)], 0.7), 0.5 - 0.12 * (i % 8), 0.06)
        if first or (phase >= 2 and k % 2 == 0):
            root, notes = chord(song, halves(ch)[0], 72)
            for i, m in enumerate(notes + [notes[0] + 12]):
                tr.add(tb + i * E8 / 3, bm.inst_lead("bell", m + 12, 0.3), -0.4 + 0.25 * i, 0.03)


def layer_agente(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    pad = Track(len(tr.L) / SR)
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        for h, c in enumerate(halves(ch)):
            root, notes = chord(song, c, 57)
            for i in range(BAR):                          # compuerta en semicorcheas
                if i % 4 != 3:
                    pad.add(tb + h * BAR * E8 / 2 + i * E8 / 2, sm.supersaw(notes, E8 * 0.4), 0.3 if i % 2 else -0.3, 0.45)
        for i in (1, 3, 5, 7) if phase >= 2 else (3, 7):
            tr.add(tb + i * E8, RIM, 0.5 if i % 4 == 1 else -0.5, 0.12)
        if rng.random() < 0.5:
            tr.add(tb + 7 * E8 + E8 / 2, sm.zap(94 + int(rng.integers(0, 6))), rng.uniform(-0.6, 0.6), 0.05)
        if last:
            for r in range(8):
                tr.add(tb + (4 + r / 2) * E8, RIM, 0, 0.06 + 0.02 * r)
    pm = sm.pump(len(pad.L), E8, 0.5)
    tr.L += pad.L * pm * 0.55
    tr.R += pad.R * pm * 0.55


def layer_campeon(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 45)
        tr.add(tb, METAL, 0.2, 0.13)                      # martillo de la forja
        tr.add(tb + 4 * E8, METAL, -0.2, 0.1)
        if phase >= 2:
            tr.add(tb + 6 * E8, METAL, 0.4, 0.06)
        tr.add(tb, sm.choir(notes[:3], BAR * E8 * 0.98, att=0.3), 0, 0.12)
        if first:
            tr.add(tb, inst_chord("pad", [n + 12 for n in notes], BAR * E8), 0, 0.05)
        if last:
            for r, m in enumerate((50, 47, 45, 43, 41, 40, 38, 36)):
                tr.add(tb + (4 + r / 2) * E8, bm.d_tom(m), 0.4 - 0.1 * r, 0.22)


def layer_aguijon(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 50)
        for m, p in zip(notes, (-0.5, 0, 0.5)):           # cuerdas sostenidas
            tr.add(tb, inst_lead("strings", m, BAR * E8 * 0.97), p, 0.06)
        for i in range(0, BAR, 1 if phase >= 2 else 2):   # pizzicato
            m = root - 12 + (7 if i % 4 == 2 else 0)
            tr.add(tb + i * E8, pluck(m if m >= 36 else m + 12, 0.25, 0.6), -0.3, 0.09)
        if k % 2 == 1:
            hi = [n + 24 for n in notes]
            for i, m in enumerate(hi[::-1]):
                tr.add(tb + (5 + i * 0.5) * E8, bm.inst_lead("musicbox", m, 0.4), 0.5, 0.035)


def layer_vengador(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 55)
        tl = root - 12 if root - 12 >= 36 else root
        tr.add(tb, sm.timpani(tl, 0.9), 0, 0.4)
        for at in (0, 3) if phase < 3 else (0, 3, 6):     # golpes de trompas
            for m, p in zip(notes, (-0.3, 0, 0.3)):
                tr.add(tb + at * E8, inst_lead("horn", m, E8 * 1.6), p, 0.045)
        if phase >= 2:
            for r in (5, 5.5, 6.5):
                tr.add(tb + r * E8, SNARE, 0.1, 0.05)
        if last:
            for r in range(16):
                tr.add(tb + 4 * E8 + r * E8 / 4, SNARE, 0, 0.04 + 0.012 * r)


def layer_bio(tr, song, E8, t0, secs, phase):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 50)
        # zumbido grave en Re con tritono que aparece y se va
        tr.add(tb, liquid([38, 44] if k % 4 == 3 else [38, 45], BAR * E8, 0.25), 0, 0.07)
        tr.add(tb, ECG, 0.2, 0.08)                         # latido
        tr.add(tb + E8 * 0.75, ECG, 0.2, 0.05)
        if phase >= 2:
            tr.add(tb + 4 * E8, ECG, -0.2, 0.07)
            tr.add(tb + 4.75 * E8, ECG, -0.2, 0.045)
        if rng.random() < (0.35 + 0.15 * phase):           # piano disonante (segunda menor)
            at = int(rng.integers(0, BAR))
            for m in (notes[0] + 12, notes[0] + 13, notes[2] + 12):
                tr.add(tb + at * E8, inst_lead("piano", m, E8 * 3), rng.uniform(-0.5, 0.5), 0.05)
        if first and phase >= 2:
            tr.add(tb, sm.siren(BAR * E8 * 2, 62), -0.4, 0.035)


LAYERS = {"heroe": layer_heroe, "agente": layer_agente, "campeon": layer_campeon, "aguijon": layer_aguijon,
          "vengador": layer_vengador, "bio": layer_bio}


def render(form, phase):
    spec = spec_for(form)
    secs = [(spec["chA"], spec["A"]), (spec["chB"], spec["B"])]
    if phase == 3:
        secs = secs[::-1]
    intro = 2 if phase == 1 else 0

    def layer(tr, song, E8, t0, secs_, power):
        base_layer(tr, song, E8, t0, secs_, phase)
        LAYERS[form](tr, song, E8, t0, secs_, phase)
    return sm.render_phase(spec, phase, secs, intro, layer)


# ---------------------------------------------------------------- final

def final_clash(bpm):
    """Choque de puños: tema a toda velocidad, timbales en cada tiempo fuerte, yunque y coro."""
    spec = spec_for("campeon")
    spec["bpm"] = [bpm] * 3
    song = Song(spec)
    secs = [(spec["chB"], spec["B"]), (spec["chA"], spec["A"])]
    L, R = bfm.loop(spec, bpm, 1)
    E8 = song.e8(3)
    t_bar = song.bar * E8
    bars = sum(len(c) for c, _ in secs)
    tr = Track(2 * bars * t_bar + 4.0)
    for rep in range(2):
        t0 = rep * bars * t_bar
        base_layer(tr, song, E8, t0, secs, 3)
        layer_vengador(tr, song, E8, t0, secs, 3)
        for k in range(bars):                               # golpe grave de choque cada 2 compases
            if k % 2 == 0:
                tr.add(t0 + k * t_bar, sm.boom(33, 1.2), 0, 0.22)
    oL, oR = echo(tr.L, tr.R, E8 * 3, 0.3, 0.15)
    n_body = int(bars * t_bar * SR)
    oL, oR = oL[n_body: 2 * n_body], oR[n_body: 2 * n_body]
    m = min(len(L), len(oL))
    return L[:m] + oL[:m] * 0.8, R[:m] + oR[:m] * 0.8


def final_stars(bpm):
    """Lluvia estelar: el tema en cuerdas con coro cósmico, timbales y campanas que caen como estrellas."""
    spec = spec_for("aguijon")
    spec.update(lead="strings", harm_lead="bell", drums="rock", rhythm="power", bass="oct")
    spec["bpm"] = [bpm] * 3
    song = Song(spec)
    secs = [(spec["chA"], spec["A"]), (spec["chB"], spec["B"])]
    L, R = bfm.loop(spec, bpm, 2)
    E8 = song.e8(3)
    t_bar = song.bar * E8
    bars = sum(len(c) for c, _ in secs)
    tr = Track(2 * bars * t_bar + 4.0)
    for rep in range(2):
        t0 = rep * bars * t_bar
        sm.layer_p3(tr, song, E8, t0, secs, 1.2)
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * t_bar
            root, notes = chord(song, halves(ch)[0], 72)
            for i in range(6):                              # estrellas: campanas que bajan
                m = notes[(5 - i) % 3] + 12 * (2 - i // 3)
                tr.add(tb + i * E8 * 0.66, bm.inst_lead("bell", m, 0.3), 0.7 - 0.28 * i, 0.03)
    oL, oR = echo(tr.L, tr.R, E8 * 3, 0.4, 0.22)
    n_body = int(bars * t_bar * SR)
    oL, oR = oL[n_body: 2 * n_body], oR[n_body: 2 * n_body]
    m = min(len(L), len(oL))
    return L[:m] + oL[:m] * 0.8, R[:m] + oR[:m] * 0.8


def epic_close():
    """Llegan Sudo y Astra: subida del puente y acorde enorme de Re mayor con coro, timbales y estrellas."""
    spec = spec_for("vengador")
    L, R = bfm.epic(spec, 160)
    tr = Track(len(L) / SR + 1)
    end = len(L) / SR - 4.2
    tonic = 50   # D3
    maj = [tonic, tonic + 4, tonic + 7, tonic + 12, tonic + 16]
    tr.add(end - 2.0, sm.riser(2.0), 0, 0.15)
    for r in range(24):
        tr.add(end - 1.5 + r * 1.5 / 24, sm.timpani(38, 0.3), 0, 0.12 + 0.02 * r)
    tr.add(end, sm.choir(maj, 3.4, att=0.08), 0, 0.5)
    tr.add(end, sm.timpani(38, 2.5), 0, 0.9)
    tr.add(end, sm.boom(30, 3.0), 0, 0.5)
    for k, m in enumerate([86, 90, 93, 98, 102, 105]):
        tr.add(end + 0.3 + k * 0.12, bm.inst_lead("bell", m, 0.4), 0.6 - 0.25 * k, 0.06)
    oL, oR = echo(tr.L, tr.R, 0.24, 0.4, 0.25)
    n = len(L)
    fade = np.ones(n); fade[-int(1.2 * SR):] = np.linspace(1, 0, int(1.2 * SR))
    return L + oL[:n] * fade, R + oR[:n] * fade


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    only = sys.argv[2:]
    db = {1: -15.6, 2: -15.0, 3: -14.4}
    for form in FORMS:
        if only and form not in only:
            continue
        for ph in (1, 2, 3):
            L, R, intro = render(form, ph)
            if ph == 1:
                print("intro p1 = %.4f s" % intro)
            sm.save_at(out, f"leak_p{ph}_{form}", L, R, db[ph])
            if form == "heroe":
                sm.save_at(out, f"leak_p{ph}", L, R, db[ph])
    if not only:
        wl, wr = Song(spec_for("vengador")).win()
        sm.save_at(out, "leak_win", wl, wr, -14.0)
        L, R = final_clash(162)
        sm.save_at(out, "leak_final1", L, R, -14.0)
        L, R = final_stars(150)
        sm.save_at(out, "leak_final2", L, R, -14.4)
        L, R = epic_close()
        sm.save_at(out, "leak_epic", L, R, -12.9)
