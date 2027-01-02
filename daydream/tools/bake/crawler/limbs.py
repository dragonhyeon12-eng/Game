"""Its limbs, each one modelled. A limb is drawn as sections, the way you'd cut through a real one: how far it is from the bone to the skin, eight ways round,
at each height. Then what runs along under the skin: tendons, veins, the edge of a shin. Centimetres. F front, O outside, B back, I inside."""
import numpy as np
from scipy.interpolate import PchipInterpolator, CubicSpline
from joints import *
unit = lambda a: a/max(np.linalg.norm(a), 1e-9)
#             t        F    FO   O    BO   B    BI   I    FI
UPPER_ARM = {-0.06: (6.0, 7.2, 8.0, 7.2, 6.4, 6.0, 5.6, 5.6), 0.05: (6.6, 8.4, 9.2, 8.0, 6.2, 5.0, 4.6, 5.6), 0.14: (5.6, 7.4, 8.2, 7.2, 5.6, 4.2, 3.6, 4.4), 0.24: (4.2, 4.8, 4.8, 4.9, 5.2, 3.5, 2.8, 3.4), 0.33: (4.4, 3.8, 3.2, 4.0, 5.6, 4.0, 2.7, 3.6),
 0.45: (5.5, 4.4, 2.9, 3.6, 5.2, 4.0, 2.7, 4.2), 0.57: (5.3, 4.3, 2.8, 3.1, 4.0, 3.4, 2.7, 4.2), 0.70: (3.7, 3.2, 2.7, 2.6, 2.9, 2.6, 2.7, 3.1), 0.82: (2.6, 2.9, 3.4, 2.7, 2.4, 2.8, 3.6, 2.8), 0.91: (2.4, 3.5, 5.0, 3.5, 2.4, 3.7, 5.5, 3.5), 0.97: (2.4, 3.8, 5.6, 4.2, 3.0, 4.5, 6.2, 3.9), 1.04: (2.4, 3.3, 4.7, 4.0, 3.5, 4.3, 5.0, 3.5)}
FOREARM = {-0.045: (2.6, 3.3, 4.2, 4.2, 5.6, 4.2, 4.3, 3.4), 0.02: (3.2, 4.5, 5.3, 4.2, 5.0, 3.9, 5.0, 4.2), 0.08: (3.8, 5.3, 5.8, 3.9, 4.0, 3.6, 4.9, 4.7), 0.17: (4.2, 5.5, 5.4, 3.6, 3.4, 3.6, 4.9, 5.0), 0.29: (3.7, 4.7, 4.6, 3.0, 2.9, 3.4, 4.4, 4.3), 0.42: (2.8, 3.4, 3.8, 2.3, 2.3, 2.7, 3.7, 3.1),
 0.58: (2.1, 2.5, 3.4, 1.9, 1.7, 2.1, 3.2, 2.3), 0.75: (1.8, 2.2, 3.3, 1.9, 1.6, 2.0, 3.0, 2.1), 0.88: (1.8, 2.4, 3.7, 2.4, 1.9, 2.5, 3.3, 2.2), 0.95: (1.9, 2.7, 4.2, 3.1, 2.4, 3.3, 3.7, 2.4), 1.03: (2.0, 2.5, 3.4, 2.5, 2.0, 2.5, 3.1, 2.3)}
THIGH = {-0.06: (7.5, 8.4, 9.0, 8.6, 8.2, 7.4, 6.8, 7.0), 0.05: (8.4, 9.0, 9.8, 9.4, 8.6, 7.2, 6.2, 7.2), 0.15: (8.0, 7.8, 7.6, 8.2, 8.6, 6.8, 5.4, 6.6), 0.28: (7.4, 6.4, 5.0, 6.2, 7.8, 6.0, 4.4, 5.8), 0.44: (6.6, 5.6, 4.0, 5.0, 6.8, 5.2, 3.8, 5.2), 0.58: (5.4, 4.9, 3.6, 4.1, 5.4, 4.3, 3.5, 4.8),
 0.71: (4.0, 4.0, 3.4, 3.4, 4.0, 3.5, 3.5, 4.3), 0.82: (3.3, 3.8, 4.3, 3.5, 3.0, 3.6, 4.7, 4.2), 0.91: (3.6, 5.0, 6.3, 4.8, 2.9, 5.0, 6.7, 5.3), 0.97: (4.0, 5.4, 6.7, 5.6, 3.2, 5.8, 7.1, 5.6), 1.04: (3.8, 4.8, 5.6, 5.0, 3.4, 5.0, 5.8, 4.9)}
