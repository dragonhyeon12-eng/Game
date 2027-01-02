"""All the music and sounds, made from nothing: soft detuned pads, a small old game-machine voice, bells, tape.
One melody (TUNE) runs through everything; each place hears it its own way. Slow, warm, a little out of focus.
usage: music.py [names...]   -> audio/*.ogg"""
import numpy as np, sys, os, subprocess
from scipy import signal
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../audio")
ROOT = 61                                     # D flat
PENTA = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21]
TUNE = [3, 4, 6, 5, 3, 2, 1, 2]               # (scripts/places/verge.gd sings the same)
rng = np.random.default_rng(1247)
hz = lambda m: 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)


def env(n, a, d, s, r, hold):
    """attack, decay, sustain level, release; `hold` seconds held"""
    t = np.arange(n) / SR; e = np.where(t < a, t / max(a, 1e-4), s + (1 - s) * np.exp(-(t - a) / max(d, 1e-4))); off = np.clip((t - hold) / max(r, 1e-4), 0, None); return e * np.exp(-off * 3.2)


def lp(x, f, order=2): return signal.sosfilt(signal.butter(order, min(f, SR * 0.45) / (SR / 2), output="sos"), x, axis=0)
def hp(x, f, order=2): return signal.sosfilt(signal.butter(order, f / (SR / 2), "high", output="sos"), x, axis=0)
def ring(x, f): return lp(np.concatenate([x, x]), f, 1)[len(x):]          # (for what goes round: a filter that starts from nothing makes a tick at the join)
def pan(x, p): a = (p + 1) * np.pi / 4; return np.stack([x * np.cos(a), x * np.sin(a)], 1)


def put(mix, x, at, g=1.0):
    """Into a loop: what runs past the end comes in again at the start."""
    i = int(at * SR) % len(mix); n = len(x)
    while n > 0:
        k = min(n, len(mix) - i); mix[i:i + k] += x[:k] * g; x = x[k:]; n -= k; i = 0


def saw(f, t, ph=0.0, bright=9):
    """A few harmonics only: soft from the start."""
    p = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR + ph; o = np.zeros_like(t)
    for k in range(1, bright): o += np.sin(p * k) / k * np.exp(-k * 0.16)
    return o


def pad(notes, dur, warm=900, a=1.8, r=2.6):
    n = int((dur + r) * SR); t = np.arange(n) / SR; o = np.zeros((n, 2))
    for m in notes:
        for v in range(4):
            cents = [-9, -3, 4, 10][v]; f = hz(m + cents / 100) * (1 + 0.0016 * np.sin(2 * np.pi * (0.11 + 0.07 * v) * t + rng.random() * 6)); o += pan(saw(f, t, rng.random() * 6), [-0.85, 0.35, -0.3, 0.9][v])
    e = env(n, a, 3.0, 0.85, r, dur)[:, None]; w = warm * (1 + 0.25 * np.sin(2 * np.pi * 0.05 * rng.random()))
    return lp(o, w, 2) * e / (len(notes) * 4) * 1.7


def chip(m, dur, duty=0.25, vib=0.006, g=1.0, slide=None):
    """The old game machine: a narrow pulse, late vibrato, stepped a little, then heard through a wall."""
    n = int((dur + 0.5) * SR); t = np.arange(n) / SR; f = hz(m) * (1 + vib * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - 0.25) / 0.4, 0, 1))
    if slide is not None: f = f * 2 ** ((slide - m) / 12 * np.exp(-t / 0.045))
    p = np.cumsum(f) / SR; o = np.zeros(n)
    for k in range(1, 14):
        if hz(m) * k > 7000: break
        o += np.sin(np.pi * k * duty) / k * np.cos(2 * np.pi * k * p)
    e = env(n, 0.012, 0.5, 0.55, 0.28, dur); e = np.round(e * 15) / 15; e = lp(e, 60, 1); return lp(o, 2600, 1) * e * 0.8 * g


def bell(m, dur=3.2, g=1.0):
    n = int(dur * SR); t = np.arange(n) / SR; f = hz(m); o = sum(a * np.sin(2 * np.pi * f * k * t + rng.random() * 0.2) * np.exp(-t / d) for k, a, d in ((1, 1.0, 1.1), (2.001, 0.35, 0.6), (3.01, 0.16, 0.30), (5.4, 0.07, 0.10)))
    return o * np.clip(t / 0.004, 0, 1) * g * 0.6


def keys(m, dur, g=1.0):
    """An electric piano, tired."""
    n = int((dur + 1.2) * SR); t = np.arange(n) / SR; f = hz(m); i = 1.6 * np.exp(-t / 0.5) + 0.25; o = np.sin(2 * np.pi * f * t + i * np.sin(2 * np.pi * f * t)) + 0.10 * np.sin(2 * np.pi * f * 7 * t) * np.exp(-t / 0.05)
    return o * env(n, 0.006, 1.6, 0.25, 0.7, dur) * g * 0.6 * (1 + 0.10 * np.sin(2 * np.pi * 3.1 * t))


def bass(m, dur, g=1.0):
    n = int((dur + 0.4) * SR); t = np.arange(n) / SR; f = hz(m); return np.tanh((np.sin(2 * np.pi * f * t) + 0.22 * np.sin(4 * np.pi * f * t)) * 1.2) * env(n, 0.03, 2.0, 0.7, 0.4, dur) * g


def kick(): n = int(0.5 * SR); t = np.arange(n) / SR; return np.sin(2 * np.pi * (46 * t + 9 * (1 - np.exp(-t / 0.03)))) * np.exp(-t / 0.14)
def snap():
    """8-bit noise: held, so it crunches; then softened."""
    n = int(0.32 * SR); x = np.repeat(rng.choice([-1.0, 1.0], n // 6 + 1), 6)[:n]; return lp(hp(x, 700), 3000) * np.exp(-np.arange(n) / SR / 0.065) * 0.5
def tick(): n = int(0.06 * SR); x = np.repeat(rng.choice([-1.0, 1.0], n // 2 + 1), 2)[:n]; return lp(hp(x, 3000), 6500) * np.exp(-np.arange(n) / SR / 0.012) * 0.2


def reverb(x, secs, dark=2600, seed=3):
    """A big soft room: noise that dies away, duller as it goes. Goes round the loop."""
    r = np.random.default_rng(seed); n = int(secs * 1.6 * SR); t = np.arange(n) / SR; ir = r.normal(size=(n, 2)) * np.exp(-t / (secs / 3.4))[:, None]; ir *= np.clip(t / 0.03, 0, 1)[:, None]
    ir = lp(ir, dark, 1); late = np.clip(t / (secs * 0.6), 0, 1)[:, None]; ir = ir * (1 - late) + lp(ir, dark * 0.35, 1) * late * 1.6; ir = hp(ir, 160, 1); ir /= np.sqrt((ir ** 2).sum(0))
    L = len(x); m = L
    while m < n: m += L
    pad_ir = np.zeros((L, 2)); 
    for i in range(0, n, L): k = min(L, n - i); pad_ir[:k] += ir[i:i + k]
    return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(pad_ir, axis=0), n=L, axis=0)


def echo(x, time, fb=0.45, taps=5, dark=1800):
    o = np.zeros_like(x); s = x
    for k in range(1, taps + 1): s = lp(np.roll(s[:, ::-1], int(time * SR), 0), dark, 1); o += s * fb ** k
    return o


def tape(x, wow=0.0016, hiss=0.0011):
    """It wanders, very slightly, a whole number of times each loop, so the join can't be heard."""
    L = len(x); t = np.arange(L) / L; secs = L / SR; d = np.zeros(L)
    for f, a in ((round(secs * 0.55), 1.0), (round(secs * 0.21), 1.4), (round(secs * 6.1), 0.05)): d += a * np.sin(2 * np.pi * f * t + rng.random() * 6) / max(f / secs, 0.1) / (2 * np.pi) * wow
    idx = np.arange(L) + d * SR; i = np.floor(idx).astype(int); u = (idx - i)[:, None]; x = x[i % L] * (1 - u) + x[(i + 1) % L] * u
    h = rng.normal(size=(L, 2)); return x + lp(hp(h, 900, 1), 5000, 1) * hiss


def master(x, level=-17.0, top=7000):
    x = np.concatenate([x[-SR:], x]); x = hp(lp(x, top, 1), 32, 2)[SR:]; mid = x.mean(1, keepdims=True); x = mid * 1.25 + (x - mid) * 0.62;      # (wide, but still all there on one small speaker)
    rms = np.sqrt((x ** 2).mean()); x = x * 10 ** (level / 20) / rms; return np.tanh(x * 1.25) / 1.25


def save(name, x, q=2, fade=False):
    x = np.clip(x, -0.98, 0.98); ch = 1 if x.ndim == 1 else 2; os.makedirs(OUT, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "%s/%s.ogg" % (OUT, name)], input=x.astype(np.float32).tobytes(), check=True)
    print("%-16s %5.1f s %5d KB" % (name, len(x) / SR, os.path.getsize("%s/%s.ogg" % (OUT, name)) // 1024), flush=True)


# ---------------------------------------------------------------- the songs. Chords as semitones from D flat; a bar is four slow beats.
A = [[0, 7, 11, 14, 16], [-3, 4, 7, 12, 14], [-7, 0, 5, 9, 16], [-5, 2, 7, 12, 14]]                      # I maj9, vi 9, IV maj9, V sus
B = [[-7, 0, 4, 9, 14], [-8, -1, 4, 7, 14], [-10, -3, 5, 7, 12], [-5, 2, 5, 12, 14]]                    # IV, iii, ii, V: the turn
C = [[-7, 0, 4, 9, 11], [-7, 0, 3, 8, 14], [0, 7, 11, 14, 16], [0, 7, 9, 14, 16]]                      # IV, iv (it catches), home


def room(bars, bpm): b = 60 / bpm; return np.zeros((int(bars * 4 * b * SR), 2)), b


def tune_at(bus, voice, t0, b, octave=0, notes=TUNE, lens=(1, 1, 1.5, 0.5, 1, 1, 1, 1), g=1.0, spread=0.25):
    t = t0; prev = None
    for i, (k, l) in enumerate(zip(notes, lens)):
        m = ROOT + 12 * octave + (PENTA[k % 10] + 12 * (k // 10) if isinstance(k, int) else int(k));          # (1.5-style numbers: plain semitones, for notes outside the scale) x = voice(m, l * b * 0.92, prev); put(bus, pan(x, spread * (-1) ** i), t, g); t += l * b; prev = m


def theme():
    """The train: everything at once, but far away. 57 beats a minute, felt in half time."""
    x, b = room(24, 57); bus = np.zeros_like(x); dry = np.zeros_like(x); lead = np.zeros_like(x)
    form = A + A + B + A + C + A[:2] + C[2:]
    for i, c in enumerate(form):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c], 4 * b, 820), t, 0.9); put(dry, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 3.4 * b), 0), t, 0.30)
        for k in range(8):                    # a bell pattern that never quite lands on the beat
            n = c[[1, 3, 4, 2, 3, 4, 1, 3][k]]; put(bus, pan(bell(ROOT + 12 + n, 2.4), 0.6 * np.sin(k * 2.1 + i)), t + (k * 0.5 + 0.02 * rng.normal()) * b, 0.15 if i > 3 else 0.09)
        if 4 <= i < 22:
            for k, v in ((0, 1.0), (2.5, 0.55)): put(dry, pan(kick(), 0), t + k * b, 0.42 * v)
            put(dry, pan(snap(), 0.1), t + 2 * b, 0.20)
            for k in range(8): put(dry, pan(tick(), 0.4), t + (k * 0.5 + (0.09 if k % 2 else 0)) * b, 0.35 if k % 2 else 0.2)
    v = lambda m, d, p: chip(m, d, slide=p)
    for bar, notes, lens in ((4, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1)), (6, [3, 4, 6, 7, 6, 4, 3], (1, 1, 1.5, 0.5, 1, 1, 2)), (8, [4, 6, 5, 4, 3, 2, 3, 4], (1.5, 0.5, 1, 1, 1.5, 0.5, 1, 1)), (10, [2, 3, 4, 3, 1, 2], (1, 1, 1, 1, 1, 3)), (12, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1)), (14, [3, 4, 6, 8, 7, 6, 5], (1, 1, 1.5, 0.5, 1, 1, 2)), (16, [6, 5, 4, 8.0, 12.0, 14.0], (2, 1, 1, 2, 1, 1)), (18, [3, 2, 0], (2, 2, 4)), (20, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1))):
        tune_at(lead, v, bar * 4 * b, b, 1, notes, lens, 0.17)
    low = lambda m, d, p: chip(m, d, 0.5, 0.004); tune_at(lead, low, 12 * 4 * b, b, 0, [1, 2, 4, 3, 1, 0, 0, 0], (1, 1, 1.5, 0.5, 1, 1, 1, 1), 0.10)
    wet = bus + lead * 0.9; y = bus * 0.8 + dry + lead * 0.75 + echo(lead, 0.75 * b, 0.5) * 0.7 + reverb(wet, 4.5) * 0.85; return master(tape(y, 0.0022, 0.0016), -17.0, 5200)


def hill():
    """Up a hill with a kite: plucks that skip, the tune high and small, no drums."""
    x, b = room(16, 66); bus = np.zeros_like(x); lead = np.zeros_like(x); form = A + B + A + C
    for i, c in enumerate(form):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c[:4]], 4 * b, 1000), t, 0.62); put(bus, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 3.0 * b), 0), t, 0.16)
        for k, s in enumerate((0, .75, 1.5, 2, 2.75, 3.5)): put(lead, pan(chip(ROOT + 12 + c[[1, 3, 2, 4, 3, 2][k]], 0.10, 0.125, 0.0), 0.5 * np.sin(k * 1.7)), t + s * b, 0.085)
    v = lambda m, d, p: bell(m, 3.0) * 1.1
    for bar, notes, lens in ((2, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1)), (6, [6, 7, 8, 7, 6, 4, 5], (1, 1, 1, 1, 1.5, 0.5, 2)), (10, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1)), (14, [4, 6, 8, 6, 5], (1, 1, 2, 2, 2))): tune_at(lead, v, bar * 4 * b, b, 1, notes, lens, 0.24)
    y = bus + lead + echo(lead, 0.75 * b, 0.5) * 0.8 + reverb(bus * 0.6 + lead, 5.0, 3400) * 0.95; return master(tape(y, 0.0014, 0.0008), -19.0, 7000)


