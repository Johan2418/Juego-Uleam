"""Música del boss 2 de la Historia, PHISHING (pez abisal del Lab. de biología marina).

Un mismo tema en Mi menor armónico (el abismo) que nunca cambia de tonalidad, y encima la "carnada":
un motivo dulce de caja de música (la luz del señuelo) que suena como un premio... y en la fase 3 se tuerce.

    phishing_p1      PHISHING: abisal y calmo pero inquieto. Ping de sonar, zumbido grave de las
                     profundidades, latido lento y la carnada en caja de música. Intro de 2 compases + loop.
    phishing_p2      SPEAR PHISHING: el mismo tema más rápido y tenso. Burbujas, golpes de vidrio que se
                     agrieta, bajo que empuja, ping de sonar el doble de seguido.
    phishing_p3      WHALING: oscuro y pesado. Metales graves, coro bajo, pulso enorme y lento; la carnada
                     se vuelve siniestra (una octava abajo, con tritono y desafinada).
    phishing_final1  te tragó la ballena / choque de mandíbulas: latido que se acelera y sube.
    phishing_final2  el rescate: crece hacia el mayor, esperanzador.
    phishing_epic    llegan Sudo y Astra: cierre épico en Mi mayor.
    phishing_win     victoria.
    phishing_roar    rugido de ballena / pez abisal (boss_roar() de la arena).

Usa el motor de tools/boss_music.py (Song, instrumentos, batería) y las capas de tools/sudo_music.py
(coro, timbales, subidas). Las melodías son nuevas. Los loops salen de la SEGUNDA vuelta de cada render
(las colas de la primera vuelta entran al principio), así no hay clic en el punto de loop.
Mismo volumen que el leak (-15.6 / -15.0 / -14.4 dB RMS por fase).
Uso: python tools/phishing_music.py <carpeta_salida>   (luego .ogg con ffmpeg -c:a libvorbis -q:a 6)
"""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import boss_music as bm
import boss_final_music as bfm
import sudo_music as sm
from boss_music import SR, Track, Song, echo, inst_chord, lp, env, sw, tri, hz, KICK, SNARE, CRASH, ECG, M

rng = np.random.default_rng(27)

# ---------------------------------------------------------------- sonidos propios


def sonar(m=86, dur=1.4):
    """Ping de sonar: seno puro que cae un poco de tono y se apaga lento, con un brillo al principio."""
    n = int(dur * SR); t = np.arange(n) / SR
    f = hz(m) * (1 - 0.03 * (1 - np.exp(-t * 6)))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.2 * np.sin(4 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 18)
    return x * np.exp(-t * 3.2) * env(n, 0.004, 0.01, 1.0, 0.05, n)


def bubble(m=None):
    """Burbuja: seno corto que sube rápido de tono."""
    m = m if m is not None else int(rng.integers(76, 92))
    n = int(0.09 * SR); t = np.arange(n) / SR
    f = hz(m) * (1 + 1.6 * t / 0.09)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / 0.09) * 0.6


def glass():
    """Vidrio que se agrieta: chasquido de ruido brillante + parciales inarmónicos agudos."""
    n = int(0.9 * SR); t = np.arange(n) / SR
    nz = rng.uniform(-1, 1, n)
    crack = (nz - lp(nz, 4)) * np.exp(-t * 45)
    ring = sum(np.sin(2 * np.pi * f * t + i) * np.exp(-t * (5 + i * 2)) / (1 + i)
               for i, f in enumerate((2310, 3170, 4420, 5260)))
    return crack * 0.9 + ring * 0.35


def drone(notes, dur, wob=0.12):
    """Zumbido de las profundidades: senos y sierras muy filtradas, con un vaivén lento del brillo."""
    n = int((dur + 0.2) * SR); t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * hz(m) * d * t + d) + 0.35 * sw(hz(m) * d * t + d)
            for m in notes for d in (0.997, 1.0, 1.003)) / (3 * len(notes))
    k = 0.5 + 0.5 * np.sin(2 * np.pi * wob * t)
    y = lp(x, 40) * (1 - 0.5 * k) + lp(x, 12) * 0.5 * k
    return y * env(n, 0.25, 0.1, 0.9, 0.2, int(dur * SR))


