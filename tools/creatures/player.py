"""The dreamer: the player's own body. Rigged, for first-person legs and shadow now and mirrors later.

A realistically proportioned adult, 1.74 m, dressed for 3 AM: a charcoal T-shirt, navy plaid pyjama
trousers, bare feet. Bald, and faceless: the dreamer has forgotten what they looked like. Built from a stick skeleton through the Skin modifier, subdivided, given cloth
creases and decimated; skinned to a simple armature with weights computed from bone distance (only
between a bone and its parent or child, so nothing leaks between limbs). Rest pose: A-pose (arms 50
degrees from vertical) so the hands are well clear of the hips.

Rig contract with scripts/player/body.gd (keep in sync):
  bones hips, spine, chest, neck, head, upperarm.L/R, forearm.L/R, hand.L/R, thigh.L/R, shin.L/R, foot.L/R
  (.L = the character's left = Godot -X); feet on y = 0; facing Godot -Z (Blender +Y).
Three meshes so the game can hide some parts from its own first-person camera:
  PlayerBody (torso, legs, feet), PlayerArms (arms, hands), PlayerHead (neck, head, hair).
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector

from dp import geo, scene, tex

ARM_DEG = 50.0


STALKER = False   # set by build_stalker(): the Backrooms entity shares this rig with a different body
SHADOW = False    # set by build_shadow(): BLACKOUT's shadow people - the stalker's frame, broken differently


def _skeleton():
    pts = {}
    edges = []
    zs = 1.5 if STALKER else 1.0          # the stalker: 2.6 m, starved thin
    rs = 0.84 if STALKER else 1.0

    def p(n, xyz, r):
        x, y, z = xyz
        pts[n] = (Vector((x, y, z * zs)), r * rs)

    def _un(v):
        return Vector((v.x, v.y, v.z / zs))

    p("pelvis", (0, 0.0, 0.97), 0.135 if not STALKER else 0.11)
    p("waist", (0, 0.005 if not STALKER else -0.02, 1.12), 0.12 if not STALKER else 0.085)   # (its belly caved in)
    p("chest", (0, 0.015, 1.31), 0.15)
    if STALKER:
        p("upper", (0, 0.0, 1.45), 0.13)
        p("neck", (0, 0.01, 1.54), 0.052)
    else:      # the dreamer: shoulders down, a proper neck under the head
        p("upper", (0, -0.005, 1.405), 0.112)
        p("neckb", (0, 0.0, 1.48), 0.056)
        p("neck", (0, 0.005, 1.6), 0.052)
    p("head", (0, 0.02, 1.63), 0.105)
    p("crown", (0, -0.005, 1.715), 0.092)
    p("chin", (0, 0.07, 1.575) if not STALKER else (0, 0.075, 1.555), 0.05 if not STALKER else 0.042)   # (a long slack jaw)
    if STALKER:
        chain = (("pelvis", "waist"), ("waist", "chest"), ("chest", "upper"), ("upper", "neck"), ("neck", "head"),
                 ("head", "crown"), ("head", "chin"))
    else:      # (the head itself is built separately, by _head)
        chain = (("pelvis", "waist"), ("waist", "chest"), ("chest", "upper"), ("upper", "neckb"), ("neckb", "neck"))
    for a, b in chain:
        edges.append((a, b))
    a = math.radians(ARM_DEG)
    for side, s in ((-1, "L"), (1, "R")):
        sh = Vector((side * 0.195, 0.0, 1.455 if STALKER else 1.425))
        d = Vector((math.sin(a) * side, 0.0, -math.cos(a)))
        arm = 1.8 if STALKER else 1.0
        knob = 1.55 if STALKER else 1.0       # its joints: knuckles of bone on sticks
        sh = Vector((sh.x, sh.y, sh.z * zs)) / zs
        p("sh" + s, sh, 0.064 * (1.2 if STALKER else 1.0))
        p("elb" + s, sh + d * 0.29 * arm, 0.046 * knob)
        p("wri" + s, sh + d * 0.55 * arm, 0.032 * knob)
        p("pal" + s, sh + d * 0.62 * arm, 0.036 * (1.35 if STALKER else 1.0))
        for a2, b2 in (("upper", "sh" + s), ("sh" + s, "elb" + s), ("elb" + s, "wri" + s), ("wri" + s, "pal" + s)):
            edges.append((a2, b2))
        fwd = Vector((0, 1, 0))
        for f in range(4):
            spread = (f - 1.5) * (0.019 if not STALKER else 0.034)
            ln = (0.075, 0.085, 0.08, 0.065)[f] * (2.7 if STALKER else 1.0)
            base = _un(pts["pal" + s][0]) + fwd * spread
            k1, k2 = f"k{f}{s}", f"t{f}{s}"
            p(k1, base + d * 0.03, 0.0115 * (1.15 if STALKER else 1.0))
            p(k2, base + d * (0.03 + ln), 0.009 * (1.1 if STALKER else 1.0))
            edges.append(("pal" + s, k1))
            edges.append((k1, k2))
        base = _un(pts["pal" + s][0])
        p("th1" + s, base + fwd * 0.035 + d * -0.01, 0.012)
        p("th2" + s, base + fwd * 0.07 + d * 0.03, 0.009)
        edges.append(("pal" + s, "th1" + s))
        edges.append(("th1" + s, "th2" + s))
        p("hip" + s, (side * 0.1, 0.0, 0.91), 0.085)
        p("knee" + s, (side * 0.1, 0.012, 0.5), 0.056 * (1.45 if STALKER else 1.0))
        p("ank" + s, (side * 0.1, -0.01, 0.085), 0.04)
        p("heel" + s, (side * 0.1, -0.045, 0.035), 0.035)
        p("ball" + s, (side * 0.105, 0.13, 0.025), 0.038)
        p("toe" + s, (side * 0.108, 0.19, 0.022), 0.03)
        for a2, b2 in (("pelvis", "hip" + s), ("hip" + s, "knee" + s), ("knee" + s, "ank" + s), ("ank" + s, "heel" + s),
                       ("ank" + s, "ball" + s), ("ball" + s, "toe" + s)):
            edges.append((a2, b2))
    if SHADOW:
        _deform_shadow(pts)
    return pts, edges


def _deform_shadow(pts):
    """A shadow person: hunched over, head lolling, one arm dragging past its ankle and the other a withered
    stump of a reach, one knee bent the wrong way. (The rig is built from these points, so the rest pose is
    the deformity: animation bends it further.)"""
    def mv(n, d):
        c, r = pts[n]
        pts[n] = (c + Vector(d), r)
    for side, f in (("L", 1.3), ("R", 0.72)):
        sh = pts["sh" + side][0]
        for n in list(pts):
            if n in ("elb" + side, "wri" + side, "pal" + side, "th1" + side, "th2" + side) or \
                    (n[0] in "kt" and n[-1] == side and n[1:-1].isdigit()):
                c, r = pts[n]
                pts[n] = (sh + (c - sh) * f, r * (0.9 if side == "L" else 1.15))
    # the hunch: everything above the waist pushed forward and down, more the higher it is
    zw = pts["waist"][0].z
    zt = pts["crown"][0].z
    for n in list(pts):
        c, r = pts[n]
        if c.z > zw and not n.startswith(("hip", "knee", "ank", "heel", "ball", "toe")):
            f = (c.z - zw) / (zt - zw)
            pts[n] = (c + Vector((0, 0.24 * f * f, -0.16 * f * f)), r)
    # the head lolls over to its left, the crown further than the chin
    for n, dx in (("head", 0.05), ("crown", 0.11), ("chin", 0.03), ("neck", 0.015)):
        mv(n, (dx, 0, 0))
    # knees: the left too far forward, the right bent backwards
    mv("kneeL", (0, 0.09, 0))
    mv("kneeR", (0, -0.1, 0))
    # thinner everywhere, joints knotted
    for n in list(pts):
        c, r = pts[n]
        k = 1.35 if n.startswith(("elb", "knee", "wri")) else 0.92
        pts[n] = (c, r * k)


def build_shadow(out_path):
    """BLACKOUT's shadow people: matte black, as if cut out of the dark itself, with two red points of eyes."""
    global STALKER, SHADOW
    STALKER = True
    SHADOW = True
    try:
        build(out_path, stalker=True)
    finally:
        STALKER = False
        SHADOW = False