SHIN = {-0.035: (3.8, 4.8, 5.8, 4.8, 3.2, 4.8, 6.0, 4.9), 0.03: (4.6, 5.2, 6.2, 5.0, 3.5, 5.0, 6.4, 5.0), 0.08: (5.4, 4.4, 4.8, 4.9, 4.6, 5.2, 5.0, 4.1), 0.17: (4.9, 3.3, 3.8, 5.3, 6.3, 5.9, 4.1, 3.1), 0.28: (4.5, 2.7, 3.3, 5.2, 6.8, 5.6, 3.5, 2.5), 0.40: (4.1, 2.4, 2.9, 3.9, 5.0, 4.1, 2.9, 2.3),
 0.54: (3.6, 2.2, 2.6, 2.6, 3.3, 2.7, 2.5, 2.1), 0.70: (3.1, 2.1, 2.5, 1.8, 3.1, 1.8, 2.4, 2.0), 0.84: (2.7, 2.1, 2.8, 1.5, 3.3, 1.5, 2.8, 2.1), 0.92: (2.6, 2.6, 4.2, 1.8, 3.5, 1.8, 4.2, 2.7), 0.97: (2.6, 3.2, 5.0, 2.5, 3.9, 2.5, 4.7, 3.3), 1.04: (2.6, 3.0, 4.0, 2.8, 4.2, 2.8, 3.8, 3.0)}
FOOT = {-0.05: (2.6, 3.0, 4.0, 3.6, 4.8, 3.6, 3.9, 3.0), 0.02: (3.0, 3.4, 4.1, 4.0, 6.6, 4.0, 4.0, 3.4), 0.07: (3.3, 3.4, 3.4, 3.8, 7.2, 3.8, 3.4, 3.4), 0.13: (3.5, 3.4, 3.0, 2.9, 5.4, 2.9, 3.0, 3.4), 0.22: (3.5, 3.3, 2.8, 2.1, 2.7, 2.1, 2.9, 3.3), 0.38: (3.0, 3.0, 2.9, 1.8, 1.6, 1.9, 3.0, 3.1), 0.56: (2.4, 2.8, 3.1, 1.9, 1.3, 1.9, 3.3, 2.9),
 0.74: (2.0, 2.7, 3.5, 2.1, 1.3, 2.1, 3.7, 2.8), 0.87: (1.9, 2.8, 4.2, 2.7, 1.7, 2.7, 4.5, 3.0), 0.95: (1.9, 3.0, 5.0, 3.6, 2.5, 3.7, 5.3, 3.2), 1.01: (1.7, 2.6, 4.4, 3.2, 2.5, 3.3, 4.7, 2.8)}