def musicbox(m, dur, detune=0.0):
    """Caja de música de la carnada (detune > 0: desafinada, siniestra)."""
    n = int((dur + 0.9) * SR); t = np.arange(n) / SR
    f = hz(m) * (1 + detune * np.sin(2 * np.pi * 3.0 * t))
    ph = np.cumsum(f) / SR
    x = np.sin(2 * np.pi * ph) + 0.4 * np.sin(4 * np.pi * ph) * np.exp(-t * 8) + 0.25 * np.sin(2 * np.pi * 3.01 * ph) * np.exp(-t * 12)
    return x * np.exp(-t * 2.2) * env(n, 0.002, 0.01, 1.0, 0.2, int(dur * SR) + int(0.5 * SR))


def low_brass(notes, dur):
    """Metales graves (trombones/tubas): sierras saturadas y filtradas, ataque lento."""
    n = int((dur + 0.3) * SR); t = np.arange(n) / SR
    x = sum(np.tanh(1.4 * (sw(hz(m) * t) + 0.5 * sw(hz(m) * 1.004 * t + 0.3))) for m in notes) / len(notes)
    return lp(x, 6) * env(n, 0.12, 0.2, 0.85, 0.25, int(dur * SR))


def heartbeat():
    """Latido grave (lub-dub) para el estómago de la ballena."""
    return sm.boom(28, 0.5) * 0.7


HEART = heartbeat()
GLASS = glass()

# ---------------------------------------------------------------- tema

SC = "E F# G A B C D#".split()
TONIC = 4   # Mi

A = M("E5:3 B4:1 E5:2 G5:2 | F#5:2 E5:1 D#5:1 E5:4 | C5:3 E5:1 A5:2 G5:2 | F#5:4 B4:4 |"
      "E5:3 G5:1 B5:2 A5:2 | G5:2 F#5:1 E5:1 F#5:4 | A5:2 C6:2 B5:2 A5:2 | G5:2 F#5:2 D#5:4")
B = M("G5:3 A5:1 B5:4 | C6:3 B5:1 A5:4 | B5:2 G5:2 E5:2 G5:2 | F#5:6 r:2 |"
      "E6:3 D#6:1 C6:2 B5:2 | A5:3 B5:1 C6:2 E6:2 | D#6:2 C6:2 B5:2 A5:2 | B5:8")
CH_A = ["Em", "Em", "Am", "B", "Em", "Em", "Am", "B"]
CH_B = ["C", "G", "Em", "B", "C", "Am", ("Am", "B"), "B"]

