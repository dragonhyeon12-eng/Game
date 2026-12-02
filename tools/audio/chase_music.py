"""THE LONG CHASE (solitary, the third room): three and a half minutes of insane music, synthesised from nothing.

    python3 tools/audio/chase_music.py        -> assets/audio/punishment_chase.ogg

Made after a reference track the game's author chose (its tempo, key centre, shape and weight - nothing of its
sound or notes): 172 BPM, centred on F, and built round a huge sub-bass - an 808-style sub on F1, gliding between
notes and jumping octaves, distorted so it bites on small speakers - under dense chopped breakbeats. An arpeggiated
intro in F (F - Dm - Bb - C) over the breaks, a riser and a snare roll, then the drops, each heavier, a breakdown,
a final drop with a screaming lead, then the chaos (stutters, bitcrushing) that the game loops:

    0:00  intro: the arpeggio, the breaks filtered, no sub     0:28  riser, snare roll
    0:32  DROP 1: the sub comes in under the full breaks       0:56  fill
    1:00  DROP 2: darker (Dm), the sub sliding                 1:24  DROP 3: denser, a wobble on the sub
    1:44  breakdown: arpeggio alone, the riser                  1:58  FINAL DROP: everything, the lead screaming
    2:30  CHAOS: stutters, crushing, the siren (the game loops from 2:30)
"""
import os
import subprocess

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
BPM = 172.0
BEAT = 60.0 / BPM
STEP = BEAT / 4.0                 # a sixteenth
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
RNG = np.random.default_rng(4471)
LENGTH = 215.0


def hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def add(buf, at, sig, gain=1.0):
    i = int(at * SR)
    if i >= buf.shape[0] or i + len(sig) <= 0:
        return
    j = min(buf.shape[0], i + len(sig))
    s = sig[: j - i] * gain
    if s.ndim == 1:
        buf[i:j] += s[:, None] if buf.ndim == 2 else s
    else:
        buf[i:j] += s


def drive(x, k):
    return np.tanh(x * k) / np.tanh(k)


# ------------------------------------------------------------------ drums

def kick(dur=0.32, f0=170.0, f1=46.0, hard=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 38.0)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t * (9.0 if hard < 1.5 else 5.0))
    click = RNG.standard_normal(n) * np.exp(-t * 900.0) * 0.5
    return drive(body + click, 1.5 + hard * 2.5)


