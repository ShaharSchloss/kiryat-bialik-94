"""Head shapes for the game from the MakeHuman base mesh (CC0)."""
from mh import *
from scipy.spatial import cKDTree
V0,VT,F=load()
_ids=lambda g: np.unique([c[0] for f in F[g] for c in f])
UPT=_ids('helper-upper-teeth');LOT=_ids('helper-lower-teeth');TON=_ids('helper-tongue')
RACES=('caucasian','african','asian')
def person(gender,race,age,muscle='averagemuscle',weight='averageweight',mods={}):
    """race: weights; age: weights over child/young/old"""
    v=V0.copy()
    for a,wa in age.items():
        for r,wr in race.items():
            apply(v,f'macrodetails/{r}-{gender}-{a}',wa*wr)
        apply(v,f'macrodetails/universal-{gender}-{a}-{muscle}-{weight}',wa)
    for m,w in mods.items():
        d,n=m.split('/')
        if n.startswith('*'):
            for s in 'lr': apply(v,f'{d}/{s}{n[1:]}',w)
        else: apply(v,m,w)
    v[UPT]+=[0,-0.060,0.006]
    return v
def units(race,spec):
    d=np.zeros_like(V0)
    for u,w in spec.items():
        if '/' in u:
            for n in ([u.replace('*',s) for s in 'lr'] if '*' in u else [u]):
                i,t=target(n); d[i]+=t*w
            continue
        for r,wr in race.items():
            names=[u.replace('*',s) for s in ('left','right')] if '*' in u else [u]
            for n in names:
                i,t=target(f'expression/units/{r}/{n}'); d[i]+=t*w*wr
    # the tongue rides on the lower jaw
    d[TON]=d[LOT].mean(0)*[0,1,1]
    return d
SHAPES={
 'blink':{'eye-*-closure':1.0},
 'squint':{'eye-*-slit':0.8,'cheek/*-cheek-trans-up':.35},
 'smile':{'mouth-corner-puller':0.95,'eye-*-slit':0.22,'cheek/*-cheek-trans-up':.55,'cheek/*-cheek-volume-incr':.35,'nose-*-dilatation':.25},
 'grin':{'mouth-upward-retraction':0.70,'mouth-parling':0.35,'eye-*-slit':0.30,'nose-*-elevation':0.15,'cheek/*-cheek-trans-up':.35},
 'open':{'mouth-open':0.75},
 'round':{'mouth-protusion':0.45,'mouth-pursing':0.40},
 'brows_up':{'eyebrows-*-up':1.0,'eyebrows-*-inner-up':0.35,'eye-*-opened-up':0.55},
 'brows_in':{'eyebrows-*-inner-up':1.35,'eyebrows-*-down':.25,'eye-*-slit':.12},
 'brows_down':{'eyebrows-*-down':1.1,'eye-*-slit':0.40,'nose-compression':0.8,'nose-*-dilatation':.8,'nose-*-elevation':.18},
 'frown':{'mouth-depression':0.95,'mouth-elevation':.25},
 'press':{'mouth-compression':0.85},
}
MED={'caucasian':.75,'african':.15,'asian':.10}
YOUNG={'child':.30,'young':.70}
PEOPLE={
 'boy':dict(gender='male',race=MED,age={'child':.34,'young':.66},mods={'head/head-oval':.35,'nose/nose-scale-horiz-decr':.15,'cheek/*-cheek-volume-incr':.30,'mouth/mouth-scale-horiz-decr':.15,'eyes/*-eye-scale-incr':.18,'asym/asym-nose-1-l':.35,'asym/asym-mouth-1-r':.30,'asym/asym-brown-1-l':.4,'asym/asym-eye-2-r':.25,'asym/asym-jaw-1-l':.3}),
 'girl':dict(gender='female',race={'caucasian':.8,'african':.12,'asian':.08},age={'child':.30,'young':.70},mods={'head/head-oval':.45,'nose/nose-point-up':.25,'nose/nose-scale-vert-decr':.2,'cheek/*-cheek-volume-incr':.40,'eyes/*-eye-scale-incr':.30,'mouth/mouth-upperlip-volume-incr':.2,'mouth/mouth-lowerlip-volume-incr':.2,'asym/asym-mouth-2-l':.25,'asym/asym-brown-2-r':.4,'asym/asym-eye-1-l':.25,'asym/asym-nose-2-r':.2}),
 'man':dict(gender='male',race=MED,age={'young':.52,'old':.48},weight='maxweight',mods={'head/head-square':.35,'nose/nose-hump-incr':.45,'nose/nose-scale-horiz-incr':.25,'chin/chin-width-incr':.25,'eyes/*-eye-bag-incr':.35,'asym/asym-nose-3-l':.4,'asym/asym-mouth-1-l':.35,'asym/asym-eye-3-r':.3,'asym/asym-jaw-2-r':.4,'asym/asym-brown-1-r':.5}),
 'boy2':dict(gender='male',race={'caucasian':.32,'african':.63,'asian':.05},age={'child':.34,'young':.66},mods={'head/head-round':.35,'cheek/*-cheek-volume-incr':.35,'eyes/*-eye-scale-incr':.15,'asym/asym-nose-2-l':.3,'asym/asym-mouth-2-r':.3,'asym/asym-eye-4-l':.25,'asym/asym-brown-2-l':.4}),
 'woman':dict(gender='female',race={'caucasian':.75,'african':.2,'asian':.05},age={'young':.62,'old':.38},weight='maxweight',mods={'head/head-round':.3,'nose/nose-hump-incr':.4,'nose/nose-scale-depth-incr':.25,'nose/nose-scale-vert-incr':.1,'mouth/mouth-scale-horiz-incr':.2,'eyes/*-eye-scale-incr':.12,'asym/asym-mouth-1-l':.3,'asym/asym-eye-2-l':.3,'asym/asym-nose-1-r':.3,'asym/asym-jaw-1-r':.35}),
}
# --- which faces make the head
CUT=5.0
def in_head(f): return all(V0[c[0]][1]>CUT and abs(V0[c[0]][0])<0.95+0.0*V0[c[0]][1] or V0[c[0]][1]>6.25 for c in f) and all(abs(V0[c[0]][0])<1.4 for c in f)
body=[f for f in F['body'] if in_head(f)]
inner=np.array([VT[f[0][1]][1]<0.15 or VT[f[0][1]][1]>0 and VT[f[0][1]][0]<0.2 for f in body]) # mouth bag; eye sockets
bag=np.array([VT[f[0][1]][1]<0.15 for f in body])
sock=np.array([VT[f[0][1]][0]<0.2 for f in body])

