import sys, time, numpy as np
from multiprocessing import Pool
from skimage import measure
from joints import *
rng = np.random.default_rng(37)
unit = lambda a: a/np.linalg.norm(a)
# a shape: (kind, numbers, blend, middle, reach).   'cap' a b ra rb | 'ell' c r R | then added, or cut out
class S:
    def __init__(s): s.l = []
    def cap(s, a, b, ra, rb=None, k=0.03, cut=False): a, b = np.asarray(a,float), np.asarray(b,float); rb = ra if rb is None else rb; s.l.append(("cap", (a,b,ra,rb), k, cut, (a+b)/2, np.linalg.norm(a-b)/2+max(ra,rb)))
    def path(s, pts, rs, k=0.03, cut=False):
        if np.isscalar(rs): rs = [rs]*len(pts)
        for i in range(len(pts)-1): s.cap(pts[i], pts[i+1], rs[i], rs[i+1], k, cut)
    def line(s, pts, rs, k=0.03, cut=False):          # like a path, but all one thing: it swells into what's round it, not into itself
        P = np.asarray(pts, float); q = np.broadcast_to(np.asarray(rs, float), (len(P),)).copy(); m = (P.min(0)+P.max(0))/2; s.l.append(("line", (P,q), k, cut, m, np.linalg.norm(P-m, axis=1).max()+q.max()))
    def ell(s, c, r, k=0.03, R=None, cut=False): c, r = np.asarray(c,float), np.asarray(r,float); s.l.append(("ell", (c,r,np.eye(3) if R is None else np.asarray(R,float)), k, cut, c, r.max()))
    def sweep(s, w, k=0.02): s.l.append(("sweep", (w,), k, False, (w.c.min(0)+w.c.max(0))/2, np.linalg.norm(w.c-(w.c.min(0)+w.c.max(0))/2, axis=1).max()+w.r.max())); return w
def frame(y, hint=(0,0,1)):          # a turn whose second row lies along y
    y = unit(np.asarray(y,float)); x = np.cross(y, hint); x = x/np.linalg.norm(x) if np.linalg.norm(x) > 1e-4 else V(1,0,0); return np.stack([x, y, np.cross(x, y)])
def dist(q, p):
    if q[0] == "cap":
        a, b, ra, rb = q[1]; d = b-a; n = d@d; h = np.clip(((p-a)@d)/max(n,1e-12), 0, 1); return np.linalg.norm(p-a-h[:,None]*d, axis=1)-(ra+(rb-ra)*h)
    if q[0] == "sweep": return q[1][0].dist(p)
    if q[0] == "line":
        P, r = q[1]; o = np.full(len(p), 1e9); m = p.mean(0); R = np.linalg.norm(p-m, axis=1).max(); L = np.linalg.norm(np.diff(P, axis=0), axis=1); near = np.linalg.norm((P[:-1]+P[1:])/2-m, axis=1)-L/2-np.maximum(r[:-1],r[1:]); lim = near.min()+2*R+0.02+L.max()+2*r.max()
        if near.min() > R+0.06: return np.full(len(p), near.min()-R)
        for i in np.where(near <= lim)[0]: a = P[i]; d = P[i+1]-a; w = p-a; h = np.clip((w@d)/max(d@d,1e-12), 0, 1); e = w-h[:,None]*d; np.minimum(o, np.sqrt((e*e).sum(1))-(r[i]+(r[i+1]-r[i])*h), out=o)
        return o
    c, r, R = q[1]; w = (p-c)@R.T; a = np.linalg.norm(w/r, axis=1); b = np.linalg.norm(w/(r*r), axis=1); return a*(a-1)/np.maximum(b,1e-6)
def smin(a, b, k): h = np.clip(0.5+0.5*(b-a)/k, 0, 1); return b*(1-h)+a*h-k*h*(1-h)
def field(shapes, p, mid, rad):
    d = np.full(len(p), 9.0)
    for q in shapes:
        if np.linalg.norm(q[4]-mid)-q[5]-rad > 0.10+q[2]: continue
        e = dist(q, p); d = -smin(-d, e, q[2]) if q[3] else smin(d, e, q[2])
    return d