def _bones(pts):
    P = lambda n: tuple(pts[n][0])  # noqa: E731
    b = [
        ("hips", P("pelvis"), P("waist"), None),
        ("spine", P("waist"), P("chest"), "hips"),
        ("chest", P("chest"), P("upper"), "spine"),
        ("neck", P("upper"), P("neck"), "chest"),
        ("head", P("neck"), P("crown"), "neck"),
    ]
    for s in ("L", "R"):
        b += [
            ("upperarm." + s, P("sh" + s), P("elb" + s), "chest"),
            ("forearm." + s, P("elb" + s), P("wri" + s), "upperarm." + s),
            ("hand." + s, P("wri" + s), tuple(pts["pal" + s][0] + (pts["pal" + s][0] - pts["wri" + s][0]) * 2.0), "forearm." + s),
            ("thigh." + s, P("hip" + s), P("knee" + s), "hips"),
            ("shin." + s, P("knee" + s), P("ank" + s), "thigh." + s),
            ("foot." + s, P("ank" + s), P("toe" + s), "shin." + s),
        ]
    return b


def _seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length, t


def _textures():
    W = H = 256
    T = {}
    n1 = tex.fbm(W, H, 8, 8, 21)
    n2 = tex.fbm(W, H, 32, 32, 22, 2)
    # skin: warm, slightly uneven
    skin = np.stack([0.80 + 0.04 * n1, 0.62 + 0.04 * n1, 0.52 + 0.04 * n1], axis=-1) * (0.96 + 0.06 * n2[..., None])
    T["skin"] = tex.to_image("player_skin", skin)
    T["skin_n"] = tex.to_image("player_skin_n", tex.normal_from_height(n2 * 0.3, 1.0), non_color=True)
    # shirt: charcoal jersey knit
    knit = (np.sin(np.arange(W) * math.tau / 4)[None, :] * 0.5 + 0.5) * (np.sin(np.arange(H) * math.tau / 6)[:, None] * 0.25 + 0.75)
    shirt = np.stack([0.17, 0.18, 0.19], axis=0)[None, None, :] * (0.9 + 0.12 * knit[..., None]) * (0.92 + 0.12 * n1[..., None])
    T["shirt"] = tex.to_image("player_shirt", shirt)
    T["shirt_n"] = tex.to_image("player_shirt_n", tex.normal_from_height(knit * 0.15 + n1 * 0.4, 1.2), non_color=True)
    # pyjama trousers: navy plaid
    x = np.arange(W)[None, :] / W
    y = np.arange(H)[:, None] / H
    stripe = lambda c, w: (np.abs(((c * 4) % 1.0) - 0.5) < w).astype(float)  # noqa: E731
    plaid = 0.55 * stripe(x, 0.08) + 0.55 * stripe(y, 0.08) + 0.25 * stripe(x * 2 + 0.25, 0.03) + 0.25 * stripe(y * 2 + 0.25, 0.03)
    base = np.array([0.11, 0.14, 0.27])
    pants = base[None, None, :] * (1.0 + 0.45 * np.clip(plaid, 0, 1.2)[..., None]) * (0.92 + 0.12 * n1[..., None])
    pants[..., 0] += 0.06 * stripe(x * 2 + 0.25, 0.015)   # a thin red line
    T["pants"] = tex.to_image("player_pants", pants)
    T["pants_n"] = tex.to_image("player_pants_n", tex.normal_from_height(n1 * 0.5 + plaid * 0.05, 1.2), non_color=True)
    # hair: dark brown strands
    strands = tex.fbm(W, H, 64, 4, 23, 3)
    hair = np.stack([0.09, 0.06, 0.045], axis=0)[None, None, :] * (0.7 + 0.6 * strands[..., None])
    T["hair"] = tex.to_image("player_hair", hair)
    T["hair_n"] = tex.to_image("player_hair_n", tex.normal_from_height(strands, 2.0), non_color=True)
    return T


