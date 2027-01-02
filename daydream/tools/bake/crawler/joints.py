"""Where its joints are, standing. Metres; x to its left, y up, z the way it faces."""
import numpy as np
V = lambda *a: np.array(a, np.float64)
SP = [V(0,1.60,-0.86), V(0,1.80,-0.50), V(0,1.97,-0.08), V(0,2.01,0.34), V(0,1.90,0.70)]          # pelvis to the root of the neck
NK = [V(0,1.90,0.70), V(0.02,1.97,1.00), V(0.05,2.14,1.26), V(0.07,2.38,1.44), V(0.05,2.60,1.62), V(0.02,2.68,1.89), V(0.0,2.56,2.12)]          # and up it to the skull
HEAD_AT, HEAD_S, HEAD_TILT = V(0,2.49,2.17), 0.50, 0.30          # the chin's hinge; how tall; how far it looks down
def head_to(p):          # head's own space -> the world
    p = np.asarray(p, float) * HEAD_S; c, s = np.cos(HEAD_TILT), np.sin(HEAD_TILT); r = 0.13; cr, sr = np.cos(r), np.sin(r)
    x, y, z = p[...,0]*cr - p[...,1]*sr, p[...,0]*sr + p[...,1]*cr, p[...,2]
    return np.stack([x, y*c - z*s, y*s + z*c], -1) + HEAD_AT
def head_from(p):
    q = np.asarray(p, float) - HEAD_AT; c, s = np.cos(HEAD_TILT), np.sin(HEAD_TILT); r = 0.13; cr, sr = np.cos(r), np.sin(r)
    x, y, z = q[...,0], q[...,1]*c + q[...,2]*s, -q[...,1]*s + q[...,2]*c
    return np.stack([x*cr + y*sr, -x*sr + y*cr, z], -1) / HEAD_S
# legs: root in the body, hip, knee, ankle, tip. L: its left (+x)
LEGS = {
 "A_L": [V(0.16,1.90,0.50), V(0.44,1.78,0.66), V(0.98,2.34,1.12), V(1.18,1.04,1.84), V(1.12,0.115,1.98)],
 "A_R": [V(-0.16,1.90,0.50), V(-0.44,1.78,0.66), V(-0.92,2.22,1.24), V(-1.06,0.96,2.04), V(-0.98,0.115,2.22)],
 "B_L": [V(0.18,1.90,0.24), V(0.56,1.74,0.28), V(1.42,2.56,0.56), V(2.18,1.16,0.98), V(2.40,0.0,1.10)],
 "B_R": [V(-0.18,1.90,0.24), V(-0.56,1.74,0.28), V(-1.50,2.44,0.42), V(-2.26,1.06,0.70), V(-2.52,0.0,0.76)],
 "C_L": [V(0.18,1.88,-0.12), V(0.55,1.70,-0.14), V(1.48,2.38,-0.34), V(2.26,1.08,-0.62), V(2.50,0.0,-0.72)],
 "C_R": [V(-0.18,1.88,-0.12), V(-0.55,1.70,-0.14), V(-1.40,2.60,-0.40), V(-2.14,1.20,-0.80), V(-2.34,0.0,-0.92)],
 "D_L": [V(0.12,1.70,-0.62), V(0.40,1.62,-0.70), V(1.10,2.30,-1.36), V(1.62,1.00,-2.06), V(1.78,0.0,-2.30)],
 "D_R": [V(-0.12,1.70,-0.62), V(-0.40,1.62,-0.70), V(-1.04,2.16,-1.44), V(-1.50,0.92,-2.20), V(-1.62,0.0,-2.48)],
}
# the small withered pair, folded under its throat
ARMS = {"E_L": [V(0.14,1.74,0.62), V(0.24,1.60,0.74), V(0.30,1.30,0.62), V(0.16,1.16,0.90), V(0.13,1.04,1.00)],
        "E_R": [V(-0.14,1.74,0.62), V(-0.24,1.60,0.74), V(-0.34,1.27,0.68), V(-0.20,1.20,0.97), V(-0.16,1.12,1.10)]}
GAPE = 0.20          # how far its jaw hangs, in heads
# what of each leg isn't flesh any more: leg -> (bone 1 femur, 2 tibia, 3 foot; from where along it; what's there instead)
IRON = {"B_L": (3, 0.10, "ladder"), "C_R": (2, 0.42, "duct"), "B_R": (3, 0.16, "pier"), "D_L": (2, 0.50, "pipe")}
def palm(leg):
    w, tip = LEGS[leg][3], LEGS[leg][4]; s = 1 if leg.endswith("L") else -1; f = tip - w; f = V(f[0], 0, f[2]); f /= np.linalg.norm(f); return tip, f, V(f[2], 0, -f[0]) * s          # the wrist, which way it points, and toward the outside
def fingers(leg):
    """the long hands on the front pair: five fingers, three bones each, flat on the floor. First its knuckle"""
    tip, f, r = palm(leg); out = []; o = 0.0 if leg.endswith("L") else 0.06
    for k, (a, l, n) in enumerate([(-1.00-o, 0.25, 0.060), (-0.36, 0.385, 0.158), (-0.07+o, 0.44, 0.166), (0.20, 0.41, 0.158), (0.50+o, 0.315, 0.140)]):
        d = f*np.cos(a) + r*np.sin(a); c = a*0.62; b = tip + (f*np.cos(c)+r*np.sin(c))*n + r*(k-2)*0.007; b[1] = [0.075,0.088,0.092,0.088,0.078][k]; h = [0.085,0.155,0.172,0.150,0.120][k]; g = d + V(0,0,0); k1 = b + g*l*0.42; k1[1] = h; k2 = b + g*l*0.76; k2[1] = h*0.50+0.008; e = b + g*l*0.97; e[1] = 0.011; out.append([b, k1, k2, e])
    return out
def toes(leg):
    """the back feet go on tiptoe: [base, knuckle, end] of each"""
    a, tip = LEGS[leg][3], LEGS[leg][4]; s = 1 if leg.endswith("L") else -1; f = tip - LEGS[leg][1]; f = V(f[0], 0, f[2]); f /= np.linalg.norm(f); r = V(-f[2], 0, f[0]) * (1 if f[0]*s > 0 and True else -1); r = r if r[2] > 0 else -r; out = []
    for k, (q, l) in enumerate([(0.66,0.215),(0.30,0.275),(0.03,0.265),(-0.25,0.225),(-0.55,0.180)]):
        d = f*np.cos(q)+r*np.sin(q); b = tip + r*(2-k)*0.023 - f*0.012 + V(0,0.042,0); m = b + d*l*0.46; m[1] = 0.062 if k else 0.048; e = b + d*l; e[1] = 0.012; out.append([b, m, e])
    return out
