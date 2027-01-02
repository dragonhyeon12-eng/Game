"""Gives it its movements, one at a time: python move.py <in.blend> act_<which>.blend <which>.  Then join.py puts them all in."""
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, time, numpy as np
from mathutils import Matrix, Vector, Quaternion
from joints import *; from rigmath import *
T0 = time.time(); bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); sc = bpy.context.scene; arm = bpy.data.objects["Crawler"]; PB = arm.pose.bones; TAU = 2*np.pi
B3 = lambda v: Vector((v[0], -v[2], v[1])); G3 = lambda v: np.array((v[0], v[2], -v[1])); meshes = [o for o in sc.objects if o.type == "MESH"]; hid = [setattr(o, "hide_viewport", True) for o in meshes]
REST = {b.name: b.bone.matrix_local.copy() for b in PB}; R3 = {n: m.to_3x3() for n, m in REST.items()}; arm.animation_data_create(); POLY = {}
sm = lambda x, a, b: float(smooth(np.float64(x), a, b))
def quat(n, *turns):          # turned about the game's axes, as if nothing under it had moved
    q = Quaternion()
    for ax, an in turns: q = Quaternion(B3(ax), an) @ q
    return (R3[n].inverted() @ q.to_matrix() @ R3[n]).to_quaternion()
X, Y, Z = (1,0,0), (0,1,0), (0,0,1)          # X: nods down; Y: turns to its left; Z: leans over to its right (its left side up)
def put(f, n, turns=(), loc=None):
    b = PB[n]; q = quat(n, *turns)
    if b.name in POLY and POLY[b.name].dot(q) < 0: q.negate()
    POLY[b.name] = q; b.rotation_quaternion = q; b.keyframe_insert("rotation_quaternion", frame=f)
    if loc is not None: b.location = R3[n].inverted() @ B3(loc); b.keyframe_insert("location", frame=f)
GROUP = {"A_L":0.0,"B_R":0.06,"C_L":0.53,"D_R":0.47,"A_R":0.50,"B_L":0.55,"C_R":0.03,"D_L":0.98}; LIFT = {"A_L":0.50,"A_R":0.46,"B_L":0.13,"B_R":0.09,"C_L":0.34,"C_R":0.24,"D_L":0.16,"D_R":0.32}
def hands(f, n, curl, fan=0.0):
    s = 1 if n.endswith("L") else -1; w, t = LEGS[n][3], LEGS[n][4]; d = t-w; d = V(d[0],0,d[2]); d /= np.linalg.norm(d); ax = (-d[2]*-1, 0, -d[0])          # the line across its palm
    for k in range(5):
        c = curl[k] if np.ndim(curl) else curl; put(f, f"finger{k+1}a_{n}", [(ax, -c*0.55), (Y, s*fan*(k-2)*0.12)]); put(f, f"finger{k+1}b_{n}", [(ax, c*0.75)]); put(f, f"finger{k+1}c_{n}", [(ax, c*0.60)])
def arms_(f, t, a=1.0):          # the little ones never stop
    for n, s, p in (("E_L",1,0.0),("E_R",-1,0.37)): put(f, "femur_"+n, [(X, 0.10*a*np.sin(TAU*(t+p))), (Z, s*0.08*a*np.sin(TAU*(2*t+p)))]); put(f, "tibia_"+n, [(X, 0.18*a*np.sin(TAU*(2*t+p+0.2)))]); put(f, "foot_"+n, [(X, 0.30*a*np.sin(TAU*(3*t+p)))])
def neck(f, pitch, yaw, roll, head=(0,0,0), jaw=0.0):          # spread along it; the head says for itself which way it looks
    for i in range(6): k = (0.9,1.1,1.1,1.0,0.9,1.0)[i]/6; put(f, f"neck{i+1}", [(X, (pitch[i] if np.ndim(pitch) else pitch*k)), (Y, yaw*k), (Z, roll*k)])
    p = sum(pitch) if np.ndim(pitch) else pitch; put(f, "head", [(X, head[0]-p), (Y, head[1]-yaw), (Z, head[2]-roll)]); put(f, "jaw", [(X, jaw)])
def still(f, skip=()):
    for n in LEGS:
        if n not in skip: put(f, "ik_"+n, loc=(0,0,0))

