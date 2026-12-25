import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
from body import *
import sys
from scipy.spatial import cKDTree
O=WORK+'/old'; os.makedirs(O,exist_ok=True)
_ids=lambda g: np.unique([c[0] for f in F[g] for c in f])
SHN=list(SHAPES); BIG=1.05
_a={}
for f in skinf:
    for k in range(len(f)): p_,q_=f[k],f[(k+1)%len(f)]; _a.setdefault(p_,set()).add(q_); _a.setdefault(q_,set()).add(p_)
_i=np.array([i for i in _a if lipring.get(i,99)>=2]); _nb=[np.array(list(_a[i])) for i in _i]; _BAG=np.array(sorted(set(i for f in bagf for i in f)-set(skinv)))
def soften(d,it):
    for _ in range(it):
        q=d.copy()
        for i,n in zip(_i,_nb): q[i]=d[i]*.5+d[n].mean(0)*.5
        d=q
    return d
LOW=np.unique([c[0] for f in F['helper-lower-teeth'] for c in f])
def shape(race,n):
    d=units(race,SHAPES[n])
    if n in('smile','grin','open','round','frown'): d=soften(d,5)
    if n in('open','grin'): d[LOW,1]-=.045 if n=='open' else .03   # the lower teeth stay behind the lip
    return d
def cap():
    R=[0,7,13,18,22,26,30,35,42,52,64]; n=20; p=[]
    for r in R:
        for k in range(n if r else 1):
            a=2*np.pi*k/n; r_=np.radians(r); p.append((np.sin(r_)*np.cos(a),np.sin(r_)*np.sin(a),np.cos(r_)))
    t=[(0,1+k,1+(k+1)%n) for k in range(n)]
    for i in range(1,len(R)-1):
        a=1+(i-1)*n;b=1+i*n
        for k in range(n): t+=[(a+k,b+k,b+(k+1)%n),(a+k,b+(k+1)%n,a+(k+1)%n)]
    return np.array(p),np.array(t)
CP,CT=cap()
ROT=np.array([-1.,1,-1])
def headspace(cfg):
    """Everything about one person in game space, the head a touch larger."""
    base=close_lips(person(**cfg)); v=relax(base); P,s=fit(v); q=P(v)
    nk=P(J(v,'neck02____head')[None])[0]; hw=np.clip(BW[:,HEAD],0,1)
    hw=np.where(np.arange(NV)>=13380,1.0,hw)            # teeth, lashes, eyes go along
    k=(1+(BIG-1)*hw)[:,None]; Q=(q-nk)*k+nk
    return base,Q,s,hw
STYLE={'boy':0,'girl':0,'man':1,'boy2':1,'woman':1}
def P_nk(base):
    v=relax(base); P,_=fit(v); return P(J(v,'neck01____head')[None])[0]
