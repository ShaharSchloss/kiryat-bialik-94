"""Bodies and clothes from the MakeHuman base mesh (CC0), bound to the game's 13 bones."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
from heads import *
import json, struct, os
from ao import *
from scipy.spatial import cKDTree
SKJ=json.load(open(D+'rigs/default.mhskel'))['joints']; WT=json.load(open(D+'rigs/default_weights.mhw'))['weights']
HIPS,CHEST,HEAD,THIGH_L,SHIN_L,THIGH_R,SHIN_R,ARM_L,FORE_L,ARM_R,FORE_R,FOOT_L,FOOT_R=range(13)
def gb(n):
    # the game's left is -x, which is MakeHuman's left mirrored by our half turn: MH .L (+x) -> game -x = _L
    s=0 if n.endswith('.L') else 1
    if n.startswith('upperarm'): return (ARM_L,ARM_R)[s]
    if n.startswith(('lowerarm','wrist','finger','metacarpal')): return (FORE_L,FORE_R)[s]
    if n.startswith('upperleg'): return (THIGH_L,THIGH_R)[s]
    if n.startswith('lowerleg'): return (SHIN_L,SHIN_R)[s]
    if n.startswith(('foot','toe')): return (FOOT_L,FOOT_R)[s]
    if n in('neck01','spine01','spine02','spine03') or n.startswith(('clavicle','shoulder','breast')): return CHEST
    if n in('root','spine04','spine05') or n.startswith('pelvis'): return HIPS
    return HEAD
NV=len(V0); BW=np.zeros((NV,13))
for n,l in WT.items():
    a=np.array(l); np.add.at(BW[:,gb(n)],a[:,0].astype(int),a[:,1])
# clothing helpers carry no weights of their own everywhere: borrow the nearest skin
no=BW.sum(1)<.5; T_=cKDTree(V0[:13380]); _,nn=T_.query(V0[no],k=4); BW[no]=BW[:13380][nn].mean(1); BW/=np.maximum(BW.sum(1,keepdims=True),1e-9)
J=lambda v,n: v[SKJ[n]].mean(0)
ARMW=BW[:,[ARM_L,FORE_L]].sum(1),BW[:,[ARM_R,FORE_R]].sum(1)
def rotz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def rotx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def relax(v,out=9.0,elbow=14.0,drop=0.0):
    """Arms from the base pose down to the sides, elbows a little bent."""
    v=v.copy()
    for s,side in enumerate('LR'):
        sg=1 if s==0 else -1
        a=J(v,f'upperarm01.{side}____head'); b=J(v,f'lowerarm01.{side}____head'); d=b-a
        cur=np.degrees(np.arctan2(abs(d[0]),-d[1])); fwd=np.degrees(np.arctan2(d[2],-d[1]))
        R=rotz(-sg*np.radians(cur-out)); w=ARMW[s]
        # the shoulder blade share turns a little too, so the armpit folds softly
        w=np.clip(w,0,1)[:,None]; q=(v-a)@R.T+a; v=v*(1-w)+q*w
        b=J(v,f'lowerarm01.{side}____head'); fw=BW[:,(FORE_L,FORE_R)[s]][:,None]
        c=J(v,f'wrist.{side}____head')-b; cur=np.degrees(np.arctan2(abs(c[0])*np.sign(c[0]*sg),-c[1]))
        R=rotz(-sg*np.radians(cur-3.0)); v=v*(1-fw)+((v-b)@R.T+b)*fw
        c=J(v,f'wrist.{side}____head')-b; f=np.degrees(np.arctan2(c[2],-c[1]))
        R=rotx(np.radians(f-elbow)); v=v*(1-fw)+((v-b)@R.T+b)*fw
        # legs under the hips
        h=J(v,f'upperleg01.{side}____head'); c=J(v,f'foot.{side}____head')-h; k=[(THIGH_L,SHIN_L,FOOT_L),(THIGH_R,SHIN_R,FOOT_R)][s]; lw=BW[:,k].sum(1)[:,None]
        cur=np.degrees(np.arctan2(c[0]*sg,-c[1])); R=rotz(-sg*np.radians(cur-0.6)); v=v*(1-lw)+((v-h)@R.T+h)*lw
    return v
WTA=json.load(open(D+'rigs/default_weights.mhw'))['weights']
def curl(v,amount=(26,44,30)):
    """Relaxed hands: every finger folds a little toward the palm."""
    v=v.copy(); JJ=lambda n: v[SKJ[n]].mean(0)
    for c in 'LR':
        b2,b5=JJ(f'finger2-1.{c}____head'),JJ(f'finger5-1.{c}____head'); w=JJ(f'wrist.{c}____head'); side=b5-b2; side/=np.linalg.norm(side); fd=(b2+b5)/2-w; pn=np.cross(side,fd); pn/=np.linalg.norm(pn); th=JJ(f'finger1-3.{c}____head')-w
        if th@pn<0: pn=-pn
        for f in range(1,6):
            for k in range(3):
                o=JJ(f'finger{f}-{k+1}.{c}____head'); e=JJ(f'finger{f}-{k+1}.{c}____tail') if f'finger{f}-{k+1}.{c}____tail' in SKJ else JJ(f'finger{f}-{min(k+2,3)}.{c}____head'); d=e-o; d/=np.linalg.norm(d)+1e-9
                ax=np.cross(d,pn); ax/=np.linalg.norm(ax)+1e-9; a=np.radians((amount[k]+3*(f-3))*(.45 if f==1 else 1)); W=np.zeros(NV)
                for m in range(k,3):
                    q=np.array(WTA[f'finger{f}-{m+1}.{c}']); np.add.at(W,q[:,0].astype(int),q[:,1])
                W=np.clip(W,0,1)[:,None]; r=v-o; rr=r*np.cos(a)+np.cross(ax,r)*np.sin(a)+ax*(r@ax)[:,None]*(1-np.cos(a)); v=v*(1-W)+(rr+o)*W
    return v
def fit(v,eye=1.69,floor=0.022):
    lo=v[:13380][:,1].min(); e=EY(v); s=(eye-floor)/(e[1]-lo); z=(J(v,'neck01____head')[2]+J(v,'spine05____head')[2])/2
    def P(p): q=(p-np.array([0,lo,z]))*s; return np.column_stack([-q[:,0],q[:,1]+floor,-q[:,2]])
    return P,s

TI=[[c[0] for c in f] for f in F['helper-tights']]; TV=np.array(sorted(set(i for f in TI for i in f)))
BF=[[c[0] for c in f] for f in F['body']]
def nbrs(faces):
    a={}
    for f in faces:
        for k in range(len(f)):
            p,q=f[k],f[(k+1)%len(f)]; a.setdefault(p,set()).add(q); a.setdefault(q,set()).add(p)
    return a
NB=nbrs(TI)
def smooth(p,ids,it,lam=.5,pin=()):
    pin=set(pin); idx=[i for i in ids if i not in pin]; nb=[np.array([j for j in NB[i]]) for i in idx]
    for _ in range(it):
        q=p.copy()
        for i,n in zip(idx,nb): q[i]=p[i]*(1-lam)+p[n].mean(0)*lam
        p=q
    return p
def vnorm(p,faces):
    n=np.zeros_like(p)
    for f in faces:
        c=np.cross(p[f[2]]-p[f[0]],p[f[3]]-p[f[1]]); n[f]+=c
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
TOPR={'tee':(0,0),'striped':(768,0),'shirt':(256,0),'sweat':(512,0),'polo':(1792,0),'denim':(1280,0),'flannel':(1024,0)}
def uvpx(rx,ry,w,h,u,v): return ((rx+1.5+np.clip(u,0,1)*(w-3))/2048,(ry+1.5+np.clip(v,0,1)*(h-3))/1024)
rngb=np.random.default_rng(5)
class Out:
    def __init__(s): s.p=[];s.n=[];s.uv=[];s.c=[];s.w=[];s.t=[];s.k=0
    def add(s,p,n,uv,slot,shade,w,t):
        m=len(p); s.p.append(p);s.n.append(n);s.uv.append(uv);c=np.zeros((m,4));c[:,0]=slot/255.;c[:,1]=np.clip(shade*.8,0,1);c[:,3]=1;s.c.append(c);s.w.append(w);s.t.append(np.asarray(t)+s.k);s.k+=m
PAINTED=True
def wrinkle(q,amp,fx,fy,ph):
    if PAINTED: return 0*q[:,0]
    return amp*(np.sin(q[:,0]*fx+q[:,1]*fy*1.7+ph)*np.sin(q[:,1]*fy-q[:,2]*fx*.8+ph*2)+.5*np.sin(q[:,1]*fy*2.3+q[:,0]*fx*1.4+ph*3))
def build(name,cfg,top='tee',female=False,loose=1.0,sleeve=.52,hem=.885,mods=None):
    v=curl(relax(person(**cfg))); P,s=fit(v); q=P(v)            # game space
    o=Out(); arms=[ARM_L,FORE_L],[ARM_R,FORE_R]
    upj=[P(J(v,f'upperarm01.{c}____head')[None])[0] for c in 'LR']; elj=[P(J(v,f'lowerarm01.{c}____head')[None])[0] for c in 'LR']; wrj=[P(J(v,f'wrist.{c}____head')[None])[0] for c in 'LR']
    aw=[BW[:,a].sum(1) for a in arms]; awm=np.maximum(*aw)
    # along each arm: 0 shoulder, 1 elbow, 2 wrist
    along=np.zeros(NV)
    for k in range(2):
        t1=((q-upj[k])@(elj[k]-upj[k]))/((elj[k]-upj[k])**2).sum(); t2=((q-elj[k])@(wrj[k]-elj[k]))/((wrj[k]-elj[k])**2).sum()
        along=np.where(aw[k]>.02,np.where(t1<1,t1,1+np.maximum(t2,0)),along)
    # ---- trousers
    c2=q.copy(); N2=vnorm(c2,TI); N2*=np.sign((N2[TV]*(c2[TV]-[0,.9,0])).sum())
    c2[TV]+=N2[TV]*(.007+.010*np.clip((.62-q[TV][:,1])/.4,0,1))[:,None]; c2=smooth(c2,TV,6)
    leg=np.clip((.86-c2[:,1])/.1,0,1); c2+=N2*(wrinkle(c2,.0035,40,38,4.0)*leg*(1+1.2*np.clip((.25-c2[:,1])/.15,0,1)))[:,None]
    N2=vnorm(c2,TI); N2*=np.sign((N2[TV]*(c2[TV]-[0,.9,0])).sum())
    c2[TV[(q[TV][:,1]<.12)],1]=np.maximum(c2[TV[(q[TV][:,1]<.12)],1],.060)
    bf=[f for f in TI if q[f][:,1].mean()<1.0 and awm[f].max()<.3 and q[f][:,1].mean()>.075]
    # ---- top
    c=q.copy(); N=vnorm(c,TI)
    if (N[TV]*(c[TV]-[0,1.2,0])).sum()<0: N=-N
    fit_=0.007*loose
    c[TV]+=N[TV]*(fit_+0.010*loose*np.clip(awm[TV],0,1)[:,None])
    c=smooth(c,TV,7 if loose<1.3 else 12)
    # cloth hangs from the chest and shoulder blades instead of following the waist
    tor=TV[(awm[TV]<.45)&(q[TV][:,1]>.86)&(q[TV][:,1]<1.52)]
    a=np.arctan2(c[tor][:,2],c[tor][:,0]); y=c[tor][:,1]; r=np.hypot(c[tor][:,0],c[tor][:,2]*1.0)
    A=np.linspace(-np.pi,np.pi,49); Y=np.linspace(.86,1.50,33); tab=np.zeros((33,49))
    aa=np.concatenate([a-2*np.pi,a,a+2*np.pi]); yy=np.tile(y,3); rr=np.tile(r,3); tk=cKDTree(np.column_stack([aa*.17,yy]))
    for i,yv in enumerate(Y):
        d,ii=tk.query(np.column_stack([A*.17,np.full(49,yv)]),k=4); w=1/(d+.004); tab[i]=(rr[ii]*w).sum(1)/w.sum(1)
    hung=tab.copy()
    for i in range(31,-1,-1):
        if Y[i]<1.40: hung[i]=np.maximum(tab[i],hung[i+1]-.0014*(1.6 if loose<1.2 else .6))
    from scipy.ndimage import map_coordinates
    def look(T,a,y): return map_coordinates(T,[(y-.86)/.64*32,(a+np.pi)/(2*np.pi)*48],order=1,mode='nearest')
    hr=look(hung,a,y); f=np.clip((1.40-y)/.10,0,1)*np.clip((.5-awm[tor])/.25,0,1)
    k=1+(np.maximum(hr,r)/r-1)*f*(.85 if female else .95)
    c[tor]=np.column_stack([c[tor][:,0]*k,y,c[tor][:,2]*k])
    c=smooth(c,TV,2)
    N=vnorm(c,TI); 
    if (N[TV]*(c[TV]-[0,1.2,0])).sum()<0: N=-N
    low=np.clip((1.22-c[:,1])/.25,0,1)
    c+=N*(wrinkle(c,.0032,34,30,1.0)*(.35+low)*(awm<.5)+wrinkle(c,.0030,55,62,2.0)*(awm>=.5))[:,None]
    N=vnorm(c,TI); N*=np.sign((N[TV]*(c[TV]-[0,1.2,0])).sum())
    cr=np.zeros(NV)  # neckline
    nk=P(J(v,'neck01____head')[None])[0]
    def intop(f):
        g=q[f]; m=g.mean(0); w=awm[f].mean()
        if w>.45: return along[f].mean()<sleeve
        d=np.hypot(m[0]/.082,(m[2]-nk[2]-.004)/.085)
        return m[1]>hem and not (d<1.0 and m[1]>1.42) and awm[f].mean()<=.45
    tf=[f for f in TI if intop(f)]
    skinY=skin_height(q,nk)
    if hem<.94:
        g=TV[(c[TV][:,1]<1.02)&(awm[TV]<.3)]; d=((c[g]-c2[g])*N2[g]).sum(1); c[g]+=N2[g]*np.maximum(.009-d,0)[:,None]
    cnt={}
    for f in tf:
        for k in range(4): e=(f[k],f[(k+1)%4]); cnt[e]=1
    bd=sorted(set(i for e in cnt if (e[1],e[0]) not in cnt for i in e))
    collar=top in('shirt','polo','flannel','denim','sweat')
    for i in bd:
        if awm[i]>.45:
            k=0 if aw[0][i]>aw[1][i] else 1; t=sleeve
            A,B=(upj[k],elj[k]) if t<1 else (elj[k],wrj[k]); u=(B-A)/np.linalg.norm(B-A); goal=(A+(B-A)*(t if t<1 else t-1)); c[i]+=u*((goal-c[i])@u)
        elif c[i][1]>1.36:
            a=np.arctan2(c[i][2]-nk[2],c[i][0]); R=neckR(a,collar,female)
            R+=.004; x,z=np.cos(a)*R,nk[2]+np.sin(a)*R; c[i]=[x,skinY(x,z)+.0045,z]
        else: c[i][1]=hem
    c=smooth(c,sorted(set(i for f in tf for i in f)),2,.45,pin=bd)
    # the cloth rests on the shoulders, never under the skin
    for i in sorted(set(i for f in tf for i in f)):
        if c[i][1]>1.36 and awm[i]<.6:
            r=np.hypot(c[i][0],c[i][2]-nk[2])
            if r<.17: c[i][1]=max(c[i][1],skinY(c[i][0],c[i][2])+.0055)
    N=vnorm(c,TI); N*=np.sign((N[TV]*(c[TV]-[0,1.2,0])).sum())
    emit(o,c,N,tf,awm,'top',top,1,nk)
    top_=cloth_height(c,tf)
    band(o,top_,skinY,nk,'stand' if top=='sweat' else ('fold' if collar else 'tee'),female,None)
    # inner edges: a band at the neck, sleeves and hem so the cloth has thickness
    rim(o,c,N,tf,top)
    TUCK=hem>.94
    bf=[f for f in bf if TUCK or c2[f][:,1].mean()<hem+.03]
    # the trouser leg ends in one even line over the shoe
    jx=np.where(c2[:,0]>0,1.,-1.); ank=abs(P(J(v,'foot.L____head')[None])[0][0]); c2[:,0]-=jx*(ank-.104)*np.clip((.85-c2[:,1])/.7,0,1)
    ft=np.clip((.24-c2[:,1])/.11,0,1); ft=(ft*ft*(3-2*ft))[:,None]; an=np.arctan2((c2[:,2]-.004)/1.1,c2[:,0]-jx*.104)
    ring=np.column_stack([jx*.104+np.cos(an)*.066,np.maximum(c2[:,1],.050),.004+np.sin(an)*.076]); c2=c2*(1-ft)+ring*ft
    cn={}
    for f in bf:
        for k in range(4): cn[(f[k],f[(k+1)%4])]=1
    for e in cn:
        if (e[1],e[0]) not in cn:
            for i in e:
                if c2[i][1]<.3: c2[i][1]=.052
    N2=vnorm(c2,TI); N2*=np.sign((N2[TV]*(c2[TV]-[0,.9,0])).sum())
    emit(o,c2,N2,bf,awm,'legs',None,2,nk)
    # ---- arms
    N3=vnorm(q,BF); cut=sleeve-.10; q0=q; q=q.copy()
    for k in range(2):   # skin inside the sleeve stays clear of the cloth
        A,B=(upj[k],elj[k]) if sleeve<1 else (elj[k],wrj[k]); u=(B-A)/np.linalg.norm(B-A); ax=A+((q-A)@u)[:,None]*u
        q=np.where(((aw[k]>.3)&(along<sleeve+.02))[:,None],ax+(q-ax)*.80,q)
    sf=[f for f in BF if awm[f].mean()>.45 and along[f].mean()>cut]
    N3*=np.sign((N3[[i for f in sf for i in f]]*(q[[i for f in sf for i in f]]-elj[0]*[0,1,1]-[0,0,0])).sum()) if False else 1
    emit(o,q,N3,sf,awm,'skin',None,0,nk)
    return o,q0,P,s,c,tf
def emit(o,c,N,faces,awm,kind,top,slot,nk):
    key={};src=[];uv=[];tris=[]
    ax={}
    def uv_of(i,cx,cz,part,ref):
        a=np.arctan2(c[i][2]-cz,c[i][0]-cx); u=((np.pi/2-a)/(2*np.pi))%1.0
        if ref is not None:
            while u-ref>.5: u-=1
            while ref-u>.5: u+=1
        return u
    for f in faces:
        m=c[f].mean(0)
        if kind=='top':
            arm=awm[f].mean()>.5; cx=(np.sign(m[0])*.24 if arm else 0); part='s' if arm else 't'
        elif kind=='legs':
            part='h' if m[1]>.84 else 'l'; cx=0 if part=='h' else np.sign(m[0])*.10
        else: part='k';cx=0
        r=uv_of(f[0],cx,0,part,None); ids=[]
        for i in f:
            u=uv_of(i,cx,0,part,r)
            y=c[i][1]
            if part=='t': U=uvpx(*TOPR[top],256,256,np.clip(u,0,1),max((1.50-y)/.58,.15 if top in('shirt','polo','denim') else .085))
            elif part=='s': U=uvpx(*TOPR[top],256,256,.19+.14*(u%1.0 if 0<=u<=1 else np.clip(u,0,1)),(1.50-y)/.58)
            elif part=='h': U=uvpx(0,768,256,96,np.clip(u,0,1),(.995-y)/.195)
            elif part=='l': U=uvpx(0,256,256,256,np.clip(u,0,1),(.93-y)/.87)
            else: U=uvpx(896,768,128,128,.5+.3*np.sin(y*9),.5+.3*np.sin(c[i][2]*11))
            k=(i,part,cx,round(U[0],4))
            if k not in key: key[k]=len(src);src.append(i);uv.append(U)
            ids.append(key[k])
        tris+=[(ids[0],ids[1],ids[2]),(ids[0],ids[2],ids[3])]
    src=np.array(src); p=c[src]; n=N[src]; t=np.array(tris)
    g=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); 
    if (g*(n[t].sum(1))).sum()<0: n=-n
    o.add(p,n,np.array(uv),slot,np.ones(len(p)),BW[src],t[:,::-1])
    o.last=src
def neckR(a,collar,female):
    fr=np.maximum(0,-np.sin(a)); return ((.063+.007*fr) if collar else (.070+.014*fr**2))*(.95 if female else 1)
def skin_height(q,nk):
    ids=np.unique([i for f in BF for i in f]); ids=ids[(q[ids][:,1]>1.30)&(q[ids][:,1]<1.62)&(BW[ids][:,HEAD]<.75)&(BW[ids][:,[ARM_L,ARM_R]].max(1)<.5)]
    n=vnorm(q,BF)[ids]; out=((q[ids]-[0,1.40,nk[2]])*n).sum(1); n=n*np.sign(out.mean()); up=ids[(n[:,1]>.02)]
    t=cKDTree(q[up][:,[0,2]])
    def f(x,z):
        d,i=t.query([x,z],k=5); w=1/(d+.0015); return float((q[up[i]][:,1]*w).sum()/w.sum())
    return f
def cloth_height(c,faces):
    T=np.array([t for f in faces if c[f][:,1].min()>1.25 for t in((f[0],f[1],f[2]),(f[0],f[2],f[3]))]); A,B,C=c[T[:,0]],c[T[:,1]],c[T[:,2]]
    def f(x,z):
        d=(B[:,2]-C[:,2])*(A[:,0]-C[:,0])+(C[:,0]-B[:,0])*(A[:,2]-C[:,2]); d=np.where(abs(d)<1e-10,1e-10,d)
        u=((B[:,2]-C[:,2])*(x-C[:,0])+(C[:,0]-B[:,0])*(z-C[:,2]))/d; v=((C[:,2]-A[:,2])*(x-C[:,0])+(A[:,0]-C[:,0])*(z-C[:,2]))/d; w=1-u-v
        k=(u>-.02)&(v>-.02)&(w>-.02)
        return float((u*A[:,1]+v*B[:,1]+w*C[:,1])[k].max()) if k.any() else -9.
    return f
def band(o,c,skinY,nk,kind,female,w):
    """Collars: kind 'tee' a ribbed band, 'fold' a shirt collar, 'stand' a zipped one."""
    m=49; gap={'tee':0,'fold':8,'stand':0,'rib':0}[kind]; F_=-np.pi/2
    a=F_+np.radians(np.linspace(gap,360-gap,m)); fromf=np.minimum(np.degrees(a-F_),360-np.degrees(a-F_))
    R=np.array([neckR(np.arctan2(np.sin(x),np.cos(x)),kind!='tee',female) for x in a]); d=np.column_stack([np.cos(a),0*a,np.sin(a)])
    base=np.column_stack([np.cos(a)*R,0*a,nk[2]+np.sin(a)*R]); 
    # highest of skin and cloth in the strip that the collar covers
    y=np.array([max([skinY(p[0],p[2])]+[c(*(p+q*r)[[0,2]]) for r in(.005,.009,.013)]) for p,q in zip(base,d)])
    lay=lambda r,l=0.0015: np.column_stack([(base+d*r)[:,0],[max(c(*(p+q*r)[[0,2]]),skinY(p[0]+q[0]*r,p[2]+q[2]*r))+l for p,q in zip(base,d)],(base+d*r)[:,2]])
    k=np.ones(5)/5
    for _ in range(4): y=np.convolve(np.r_[y[-3:-1] if kind!='fold' else y[[0,0]],y,y[1:3] if kind!='fold' else y[[-1,-1]]],k,'valid')
    base[:,1]=y+.004; up=np.array([0,1.,0])
    if kind=='tee': rows=[(lay(.021,-.002),d*.5+up,1.0),(lay(.018,.0018),d*.5+up,1.0),(base+d*.012+up*.002,d*.6+up,1.12),(base+d*.001+up*.0045,up-d*.1,1.12),(base-d*.0045+up*.0005,-d+up*.4,.8),(base-d*.004-up*.008,-d,.5)]
    elif kind in('stand','rib'):
        h=.034 if kind=='stand' else .015; rows=[(lay(.034,-.004),d*.5+up,1.0),(lay(.026,.003),d*.5+up,1.0),(lay(.010,.006),d+up*.5,1.0),(base+d*.004+up*h*.5,d,1.05),(base+d*.001+up*h,d*.6+up,1.1),(base-d*.004+up*(h-.001),up-d*.4,.9),(base-d*.004+up*h*.3,-d,.6)]
    else:
        h=.024; tip=np.exp(-((fromf-17)/11)**2)[:,None]; w1=.019+.013*tip
        fold=lay(w1.max(),.0) ; Lx=base+d*w1; ly=np.array([max(c(*p[[0,2]]),skinY(p[0],p[2])) for p in Lx]); 
        for _ in range(2): ly=np.convolve(np.r_[ly[0],ly,ly[-1]],np.ones(3)/3,'valid')
        Lx[:,1]=ly+.004
        rows=[(base-d*.003-up*.010,-d,.6),(base-d*.004+up*h*.6,-d+up*.2,.75),(base-d*.002+up*h,-d*.4+up,.95),(base+d*.002+up*(h+.002),up+d*.6,1.12),(base*.55+Lx*.45+d*.005+up*h*.55,d+up*.6,1.1),(Lx,d*.8+up,1.06),(Lx-up*.005-d*.002,-up+d,.55)]
    n=[r[1]/np.linalg.norm(r[1],axis=1,keepdims=True) for r in rows]; P_=np.vstack([r[0] for r in rows]); N_=np.vstack(n); t=[]
    for i in range(len(rows)-1):
        for j in range(m-1): x=i*m+j; t+=[(x,x+1,x+m),(x+1,x+m+1,x+m)]
    t=np.array(t); g=np.cross(P_[t[:,1]]-P_[t[:,0]],P_[t[:,2]]-P_[t[:,0]]); f=(g*N_[t].sum(1)).sum(1)>0; t[f]=t[f][:,::-1]
    t=np.vstack([t,t[:,::-1]]) if kind=='fold' else t
    W_=np.zeros((len(P_),13)); W_[:,CHEST]=.85; W_[:,HEAD]=.15
    o.add(P_,N_,np.tile(uvpx(896,768,128,128,.5,.5),(len(P_),1)),1,np.repeat([r[2] for r in rows],m),W_,t)
def rim(o,c,N,faces,top):
    cnt={}
    for f in faces:
        for k in range(4):
            e=(f[k],f[(k+1)%4]); cnt[e]=cnt.get(e,0)+1
    ed=[e for e in cnt if (e[1],e[0]) not in cnt and not (c[e[0]][1]>1.36 and abs(c[e[0]][0])<.12)]
    vs=sorted(set(i for e in ed for i in e)); ix={i:k for k,i in enumerate(vs)}; vs=np.array(vs); m=len(vs)
    n=N[vs]; p=c[vs]; inn=p-n*.010; U=np.tile(uvpx(896,768,128,128,.5,.5),(2*m,1))
    t=[]
    for a,b in ed: a,b=ix[a],ix[b]; t+=[(a,b,b+m),(a,b+m,a+m),(b,a,b+m),(b+m,a,a+m)]
    o.add(np.vstack([p,inn]),np.vstack([n*.6,-n]),U,1,np.r_[np.full(m,.95),np.full(m,.45)],BW[np.r_[vs,vs]],t)
def write(o,path):
    p=np.vstack(o.p).astype('<f4');n=np.vstack(o.n).astype('<f4');uv=np.vstack(o.uv).astype('<f4');c=np.vstack(o.c).astype('<f4');w=np.vstack(o.w);t=np.vstack(o.t).astype('<i4')
    ix=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,ix,1); ww/=ww.sum(1,keepdims=True)
    with open(path,'wb') as f:
        f.write(struct.pack('<2i',len(p),len(t)))
        for a in (p,n,uv,c): f.write(a.tobytes())
        f.write(ix.astype('<i4').tobytes()); f.write(ww.astype('<f4').tobytes()); f.write(t.tobytes())
    return len(p),len(t)
CLOTHES={'boy':dict(top='tee',loose=1.3),'girl':dict(top='striped',female=True,loose=.9,sleeve=.42,hem=.965),'man':dict(top='shirt',sleeve=.62,loose=1.2),'boy2':dict(top='sweat',loose=1.6,sleeve=1.85),'woman':dict(top='polo',female=True,sleeve=.5)}
if __name__=='__main__':
    import sys
    O=WORK+'/old'; os.makedirs(O,exist_ok=True)
    for n in sys.argv[1:] or PEOPLE:
        o,q,P,s,c,tf=build(n,PEOPLE[n],**CLOTHES[n]); print(n,write(o,f'{O}/{n}_body.bin'))