def lumps(p, f, seed):          # something slow and uneven
    r = np.random.default_rng(seed); o = 0
    for i in range(5): w = r.normal(size=3); w *= f*(0.7+0.25*i)/np.linalg.norm(w); u = r.normal(size=3); u *= f*0.6/np.linalg.norm(u); o = o + np.sin(p@w+r.uniform(0,6)+1.3*np.sin(p@u+r.uniform(0,6)))
    return o/5
def bspl(pts, n):          # a smooth line through points
    pts = np.asarray(pts,float); P = np.vstack([2*pts[0]-pts[1], pts, 2*pts[-1]-pts[-2]]); o = []
    for t in np.linspace(0, len(pts)-1, n): i = min(int(t), len(pts)-2); u = t-i; a,b,c,d = P[i:i+4]; o.append(0.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-3*c+d-a)*u**3))
    return np.array(o)

RIBS = []
def body():
    s = S(); sp = bspl(SP+[NK[1]], 60)[:49]; at = lambda z: sp[np.argmin(abs(sp[:,2]-z))]
    # what's left inside the cage, and the skin drawn tight over nothing behind it
    s.ell((0,1.755,0.20), (0.545,0.222,0.56), 0.05); s.ell((0,1.77,0.50), (0.37,0.19,0.30), 0.08)
    for m in (-1,1): s.ell((m*0.27,1.800,0.14), (0.285,0.185,0.50), 0.06); s.path([(0,1.72,-0.16),(0,1.735,-0.44),(0,1.60,-0.74)], [0.20,0.115,0.15], 0.10)
    s.ell((0,1.44,-0.12), (0.24,0.12,0.32), 0.08, cut=True)          # hollow under the ribs
    for c, q in (((0.50,1.84,-0.11),(0.17,0.085,0.040)),((0.53,1.74,-0.215),(0.15,0.12,0.036)),((-0.52,1.70,0.09),(0.13,0.11,0.034))): s.ell(c, q, 0.018, cut=True)          # torn through, in three places: you can see in
    s.ell((0,1.74,0.16), (0.30,0.13,0.44), 0.03, cut=True); s.path([(0,1.90,0.5),(0.02,1.80,0.15),(0,1.86,-0.25)], [0.05,0.07,0.04], 0.03)
    # the backbone: a knob and a spike to each, standing right up out of it
    N = 17
    for i, p in enumerate(bspl(SP, N)):
        up = V(0,1,0.25*(0.5-i/N)); big = 1-0.35*abs(i/N-0.55); s.ell(p+V(0,0.005,0), (0.050,0.042,0.034), 0.022); s.cap(p, p+up*0.105*big+V(0,0,-0.03), 0.021, 0.011, 0.018)
        for m in (-1,1): s.cap(p, p+V(m*0.095,-0.012,-0.015), 0.019, 0.013, 0.02)
    s.path(list(bspl(SP,12)-V(0,0.03,0)), 0.046, 0.03)
    # ribs: too wide, like a crab's shell; each a little wrong
    for i in range(10):
        z = 0.66-i*0.098; top = at(z)-V(0,0.02,0); w = [0.30,0.42,0.52,0.58,0.61,0.62,0.60,0.55,0.47,0.37][i]; h = [0.26,0.32,0.37,0.40,0.42,0.43,0.43,0.40,0.34,0.26][i]
        for m in (-1,1):
            ww = w*rng.uniform(0.96,1.04); hh = h*rng.uniform(0.95,1.06); end = 2.75 if i < 7 else 2.15-0.16*(i-7); pts = []
            for a in np.linspace(0.10, end, 15): pts.append(top+V(m*ww*np.sin(a)**0.9, -hh*(1-np.cos(a))*0.58+0.02, 0.10*np.sin(a*0.5)-0.17*(a/3)**2+rng.normal(0,0.003)))
            s.path(pts, list(np.linspace(0.0195,0.0135,15)), 0.024); RIBS.append([list(map(float,p)) for p in pts])
    s.path([(0,1.545,0.70),(0,1.50,0.42),(0,1.50,0.14)], [0.045,0.038,0.022], 0.03)          # breastbone
    for m in (-1,1): s.path([(0,1.60,0.74),(m*0.20,1.70,0.80),(m*0.42,1.80,0.68)], [0.022,0.018,0.026], 0.016)          # collarbones
    # blades: thin plates under the skin of its back
    for m in (-1,1):
        s.ell((m*0.30,1.965,0.44), (0.135,0.017,0.175), 0.022, R=frame((m*0.52,1,0.05))); s.path([(m*0.15,2.045,0.30),(m*0.30,2.02,0.44),(m*0.44,1.86,0.62)], [0.012,0.017,0.030], 0.014)
        s.path([(m*0.17,2.01,0.60),(m*0.15,2.06,0.30),(m*0.33,1.93,0.22)], 0.011, 0.014)
    # hips: two wings, and what the back legs hang from
    for m in (-1,1):
        s.path([(m*0.05,1.70,-0.66),(m*0.20,1.84,-0.58),(m*0.33,1.80,-0.48),(m*0.36,1.67,-0.52)], [0.022,0.024,0.026,0.022], 0.022); s.ell((m*0.20,1.70,-0.60), (0.14,0.105,0.022), 0.03, R=frame((m*0.25,1,0.15))); s.path([(m*0.36,1.67,-0.52),(m*0.40,1.62,-0.70),(m*0.16,1.50,-0.84),(0,1.50,-0.90)], [0.022,0.045,0.026,0.03], 0.03)
    s.path([(0,1.60,-0.86),(0,1.52,-0.98),(0.01,1.50,-1.10)], [0.06,0.07,0.075], 0.05)          # where the pipe goes in
    # the neck: bones all the way up, and the cords at the sides of it
    nk = bspl(NK, 60)
    s.path(list(nk[::3]), list(np.interp(np.linspace(0,1,20), [0,0.15,0.5,1], [0.125,0.088,0.060,0.066])), 0.03)
    for i, p in enumerate(bspl(NK, 15)):
        j = min(int(i/14*59),58); t = unit(nk[j+1]-nk[j]); b = unit(np.cross(t, V(1,0,0))); b = b if b[1]-b[2] > 0 else -b; s.ell(p+b*0.028, (0.046,0.026,0.036), 0.016, R=frame(t)[[0,2,1]]); s.cap(p+b*0.02, p+b*0.080-t*0.020, 0.024, 0.013, 0.034)
    for m, f in ((-1,0.0),(1,0.3)):
        pts = []
        for k, t in enumerate(np.linspace(0,1,12)): j = min(int(t*59),58); d = unit(nk[j+1]-nk[j]); b = unit(np.cross(d, V(1,0,0))); b = b if b[1]-b[2] > 0 else -b; r = np.interp(t,[0,.2,.6,1],[0.15,0.092,0.066,0.085]); a = 0.5+t*(1.1+f); pts.append(nk[j]+V(m*r*np.cos(a-0.5),0,0)-b*r*np.sin(a))
        s.path(pts, 0.0125, 0.012)
    wp = []
    for t in np.linspace(0.05,1,12): j = min(int(t*59),58); d = unit(nk[j+1]-nk[j]); b = unit(np.cross(d, V(1,0,0))); b = b if b[1]-b[2] > 0 else -b; wp.append(nk[j]-b*np.interp(t,[0,.2,.6,1],[0.12,0.085,0.064,0.075]))
    s.path(wp, 0.022, 0.02)
    for w in wp[2:-2]: s.ell(w, (0.027,0.012,0.027), 0.01)          # its windpipe, ringed
    legs(s); import json, limbs; json.dump(limbs.NAILS, open('nails.json','w')); json.dump(RIBS, open('ribs.json','w')); return s.l