LONG_HAND = {-0.05: (2.0, 2.6, 3.5, 2.6, 2.0, 2.5, 3.2, 2.4), 0.03: (2.0, 2.7, 3.8, 2.9, 2.2, 2.8, 3.6, 2.5), 0.10: (2.3, 3.0, 4.0, 2.7, 1.8, 2.7, 4.3, 3.2), 0.25: (2.2, 2.9, 3.9, 2.3, 1.5, 2.3, 4.4, 3.2), 0.50: (1.8, 2.6, 4.0, 2.2, 1.3, 2.2, 4.2, 2.7), 0.75: (1.6, 2.6, 4.4, 2.5, 1.4, 2.5, 4.5, 2.6), 0.90: (1.6, 2.8, 5.0, 3.2, 2.0, 3.2, 5.0, 2.8), 0.97: (1.7, 2.9, 5.0, 3.7, 2.7, 3.7, 5.0, 2.9), 1.03: (1.5, 2.5, 4.2, 3.2, 2.5, 3.2, 4.2, 2.5)}
ROOT = {-0.10: (6.0,)*8, 0.35: (7.2, 7.4, 7.0, 7.0, 7.4, 6.8, 6.6, 6.8), 0.75: (7.0, 7.8, 8.2, 7.8, 7.2, 6.2, 6.0, 6.4), 1.08: (6.2, 7.2, 8.0, 7.4, 6.8, 6.2, 5.8, 6.0)}
A_ = 48; NAILS = []
class Sweep:
    def __init__(w, line, front, sect, size=1.0, upto=1.0, rng=None, wob=0.07):
        """line: points along the middle. front: which way F is (kept as it goes). sect: the sections. upto: cut off there"""
        line = np.asarray(line, float); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]; w.L = L[-1]; ts = np.array(sorted(sect)); N = max(18, int((ts[-1]-ts[0])*w.L/0.017)); N = min(N, 90); t = np.linspace(ts[0], min(ts[-1], upto), N); u = t*w.L; C = np.stack([np.interp(u, L, line[:,i]) for i in range(3)], 1)
        d0, d1 = unit(line[1]-line[0]), unit(line[-1]-line[-2]); C += np.minimum(u, 0)[:,None]*d0+np.maximum(u-w.L, 0)[:,None]*d1; T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:,None]; f = np.asarray(front, float); F = []
        for k in range(N): f = unit(f-T[k]*(f@T[k])); F.append(f)
        w.c, w.T, w.t = C, T, t; w.F = np.array(F); w.O = np.cross(w.T, w.F); R = np.array([sect[q] for q in ts], float)*size/100
        if rng is not None: R *= 1+wob*np.array([[np.sin(3.1*q+k*1.7+rng.uniform(0,0.4))*rng.uniform(0.3,1) for k in range(8)] for q in ts*6+rng.uniform(0,9)])
        w.r8 = PchipInterpolator(ts, R, axis=0); w.r = w.ring(w.r8(t)); w.side = 1.0; e = np.minimum(u-u[0], u[-1]-u); m = w.r.mean(1); w.r = w.r*np.sqrt(np.clip(1-np.clip(1-e/np.maximum(m,1e-4),0,1)**2, 0.02, 1))[:,None]
    def ring(w, R): a = np.linspace(0, 2*np.pi, 9); R = np.atleast_2d(R); return CubicSpline(a, np.concatenate([R, R[:,:1]], 1), axis=1, bc_type="periodic")(np.arange(A_)*2*np.pi/A_)
    def flip(w, outside):          # so that O is on the outside of it, whichever side of the body it's on
        if (w.O.mean(0)@outside) < 0: w.O = -w.O; w.side = -1.0
        return w
    def at(w, t, deg, out=0.0):          # a point on its skin (centimetres out from it)
        k = np.interp(t, w.t, np.arange(len(w.t))); i = min(int(k), len(w.t)-2); h = k-i; mix = lambda a: a[i]*(1-h)+a[i+1]*h; a = np.radians(deg); ra = (a % (2*np.pi))*A_/(2*np.pi); j = int(ra) % A_; g = ra-int(ra); r = mix(w.r); r = r[j]*(1-g)+r[(j+1) % A_]*g; return mix(w.c)+(mix(w.F)*np.cos(a)+mix(w.O)*np.sin(a))*(r+out/100)
    def dist(w, p):
        a = w.c[:-1]; d = w.c[1:]-a; n2 = (d*d).sum(1); m_ = p.mean(0); R_ = np.linalg.norm(p-m_, axis=1).max(); nr_ = np.linalg.norm(a+d/2-m_, axis=1); rm_ = w.r.max()
        if nr_.min()-rm_-np.sqrt(n2.max()) > R_+0.06: return np.full(len(p), nr_.min()-rm_-np.sqrt(n2.max())-R_)
        best = np.full(len(p), 1e9); I = np.zeros(len(p), int); H = np.zeros(len(p))
        for i in np.where(nr_ <= nr_.min()+2*R_+np.sqrt(n2.max())*2)[0]: q = p-a[i]; h = np.clip(q@d[i]/n2[i], 0, 1); e = q-h[:,None]*d[i]; e = (e*e).sum(1); m = e < best; best[m] = e[m]; I[m] = i; H[m] = h[m]
        g = lambda A: A[I]*(1-H[:,None])+A[I+1]*H[:,None]; e = p-g(w.c); T = g(w.T); ax = (e*T).sum(1); x = (e*g(w.F)).sum(1); y = (e*g(w.O)).sum(1); ra = (np.arctan2(y, x) % (2*np.pi))*A_/(2*np.pi); j = ra.astype(int) % A_; f = ra-np.floor(ra); k = (j+1) % A_; r = (w.r[I,j]*(1-f)+w.r[I,k]*f)*(1-H)+(w.r[I+1,j]*(1-f)+w.r[I+1,k]*f)*H; rho = np.hypot(x, y)
        d_ = (rho-r)*0.86; end = ((I == 0) & (H == 0)) | ((I == len(a)-1) & (H == 1)); over = np.where(end, np.abs(ax), 0.0); return np.where(over > 1e-6, np.hypot(np.maximum(d_, 0), over)+np.minimum(d_, 0)*0+np.where(d_ < 0, 0, 0), d_)
def bow(a, b, *off):          # a bone's never straight: [how far along, which way, centimetres]
    from sculpt import bspl
    ts = [0]+[o[0] for o in off]+[1]; return bspl([a]+[a+(b-a)*o[0]+unit(o[1])*o[2]/100 for o in off]+[b], 26)
def cord(s, w, pts, r, k=0.007, sink=0.35, n=None):          # something running along just under the skin: pts [(along, round, out)]; r centimetres
    r = np.broadcast_to(np.asarray(r, float), (len(pts),)); x = np.linspace(0, 1, len(pts)); q = np.array(pts, float); n = n or max(len(pts)*3, int(abs(q[-1,0]-q[0,0])*w.L/0.022)); u = np.linspace(0, 1, n); f = PchipInterpolator(x, np.column_stack([q, r]), axis=0)(u); s.line([w.at(t, a, o-sink*c) for t, a, o, c in f], list(f[:,3]/100), k)
def muscle(s, w, t0, t1, ang, belly, at=0.4, end=0.30, k=0.008, sink=0.42, out=0.0):
    """a spindle: string, then meat, then string. ang: which way round it lies, from one end to the other"""
    u = np.array((0, at*0.45, at, at+(1-at)*0.35, at+(1-at)*0.62, 1.0)); A = np.interp(u, np.linspace(0,1,len(ang)), ang); rr = belly*np.array((0.42, 0.84, 1.0, 0.74, 0.34, 0.24))*np.array((1,1,1,1,1,end/0.30)); cord(s, w, [(t0+(t1-t0)*x, a, out) for x, a in zip(u, A)], rr, k, sink, max(12, int(abs(t1-t0)*w.L/0.024)))