def export(name,cfg):
    base,Q,s,hw=headspace(cfg); race=cfg['race']
    # what lies under the clothes sinks a little, so it never shows through
    nkz=P_nk(base)[2]; a=np.arctan2(Q[:,2]-nkz,Q[:,0]); r=np.hypot(Q[:,0],Q[:,2]-nkz); R=neckR(a,STYLE[name]==1,cfg['gender']=='female')
    under=np.clip((r-R-.002)/.012,0,1)*(Q[:,1]<1.56)*(BW[:,HEAD]<.6); Q=Q-np.array([0,.022,0])*under[:,None]
    Q[_BAG,2]+=.0025
    d={n:shape(race,n)*ROT*s*BIG for n in SHN}
    eyes=[(Q[_ids(f'helper-{c}-eye')].mean(0),np.linalg.norm(Q[_ids(f'helper-{c}-eye')]-Q[_ids(f'helper-{c}-eye')].mean(0),axis=1).mean()) for c in 'lr']
    def nrm(p):
        n=np.zeros_like(p); fs=SRC[TRIS]; c=np.cross(p[fs[:,1]]-p[fs[:,0]],p[fs[:,2]]-p[fs[:,0]])
        for k in range(3): np.add.at(n,fs[:,k],c)
        return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
    ec=[c+CP*ROT*r*.975 for c,r in eyes]
    def build(q): return np.vstack([q[SRC]]+ec),np.vstack([nrm(q)[SRC]]+[CP*ROT]*2)
    p0,n0=build(Q); uv=UV.copy(); m=len(SRC); col=np.zeros((m,4)); col[:,0]=PART/8.0; col[:,1]=1; col[:,3]=0
    v=base; e=EY(v); z=v[SRC][:,2]
    col[:,1]=np.where(PART==TEETH,np.clip((z-(e[2]-.10))/.30,.35,1),np.where(PART==MOUTH,np.clip((z-(e[2]-.35))/.55,.26,.6),1))
    tongue=np.isin(SRC,TON); col[:,2]=tongue*1.0+np.isin(SRC,LOW)
    li=np.nonzero(PART==LASH)[0]; seam=np.array(sorted(eyeseam)); dst,_=cKDTree(AVG[seam]).query(AVG[SRC[li]])
    ex=np.where(AVG[SRC[li]][:,0]>0,1,-1)*EY(AVG)[0]
    uv[li]=np.column_stack([(AVG[SRC[li]][:,0]-ex)/0.36+.5,np.clip(dst/0.085,0,1)]); col[li,2]=AVG[SRC[li]][:,1]<EY(AVG)[1]-.02
    tt=PART==TEETH; uv[tt]=np.column_stack([V0[SRC[tt]][:,0]/0.62+.5,(V0[SRC[tt]][:,2]-1.0)/.5])
    # the moist edge of the lids
    wet=np.array([1.0 if (PART[k]==SKIN and sockring.get(i,0)>=1 and i in sockring) else 0.0 for k,i in enumerate(SRC)]); col[:,2]=np.maximum(col[:,2],wet)
    # lids shade the eyeball
    for (c,r),pp,side in zip(eyes,ec,(1,-1)):
        S=np.array([i for i in eyeseam if V0[i][0]*side>0]); L=Q[S]; mid=np.interp(L[:,0],np.sort(L[:,0]),np.convolve(L[np.argsort(L[:,0])][:,1],np.ones(5)/5,'same'))
        x=pp[:,0]; o=np.argsort(L[:,0]); xs=np.linspace(L[:,0].min(),L[:,0].max(),13); up=[];lo=[]
        for x_ in xs:
            k=np.argsort(np.abs(L[:,0]-x_))[:6]; up.append(L[k][:,1].max()); lo.append(L[k][:,1].min())
        u=np.interp(x,xs,up); l=np.interp(x,xs,lo); w=xs[-1]-xs[0]
        tp=np.clip((u-pp[:,1])/.0062,0,1); bt=np.clip((pp[:,1]-l)/.0030,0,1); sd=np.clip(np.minimum(x-xs[0],xs[-1]-x)/.006,0,1)
        sh=(.45+.55*tp**.8)*(.80+.20*bt)*(.70+.30*sd)
        cc=np.zeros((len(CP),4)); cc[:,0]=EYE/8.0; cc[:,1]=sh; cc[:,2]=side>0; col=np.vstack([col,cc]); uv=np.vstack([uv,np.column_stack([CP[:,0],-CP[:,1]])*.5+.5])
    n=len(p0); tr=np.vstack([TRIS]+[CT+m+k*len(CP) for k in range(2)])[:,::-1]
    pa,pb,pc=p0[tr[:,0]],p0[tr[:,1]],p0[tr[:,2]];ua,ub,uc=uv[tr[:,0]],uv[tr[:,1]],uv[tr[:,2]]
    d1,d2=ub-ua,uc-ua; det=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; det=np.where(np.abs(det)<1e-12,1e-12,det)
    tg=((pb-pa)*d2[:,1:2]-(pc-pa)*d1[:,1:2])/det[:,None]; tg/=np.maximum(np.linalg.norm(tg,axis=1,keepdims=True),1e-9)
    t=np.zeros_like(p0)
    for k in range(3): np.add.at(t,tr[:,k],tg)
    t-=n0*(t*n0).sum(1,keepdims=True); t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9)
    bw=np.vstack([np.where((PART==SKIN)[:,None],BW[SRC],np.eye(13)[HEAD])]+[np.tile(np.eye(13)[HEAD],(len(CP),1))]*2)
    ix=np.argsort(-bw,1)[:,:4]; ww=np.take_along_axis(bw,ix,1); ww/=ww.sum(1,keepdims=True)
    sh=[build(Q+d[k]) for k in SHN]
    return dict(Q=Q,p0=p0,n0=n0,tan=t,uv=uv,col=col,tr=tr,ix=ix,ww=ww,sh=sh,eyes=eyes)
def save(name,r,path=None):
    with open(path or f'{O}/{name}_head.bin','wb') as f:
        n=len(r['p0']); f.write(struct.pack('<3i',n,len(r['tr']),len(r['sh'])))
        for a in (r['p0'],r['n0'],np.column_stack([r['tan'],np.ones(n)]),r['uv'],r['col']): f.write(a.astype('<f4').tobytes())
        f.write(r['ix'].astype('<i4').tobytes());f.write(r['ww'].astype('<f4').tobytes());f.write(r['tr'].astype('<i4').tobytes())
        for a,b in r['sh']: f.write(a.astype('<f4').tobytes());f.write(b.astype('<f4').tobytes())
if __name__=='__main__':
    for n in sys.argv[1:] or PEOPLE:
        r=export(n,PEOPLE[n]); save(n,r); print(n,len(r['p0']),len(r['tr']),r['eyes'][0][0].round(3),r['p0'][:,1].max().round(3))