from limbs import leg
TAU = 2*np.pi
def legs(s):
    for n, j in LEGS.items(): leg(s, n, j)
    for n, j in ARMS.items(): leg(s, n, j, 0.50)
    # skin pulled up round what's sunk in its back (build.py puts these in)
    from fittings import SET
    for f in SET:
        if f.get("lips"): c, n_, w, h = f["lips"]; F = frame(n_); 
        else: continue
        for k in range(22): a = k*TAU/22; e = [F[0]*w*np.sign(np.cos(a))*abs(np.cos(a))**0.5+F[2]*h*np.sign(np.sin(a))*abs(np.sin(a))**0.5 for a in (a, a+TAU/22)]; s.cap(c+e[0], c+e[1], 0.016+0.007*np.sin(k*2.1), 0.016+0.007*np.sin(k*2.1+2.1), 0.030)

def head():
    """One unit: crown to where its chin should be. Nearly somebody."""
    s = S(); G = GAPE; J = lambda x,y,z: (x, y-G*(0.35+0.65*np.clip((z+0.02)/0.30,0,1)), z-0.05*np.clip((z+0.02)/0.30,0,1))          # what goes down with the jaw
    s.ell((0,0.625,-0.055), (0.205,0.285,0.300), 0.02); s.ell((0,0.690,0.095), (0.178,0.185,0.182), 0.08); s.ell((0.02,0.735,-0.17), (0.170,0.165,0.20), 0.08)          # a skull, a little too long at the back
    s.path([(0.012,0.872,0.07),(0.015,0.893,-0.08),(0.0,0.84,-0.30)], 0.010, 0.05)          # a ridge, where it closed badly
    s.ell((0,0.42,0.12), (0.150,0.20,0.165), 0.06); s.ell((0,0.395,0.215), (0.088,0.085,0.085), 0.04)
    for m in (-1,1):
        a = 1.0 if m > 0 else 0.97; s.ell((m*0.232,0.60,0.085), (0.058,0.120,0.105), 0.05, cut=True)          # temples gone in
        s.ell((m*0.100,0.482,0.300), (0.066,0.060,0.095), 0.030, cut=True)          # eyes, sunk
        s.path([(m*0.026,0.572,0.258),(m*0.078,0.570*a,0.258),(m*0.138,0.536,0.222),(m*0.176,0.476,0.138)], [0.012,0.013,0.013,0.012], 0.050)          # brow: raised in the middle, as if it's sorry
        s.path([(m*0.196,0.400,0.02),(m*0.188,0.415,0.120),(m*0.145,0.392,0.208),(m*0.088,0.372,0.250)], [0.016,0.020,0.021,0.015], 0.055)          # cheekbones
        s.ell((m*0.215,0.255,0.13), (0.090,0.110,0.120), 0.045, cut=True)          # and no cheeks
        e = (m*0.098,0.484*(1 if m > 0 else 0.992),0.205); s.ell(e, (0.0535,)*3, 0.016)          # lids, stretched wide open over the eye
        s.ell((e[0],e[1]+0.002,e[2]+0.062), (0.0410,0.0275 if m > 0 else 0.0225,0.055), 0.006, R=frame((m*-0.16,1,0)), cut=True); s.ell(e, (0.0475,)*3, 0.002, cut=True)
        for k in range(3): s.path([(m*(0.052+0.008*k),0.430-0.013*k,0.262-0.004*k),(m*(0.100+0.006*k),0.416-0.015*k,0.262-0.006*k),(m*(0.150+0.005*k),0.438-0.016*k,0.214-0.006*k)], 0.0034, 0.012)          # bags under them
    s.path([(0,0.580,0.262),(0,0.490,0.290),(0.003,0.415,0.332),(0.004,0.388,0.338)], [0.022,0.015,0.0165,0.019], 0.026)          # a thin nose, pinched
    for m in (-1,1): s.path([(m*0.010,0.405,0.322),(m*0.026,0.384,0.310),(m*0.030,0.372,0.285)], [0.010,0.0115,0.008], 0.010); s.ell((m*0.0145,0.366,0.318), (0.0092,0.024,0.0190), 0.006, cut=True, R=frame((m*0.25,1,-0.2)))
    for m in (-1,1): s.path([(m*0.034,0.378,0.298),(m*0.066,0.348,0.272),(m*0.104,0.300,0.228)], [0.004,0.006,0.004], 0.020, cut=True)          # drawn lines, from the nose to the mouth
    # upper jaw: gums, drawn back
    arc = lambda y, w, d, z0: [(w*np.sin(a), y+0.018*(1-np.cos(a)), z0+d*np.cos(a)) for a in np.linspace(-1.45,1.45,13)]
    s.path(arc(0.300,0.118,0.170,0.115), 0.030, 0.030); s.path(arc(0.272,0.113,0.166,0.118), 0.016, 0.010)
    s.path([(-0.150,0.300,0.17),(-0.105,0.335,0.252),(0,0.352,0.300),(0.105,0.335,0.252),(0.150,0.300,0.17)], [0.012,0.014,0.013,0.014,0.012], 0.014)
    # lower jaw: much too far down
    for m in (-1,1):
        s.path([(m*0.205,0.420,0.0),(m*0.195,0.33,0.005),J(m*0.180,0.190,0.035),J(m*0.108,0.090,0.190),J(0,0.072,0.248)], [0.022,0.022,0.024,0.022,0.024], 0.045)
    s.path([J(*p) for p in arc(0.165,0.104,0.160,0.105)], 0.022, 0.022); s.path([J(*p) for p in arc(0.190,0.103,0.158,0.105)], 0.014, 0.010); s.ell(J(0,0.050,0.248), (0.046,0.030,0.028), 0.04)
    # the floor of its mouth, its throat
    s.path([J(0,0.10,0.19),J(0,0.09,0.05),(0,0.10,-0.06),(0,0.20,-0.10)], [0.055,0.070,0.085,0.11], 0.05); s.ell((0,0.205,0.10), (0.088,0.115,0.17), 0.02, cut=True); s.ell((0,0.19,-0.02), (0.050,0.085,0.11), 0.02, cut=True)
    s.path([J(0,0.150,0.06),J(0,0.185,0.14),J(0.012,0.165,0.215)], [0.040,0.036,0.018], 0.02)          # tongue
    # what's left of its cheeks: strings of skin, from the one jaw to the other
    r = np.random.default_rng(5)
    for m in (-1,1):
        for k in range(8):
            z = 0.045+0.024*k; x = 0.190-0.085*(k/7)**2; a = np.array((m*x,0.330,z+0.02)); b = np.array(J(m*(x-0.012),0.115+0.02*r.random(),z)); c = (a+b)/2-V(m*(0.030+0.012*r.random()),0,0.008)
            if k in (3,6): continue
            s.path(bspl([a,c,b],7), [0.016,0.010,0.0062,0.0048,0.0062,0.010,0.016], 0.026)
        s.path(bspl([(m*0.205,0.40,0.03),(m*0.196,0.24,0.03),J(m*0.170,0.16,0.07)],7), 0.014, 0.05)
        s.ell((m*0.176,0.235,0.045), (0.012,0.125,0.060), 0.035, R=frame((m*0.12,1,0)))
    # ears: mostly gone
    for m in (-1,1): s.ell((m*0.205,0.470,-0.045), (0.014,0.062,0.040), 0.012, R=frame((m*0.18,1,-0.15),(0.3*m,0,1))); s.path([(m*0.204,0.520,-0.020),(m*0.226,0.528,-0.055),(m*0.226,0.480,-0.088),(m*0.208,0.425,-0.062)], [0.007,0.009,0.009,0.007], 0.008); s.ell((m*0.222,0.470,-0.040), (0.016,0.026,0.016), 0.008, cut=True)
    for m in (-1,1): s.path(bspl([(m*0.10,0.83,0.17),(m*0.145,0.75,0.185),(m*0.150,0.68,0.165),(m*0.186,0.60,0.09),(m*0.19,0.54,0.04)],11), 0.0052, 0.011)          # veins
    # down into the neck
    c = head_from(NK[-1]); b = head_from(NK[-2]); s.path([(0,0.36,-0.10), c, c+(b-c)*0.45], [0.17,0.135,0.128], 0.07)
    for m in (-1,1): s.path([(m*0.19,0.40,-0.06), (m*0.14,0.24,-0.14), c+(b-c)*0.5+V(m*0.09,-0.06,0)], [0.030,0.026,0.022], 0.022)
    return s.l
