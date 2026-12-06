"""Música del boss 3 de la Historia, ROOTKIT (la planta del invernadero con el núcleo bajo tierra).

Un mismo tema en La dórico (tierra, folk) que la infección va transformando:

    rootkit_p1      USER: orgánico y de madera. Cuerdas pulsadas, marimba, bloques de madera, pads suaves
                    y algo que crece por debajo (un zumbido grave que sube despacio). Intro de 2 compases + loop.
    rootkit_p2      ADMIN: el mismo tema infectado. Debajo corre el "pulso de la botnet": un arpegio digital
                    en semicorcheas, apretado y siempre igual; la madera queda en los contratiempos.
    rootkit_p3      ROOT: pesado y enraizado. Zumbidos graves, percusión que cruje como madera que se parte,
                    coro grave y crujidos de raíces.
    rootkit_final1  la persecución bajo tierra: rápida, cuerdas pulsadas en ostinato, botnet y golpes secos.
    rootkit_final2  el tira y afloja: a 110 bpm cada blanca (1.09 s, lo que dura un tirón del QTE: aro de
                    0.85 s + 0.25 s de pausa) es un TIRÓN (golpe grave + crujido + coro); sube en cada compás.
    rootkit_win     cierre corto que resuelve en La mayor, con marimba.
    rootkit_roar    crujido grave de madera + gruñido de la tierra (boss_roar() de la arena).

Usa el motor de tools/boss_music.py (Song, instrumentos, batería), tools/boss_final_music.py (loops del final)
y las capas de tools/sudo_music.py (coro, timbales, subidas). Las melodías son nuevas. Los loops salen de la
SEGUNDA vuelta de cada render (las colas de la primera vuelta entran al principio): no hay clic en el loop.
Mismo volumen que PHISHING.
Uso: python tools/rootkit_music.py <carpeta_salida>   (luego .ogg con ffmpeg -c:a libvorbis -q:a 6)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boss_music as bm
import boss_final_music as bfm
import sudo_music as sm
from boss_music import SR, Track, Song, echo, lp, env, sw, sq, hz, KICK, SNARE, M

rng = np.random.default_rng(31)

# ---------------------------------------------------------------- sonidos propios


def pluck(m, dur, bright=1.0):
    """Cuerda pulsada: armónicos que se apagan más rápido cuanto más agudos + golpe de púa."""
    n = int((dur + 0.6) * SR); t = np.arange(n) / SR
    f = hz(m)
    x = np.zeros(n)
    h = 1
    while f * h < 6000 and h <= 12:
        x += np.sin(2 * np.pi * f * h * t + h) / h ** (1.3 / bright) * np.exp(-t * (1.6 + 1.1 * h))
        h += 1
    nz = rng.uniform(-1, 1, n)
    x += (nz - lp(nz, 3)) * np.exp(-t * 90) * 0.25
    return x * env(n, 0.002, 0.01, 1.0, 0.25, int(dur * SR) + int(0.25 * SR))


def marimba(m, dur=0.6):
    """Marimba: fundamental redonda + el parcial de ~4x que se apaga enseguida + golpe de maza."""
    n = int((dur + 0.5) * SR); t = np.arange(n) / SR
    f = hz(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 16)
    x += 0.15 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 40)
    return x * env(n, 0.001, 0.01, 1.0, 0.1, n - int(0.1 * SR))


def woodblock(f=880.0):
    n = int(0.18 * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.52 * t)) * np.exp(-t * 55)


def shaker():
    n = int(0.08 * SR); t = np.arange(n) / SR
    nz = rng.uniform(-1, 1, n)
    return (nz - lp(nz, 2)) * np.sin(np.pi * t / 0.08) ** 2


def grow(root, dur):
    """Algo que crece por debajo: zumbido grave que sube medio tono a lo largo de `dur`, con un vaivén."""
    n = int((dur + 0.3) * SR); t = np.arange(n) / SR
    k = np.clip(t / dur, 0, 1)
    f = hz(root - 12) * 2 ** (k / 12)
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) + 0.4 * sw(ph * 1.003) + 0.25 * np.sin(4 * np.pi * ph * 1.001)
    x = lp(x, 18) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.35 * t))
    return x * env(n, 0.8, 0.2, 0.9, 0.3, int(dur * SR))


def botnet(m, dur):
    """Nota del pulso de la botnet: pulso fino con pocos niveles (digital), corto y seco."""
    n = int((dur + 0.02) * SR); t = np.arange(n) / SR
    x = 0.7 * sq(hz(m) * t, 0.25) + 0.3 * sq(hz(m) * 2 * t, 0.5)
    x = np.round(x * 2) / 2
    return lp(x, 2) * env(n, 0.001, 0.03, 0.55, 0.01, int(dur * SR))


def crack():
    """Madera que se parte: chasquido de ruido brillante y un par de astillas."""
    n = int(0.5 * SR); t = np.arange(n) / SR
    nz = rng.uniform(-1, 1, n)
    x = (nz - lp(nz, 3)) * np.exp(-t * 35)
    for d in (0.025, 0.06):
        k = int(d * SR)
        x[k:] += (nz[: n - k] - lp(nz[: n - k], 3)) * np.exp(-t[: n - k] * 70) * 0.6
    body = np.sin(2 * np.pi * 140 * t) * np.exp(-t * 18)
    return x * 0.8 + body * 0.5


def creak(dur, r0=18.0, r1=6.0, f=170.0):
    """Crujido de madera/raíz: tren de pulsos (pega-suelta) que se frena, cada uno hace sonar la madera."""
    n = int((dur + 0.3) * SR)
    x = np.zeros(n)
    g = int(0.05 * SR); tg = np.arange(g) / SR
    grain = (np.sin(2 * np.pi * f * tg) + 0.6 * np.sin(2 * np.pi * f * 2.7 * tg)) * np.exp(-tg * 70)
    pos = 0.0
    while pos < dur:
        k = int(pos * SR)
        a = 0.6 + 0.4 * rng.random()
        x[k: k + g] += grain[: len(x[k: k + g])] * a
        rate = r0 + (r1 - r0) * pos / dur
        pos += (1.0 / rate) * (0.7 + 0.6 * rng.random())
    return x * env(n, 0.05, 0.1, 0.9, 0.2, int(dur * SR))


def rumble(notes, dur):
    """Zumbido grave de tierra (fase 3): senos y sierras muy filtradas."""
    n = int((dur + 0.2) * SR); t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * hz(m) * d * t + d) + 0.4 * sw(hz(m) * d * t + d)
            for m in notes for d in (0.996, 1.0, 1.004)) / (3 * len(notes))
    return lp(np.tanh(x * 1.6), 30) * env(n, 0.3, 0.1, 0.9, 0.2, int(dur * SR))


CRACK = crack()

# ---------------------------------------------------------------- tema

SC = "A B C D E F# G".split()   # La dórico
TONIC = 9   # La

A = M("A4:2 C5:1 D5:1 E5:3 D5:1 | C5:2 B4:1 A4:1 B4:4 | G4:2 B4:1 C5:1 D5:3 E5:1 | F#5:2 E5:2 D5:4 |"
      "A4:2 C5:1 D5:1 E5:3 G5:1 | F#5:2 E5:1 D5:1 E5:4 | D5:2 C5:2 B4:2 G4:2 | A4:6 r:2")
B = M("E5:3 F#5:1 G5:2 A5:2 | G5:2 E5:2 D5:4 | C5:3 D5:1 E5:2 G5:2 | F#5:4 D5:4 |"
      "E5:3 F#5:1 G5:2 B5:2 | A5:3 G5:1 F#5:2 E5:2 | D5:2 E5:2 F#5:2 D5:2 | E5:8")
CH_A = ["Am", "Em", "G", "D", "Am", "D", "G", "Am"]
CH_B = ["C", "G", "Am", "D", "C", "D", ("G", "D"), "E"]

P1 = dict(  # USER: madera, orgánico
    bpm=[96, 96, 96], scale=SC, tonic=TONIC, lead="bell", harm_lead="bell", double=False,
    rhythm="pad", bass="pedal", bass_type="sub", drums="baroque", signature=(),
    arp_from=4, intro_chord="Am", intro_hits=[0], lead_gain=0.05, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
P2 = dict(  # ADMIN: el mismo tema, infectado
    bpm=[112, 112, 112], scale=SC, tonic=TONIC, lead="cold", harm_lead="cold",
    rhythm="stab", stab_at=(0, 3, 6), bass="drive", bass_type="pick", drums="industrial",
    signature=(), arp_from=4, intro_chord="Am", lead_gain=0.16, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
P3 = dict(  # ROOT: pesado, enraizado
    bpm=[92, 92, 92], scale=SC, tonic=TONIC, lead="brass", harm_lead="brass",
    rhythm="power", bass="oct", bass_type="pick", drums="rock",
    signature=(), arp_from=4, intro_chord="Am", lead_gain=0.19, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
CHASE = dict(P2)
CHASE.update(lead="guitar", harm_lead="brass", rhythm="chug", bass="drive", drums="industrial", lead_gain=0.17)
TUG = dict(P3)
TUG.update(drums="march", rhythm="power", bass="oct")

bars_of, halves = sm.bars_of, sm.halves


def chord(song, c, base=52):
    return song.chord_notes(c, base)


def melody(tr, song, E8, t0, secs, fn, gain, up=0, pan=-0.15):
    """Toca la melodía de las secciones con el instrumento `fn(m, dur)` (una vuelta, desde t0)."""
    BAR = song.bar
    b = 0
    for _, mel in secs:
        for bar_notes in mel:
            pos = 0.0
            for m, d in bar_notes:
                if m is not None:
                    tr.add(t0 + (b * BAR + pos) * E8, fn(m + up, d * E8 * 0.95), pan, gain)
                pos += d
            b += 1


# ---------------------------------------------------------------- capas por fase

def layer_p1(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    melody(tr, song, E8, t0, secs, pluck, 0.17)
    melody(tr, song, E8, t0, secs, lambda m, d: marimba(m + 12, 0.4), 0.035, pan=0.4)
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 45)
        for i, j in ((0, 0), (3, 1), (6, 2), (7, 1)):          # marimba que arpegia el acorde
            tr.add(tb + i * E8, marimba(notes[j % len(notes)] + 12, 0.5), 0.3, 0.07)
        for i in (2, 6):
            tr.add(tb + i * E8, woodblock(880 if i == 2 else 660), -0.4, 0.06)
        for i in range(BAR):
            tr.add(tb + i * E8, shaker(), 0.5, 0.025 if i % 2 else 0.04)
        if k % 4 == 0:                                       # algo crece por debajo, cada 4 compases
            tr.add(tb, grow(root, 4 * BAR * E8), 0, 0.1)
        if first:
            tr.add(tb, sm.boom(28, 2.0), 0, 0.12)


def layer_p2(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    melody(tr, song, E8, t0, secs, pluck, 0.07, pan=0.3)     # la madera queda de fondo
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        for h, c in enumerate(halves(ch)):
            root, notes = chord(song, c, 57)
            tones = [notes[0], notes[1], notes[2], notes[0] + 12]
            for s in range(BAR):                             # pulso de la botnet: semicorcheas, siempre igual
                at = tb + (h * BAR / 2 + s / 2) * E8
                tr.add(at, botnet(tones[s % 4] + 12, E8 / 2 * 0.8), 0.45 if s % 2 else -0.45, 0.05)
        root, notes = chord(song, halves(ch)[0], 45)
        for i in (1, 3, 5, 7):
            tr.add(tb + i * E8, marimba(notes[(i // 2) % 3] + 12, 0.3), 0.3, 0.05)
        tr.add(tb + 6 * E8, woodblock(700), -0.4, 0.05)
        if k % 4 == 0:
            tr.add(tb, grow(root, 4 * BAR * E8), 0, 0.08)
        if k % 4 == 3:                                       # la botnet se traba: tartamudeo digital
            for r in range(6):
                tr.add(tb + 6 * E8 + r * E8 / 3, botnet(notes[0] + 24, E8 / 4), 0, 0.06)
        if last:
            tr.add(tb, sm.riser(BAR * E8), 0, 0.06)


def layer_p3(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 40)
        tr.add(tb, rumble([root, root + 7], BAR * E8), 0, 0.16)
        tr.add(tb, sm.boom(28, 2.0), 0, 0.3 * power)
        for i in (2, 6):                                     # madera que se parte en los tiempos fuertes
            tr.add(tb + i * E8, CRACK, -0.25 if i == 2 else 0.25, 0.16)
        tr.add(tb, sm.choir([n - 12 for n in notes[:3]], BAR * E8 * 0.98, att=0.35), 0, 0.15)
        if k % 2 == 1:
            tr.add(tb + 4 * E8, creak(1.4, 22, 5, 130), rng.uniform(-0.5, 0.5), 0.12)
        for s in range(0, BAR, 2):                           # la botnet sigue ahí, lejos y aguda
            tr.add(tb + s * E8, botnet(notes[(s // 2) % 3] + 36, E8 * 0.4), 0.6, 0.02)
        if last:
            tl = root - 12 if root - 12 >= 33 else root
            for r in range(12):
                tr.add(tb + 4 * E8 + r * E8 / 3, sm.timpani(tl, 0.3), 0, 0.1 + 0.025 * r)


def render(spec, level, secs, intro, layer):
    return sm.render_phase(spec, level, secs, intro, layer)


# ---------------------------------------------------------------- final

def _final(spec, bpm, extra, layer_fn):
    """Loop del final: el tema a `bpm` (bfm.loop) + capas propias; las dos vueltas, se usa la segunda."""
    spec = dict(spec)
    spec["bpm"] = [bpm] * 3
    song = Song(spec)
    secs = [(spec["chB"], spec["B"]), (spec["chA"], spec["A"])]
    L, R = bfm.loop(spec, bpm, extra)
    E8 = song.e8(3)
    t_bar = song.bar * E8
    bars = sum(len(c) for c, _ in secs)
    tr = Track(2 * bars * t_bar + 4.0)
    for rep in range(2):
        layer_fn(tr, song, E8, rep * bars * t_bar, secs)
    oL, oR = echo(tr.L, tr.R, E8 * 3, 0.3, 0.15)
    n_body = int(bars * t_bar * SR)
    oL, oR = oL[n_body: 2 * n_body], oR[n_body: 2 * n_body]
    m = min(len(L), len(oL))
    return L[:m] + oL[:m] * 0.85, R[:m] + oR[:m] * 0.85


def final_chase():
    """La persecución: ostinato de cuerdas pulsadas en semicorcheas, botnet, golpes secos y crujidos."""
    def lay(tr, song, E8, t0, secs):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 45)
            pat = [0, 2, 1, 2, 0, 2, 1, 3]
            tones = notes[:3] + [notes[0] + 12]
            for s in range(2 * BAR):
                tr.add(tb + s * E8 / 2, pluck(tones[pat[s % 8]] + 12, E8 / 2, 1.4), -0.35, 0.06 if s % 2 else 0.09)
                tr.add(tb + s * E8 / 2, botnet(tones[(s + 2) % 4] + 24, E8 / 2 * 0.7), 0.45, 0.03)
            for i in (2, 6):
                tr.add(tb + i * E8, CRACK, 0, 0.13)
            if k % 2 == 1:
                tr.add(tb + 4 * E8, creak(0.9, 30, 10, 150), 0.4, 0.08)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.1)
    return _final(CHASE, 152, 1, lay)


def final_tug():
    """El tira y afloja: cada blanca (1.09 s a 110 bpm) un TIRÓN; cada compás sube un poco más."""
    def lay(tr, song, E8, t0, secs):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 40)
            rise = k % 8                                        # 8 compases subiendo, luego vuelve a empezar
            for h in (0, 4):                                    # el tirón: golpe + madera + coro
                at = tb + h * E8
                tr.add(at, sm.boom(28 + rise // 2, 1.0), 0, 0.3 + 0.02 * rise)
                tr.add(at, CRACK, 0.2 if h else -0.2, 0.1 + 0.01 * rise)
                tr.add(at, sm.choir([n + rise for n in notes[:2]], E8 * 1.6, att=0.04), 0, 0.08 + 0.012 * rise)
                tr.add(at + E8 * 2, creak(E8 * 1.8, 30 + 4 * rise, 12, 140 + 10 * rise), 0.3, 0.07)
            tr.add(tb, sm.timpani(root - 12 + [0, 2, 3, 5, 7, 8, 10, 12][rise] if root - 12 >= 33 else root, 0.6), 0, 0.12)
            if rise == 7:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.12)
    return _final(TUG, 110, 2, lay)


def win():
    """Cierre: el tema lento resuelve en La mayor, con marimba y cuerdas."""
    wl, wr = Song(P1).win()
    tr = Track(len(wl) / SR + 1)
    end = len(wl) / SR - 3.4
    for k, m in enumerate((57, 61, 64, 69, 73, 76)):          # arpegio de La mayor en marimba
        tr.add(end + k * 0.07, marimba(m + 12, 1.6), (k - 2.5) * 0.15, 0.12)
        tr.add(end + k * 0.07, pluck(m, 1.6), (2.5 - k) * 0.15, 0.08)
    tr.add(end, woodblock(880), 0, 0.12)
    n = len(wl)
    return wl + tr.L[:n], wr + tr.R[:n]


def roar():
    """Crujido grave de madera que se retuerce + gruñido de la tierra que se abre."""
    d = 2.8
    n = int(d * SR); t = np.arange(n) / SR
    f = 46 + 20 * np.sin(np.pi * np.clip(t / 1.8, 0, 1)) - 6 * t
    ph = np.cumsum(f) / SR
    x = sw(ph) + 0.6 * sw(ph * 1.013 + 0.2) + 0.5 * sw(ph * 0.5)
    x *= 1 + 0.55 * np.sin(2 * np.pi * 17 * t)                   # raspado
    growl = np.tanh(lp(x, 8) * 2.4) * env(n, 0.1, 0.2, 0.9, 0.9, n - int(0.9 * SR))
    tr = Track(d + 1.5)
    tr.add(0, growl, 0, 0.8)
    tr.add(0.05, creak(2.4, 40, 4, 95), -0.2, 0.9)                # la madera cruje, cada vez más lento
    tr.add(0.3, creak(1.8, 25, 6, 160), 0.3, 0.5)
    tr.add(0, sm.boom(26, 2.2), 0, 0.7)
    for at in (0.4, 1.1, 1.7):
        tr.add(at, CRACK, rng.uniform(-0.5, 0.5), 0.5)
    L, R = echo(tr.L, tr.R, 0.17, 0.3, 0.22)
    return L, R


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    order = [(CH_A, A), (CH_B, B)]
    L1, R1, intro = render(P1, 1, order, 2, layer_p1)
    print("intro p1 = %.4f s" % intro)
    sm.save_at(out, "rootkit_p1", L1, R1, -15.6)
    L2, R2, _ = render(P2, 2, order, 0, layer_p2)
    sm.save_at(out, "rootkit_p2", L2, R2, -15.0)
    L3, R3, _ = render(P3, 3, order[::-1], 0, layer_p3)
    sm.save_at(out, "rootkit_p3", L3, R3, -14.4)
    L, R = final_chase()
    sm.save_at(out, "rootkit_final1", L, R, -14.0)
    L, R = final_tug()
    sm.save_at(out, "rootkit_final2", L, R, -14.4)
    L, R = win()
    sm.save_at(out, "rootkit_win", L, R, -14.0)
    L, R = roar()
    sm.save_at(out, "rootkit_roar", L, R, -13.0)
