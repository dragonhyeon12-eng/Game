"""The ending's music and sounds, synthesised from nothing (no samples): run it to (re)write assets/audio/*.ogg.

    python3 tools/audio/ending_music.py

  destination.ogg   THE DESTINATION: a slowly building orchestral ambient piece - strings, a wordless choir, distant
                    piano, a low drone, and atmospheric distortion that swells and passes. 120 s; it builds for the
                    first 32 s, then loops from 32 s seamlessly (the game sets loop_offset).
  ascension.ogg     REMEMBER: the fall. Touch, bloom, then an enormous crescendo - string ostinato, choir, brass,
                    taiko and timpani, cymbal swells, a riser, everything distorting - cut dead at the white flash.
  keytype.ogg       one key of an old keyboard (TO BE CONTINUED, typed).
  birds.ogg         morning birdsong, for the FORGET ending's street (loops).

Instruments are additive: strings (detuned sawtooth spectra), choir (glottal pulses through vowel formants),
piano (inharmonic partials, a felt hammer), plus percussion and noise; a convolution reverb puts it all in a
very large space.
"""
import os
import subprocess

import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
RNG = np.random.default_rng(3120)


def hz(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def note_names(*names):
    base = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    out = []
    for n in names:
        k = base[n[0]]
        i = 1
        if n[i] == "b":
            k -= 1
            i += 1
        elif n[i] == "#":
            k += 1
            i += 1
        out.append(12 * (int(n[i:]) + 1) + k)
    return out


def env(n, a, r, hold_curve=None):
    """Attack a s, release r s (cosine), over n samples."""
    e = np.ones(n, np.float32)
    na, nr = min(int(a * SR), n), min(int(r * SR), n)
    if na:
        e[:na] = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, na))
    if nr:
        e[-nr:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, nr))
    return e


def add(buf, at, sig):
    i = int(at * SR)
    if i < 0:
        sig = sig[..., -i:]
        i = 0
    if i >= buf.shape[-1]:
        return
    j = min(buf.shape[-1], i + sig.shape[-1])
    buf[..., i:j] += sig[..., : j - i]


def pan(sig, p):
    """Equal-power pan, p in -1..1 -> stereo."""
    a = (p + 1) * np.pi / 4
    return np.stack([sig * np.cos(a), sig * np.sin(a)])


