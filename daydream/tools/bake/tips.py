"""Round things made of thin slices that meet in the middle: the middle of each slice is thinner than a dot of the light picture, and can come out black. This has the middle read its light from further out.
   python tools/bake/tips.py mall write        (after place.py; without "write" it only says where)"""
import sys, numpy as np; import packed
from PIL import Image
pl=sys.argv[1]; f="places/%s.real"%pl; a=bytearray(packed.read(f)); l,at=packed.split(bytes(a)); im=np.asarray(Image.open("places/%s_light.png"%pl)).astype(float); H,W=im.shape[:2]; tot=0
L=lambda uv: im[np.clip((uv[...,1]*H).astype(int),0,H-1),np.clip((uv[...,0]*W).astype(int),0,W-1),:3].mean(-1)
for m in l:
    if "boxes" in m: continue
    n,c=m["points"],m["corners"]; P=np.frombuffer(bytes(a[at:at+12*n]),"<f4").reshape(-1,3); o=at+48*n; U=np.frombuffer(bytes(a[o:o+8*n]),"<f4").reshape(-1,2).copy(); o2=o+8*n; T=np.frombuffer(bytes(a[o2:o2+4*c]),"<i4").reshape(-1,3)
    A,B,C=P[T[:,0]],P[T[:,1]],P[T[:,2]]; e=[np.linalg.norm(B-C,axis=1),np.linalg.norm(C-A,axis=1),np.linalg.norm(A-B,axis=1)]; E=np.stack(e,1); s=E.argmin(1); lo=E.min(1); hi=E.max(1); thin=(hi>0.6)&(lo<hi*0.35)&(lo>0.02); k=0
    key={}
    for t in np.where(thin)[0]: ap=T[t,s[t]]; key.setdefault(tuple(np.round(P[ap],2)),[]).append(t)
    for q,ts in key.items():
        if len(ts)<8: continue
        ap=np.array([T[t,s[t]] for t in ts]); rest=np.array([[T[t,(s[t]+1)%3],T[t,(s[t]+2)%3]] for t in ts]); mid=U[rest].mean(1); far=L(U[ap]*0.35+mid*0.65); tip=L(U[ap]*0.9+mid*0.1)
        if m["name"][0]=="d" and tip.mean()<far.mean()*0.75: print(m["name"],q,len(ts),"middle %.0f, out %.0f"%(tip.mean(),far.mean())); U[ap]=U[ap]*0.45+mid*0.55; k+=len(ts)
    if k: a[o:o+8*n]=U.astype("<f4").tobytes(); tot+=k
    at+=sum(packed.counts(m))
print(pl,tot,"fixed")
if tot and "write" in sys.argv: packed.write(f,bytes(a))