P1 = dict(  # PHISHING: abisal, calmo, inquieto
    bpm=[100, 100, 100], scale=SC, tonic=TONIC, lead="cold", harm_lead="bell",
    rhythm="pad", bass="pedal", bass_type="sub", drums="heart", signature=(),
    arp_from=4, intro_chord="Em", intro_hits=[0], lead_gain=0.17, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
P2 = dict(  # SPEAR PHISHING: el mismo tema, más rápido y tenso
    bpm=[132, 132, 132], scale=SC, tonic=TONIC, lead="cold", harm_lead="cold",
    rhythm="stab", stab_at=(0, 3, 6), bass="drive", bass_type="pick", drums="industrial",
    signature=(), arp_from=2, intro_chord="Em", lead_gain=0.19, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
P3 = dict(  # WHALING: oscuro y pesado
    bpm=[120, 120, 120], scale=SC, tonic=TONIC, lead="brass", harm_lead="brass",
    rhythm="power", bass="oct", bass_type="pick", drums="rock",
    signature=(), arp_from=4, intro_chord="Em", lead_gain=0.2, echo=1.5,
    A=A, B=B, chA=CH_A, chB=CH_B,
)
HOPE = dict(P3)   # rescate: el tema sobre acordes que suben hacia el mayor
HOPE.update(lead="brass", rhythm="power", drums="rock", bass="oct",
            chA=["G", "D", "Em", "B", "C", "G", "Am", "B"], chB=["C", "G", "Em", "D", "C", "G", ("Am", "D"), "B"])

# la carnada: dulce (fases 1-2) y siniestra (fase 3)
BAIT = [(95, 1), (91, 1), (93, 1), (88, 2), (90, 1), (91, 2)]          # B6 G6 A6 E6 · F#6 G6
BAIT_DARK = [(83, 1), (79, 1), (82, 1), (76, 2), (77, 1), (75, 2)]    # B5 G5 A#5 E5 · F5 D#5

bars_of, halves = sm.bars_of, sm.halves


def chord(song, c, base=52):
    return song.chord_notes(c, base)


def bait(tr, t0, E8, notes, detune, gain, pan=0.45):
    pos = 0.0
    for m, d in notes:
        tr.add(t0 + pos * E8, musicbox(m, d * E8, detune), pan, gain)
        pos += d


# ---------------------------------------------------------------- capas por fase

def layer_p1(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 40)
        tr.add(tb, drone([root, root + 7], BAR * E8), 0, 0.2)
        tr.add(tb, sonar(86), -0.5, 0.11)                   # ping en cada compás
        tr.add(tb + 4 * E8, sonar(86, 0.8), 0.5, 0.035)     # su eco del otro lado
        if k % 4 == 1:                                      # la carnada asoma cada 4 compases
            bait(tr, tb + 2 * E8, E8, BAIT, 0.0, 0.06)
        for _ in range(2):
            tr.add(tb + float(rng.uniform(0, BAR)) * E8, bubble(), rng.uniform(-0.7, 0.7), 0.03)
        if first:
            tr.add(tb, sm.boom(28, 2.0), 0, 0.2)


def layer_p2(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 40)
        tr.add(tb, drone([root, root + 7], BAR * E8, 0.3), 0, 0.12)
        tr.add(tb, sonar(88, 0.9), -0.5, 0.09)
        tr.add(tb + 4 * E8, sonar(88, 0.9), 0.5, 0.07)
        for i in range(0, BAR, 2):                          # burbujas que suben sin parar
            tr.add(tb + (i + float(rng.uniform(0, 1.5))) * E8, bubble(), rng.uniform(-0.8, 0.8), 0.035)
        if k % 2 == 0:
            bait(tr, tb + 4 * E8, E8, BAIT[:4], 0.0, 0.05)
        if first or k % 4 == 3:                             # el vidrio se agrieta
            tr.add(tb + (0 if first else 7 * E8), GLASS, rng.uniform(-0.4, 0.4), 0.16 if first else 0.1)
        if last:
            tr.add(tb, sm.riser(BAR * E8), 0, 0.06)


def layer_p3(tr, song, E8, t0, secs, power=1.0):
    BAR = song.bar
    for k, (ch, first, last) in enumerate(bars_of(secs)):
        tb = t0 + k * BAR * E8
        root, notes = chord(song, halves(ch)[0], 40)
        tr.add(tb, sm.boom(28, 2.2), 0, 0.32 * power)       # pulso enorme y lento
        tr.add(tb + 4 * E8, sm.boom(28, 1.4), 0, 0.16 * power)
        tr.add(tb, low_brass([root, root + 7, root + 12], BAR * E8 * 0.95), 0, 0.12)
        tr.add(tb, sm.choir([n - 12 for n in notes[:3]], BAR * E8 * 0.98, att=0.3), 0, 0.16)
        tr.add(tb, sonar(74, 1.6), -0.4, 0.06)              # el sonar, ahora grave
        if k % 2 == 1:                                      # la carnada, siniestra
            bait(tr, tb + 2 * E8, E8, BAIT_DARK, 0.012, 0.07, -0.4)
        if last:
            tl = root - 12 if root - 12 >= 36 else root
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


def final_swallow():
    """Dentro de la ballena / choque de mandíbulas: latido que se acelera (2, 3 y 4 por compás) y sube."""
    def lay(tr, song, E8, t0, secs):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 40)
            beats = 2 if k < 6 else (4 if k >= 12 else 3)
            for b in range(beats):
                at = tb + b * BAR * E8 / beats
                tr.add(at, HEART, 0, 0.55)
                tr.add(at + 0.14, HEART, 0, 0.32)
            tr.add(tb, sm.choir([n - 12 for n in notes[:3]], BAR * E8 * 0.98, att=0.2), 0, 0.12)
            if k % 2 == 0:
                bait(tr, tb + 2 * E8, E8, BAIT_DARK, 0.012, 0.05, -0.4)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.12)
    return _final(P3, 144, 1, lay)


def final_rescue():
    """El rescate: el tema sobre acordes que suben hacia el mayor, coro y campanas; la carnada vuelve dulce."""
    def lay(tr, song, E8, t0, secs):
        BAR = song.bar
        for k, (ch, first, last) in enumerate(bars_of(secs)):
            tb = t0 + k * BAR * E8
            root, notes = chord(song, halves(ch)[0], 52)
            tr.add(tb, sm.choir(notes[:3], BAR * E8 * 0.98, att=0.4), 0, 0.12 + 0.01 * (k % 8))
            if k % 2 == 1:
                bait(tr, tb + 4 * E8, E8, BAIT, 0.0, 0.06)
            if last:
                tr.add(tb, sm.riser(BAR * E8), 0, 0.1)
    return _final(HOPE, 132, 2, lay)


