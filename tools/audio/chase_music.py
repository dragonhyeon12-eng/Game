"""THE LONG CHASE (solitary, the third room): three and a half minutes of insane breakcore, synthesised from nothing.

    python3 tools/audio/chase_music.py        -> assets/audio/punishment_chase.ogg

180 BPM. Amen-style breaks chopped and re-chopped (synthesised kick, snare, hats), a reese bass growling under it
(detuned saws through a wobbling low-pass, driven), a siren, a screaming supersaw lead that bends, gabber kicks in
the drop, stutters and bitcrushing in the chaos, a key change up for the last stretch. Sections:

    0:00  siren, heartbeat kicks, glitches          0:09  break A: chopped amen + reese
    0:41  break B: faster chops, snare rolls, wobble 1:12  fake-out: heartbeat and a drone, a riser
    1:20  drop: gabber 4/4 + breaks + the lead       2:00  chaos: stutters, crushed, faster, siren
    2:30  up a semitone, everything at once          3:00-3:35  the same again (the game loops from 2:30)
"""
import os
import subprocess

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
BPM = 180.0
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

ROOT = 38                          # D: bass notes are around D2
RIFF_A = [0, 0, 12, 0, 10, 0, 7, 8]   # eighth notes
RIFF_B = [0, 3, 0, 5, 0, 6, 5, 3]
LEAD = [74, 77, 76, 74, 81, 79, 77, 76, 74, 72, 74, 77, 86, 84, 81, 79]


def bars(t0, t1):
    bl = BEAT * 4
    t = t0
    while t < t1 - 1e-6:
        yield t
        t += bl


def piece():
    n = int(LENGTH * SR)
    drums = np.zeros(n)
    bass = np.zeros(n)
    lead = np.zeros(n)
    fx = np.zeros(n)
    rng = np.random.default_rng(99)
    bl = BEAT * 4

    # 0:00 intro: siren, heartbeat, glitches
    add(fx, 0.0, siren(9.5, gain=1.0))
    for k, t in enumerate(np.arange(0.0, 9.0, BEAT * 2)):
        add(drums, t, KICK, 0.8)
        add(drums, t + 0.18, KICK, 0.5)
    for t in rng.uniform(1.0, 9.0, 10):
        add(fx, t, glitch(), 0.5)

    def bass_bar(t, riff, shift=0, wob=0.0, cutoff=380.0):
        for i, d in enumerate(riff):
            add(bass, t + i * BEAT / 2, reese(ROOT + shift + d, BEAT / 2 * 0.95, wob, cutoff), 0.55)

    # 0:09 break A
    for k, t in enumerate(bars(9.0, 41.0)):
        drum_bar(drums, t, AMEN[k % 4] if k < 4 else chop(rng))
        bass_bar(t, RIFF_A)
    # 0:41 break B: faster chops, rolls, wobble
    for k, t in enumerate(bars(41.0, 72.0)):
        drum_bar(drums, t, chop(rng), pitch=1.0 + 0.06 * (k % 3))
        bass_bar(t, RIFF_B, wob=3.0 if k % 2 else 6.0, cutoff=300.0)
        if k % 4 == 3:
            for i in range(16):
                add(drums, t + bl - STEP * 4 + i * STEP / 4, SNARE_HI, 0.25 + i * 0.03)
    add(fx, 52.0, siren(20.0, 300, 1300, 0.5), 0.6)
    # 1:12 fake-out: heartbeat and a drone, a riser into the drop
    add(fx, 72.0, drone(ROOT + 12, 8.0, 1.0))
    for t in np.arange(72.0, 80.0, BEAT * 2):
        add(drums, t, KICK, 0.7)
        add(drums, t + 0.17, KICK, 0.45)
    add(fx, 74.0, riser(6.0), 0.8)

    # 1:20 drop: gabber 4/4 under the breaks, the lead
    def drop(t0, t1, shift=0, crushed=False):
        for k, t in enumerate(bars(t0, t1)):
            for b in range(4):
                add(drums, t + b * BEAT, KICK_HARD, 0.9)
            drum_bar(drums, t, chop(rng), hats=True, pitch=1.1)
            for i in range(16):
                add(drums, t + i * STEP, HAT, 0.35)
            bass_bar(t, RIFF_A if k % 2 == 0 else RIFF_B, shift, wob=4.0, cutoff=500.0)
            for i in range(4):
                note = LEAD[(k * 4 + i) % len(LEAD)] + shift
                add(lead, t + i * BEAT, supersaw(note, BEAT * 0.9, bend=(-12 if (k * 4 + i) % 7 == 6 else 0)), 0.35)
    drop(80.0, 120.0)

    # 2:00 chaos: stutters, crushing, the siren
    drop(120.0, 150.0)
    add(fx, 120.0, siren(30.0, 500, 1600, 0.8), 0.7)
    for t in bars(120.0, 150.0):
        if rng.random() < 0.6:
            for i in range(6):
                add(fx, t + rng.uniform(0, bl), glitch(0.12), 0.45)

    # 2:30 up a semitone: everything at once - and again to the end (the game loops back to 2:30)
    for seg in ((150.0, 182.5), (182.5, LENGTH)):
        drop(seg[0], seg[1], shift=1)
        add(fx, seg[0], siren(seg[1] - seg[0], 600, 1800, 1.1), 0.6)
        add(fx, seg[0], drone(ROOT + 13, seg[1] - seg[0], 0.5))

    mix = drums * 0.5 + bass * 0.42 + lead * 0.38 + fx * 0.35
    stereo = np.stack([mix, mix], axis=1)
    # width: the lead and fx spread a little, the drums and bass dead centre
    side = (lead * 0.25 + fx * 0.2)
    side = np.roll(side, int(0.011 * SR))
    stereo[:, 0] += side
    stereo[:, 1] -= side
    # the chaos: stutters and crushing over the mix
    for t in bars(120.0, 150.0):
        if rng.random() < 0.45:
            stutter(stereo, t + rng.choice([2, 3]) * BEAT, BEAT * rng.choice([1, 2]), slice_steps=rng.choice([1, 2]))
        if rng.random() < 0.35:
            bitcrush(stereo, t + rng.uniform(0, 2) * BEAT, BEAT * 2, bits=int(rng.integers(3, 6)), hold=int(rng.integers(4, 12)))
    for t in bars(150.0, LENGTH):
        if rng.random() < 0.25:
            stutter(stereo, t + 3 * BEAT, BEAT, slice_steps=1)
    # glue - and loud, but not a wall: peaks under 0.9, the average held near the game's loudest music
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