def verge():
    """Mostly room for the birds: two chords, a drone, a note now and then."""
    x, b = room(12, 54); bus = np.zeros_like(x); lead = np.zeros_like(x)
    for i in range(6): c = [[0, 7, 14, 16], [-7, 0, 9, 14], [0, 7, 11, 16], [-7, 0, 7, 9], [-3, 4, 7, 14], [-5, 2, 7, 12]][i]; put(bus, pad([ROOT - 12 + n for n in c], 8 * b, 760, 3.0, 4.0), i * 8 * b, 0.8)
    for i in range(18): put(lead, pan(keys(ROOT + PENTA[rng.choice([0, 1, 2, 3, 4, 5])] + 12 * rng.integers(0, 2), 0.7), rng.uniform(-0.7, 0.7)), (i * 2.6 + rng.random()) * b, 0.12)
    return master(tape(bus + lead + echo(lead, 1.0 * b, 0.5) + reverb(bus * 0.5 + lead, 5.5) * 0.9, 0.0018, 0.0010), -21.5, 5000)


def pool():
    """Under water: everything low and round, drops of bells, the tune slowed to half."""
    x, b = room(16, 50); bus = np.zeros_like(x); lead = np.zeros_like(x); form = C + A + C + B
    for i, c in enumerate(form):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c], 4 * b, 560, 2.4, 3.6), t, 1.0); put(bus, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 3.6 * b), 0), t, 0.22)
        for k in range(3): put(lead, pan(bell(ROOT + 24 + c[rng.integers(1, 5)], 2.6), rng.uniform(-0.8, 0.8)), t + rng.uniform(0, 4) * b, 0.10)
    v = lambda m, d, p: chip(m, d, 0.5, 0.008, slide=p)
    tune_at(lead, v, 4 * 4 * b, b, 0, TUNE, (2, 2, 3, 1, 2, 2, 2, 2), 0.17); tune_at(lead, v, 12 * 4 * b, b, 0, [4, 6, 5, 4, 2, 3], (3, 1, 2, 2, 3, 3), 0.15)
    y = bus + lp(lead, 1700, 1) + echo(lead, 1.5 * b, 0.55, 5, 1200) * 0.9 + reverb(bus * 0.7 + lead, 7.0, 1700) * 1.1; return master(tape(y, 0.0030, 0.0010), -18.5, 3400)


def terrace():
    """An electric piano somebody left on, brushed drums, the tune in no hurry."""
    x, b = room(16, 58); bus = np.zeros_like(x); lead = np.zeros_like(x); dry = np.zeros_like(x); form = A + C + B + A[:2] + C[2:]
    for i, c in enumerate(form):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c[:3]], 4 * b, 620), t, 0.45); put(dry, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 1.8 * b), 0), t, 0.24); put(dry, pan(bass(ROOT - 24 + c[1], 1.0 * b), 0), t + 2.5 * b, 0.15)
        for s, g in ((0, 1.0), (1.55, 0.55), (2.98, 0.4)):
            for j, n in enumerate(c[1:]): put(bus, pan(keys(ROOT + n, 1.3 * b if s == 0 else 0.6 * b), -0.4 + 0.27 * j), t + s * b + j * 0.018 + rng.random() * 0.01, 0.105 * g)
        if 2 <= i < 15:
            put(dry, pan(lp(snap(), 1500, 1), 0.1), t + 1 * b, 0.10); put(dry, pan(lp(snap(), 1500, 1), 0.1), t + 3 * b, 0.13); put(dry, pan(kick(), 0), t, 0.28); put(dry, pan(kick(), 0), t + 2.5 * b, 0.16)
    v = lambda m, d, p: keys(m, d, 1.2)
    for bar, notes, lens in ((4, [6, 5, 4, 8.0, 12.0], (2, 1, 1, 2, 2)), (6, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1)), (10, [4, 3, 2, 1, 2, 3], (1.5, 0.5, 2, 1.5, 0.5, 2)), (12, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1))): tune_at(lead, v, bar * 4 * b, b, 1, notes, lens, 0.17)
    y = bus + dry + lead + echo(lead, 0.75 * b, 0.4) * 0.6 + reverb(bus * 0.6 + lead, 3.6, 2400) * 0.7; return master(tape(y, 0.0024, 0.0018), -18.0, 5000)


def cloud():
    """Nearly nothing: long chords going over, one voice at the very top."""
    x, b = room(12, 46); bus = np.zeros_like(x); lead = np.zeros_like(x)
    for i, c in enumerate(A + C + A[:2] + C[2:]):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c] + [ROOT + 12 + c[-1]], 4 * b, 1150, 3.0, 4.5), t, 0.9)
        n = int(5 * b * SR); tt = np.arange(n) / SR; f = hz(ROOT + 12 + c[3]); put(lead, pan(np.sin(2 * np.pi * f * tt + 0.8 * np.sin(2 * np.pi * 4.2 * tt) * 0.3) * np.sin(np.pi * tt / tt[-1]) ** 2, 0.5 * (-1) ** i), t, 0.05)
    v = lambda m, d, p: bell(m, 4.5); tune_at(lead, v, 4 * 4 * b, b, 1, TUNE, (2, 2, 3, 1, 2, 2, 2, 2), 0.13); tune_at(lead, v, 10 * 4 * b, b, 1, [4, 2, 0], (2, 2, 4), 0.12)
    y = bus + lead + echo(lead, 1.0 * b, 0.55) * 0.8 + reverb(bus + lead, 8.0, 3000) * 1.2; return master(tape(y, 0.0016, 0.0008), -20.0, 5600)


def glass(m, dur, g=1.0):
    """A wet finger round the rim of a glass: slow to start, never quite still."""
    n = int((dur + 1.6) * SR); t = np.arange(n) / SR; f = hz(m) * (1 + 0.0012 * np.sin(2 * np.pi * 0.7 * t)); p = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(p) + 0.20 * np.sin(2 * p + 0.4) + 0.06 * np.sin(3 * p)) * (1 + 0.10 * np.sin(2 * np.pi * 3.7 * t)) * env(n, min(0.22, dur * 0.4), 2.2, 0.55, 1.3, dur) * g * 0.55


def baths():
    """A long tiled room, and everything in it ringing: glasses, very few notes, the tune left hanging in the air."""
    x, b = room(14, 48); bus = np.zeros_like(x); lead = np.zeros_like(x); form = A[:2] + C[:1] + B[3:] + A + C[:2] + A[:2] + C[2:]
    for i, c in enumerate(form):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c[:4]], 4 * b, 700, 2.8, 4.0), t, 0.62); put(bus, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 3.4 * b), 0), t, 0.13)
        for k, s in enumerate((0, 1.5, 2.75)): put(lead, pan(bell(ROOT + 12 + c[[1, 3, 4][(k + i) % 3]], 3.4), 0.75 * np.sin(k * 2.3 + i)), t + (s + 0.03 * rng.normal()) * b, 0.075)
    v = lambda m, d, p: glass(m, d); tune_at(lead, v, 2 * 4 * b, b, 1, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1), 0.15); tune_at(lead, v, 6 * 4 * b, b, 1, [4, 6, 7, 6, 4, 3], (1.5, 1.5, 1, 1, 1, 2), 0.13); tune_at(lead, v, 10 * 4 * b, b, 0, TUNE, (2, 2, 3, 1, 2, 2, 2, 2), 0.16)
    y = bus + lead * 0.7 + echo(lead, 1.0 * b, 0.55, 5, 2400) * 0.7 + reverb(bus * 0.5 + lead, 9.0, 3200) * 1.3; return master(tape(y, 0.0014, 0.0006), -20.0, 6400)


def arches():
    """The end of a warm day: a plucked thing, a slow sway, the old machine humming along from another room."""
    def pluck(m, dur=2.2, g=1.0):
        n = int(dur * SR); t = np.arange(n) / SR; f = hz(m); return sum(np.sin(2 * np.pi * f * k * t * (1 + 0.0002 * k * k)) / k ** 1.25 * np.exp(-t * (0.9 + 0.85 * k)) for k in range(1, 9)) * np.clip(t / 0.003, 0, 1) * g * 0.5
    x, b = room(16, 60); bus = np.zeros_like(x); lead = np.zeros_like(x); dry = np.zeros_like(x); form = C[:2] + A[:2] + A + B + C + A[2:]
    for i, c in enumerate(form[:16]):
        t = i * 4 * b; put(bus, pad([ROOT - 12 + n for n in c[:4]], 4 * b, 760, 2.0, 3.0), t, 0.55); put(dry, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12), 2.4 * b), 0), t, 0.22); put(dry, pan(bass(ROOT - 24 + (c[0] if c[0] > -8 else c[0] + 12) + 7, 0.9 * b), 0), t + 3 * b, 0.12)
        for k, s in enumerate((0, 0.67, 1.33, 2.0, 2.67, 3.33)): put(lead, pan(pluck(ROOT + c[[1, 2, 3, 4, 3, 2][k]]), 0.45 * np.sin(k * 1.9 + i)), t + (s + 0.015 * rng.normal()) * b, 0.115 if k else 0.15)
        if i >= 4: put(dry, pan(lp(snap(), 1300, 1), 0.15), t + 2 * b, 0.09); put(dry, pan(kick(), 0), t, 0.24)
    v = lambda m, d, p: chip(m, d, 0.5, 0.006, slide=p); g2 = lambda m, d, p: pluck(m, 2.6)
    tune_at(lead, g2, 4 * 4 * b, b, 1, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1), 0.24); tune_at(lead, v, 8 * 4 * b, b, 0, [4, 6, 5, 4, 3, 4], (2, 1, 1, 1.5, 0.5, 2), 0.10); tune_at(lead, v, 12 * 4 * b, b, 1, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1), 0.085); tune_at(lead, g2, 12 * 4 * b, b, 1, TUNE, (1, 1, 1.5, 0.5, 1, 1, 1, 1), 0.16)
    y = bus + dry + lead + echo(lead, 0.67 * b, 0.42) * 0.55 + reverb(bus * 0.6 + lead, 4.6, 2700) * 0.8; return master(tape(y, 0.0022, 0.0014), -18.5, 5400)


def drowned():
    """The song of the long tiled room (baths), at the bottom of the water: half as fast, the machine running down and catching itself, and one note of every chord gone wrong."""
    s = 84.0; n = int(s * SR); x = np.zeros((n, 2)); far = np.zeros((n, 2)); q = np.arange(n) / SR
    for i, c in enumerate(([0, 7, 11, 13], [-3, 4, 6, 12], [-8, 0, 3, 11], [-1, 5, 6, 12], [-3, 3, 4, 9], [-5, 1, 2, 8])): put(x, pad([ROOT - 24 + v for v in c], 12.0, 380, 5.0, 6.0), i * 14.0, 0.75); put(x, pan(bass(ROOT - 36 + max(c[0], -8) + (12 if c[0] < -4 else 0), 11.0), 0), i * 14.0, 0.20)
    def worn(m, d, g):                       # a glass, and the tape it's on slowing under it
        k = int((d + 2.5) * SR); t = np.arange(k) / SR; f = hz(m) * (1 - 0.022 * np.clip(t / d, 0, 1) ** 2 + 0.0035 * np.sin(2 * np.pi * 0.7 * t + m)); p = 2 * np.pi * np.cumsum(f) / SR; return (np.sin(p) + 0.32 * np.sin(2.76 * p) * np.exp(-t / 0.5) + 0.12 * np.sin(5.4 * p) * np.exp(-t / 0.16)) * np.clip(t / 0.02, 0, 1) * np.exp(-t / (d * 0.55)) * g
    at = 7.0
    for k, (i, d) in enumerate(zip(TUNE + [4, 3, 1, 0], (3.2, 3.2, 4.8, 1.8, 3.4, 3.4, 3.6, 7.5, 3.4, 3.8, 4.2, 9.0))): m = ROOT + PENTA[i] - (1 if k in (3, 7, 10) else 0); put(far, pan(worn(m, d, 1.0), 0.6 * np.sin(k * 1.7)), at, 0.10); put(far, pan(worn(m - 12.13, d, 1.0), -0.6 * np.sin(k * 1.7)), at + 0.09, 0.045); at += d * 1.35
    for k in range(5): f = round(hz(ROOT - 1 + (0, 6, 1, 7, 0)[k]) * s) / s; e = np.exp(-(((q - 9 - k * 16.5) / 4.2) ** 2)); far += pan(np.sin(2 * np.pi * f * q + 1.2 * np.sin(2 * np.pi * round(5.1 * s) / s * q)) * e, (-1) ** k * 0.8) * 0.020          # somebody humming, or a pipe
    y = x + far * 0.5 + echo(far, 1.9, 0.6, 4, 1400) * 0.7 + reverb(x * 0.35 + far, 12.0, 1500, 9) * 1.7; return master(tape(y, 0.0060, 0.0011), -21.0, 3600)


def nobody():
    """A music box in another room, wound a while ago. It plays the tune, slower and slower; somebody winds it; it isn't the same after. Under it the street, and one held chord that won't settle."""
    s = 92.0; n = int(s * SR); x = np.zeros((n, 2)); far = np.zeros((n, 2)); q = np.arange(n) / SR
    for i, c in enumerate(([0, 7, 10, 15], [-1, 6, 11, 14], [-4, 3, 8, 14], [-5, 2, 8, 13], [1, 8, 10, 16])): put(x, pad([ROOT - 24 + v for v in c], 16.0, 330, 6.0, 7.0), i * 18.4, 0.72)
    def tine(m, g):                          # a comb of steel teeth: a click, and a small clear note with a bend in it
        k = int(3.4 * SR); t = np.arange(k) / SR; f = hz(m) * (1 + 0.0022 * np.sin(2 * np.pi * 1.1 * t + m)); p = 2 * np.pi * np.cumsum(f) / SR
        return (np.sin(p) * np.exp(-t / 0.85) + 0.30 * np.sin(2.92 * p) * np.exp(-t / 0.20) + 0.16 * np.sin(5.9 * p) * np.exp(-t / 0.06) + rng.normal(size=k) * np.exp(-t / 0.0015) * 0.10) * np.clip(t / 0.0015, 0, 1) * g
    at = 5.0
    for go in range(2):                      # twice through: running down each time, the second time from further gone
        step = 0.62 + 0.10 * go
        for k, i in enumerate(TUNE + [4, 3, 1, 0] + TUNE[:6 + go]):
            m = ROOT + 12 + PENTA[i] - (1 if (k * 5 + go * 3) % 7 == 3 else 0) - 0.35 * go - (k / 18.0) ** 2 * 0.5; put(far, pan(tine(m, 1.0), 0.5 * np.sin(k * 1.3)), at, 0.085)
            if k % 4 == 0: put(far, pan(tine(m - 12 - (5 if k % 8 else 0), 1.0), -0.4), at + 0.02, 0.055)
            at += step * (1.5 if k % 4 == 3 else 1.0); step *= 1.055 + 0.012 * go
        at += 7.0
    for k in range(4): f = round(hz(ROOT + 11 + (0, 1, -6, 0.5)[k]) * s) / s; e = np.exp(-(((q - 14 - k * 21.0) / 5.0) ** 2)); far += pan(np.sin(2 * np.pi * f * q + 0.7 * np.sin(2 * np.pi * round(4.3 * s) / s * q)) * e, (-1) ** k * 0.85) * 0.010
    y = x + far * 0.45 + echo(far, 1.3, 0.45, 4, 1700) * 0.45 + reverb(x * 0.30 + far, 7.5, 1900, 13) * 1.4; return master(tape(y, 0.0085, 0.0016), -21.0, 4200)