def vein(s, w, t0, t1, a0, a1, rng, r=0.20, size=1.0):
    n = 8; a = np.linspace(a0, a1, n)+rng.normal(0, 9, n); t = np.linspace(t0, t1, n); cord(s, w, [(x, y, 0) for x, y in zip(t, a)], np.linspace(r, r*0.7, n)*size, 0.006, 0.25)
    i = rng.integers(2,5); cord(s, w, [(t[i], a[i], 0), (t[i]+0.05, a[i]+16, 0), (t[i]+0.12, a[i]+27, 0), (t[i]+0.19, a[i]+30, 0)], np.array((r, r*0.8, r*0.65, r*0.4))*size, 0.005, 0.25)
def folds(s, w, t, mid, half, n, step, r=0.33, size=1.0):          # where it bends, the skin's in creases
    for i in range(n): x = t+(i-(n-1)/2)*step; cord(s, w, [(x+0.25*step*np.sin(i*2+k), mid+half*(k/3-1), 0.12*size) for k in range(7)], np.array((0.05,0.6,0.9,1.0,0.9,0.6,0.05))*r*size, 0.008, 0.3)
def digit(s, pts, up, size, nail=True, toe=False):          # a finger, or a toe: bone, knuckle, bone, knuckle, and a nail
    from sculpt import bspl
    P = np.asarray(pts, float); dens = []
    for i in range(len(P)-1): dens += [P[i]+(P[i+1]-P[i])*q for q in (0, 0.25, 0.5, 0.75)]
    dens.append(P[-1]); line = bspl(dens, 40); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; L /= L[-1]
    if toe: sec = {-0.10:(1.5,)*8, 0.0:(1.5,1.55,1.45,1.6,1.8,1.6,1.45,1.55), L[1]*0.55:(1.05,1.1,1.1,1.25,1.4,1.25,1.1,1.1), L[1]:(1.35,1.3,1.2,1.05,1.0,1.05,1.2,1.3), (L[1]+1)/2:(0.95,1.0,1.05,1.15,1.25,1.15,1.05,1.0), 0.90:(0.85,1.05,1.3,1.45,1.55,1.45,1.3,1.05), 1.0:(0.6,0.75,0.95,1.05,1.0,1.05,0.95,0.75)}
    else: sec = {-0.05:(1.6,1.6,1.4,1.4,1.4,1.4,1.4,1.6), 0.0:(1.6,1.55,1.4,1.45,1.5,1.45,1.4,1.55), L[1]*0.30:(1.05,1.08,1.05,1.3,1.5,1.3,1.05,1.08), L[1]*0.65:(0.92,0.95,0.92,1.1,1.25,1.1,0.92,0.95), L[1]*0.88:(1.10,1.15,1.15,1.05,1.0,1.05,1.15,1.15), L[1]:(1.28,1.28,1.22,1.0,0.9,1.0,1.22,1.28), L[1]+(L[2]-L[1])*0.28:(0.95,0.98,0.98,1.05,1.12,1.05,0.98,0.98), L[1]+(L[2]-L[1])*0.62:(0.80,0.83,0.84,0.98,1.08,0.98,0.84,0.83), L[2]:(1.02,1.02,0.98,0.85,0.8,0.85,0.98,1.02), L[2]+(1-L[2])*0.35:(0.76,0.80,0.84,0.92,1.02,0.92,0.84,0.80), L[2]+(1-L[2])*0.78:(0.66,0.76,0.88,0.96,1.0,0.96,0.88,0.76), 1.0:(0.44,0.50,0.60,0.66,0.62,0.66,0.60,0.50)}
    w = Sweep(line, up, sec, size); s.sweep(w, 0.010*size)
    if nail: e = unit(line[-1]-line[-4]); n_ = unit(w.at(0.90,0,1)-w.at(0.90,0,0)); x = np.cross(e, n_); o = w.at(0.84, 0, 0.0); NAILS.append([list(map(float, q)) for q in (o, x, n_, e)]+[float((1.15 if toe else 0.88)*size/100), float((1.7 if toe else 3.0)*size/100)])
    return w