def build_stalker(out_path):
    """THE BACKROOMS' entity: the same rig, a body that is wrong - too tall, too thin, arms past the
    knees, fingers twice as long, a small head. Grey-white skin with dark veins. No clothes, no face."""
    global STALKER
    STALKER = True
    try:
        build(out_path, stalker=True)
    finally:
        STALKER = False


# ------------------------------------------------------------------ the dreamer, made real

def _gauss2(x, z, cx, cz, sx, sz):
    return math.exp(-((x - cx) / sx) ** 2 - ((z - cz) / sz) ** 2)


def _smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


HAIR_BACK = (-0.08, 1.585)    # the hairline: low at the nape, high on the forehead (a plane between)
HAIR_FRONT = (0.12, 1.688)


def _hairline(y):
    (y0, z0), (y1, z1) = HAIR_BACK, HAIR_FRONT
    return z0 + (z1 - z0) * (y - y0) / (y1 - y0)


def _neckline(y):
    return 1.468 - 0.3 * y       # a crew neck: lower at the front


def _nearest_bone(co, seg):
    best = None
    for name, (h, t, _) in seg.items():
        d, f = _seg_dist(co, h, t)
        if best is None or d < best[0]:
            best = (d, name, f)
    return best[1], best[2]


def _player_region_mat(c, bone, f):
    """Which cloth a face of the dreamer is: a T-shirt with a crew neck and short sleeves, pyjama trousers, bare
    feet, hair, brows, lips."""
    if bone == "head":
        if c.z > _hairline(c.y):
            return "hair"
        if c.y > 0.08:
            fx, fz = abs(c.x), c.z
            if 0.014 < fx < 0.056 and 1.658 < fz < 1.668 - 0.12 * (fx - 0.035) ** 2 * 40:
                return "brow"
            if fx < 0.02 and 1.5765 < fz < 1.5945:
                return "lip"
        return "skin"
    if bone in ("forearm.L", "forearm.R", "hand.L", "hand.R", "foot.L", "foot.R"):
        return "skin"
    if bone.startswith("upperarm"):
        return "shirt" if f < 0.5 else "skin"
    if bone.startswith(("thigh", "shin")):
        return "skin" if c.z < 0.1 else ("shirt" if c.z > 0.93 else "pants")
    if c.z > _neckline(c.y) and math.hypot(c.x, c.y - 0.005) < 0.07:
        return "skin"
    return "shirt" if c.z > 0.93 else "pants"