def walk(f, t, S=1.05, duty=0.64):
    w = lambda k, p=0.0: np.sin(TAU*(k*t+p))
    put(f, "root", [(Z, 0.035*w(1,0.10)), (Y, 0.030*w(1,0.35)), (X, 0.018*w(2,0.1))], (0.045*w(1,0.05), -0.085+0.030*w(2,0.30), 0.030*w(2,0.0)))
    for i, k in ((1,0.030),(2,-0.040),(3,-0.045)): put(f, f"spine{i}", [(Y, k*w(1,0.30)), (Z, 0.6*k*w(1,0.1)), (X, 0.012*w(2,0.15*i))])
    put(f, "pelvis", [(Y, 0.05*w(1,0.1)), (X, 0.03*w(2,0.2))])
    for n, j in LEGS.items():
        p = (t-GROUP[n])%1.0; front = n[0] == "A"; L = LIFT[n]; st = S*(1.12 if front else 1.0)
        if p < duty: z = st*(0.5-p/duty); y = 0.0; u = 0.0
        else: u = (p-duty)/(1-duty); e = sm(u,0.0,0.86); z = st*(-0.5+e); y = L*np.sin(np.pi*min(u*1.02,1.0)**(0.80 if front else 1.0))**(0.8)*(1-sm(u,0.84,1.0)*0.55)
        out = (1 if j[4][0] > 0 else -1)*0.10*np.sin(np.pi*u); turns = [(X, (0.55 if front else 0.22)*np.sin(np.pi*min(u*1.25,1))-(0.42*sm(u,0.55,0.85)*(1-sm(u,0.93,1.0)) if front else 0))] if u > 0 else []; put(f, "ik_"+n, turns, (out, y if u < 1 else 0, z))
        if front: c = [0.95*np.sin(np.pi*min(max(u*1.25-0.05*k,0),1)) if u > 0 else -0.10*np.exp(-p/0.03) for k in range(5)]; hands(f, n, c, 1.6*sm(u,0.6,0.9)*(1-sm(u,0.97,1.0)))
    arms_(f, t); neck(f, 0.10+0.05*w(2,0.25), 0.10*w(1,0.60), -0.05*w(1,0.1), (0.02*w(2,0.4)+0.012*w(7), 0.07*w(1,0.72)+0.015*w(9), 0.16+0.05*w(1,0.85)+0.012*w(11)), 0.05*w(2,0.5)-0.05)
def idle(f, t):
    w = lambda k, p=0.0: np.sin(TAU*(k*t+p)); br = w(3)*0.5+0.5
    put(f, "root", [(Z, 0.014*w(1)), (X, 0.010*w(3,0.1))], (0.03*w(1,0.2), -0.05-0.03*br, 0.015*w(2)))
    for i in (1,2,3): put(f, f"spine{i}", [(X, -0.022*br), (Y, 0.018*w(1,0.1*i))])
    put(f, "pelvis", [(X, 0.03*w(3,0.3))]); still(f)
    snap = sm(t,0.300,0.318)-sm(t,0.62,0.645); tw = np.exp(-((t-0.318)/0.012)**2)*0.10-np.exp(-((t-0.645)/0.014)**2)*0.08+np.exp(-((t-0.47)/0.006)**2)*0.10          # it looks; it looks again
    neck(f, 0.10+0.06*w(1,0.2)+0.12*snap, -0.15+0.62*snap+0.05*w(1), 0.10*snap, (0.10*snap+tw+0.010*w(13), -0.25+1.02*snap+0.012*w(17), 0.10+0.52*snap+tw*0.8), -0.16+0.10*br-0.24*sm(t,0.66,0.80)*(1-sm(t,0.90,1.0)))
    for n, o in (("A_L",0.0),("A_R",0.42)): hands(f, n, [0.55*max(0,np.sin(TAU*((t*4+o-0.07*k)%1.0)))**6*(1 if (t*4+o)%4 < 2 else 0.25) for k in range(5)])          # drumming its fingers
    arms_(f, t, 1.3)