def hand(s, w, tip, f, r, fs, size, rng):          # from the wrist to the knuckles; then the fingers
    U = V(0,1,0); kn = [g[0] for g in fs]; mid = (kn[1]+kn[2]+kn[3]+kn[4])/4; p = Sweep(bow(tip, mid, (0.5, U, 0.8*size)), U, {-0.25:(2.0,2.5,3.2,2.3,1.9,2.3,3.0,2.5), 0.0:(2.2,2.7,3.3,2.5,2.0,2.5,3.2,2.7), 0.35:(1.9,2.5,3.9,3.0,1.8,3.0,4.0,2.5), 0.75:(1.5,2.2,4.9,3.0,1.5,3.0,4.9,2.2), 0.98:(1.3,2.0,5.0,2.7,1.5,2.7,5.0,2.0), 1.10:(0.9,1.4,4.0,2.0,1.1,2.0,4.0,1.4)}, size).flip(r); s.sweep(p, 0.022*size)
    for k, g in enumerate(fs):
        b = tip+(r*(k-2)*0.011 if k else -r*0.022)*size+U*0.012*size; s.line([b, (b+g[0])/2+U*(0.010 if k else 0.0)*size, g[0]], np.array((1.15,0.85,1.35))*size/100, 0.012*size); s.line([tip-f*0.06*size+U*0.024*size+r*(k-2)*0.005*size, b+U*0.016*size, (b+g[0])/2+U*(0.021 if k else 0.010)*size, g[0]+U*0.016*size, g[0]*0.6+g[1]*0.4+U*0.012*size], np.array((0.30,0.34,0.30,0.34,0.15))*size/100, 0.0065*size)          # a bone of the palm, and the string that lifts the finger
        digit(s, g, U, size*(1.12 if k == 0 else [0,1.0,1.04,1.0,0.88][k]))
    for k in (1,2,3): a, b = (tip+r*(k-1.5)*0.012*size), (kn[k]+kn[k+1])/2; s.line([a*0.45+b*0.55+U*0.026*size, b+U*0.020*size-f*0.01*size], [0.0045*size,0.006*size], 0.010*size, cut=True)          # hollows between them
    s.ell((tip*0.55+kn[0]*0.45)-U*0.006*size, np.array((0.021,0.017,0.040))*size, 0.018*size, R=np.stack([unit(np.cross(U, unit(kn[0]-tip))), U, unit(np.cross(unit(np.cross(U, unit(kn[0]-tip))), U))])); vein(s, p, 0.1, 0.9, -28, 20, rng, 0.17, size)
def grip(s, c, d, rr, rng, size=1.0, n=13):          # what's been pushed into it: the flesh has grown down round that like roots
    F = unit(np.cross(d, V(0.3,1,0.2))); G = np.cross(d, F)
    for k in range(n):
        a = k*2*np.pi/n+rng.uniform(-.2,.2); l = rng.uniform(0.05,0.25)*(1.5 if k%4 == 0 else 1); tw = rng.uniform(-.7,.7); P = []
        for q in np.linspace(0,1,7): b = a+tw*q*q+0.18*np.sin(q*7+k); P.append(c+d*(-0.07+(0.07+l)*q)+(F*np.cos(b)+G*np.sin(b))*(rr*(0.72+0.32*min(q*2.4,1))+0.002))
        s.line(P, np.array((1.9,1.45,1.05,0.80,0.58,0.42,0.18))*size/100, 0.016)