def _sculpt_player(bm, pts, seg):
    """Muscle, bone and a face on the Skin-modifier body; cloth standing off it; hair with volume. Then cut clean
    seams where the cloth ends, so no edge is a staircase."""
    hc = pts["head"][0]
    # seams: the shirt's hem, its neck, its sleeves, the trouser cuffs, the hairline
    a = math.radians(ARM_DEG)
    planes = [((0, 0, 0.93), (0, 0, 1)), ((0, 0, 0.1), (0, 0, 1)), ((0, 0, _neckline(0)), (0, 0.3, 1))]
    for s in ("L", "R"):
        h, t, _ = seg["upperarm." + s]
        planes.append((tuple(h + (t - h) * 0.5), tuple((t - h).normalized())))
    for co, no in planes:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(co), plane_no=Vector(no).normalized(), dist=0.0005)
    bm.normal_update()
    vinfo = {}
    for v in bm.verts:
        vinfo[v] = _nearest_bone(v.co, seg)
    # each face's cloth, and so each vertex's: a vertex of any cloth face stands off with the cloth
    fmat = {}
    for f in bm.faces:
        c = f.calc_center_median()
        counts = {}
        for v in f.verts:
            counts[vinfo[v][0]] = counts.get(vinfo[v][0], 0) + 1
        b = max(counts, key=counts.get)
        fmat[f] = _player_region_mat(c, b, _seg_dist(c, seg[b][0], seg[b][1])[1])
    STAND = {"shirt": 0.007, "pants": 0.009, "hair": 0.0}
    disp = {}
    for v in bm.verts:
        co, n = v.co, v.normal
        bone, t = vinfo[v]
        side = 1.0 if co.x >= 0 else -1.0
        h, tt, _ = seg[bone]
        axis_pt = h + (tt - h) * t
        rd = (co - axis_pt)
        rd = rd.normalized() if rd.length > 1e-6 else n
        d = 0.0012 * geo.fbm(co * 22.0, 2)
        if bone.startswith("thigh"):
            d += 0.012 * max(0.0, rd.y) * math.sin(math.pi * min(1.0, t * 1.1))         # quads
            d += 0.008 * max(0.0, rd.x * side) * (1 - t)                                 # the outer sweep
            d -= 0.005 * max(0.0, -rd.x * side) * t
            d += 0.006 * max(0.0, rd.y) * math.exp(-((t - 0.97) / 0.06) ** 2)            # kneecap
            d += 0.004 * max(0.0, -rd.y) * math.exp(-((t - 0.9) / 0.08) ** 2)
        elif bone.startswith("shin"):
            d += 0.02 * max(0.0, -rd.y) ** 1.3 * math.exp(-((t - 0.3) / 0.17) ** 2)       # the calf
            d += 0.006 * abs(rd.x) * math.exp(-((t - 0.3) / 0.2) ** 2)
            d -= 0.004 * _smooth(0.75, 0.95, t)                                           # slim at the ankle
            d += 0.003 * max(0.0, rd.y) * (1 - abs(rd.x)) * (1 - t)                        # the shinbone
        elif bone.startswith("upperarm"):
            out = Vector((math.cos(a) * side, 0, math.sin(a)))
            d += 0.011 * math.exp(-((t - 0.12) / 0.13) ** 2) * (0.4 + 0.6 * max(0.0, rd.dot(out)))   # deltoid
            d += 0.009 * max(0.0, rd.y) * math.exp(-((t - 0.55) / 0.2) ** 2)                       # biceps
            d += 0.008 * max(0.0, -rd.y) * math.exp(-((t - 0.4) / 0.22) ** 2)                      # triceps
        elif bone.startswith("forearm"):
            d += 0.008 * math.exp(-((t - 0.22) / 0.2) ** 2)                               # the forearm's bulk near the elbow
            d -= 0.003 * _smooth(0.7, 1.0, t) * abs(rd.y)                                 # a flatter wrist
        elif bone in ("hips", "spine", "chest", "neck"):
            ax = abs(co.x)
            front, back = max(0.0, n.y), max(0.0, -n.y)
            d += 0.013 * _gauss2(ax, co.z, 0.075, 1.335, 0.05, 0.05) * front              # pectorals
            d -= 0.004 * _gauss2(ax, co.z, 0.075, 1.29, 0.05, 0.012) * front              # their lower edge
            d += 0.008 * _gauss2(ax, co.z, 0.08, 1.37, 0.04, 0.06) * back                 # shoulder blades
            d -= 0.006 * math.exp(-(co.x / 0.016) ** 2) * back * _smooth(1.0, 1.1, co.z)  # the spine's groove
            d += 0.024 * _gauss2(ax, co.z, 0.065, 0.885, 0.055, 0.06) * back              # seat
            d += 0.004 * _gauss2(ax, co.z, 0.0, 1.07, 0.07, 0.05) * front                 # a little belly
            d += 0.005 * _gauss2(ax, co.z, 0.08, 1.445, 0.07, 0.008) * front              # collarbones
        cloth = max((STAND.get(fmat[f], 0.0) for f in v.link_faces), default=0.0)
        if cloth:
            d += cloth + 0.003 * geo.fbm(co * 9.0 + Vector((3, 1, 2)), 2)              # loose, creased
            if bone.startswith(("thigh", "shin")):
                d += 0.004 * math.sin(co.z * 70.0 + geo.fbm(co * 4.0, 2) * 3.0) * (0.5 + 0.5 * math.cos((co.z - 0.5) * 6))
            if abs(co.z - 0.93) < 0.012 or abs(co.z - 0.1) < 0.01:
                d += 0.002                                                                # hems
        disp[v] = d
    for v, d in disp.items():
        v.co = v.co + v.normal * d
    bm.faces.index_update()
    return {f.index: m for f, m in fmat.items()}


def _ball(mb, c, r, fwd, w, mat_of, rings=8, sides=12):
    """A sphere with its poles along fwd; mat_of(angle from fwd) picks each band's material."""
    fwd = fwd.normalized()
    u = fwd.cross(Vector((0, 0, 1))).normalized()
    v = u.cross(fwd)
    top = mb.add_vert(c + fwd * r, w)
    bot = mb.add_vert(c - fwd * r, w)
    rows = []
    for i in range(1, rings):
        th = math.pi * i / rings
        rows.append([mb.add_vert(c + (fwd * math.cos(th) + (u * math.cos(p) + v * math.sin(p)) * math.sin(th)) * r, w)
                     for p in (math.tau * k / sides for k in range(sides))])
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for k in range(sides):
        mb.add_face([top, rows[0][(k + 1) % sides], rows[0][k]], uv[:3], mat_of(0.5 * math.pi / rings), True)
        mb.add_face([bot, rows[-1][k], rows[-1][(k + 1) % sides]], uv[:3], mat_of(math.pi), True)
    for i in range(len(rows) - 1):
        th = math.pi * (i + 1.5) / rings
        for k in range(sides):
            mb.add_face([rows[i][k], rows[i][(k + 1) % sides], rows[i + 1][(k + 1) % sides], rows[i + 1][k]], uv, mat_of(th), True)