def teeth():
    s = S(); G = GAPE; J = lambda x,y,z: (x, y-G*(0.35+0.65*np.clip((z+0.02)/0.30,0,1)), z-0.05*np.clip((z+0.02)/0.30,0,1)); r = np.random.default_rng(8); out = []
    for up in (1,0):
        n = 14
        for i in range(n):
            a = (i-(n-1)/2)/(n-1)*2.5; f = np.cos(a); w, d, z0 = (0.113,0.166,0.120) if up else (0.103,0.158,0.107); x = w*np.sin(a); z = z0+d*np.cos(a); l = (0.058+0.014*f+r.uniform(-.008,.012))*(1 if up else 0.92); W = (0.0122 if abs(a) < 1.0 else 0.0145); t = np.arctan2(np.sin(a)*w, np.cos(a)*d)
            if (up, i) in ((1,10),(0,4)): continue
            lean = r.uniform(-.10,.10); y0 = 0.285 if up else 0.180; sg = -1 if up else 1; c = V(x, y0+sg*l*0.5, z); c = c if up else np.array(J(*c)); y = unit(V(lean*np.cos(t), 1, sg*-0.10-lean*np.sin(t))); xx = unit(np.cross(y, V(np.sin(t),0,np.cos(t)))); R = np.stack([xx, y, np.cross(xx, y)]); s.ell(c, (W,l*0.62,0.0100), 0.002, R=R)
    return s.l