# ---------------------------------------------------------------- topology
SKIN,EYE,TEETH,LASH,MOUTH=0,1,2,3,4
def bfs(seed,faces):
    adj={}
    for f in faces:
        q=f
        for a in range(len(q)):
            b=(a+1)%len(q); adj.setdefault(q[a],set()).add(q[b]); adj.setdefault(q[b],set()).add(q[a])
    ring={i:0 for i in seed}; front=list(seed); k=0
    while front:
        k+=1; nx=[]
        for a in front:
            for b in adj.get(a,()):
                if b not in ring: ring[b]=k; nx.append(b)
        front=nx
    return ring
skinf=[[c[0] for c in f] for f,i in zip(body,inner) if not i]
bagf=[[c[0] for c in f] for f,i in zip(body,bag) if i]
sockf=[[c[0] for c in f] for f,i in zip(body,sock) if i]
skinv=set(i for f in skinf for i in f)
lipring=bfs(skinv&set(i for f in bagf for i in f),skinf)
eyeseam=skinv&set(i for f in sockf for i in f)
eyering=bfs(eyeseam,skinf)
sockring=bfs(eyeseam,sockf)
sockf=[f for f in sockf if max(sockring[i] for i in f)<=2]

# the lips of the base mesh stand a little open: bring them together
def _roots():
    adj={}
    for f in skinf:
        for a in range(len(f)):
            b=(a+1)%len(f); adj.setdefault(f[a],set()).add(f[b]); adj.setdefault(f[b],set()).add(f[a])
    root={i:i for i,k in lipring.items() if k==0}
    for k in range(1,8):
        for i,r in list(lipring.items()):
            if r==k:
                c=[j for j in adj[i] if lipring[j]==k-1 and j in root]
                if c: root[i]=root[c[0]]
    return root