def _ellipsoid(mb, c, radii, basis, w, mat, rings=6, sides=10):
    ex, ey, ez = basis
    top = mb.add_vert(c + ez * radii[2], w)
    bot = mb.add_vert(c - ez * radii[2], w)
    rows = []
    for i in range(1, rings):
        th = math.pi * i / rings
        rows.append([mb.add_vert(c + ex * (math.sin(th) * math.cos(p) * radii[0]) + ey * (math.sin(th) * math.sin(p) * radii[1])
                                 + ez * (math.cos(th) * radii[2]), w) for p in (math.tau * k / sides for k in range(sides))])
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for k in range(sides):
        mb.add_face([top, rows[0][k], rows[0][(k + 1) % sides]], uv[:3], mat, True)
        mb.add_face([bot, rows[-1][(k + 1) % sides], rows[-1][k]], uv[:3], mat, True)
    for i in range(len(rows) - 1):
        for k in range(sides):
            mb.add_face([rows[i][k], rows[i + 1][k], rows[i + 1][(k + 1) % sides], rows[i][(k + 1) % sides]], uv, mat, True)


HEAD_C = Vector((0.0, 0.025, 1.636))
HEAD_R = (0.078, 0.1, 0.105)      # half width, depth, height: 15.5 x 20 x 21 cm


def _hair_z(x, y):
    """Where the hair starts: low at the nape, up over the ears, high on the forehead."""
    z = 1.56 + 0.13 * _smooth(-0.075, 0.105, y)
    z += 0.05 * math.exp(-((y - 0.0) / 0.035) ** 2) * _smooth(0.045, 0.07, abs(x))     # round the ear
    z += 0.012 * _smooth(0.07, 0.11, y) * _smooth(0.02, 0.06, abs(x))                  # the temples go back a bit
    return z


HEAD_FEATS = [   # x, z, sx, sz, out: no face - only what's under one, smoothed over. A forgotten face.
    (-0.032, 1.634, 0.02, 0.012, -0.004), (0.032, 1.634, 0.02, 0.012, -0.004),        # the faintest hollows
    (-0.032, 1.652, 0.026, 0.008, 0.0025), (0.032, 1.652, 0.026, 0.008, 0.0025),      # a brow, under the skin
    (0.0, 1.61, 0.012, 0.028, 0.0045),                                                 # where a nose would be
    (0.0, 1.534, 0.018, 0.012, 0.005),                                                 # chin
    (-0.05, 1.614, 0.02, 0.014, 0.004), (0.05, 1.614, 0.02, 0.014, 0.004),            # cheekbones
]


def _head(builders):
    """A head: skull and jaw shaped, bald, ears - and no face. On top of the neck."""
    from mathutils.bvhtree import BVHTree
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=72, v_segments=56, radius=1.0)
    hx, hy, hz = HEAD_R
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        x *= 1.0 - 0.3 * _smooth(-0.05, -1.0, z) ** 1.2                     # the jaw narrows to the chin
        x *= 1.0 - 0.06 * _smooth(0.3, 1.0, y) * (1 - _smooth(-0.9, -0.4, z))
        if y < 0:
            y *= 1.0 - 0.38 * _smooth(-0.15, -0.95, z)                      # the skull's back tucks in to the neck
        else:
            y = min(y, 0.55 + (y - 0.55) * 0.6) if y > 0.55 else y          # a flatter face
            y += 0.05 * _smooth(-0.6, -0.95, z) * _smooth(0.2, 0.6, y)      # the chin comes forward
        if z > 0.55:
            x *= 1.0 + 0.03 * _smooth(0.55, 0.9, z)
        v.co = HEAD_C + Vector((x * hx, y * hy, z * hz))
    bm.normal_update()
    disp = {}
    for v in bm.verts:
        co, n = v.co, v.normal
        d = 0.0006 * geo.fbm(co * 40.0, 2)
        if co.y > HEAD_C.y + 0.03 and n.y > 0.15:
            g = sum(amp * _gauss2(co.x, co.z, cx, cz, sx, sz) for cx, cz, sx, sz, amp in HEAD_FEATS)
            d += g * min(1.0, (n.y - 0.15) * 2.5)
        disp[v] = d
    for v, d in disp.items():
        v.co = v.co + v.normal * d
    bm.normal_update()
    bvh = BVHTree.FromBMesh(bm)
    mb = builders["PlayerHead"]
    w = [("head", 1.0)]
    ids = {}
    for v in bm.verts:
        ids[v] = mb.add_vert(v.co.copy(), w)
    for f in bm.faces:
        c = f.calc_center_median()
        mat = "skin"
        uvs = []
        for v in f.verts:
            r = v.co - HEAD_C
            uvs.append((math.atan2(r.x, r.y) / math.tau * 3.0, r.z * 6.0))
        mb.add_face([ids[v] for v in f.verts], uvs, mat, True)

    def surface(x, z):
        hit = bvh.ray_cast(Vector((x, 0.4, z)), Vector((0, -1, 0)))
        return hit[0] if hit[0] is not None else Vector((x, HEAD_C.y + hy, z))

    # ears
    for s in (-1, 1):
        sp = bvh.ray_cast(Vector((s * 0.3, 0.004, 1.622)), Vector((-s, 0, 0)))[0] or Vector((s * hx, 0.004, 1.622))
        c = sp + Vector((s * 0.004, -0.004, 0))
        ex = Vector((s * math.cos(0.3), -math.sin(0.3), 0)).normalized()
        ez = Vector((0, -0.28, 1)).normalized()
        ey = ez.cross(ex).normalized() * s
        _ellipsoid(mb, c, (0.0065, 0.019, 0.029), (ex, ey, ez), w, "skin", 8, 12)
        _ellipsoid(mb, c + ex * 0.0035 + ez * 0.003, (0.0035, 0.011, 0.018), (ex, ey, ez), w, "earin", 6, 10)
    bm.free()