def lunge(f, t):          # back, and then at you
    a = sm(t,0.02,0.34)-sm(t,0.40,0.47); g = sm(t,0.40,0.475)*(1-sm(t,0.66,0.97)); shake = g*np.sin(TAU*t*16)*0.035*(1-sm(t,0.55,0.75)); rear = sm(t,0.10,0.34)*(1-sm(t,0.72,0.96))
    put(f, "root", [(X, -0.20*a+0.10*g), (Z, 0.03*a+shake*0.4)], (0, -0.06-0.16*a+0.02*g, -0.36*a+0.62*g))
    for i in (1,2,3): put(f, f"spine{i}", [(X, -0.07*a-0.03*g)])
    put(f, "pelvis", [(X, 0.10*a)]); still(f, ("A_L","A_R"))
    for n, s, l in (("A_L",1,0.0),("A_R",-1,0.02)):
        u = sm(t-l,0.10,0.34)*(1-sm(t-l,0.74,0.95)); h = sm(t-l,0.41,0.49)*(1-sm(t-l,0.72,0.90)); put(f, "ik_"+n, [(X, -0.95*u+0.10*h)], (s*(0.30*u-0.34*h), 1.25*u-0.10*h, -0.10*u+0.72*h)); hands(f, n, 0.15*u-0.35*rear+0.85*sm(t-l,0.47,0.56)*(1-sm(t-l,0.72,0.9)), 2.2*u)
    coil = np.array((-0.10,-0.30,-0.34,-0.10,0.38,0.42)); out = np.array((0.42,0.34,0.20,-0.10,-0.36,-0.42)); p = coil*a+out*g+0.10/6*(1-a-g); neck(f, list(p), 0.05*a, shake, (-0.10*a-0.20*g+shake, shake*1.5, 0.34*a-0.12*g+shake), 0.20*a+0.34*sm(t,0.38,0.45)*(1-sm(t,0.515,0.545))-0.60*sm(t,0.515,0.545)*(1-sm(t,0.70,0.95))+shake); arms_(f, t, 1+2*g)