CORE = 0.76          # the sections are the bones and what's between them; the meat's laid on top
def leg(s, n, j, size=1.0):
    """One limb. A: arms with an elbow too many, and hands. B L a leg, B R an arm. C: legs, on their toes. D L an arm that walks on its knuckles, D R a leg. E: the two that never grew."""
    root, hip, knee, ank, tip = j; rng = np.random.default_rng({"A":11,"B":23,"C":37,"D":41,"E":59}[n[0]]+(n[2] == "R")*100); arm = n[0] in "AE" or n in ("B_R","D_L"); iron = IRON.get(n); c = -(unit(hip-knee)+unit(ank-knee)); fore = V(0,0,1) if n[0] != "D" else unit(V(0.6 if n[2] == "L" else -0.6,0,0.5)); g_ = {"A_L":1.30,"A_R":1.20,"B_L":1.26,"B_R":1.34,"C_L":1.20,"C_R":1.32,"D_L":1.30,"D_R":1.22}.get(n, 1.05)*size
    end2 = iron[1] if iron and iron[0] == 2 else 1.1; end3 = iron[1] if iron and iron[0] == 3 else 1.1; front = -c if arm else c; d1, d2 = unit(knee-hip), unit(ank-knee); nrm = unit(np.cross(d1, d2)); d3 = unit(tip-ank); girth = g_*CORE; fine = 0.0052*g_; fat = rng.uniform(0.88, 1.12, 20)*g_
    M = lambda w, t0, t1, ang, belly, at=0.4, i=0, **q: muscle(s, w, t0, t1, ang, belly*fat[i], at, k=q.pop("k", fine), **q)
    # into the body: a shoulder, and the sheets of muscle that hold it on
    s.sweep(Sweep([root, (root+hip)/2+V(0,0.025,0)*size, hip], V(0,1,0), ROOT, g_*(0.72 if arm else 0.80)).flip(fore), 0.055*size)
    up = s.sweep(Sweep(bow(hip, knee, (0.35, c, 4.2*size), (0.72, c, 2.0*size)), front, UPPER_ARM if arm else THIGH, girth, rng=rng).flip(fore), 0.030*size)
    if size > 0.9:
        for a, q, r0 in ((20,0.20,1.9),(75,0.24,1.7),(-50,0.18,1.7),(140,0.26,1.9),(215,0.22,1.7)):
            x = up.at(q, a, -0.6); y = up.at(0.05, a, 0.2); z = root+(y-hip)*1.3+(root-hip)*0.25; s.line([z, (z+y)/2+V(0,0.014,0), y, x], np.array((1.0,1.3,1.1,0.5))*r0/100, 0.018)
    lo = s.sweep(Sweep(bow(knee, ank, (0.3, nrm, 1.6*size), (0.62, c, -2.4*size)), front, FOREARM if arm else SHIN, girth, min(end2, 1.1), rng).flip(fore), 0.022*size)
    far = min(0.94, end2-0.03); y_ = unit(d1+d2); E3 = np.stack([nrm, y_, np.cross(nrm, y_)])
    if arm:
        for i, a in enumerate((28, 88, 150)): M(up, -0.06, 0.42, (a, a*0.8+18, 92), 2.9, 0.38, i)          # the cap of its shoulder, in three
        M(up, 0.08, 0.90, (22, 8, 2), 2.9, 0.50, 3); M(up, 0.06, 0.88, (-32, -20, -4), 2.5, 0.52, 4)          # two heads to this one
        M(up, 0.44, 0.99, (62, 50, 24), 2.0, 0.45, 5); M(up, 0.42, 0.99, (-62, -56, -30), 1.9, 0.5, 6)
        M(up, 0.10, 0.82, (128, 138, 170), 3.0, 0.40, 7); M(up, 0.04, 0.84, (222, 214, 186), 3.1, 0.44, 8); M(up, 0.36, 0.97, (205, 200, 184), 1.8, 0.42, 9)
        # the elbow's the point of it, and the knob at each side; the strings on the inside stand off the bend
        s.line([up.at(0.60,180,-0.5), up.at(0.82,180,0.0), knee+c*0.030*g_, lo.at(0.06,180,0.1), lo.at(0.20,180,-0.1)], np.array((1.2,1.0,1.35,1.5,0.7))*g_/100, 0.010*size); s.ell(knee+c*0.034*g_, np.array((0.021,0.030,0.018))*g_, 0.014*size, R=E3)
        for z, q in ((1,1.0),(-1,1.25)): s.ell(knee+nrm*z*0.040*q*g_-c*0.006*g_, np.array((0.017,0.022,0.019))*g_, 0.014*size, R=E3)
        for a, r0 in ((-16,0.62),(24,0.42)): s.line(list(bspl_([up.at(0.66,a*0.6,-0.1), up.at(0.84,a,0.4), (up.at(0.95,a,0)+lo.at(0.05,a,0))/2-c*0.012*size, lo.at(0.12,a*1.4,0.2), lo.at(0.20,a*1.8,-0.3)], 14)), np.interp(np.linspace(0,1,14), (0,.3,.5,.75,1), np.array((1.0,0.8,0.65,0.6,0.4))*r0*1.25*g_/100), 0.006*size)
        fore_arm(s, lo, M, 0, far, end2 > 1, g_, size, rng)
        if size > 0.9:          # skin that had something in it once, hanging
            dn = 180 if c[1] < 0 else 0; dn = max(range(0,360,10), key=lambda a: -up.at(0.5, a)[1]); P = [up.at(t, dn, -0.2)+V(0,-h,0) for t, h in ((0.20,0.0),(0.34,0.026),(0.48,0.042),(0.62,0.032),(0.78,0.0))]; s.line(list(bspl_(P, 16)), 0.0055, 0.030); [s.line([p_, up.at(0.20+0.58*i/15, dn, -0.8)], [0.005,0.009], 0.016) for i, p_ in enumerate(bspl_(P, 16)) if i % 2 == 0]
    else:
        M(up, -0.03, 0.80, (4, 0, 0), 3.3, 0.38, 0); M(up, 0.02, 0.86, (78, 66, 34), 3.5, 0.46, 1); M(up, 0.24, 0.95, (-64, -56, -36), 3.0, 0.66, 2)          # the front of a thigh
        M(up, -0.05, 1.0, (48, 0, -62, -112), 1.2, 0.40, 3, end=0.5); M(up, -0.04, 0.60, (-84, -96, -106), 3.4, 0.28, 4); M(up, 0.0, 0.80, (112, 116, 122), 2.0, 0.40, 5)
        M(up, 0.0, 0.84, (152, 150, 140), 3.3, 0.45, 6); M(up, 0.0, 0.84, (206, 212, 222), 3.0, 0.48, 7)
        # a knee: its cap, the strap under it, a hollow each side; hamstrings like ropes behind
        cap_ = knee+c*0.040*g_; s.ell(knee+c*0.012*g_, np.array((0.042,0.036,0.034))*g_, 0.022*size, R=E3); s.ell(cap_, np.array((0.027,0.034,0.015))*g_, 0.008*size, R=E3); s.line(list(bspl_([up.at(0.72,0,-0.3), up.at(0.86,0,0.0), cap_-y_*0.02*g_, cap_+y_*0.026*g_, lo.at(0.075,0,-0.3)], 14)), np.interp(np.linspace(0,1,14), (0,.25,.5,.75,1), np.array((1.3,1.3,1.1,0.9,1.3))*g_/100), 0.012*size)
        for z in (-1,1): s.ell(knee+nrm*z*0.044*g_-c*0.010*g_, np.array((0.018,0.030,0.024))*g_, 0.018*size, R=E3); s.ell(cap_+nrm*z*0.036*g_+y_*0.016*g_+c*0.004*g_, np.array((0.009,0.022,0.010))*g_, 0.012*size, cut=True, R=E3)
        for a, r0 in ((140,0.72),(222,0.62),(205,0.45)): s.line(list(bspl_([up.at(0.60,a*0.5+90,-0.4), up.at(0.80,a,0.5), (up.at(0.95,a,0)+lo.at(0.03,a,0))/2-c*0.016*size, lo.at(0.09,a,0.3), lo.at(0.16,a+(20 if a > 180 else -20),-0.3)], 16)), np.interp(np.linspace(0,1,16), (0,.3,.5,.75,1), np.array((1.1,0.95,0.85,0.8,0.5))*r0*g_/100*1.2), 0.007*size)
        M(lo, 0.02, far, (34, 30, 14, -18), 2.3, 0.26, 8); M(lo, 0.02, far, (82, 88, 100, 128), 1.9, 0.30, 9)          # the front of a shin
        if end2 > 0.5: M(lo, -0.02, 0.50, (-142, -152, -170), 3.9, 0.42, 10, end=0.6); M(lo, -0.02, 0.46, (142, 152, 168), 3.6, 0.42, 11, end=0.6); M(lo, 0.20, 0.78, (118, 130, 168), 2.0, 0.34, 12); M(lo, 0.20, 0.80, (-112, -128, -168), 2.1, 0.34, 13)
        else: M(lo, -0.02, end2-0.02, (-142, -152, -160), 3.6, 0.5, 10, end=0.5); M(lo, -0.02, end2-0.02, (142, 152, 160), 3.4, 0.5, 11, end=0.5)
        cord(s, lo, [(0.05,0,0.1),(0.25,-2,0.25),(min(0.55,far*0.6),-4,0.2),(far,-16,0.0)], np.array((1.0,0.62,0.52,0.40))*g_, 0.006*size, 0.35)          # the edge of its shin
        if end2 > 1:
            cord(s, lo, [(0.38,180,0),(0.55,180,0.5),(0.80,180,0.8),(0.98,180,0.5)], np.array((1.4,0.95,0.85,1.2))*g_, 0.006*size, 0.2)          # the cord down to the heel
            for a, t in ((90,0.975),(-90,0.945)): s.ell(lo.at(t,a,-0.5), np.array((0.020,0.030,0.020))*g_, 0.012*size, R=frame_(d2))
    bend = (0 if arm else 180); folds(s, up, 0.965, bend, 60, 3, 0.020, 0.40, size); folds(s, lo, 0.045, bend, 56, 2, 0.018, 0.36, size)
    vein(s, up, 0.30, 0.90, -48, -14, rng, 0.30, size); vein(s, lo, 0.08, min(0.85,end2-0.05), -75, -20, rng, 0.32, size); vein(s, lo, 0.10, min(0.7,end2-0.05), 62, 30, rng, 0.27, size)
    # the third part
    f2 = lo.F[-1]; st = 0.05 if end2 <= 1 else None; cut_ = lambda S_: {k: v for k, v in S_.items() if st is None or k >= st}
    if n[0] in "AE" or (arm and n != "D_L"):          # a second forearm, thinner, and a wrist
        o = s.sweep(Sweep(bow(ank, tip, (0.4, c, 1.5*size), (0.75, c, -0.6*size)), f2, FOREARM, girth*0.90, min(end3, 1.1), rng).flip(fore), 0.018*size); el = unit(np.cross(nrm,d2)*np.sign(np.cross(nrm,d2)@c)); s.line([lo.at(0.88,180,-0.2), ank+el*0.026*size, o.at(0.07,180,0.1), o.at(0.25,182,-0.1)], np.array((0.6,1.35,1.2,0.5))*g_/100, 0.010*size)
        for z in (1,-1): s.ell(ank+nrm*z*0.034*g_, np.array((0.015,0.021,0.017))*g_, 0.014*size, R=frame_(d2))
        fore_arm(s, o, lambda w, t0, t1, ang, b_, at=0.4, i=0, **q: M(w, t0, t1, ang, b_*0.86, at, i, **q), 10, min(0.97, end3-0.03), end3 > 1, g_, size, rng); vein(s, o, 0.08, min(0.9,end3-0.05), -60, -10, rng, 0.27, size)
        if n[0] == "A": hand(s, o, *palm(n), fingers(n), 1.12, rng)
        elif n[0] == "E":
            z = unit(tip-ank); u = unit(nrm-z*(nrm@z)); v_ = np.cross(z, u); fs = []
            for k, a in enumerate((-0.9,-0.34,-0.08,0.18,0.46)): d = z*np.cos(a)+u*np.sin(a); b = tip+d*(0.030 if k == 0 else 0.078); l = (0.085,0.12,0.135,0.12,0.095)[k]; cu = -v_; fs.append([b, b+unit(d+cu*0.35)*l*0.45, b+unit(d+cu*0.35)*l*0.45+unit(d*0.6+cu*0.9)*l*0.33, b+unit(d+cu*0.35)*l*0.45+unit(d*0.6+cu*0.9)*l*0.33+unit(cu-d*0.1)*l*0.25])
            s.sweep(Sweep([tip, (tip+fs[2][0])/2, fs[2][0]], v_, {-0.2:(2.0,2.5,3.2,2.3,1.9,2.3,3.0,2.5), 0.4:(1.9,2.5,3.9,3.0,1.8,3.0,4.0,2.5), 1.0:(1.4,2.1,4.9,2.7,1.5,2.7,4.9,2.1)}, size), 0.010)
            for k, g in enumerate(fs): s.line([tip, g[0]], np.array((1.0,1.2))*size/100, 0.008); digit(s, g, v_, size*0.95)
    else:
        S_ = FOOT if not arm else LONG_HAND; ts = toes(n) if end3 > 1 else None; o = s.sweep(Sweep(bow(ank, tip+V(0,0.035,0), (0.45, f2, 2.6)), f2, cut_(S_), g_*0.90, min(end3, 1.1), rng).flip(fore), 0.020)
        if not arm and end2 > 1: s.line(list(bspl_([lo.at(0.90,180,0.6), lo.at(0.99,180,0.3), o.at(0.06,180,-0.9)], 6)), [0.011,0.011,0.012,0.014,0.016,0.018], 0.012)
        if end3 > 1:
            for k, q in enumerate(ts):          # the long bones of it, with the skin sunk between, out to the toes
                a = (36,18,0,-18,-36)[k]; cord(s, o, [(0.14,a*0.5,0.0),(0.35,a*0.9,0.25),(0.60,a*1.25,0.35),(0.85,a*1.7,0.35),(0.97,a*2.1,0.2)], np.array((0.5,0.72,0.66,0.72,1.0))*1.15, 0.010); s.line([o.at(0.90,a*2.0,-0.9), q[0]], [0.011,0.0155], 0.012); digit(s, q, V(0,1,0), [1.30,1.06,1.0,0.94,0.88][k], toe=True)
                if k < 4: s.line([o.at(x, (a-9)*y, 0.35) for x, y in zip(np.linspace(0.30,0.90,9), np.linspace(0.95,1.9,9))], list(np.array((1,3.5,5.5,7,7.5,7.5,7,6,3))/1000), 0.012, cut=True)
            vein(s, o, 0.15, 0.85, 30, -20, rng, 0.30); folds(s, o, 0.03, 0, 60, 3, 0.018, 0.25)
    if iron: b, t, what = iron; a_, b_ = (knee, ank) if b == 2 else (ank, tip); grip(s, a_+(b_-a_)*t, unit(b_-a_), {"ladder":0.050,"duct":0.100,"pier":0.098,"pipe":0.050}[what], rng, 1.15, 15)
    if iron and iron[0] == 2: grip(s, ank+d3*0.07, -d3, {"duct":0.072,"pipe":0.052}[iron[2]], rng, 0.9, 11)