def additive(f0, dur, amps_fn, vib=0.004, vib_rate=5.0, drift=0.0015, max_f=15000.0, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    wob = 1.0 + vib * np.sin(2 * np.pi * vib_rate * t + r.uniform(0, 6.28)) \
        + drift * np.sin(2 * np.pi * r.uniform(0.07, 0.2) * t + r.uniform(0, 6.28))
    phase = 2 * np.pi * np.cumsum(f0 * wob) / SR
    out = np.zeros(n, np.float32)
    k = 1
    while k * f0 < max_f and k < 60:
        a = amps_fn(k, k * f0)
        if a > 1e-4:
            out += (a * np.sin(k * phase + r.uniform(0, 6.28))).astype(np.float32)
        k += 1
    return out


# ------------------------------------------------------------------ instruments

def strings(midi, dur, gain=1.0, bright=10.0, attack=1.8, release=2.2, voices=5, seed=0):
    f0 = hz(midi)
    out = np.zeros(int(dur * SR), np.float32)
    for v in range(voices):
        det = 2 ** ((v - (voices - 1) / 2) * 7 / 1200 / max(1, (voices - 1) / 2))
        out += additive(f0 * det, dur, lambda k, f: (1.0 / k) * np.exp(-k / bright) * (1.0 if f < 9000 else 0.3),
                        vib=0.003, vib_rate=4.8 + 0.3 * v, seed=seed * 13 + v)
    out *= env(len(out), attack, release) * gain / voices
    return out


FORMANTS = {
    "a": [(800, 90, 1.0), (1150, 100, 0.55), (2900, 140, 0.22), (3900, 160, 0.08)],
    "o": [(450, 70, 1.0), (800, 90, 0.5), (2830, 130, 0.12), (3500, 150, 0.05)],
    "u": [(325, 60, 1.0), (700, 80, 0.25), (2530, 120, 0.06), (3500, 150, 0.03)],
}


def choir(midi, dur, gain=1.0, vowel="a", voices=4, attack=2.2, release=2.5, seed=0):
    f0 = hz(midi)
    fm = FORMANTS[vowel]

    def amps(k, f):
        form = sum(a * np.exp(-((f - c) / bw) ** 2 * 0.5) for c, bw, a in fm)
        return (k ** -0.6) * (0.04 + form)
    out = np.zeros(int(dur * SR), np.float32)
    for v in range(voices):
        det = 2 ** (RNG.uniform(-9, 9) / 1200)
        out += additive(f0 * det, dur, amps, vib=0.006, vib_rate=5.2 + 0.4 * RNG.uniform(-1, 1), drift=0.002, max_f=8000, seed=seed * 7 + v)
    # breath
    n = len(out)
    br = signal.lfilter(*signal.butter(2, [min(f0 * 3, 4000) / (SR / 2), min(f0 * 8, 9000) / (SR / 2)], "band"), RNG.standard_normal(n)).astype(np.float32)
    out = out / voices + br * 0.004
    return out * env(n, attack, release) * gain


def piano(midi, dur=6.0, vel=0.7, distant=0.0, seed=0):
    f0 = hz(midi)
    n = int(dur * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    B = 0.00035
    out = np.zeros(n, np.float32)
    for k in range(1, 18):
        fk = k * f0 * np.sqrt(1 + B * k * k)
        if fk > 14000:
            break
        a = vel * k ** -1.15 * np.exp(-k * (0.08 + 0.25 * distant))
        dec = np.exp(-t * (0.35 + 0.18 * k + 0.004 * f0)) * 0.7 + np.exp(-t * (1.6 + 0.5 * k)) * 0.3
        beat = 1.0 + 0.002 * np.sin(2 * np.pi * r.uniform(0.3, 1.2) * t)
        out += (a * dec * np.sin(2 * np.pi * fk * t * beat + r.uniform(0, 6.28))).astype(np.float32)
    ham = signal.lfilter(*signal.butter(2, [200 / (SR / 2), 3500 / (SR / 2)], "band"), r.standard_normal(int(0.012 * SR))).astype(np.float32)
    out[: len(ham)] += ham * np.linspace(1, 0, len(ham)) * 0.15 * vel
    out[: int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
    return out * 0.6


def taiko(dur=1.6, f_hi=95.0, f_lo=52.0, gain=1.0, seed=0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f_lo + (f_hi - f_lo) * np.exp(-t * 18)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2)
    r = np.random.default_rng(seed)
    hit = signal.lfilter(*signal.butter(2, 900 / (SR / 2)), r.standard_normal(n)) * np.exp(-t * 40) * 0.6
    skin = np.sin(2 * np.pi * f * 2.3 * t) * np.exp(-t * 9) * 0.15
    return ((body + hit + skin) * gain).astype(np.float32)


def timpani(midi, dur=2.5, gain=1.0, seed=0):
    f0 = hz(midi)
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, a, d in ((1.0, 1.0, 1.8), (1.5, 0.5, 2.6), (1.98, 0.3, 3.2), (2.44, 0.18, 4.0)):
        out += a * np.sin(2 * np.pi * f0 * ratio * t) * np.exp(-t * d)
    r = np.random.default_rng(seed)
    out += signal.lfilter(*signal.butter(2, 600 / (SR / 2)), r.standard_normal(n)) * np.exp(-t * 30) * 0.3
    return (out * gain * 0.5).astype(np.float32)


def cymbal_swell(dur, gain=1.0, reverse=True, seed=0):
    n = int(dur * SR)
    r = np.random.default_rng(seed)
    x = signal.lfilter(*signal.butter(2, 3500 / (SR / 2), "high"), r.standard_normal(n))
    shimmer = np.sin(2 * np.pi * 6200 * np.arange(n) / SR) * 0.1
    e = np.linspace(0, 1, n) ** 2.5 if reverse else np.exp(-np.arange(n) / SR * 1.5)
    return ((x + shimmer) * e * gain * 0.25).astype(np.float32)


def brass(midi, dur, gain=1.0, swell=1.0, seed=0):
    f0 = hz(midi)
    n = int(dur * SR)
    t = np.arange(n) / SR
    e = env(n, dur * 0.45 * swell, 0.4)
    out = np.zeros(n, np.float32)
    for v in range(3):
        det = 2 ** ((v - 1) * 6 / 1200)
        # brightness follows the envelope: blare as it swells
        lo = additive(f0 * det, dur, lambda k, f: (1.0 / k) * np.exp(-k / 3.0), vib=0.002, seed=seed * 5 + v)
        hi = additive(f0 * det, dur, lambda k, f: (1.0 / k) * np.exp(-k / 14.0), vib=0.002, seed=seed * 5 + v + 50)
        out += lo * (1 - e) + hi * e
    return (np.tanh(out / 3 * 1.5) * e * gain).astype(np.float32)


def noise_swell(dur, lo, hi, gain=1.0, seed=0):
    n = int(dur * SR)
    r = np.random.default_rng(seed)
    x = signal.lfilter(*signal.butter(2, [lo / (SR / 2), hi / (SR / 2)], "band"), r.standard_normal(n))
    return (x * np.sin(np.linspace(0, np.pi, n)) ** 2 * gain).astype(np.float32)


def crackle(dur, density=30.0, gain=1.0, seed=0):
    """Atmospheric distortion: sparse clicks and grit, bit-crushed."""
    n = int(dur * SR)
    r = np.random.default_rng(seed)
    x = np.zeros(n, np.float32)
    idx = r.integers(0, n, int(dur * density))
    x[idx] = r.uniform(-1, 1, len(idx))
    x = signal.lfilter(*signal.butter(2, [300 / (SR / 2), 6000 / (SR / 2)], "band"), x)
    hiss = signal.lfilter(*signal.butter(2, 2000 / (SR / 2), "high"), r.standard_normal(n)) * 0.08
    y = np.round((x + hiss) * 12) / 12            # crush
    return (y * gain).astype(np.float32)


def reverb(stereo, seconds=5.5, rt60=4.2, wet=0.45, predelay=0.03, seed=11):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    out = []
    for ch in range(2):
        noise = r.standard_normal(n)
        lo = signal.lfilter(*signal.butter(2, 1800 / (SR / 2)), noise)
        ir = lo * np.exp(-6.9 * t / rt60) + noise * np.exp(-6.9 * t / (rt60 * 0.35)) * 0.35
        ir[: int(predelay * SR)] = 0
        for k in range(18):                           # early reflections
            ir[int((predelay + r.uniform(0.005, 0.09)) * SR)] += r.uniform(0.2, 0.6) * (1 if r.random() < 0.5 else -1)
        ir /= np.sqrt(np.sum(ir ** 2))
        out.append(signal.fftconvolve(stereo[ch], ir)[: stereo.shape[1] + n])
    wetsig = np.stack(out).astype(np.float32)
    dry = np.zeros_like(wetsig)
    dry[:, : stereo.shape[1]] = stereo
    return dry * (1 - wet * 0.6) + wetsig * wet


def master(x, peak=0.89, drive=1.0):
    x = np.tanh(x * drive) / np.tanh(drive) if drive > 1.0 else x
    return x * (peak / max(1e-6, np.max(np.abs(x))))


def write(name, stereo, q=5):
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    data = (np.clip(stereo.T, -1, 1) * 32767).astype(np.int16)
    wavfile.write(wav, SR, data)
    ogg = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q), ogg], check=True)
    os.remove(wav)
    print(f"  {name}.ogg  {stereo.shape[1] / SR:.1f} s  {os.path.getsize(ogg) // 1024} KB")