def snare(dur=0.2, tone=190.0, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    nz = RNG.standard_normal(n)
    b, a = signal.butter(2, [1200 / (SR / 2), min(0.99, 9000 * bright / (SR / 2))], "band")
    nz = signal.lfilter(b, a, nz) * np.exp(-t * 18.0)
    body = np.sin(2 * np.pi * tone * t) * np.exp(-t * 30.0) * 0.6
    return drive(nz * 1.6 + body, 2.0)


def hat(dur=0.05, open_=False):
    n = int((0.18 if open_ else dur) * SR)
    t = np.arange(n) / SR
    nz = RNG.standard_normal(n)
    b, a = signal.butter(2, 7000 / (SR / 2), "high")
    return signal.lfilter(b, a, nz) * np.exp(-t * (14.0 if open_ else 70.0)) * 0.5


KICK = kick()
KICK_HARD = kick(0.45, 220.0, 50.0, 3.0)
SNARE = snare()
SNARE_HI = snare(0.14, 260.0, 1.2)
HAT = hat()
HAT_OPEN = hat(open_=True)

# amen-ish bars on a 16-step grid: K kick, S snare, s ghost snare, H hat, O open hat
AMEN = ["K.K.S..sK.KKS..s", "K.K.S..sK.KKS.s.", "K.KSs.sK.KS.S.ss", "K.K.S..s.SK.S..S"]


def drum_bar(buf, at, pattern, hats=True, shuffle=0.0, pitch=1.0):
    for i, c in enumerate(pattern):
        t = at + i * STEP + (STEP * shuffle if i % 2 else 0.0)
        if c == "K":
            add(buf, t, KICK, 0.9)
        elif c == "S":
            add(buf, t, _pitched(SNARE, pitch), 0.8)
        elif c == "s":
            add(buf, t, _pitched(SNARE_HI, pitch), 0.35)
        if hats and i % 2 == 0:
            add(buf, t, HAT_OPEN if i % 8 == 6 else HAT, 0.5)


def _pitched(x, p):
    if abs(p - 1.0) < 1e-3:
        return x
    idx = np.arange(0, len(x), p)
    return np.interp(idx, np.arange(len(x)), x)


def chop(pattern_rng):
    """A bar of the break, re-chopped: slices moved about, some doubled into rolls."""
    bar = list(AMEN[pattern_rng.integers(0, len(AMEN))])
    for _ in range(pattern_rng.integers(2, 6)):
        a, b = pattern_rng.integers(0, 16, 2)
        bar[a], bar[b] = bar[b], bar[a]
    if pattern_rng.random() < 0.5:
        s = pattern_rng.integers(10, 15)
        for i in range(s, 16):
            bar[i] = "S" if i % 2 == 0 else "s"
    return "".join(bar)


# ------------------------------------------------------------------ bass, lead, siren, drone

def saw(f, n, phase=0.0):
    ph = (phase + np.cumsum(np.full(n, f) if np.isscalar(f) else f) / SR) % 1.0
    return 2.0 * ph - 1.0


def reese(midi, dur, wob_rate=0.0, cutoff=400.0, gain=1.0):
    n = int(dur * SR)
    f = hz(midi)
    x = saw(f * 0.997, n) + saw(f * 1.003, n, 0.3) + 0.5 * saw(f * 0.5, n, 0.6)
    t = np.arange(n) / SR
    out = np.zeros(n)
    # a wobbling low-pass in blocks (cheap)
    blk = 512
    zi = None
    for s in range(0, n, blk):
        c = cutoff * (1.0 + (2.5 * (0.5 + 0.5 * np.sin(2 * np.pi * wob_rate * t[s])) if wob_rate > 0 else 0.0))
        b, a = signal.butter(2, min(0.95, c / (SR / 2)))
        if zi is None:
            zi = signal.lfilter_zi(b, a) * x[0]
        out[s:s + blk], zi = signal.lfilter(b, a, x[s:s + blk], zi=zi)
    env = np.minimum(1.0, t / 0.005) * np.minimum(1.0, (dur - t) / 0.02)
    return drive(out * env * 1.4, 3.0) * gain


def supersaw(midi, dur, bend=0.0, gain=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(midi) * 2.0 ** (bend * np.minimum(1.0, t / max(dur, 1e-3)) / 12.0)
    f = f * (1.0 + 0.006 * np.sin(2 * np.pi * 6.0 * t))
    x = np.zeros(n)
    for k, d in enumerate((-0.02, -0.012, -0.005, 0.0, 0.005, 0.012, 0.02)):
        x += saw(f * (1.0 + d), n, k * 0.13)
    b, a = signal.butter(2, [300 / (SR / 2), 7000 / (SR / 2)], "band")
    x = signal.lfilter(b, a, x / 4.0)
    env = np.minimum(1.0, t / 0.01) * np.minimum(1.0, (dur - t) / 0.05)
    return drive(x * env, 2.2) * gain


def siren(dur, lo=420.0, hi=980.0, rate=0.22, gain=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = lo + (hi - lo) * (0.5 - 0.5 * np.cos(2 * np.pi * rate * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)
    env = np.minimum(1.0, t / 1.0) * np.minimum(1.0, (dur - t) / 1.0)
    return drive(x * env, 1.8) * gain * 0.35


def drone(midi, dur, gain=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, d in enumerate((0, 7, 12, 13)):            # a fifth, the octave, and the minor second that ruins it
        x += saw(hz(midi + d) * (1 + 0.002 * k), n, k * 0.2)
    b, a = signal.butter(2, 900 / (SR / 2))
    x = signal.lfilter(b, a, x) * np.minimum(1.0, t / 2.0)
    return drive(x * 0.4, 2.5) * gain


def riser(dur, gain=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    nz = RNG.standard_normal(n)
    out = np.zeros(n)
    blk = 1024
    for s in range(0, n, blk):
        c = 300 + 9000 * (t[s] / dur) ** 2
        b, a = signal.butter(2, [max(30, c * 0.7) / (SR / 2), min(0.98, c * 1.3 / (SR / 2))], "band")
        out[s:s + blk] = signal.lfilter(b, a, nz[s:s + blk])
    return out * (t / dur) ** 1.5 * gain


def glitch(dur=0.25):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = RNG.uniform(200, 3000)
    x = np.sign(np.sin(2 * np.pi * f * t * (1 + 4 * t))) * 0.4
    return x * (RNG.random(n) < 0.7)


# ------------------------------------------------------------------ effects on the mix

def stutter(buf, at, dur, slice_steps=1):
    """Repeat the first slice of [at, at + dur) to fill it."""
    i = int(at * SR)
    n = int(dur * SR)
    s = max(64, int(slice_steps * STEP * SR))
    sl = buf[i:i + s].copy()
    for k in range(i, min(i + n, buf.shape[0]), s):
        j = min(k + s, i + n, buf.shape[0])
        buf[k:j] = sl[: j - k]


def bitcrush(buf, at, dur, bits=5, hold=6):
    i = int(at * SR)
    j = min(buf.shape[0], i + int(dur * SR))
    seg = buf[i:j]
    seg = np.repeat(seg[::hold], hold, axis=0)[: j - i]
    q = 2 ** (bits - 1)
    buf[i:j] = np.round(seg * q) / q


# ------------------------------------------------------------------ the piece

F1 = 29                               # the sub's home: F1, 43.7 Hz
PROG = [(0, "F"), (-3, "Dm"), (-7, "Bb"), (-5, "C")]       # semitones from F, chord name (one bar each)
CHORDS = {"F": [0, 4, 7], "Dm": [-3, 0, 4], "Bb": [-7, -3, 0], "C": [-5, -1, 2]}
# the sub's line: [16th step, semitones from the bar's root, length in 16ths]; octave hops and slides
SUB_A = [[0, 0, 6], [6, 12, 2], [8, 0, 3], [11, 4, 2], [13, 7, 3]]
SUB_B = [[0, 0, 3], [3, 0, 3], [6, 12, 2], [8, 0, 4], [12, 4, 4]]
SUB_ROOTS = [0, 0, -3, -5]            # the sub stays home on F most of the time: F, F, D, C
LEAD = [77, 81, 84, 81, 77, 74, 76, 77, 72, 74, 77, 81, 79, 76, 72, 74]


def sub808(midi, dur, glide_from=None, drive_k=2.5, wobble=0.0):
    """An 808-style sub: a sine with a little pitch drop at the start (or a slide from the last note), long, then
    driven so its harmonics carry."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f_to = hz(midi)
    if glide_from is not None:
        f = f_to + (hz(glide_from) - f_to) * np.exp(-t * 18.0)
    else:
        f = f_to * (1.0 + 0.5 * np.exp(-t * 40.0))
    if wobble > 0:
        f = f * (1.0 + 0.01 * np.sin(2 * np.pi * wobble * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.18 * np.sin(2 * ph)
    env = np.minimum(1.0, t / 0.004) * np.minimum(1.0, (dur - t) / 0.03) * (0.9 + 0.1 * np.exp(-t * 3.0))
    return drive(x * env, drive_k)


def pluck(midi, dur, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    x = saw(f * 0.998, n) + saw(f * 1.002, n, 0.4)
    cut = 300 + 3500 * bright * np.exp(-t * 14.0)
    out = np.zeros(n)
    zi = None
    for s0 in range(0, n, 256):
        b, a = signal.butter(2, min(0.95, cut[s0] / (SR / 2)))
        if zi is None:
            zi = signal.lfilter_zi(b, a) * 0.0
        out[s0:s0 + 256], zi = signal.lfilter(b, a, x[s0:s0 + 256], zi=zi)
    return out * np.exp(-t * 5.0) * np.minimum(1.0, t / 0.002) * 0.6


def bars(t0, t1):
    bl = BEAT * 4
    t = t0
    while t < t1 - 1e-6:
        yield t
        t += bl


def piece():
    n = int(LENGTH * SR)
    drums = np.zeros(n)
    sub = np.zeros(n)
    arp = np.zeros(n)
    lead = np.zeros(n)
    fx = np.zeros(n)
    rng = np.random.default_rng(172)
    bl = BEAT * 4

    def arp_bar(t, k, octave=0, gain=1.0, bright=1.0, base=24):
        root, name = PROG[k % 4]
        notes = [F1 + base + root + c + octave for c in CHORDS[name]]
        order = [0, 1, 2, 1, 0, 2, 1, 2] if k % 2 == 0 else [0, 2, 1, 2, 0, 1, 2, 1]
        for i, o in enumerate(order):
            m = notes[o] + (12 if (i in (3, 7) and rng.random() < 0.4) else 0)
            add(arp, t + i * BEAT / 2, pluck(m, BEAT * 0.48, bright), 0.5 * gain)

    last = [None]

    def sub_bar(t, k, line, wobble=0.0, drive_k=2.5):
        root = SUB_ROOTS[k % 4]
        for st, semi, ln in line:
            m = F1 + root + semi
            add(sub, t + st * STEP, sub808(m, ln * STEP * 0.98, glide_from=last[0] if rng.random() < 0.35 else None, drive_k=drive_k, wobble=wobble), 0.8)
            last[0] = m
            add(drums, t + st * STEP, KICK, 0.55)           # the kick under every sub note

    def breaks(t, k, filtered=False, dense=False):
        pat = chop(rng) if k % 4 else AMEN[k % len(AMEN)]
        if filtered:
            pat = pat.replace("K", ".")                   # (the intro: no kick, nothing at the bottom yet)
        drum_bar(drums, t, pat, hats=True, pitch=1.0 + (0.04 if dense else 0.0))
        if dense:
            for i in range(16):
                if rng.random() < 0.35:
                    add(drums, t + i * STEP + STEP / 2, SNARE_HI, 0.18)

    # 0:00 intro: arpeggio, the breaks quietly under it from bar 5, no sub
    for k, t in enumerate(bars(0.0, 28.0)):
        arp_bar(t, k, gain=min(5.0, 2.4 + k * 0.3), bright=0.6 + 0.05 * k, base=12)
        if k >= 16:
            breaks(t, k, filtered=True)                   # (just the last bars before the riser)
    add(fx, 2.0, siren(26.0, 260, 700, 0.15), 0.35)
    # 0:28 riser and a snare roll
    add(fx, 26.0, riser(6.0), 0.9)
    for i in range(32):
        add(drums, 28.0 + i * (4.0 / 32), SNARE_HI, 0.2 + i * 0.022)
    # the drops
    def drop(t0, t1, line_a, line_b, wobble=0.0, dense=False, with_lead=False, arp_gain=0.35, drive_k=2.5):
        for k, t in enumerate(bars(t0, t1)):
            breaks(t, k, dense=dense)
            sub_bar(t, k, line_a if k % 2 == 0 else line_b, wobble=wobble, drive_k=drive_k)
            if arp_gain > 0:
                arp_bar(t, k, octave=12 if k % 8 >= 4 else 0, gain=arp_gain)
            if with_lead:
                for i in range(4):
                    note = LEAD[(k * 4 + i) % len(LEAD)]
                    add(lead, t + i * BEAT, supersaw(note, BEAT * 0.9, bend=(-12 if (k * 4 + i) % 7 == 6 else 0)), 0.3)
    drop(32.0, 56.0, SUB_A, SUB_B)
    add(fx, 54.0, riser(2.5), 0.6)                         # 0:56 fill
    for i in range(16):
        add(drums, 56.0 + i * STEP, SNARE, 0.35 + i * 0.02)
    drop(60.0, 84.0, SUB_B, SUB_A, arp_gain=0.25)          # 1:00 DROP 2
    drop(84.0, 104.0, SUB_A, SUB_B, wobble=6.0, dense=True, arp_gain=0.2, drive_k=3.5)   # 1:24 DROP 3
    # 1:44 breakdown: the arpeggio alone, the riser
    for k, t in enumerate(bars(104.0, 118.0)):
        arp_bar(t, k, gain=3.0, bright=0.8 + 0.06 * k, base=12)
    add(fx, 108.0, riser(10.0), 1.0)
    add(fx, 104.0, drone(F1 + 24, 14.0, 0.5))
    for i in range(48):
        add(drums, 114.0 + i * (4.0 / 48), SNARE_HI, 0.15 + i * 0.015)
    # 1:58 FINAL DROP, then 2:30 CHAOS (looped by the game), and its repeat to the end
    for b in range(4):
        add(drums, 118.0 + b * BEAT, KICK_HARD, 0.9)
    drop(118.0, 150.0, SUB_A, SUB_B, dense=True, with_lead=True, arp_gain=0.2, drive_k=3.5)
    for seg in ((150.0, 182.5), (182.5, LENGTH)):
        drop(seg[0], seg[1], SUB_B, SUB_A, wobble=8.0, dense=True, with_lead=True, arp_gain=0.15, drive_k=4.0)
        add(fx, seg[0], siren(seg[1] - seg[0], 500, 1500, 0.9), 0.45)

    # the mix: the sub on top of everything, as in the reference; breaks under it; arp and lead behind
    mix = sub * 0.75 + drums * 0.75 + arp * 0.5 + lead * 0.34 + fx * 0.3
    stereo = np.stack([mix, mix], axis=1)
    side = (lead * 0.22 + arp * 0.18 + fx * 0.15)
    side = np.roll(side, int(0.011 * SR))
    stereo[:, 0] += side
    stereo[:, 1] -= side
    # the chaos: stutters and crushing over the last stretch
    for t in bars(150.0, LENGTH):
        if rng.random() < 0.4:
            stutter(stereo, t + rng.choice([2, 3]) * BEAT, BEAT * rng.choice([1, 2]), slice_steps=rng.choice([1, 2]))
        if rng.random() < 0.3:
            bitcrush(stereo, t + rng.uniform(0, 2) * BEAT, BEAT * 2, bits=int(rng.integers(3, 6)), hold=int(rng.integers(4, 12)))
    # a gentle top roll-off: the weight is all at the bottom
    b, a = signal.butter(2, 9000 / (SR / 2))
    stereo = signal.lfilter(b, a, stereo, axis=0)
    stereo = drive(stereo, 1.2)
    stereo = stereo / np.max(np.abs(stereo)) * 0.9
    rms = np.sqrt(np.mean(stereo ** 2))
    return stereo * min(1.0, 0.3 / rms)


def main():
    os.makedirs(OUT, exist_ok=True)
    x = piece()
    wav = os.path.join(OUT, "_punishment_chase.wav")
    ogg = os.path.join(OUT, "punishment_chase.ogg")
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg], check=True)
    os.remove(wav)
    print("wrote", ogg, "%.1f s" % (len(x) / SR))


if __name__ == "__main__":
    main()