def epic_close():
    """Llegan Sudo y Astra: subida y acorde enorme de Mi mayor con coro, timbales y la carnada en mayor."""
    L, R = bfm.epic(HOPE, 140)
    tr = Track(len(L) / SR + 1)
    end = len(L) / SR - 4.2
    tonic = 52   # E3
    maj = [tonic, tonic + 4, tonic + 7, tonic + 12, tonic + 16]
    tr.add(end - 2.0, sm.riser(2.0), 0, 0.15)
    for r in range(24):
        tr.add(end - 1.5 + r * 1.5 / 24, sm.timpani(40, 0.3), 0, 0.12 + 0.02 * r)
    tr.add(end, sm.choir(maj, 3.4, att=0.08), 0, 0.5)
    tr.add(end, sm.timpani(40, 2.5), 0, 0.9)
    tr.add(end, sm.boom(28, 3.0), 0, 0.5)
    bait(tr, end + 0.3, 0.14, [(95, 1), (92, 1), (93, 1), (88, 2), (92, 1), (95, 3)], 0.0, 0.08)
    oL, oR = echo(tr.L, tr.R, 0.24, 0.4, 0.25)
    n = len(L)
    fade = np.ones(n); fade[-int(1.2 * SR):] = np.linspace(1, 0, int(1.2 * SR))
    return L + oL[:n] * fade, R + oR[:n] * fade


def roar():
    """Rugido de ballena / pez abisal: gemido grave que sube y baja, garganta con formantes, burbujas."""
    d = 2.6
    n = int(d * SR); t = np.arange(n) / SR
    f = 52 + 38 * np.sin(np.pi * np.clip(t / 1.6, 0, 1)) - 12 * t      # sube y vuelve a caer
    ph = np.cumsum(f) / SR
    x = sw(ph) + 0.6 * sw(ph * 1.01 + 0.2) + 0.4 * sw(ph * 0.5)
    x *= 1 + 0.45 * np.sin(2 * np.pi * 24 * t)                          # raspado de garganta
    body = lp(x, 6) * 0.7 + (lp(x, 2) - lp(x, 6)) * (0.6 + 0.4 * np.sin(np.pi * np.clip(t / d, 0, 1)))
    song = np.sin(2 * np.pi * np.cumsum(180 + 120 * np.sin(np.pi * np.clip(t / d, 0, 1))) / SR) * 0.25  # canto de ballena
    y = np.tanh((body + song) * 2.2)
    y *= env(n, 0.08, 0.2, 0.9, 0.9, n - int(0.9 * SR))
    tr = Track(d + 1.5)
    tr.add(0, y, 0, 1.0)
    tr.add(0, sm.boom(26, 1.8), 0, 0.6)
    for _ in range(10):
        tr.add(float(rng.uniform(0.3, 2.4)), bubble(int(rng.integers(70, 86))), rng.uniform(-0.8, 0.8), 0.25)
    L, R = echo(tr.L, tr.R, 0.19, 0.35, 0.25)
    return L, R


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    order = [(CH_A, A), (CH_B, B)]
    L1, R1, intro = render(P1, 1, order, 2, layer_p1)
    print("intro p1 = %.4f s" % intro)
    sm.save_at(out, "phishing_p1", L1, R1, -15.6)
    L2, R2, _ = render(P2, 2, order, 0, layer_p2)
    sm.save_at(out, "phishing_p2", L2, R2, -15.0)
    L3, R3, _ = render(P3, 3, order[::-1], 0, layer_p3)
    sm.save_at(out, "phishing_p3", L3, R3, -14.4)
    wl, wr = Song(P3).win()
    sm.save_at(out, "phishing_win", wl, wr, -14.0)
    L, R = final_swallow()
    sm.save_at(out, "phishing_final1", L, R, -14.0)
    L, R = final_rescue()
    sm.save_at(out, "phishing_final2", L, R, -14.4)
    L, R = epic_close()
    sm.save_at(out, "phishing_epic", L, R, -12.9)
    L, R = roar()
    sm.save_at(out, "phishing_roar", L, R, -13.0)