# ------------------------------------------------------------------ THE DESTINATION

def destination():
    L = 120.0
    LOOP = 32.0
    BAR = 8.0
    buf = np.zeros((2, int(L * SR)), np.float32)
    prog = [["D2", "A2", "D3", "F3", "A3", "E4"], ["Bb1", "F2", "Bb2", "D3", "F3", "A3"], ["A1", "F2", "C3", "E3", "A3", "C4"],
            ["C2", "G2", "C3", "D3", "G3", "D4"]]
    tail = [["G1", "D2", "Bb2", "F3", "A3", "D4"], ["Bb1", "F2", "Bb2", "D3", "F3", "C4"], ["A1", "E2", "A2", "C#3", "E3", "A3"]]
    chords = prog * 3 + tail                                     # 15 bars of 8 s; the last (A) leads back to Dm at 32 s
    for i, ch in enumerate(chords):
        t0 = i * BAR
        mids = note_names(*ch)
        build = min(1.0, t0 / LOOP)
        # strings: always (the low ones first; the high ones join as it builds)
        for j, m in enumerate(mids):
            if j >= 3 and t0 < 8:
                continue
            g = (0.22 if j < 2 else 0.14) * (0.35 + 0.65 * build) if t0 < LOOP else (0.22 if j < 2 else 0.15)
            s = strings(m, BAR + 2.5, g, bright=8 + 3 * build, seed=i * 10 + j)
            add(buf, t0 - 0.6, pan(s, -0.6 + 1.2 * j / 5))
        # choir: from 16 s, softly; "a" on top, "o" below
        if t0 >= 16:
            g = 0.5 if t0 >= LOOP else 0.25
            for j, m in enumerate(mids[2:]):
                c = choir(m + 12, BAR + 3.0, g * (0.6 if j == 0 else 0.45), vowel="o" if j < 2 else "a", seed=i * 10 + j)
                add(buf, t0 - 0.8, pan(c, -0.5 + 0.33 * j))
        # the drone under it all
        d = np.sin(2 * np.pi * hz(mids[0] - 12) * np.arange(int((BAR + 1) * SR)) / SR) * env(int((BAR + 1) * SR), 1.5, 1.5)
        add(buf, t0, pan(d.astype(np.float32) * 0.16, 0.0))
    # distant piano, from 24 s: a few notes, each echoed off the far walls
    r = np.random.default_rng(8)
    t = 24.0
    while t < L - 4:
        i = int(t // BAR)
        mids = note_names(*chords[min(i, len(chords) - 1)])
        m = r.choice(mids[2:]) + 12 * r.choice([1, 2])
        p = piano(int(m), 6.0, vel=r.uniform(0.35, 0.6), distant=0.6, seed=int(t * 10))
        side = r.uniform(-0.7, 0.7)
        for e in range(3):
            add(buf, t + e * 0.62, pan(p * (0.32 * 0.42 ** e), side * (1 if e % 2 == 0 else -1)))
        t += r.choice([2.0, 3.0, 4.0, 5.0])
    # atmospheric distortion: swells of grit and a low distorted rumble that come and go
    for at in (44.0, 70.0, 96.0):
        g = crackle(12.0, density=60, gain=0.05, seed=int(at)) * np.sin(np.linspace(0, np.pi, int(12 * SR))) ** 2
        add(buf, at, np.stack([g, np.roll(g, 900)]))
        rum = np.tanh(np.sin(2 * np.pi * 36 * np.arange(int(10 * SR)) / SR) * 3) * np.sin(np.linspace(0, np.pi, int(10 * SR))) ** 2 * 0.05
        add(buf, at + 1.0, pan(rum.astype(np.float32), 0))
    for at in (20.0, 58.0, 84.0, 108.0):
        add(buf, at, pan(noise_swell(7.0, 200, 1400, 0.03, seed=int(at)), r.uniform(-0.5, 0.5)))
    wet = reverb(buf, seconds=6.0, rt60=5.0, wet=0.55)
    # seamless loop: what rings on past the end is laid over the loop point
    n = int(L * SR)
    out = wet[:, :n].copy()
    over = wet[:, n:]
    j = int(LOOP * SR)
    out[:, j: j + over.shape[1]] += over
    write("destination", master(out, 0.8))


# ------------------------------------------------------------------ the fall

def ascension():
    L = 42.6
    CUT = 42.0
    buf = np.zeros((2, int(L * SR) + SR * 6), np.float32)
    BEAT = 0.5
    # the touch: a boom, the choir blooming open
    add(buf, 0.05, pan(taiko(3.0, 70, 30, 1.6, seed=1), 0))
    add(buf, 0.05, pan(np.sin(2 * np.pi * 32 * np.arange(int(4 * SR)) / SR).astype(np.float32) * np.exp(-np.arange(int(4 * SR)) / SR * 0.8).astype(np.float32) * 0.6, 0))
    for j, m in enumerate(note_names("D3", "A3", "D4", "F4", "A4", "E5")):
        add(buf, 0.2, pan(choir(m, 9.0, 0.55, "a", attack=1.2, seed=100 + j), -0.6 + 0.25 * j))
    # chords through the fall
    plan = [(0.0, ["D2", "A2", "D3", "F3"]), (6.0, ["Bb1", "F2", "Bb2", "D3"]), (10.0, ["F2", "C3", "F3", "A3"]), (14.0, ["C2", "G2", "C3", "E3"]),
            (18.0, ["D2", "A2", "D3", "F3"]), (22.0, ["Bb1", "F2", "Bb2", "D3"]), (26.0, ["F2", "C3", "F3", "A3"]), (30.0, ["C2", "G2", "C3", "E3"]),
            (34.0, ["G1", "D2", "G2", "Bb2"]), (36.0, ["Bb1", "F2", "Bb2", "D3"]), (38.0, ["C2", "G2", "C3", "E3"]), (40.0, ["D2", "A2", "D3", "F#3"])]
    for i, (t0, ch) in enumerate(plan):
        t1 = plan[i + 1][0] if i + 1 < len(plan) else CUT
        dur = t1 - t0
        mids = note_names(*ch)
        inten = min(1.0, t0 / 34.0)
        # strings: an 8th-note ostinato on the root, and the chord held above
        root = mids[0] + 12
        b = 0
        t = t0
        while t < t1 - 0.01:
            if t >= 3.0:
                acc = 1.0 if b % 4 == 0 else 0.65
                s = strings(root, BEAT * 0.55, 0.22 * (0.4 + 0.6 * inten) * acc, bright=10, attack=0.01, release=0.08, voices=3, seed=int(t * 100))
                add(buf, t, pan(s, -0.3))
                s = strings(root + 12, BEAT * 0.55, 0.12 * inten * acc, bright=12, attack=0.01, release=0.08, voices=3, seed=int(t * 100) + 1)
                add(buf, t + BEAT / 2, pan(s, 0.3))
            t += BEAT / 2 if t0 >= 24 else BEAT
            b += 1
        for j, m in enumerate(mids[1:]):
            add(buf, t0, pan(strings(m + 12, dur + 0.8, 0.12 + 0.1 * inten, bright=9 + 6 * inten, attack=0.6, release=0.6, seed=i * 9 + j), -0.5 + 0.5 * j))
        # choir, rising an octave as it goes
        if t0 >= 6.0:
            for j, m in enumerate(mids[1:]):
                up = 12 if t0 < 24 else 24
                add(buf, t0, pan(choir(m + up, dur + 1.0, 0.3 + 0.35 * inten, "a" if j else "o", attack=0.8, release=1.0, seed=i * 11 + j), -0.4 + 0.4 * j))
        # brass from 12 s, swelling with each chord
        if t0 >= 12.0:
            for j, m in enumerate(mids[:3]):
                add(buf, t0, pan(brass(m + 12, dur + 0.3, 0.18 + 0.25 * inten, swell=0.9, seed=i * 3 + j), -0.2 + 0.2 * j))
        # high string runs (arpeggios) in the last third
        if t0 >= 24.0:
            arp = mids[1:] + [mids[1] + 12, mids[2] + 12, mids[3] + 12]
            k = 0
            t = t0
            while t < t1 - 0.05:
                m = arp[k % len(arp)] + 24
                add(buf, t, pan(strings(m, 0.18, 0.07, bright=14, attack=0.005, release=0.05, voices=2, seed=int(t * 300)), 0.6 if k % 2 else -0.6))
                t += 0.125
                k += 1
    # percussion: sparse, then a pattern, then everything
    t = 3.0
    step = 0
    while t < CUT - 0.01:
        bar_pos = step % 8
        if t < 12.0:
            hit = bar_pos == 0
        elif t < 24.0:
            hit = bar_pos in (0, 3, 4, 6)
        elif t < 36.0:
            hit = True
        else:
            hit = True
        if hit:
            g = 0.55 if bar_pos == 0 else 0.32
            g *= 1.0 + 0.6 * min(1.0, t / 40.0)
            add(buf, t, pan(taiko(1.4, 100 if bar_pos else 85, 50, g, seed=step), -0.2 if step % 2 else 0.2))
        t += BEAT if t < 36.0 else BEAT / 2
        step += 1
    # timpani rolls into the big sections, and a long one into the end
    for t0, t1, m in ((10.5, 12.0, "D2"), (22.5, 24.0, "A1"), (33.0, 34.0, "G1"), (38.0, 42.0, "D2")):
        t = t0
        while t < t1:
            gap = 0.12 * (1 - 0.6 * (t - t0) / max(0.1, t1 - t0))
            add(buf, t, pan(timpani(note_names(m)[0], 1.5, 0.3 + 0.4 * (t - t0) / max(0.1, t1 - t0), seed=int(t * 50)), RNG.uniform(-0.3, 0.3)))
            t += max(0.05, gap)
    # cymbal swells into each section
    for at in (10.0, 22.0, 30.0, 34.0):
        add(buf, at - 2.0, np.stack([cymbal_swell(2.0, 0.7, seed=int(at)), cymbal_swell(2.0, 0.7, seed=int(at) + 1)]))
    # the riser, and the distortion climbing with it
    n = int((CUT - 28.0) * SR)
    tt = np.arange(n) / SR
    rise = np.sin(2 * np.pi * np.cumsum(80 * 2 ** (tt / (CUT - 28.0) * 4)) / SR) * (tt / tt[-1]) ** 2 * 0.12
    add(buf, 28.0, pan(rise.astype(np.float32), 0))
    add(buf, 28.0, np.stack([noise_swell(CUT - 28.0, 500, 7000, 0.0, seed=3)] * 2))
    nz = signal.lfilter(*signal.butter(2, 400 / (SR / 2), "high"), RNG.standard_normal(n)) * (tt / tt[-1]) ** 3 * 0.12
    add(buf, 28.0, np.stack([nz, np.roll(nz, 400)]).astype(np.float32))
    cr = crackle(CUT - 20.0, density=200, gain=1.0, seed=7) * np.linspace(0, 0.12, int((CUT - 20.0) * SR))
    add(buf, 20.0, np.stack([cr, np.roll(cr, 700)]))
    wet = reverb(buf, seconds=4.0, rt60=3.2, wet=0.4)
    # everything driven harder as it climbs, then cut dead at the flash
    m = int(L * SR)
    wet = wet[:, :m]
    tt = np.arange(m) / SR
    ramp = np.clip((tt - 2.0) / 36.0, 0, 1)
    ramp = ramp * ramp * (3 - 2 * ramp)                     # the crescendo: quiet after the touch, enormous at the end
    gain = 0.22 + 0.78 * ramp
    gain[: int(2.5 * SR)] = np.maximum(gain[: int(2.5 * SR)], 0.5 * np.exp(-tt[: int(2.5 * SR)] * 0.6))   # (the touch itself)
    drive = 1.2 + 2.2 * np.clip((tt - 20.0) / 22.0, 0, 1)
    wet = np.tanh(wet * gain * drive) / np.tanh(drive)
    wet[:, int(CUT * SR):] = 0.0
    fade = int(0.004 * SR)
    wet[:, int(CUT * SR) - fade: int(CUT * SR)] *= np.linspace(1, 0, fade)
    write("ascension", master(wet, 0.92))


# ------------------------------------------------------------------ sounds

def keytype():
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    r = np.random.default_rng(5)
    click = signal.lfilter(*signal.butter(2, [1800 / (SR / 2), 9000 / (SR / 2)], "band"), r.standard_normal(n)) * np.exp(-t * 260)
    thock = np.sin(2 * np.pi * 180 * t) * np.exp(-t * 55) * 0.5 + np.sin(2 * np.pi * 420 * t) * np.exp(-t * 90) * 0.25
    bottom = np.zeros(n)
    k = int(0.028 * SR)
    bottom[k:] = (signal.lfilter(*signal.butter(2, [900 / (SR / 2), 5000 / (SR / 2)], "band"), r.standard_normal(n - k)) * np.exp(-t[: n - k] * 320)) * 0.55
    x = (click + thock + bottom).astype(np.float32)
    write("keytype", master(np.stack([x, x * 0.92]), 0.8), q=6)


def birds():
    L = 24.0
    n = int(L * SR)
    buf = np.zeros((2, n), np.float32)
    r = np.random.default_rng(12)
    t = 0.2
    while t < L - 1.5:
        kind = r.integers(0, 4)
        p = r.uniform(-0.9, 0.9)
        far = r.uniform(0.25, 1.0)
        if kind == 0:          # a run of quick chirps
            k = r.integers(3, 8)
            f0 = r.uniform(3200, 5200)
            for i in range(k):
                d = r.uniform(0.04, 0.07)
                m = int(d * SR)
                tt = np.arange(m) / SR
                f = f0 * (1 + 0.35 * np.sin(np.pi * tt / d)) * (1 - 0.1 * i / k)
                s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d) ** 2
                add(buf, t + i * (d + 0.03), pan(s.astype(np.float32) * 0.12 * far, p))
        elif kind == 1:        # a falling whistle
            d = r.uniform(0.35, 0.7)
            m = int(d * SR)
            tt = np.arange(m) / SR
            f = np.linspace(r.uniform(3800, 4600), r.uniform(2200, 2800), m) * (1 + 0.04 * np.sin(2 * np.pi * 28 * tt))
            s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d)
            add(buf, t, pan(s.astype(np.float32) * 0.1 * far, p))
        elif kind == 2:        # a trill
            d = r.uniform(0.5, 1.0)
            m = int(d * SR)
            tt = np.arange(m) / SR
            f = r.uniform(4500, 6000) + 600 * np.sign(np.sin(2 * np.pi * r.uniform(18, 26) * tt))
            s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d) ** 0.5
            add(buf, t, pan(s.astype(np.float32) * 0.05 * far, p))
        else:                  # two notes, a wood pigeon far off
            for i in range(2):
                d = 0.42
                m = int(d * SR)
                tt = np.arange(m) / SR
                s = np.sin(2 * np.pi * (520 - 40 * i) * tt) * np.sin(np.pi * tt / d) ** 2
                add(buf, t + i * 0.55, pan(s.astype(np.float32) * 0.06, p))
        t += r.uniform(0.3, 1.4)
    air = signal.lfilter(*signal.butter(1, 800 / (SR / 2)), r.standard_normal(n)) * 0.01
    buf += np.stack([air, np.roll(air, 3000)]).astype(np.float32)
    wet = reverb(buf, seconds=1.5, rt60=0.9, wet=0.2)
    out = wet[:, :n].copy()
    out[:, : wet.shape[1] - n] += wet[:, n:]
    write("birds", master(out, 0.5), q=4)


if __name__ == "__main__":
    import sys
    which = sys.argv[1:] or ["keytype", "birds", "destination", "ascension"]
    print("ending music:")
    for w in which:
        globals()[w]()