def bspl_(p, n):
    from sculpt import bspl
    return bspl(p, n)
def frame_(d):
    from sculpt import frame
    return frame(d)
def fore_arm(s, w, M, i, far, whole, g_, size, rng):
    """two bones with a gap between, and the meat of it up by the elbow, running down into strings"""
    f = min(1.0, far/0.6); M(w, -0.07, far, (74, 52, 24, 12), 3.3, 0.20*f+0.05, i); M(w, 0.0, far, (112, 116, 96, 52), 2.4, 0.24, i+1); M(w, 0.02, far, (148, 152, 140, 118), 1.9, 0.28, i+2)
    M(w, -0.04, far, (-58, -46, -22, -8), 3.0, 0.22, i+3); M(w, -0.02, far, (-102, -96, -58, -30), 2.5, 0.25, i+4); M(w, 0.0, far, (-138, -142, -126, -96), 2.3, 0.27, i+5)
    cord(s, w, [(0.04,180,0),(0.25,180,0.1),(min(0.55,far*0.6),176,0.1),(far,160,0)], np.array((1.5,0.85,0.72,0.8))*g_, 0.006*size, 0.35)          # the long bone you can feel from the elbow down
    if whole:
        s.ell(w.at(0.935,138,-0.3), np.array((0.016,0.022,0.016))*g_, 0.010*size, R=frame_(w.T[-3]))          # where it ends, at the wrist
        for a in (134, -128): s.line([w.at(x, a, 0.55) for x in np.linspace(0.38,0.86,12)], list(np.sin(np.linspace(0.15,2.99,12))*0.0095*size), 0.008*size, cut=True)