def lines():
    """The verge's tune on something bowed, a wire as long as a street: each note starts before it's in tune, and the wind takes the end of it. Under it, mains hum, and a drum a very long way off that's keeping no time at all."""
    s = 96.0; n = int(s * SR); x = np.zeros((n, 2)); far = np.zeros((n, 2)); q = np.arange(n) / SR
    for i, c in enumerate(([0, 7, 14, 15], [-2, 5, 13, 14], [-5, 2, 8, 14], [-4, 3, 10, 11], [-7, 0, 6, 13])): put(x, pad([ROOT - 26 + v for v in c], 17.0, 300, 7.0, 8.0), i * 19.2, 0.78)
    def bowed(m, d, g):
        k = int((d + 3.0) * SR); t = np.arange(k) / SR; f = hz(m) * (1 - 0.030 * np.exp(-t / 0.5) + 0.0045 * np.sin(2 * np.pi * 4.6 * t) * np.clip(t / 1.4, 0, 1) - 0.018 * np.clip((t - d) / 3.0, 0, 1)); p = 2 * np.pi * np.cumsum(f) / SR
        e = np.clip(t / 0.8, 0, 1) ** 1.6 * np.clip((d + 3.0 - t) / 3.0, 0, 1) ** 1.8; air_ = hp(lp(rng.normal(size=k), 2600, 1), 700, 1) * 0.05; return (sum(np.sin(h * p + h) / h ** 1.35 * (0.6 + 0.4 * np.sin(2 * np.pi * (0.11 * h) * t + h)) for h in range(1, 9)) * 0.55 + air_) * e * g
    at = 6.0
    for k, (i, d) in enumerate(zip(TUNE + [4, 3, 1, 0], (3.4, 3.4, 5.0, 2.0, 3.6, 3.8, 4.0, 9.0, 4.0, 4.4, 5.0, 9.5))): m = ROOT - 12 + PENTA[i] - (1 if k in (2, 6, 9) else 0); put(far, pan(bowed(m, d, 1.0), 0.5 * np.sin(k * 2.1)), at, 0.060); put(far, pan(bowed(m + 6 + (k % 3), d * 0.8, 1.0), -0.6 * np.sin(k * 1.4)), at + 0.9, 0.016); at += d * 1.25 + 0.9
    for k in range(9): t = np.arange(int(3.0 * SR)) / SR; put(far, pan(np.sin(2 * np.pi * (38 * t + 3 * (1 - np.exp(-t / 0.05)))) * np.exp(-t / 0.55) * np.clip(t / 0.012, 0, 1), 0.3 * np.sin(k)), 9.0 + k * 9.6 + 2.1 * np.sin(k * 2.7), 0.22)
    hum = sum(np.sin(2 * np.pi * 50 * h * q + h) * (0.5 + 0.5 * np.sin(2 * np.pi * h * 3 / s * q)) / h ** 1.2 for h in (1, 2, 3, 5, 7)) * 0.012; x += np.stack([hum, hum], 1)
    y = x + far * 0.5 + echo(far, 1.7, 0.5, 4, 1300) * 0.5 + reverb(x * 0.3 + far, 9.0, 1500, 17) * 1.4; return master(tape(y, 0.0060, 0.0013), -21.0, 3600)


