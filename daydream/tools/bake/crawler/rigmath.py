"""The bones: [name, parent, head, tail, how thick the flesh is round it], and how much each pulls on a point."""
import numpy as np
from joints import *
def smooth(x, a, b): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def bones():
    b = [("root", None, V(0,0,0), V(0,0,0.5), None)]; last = "root"
    for i in range(1,4): b.append((f"spine{i}", last, SP[i], SP[i+1], 0.16)); last = f"spine{i}"
    b.append(("spine4","spine3",SP[4]+V(0,-0.14,-0.22),SP[4],0.10)); b.append(("pelvis","spine1",SP[1],SP[0],0.10)); last = "spine3"
    for i in range(6): b.append((f"neck{i+1}", last, NK[i], NK[i+1], 0.085)); last = f"neck{i+1}"
    b.append(("head", last, NK[6], head_to((0,0.90,-0.02)), 0.11)); b.append(("jaw","head", head_to((0,0.40,0.01)), head_to((0,-0.10,0.20)), None))
    b.append(("hair","head", head_to((0,0.66,-0.04)), head_to((0,0.66,-0.04))-V(0,0.45,0), None))
    for n, j in {**LEGS, **ARMS}.items():
        par = {"A":"spine3","B":"spine3","C":"spine2","D":"pelvis","E":"spine3"}[n[0]]; r = 0.55 if n[0] == "E" else 1.0
        for k, w in enumerate(("coxa","femur","tibia","foot")): b.append((f"{w}_{n}", par, j[k], j[k+1], [0.055,0.045,0.032,0.024][k]*r)); par = f"{w}_{n}"
        if n[0] == "A":
            for f, g in enumerate(fingers(n)):
                q = par
                for k in range(3): b.append((f"finger{f+1}{'abc'[k]}_{n}", q, g[k], g[k+1], 0.014)); q = f"finger{f+1}{'abc'[k]}_{n}"
    return b
ROPES = {          # what it drags: [the bone it's tied to, where, how long, how many bones, which way it lies]
 "lane": ("neck1", V(0.16,1.60,0.86), 4.6, 15, V(0.55,0,-1)), "cable": ("pelvis", V(0.03,1.50,-1.42), 3.9, 13, V(-0.25,0,-1)),
 "chain": ("pelvis", V(-0.20,1.52,-0.86), 3.3, 11, V(-0.62,0,-1)), "line": ("tibia_D_R", V(-1.47,0.99,-2.10), 2.6, 9, V(0.35,0,-1)), "flex": ("spine2", V(-0.50,1.66,-0.22), 3.4, 11, V(-1,0,-0.75)),
 # and the mass of it: five thick hanks, each with its own bones, that all the loose ropes and wires follow
 "hank1": ("pelvis", V(0.07,1.50,-1.02), 5.8, 15, V(0.10,0,-1)), "hank2": ("pelvis", V(-0.12,1.52,-0.92), 5.2, 14, V(-0.36,0,-1)), "hank3": ("spine2", V(0.34,1.58,-0.34), 4.8, 13, V(0.62,0,-1)), "hank4": ("spine2", V(-0.32,1.57,-0.10), 4.4, 12, V(-0.95,0,-1)), "hank5": ("spine3", V(0.04,1.50,0.22), 5.0, 13, V(0.16,0,-1))}
HANKS = [k for k in ROPES if k.startswith("hank")]
def rope_rest(k):          # hanging, then lying along the floor
    _, a, l, n, d = ROPES[k]; d = d/np.linalg.norm(d); pts = [a.copy()]; s = l/n; side = V(d[2],0,-d[0]); down = a[1]-0.03
    for i in range(n):
        p = pts[-1]; drop = max(p[1]-0.025, 0.0); want = min(drop, s*((0.84 if k in HANKS else 0.985) if drop > s else 1.0)); h = np.sqrt(max(s*s-want*want, 0)); w = d+side*0.5*np.sin(i*1.1); w /= np.linalg.norm(w); pts.append(p+w*h-V(0,want,0))
    return np.array(pts)
def weigh(p, kind="body", names=None, soft=0.016):
    """points -> weights, one column a bone."""
    B = [x for x in bones() if x[4] is not None]; W = np.full((len(p), len(B)), -1e9, np.float32)
    for i, (n, par, a, b, r) in enumerate(B):
        d = b-a; h = np.clip(((p-a)@d)/(d@d), 0, 1); q = p-a-h[:,None]*d; trunk = n.startswith("spine") or n == "pelvis"
        if trunk: q = q*np.array((0.42,0.85,1.0))
        W[:,i] = -(np.linalg.norm(q,axis=1)-r)/(soft*(2.6 if trunk or n.startswith("neck") or n.startswith("coxa") else 1.0))
    if kind in ("head","teeth"):
        keep = [i for i,x in enumerate(B) if not (x[0] in ("head","neck6","neck5"))]; W[:,keep] = -1e9
    W -= W.max(1, keepdims=True); W = np.exp(np.maximum(W,-60)); W /= W.sum(1, keepdims=True); names = [x[0] for x in B]
    if kind in ("head","teeth"):
        q = head_from(p); x, y, z = q.T; g = GAPE*(0.35+0.65*np.clip((z+0.07)/0.30,0,1)); up, lo = 0.275, 0.205-g; t = smooth((up-y)/np.maximum(up-lo,0.02), 0.12, 0.88) if kind == "head" else (y < (up+lo)/2).astype(float)
        j = t*(smooth(z+0.45*np.maximum(0.30-y,0), -0.06, 0.10) if kind == "head" else 1); W *= (1-j)[:,None]; W = np.hstack([W, j[:,None]]); names.append("jaw")
    top = np.argsort(-W, axis=1)[:,4:]; np.put_along_axis(W, top, 0, 1); W /= W.sum(1, keepdims=True); return names, W