LIPROOT=_roots()
def close_lips(v):
    s=np.array([i for i,k in lipring.items() if k==0]); x=V0[s][:,0]; y0=V0[s][:,1]
    mid=np.interp(x,np.linspace(-.25,.25,21),[y0[np.argsort(np.abs(x-t))[:4]].mean() for t in np.linspace(-.25,.25,21)])
    up=y0>mid; d={}
    for i,u in zip(s,up):
        o=s[up!=u]; j=np.argsort(np.abs(V0[o][:,0]-V0[i][0]))[:2]; w=1/(1e-4+np.abs(V0[o[j]][:,0]-V0[i][0])); t=(v[o[j]]*w[:,None]).sum(0)/w.sum()
        g=(t[1]-v[i][1])*0.5+(-0.0012 if u else 0.0012); d[i]=(g,(t[2]-v[i][2])*0.5)
    out=v.copy()
    for i,r in LIPROOT.items():
        f=[1,1,.85,.6,.4,.2,.1,.05][lipring[i]]; out[i][1]+=d[r][0]*f; out[i][2]+=d[r][1]*f*(lipring[i]<2)
    return out
AVG=(person(**PEOPLE['boy'])+person(**PEOPLE['girl']))/2
EY=lambda v: v[np.unique([c[0] for f in F['helper-l-eye'] for c in f])].mean(0)

def deg_of(v):
    e=EY(v); p=v-np.array([0,0,e[2]-0.75])
    return np.degrees(np.arctan2(p[:,0],p[:,2]))
K=28.0
A180=np.arcsinh(180/K)
def uof(deg): return 0.5+0.5*np.arcsinh(np.asarray(deg)/K)/A180
YB,YT=None,None
def vof(v):
    e=EY(AVG)[1]
    lo,hi=e-1.95,e+1.22
    return 1-(v[:,1]-lo)/(hi-lo)
UVU=uof(deg_of(AVG)); UVV=vof(AVG)
DEG=deg_of(AVG)

def tri(f): return [(f[0],f[1],f[2])] if len(f)==3 or f[3]==f[0] else [(f[0],f[1],f[2]),(f[0],f[2],f[3])]

def layout():
    """Render vertices: (base index, u, v, part, group) shared by everybody."""
    key={}; src=[];uv=[];part=[];tris=[]
    def vert(i,u,v,p):
        k=(i,round(float(u),5),p)
        if k not in key: key[k]=len(src); src.append(i); uv.append((u,v)); part.append(p)
        return key[k]
    for f in skinf:
        d=DEG[f]
        wrap=d.max()-d.min()>180
        us=[UVU[i]+(1.0 if wrap and DEG[i]<0 else 0.0) for i in f]
        ids=[vert(i,u,UVV[i],SKIN) for i,u in zip(f,us)]
        tris+=tri(ids)
    for f in bagf: tris+=tri([vert(i,0.02,0.02,MOUTH) for i in f])
    for f in sockf: tris+=tri([vert(i,UVU[i],UVV[i],SKIN) for i in f])
    for g,p in (('helper-upper-teeth',TEETH),('helper-lower-teeth',TEETH),('helper-tongue',MOUTH)):
        for f in F[g]: tris+=tri([vert(c[0],*VT[c[1]],p) for c in f])
    for g in F:
        if 'eyelashes' in g:
            for f in F[g]: tris+=tri([vert(c[0],*VT[c[1]],LASH) for c in f])
    return np.array(src),np.array(uv),np.array(part),np.array(tris)
SRC,UV,PART,TRIS=layout()

def normals(v,tr=None):
    """Smooth normals over base vertices, front faces counter-clockwise."""
    fs=np.concatenate([SRC[TRIS]])
    n=np.zeros_like(v); c=np.cross(v[fs[:,1]]-v[fs[:,0]],v[fs[:,2]]-v[fs[:,0]])
    for k in range(3): np.add.at(n,fs[:,k],c)
    l=np.linalg.norm(n,axis=1,keepdims=True); return n/np.maximum(l,1e-12)
def eyeballs(v):
    out=[]
    for s in 'lr':
        i=np.unique([c[0] for f in F[f'helper-{s}-eye'] for c in f]); c=v[i].mean(0)
        out.append((c,np.linalg.norm(v[i]-c,axis=1).mean()))
    return out
if __name__=='__main__':
    print(len(SRC),len(TRIS),[(p,(PART[TRIS[:,0]]==p).sum()) for p in range(5)])
    for n,p in PEOPLE.items():
        v=person(**p); print(n,EY(v).round(3),eyeballs(v)[0][1].round(4), v[list(skinv)].max(0).round(2), 'eye-crown',(v[list(skinv)][:,1].max()-EY(v)[1]).round(3))
    for g in ('helper-l-eyelashes-1','helper-l-eyelashes-2'):
        q=[VT[c[1]] for f in F[g] for c in f]; print(g,np.min(q,0),np.max(q,0))