def muzak(slow=1.9, down=5.0, bars=12):
    """The arches' tune the way a shop would play it: an organ, a vibraphone, brushes; and the machine it's on, running slow. Goes round."""
    b = 60 / 92 * slow; n = int(bars * 4 * b * SR); x = np.zeros((n, 2)); lead = np.zeros((n, 2)); k0 = ROOT - down; form = C[:2] + A[:2] + A + B
    def organ(m, d): k = int((d + 0.3) * SR); t = np.arange(k) / SR; f = hz(m); return sum(np.sin(2 * np.pi * f * h * t * (1 + 0.0004 * h) + 0.25 * np.sin(2 * np.pi * 5.6 / slow * t)) * g for h, g in ((1, 1.0), (2, 0.6), (3, 0.35), (4, 0.22), (8, 0.06))) * np.clip(t / 0.03, 0, 1) * np.clip((d + 0.3 - t) / 0.25, 0, 1)
    def vibes(m, d, g=1.0): k = int((d + 2.2) * SR); t = np.arange(k) / SR; f = hz(m); return (np.sin(2 * np.pi * f * t) + 0.28 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t / 0.22)) * np.exp(-t / (0.9 * slow ** 0.5)) * (0.72 + 0.28 * np.sin(2 * np.pi * 5.2 / slow * t)) * np.clip(t / 0.004, 0, 1) * g
    for i, c in enumerate(form[:bars]):
        t = i * 4 * b
        for v in c[1:4]:
            for o in (0.0, 1.5, 2.5): put(x, pan(organ(k0 + v, (1.3 if o == 0.0 else 0.8) * b), -0.2), t + o * b, 0.050)
        put(x, pan(bass(k0 - 24 + (c[0] if c[0] > -8 else c[0] + 12), 1.8 * b), 0), t, 0.30); put(x, pan(bass(k0 - 17 + (c[0] if c[0] > -8 else c[0] + 12), 1.6 * b), 0), t + 2 * b, 0.24)
        for o in range(8): put(x, pan(lp(hp(rng.normal(size=int(0.10 * slow * SR)), 2400, 1), 6000, 1) * np.exp(-np.arange(int(0.10 * slow * SR)) / SR / (0.03 * slow)), 0.3), t + (o * 0.5 + (0.09 if o % 2 else 0)) * b, 0.030 if o % 4 != 2 else 0.055)
    for q, (at, notes) in enumerate(((2, TUNE), (4, [4, 6, 5, 4, 3, 4, 3, 1]), (6, TUNE), (8, [6, 7, 6, 4, 3, 4, 3, 0]), (10, TUNE[:4] + [4, 3, 1, 0]))):
        t = at * 4 * b
        for i, (m, l) in enumerate(zip(notes, (1, 1, 1.5, 0.5, 1, 1, 1, 1))): put(lead, pan(vibes(k0 + 12 + PENTA[m % 5] + 12 * (m // 5), l * b), 0.25), t, 0.20); t += l * b
    return x + lead, b


def turns(x, wow, every):
    """A machine that's running down and catching itself: `every` times round, it sags and comes back."""
    n = len(x); u = np.arange(n) / n; sag = -wow * np.clip(np.sin(2 * np.pi * every * u), 0, 1) ** 3 + wow * 0.10 * np.sin(2 * np.pi * round(n / SR * 0.8) * u); d = np.cumsum(sag - sag.mean()); i = np.arange(n) + d; a = np.floor(i).astype(int); f = (i - a).reshape((-1,) + (1,) * (x.ndim - 1)); return x[a % n] * (1 - f) + x[(a + 1) % n] * f


def closing():
    """What's left when you take the tune away: the held chord of it, from inside the walls, a very long way below, and one bell of the shop's own (bing, bong) that's forgotten the second note."""
    s = 90.0; n = int(s * SR); x = np.zeros((n, 2)); far = np.zeros((n, 2)); q = np.arange(n) / SR; k0 = ROOT - 5
    for i, c in enumerate(([0, 7, 11, 16], [-3, 4, 7, 13], [-7, 0, 6, 9], [-6, 1, 7, 12], [-5, 2, 8, 13])): put(x, pad([k0 - 24 + v for v in c], 16.0, 300, 6.0, 7.0), i * 18.0, 0.80)
    def tone(m, d, g): k = int(d * SR); t = np.arange(k) / SR; p = 2 * np.pi * np.cumsum(hz(m) * (1 - 0.05 * np.clip((t - 1.2) / d, 0, 1) ** 1.5)) / SR; return (np.sin(p) + 0.35 * np.sin(2 * p) * np.exp(-t / 0.6) + 0.14 * np.sin(3 * p)) * np.clip(t / 0.02, 0, 1) * np.exp(-t / 1.5) * g
    for k, at in enumerate((8.0, 31.0, 52.5, 73.0)): put(far, pan(tone(k0 + 19 - (0, 0, 1, 0)[k], 6.0, 1.0), 0.6 * np.sin(k * 2.2)), at, 0.075); put(far, pan(tone(k0 + (15, 13, 15, 14.5)[k], 6.0, 1.0), 0.6 * np.sin(k * 2.2)), at + 1.05, 0.06) if k != 2 else None
    for k in range(6): f = round(hz(k0 + (0, 7, 1, 6, 0, 11)[k]) * s) / s; e = np.exp(-(((q - 6 - k * 14.0) / 4.5) ** 2)); far += pan(np.sin(2 * np.pi * f * q + 0.9 * np.sin(2 * np.pi * round(5.3 * s) / s * q)) * e, (-1) ** k * 0.8) * 0.011
    y = x + far * 0.4 + echo(far, 1.4, 0.5, 4, 1200) * 0.5 + reverb(x * 0.3 + far, 9.0, 1500, 19) * 1.5; return master(tape(y, 0.0075, 0.0011), -21.5, 3400)


def late():
    """The theme, on the horns of trains that are a very long way off and going the other way: each note sinks as it leaves. Under it the hall, and one chord that's always about to come home."""
    s = 96.0; n = int(s * SR); x = np.zeros((n, 2)); far = np.zeros((n, 2)); q = np.arange(n) / SR
    for i, c in enumerate(([0, 7, 14, 16], [-5, 2, 11, 14], [-3, 4, 7, 12], [-7, 0, 9, 11], [-5, 2, 7, 13], [0, 7, 11, 13])): put(x, pad([ROOT - 24 + v for v in c], 14.0, 340, 6.0, 7.0), i * 16.0, 0.76); put(x, pan(bass(ROOT - 36 + max(c[0], -8) + (12 if c[0] < -4 else 0), 12.0), 0), i * 16.0, 0.16)
    def horn_(m, d, g):                      # three reeds and a lot of air, passing
        k = int((d + 3.0) * SR); t = np.arange(k) / SR; bend = 1 + 0.018 - 0.036 / (1 + np.exp(-(t - d * 0.62) / 0.5)); y = np.zeros(k)
        for v, a in ((0, 1.0), (4, 0.6), (7, 0.7)): p_ = 2 * np.pi * np.cumsum(hz(m + v) * bend * (1 + 0.0012 * np.sin(2 * np.pi * 5.1 * t + v))) / SR; y += sum(np.sin(h * p_ + h * v) / h ** 1.15 for h in range(1, 8)) * a * 0.30
        return lp(y, 1150, 1) * np.clip(t / 0.35, 0, 1) ** 1.5 * np.clip((d + 3.0 - t) / 3.0, 0, 1) ** 2 * g
    at = 6.0
    for k, (i, d) in enumerate(zip(TUNE + [4, 3, 1, 0], (3.6, 3.6, 5.2, 2.2, 3.8, 3.8, 4.4, 9.0, 4.0, 4.4, 5.2, 9.0))): m = ROOT - 12 + PENTA[i]; put(far, pan(horn_(m, d, 1.0), 0.75 * np.sin(k * 1.9)), at, 0.052); at += d * 1.26
    for k in range(7): f = round(hz(ROOT + (12, 19, 11, 14, 7, 16, 12)[k]) * s) / s; e = np.exp(-(((q - 8 - k * 13.0) / 4.4) ** 2)); far += pan(np.sin(2 * np.pi * f * q + 0.8 * np.sin(2 * np.pi * round(4.9 * s) / s * q)) * e, (-1) ** k * 0.8) * 0.010
    y = x + far * 0.4 + echo(far, 1.8, 0.55, 4, 1200) * 0.6 + reverb(x * 0.3 + far, 13.0, 1500, 23) * 1.7; return master(tape(y, 0.0055, 0.0011), -21.0, 3600)


SONGS = {"music_late": late, "music_closing": closing, "music_lines": lines, "music_nobody": nobody, "music_drowned": drowned, "music_baths": baths, "music_arches": arches, "music_theme": theme, "music_hill": hill, "music_verge": verge, "music_pool": pool, "music_terrace": terrace, "music_cloud": cloud}


# ---------------------------------------------------------------- air: ten or so seconds of each place, that join up
def loopnoise(secs, lo, hi, tilt=0.5, seed=0):
    r = np.random.default_rng(seed); n = int(secs * SR); f = np.fft.rfftfreq(n, 1 / SR); out = []
    for c in range(2): a = np.where((f > lo * 0.5) & (f < hi * 2), 1 / np.maximum(f, 20) ** tilt, 0) / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4); x = np.fft.irfft(a * np.exp(2j * np.pi * r.random(len(f))), n); out.append(x / x.std())
    return np.stack(out, 1)


def swell(secs, turns, lo, seed=0):
    r = np.random.default_rng(seed); t = np.arange(int(secs * SR)) / SR / secs; s = sum(np.sin(2 * np.pi * k * t + r.random() * 6) / (1 + 0.3 * i) for i, k in enumerate(turns)); s = (s - s.min()) / (s.max() - s.min()); return (lo + (1 - lo) * s)[:, None]


def air(name):
    if name == "wind": s = 24; return loopnoise(s, 120, 700, 0.6, 1) * swell(s, (2, 3, 5), 0.25, 1) * 0.10 + loopnoise(s, 1800, 5200, 0.4, 2) * swell(s, (3, 5, 7), 0.0, 2) ** 2 * 0.018
    if name == "summer":
        s = 26; x = loopnoise(s, 150, 900, 0.7, 3) * swell(s, (2, 3), 0.4, 3) * 0.045 + loopnoise(s, 2500, 6000, 0.3, 4) * swell(s, (3, 5), 0.2, 4) * 0.007; r = np.random.default_rng(9); t = np.arange(int(0.05 * SR)) / SR
        for i in range(9):                    # a cicada or two, a long way off
            at = r.uniform(0, s); g = r.uniform(0.004, 0.010); p = r.uniform(-0.8, 0.8)
            for k in range(int(r.integers(14, 40))): put(x, pan(np.sin(2 * np.pi * 4300 * t) * np.sin(np.pi * t / t[-1]) ** 2, p), at + k * 0.062, g)
        return x
    if name in ("sea", "shore"):
        s = 28; f = (300, 1600) if name == "sea" else (400, 3600); x = loopnoise(s, 90, 420, 0.8, 5) * swell(s, (3, 4), 0.35, 5) * 0.07
        for k, sd in ((3, 6), (4, 7)): x += loopnoise(s, *f, 0.5, sd) * swell(s, (k,), 0.0, sd) ** 2.6 * (0.050 if name == "sea" else 0.065)
        return lp(np.concatenate([x[-SR:], x]), 1500, 1)[SR:] if name == "sea" else x
    if name == "baths":                       # water against tiles, in a room that answers; a drop now and then
        s = 24; x = loopnoise(s, 160, 620, 0.7, 21) * swell(s, (5, 7, 11), 0.2, 21) * 0.030 + loopnoise(s, 60, 180, 0.6, 22) * 0.014; r = np.random.default_rng(23); w = np.zeros_like(x)
        for i in range(11): q = np.arange(int(0.2 * SR)) / SR; f = r.uniform(520, 1050) * (1 + 0.9 * np.clip(q / 0.09, 0, 1)); put(w, pan(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-q / 0.03) * np.clip(q / 0.003, 0, 1), r.uniform(-0.8, 0.8)), (i + r.uniform(0.1, 0.8)) * s / 11, r.uniform(0.03, 0.09))
        return x + w * 0.35 + reverb(w + x * 0.4, 4.0, 2400) * 0.8
    if name == "lines":                       # rain on grass and on iron, wind in a lot of wires
        s = 32; r = np.random.default_rng(61); x = loopnoise(s, 900, 7000, 0.25, 61) * swell(s, (3, 5, 8), 0.55, 61) * 0.030 + loopnoise(s, 90, 420, 0.8, 62) * swell(s, (2, 3, 5), 0.25, 62) * 0.075; t = np.arange(int(s * SR)) / SR
        for k, f in enumerate((233, 311, 415, 522)): f = round(f * s) / s; x += pan(np.sin(2 * np.pi * f * t + 1.6 * np.sin(2 * np.pi * round(0.2 * s + k) / s * t)), (-1) ** k * 0.7) * swell(s, (2 + k, 5 + k), 0.0, 63 + k) ** 3 * 0.010
        w = np.zeros_like(x)
        for i in range(900): a = r.uniform(0, s - 0.06); q = np.arange(int(0.03 * SR)) / SR; put(w, pan(np.sin(2 * np.pi * r.uniform(1200, 4200) * q) * np.exp(-q / 0.004) + r.normal(size=len(q)) * np.exp(-q / 0.0015) * 0.5, r.uniform(-0.9, 0.9)), a, r.uniform(0.004, 0.020))
        return x + w
    if name == "eve":                         # a warm evening: hardly any wind, crickets a long way down
        s = 24; x = loopnoise(s, 120, 620, 0.7, 31) * swell(s, (2, 3), 0.35, 31) * 0.045; r = np.random.default_rng(32); q = np.arange(int(0.030 * SR)) / SR; chirp = np.sin(np.pi * q / q[-1]) ** 2
        for v, (f, every, p, g) in enumerate(((3150, 0.80, -0.6, 0.010), (3480, 1.0, 0.5, 0.008), (2890, 1.2, 0.1, 0.006))):
            for i in range(int(round(s / every))):
                if r.random() < 0.22: continue
                for k in range(3): put(x, pan(np.sin(2 * np.pi * f * q) * chirp, p), i * every + k * 0.046, g * r.uniform(0.7, 1.0))
        return x
    if name == "station":                     # lamps that hum, a fan somewhere, a drip in the tunnel, and once a minute the rails
        s = 26; q = np.arange(int(s * SR)) / SR; f0 = round(100 * s) / s; hum_ = sum(np.sin(2 * np.pi * f0 * k * q + k) * g for k, g in ((1, 0.5), (2, 0.30), (3, 0.14), (5, 0.06))); x = np.stack([hum_, np.roll(hum_, 37)], 1) * 0.006 + loopnoise(s, 60, 260, 0.6, 41) * 0.030 + loopnoise(s, 500, 1600, 0.4, 42) * swell(s, (2, 3), 0.4, 42) * 0.007; r = np.random.default_rng(43); w = np.zeros_like(x)
        for i in range(5): d = np.arange(int(0.2 * SR)) / SR; f = r.uniform(520, 900) * (1 + 0.9 * np.clip(d / 0.09, 0, 1)); put(w, pan(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-d / 0.03) * np.clip(d / 0.003, 0, 1), r.uniform(-0.9, 0.9)), (i + r.uniform(0.1, 0.8)) * s / 5, r.uniform(0.02, 0.05))
        return x + w * 0.3 + reverb(w + x * 0.25, 3.6, 2200) * 0.7
    if name == "crowd":                       # a hundred people, none of them saying anything you can make out
        s = 26; n = int(s * SR); x = loopnoise(s, 60, 260, 0.6, 51) * 0.022; r = np.random.default_rng(52); w = np.zeros((n, 2))
        for v in range(46):
            f0 = r.uniform(95, 135) if v % 2 else r.uniform(165, 235); p = r.uniform(-0.9, 0.9); far = r.uniform(0.25, 1.0); at = r.uniform(0, s)
            for w_ in range(int(r.integers(3, 8))):          # a few words
                for k in range(int(r.integers(1, 5))):
                    d = r.uniform(0.09, 0.22); q = np.arange(int(d * SR)) / SR; f = f0 * (1 + 0.10 * np.sin(np.pi * q / d + r.uniform(0, 3)) + r.uniform(-0.08, 0.10)); ph = 2 * np.pi * np.cumsum(f) / SR; a, b_ = r.uniform(330, 760), r.uniform(900, 1900); y = np.zeros(len(q))
                    for h in range(1, 13): fr = f0 * h; y += np.sin(ph * h) * (np.exp(-((fr - a) / 160) ** 2) + 0.45 * np.exp(-((fr - b_) / 260) ** 2) + 0.03) / h ** 0.3
                    put(w, pan(y * np.sin(np.pi * q / d) ** 0.7, p), at % (s - 0.5), 0.05 * far); at += d + r.uniform(0.0, 0.05)
                at += r.uniform(0.12, 0.5)
        for i in range(34): q = np.arange(int(0.09 * SR)) / SR; put(w, pan(lp(r.normal(size=len(q)), 1700, 1) * np.exp(-q / 0.014), r.uniform(-0.9, 0.9)), r.uniform(0, s - 0.2), r.uniform(0.02, 0.07))
        w = lp(w, 2400, 1); return x + w * 0.42 + reverb(w, 3.2, 2000) * 0.95
    if name == "fog":                         # wind you can't feel, and wires that can
        s = 28; q = np.arange(int(s * SR)) / SR; x = loopnoise(s, 90, 420, 0.7, 61) * swell(s, (2, 3), 0.35, 61) * 0.045; y = np.zeros_like(x)
        for k, (f, g) in enumerate(((146.83, 1.0), (220.0, 0.7), (293.66, 0.5), (440.0, 0.22))): f = round(f * s) / s; y += pan(np.sin(2 * np.pi * f * q + 0.6 * np.sin(2 * np.pi * (k + 2) / s * q)), (-0.5, 0.4, -0.1, 0.6)[k]) * g * (0.35 + 0.65 * (0.5 + 0.5 * np.sin(2 * np.pi * (k + 1) / s * q + k * 1.7)) ** 2)[:, None]
        return x + y * 0.007
    if name == "mall":                        # the building's own breath: air, a fountain that isn't there, a lamp
        s = 24; q = np.arange(int(s * SR)) / SR; f0 = round(120 * s) / s; h = np.sin(2 * np.pi * f0 * q) * 0.5 + np.sin(4 * np.pi * f0 * q) * 0.2; x = loopnoise(s, 80, 420, 0.6, 71) * 0.040 + np.stack([h, np.roll(h, 91)], 1) * 0.004 + loopnoise(s, 1200, 4200, 0.4, 72) * swell(s, (2, 5), 0.5, 72) * 0.005; return x + reverb(x * 0.4, 3.4, 2000) * 0.6
    if name == "late":                        # a hall you could lose a street in: air going through it from one tunnel to the other, grit coming down, and trains on lines that aren't on the map
        s = 28; q = np.arange(int(s * SR)) / SR; x = loopnoise(s, 45, 210, 0.9, 71) * swell(s, (1, 2, 3), 0.35, 71) * 0.075 + loopnoise(s, 300, 1100, 0.6, 72) * swell(s, (2, 3, 5), 0.1, 72) ** 2 * 0.020; r = np.random.default_rng(38)
        far = loopnoise(s, 60, 420, 0.7, 73) * (np.exp(-(((q - 9.5) / 2.6) ** 2)) * (0.7 + 0.3 * np.sin(2 * np.pi * 3.0 * q)))[:, None] * 0.10; g = np.zeros((len(q), 2))
        for k in range(26): i = int(r.uniform(0.5, s - 2.5) * SR); t = np.arange(int(0.05 * SR)) / SR; d = np.sin(2 * np.pi * r.uniform(1500, 4200) * t) * np.exp(-t / r.uniform(0.003, 0.010)) * r.uniform(0.2, 1.0); g[i:i + len(d)] += pan(d, r.uniform(-0.9, 0.9)) * 0.05
        w = reverb(far + g, 7.0, 1500, 5); w[: len(w) // 40] *= np.linspace(0, 1, len(w) // 40)[:, None]; return x + far * 0.4 + g * 0.5 + w[: len(q)] * 0.9
    if name == "closing":                     # the same building, with nobody paying for it: one fan still going round, badly; water in the ceiling; something settling on another floor
        s = 34; q = np.arange(int(s * SR)) / SR; r = np.random.default_rng(101); w = np.zeros((len(q), 2)); f0 = round(100 * s) / s; h = sum(np.sin(2 * np.pi * f0 * k * q + k) / k ** 1.3 for k in (1, 2, 3, 5)); x = loopnoise(s, 34, 150, 0.7, 101) * swell(s, (2, 3, 5), 0.35, 101) * 0.075 + loopnoise(s, 240, 900, 0.6, 102) * swell(s, (3, 7), 0.2, 102) * 0.012 + np.stack([lp(h, 900, 1), np.roll(lp(h, 700, 1), 83)], 1) * 0.0024 * swell(s, (5, 11), 0.5, 103)
        for i in range(22): d = np.arange(int(0.5 * SR)) / SR; put(w, pan(lp(r.normal(size=len(d)), 420, 1) * np.sin(np.pi * d / 0.5) ** 2 + 0.5 * np.sin(2 * np.pi * 310 * d) * np.exp(-np.abs(d - 0.21) / 0.012), -0.7), i * s / 22, 0.012)          # the fan
        for i in range(7): d = np.arange(int(0.24 * SR)) / SR; f = r.uniform(420, 760) * (1 + 0.8 * np.clip(d / 0.10, 0, 1)); put(w, pan(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-d / 0.035) * np.clip(d / 0.003, 0, 1), r.uniform(-0.9, 0.9)), (i + r.uniform(0.0, 0.8)) * s / 7, r.uniform(0.02, 0.05))
        for a, f, g in ((9.0, 58, 0.05), (26.0, 44, 0.06)): d = np.arange(int(4.2 * SR)) / SR; h = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.09 * np.sin(d * 1.5) + 0.02 * np.sin(d * 19))) / SR); put(w, pan(np.tanh(h * 2.6) * np.sin(np.pi * d / 4.2) ** 2, 0.6 if a < 10 else -0.4), a, g)
        for a in (18.0, 18.42, 18.95): d = np.arange(int(0.35 * SR)) / SR; put(w, pan(np.sin(2 * np.pi * 66 * d) * np.exp(-d / 0.07) + lp(r.normal(size=len(d)), 700) * np.exp(-d / 0.02), 0.3), a, 0.05)          # three steps, upstairs
        return x + lp(w, 1900, 1) * 0.35 + reverb(w + x * 0.2, 6.5, 1500, 21) * 1.0
    if name == "drowned":                     # a very big room, mostly full of water: it breathes; drops, a long way off; lamps that aren't well
        s = 32; q = np.arange(int(s * SR)) / SR; x = loopnoise(s, 28, 95, 0.7, 81) * swell(s, (2, 3), 0.4, 81) * 0.075 + loopnoise(s, 170, 640, 0.7, 82) * swell(s, (5, 7, 9), 0.1, 82) * 0.020; r = np.random.default_rng(83); w = np.zeros_like(x)
        buzz = sum(np.sin(2 * np.pi * 100 * k * q + k * k) / k for k in (1, 2, 3, 5, 7, 9)) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 3 / s * q + 5 * np.sin(2 * np.pi * 2 / s * q)))); x += np.stack([lp(buzz, 1500, 1), np.roll(lp(buzz, 900, 1), 60)], 1) * 0.0022
        for i in range(9): d = np.arange(int(0.24 * SR)) / SR; f = r.uniform(380, 820) * (1 + 0.8 * np.clip(d / 0.10, 0, 1)); put(w, pan(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-d / 0.035) * np.clip(d / 0.003, 0, 1), r.uniform(-0.95, 0.95)), (i + r.uniform(0.0, 0.8)) * s / 9, r.uniform(0.02, 0.08))
        for a, f, g in ((6.5, 61, 0.05), (20.0, 47, 0.06)): d = np.arange(int(4.5 * SR)) / SR; h = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.10 * np.sin(d * 1.3) + 0.02 * np.sin(d * 21))) / SR); put(w, pan(np.tanh(h * 3) * np.sin(np.pi * d / 4.5) ** 2, 0.5 if a < 10 else -0.6), a, g)          # iron, somewhere under it
        return x + lp(w, 1900, 1) * 0.35 + reverb(w + x * 0.25, 9.0, 1500, 11) * 1.1
    if name == "nobody":                      # a street with nobody in it: a low wind round corners, the lamps, a dog that stops, crickets that stop as well
        s = 34; q = np.arange(int(s * SR)) / SR; x = loopnoise(s, 60, 230, 0.7, 91) * swell(s, (2, 3, 5), 0.25, 91) * 0.070 + loopnoise(s, 420, 1300, 0.6, 92) * swell(s, (3, 4, 7), 0.0, 92) ** 2 * 0.016; r = np.random.default_rng(93); w = np.zeros_like(x)
        buzz = sum(np.sin(2 * np.pi * 120 * k * q + k * k) / k for k in (1, 2, 4, 6, 8)); x += np.stack([lp(buzz, 1300, 1), np.roll(lp(buzz, 1000, 1), 75)], 1) * 0.0020 * swell(s, (4, 9), 0.35, 94)
        for k, f, a, z in ((0, 4180, 2.0, 11.0), (1, 4390, 9.0, 21.5)): e = np.clip((q - a) / 1.5, 0, 1) * np.clip((z - q) / 0.12, 0, 1); f = round(f * s) / s; chirr = np.sin(2 * np.pi * f * q) * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * q)) ** 2 * (np.sin(2 * np.pi * (1.7 + 0.3 * k) * q) > 0.1); x += pan(lp(chirr, 6000, 1) * e, -0.8 + 1.5 * k) * 0.0040
        for a, g in ((15.2, 1.0), (15.62, 0.9), (16.5, 0.6)): d = np.arange(int(0.2 * SR)) / SR; f = 420 * (1 + 0.5 * np.sin(np.pi * d / 0.2)); b_ = np.tanh((np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * lp(r.normal(size=len(d)), 1800)) * 1.6) * np.sin(np.pi * d / 0.2) ** 0.8; put(w, pan(lp(b_, 1500, 1), 0.7), a, 0.030 * g)
        for a, f, g in ((25.0, 53, 0.045), (5.5, 74, 0.03)): d = np.arange(int(3.8 * SR)) / SR; h = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.08 * np.sin(d * 1.7) + 0.02 * np.sin(d * 23))) / SR); put(w, pan(np.tanh(h * 2.5) * np.sin(np.pi * d / 3.8) ** 2, -0.6 if a > 10 else 0.5), a, g)          # a house, shifting
        return x + w * 0.25 + reverb(w + x * 0.12, 5.0, 1500, 15) * 0.9
    if name == "high": s = 24; return loopnoise(s, 180, 520, 0.5, 8) * swell(s, (1, 2, 3), 0.35, 8) * 0.055
    if name == "train":
        s = 22.4; x = loopnoise(s, 45, 260, 0.9, 10) * swell(s, (3, 5), 0.7, 10) * 0.095 + loopnoise(s, 400, 1500, 0.8, 11) * 0.012; r = np.random.default_rng(12); t = np.arange(int(0.22 * SR)) / SR
        for k in range(16):                   # over the joins in the rails, two by two
            for d, g in ((0, 1.0), (0.17, 0.75)): h = lp(r.normal(size=len(t)), 420, 2) * np.exp(-t / 0.035) + np.sin(2 * np.pi * 62 * t) * np.exp(-t / 0.05) * 0.5; put(x, pan(h, r.uniform(-0.2, 0.2)), k * 1.4 + d, 0.15 * g)
        return x