def lighter(v, f, many):
    if len(f) <= many: return v, f
    import fast_simplification; return fast_simplification.simplify(v.astype(np.float32), f.astype(np.int32), target_reduction=1-many/len(f), agg=4)
def run(args):          # one block of it: only the blocks it passes through are ever looked at
    shapes, org, step, n, mid, rad, amp, seed = args; c = mid; near = np.inf
    for q in shapes:
        if not q[3] and np.linalg.norm(q[4]-c)-q[5]-rad < 0.05: near = min(near, dist(q, c[None])[0])
        if near < rad+0.05: break
    if near >= rad+0.05: return None
    m = n+1; g = np.stack(np.meshgrid(*[org[i]+step*np.arange(m) for i in range(3)], indexing="ij"), -1).reshape(-1,3); d = field(shapes, g, mid, rad)
    if amp > 0: d = d+amp*lumps(g, 26, seed)+amp*0.45*lumps(g, 70, seed+1)
    if d.min() >= 0 or d.max() <= 0: return None
    v, f, _, _ = measure.marching_cubes(d.reshape(m,m,m).astype(np.float32), 0.0); return v, f
def mesh(shapes, step, amp, seed, pool):
    lo = np.min([q[4]-q[5] for q in shapes if not q[3]],0)-0.04; hi = np.max([q[4]+q[5] for q in shapes if not q[3]],0)+0.04; B = 24; nb = np.ceil((hi-lo)/(step*B)).astype(int); rad = step*B*0.87
    c = np.stack(np.meshgrid(*[np.arange(k) for k in nb], indexing="ij"),-1).reshape(-1,3); mids = lo+(c+0.5)*B*step; ok = np.zeros(len(c), bool)
    for q in shapes:
        if not q[3]: ok |= np.linalg.norm(mids-q[4], axis=1)-q[5]-rad < 0.05
    c, mids = c[ok], mids[ok]; C = np.array([q[4] for q in shapes]); R = np.array([q[5]+q[2] for q in shapes]); V_, F_, n = [], [], 0
    jobs = (([shapes[i] for i in np.where(np.linalg.norm(C-m_, axis=1)-R-rad <= 0.10)[0]], lo+c_*B*step, step, B, m_, rad, amp, seed) for c_, m_ in zip(c, mids))
    for c_, r in zip(c, pool.imap(run, jobs, 12)):
        if r is not None: V_.append(r[0]+c_*B); F_.append(r[1]+n); n += len(r[0])
    v = np.vstack(V_); f = np.vstack(F_); key, at, back = np.unique(np.round(v*2000).astype(np.int64)@np.array((1,1<<21,1<<42)), return_index=True, return_inverse=True); v = v[at]*step+lo; f = back.ravel()[f]; f = f[(f[:,0] != f[:,1])&(f[:,1] != f[:,2])&(f[:,0] != f[:,2])]
    a = v[f[:,0]]; vol = np.einsum("ij,ij->i", a, np.cross(v[f[:,1]], v[f[:,2]])).sum(); f = f if vol > 0 else f[:, ::-1]; return v.astype(np.float32), f.astype(np.int32)
if __name__ == "__main__":
    q = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0; what = sys.argv[2:] or ["body","head","teeth"]
    with Pool(4) as pool:
        for n, sh, st, amp in (("body",body,0.0045,0.0014),("head",head,0.0046,0.0012),("teeth",teeth,0.0034,0.0)):
            if n not in what: continue
            t = time.time(); v, f = mesh(sh(), st*q, amp, 3, pool); whole_ = len(f); v, f = lighter(v, f, {"body":1000000,"head":420000}.get(n, 10**9)); v = head_to(v) if n != "body" else v; np.savez(n+".npz", v=v.astype(np.float32), f=f); print(n, len(v), len(f), int(whole_), round(time.time()-t,1), "s", v.min(0).round(2), v.max(0).round(2), flush=True)