def drag(act, n, speed, loop=True):
    """The ropes: points on a line that fall, lie on the floor and get pulled along behind."""
    tie = {k: ROPES[k][0] for k in ROPES}; where = {k: [] for k in ROPES}; turn = {k: [] for k in ROPES}; HP, HD = [], []; H0 = head_to((0,0.66,-0.04))
    for f in range(n):
        sc.frame_set(f+1); e = arm.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m = e.pose.bones["head"].matrix @ REST["head"].inverted(); HP.append(G3(m @ B3(H0))); HD.append(m.to_3x3())
        for k in ROPES: m = e.pose.bones[tie[k]].matrix @ REST[tie[k]].inverted(); where[k].append(G3(m @ B3(ROPES[k][1]))); turn[k].append(m.to_3x3())
    # its hair hangs: a weight on a string, from the crown of its head
    p = HP[0]-V(0,0.45,0); o = p.copy(); out = []; sub = 10; dt = 1/30/sub
    for c in range(5 if loop else 2):
        for f in range(n):
            a0 = HP[f-1] if (f > 0 or (loop and c)) else HP[0]
            for s in range(sub if (loop or c) else 1): v = (p-o)*(0.985 if loop else 0.965)+V(0,0,-speed*dt)*0.015; o = p.copy(); p = p+v-V(0,9.8*dt*dt,0); a = a0+(HP[f]-a0)*(s+1)/sub if (loop or c) else HP[0]; h = unit_(p-a); h = unit_(V(h[0],0,h[2])*0.80/max(np.hypot(h[0],h[2]),1e-6)+V(0,-0.60,0)) if h[1] > -0.60 else h; p = a+h*0.45
            if c == (4 if loop else 1): out.append(unit_(p-HP[f]))
    for f in range(n):
        D = HD[f]; fw = G3(D @ B3((0,0,1))); yaw = np.arctan2(fw[0], fw[2]); Yw = Quaternion(B3((0,1,0)), yaw).to_matrix(); D2 = B3((0,-1,0)).rotation_difference(B3(out[f])).to_matrix() @ Yw; q = (R3["hair"].inverted() @ D.inverted() @ D2 @ R3["hair"]).to_quaternion(); q = -q if "hair" in POLY and POLY["hair"].dot(q) < 0 else q; POLY["hair"] = q; PB["hair"].rotation_quaternion = q; PB["hair"].keyframe_insert("rotation_quaternion", frame=f+1)
    for k in ROPES:
        rest = rope_rest(k); N_ = len(rest); seg = np.linalg.norm(np.diff(rest,axis=0),axis=1); p = rest.copy(); o = p.copy(); R_ = {"cable":0.021,"flex":0.034}.get(k,0.014); sub = 10; dt = 1/30/sub; out = []; cyc = (6 if speed > 0 else 3) if loop else 3; A = np.array(where[k])
        for c in range(cyc):
            for f in range(n):
                a0 = A[f-1] if (f > 0 or (loop and c)) else A[0]
                for s in range(sub):
                    v = (p-o)*0.992; o = p.copy(); p = p+v; p[:,1] -= 9.8*dt*dt; on = p[:,1] < R_+0.004; go = (p-o)[on]; want = V(0,0,-speed*dt); go[:,[0,2]] += (want-go)[:,[0,2]]*0.10; p[on] = o[on]+go; p[0] = a0+(A[f]-a0)*(s+1)/sub; p[:,1] = np.maximum(p[:,1], R_)
                    for _ in range(14):
                        d = np.diff(p,axis=0); l = np.linalg.norm(d,axis=1); g = ((l-seg)/np.maximum(l,1e-6)*0.5)[:,None]*d
                        for par in (0,1): i = np.arange(par,N_-1,2); dd = p[i+1]-p[i]; ll = np.linalg.norm(dd,axis=1); gg = ((ll-seg[i])/np.maximum(ll,1e-6))[:,None]*dd; h = np.where(i == 0, 0.0, 0.5)[:,None]; p[i] += gg*h; p[i+1] -= gg*(1-h)
                        p[1:-1] += ((p[:-2]+p[2:])/2-p[1:-1])*{"cable":0.0022,"flex":0.0032}.get(k,0.0003); p[:,1] = np.maximum(p[:,1], R_); p[0] = a0+(A[f]-a0)*(s+1)/sub
                if c == cyc-1: out.append(p.copy())
                if not loop and c < cyc-1: pass
        out = np.array(out); gap = np.linalg.norm(out[-1]-out[0],axis=1).max()
        if loop: nb = 12 if gap < 0.3 else 26; w = smooth(np.arange(nb), -1, nb); first = out[0]-(out[-1]-out[0])*0; d = out[0]-(out[-1]+(out[-1]-out[-2])); out[-nb:] += (w[:,None,None]*d)
        for f in range(n):
            D = turn[k][f].copy()
            for i in range(N_-1):
                b = f"{k}_{i+1:02d}"; d = B3(unit_(out[f][i+1]-out[f][i])); r0 = D @ B3(unit_(rest[i+1]-rest[i])); A_ = r0.rotation_difference(d).to_matrix(); D2 = A_ @ D; q = (R3[b].inverted() @ D.inverted() @ D2 @ R3[b]).to_quaternion(); q = -q if b in POLY and POLY[b].dot(q) < 0 else q; POLY[b] = q; PB[b].rotation_quaternion = q; PB[b].keyframe_insert("rotation_quaternion", frame=f+1); D = D2
            if loop and f == 0: first_ = None
        print("  ", k, "loop gap", round(float(gap),3), "floor", out[:,:,1].min().round(3), flush=True)
unit_ = lambda a: a/max(np.linalg.norm(a),1e-9)
for name, fn, n, speed, loop in (("crawl",walk,48,1.05/0.64/1.6,True),("wait",idle,150,0.0,True),("lunge",lunge,66,0.0,False)):
    if name != sys.argv[3]: continue
    act = bpy.data.actions.new(name); act.use_fake_user = True; arm.animation_data.action = act; POLY.clear()
    for f in range(n): fn(f+1, f/n if loop else f/(n-1))
    if len(act.slots): arm.animation_data.action_slot = act.slots[0]
    drag(act, n, speed, loop); act.use_frame_range = True; act.frame_start, act.frame_end = 1, n; act.use_cyclic = loop; print(name, n, "frames", round(time.time()-T0,1), flush=True)
bpy.data.libraries.write(sys.argv[2], {bpy.data.actions[sys.argv[3]]}, fake_user=True)