# ---------------------------------------------------------------- footsteps: somebody in no hurry, in soft shoes or none. The heel, then the rest of the foot
def footstep(under, which):
    r = np.random.default_rng(700 + which * 31 + len(under)); s = 0.55; x = np.arange(int(s * SR)) / SR; nz = lambda: r.normal(size=len(x)); roll = r.uniform(0.12, 0.16)
    bump = lambda at, up, down: np.where(x < at, 0, (1 - np.exp(-np.clip(x - at, 0, None) / up)) * np.exp(-np.clip(x - at, 0, None) / down))
    if under == "grass":                      # the ground gives; then a lot of small blades, each on its own
        y = np.sin(2 * np.pi * 58 * x) * bump(0.01, 0.010, 0.045) * 0.55 + lp(nz(), 420) * bump(0.01, 0.012, 0.06) * 1.1
        for k in range(70):
            at = 0.02 + abs(r.normal()) * 0.10 + (roll if k % 2 else 0); q = np.arange(int(0.022 * SR)) / SR; i = int(at * SR); g = r.normal(size=len(q)) * np.exp(-q / r.uniform(0.002, 0.006)) * np.clip(q / 0.0015, 0, 1); n = min(len(q), len(y) - i)
            if n > 0: y[i:i + n] += g[:n] * r.uniform(0.02, 0.13)
        y = y + hp(lp(nz(), 2600, 1), 700, 1) * (bump(0.02, 0.03, 0.07) + 0.7 * bump(roll, 0.04, 0.08)) * 0.16; return lp(y, 4200, 1) * 0.62
    if under == "water":                      # wading: pushed aside, then it falls back in behind
        y = lp(hp(nz(), 200, 1), 950, 1) * bump(0.01, 0.045, 0.09) * 1.0 + lp(hp(nz(), 700, 1), 2600, 1) * bump(roll, 0.03, 0.07) * 0.30
        for k in range(9): a = roll + r.uniform(0.0, 0.26); d = np.arange(int(0.05 * SR)) / SR; i = int(a * SR); g = np.sin(2 * np.pi * np.cumsum(r.uniform(420, 980) * (1 + 3 * d)) / SR) * np.exp(-d / 0.012) * r.uniform(0.05, 0.20); m = min(len(g), len(y) - i); y[i:i + m] += g[:m]
        z = np.concatenate([y, np.zeros(int(1.2 * SR))]); st = np.stack([z, z], 1); st = st + reverb(st, 1.8, 1500) * 0.40; n = len(st); return (st * np.clip((n - np.arange(n)) / (0.5 * SR), 0, 1)[:, None]).mean(1) * 0.60
    if under == "tile":                       # bare, and a little wet: a pat, a peel, the room answering
        y = lp(nz(), 900) * bump(0.01, 0.003, 0.022) * 1.2 + np.sin(2 * np.pi * r.uniform(88, 104) * x) * bump(0.01, 0.004, 0.035) * 0.42 + hp(lp(nz(), 2400, 1), 900, 1) * bump(roll, 0.010, 0.030) * 0.30
        z = np.concatenate([y, np.zeros(int(0.9 * SR))]); st = np.stack([z, z], 1); st = st + reverb(st, 1.1, 1500) * 0.34; n = len(st); return (st * np.clip((n - np.arange(n)) / (0.35 * SR), 0, 1)[:, None]).mean(1) * 0.62
    if under == "wood":                       # boards with nothing under them; some of them answer
        y = lp(nz(), 520) * bump(0.01, 0.004, 0.026) * 1.2 + np.sin(2 * np.pi * r.uniform(96, 128) * x) * bump(0.01, 0.004, 0.060) * 0.75 + np.sin(2 * np.pi * r.uniform(205, 260) * x) * bump(roll, 0.004, 0.030) * 0.25 + lp(hp(nz(), 300, 1), 1500, 1) * bump(roll, 0.018, 0.040) * 0.26
        if which % 2 == 0: f = r.uniform(310, 420) * (1 + 0.25 * x / s); c = np.sin(2 * np.pi * np.cumsum(f) / SR); y += np.sign(c) * np.abs(c) ** 0.4 * (np.sin(2 * np.pi * r.uniform(38, 52) * x) > 0.2) * bump(roll - 0.03, 0.05, 0.07) * 0.045
        return lp(y, 2900, 1) * 0.62
    y = lp(nz(), 620) * bump(0.01, 0.005, 0.030) * 1.5 + np.sin(2 * np.pi * r.uniform(74, 84) * x) * bump(0.01, 0.006, 0.040) * 0.45 + hp(lp(nz(), 1700, 1), 400, 1) * bump(roll, 0.022, 0.050) * 0.34      # stone, in socks
    return lp(y, 2600, 1) * 0.66


# ---------------------------------------------------------------- small sounds
def crawler(name):
    """What lives in the drowned baths: wet rope and cable pulled over tiles, bone and pipe put down one after another, and a chest with air going through it."""
    r = np.random.default_rng(sum(map(ord, name)) * 7); t = lambda s: np.arange(int(s * SR)) / SR; N = lambda n: r.normal(size=n)
    def tail(x, secs, wet, dark=2200): x = np.concatenate([x, np.zeros(int(secs * SR))]); y = np.stack([x, x], 1); y = y + reverb(y, secs, dark) * wet; n = len(y); return y * np.clip((n - np.arange(n)) / (0.4 * SR), 0, 1)[:, None]
    def band(x, f, q): return signal.sosfilt(signal.butter(2, [f / q / (SR / 2), min(f * q, SR * 0.45) / (SR / 2)], "band", output="sos"), x)
    def slow(n, f): k = max(2, int(n / SR * f)); a = r.random(k + 1); a[-1] = a[0]; return np.interp(np.arange(n) / n * k, np.arange(k + 1), a)          # (wanders, and ends where it began)
    def throat(x, open_): return sum(band(x, v * open_, 1.16) * g for v, g in zip((420, 980, 2350, 3300), (1.0, 0.75, 0.32, 0.16)))          # (something like a mouth)
    if name.startswith("crawler_drag"):       # it goes round
        L = int(6.4 * SR); n = np.concatenate([N(L)] * 2); body = band(n, 420, 2.4)[L:] * (0.25 + 0.75 * slow(L, 5) ** 1.6); grit = hp(n, 2200, 1)[L:] * np.clip(slow(L, 38) - 0.52, 0, 1) * 0.55; low = lp(n, 120, 2)[L:] * (0.5 + 0.5 * slow(L, 3)) * 2.2; y = body * 0.9 + grit + low
        for k in range(26):                   # over the gaps between the tiles; now and then an iron end
            q = t(0.5); iron = k % 6 == 1; f = r.uniform(1500, 2600) if iron else r.uniform(260, 420)
            g = (np.sin(2 * np.pi * f * q) * np.exp(-q / 0.07) + 0.5 * np.sin(2 * np.pi * f * 1.51 * q) * np.exp(-q / 0.04)) * (0.10 if iron else 0.22) * np.clip(q / 0.001, 0, 1) + lp(N(len(q)), 1800, 1) * np.exp(-q / 0.010) * 0.5; put(y, g * r.uniform(0.3, 1.0), r.random() * 6.4)
        y = np.stack([y, y], 1); y = (y + reverb(y, 1.6, 1800, 5) * 0.35) * np.array([1.0, 0.45] if name.endswith("l") else [0.45, 1.0]); return np.tanh(y * 0.95) * 0.8
    if name.startswith("crawler_step"):       # a hand, or a foot, or the end of a pipe
        k = int(name[-1]); x = t(0.6); f = (172, 228, 143, 310)[k - 1]; y = np.sin(2 * np.pi * (f * x + 1.4 * (1 - np.exp(-x / 0.008)))) * np.exp(-x / 0.045) * 0.9 + np.sin(2 * np.pi * f * 2.74 * x) * np.exp(-x / 0.022) * 0.45 + np.sin(2 * np.pi * 62 * x) * np.exp(-x / 0.07) * 0.9 + hp(N(len(x)), 1500, 1) * np.exp(-x / 0.0035) * 0.7
        if k == 4: y += (np.sin(2 * np.pi * 1180 * x) + 0.6 * np.sin(2 * np.pi * 1813 * x)) * np.exp(-x / 0.10) * 0.13
        for j in range(3): i = int((0.035 + 0.028 * j + 0.02 * r.random()) * SR); q = x[: len(x) - i]; y[i:] += (np.sin(2 * np.pi * r.uniform(700, 1150) * q) * np.exp(-q / 0.006) * 0.34 + hp(N(len(q)), 2500, 1) * np.exp(-q / 0.0015) * 0.3) * (0.9 - 0.2 * j)          # (its nails, after)
        y += band(N(len(x)), 900, 2.2) * np.clip(x / 0.02, 0, 1) * np.exp(-x / 0.10) * 0.34; return tail(y * np.clip(x / 0.0008, 0, 1), 1.9, 0.55) * 0.52
    if name == "crawler_breath":              # in, through too many teeth; held; and out, and there's water in it
        x = t(3.9); in_ = np.sin(np.pi * np.clip(x / 1.35, 0, 1)) ** 1.5; out_ = np.where(x > 1.75, np.clip((x - 1.75) / 0.22, 0, 1) * np.exp(-np.clip(x - 2.0, 0, None) / 0.62), 0); n = N(len(x)); ph = np.cumsum((27 + 7 * np.sin(2 * np.pi * 0.8 * x) - 5 * np.clip(x - 1.8, 0, 2)) * (0.55 + 0.9 * slow(len(x), 14))) / SR; rattle = np.exp(-(ph % 1.0) * 5.5) * 2.2
        y = throat(n, 1.18) * in_ * 0.75 * (0.75 + 0.25 * rattle) + throat(n * (0.25 + rattle), 0.84) * out_ * 1.5 + hp(n, 3500, 1) * in_ * 0.07 + np.sin(2 * np.pi * np.cumsum(58 - 9 * np.clip(x - 1.8, 0, 2)) / SR) * out_ * rattle * 0.28
        return tail(np.tanh(y * 1.5) * np.clip((3.9 - x) / 0.3, 0, 1), 2.2, 0.55, 1900) * 0.62
    if name == "crawler_saw":                 # it stops. The air goes in, and something in its neck winds up
        x = t(2.3); u = x / 2.3; gasp = np.clip(x / 0.03, 0, 1) * np.exp(-((x - 0.20) / 0.17) ** 2); ph = np.cumsum((31 + 78 * np.clip((x - 0.25) / 1.1, 0, 1) ** 1.6) * (1 + 0.05 * np.sin(2 * np.pi * 9 * x))) / SR; croak = np.exp(-(ph % 1.0) * 8.0); e = np.clip((x - 0.22) / 0.12, 0, 1) * np.clip((2.3 - x) / 0.7, 0, 1)
        y = throat(N(len(x)), 1.35) * gasp * 2.2 + throat(croak * (1.0 + 0.5 * N(len(x))), 1.15) * e * 2.6; g = 196 * (1 + 0.22 * u + 0.012 * np.sin(2 * np.pi * 6.3 * x)); y += sum(np.sin(2 * np.pi * np.cumsum(g * k) / SR + k) * a for k, a in ((1, 0.10), (1.414, 0.09), (2.07, 0.06), (3.33, 0.035))) * e * (0.6 + 0.4 * croak)
        for a in (0.31, 0.44, 0.52, 0.71, 0.78, 0.97, 1.10): i = int(a * SR); q = x[: len(x) - i]; y[i:] += (np.sin(2 * np.pi * r.uniform(520, 900) * q) * np.exp(-q / 0.006) * 0.8 + hp(N(len(q)), 1800, 1) * np.exp(-q / 0.002) * 0.7) * r.uniform(0.35, 0.8)          # (bones)
        return tail(np.tanh(y * 1.3), 3.0, 0.6, 2400) * 0.66
    if name == "crawler_bite":                # all of it at once, and then teeth
        x = t(1.7); rush = band(N(len(x)), 520, 2.6) * np.clip(x / 0.11, 0, 1) ** 2 * np.exp(-np.clip(x - 0.12, 0, None) / 0.07) * 1.9; ph = np.cumsum(88 + 120 * np.exp(-((x - 0.13) / 0.12) ** 2)) / SR; y = rush + throat(np.exp(-(ph % 1.0) * 6.0) * (1 + 0.8 * N(len(x))), 1.15) * np.clip(x / 0.05, 0, 1) * np.exp(-np.clip(x - 0.14, 0, None) / 0.13) * 5.0
        for a, g in ((0.155, 1.0), (0.172, 0.7), (0.24, 0.4)): i = int(a * SR); q = x[: len(x) - i]; y[i:] += (np.sin(2 * np.pi * 1420 * q) * np.exp(-q / 0.006) + 0.8 * np.sin(2 * np.pi * 2310 * q) * np.exp(-q / 0.004) + hp(N(len(q)), 2400, 1) * np.exp(-q / 0.003) + 2.4 * np.sin(2 * np.pi * (47 * q + 2.2 * (1 - np.exp(-q / 0.03)))) * np.exp(-q / 0.24)) * g
        return tail(np.tanh(y * 1.1), 2.6, 0.45, 1500) * 0.85
    raise SystemExit("no such sound: " + name)