def build(out_path, stalker=False):
    scene.reset()
    pts, edges = _skeleton()
    used = {n for e in edges for n in e}
    body = scene.skin_body("PlayerSkin", {k: v for k, v in pts.items() if k in used}, edges, "pelvis", flat=("chest", "upper", "pelvis", "waist"))
    bones = _bones(pts)
    seg = {name: (Vector(h), Vector(t), parent) for name, h, t, parent in bones}
    face_mats = None
    if not stalker:
        bm = bmesh.new()
        bm.from_mesh(body.data)
        bm.normal_update()
        face_mats = _sculpt_player(bm, pts, seg)
        bm.to_mesh(body.data)
        bm.free()
    hc, hr = pts["head"][0], pts["head"][1]
    if stalker:   # ribs, spine, sockets, a slit of a mouth; then lighter
        bm = bmesh.new()
        bm.from_mesh(body.data)
        bm.normal_update()
        zw, zu = pts["waist"][0].z, pts["upper"][0].z
        hc, hr = pts["head"][0], pts["head"][1]
        for v in bm.verts:
            co = v.co
            d = 0.002 * geo.fbm(co * 18.0, 2)
            if SHADOW:
                d += 0.007 * geo.fbm(co * 7.0, 3)                                  # not skin: a surface like smoke set hard
            if STALKER and not SHADOW:
                if zw < co.z < zu and abs(co.x) < 0.16 and co.y > -0.06:      # every rib, under skin like paper
                    f = (co.z - zw) / (zu - zw)
                    d += 0.009 * max(0.0, math.sin(f * math.pi * 10.0)) ** 2 * min(1.0, f * 3.0)
                if co.y < -0.02 and abs(co.x) < 0.035 and pts["pelvis"][0].z < co.z < zu:   # the spine, knuckle by knuckle
                    d += 0.008 * max(0.0, math.sin(co.z * 55.0))
                for ex in (-0.038, 0.038):                                        # the eye sockets: deep
                    e = Vector((ex, hc.y + hr * 0.85, hc.z + 0.01))
                    d -= 0.022 * math.exp(-((co - e).length / 0.022) ** 2)
                m = Vector((0, hc.y + hr * 0.8, hc.z - 0.07))                     # the mouth: a sunken dark slit
                dm = Vector((co.x - m.x, (co.y - m.y) * 0.5, (co.z - m.z) * 3.0)).length
                d -= 0.014 * math.exp(-(dm / 0.03) ** 2)
            if not STALKER and co.z < 0.95 and co.z > 0.1:   # trouser folds, mostly around the knees and ankles
                d += 0.004 * math.sin(co.z * 70.0 + geo.fbm(co * 4.0, 2) * 3.0) * (0.5 + 0.5 * math.cos((co.z - 0.5) * 6))
            v.co = co + v.normal * d
        bm.to_mesh(body.data)
        bm.free()
        dec = body.modifiers.new("Decimate", 'DECIMATE')
        dec.ratio = 0.55 if not STALKER else 0.85
        scene.apply_modifiers(body)

    adjacent = {name: {name} for name in seg}
    for name, (_, _, parent) in seg.items():
        if parent:
            adjacent[name].add(parent)
            adjacent[parent].add(name)

    # split into three meshes by region, weights from bone distance, materials by region
    T = _textures()
    if stalker:
        n = 256
        veins = np.clip(1 - np.abs(np.sin(tex.fbm(n, n, 6, 6, 41) * 30.0)) * 4, 0, 1)
        mott = tex.fbm(n, n, 8, 8, 42)
        lum = 0.62 + 0.12 * mott
        alb = np.stack([lum * 0.95, lum * 0.95, lum * 0.92], -1) * (1 - 0.35 * veins[..., None]) + np.array([0.05, 0.03, 0.06]) * veins[..., None]
        T["skin"] = tex.to_image("stalker_skin", alb)
        T["skin_n"] = tex.to_image("stalker_skin_n", tex.normal_from_height(mott * 0.5 - veins * 0.6, 2.0), non_color=True)
        T["shirt"], T["pants"], T["hair"] = T["skin"], T["skin"], T["skin"]
        T["shirt_n"], T["pants_n"], T["hair_n"] = T["skin_n"], T["skin_n"], T["skin_n"]
        # its hands and forearms: soaked, dried dark in the creases, fresh at the fingertips
        splat = np.clip((tex.fbm(n, n, 10, 10, 43) - 0.35) * 3.0, 0, 1)
        drip = np.clip(np.abs(np.sin(np.arange(n)[None, :] * 0.35 + tex.fbm(n, n, 4, 4, 44) * 6.0)) ** 8 * 1.5, 0, 1)
        mask = np.clip(splat + drip * 0.6, 0, 1)[..., None]
        blood = np.array([0.32, 0.02, 0.02]) * (0.6 + 0.6 * tex.fbm(n, n, 24, 24, 45)[..., None])
        T["blood"] = tex.to_image("stalker_blood", alb * (1 - mask) + blood * mask)
        if SHADOW:
            smoke = tex.fbm(n, n, 12, 12, 47)
            dark = np.stack([0.016 + 0.012 * smoke, 0.015 + 0.011 * smoke, 0.019 + 0.012 * smoke], -1)
            T["skin"] = T["shirt"] = T["pants"] = T["hair"] = T["blood"] = tex.to_image("shadow_skin", dark)
            T["skin_n"] = tex.to_image("shadow_skin_n", tex.normal_from_height(smoke, 2.5), non_color=True)
            T["shirt_n"] = T["pants_n"] = T["hair_n"] = T["skin_n"]
    M = {
        "skin": scene.material("player_skin", T["skin"], normal_tex=T["skin_n"], normal_strength=0.4, roughness=0.6),
        "shirt": scene.material("player_shirt", T["shirt"], normal_tex=T["shirt_n"], normal_strength=0.8, roughness=0.92),
        "pants": scene.material("player_pants", T["pants"], normal_tex=T["pants_n"], normal_strength=0.8, roughness=0.88),
        "hair": scene.material("player_hair", T["hair"], normal_tex=T["hair_n"], normal_strength=1.0, roughness=0.7),
    }
    if not stalker:
        M["lip"] = scene.material("player_lip", base_color=(0.62, 0.36, 0.33), roughness=0.45)
        M["brow"] = scene.material("player_brow", T["hair"], normal_tex=T["hair_n"], normal_strength=1.0, roughness=0.75)
        M["earin"] = scene.material("player_earin", base_color=(0.6, 0.42, 0.36), roughness=0.6)
        M["sclera"] = scene.material("player_sclera", base_color=(0.85, 0.83, 0.8), roughness=0.15)
        M["iris"] = scene.material("player_iris", base_color=(0.22, 0.13, 0.07), roughness=0.1)
        M["pupil"] = scene.material("player_pupil", base_color=(0.01, 0.01, 0.01), roughness=0.05)
    if stalker:
        M["blood"] = scene.material("stalker_blood", T["blood"], normal_tex=T["skin_n"], normal_strength=0.5, roughness=0.35)
        M["claw"] = scene.material("stalker_claw", base_color=(0.16, 0.03, 0.02), roughness=0.25)
        M["mouth"] = scene.material("stalker_mouth", base_color=(0.03, 0.005, 0.005), roughness=0.9)
        M["eye"] = scene.material("stalker_eye", base_color=(0.9, 0.9, 0.85), emission_color=(0.9, 0.95, 1.0), emission_strength=2.5, roughness=0.2)
        if SHADOW:
            for k in ("skin", "shirt", "pants", "hair", "blood"):
                M[k] = scene.material("shadow_skin", T["skin"], normal_tex=T["skin_n"], normal_strength=0.6, roughness=0.97)
            M["claw"] = scene.material("shadow_claw", base_color=(0.01, 0.01, 0.012), roughness=0.5)
            M["mouth"] = scene.material("shadow_mouth", base_color=(0.0, 0.0, 0.0), roughness=1.0)
            M["eye"] = scene.material("shadow_eye", base_color=(1.0, 0.05, 0.02), emission_color=(1.0, 0.04, 0.01), emission_strength=9.0, roughness=0.3)
    me = body.data
    verts = [v.co.copy() for v in me.vertices]
    vbone = []
    vweights = []
    for co in verts:
        ds = sorted((_seg_dist(co, h, t)[0], name) for name, (h, t, _) in seg.items())
        d1, b1 = ds[0]
        out = [(b1, 1.0 / (d1 ** 4 + 1e-7))]
        for d2, b2 in ds[1:4]:
            if b2 in adjacent[b1] and d2 < d1 * 1.8:
                out.append((b2, 1.0 / (d2 ** 4 + 1e-7)))
                break
        tot = sum(w for _, w in out)
        vweights.append([(b, w / tot) for b, w in out])
        vbone.append(b1)

    def region(bone):
        if bone in ("head", "neck"):
            return "PlayerHead"
        if bone.startswith(("upperarm", "forearm", "hand")):
            return "PlayerArms"
        return "PlayerBody"

    def mat_for(face_center, bone):
        z = face_center.z
        if stalker:
            if bone.startswith("hand"):
                return "blood"
            if bone.startswith("forearm"):
                h, t, _ = seg[bone]
                return "blood" if _seg_dist(face_center, h, t)[1] > 0.45 else "skin"
            if bone == "head":
                m = Vector((0, hc.y + hr * 0.8, hc.z - 0.07))
                if abs(face_center.x) < 0.03 and abs(face_center.z - m.z) < 0.012 and face_center.y > hc.y:
                    return "mouth"
            return "skin"
        if bone == "head":
            if z > 1.66 or (z > 1.6 and face_center.y < -0.01):
                return "hair"
            return "skin"
        if bone in ("neck", "forearm.L", "forearm.R", "hand.L", "hand.R", "foot.L", "foot.R"):
            return "skin"
        if bone.startswith("upperarm"):
            h, t, _ = seg[bone]
            return "shirt" if _seg_dist(face_center, h, t)[1] < 0.55 else "skin"
        if bone.startswith(("thigh", "shin")):
            return "skin" if z < 0.1 else "pants"
        return "shirt" if z > 0.93 else "pants"     # torso: a level hem at the waistband

    builders = {"PlayerBody": geo.MeshBuilder(), "PlayerArms": geo.MeshBuilder(), "PlayerHead": geo.MeshBuilder()}
    remap = {k: {} for k in builders}
    for poly in me.polygons:
        c = poly.center
        counts = {}
        for vi in poly.vertices:
            counts[vbone[vi]] = counts.get(vbone[vi], 0) + 1
        fb = max(counts, key=counts.get)
        reg = region(fb)
        mb = builders[reg]
        ids = []
        uvs = []
        h, t, _ = seg[fb]
        axis = (t - h).normalized()
        ref = Vector((0, 1, 0)) if abs(axis.y) < 0.9 else Vector((1, 0, 0))
        e1 = axis.cross(ref).normalized()
        e2 = axis.cross(e1)
        for vi in poly.vertices:
            if vi not in remap[reg]:
                remap[reg][vi] = mb.add_vert(verts[vi], vweights[vi])
            ids.append(remap[reg][vi])
            rel = verts[vi] - h
            ang = math.atan2(rel.dot(e2), rel.dot(e1))
            uvs.append((ang / math.tau * 2.0, rel.dot(axis) * 3.0))
        mb.add_face(ids, uvs, face_mats[poly.index] if face_mats else mat_for(c, fb), True)
    bpy.data.objects.remove(body)
    if stalker:
        for s in ("L", "R"):
            w = [("hand." + s, 1.0)]
            tips = [(f"k{f}{s}", f"t{f}{s}") for f in range(4)] + [("th1" + s, "th2" + s)]
            for k, t in tips:          # a claw past every fingertip: hooked, long, bloody
                a0, a1 = pts[k][0], pts[t][0]
                dv = (a1 - a0).normalized()
                side_v = dv.cross(Vector((0, 0, 1)))
                side_v = side_v.normalized() if side_v.length > 1e-4 else Vector((1, 0, 0))
                up_v = dv.cross(side_v).normalized()
                path = [a1 - dv * 0.01, a1 + dv * 0.035, a1 + dv * 0.07 + up_v * 0.012, a1 + dv * 0.095 + up_v * 0.03]
                rad = [0.008, 0.007, 0.004, 0.0008]
                mb = builders["PlayerArms"]
                rings = []
                for pc, rc in zip(path, rad):
                    rings.append([mb.add_vert(pc + (side_v * math.cos(a) + up_v * math.sin(a)) * rc, w) for a in [i * math.tau / 6 for i in range(6)]])
                for i in range(len(rings) - 1):
                    for j in range(6):
                        mb.add_face([rings[i][j], rings[i][(j + 1) % 6], rings[i + 1][(j + 1) % 6], rings[i + 1][j]], [(0, 0), (1, 0), (1, 1), (0, 1)], "claw", True)
                tip = mb.add_vert(path[-1] + dv * 0.006, w)
                for j in range(6):
                    mb.add_face([rings[-1][j], rings[-1][(j + 1) % 6], tip], [(0, 0), (1, 0), (0.5, 1)], "claw", True)
        for ex in (-0.038, 0.038):     # pale pinprick eyes, far back in the sockets (the shadow's: red, and nearer)
            er = 0.012 if SHADOW else 0.007
            c = Vector((ex * (1.1 if SHADOW else 1.0), hc.y + hr * (0.93 if SHADOW else 0.85) - 0.012, hc.z + 0.01 + (0.004 * (1 if ex > 0 else -1) if SHADOW else 0.0)))
            mb = builders["PlayerHead"]
            w = [("head", 1.0)]
            ring_n = 8
            top = mb.add_vert(c + Vector((0, 0, er)), w)
            bot = mb.add_vert(c - Vector((0, 0, er)), w)
            ring = [mb.add_vert(c + Vector((math.cos(a) * er, math.sin(a) * er * 0.6, 0)), w) for a in [i * math.tau / ring_n for i in range(ring_n)]]
            for j in range(ring_n):
                mb.add_face([top, ring[j], ring[(j + 1) % ring_n]], [(0, 0), (1, 0), (0.5, 1)], "eye", True)
                mb.add_face([bot, ring[(j + 1) % ring_n], ring[j]], [(0, 0), (1, 0), (0.5, 1)], "eye", True)

    if not stalker:
        _head(builders)
    arm = scene.armature("PlayerRig", bones)
    objs = [arm]
    tris = 0
    for name, mb in builders.items():
        o = mb.to_object(name, M, arm, recalc_normals=False)
        objs.append(o)
        tris += mb.tri_count()
    print(f"  player: {tris} triangles in {len(builders)} meshes, {len(bones)} bones")
    scene.export_glb(out_path, objs)