def small(name):
    if name.startswith("crawler_"): return crawler(name)
    t = lambda s: np.arange(int(s * SR)) / SR; r = np.random.default_rng(abs(hash(name)) % 1000 if name == "" else sum(map(ord, name)))
    def tail(x, secs=1.6, wet=0.4, dark=3000): x = np.concatenate([x, np.zeros(int(secs * SR))]); y = np.stack([x, x], 1); y = y + reverb(y, secs, dark) * wet; n = len(y); return y * np.clip((n - np.arange(n)) / (0.4 * SR), 0, 1)[:, None]
    if name == "bell": return tail(bell(ROOT + 12, 2.6), 2.0, 0.5) * 0.55
    if name == "whistle": x = t(0.62); f = hz(ROOT + 12) * (1 + 0.010 * np.sin(2 * np.pi * 5.5 * x) * np.clip(x / 0.3, 0, 1) - 0.06 * np.exp(-x / 0.03)); return tail((np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.04 * lp(r.normal(size=len(x)), 3000)) * np.clip(x / 0.04, 0, 1) * np.clip((0.62 - x) / 0.14, 0, 1), 1.6, 0.35) * 0.30
    if name == "hum": return tail(glass(ROOT + 12, 1.1), 2.8, 0.7, 2600) * 0.42
    if name == "chirp":
        x = t(0.30); f = hz(ROOT + 24) * (1 + 0.16 * np.exp(-x / 0.02) + 0.028 * np.sin(2 * np.pi * 24 * x) * np.clip(x / 0.1, 0, 1)); y = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.18 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.clip(x / 0.012, 0, 1) * np.exp(-x / 0.12); return tail(y, 1.8, 0.45) * 0.42
    if name == "chime": y = np.zeros(int(3.6 * SR)); [y.__setitem__(slice(int(a * SR), int(a * SR) + int(2.4 * SR)), y[int(a * SR):int(a * SR) + int(2.4 * SR)] + bell(ROOT + 12 + n, 2.4) * g) for a, n, g in ((0, 7, 1.0), (0.34, 4, 0.9), (0.68, 0, 1.0))]; return tail(y, 2.0, 0.45) * 0.40
    if name == "open": y = np.zeros(int(4.2 * SR)); [y.__setitem__(slice(int(i * 0.17 * SR), int(i * 0.17 * SR) + int(2.6 * SR)), y[int(i * 0.17 * SR):int(i * 0.17 * SR) + int(2.6 * SR)] + bell(ROOT + 12 + n, 2.6) * (0.5 + 0.06 * i)) for i, n in enumerate((0, 4, 7, 9, 14, 16))]; return tail(y, 2.6, 0.6) * 0.42
    if name == "tap": x = t(0.12); return np.sin(2 * np.pi * 620 * x) * np.exp(-x / 0.022) * 0.35
    if name == "sit": x = t(0.7); return lp(r.normal(size=len(x)), 900) * np.sin(np.pi * np.clip(x / 0.7, 0, 1)) ** 2 * 0.45
    if name in ("in", "out"): s = 3.4 if name == "in" else 4.6; x = t(s); c = 900 if name == "in" else 620; n = hp(lp(r.normal(size=len(x)), c, 1), 260, 1); e = np.sin(np.pi * (x / s) ** (1.4 if name == "in" else 0.55)) ** 1.6; return n * e * 0.55
    if name.startswith("step_"): return footstep(name[5:-1], int(name[-1]))
    if name == "rope":                        # string pulled through itself: dry, in little catches, and a small slap as the end comes free
        x = t(0.62); n = hp(lp(r.normal(size=len(x)), 5200, 1), 900, 1); rate = 38 + 46 * x / 0.62 + 9 * np.sin(2 * np.pi * 3.1 * x); catch = np.clip(np.sin(2 * np.pi * np.cumsum(rate) / SR), 0, 1) ** 2; e = np.sin(np.pi * np.clip(x / 0.5, 0, 1)) ** 1.5
        y = n * (0.30 + 0.70 * catch) * e * 0.30; i = int(0.50 * SR); q = x[: len(x) - i]; y[i:] += (lp(r.normal(size=len(q)), 1500, 1) * np.exp(-q / 0.012) * 0.5 + np.sin(2 * np.pi * 190 * q) * np.exp(-q / 0.02) * 0.10); return y
    if name == "whoosh": x = t(1.5); f = np.sin(np.pi * x / 1.5) ** 2; return lp(hp(r.normal(size=len(x)), 300, 1), 1500, 1) * f * 0.5
    if name == "paper": x = t(0.4); e = sum(np.exp(-np.abs(x - a) / 0.018) * g for a, g in ((0.05, 0.6), (0.13, 1.0), (0.22, 0.5), (0.30, 0.3))); return hp(r.normal(size=len(x)), 2200) * e * 0.22
    if name in ("plip", "drip"): x = t(0.34); f = (420 if name == "plip" else 700) * (1 + 1.1 * np.clip(x / 0.12, 0, 1)); return tail(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / 0.05) * np.clip(x / 0.004, 0, 1), 1.8, 0.7, 2600) * 0.40
    if name == "splash": x = t(1.3); y = lp(r.normal(size=len(x)), 1400, 1) * np.clip(x / 0.05, 0, 1) * np.exp(-x / 0.35) * 0.6; return tail(y, 2.0, 0.6, 2200) * 0.55
    if name in ("chirp_l", "chirp_r"):        # the same bird, off to one side: nearer one ear, and later and duller in the other
        y = small("chirp")[:, 0]; d = int(0.00062 * SR); far = lp(np.concatenate([np.zeros(d), y])[: len(y)], 2600, 1) * 0.30; return np.stack([y, far] if name == "chirp_l" else [far, y], 1)
    if name == "click": x = t(0.16); return tail((r.normal(size=len(x)) * np.exp(-x / 0.0018) * 0.5 + np.sin(2 * np.pi * 1900 * x) * np.exp(-x / 0.006) * 0.4 + np.sin(2 * np.pi * 240 * x) * np.exp(-x / 0.028) * 0.7), 0.9, 0.30, 2600) * 0.45
    if name == "vane":                        # iron that hasn't turned for a while
        x = t(0.9); f = 430 + 160 * np.sin(np.pi * x / 0.9) + 26 * np.sin(2 * np.pi * 17 * x); y = sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * g for k, g in ((1, 0.5), (2.02, 0.35), (3.1, 0.2))) * (0.45 + 0.55 * np.sign(np.sin(2 * np.pi * 31 * x))) * np.sin(np.pi * x / 0.9) ** 1.4; return tail(lp(y, 3200) * 0.30 + lp(r.normal(size=len(x)), 700) * np.exp(-((x - 0.82) / 0.02) ** 2) * 0.8, 1.2, 0.35) * 0.95
    if name in ("crank", "valve"):            # a ratchet; a wheel that's stiff
        s = 1.45 if name == "crank" else 2.3; x = t(s); y = np.zeros(len(x)); n = 9 if name == "crank" else 5
        for k in range(n): q = t(0.10); g = r.normal(size=len(q)) * np.exp(-q / 0.003) * 0.6 + np.sin(2 * np.pi * r.uniform(900, 1200) * q) * np.exp(-q / 0.012) * 0.5 + np.sin(2 * np.pi * 170 * q) * np.exp(-q / 0.03) * 0.7; i = int((k + 0.15 * r.random()) * s / n * SR); y[i:i + len(g)] += g[: len(y) - i] * (0.55 if name == "crank" else 0.4)
        y += lp(hp(r.normal(size=len(x)), 260, 1), 1300 if name == "crank" else 800, 1) * (0.10 + 0.07 * np.sin(2 * np.pi * x * n / s)) * np.sin(np.pi * x / s) ** 0.5
        if name == "valve": f = 210 + 90 * np.sin(np.pi * x / s) + 9 * np.sin(2 * np.pi * 13 * x); y += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * x / s) ** 3 * 0.20
        return tail(y, 1.4, 0.40, 2200) * 0.40
    if name == "rush":                        # a lot of water going somewhere else
        x = t(8.5); e = np.clip(x / 1.2, 0, 1) * np.clip((8.5 - x) / 3.0, 0, 1) ** 1.4; y = lp(r.normal(size=len(x)), 900, 1) * 0.6 + hp(lp(r.normal(size=len(x)), 3200, 1), 700, 1) * 0.22 * (0.7 + 0.3 * np.sin(2 * np.pi * 0.9 * x + np.sin(2 * np.pi * 0.37 * x) * 2)); return tail(y * e, 2.4, 0.7, 1800) * 0.42
    if name == "shutter":                     # slats, one after another
        x = t(1.9); y = lp(hp(r.normal(size=len(x)), 200, 1), 1800, 1) * np.sin(np.pi * x / 1.9) ** 0.5 * 0.14
        for k in range(17): q = t(0.07); g = (r.normal(size=len(q)) * np.exp(-q / 0.006) + np.sin(2 * np.pi * r.uniform(280, 420) * q) * np.exp(-q / 0.018)) * r.uniform(0.25, 0.5); i = int((0.05 + k * 0.104) * SR); y[i:i + len(g)] += g[: len(y) - i]
        return tail(y, 1.6, 0.45, 2400) * 0.36
    if name == "tiles": x = t(2.0); y = lp(hp(r.normal(size=len(x)), 180, 1), 1100, 1) * np.sin(np.pi * np.clip(x / 2.0, 0, 1)) ** 0.7 * (0.5 + 0.3 * np.sin(2 * np.pi * 7 * x)) * 0.5 + np.sin(2 * np.pi * 95 * x) * np.exp(-((x - 0.06) / 0.03) ** 2) * 0.8; return tail(y, 1.6, 0.6, 2000) * 0.42
    if name == "doors":                       # air let go, then two soft leaves on a rail
        x = t(1.9); y = hp(lp(r.normal(size=len(x)), 5200, 1), 900, 1) * np.clip(x / 0.03, 0, 1) * np.exp(-x / 0.24) * 0.40 + lp(hp(r.normal(size=len(x)), 160, 1), 900, 1) * np.clip((x - 0.35) / 0.1, 0, 1) * np.clip((1.62 - x) / 0.1, 0, 1) * 0.20
        q = x - 1.62; y += np.where(q > 0, np.sin(2 * np.pi * 105 * q) * np.exp(-np.clip(q, 0, None) / 0.05), 0) * 0.7; return tail(y, 1.4, 0.4, 2600) * 0.46
    if name in ("train_in", "train_out", "wagon"):
        s = {"train_in": 9.6, "train_out": 10.5, "wagon": 9.5}[name]; x = t(s); u = x / s; v = (1 - u) if name == "train_in" else (u if name == "train_out" else np.full(len(x), 0.75))          # how fast
        near = {"train_in": np.clip(0.06 + u * 1.3, 0, 1) ** 1.6, "train_out": np.clip(1.15 - u, 0, 1) ** 1.3 * np.clip(x / 0.4, 0, 1), "wagon": np.exp(-((u - 0.45) / 0.22) ** 2)}[name]
        y = lp(r.normal(size=len(x)), 260, 2) * 0.9 + lp(hp(r.normal(size=len(x)), 260, 1), 1500, 1) * 0.30 * v
        if name != "wagon": f = 90 + 520 * v ** 0.8; y += (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.10 + np.sin(4.02 * np.pi * np.cumsum(f) / SR) * 0.05) * np.clip(v * 6, 0, 1)          # the motor, winding up or down
        gone = np.cumsum(v) / SR; every = 0.55; last = -1
        for i in range(0, len(x), 64):       # joints in the rails
            k = int(gone[i] / every)
            if k != last and v[i] > 0.05:
                last = k
                for d, g in ((0, 1.0), (0.14 / max(v[i], 0.25) * 0.4, 0.7)): q = t(0.13); h = (lp(r.normal(size=len(q)), 500, 2) * 1.4 + np.sin(2 * np.pi * 70 * q)) * np.exp(-q / 0.035) * g * 0.7; j = i + int(d * SR); m = min(len(h), len(y) - j); y[j:j + max(m, 0)] += h[:max(m, 0)]
        if name == "train_in": e = np.exp(-((u - 0.90) / 0.055) ** 2); y += lp(np.sin(2 * np.pi * np.cumsum(1450 - 260 * u + 12 * np.sin(2 * np.pi * 23 * x)) / SR), 2200) * e * 0.05 + hp(lp(r.normal(size=len(x)), 4200, 1), 900, 1) * np.where(u > 0.965, np.exp(-(u - 0.965) * s / 0.10), 0) * 0.30
        return tail(y * near, 2.4, 0.45, 1700) * 0.44
    if name == "express":                     # one that isn't stopping: here at four and a half seconds, by for two, gone
        s = 11.0; x = t(s); near = 1 / (1 + ((np.abs(x - 5.4) - 1.0).clip(0) * 1.15) ** 2); f = 1 + 0.10 * (1 - 2 / (1 + np.exp(-(x - 5.4) / 0.35))); y = lp(r.normal(size=len(x)), 190, 2) * 3.2 * near + hp(lp(r.normal(size=len(x)), 2600, 1), 380, 1) * near ** 1.6 * 0.85
        for h, a in ((112, 0.30), (225, 0.16), (612, 0.10), (1230, 0.045)): y += np.sin(2 * np.pi * np.cumsum(h * f) / SR + 0.6 * np.sin(2 * np.pi * 21 * x)) * near ** 1.2 * a
        for k in range(26):                  # its wheels, over the joints: two and two
            for o in (0.0, 0.085): a = 3.4 + k * 0.166 + o; i = int(a * SR); q = t(0.09); y[i:i + len(q)] += (np.sin(2 * np.pi * 88 * q) * np.exp(-q / 0.02) + hp(r.normal(size=len(q)), 900, 1) * np.exp(-q / 0.006) * 0.5) * near[i] * 0.9
        return tail(np.tanh(y * 0.9) * np.clip(x / 1.2, 0, 1) * np.clip((s - x) / 2.0, 0, 1), 4.0, 0.5, 1600) * 0.50
    if name == "rails":                       # you hear it in the rails first
        s = 3.4; x = t(s); u = x / s; y = sum(np.sin(2 * np.pi * np.cumsum(h * (1 + 0.012 * np.sin(2 * np.pi * (5 + k) * x) + 0.05 * u)) / SR + k) * a * (0.5 + 0.5 * np.sin(2 * np.pi * (1.3 + 0.7 * k) * x + k)) for k, (h, a) in enumerate(((640, 0.5), (1287, 0.35), (1933, 0.30), (2720, 0.18), (3611, 0.10)))) + hp(r.normal(size=len(x)), 2600, 1) * 0.10
        return tail(y * u ** 2.2 * np.clip((s - x) / 0.4, 0, 1), 2.6, 0.5, 3600) * 0.22
    if name in ("smash", "wreck"):            # a brick wall, all at once; twenty tons of carriage
        big = name == "wreck"; s = 5.5 if big else 3.6; x = t(s); y = lp(r.normal(size=len(x)), 160 if big else 260, 2) * np.exp(-x / (0.55 if big else 0.28)) * 4.0 + np.sin(2 * np.pi * (34 * x + 3.0 * (1 - np.exp(-x / 0.05)))) * np.exp(-x / 0.5) * 1.4 + hp(r.normal(size=len(x)), 500, 1) * np.exp(-x / 0.10) * 1.2
        for k in range(46 if big else 90):
            a = abs(r.normal(0, 0.75 if big else 0.55)) + 0.02; i = int(min(a, s - 0.6) * SR); q = t(0.5 if big else 0.09); g = r.uniform(0.15, 0.9) * np.exp(-a / 0.9)
            if big: m = r.uniform(150, 900); d = sum(np.sin(2 * np.pi * m * h * q + h) * np.exp(-q / (0.16 / h ** 0.5)) / h for h in (1, 1.47, 2.09, 2.76, 3.9)) * 0.55
            else: d = lp(r.normal(size=len(q)), r.uniform(900, 3200), 1) * np.exp(-q / r.uniform(0.006, 0.02)) * 1.8 + np.sin(2 * np.pi * r.uniform(300, 900) * q) * np.exp(-q / 0.012)
            y[i:i + len(q)] += (d * g)[: len(y) - i]
        if big: f = 210 * np.exp(-x / 2.4) + 9 * np.sin(2 * np.pi * 11 * x); y += np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * 2.0) * np.exp(-((x - 0.9) / 0.7) ** 2) * 0.28          # (metal, going on for a while)
        return tail(np.tanh(y * 0.8) * np.clip(x / 0.002, 0, 1), 6.0 if big else 3.5, 0.7, 1300 if big else 2000) * 0.60
    if name == "strike":                      # the big one, once, for the whole hall; and then all the little ones
        s = 7.0; x = t(s); f = hz(ROOT - 12); y = sum(np.sin(2 * np.pi * f * h * x + h) * np.exp(-x / d) * a for h, d, a in ((0.5, 3.6, 0.6), (1, 2.8, 1.0), (1.19, 2.0, 0.55), (1.5, 1.6, 0.4), (2.0, 1.4, 0.5), (2.74, 0.8, 0.3), (4.07, 0.4, 0.2))) + hp(r.normal(size=len(x)), 700, 1) * np.exp(-x / 0.006) * 0.8
        for k in range(14): i = int((1.4 + abs(r.normal(0, 0.9))) * SR); c = bell(ROOT + 12 + [0, 4, 7, 12, 16][k % 5], 1.8) * r.uniform(0.10, 0.30); y[i:i + len(c)] += c[: len(y) - i]
        return tail(y * np.clip(x / 0.003, 0, 1) * np.clip((s - x) / 2.0, 0, 1), 6.0, 0.6, 2600) * 0.34
    if name == "ajar":                        # a door that can't shut: its chime, the air, the leaves coming together on something, and again. It goes round
        s = 5.2; x = t(s); y = np.zeros(len(x))
        for a, m, g in ((0.10, 7, 1.0), (0.52, 3, 0.9), (0.94, 7, 0.55)): i = int(a * SR); q = t(0.9); f = hz(ROOT + 12 + m) * (1 - 0.018 * np.sin(2 * np.pi * 3.1 * q)); y[i:i + len(q)] += (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))) * np.exp(-q / 0.28) * np.clip(q / 0.004, 0, 1) * g * 0.26
        e = np.clip((x - 1.7) / 0.1, 0, 1) * np.exp(-np.clip(x - 1.7, 0, None) / 0.35); y += hp(r.normal(size=len(x)), 1800, 1) * e * 0.16 + lp(hp(r.normal(size=len(x)), 200, 1), 900, 1) * np.where((x > 1.9) & (x < 2.75), 1.0, 0) * 0.35
        for a, g in ((2.75, 1.0), (2.93, 0.4), (3.9, 0.55)): i = int(a * SR); q = t(0.3); y[i:i + len(q)] += (np.sin(2 * np.pi * 95 * q) * np.exp(-q / 0.05) * 1.0 + hp(r.normal(size=len(q)), 600, 1) * np.exp(-q / 0.012) * 0.6) * g
        w = reverb(np.stack([y, y], 1), 3.0, 1700, 3); k = len(y); w = np.concatenate([w, np.zeros((max(0, 2 * k - len(w)), 2))])[: 2 * k]; return (np.stack([y, y], 1) + (w[:k] + w[k:]) * 0.5) * 0.45
    if name == "bigtick":                     # a wheel as tall as a door, let go one tooth at a time. It goes round
        s = 4.0; x = t(s); y = np.zeros(len(x))
        for k in range(4): i = int((0.02 + k) * SR); q = t(0.7); hi = 1.0 if k % 2 == 0 else 0.84; y[i:i + len(q)] += (np.sin(2 * np.pi * 128 * hi * q) * np.exp(-q / 0.07) + 0.6 * np.sin(2 * np.pi * 407 * hi * q) * np.exp(-q / 0.03) + 0.25 * np.sin(2 * np.pi * 1630 * hi * q) * np.exp(-q / 0.012) + r.normal(size=len(q)) * np.exp(-q / 0.0025) * 0.7)[: len(y) - i]
        w = reverb(np.stack([y, y], 1), 4.5, 1500, 4); k = len(y); w = np.concatenate([w, np.zeros((max(0, 2 * k - len(w)), 2))])[: 2 * k]; return (np.stack([y, y], 1) + (w[:k] + w[k:]) * 0.6) * 0.40
    if name == "chain":                       # taken hold of, pulled, and something at the other end gives
        x = t(1.9); y = np.zeros(len(x))
        for k in range(26): a = 0.03 + 0.55 * (k / 26) ** 0.8 + r.random() * 0.03 + (0.35 if k > 17 else 0); q = t(0.16); g = sum(np.sin(2 * np.pi * f * q) * np.exp(-q / d) * h for f, d, h in ((r.uniform(1500, 2300), 0.016, 0.5), (r.uniform(2900, 4300), 0.010, 0.4), (r.uniform(500, 800), 0.022, 0.35))) + r.normal(size=len(q)) * np.exp(-q / 0.002) * 0.3; i = int(a * SR); y[i:i + len(g)] += g[: len(y) - i] * r.uniform(0.15, 0.5)
        q = x - 1.05; y += np.where(q > 0, (np.sin(2 * np.pi * 64 * q) * np.exp(-np.clip(q, 0, None) / 0.22) * 1.2 + lp(r.normal(size=len(x)), 420) * np.exp(-np.clip(q, 0, None) / 0.10)), 0); return tail(lp(y, 5200, 1), 4.2, 0.55, 1700) * 0.42
    if name == "drain":                       # all of it, going down one hole
        x = t(12.0); e = np.clip(x / 2.2, 0, 1) ** 1.5 * np.clip((12.0 - x) / 2.6, 0, 1); y = lp(r.normal(size=len(x)), 300, 2) * 1.0 + lp(hp(r.normal(size=len(x)), 260, 1), 1200, 1) * 0.55 * (0.7 + 0.3 * np.sin(2 * np.pi * 0.7 * x + 2 * np.sin(2 * np.pi * 0.31 * x)))
        g = np.clip((x - 6.5) / 3.0, 0, 1) * np.clip((11.6 - x) / 0.8, 0, 1); f = 92 + 60 * np.abs(np.sin(2 * np.pi * 1.7 * x + 3 * np.sin(2 * np.pi * 0.43 * x))) ** 3; y = y * e + np.tanh(np.sin(2 * np.pi * np.cumsum(f) / SR) * 2.5) * g * 0.55 * (0.5 + 0.5 * np.sin(2 * np.pi * 5.3 * x + 2 * np.sin(2 * np.pi * 0.9 * x))) ** 2; return tail(y, 5.0, 0.7, 1200) * 0.36
    if name == "gate":                        # bars going up, that nobody's oiled
        x = t(5.0); u = x / 5.0; f = 150 + 40 * np.sin(2 * np.pi * 0.6 * x) + 9 * np.sin(2 * np.pi * 14 * x); y = np.tanh(sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * h for k, h in ((1, 0.6), (2.37, 0.4), (4.1, 0.25))) * 2) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 9.5 * x))) * np.sin(np.pi * u) ** 0.6 * 0.30 + lp(r.normal(size=len(x)), 260, 2) * np.sin(np.pi * u) ** 0.5 * 0.6
        for a in (0.02, 4.72): q = x - a; y += np.where(q > 0, (np.sin(2 * np.pi * 71 * q) + 0.5 * np.sin(2 * np.pi * 183 * q)) * np.exp(-np.clip(q, 0, None) / 0.16), 0) * 1.1
        return tail(lp(y, 2600, 1), 4.0, 0.6, 1400) * 0.36
    if name == "lamp_out":                    # a clunk, and the last of the glow
        x = t(0.6); y = (np.sin(2 * np.pi * 118 * x) * np.exp(-x / 0.045) * 1.1 + r.normal(size=len(x)) * np.exp(-x / 0.003) * 0.6 + np.sin(2 * np.pi * 61 * x) * np.exp(-x / 0.12) * 0.7 + np.sin(2 * np.pi * 3100 * x) * np.exp(-x / 0.05) * 0.06); return tail(lp(y, 4200, 1), 4.5, 0.7, 1500) * 0.50
    if name == "thump": x = t(0.7); y = np.sin(2 * np.pi * (52 * x + 1.4 * (1 - np.exp(-x / 0.02)))) * np.exp(-x / 0.11) * 1.3 + lp(r.normal(size=len(x)), 300, 2) * np.exp(-x / 0.03) * 1.2; return tail(y, 3.6, 0.6, 900) * 0.50          # a flat hand, on thick glass
    if name == "groan":                       # a building, settling. Probably
        x = t(5.6); u = x / 5.6; f = 58 * (1 - 0.18 * u + 0.05 * np.sin(2 * np.pi * 0.9 * x)) + 1.2 * np.sin(2 * np.pi * 19 * x); p = 2 * np.pi * np.cumsum(f) / SR; y = np.tanh((np.sin(p) + 0.5 * np.sin(2.01 * p) + 0.35 * np.sin(3.03 * p + np.sin(2 * np.pi * 1.7 * x)) + 0.18 * np.sin(5.1 * p)) * 1.6) * np.sin(np.pi * u ** 0.7) ** 1.6; return tail(lp(y, 900, 1) * 0.7 + lp(r.normal(size=len(x)), 120, 2) * np.sin(np.pi * u) * 0.5, 6.0, 0.9, 700) * 0.30
    if name == "phone_ring":                  # two bells and a hammer; two seconds, then two seconds of waiting. It goes round
        x = t(4.0); y = np.zeros(len(x))
        for k in range(50):
            i = int(k * 0.040 * SR); q = t(1.0); f = (1080, 1296)[k % 2]; g = sum(np.sin(2 * np.pi * f * h * q) * np.exp(-q / d) * a for h, d, a in ((1, 0.34, 1.0), (2.61, 0.12, 0.45), (4.9, 0.05, 0.30))) * np.clip(q / 0.0008, 0, 1) + r.normal(size=len(q)) * np.exp(-q / 0.0015) * 0.35; m = min(len(g), len(y) - i); y[i:i + m] += g[:m] * r.uniform(0.85, 1.0)
        y = hp(y, 240, 1) * np.clip((3.9 - x) / 0.5, 0, 1); z = np.stack([y, y], 1); z = z + reverb(z, 0.7, 2600) * 0.22; return lp(np.tanh(z.mean(1) * 0.30), 5200, 1) * 0.62
    if name == "receiver":                    # bakelite, lifted
        x = t(0.5); y = np.zeros(len(x))
        for a, g, f in ((0.01, 1.0, 640), (0.07, 0.6, 820), (0.22, 0.35, 510)): q = t(0.12); h = (np.sin(2 * np.pi * f * q) * np.exp(-q / 0.010) + r.normal(size=len(q)) * np.exp(-q / 0.0022) * 0.6 + np.sin(2 * np.pi * 170 * q) * np.exp(-q / 0.022) * 0.6) * g; i = int(a * SR); y[i:i + len(h)] += h
        q = x - 0.06; y += np.where(q > 0, np.sin(2 * np.pi * 1080 * q) * np.exp(-np.clip(q, 0, None) / 0.10), 0) * 0.10; return tail(y, 0.8, 0.2, 2600) * 0.42
    if name == "line":                        # a long way of wire, and breath at the other end of it
        s = 11.0; x = t(s); h = hp(lp(r.normal(size=len(x)), 3000, 1), 500, 1) * 0.16 + sum(np.sin(2 * np.pi * 50 * k * x) / k for k in (1, 3, 5, 7)) * 0.030; br = hp(lp(r.normal(size=len(x)), 1300, 1), 420, 1) * np.clip(np.sin(2 * np.pi * x / 3.7 - 0.6), 0, 1) ** 1.5 * 0.55
        for k in range(26): i = int(r.random() * (s - 0.1) * SR); q = t(0.03); h[i:i + len(q)] += r.normal(size=len(q)) * np.exp(-q / 0.002) * r.uniform(0.2, 0.9)
        return hp(lp(np.tanh((h + br) * 1.5), 2900, 2), 380, 2) * np.clip(x / 0.05, 0, 1) * np.clip((s - x) / 0.04, 0, 1) * 0.42
    if name == "pips":                        # at the third stroke
        x = t(4.2); y = np.zeros(len(x))
        for a, d in ((0.0, 0.11), (1.0, 0.11), (2.0, 1.5)): e = np.clip((x - a) / 0.004, 0, 1) * np.clip((a + d - x) / 0.006, 0, 1); f = 1000 * (1 - 0.30 * np.clip((x - 2.4) / 1.1, 0, 1) ** 2); y += np.sin(2 * np.pi * np.cumsum(f) / SR) * e
        return hp(lp(np.tanh(y * 1.3 + r.normal(size=len(x)) * 0.02), 2900, 2), 380, 2) * 0.34
    if name == "clocks":                      # a roomful of them, none quite with the others. It goes round
        s = 8.0; x = np.zeros(int(s * SR)); st = np.zeros((len(x), 2))
        for c in range(15):
            n = [8, 16, 16, 8, 32, 16, 8, 16, 10, 16, 20, 8, 16, 12, 16][c]; ph = r.random() * s / n; f = r.uniform(900, 3800); g = r.uniform(0.25, 1.0); lame = r.uniform(-0.05, 0.05)
            for k in range(n): q = t(0.05); h = (np.sin(2 * np.pi * f * (1.12 if k % 2 else 1.0) * q) * np.exp(-q / r.uniform(0.003, 0.007)) + r.normal(size=len(q)) * np.exp(-q / 0.0010) * 0.7 + np.sin(2 * np.pi * f * 0.23 * q) * np.exp(-q / 0.010) * 0.5) * g; put(st, pan(h, 0), ph + (k + (lame if k % 2 else 0)) * s / n, 1.0)
        z = st.mean(1); return lp(z, 6000, 1) * 0.30
    if name == "windows":                     # every light in the town, one after another, and then all of them
        x = t(4.6); y = np.zeros(len(x))
        for k in range(90): a = 4.0 * (1 - ((90 - k) / 90) ** 0.45) if k else 0.0; a = 3.6 * (k / 90) ** 0.42; q = t(0.06); h = (np.sin(2 * np.pi * r.uniform(700, 1900) * q) * np.exp(-q / 0.004) + r.normal(size=len(q)) * np.exp(-q / 0.0012) * 0.8 + np.sin(2 * np.pi * r.uniform(150, 260) * q) * np.exp(-q / 0.014) * 0.7) * r.uniform(0.15, 0.8); i = int(a * SR); m = min(len(h), len(y) - i); y[i:i + m] += h[:m]
        y += sum(np.sin(2 * np.pi * 60 * k * x) / k for k in (1, 2, 3, 5)) * np.clip((x - 0.6) / 2.6, 0, 1) ** 2 * np.clip((4.6 - x) / 0.9, 0, 1) * 0.16; return tail(lp(y, 5000, 1), 3.6, 0.55, 1900) * 0.40
    if name == "creak":                       # a chain on a hook, and the hook on its bar
        x = t(0.85); u = x / 0.85; f = 640 + 210 * np.sin(np.pi * u) + 14 * np.sin(2 * np.pi * 23 * x); c = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.03) / SR); y = np.sign(c) * np.abs(c) ** 0.6 * (0.3 + 0.7 * (np.sin(2 * np.pi * 47 * x) > -0.2)) * np.sin(np.pi * u) ** 1.6; return tail(lp(y, 3000, 1) * 0.24, 2.6, 0.55, 1700) * 0.40
    if name == "wire":                        # mains, in a wire that's not well: fifty and all its odd multiples, and a flutter. It goes round
        s = 6.0; x = t(s); y = sum(np.sin(2 * np.pi * 50 * h * x + h * 0.7) / h ** 0.62 * (0.7 + 0.3 * np.sin(2 * np.pi * (1 + h % 4) / s * x * 2 + h)) for h in (1, 2, 3, 4, 5, 6, 7, 9, 11, 13, 17, 21)); g = 0.75 + 0.25 * np.sin(2 * np.pi * 7 / s * x) * np.sin(2 * np.pi * 25 * x)
        return ring(np.tanh(y * 0.35 * g), 3200) * 0.5
    if name == "pa":                          # the tune, out of a horn on a wall, in a room with nobody to stop it. It goes round
        y, b = muzak(); y = y.mean(1); y = turns(y, 0.045, 3); y = hp(lp(y, 2900, 2), 380, 2); y = np.tanh(y / np.sqrt((y ** 2).mean()) * 0.9) + 0.45 * hp(lp(np.tanh(y * 9), 3600, 1), 900, 1); q = np.arange(len(y)) / SR; s = len(y) / SR
        y += 0.030 * np.sin(2 * np.pi * round(100 * s) / s * q) + r.normal(size=len(y)) * 0.018; y *= 1.0 - 0.9 * (np.sin(2 * np.pi * 5 / s * q + 1.0) > 0.9992); w = reverb(np.stack([y, y], 1) * 0.5, 2.6, 2400, 23).mean(1); y = hp(y * 0.62 + w * 0.85, 260, 1); return np.tanh(y / np.abs(y).max() * 1.3) * 0.62
    if name == "record":                      # the same, where it's coming from: a needle, a lot of dust, one scratch that comes round
        y, b = muzak(1.9, 5.0); y = turns(y.mean(1), 0.030, 3); n = len(y); s = n / SR; y = hp(lp(y, 5200, 1), 70, 1); y = y / np.sqrt((y ** 2).mean()) * 0.17; turn = 60 / 33.33 * 1.9; m = round(s / turn); d = r.random(n) < 14 / SR; c = np.where(d, r.normal(size=n) * 0.5, 0.0)
        for k in range(m): i = int(k * n / m); c[i:i + 40] += np.hanning(40) * 0.5; i = int((k + 0.31) * n / m); c[i:i + 24] -= np.hanning(24) * 0.3
        q = np.arange(n) / n; return np.tanh(y + hp(lp(c, 5200, 1), 500, 1) * 0.55 + loopnoise(s, 60, 3000, 0.8, 105).mean(1) * 0.010 * (1 + 0.4 * np.sin(2 * np.pi * m * q))) * 0.75
    if name == "scratch":                     # the needle, taken off; and the disc going round without it
        x = t(1.3); f = 900 + 1900 * np.clip(x / 0.16, 0, 1) - 900 * np.clip((x - 0.16) / 0.1, 0, 1); y = np.sign(np.sin(2 * np.pi * np.cumsum(f * 0.35) / SR)) * lp(hp(r.normal(size=len(x)), 700, 1), 5200, 1) * np.clip(x / 0.02, 0, 1) * np.clip((0.30 - x) / 0.06, 0, 1); y += np.sin(2 * np.pi * 95 * (x - 0.46)) * np.exp(-np.clip(x - 0.46, 0, None) / 0.04) * (x > 0.46) * 0.8 + r.normal(size=len(x)) * np.exp(-np.clip(x - 0.46, 0, None) / 0.003) * (x > 0.46) * 0.4
        return tail(lp(np.tanh(y * 1.2), 6000, 1), 1.6, 0.3, 2600) * 0.5
    if name == "escalator":                   # a motor under the floor, the steps going over their comb, and one of them's dry. It goes round
        s = 5.4; x = t(s); y = sum(np.sin(2 * np.pi * round(48 * h * s) / s * x + h) / h ** 1.1 for h in (1, 2, 3, 4, 6, 9)) * 0.16 * (0.85 + 0.15 * np.sin(2 * np.pi * 9 / s * x)) + loopnoise(s, 120, 900, 0.5, 106).mean(1) * 0.10; n = len(x); k = 9
        for i in range(k): d = np.arange(int(0.20 * SR)) / SR; h = (np.sin(2 * np.pi * (290 + 9 * (i % 3)) * d) * np.exp(-d / 0.014) + 0.8 * np.sin(2 * np.pi * 118 * d) * np.exp(-d / 0.035) + r.normal(size=len(d)) * np.exp(-d / 0.004) * 0.5) * (0.30 if i % 4 else 0.42); j = (int(i * n / k) + np.arange(len(d))) % n; y[j] += h
        for i in (2, 6): d = np.arange(int(0.42 * SR)) / SR; f = 1150 + 260 * np.sin(np.pi * d / 0.42); h = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * d / 0.42) ** 2 * (0.5 + 0.5 * np.sin(2 * np.pi * 38 * d)) * 0.06; j = (int((i + 0.4) * n / k) + np.arange(len(d))) % n; y[j] += h
        return ring(np.tanh(y), 3400) * 0.5
    if name == "zap":
        x = t(0.34); y = np.sign(np.sin(2 * np.pi * 100 * x)) * hp(r.normal(size=len(x)), 1800, 1) * np.exp(-x / 0.10) * (r.random(len(x) // 240 + 1).repeat(240)[:len(x)] > 0.35) + r.normal(size=len(x)) * np.exp(-x / 0.004) * 1.5; return tail(lp(np.tanh(y), 8000, 1), 0.7, 0.2, 4200) * 0.42
    if name == "lever":                       # copper into copper; then everything on that wire at once
        x = t(1.6); y = np.zeros(len(x))
        for a, g, f in ((0.02, 0.5, 420), (0.40, 1.0, 260), (0.43, 0.8, 610)): q = t(0.4); h = (np.sin(2 * np.pi * f * q) * np.exp(-q / 0.030) + 0.6 * np.sin(2 * np.pi * f * 2.76 * q) * np.exp(-q / 0.018) + np.sin(2 * np.pi * 74 * q) * np.exp(-q / 0.09) + r.normal(size=len(q)) * np.exp(-q / 0.003)) * g; i = int(a * SR); y[i:i + len(h)] += h
        z = np.clip((x - 0.42) / 0.01, 0, 1) * np.exp(-np.clip(x - 0.42, 0, None) / 0.35); y += np.tanh(sum(np.sin(2 * np.pi * 50 * k * x) / k ** 0.6 for k in (1, 2, 3, 5, 7, 9)) * 0.8) * z * 0.8; return tail(lp(y, 6000, 1), 3.0, 0.4, 2000) * 0.36
    if name in ("thunder1", "thunder2", "thunder3"):
        k = int(name[-1]); s = (6.0, 7.5, 5.0)[k - 1]; x = t(s); y = np.zeros(len(x)); m = r.normal(size=len(x)); low = lp(m, 130, 2) * 6.0; mid = hp(lp(r.normal(size=len(x)), 1100, 1), 90, 1)
        for j in range((7, 11, 4)[k - 1]): a = (0.0 if j == 0 else r.uniform(0.05, s * 0.55)); g = 1.0 if j == 0 else r.uniform(0.25, 0.8); e = np.clip((x - a) / (0.015 if k == 3 and j == 0 else 0.12), 0, 1) * np.exp(-np.clip(x - a, 0, None) / r.uniform(0.25, 0.9)); y += (low + mid * (0.9 if k == 3 else 0.28)) * e * g
        if k == 3: y += hp(r.normal(size=len(x)), 700, 1) * np.exp(-x / 0.09) * 1.6
        return tail(np.tanh(y * 0.8) * np.clip((s - x) / 1.6, 0, 1), 5.0, 0.6, 900) * 0.55
    if name == "drip_far": x = t(0.4); y = np.zeros(int(1.6 * SR)); [y.__setitem__(slice(int(a * SR), int(a * SR) + len(x)), y[int(a * SR):int(a * SR) + len(x)] + np.sin(2 * np.pi * np.cumsum(f * (1 + 0.9 * np.clip(x / 0.12, 0, 1))) / SR) * np.exp(-x / 0.045) * np.clip(x / 0.004, 0, 1) * g) for a, f, g in ((0.0, 520, 1.0), (0.62, 610, 0.5), (0.90, 480, 0.3))]; return tail(y, 6.0, 1.3, 1500) * 0.32
    if name == "locked": x = t(0.7); y = np.zeros(len(x)); [y.__setitem__(slice(int(a * SR), int(a * SR) + int(0.2 * SR)), y[int(a * SR):int(a * SR) + int(0.2 * SR)] + (np.sin(2 * np.pi * 190 * t(0.2)) * np.exp(-t(0.2) / 0.030) + np.sin(2 * np.pi * 84 * t(0.2)) * np.exp(-t(0.2) / 0.05) + r.normal(size=len(t(0.2))) * np.exp(-t(0.2) / 0.004) * 0.5) * g) for a, g in ((0.0, 0.8), (0.16, 1.0), (0.30, 0.6))]; return tail(lp(y, 3400, 1), 2.6, 0.45, 1700) * 0.42
    if name == "tea":
        s = 7.2; x = t(s); y = np.zeros(len(x))
        for a in (1.5, 4.7):                  # two cups: the pitch climbs as each one fills
            for k in range(130): at = a + k * 0.0108 + r.random() * 0.012; q = t(0.05); f = (520 + 520 * k / 130) * r.uniform(0.75, 1.35); i = int(at * SR); y[i:i + len(q)] += np.sin(2 * np.pi * f * q * (1 + 2.0 * q)) * np.exp(-q / 0.010) * r.uniform(0.2, 0.8)
            m = (x > a) & (x < a + 1.45); y[m] += hp(lp(r.normal(size=m.sum()), 5000), 900)[: m.sum()] * 0.10 * np.sin(np.pi * np.linspace(0, 1, m.sum())) ** 0.4
        for at in (0.95, 6.6): i = int(at * SR); c = bell(ROOT + 31, 0.5) * 0.18; y[i:i + len(c)] += c[: len(y) - i]
        return tail(y, 1.0, 0.25) * 0.42


STEPS = ["step_%s%d" % (u, k) for u in ("grass", "stone", "tile", "water", "wood") for k in range(1, 5)]
SMALL = STEPS + ["rope", "express", "rails", "smash", "wreck", "strike", "ajar", "bigtick", "pa", "record", "scratch", "escalator", "wire", "zap", "lever", "thunder1", "thunder2", "thunder3", "hum", "bell", "whistle", "chirp", "chime", "open", "tap", "sit", "in", "out", "whoosh", "paper", "plip", "drip", "splash", "tea",
    "chirp_l", "chirp_r", "click", "vane", "crank", "valve", "rush", "shutter", "tiles", "doors", "train_in", "train_out", "wagon", "chain", "drain", "gate", "lamp_out", "thump", "groan", "drip_far", "locked", "phone_ring", "receiver", "line", "pips", "clocks", "windows", "creak",
    "crawler_drag_l", "crawler_drag_r", "crawler_step1", "crawler_step2", "crawler_step3", "crawler_step4", "crawler_breath", "crawler_saw", "crawler_bite"]
AIR = ["baths", "eve", "wind", "summer", "sea", "shore", "high", "train", "station", "crowd", "fog", "mall", "drowned", "nobody", "lines", "closing", "late"]

if __name__ == "__main__":
    want = sys.argv[1:] or list(SONGS) + ["air_" + a for a in AIR] + SMALL
    for w in want:
        if w in SONGS: save(w, SONGS[w](), 2)
        elif w.startswith("air_"): save(w, air(w[4:]), 1)
        else: save(w, small(w), 2)
