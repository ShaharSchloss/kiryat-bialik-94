"""Hair combed strand by strand over each head, then dressed in overlapping cards."""
from head2 import *
UPV=np.array([0,1.,0])
EARS=[[0,33],[25,31],[45,23],[58,13],[68,3],[76,-9],[84,-10],[92,2],[106,5],[120,-12],[140,-30],[180,-40]]
STY={
 'curtains':dict(clear=[[-20,0,12,26,34],[62,50,36,14,0]],line=EARS,part=0.004,layers=[(150,.026,.004,0),(120,.022,.010,0),(80,.016,.015,1),(70,.012,.018,2)],len=lambda d,e:np.where(np.abs(d)<100,np.interp(e,[-10,5,20,45,90],[.018,.03,.085,.125,.13]),np.interp(e,[-40,-10,20,60,90],[.012,.02,.05,.10,.13])),lift=.34,stiff=.72,fwd=.55,wave=.0),
 'long':dict(clear=[[-90,-40,0,14,26,34],[60,64,60,44,20,0]],line=[[0,33],[25,31],[45,24],[60,12],[72,-4],[82,-14],[95,-6],[110,-4],[125,-18],[180,-40]],part=-0.012,layers=[(150,.034,.004,0),(130,.030,.011,0),(90,.022,.017,1),(80,.015,.021,2)],len=lambda d,e:.33+.05*np.clip(e/90,0,1)+0*d,lift=.24,stiff=.62,fwd=-.18,wave=.9),
 'bob':dict(clear=[[-90,-40,0,14,26,34],[58,60,58,40,18,0]],line=[[0,33],[25,31],[45,24],[60,12],[72,-4],[82,-14],[95,-6],[110,-4],[125,-18],[180,-40]],part=0.026,layers=[(150,.032,.004,0),(120,.028,.011,0),(90,.020,.018,1),(70,.014,.022,2)],len=lambda d,e:np.interp(e,[-40,-10,20,50,90],[.05,.085,.15,.20,.235])+0*d,lift=.32,stiff=.68,fwd=.05,wave=.35,curl_in=.7),
 'grey':dict(clear=[[0,30,45],[70,45,20]],line=[[0,50],[16,49],[28,42],[40,30],[55,17],[66,5],[76,-9],[84,-10],[92,2],[106,5],[120,-12],[140,-30],[180,-40]],part=0.045,oneway=True,layers=[(190,.022,.003,0),(150,.018,.006,0),(90,.013,.009,1),(60,.010,.011,2)],len=lambda d,e:np.interp(e,[-40,0,25,60,90],[.014,.018,.032,.055,.06])+0*d,lift=.22,stiff=.55,fwd=.10,wave=0),
 'coils':dict(clear=[[0,1],[0,0]],line=EARS,part=0,layers=[],len=lambda d,e:.03+0*d,lift=1,stiff=1,fwd=0,wave=0),
}
STY['crop']=dict(clear=[[0,1],[0,0]],line=EARS,part=-.05,oneway=True,layers=[(200,.020,.003,0),(170,.016,.007,0),(110,.012,.011,1),(70,.010,.014,2)],len=lambda d,e:np.interp(e,[-40,0,25,60,90],[.010,.014,.032,.048,.052])+0*d,lift=.34,stiff=.6,fwd=.75,wave=0)
STY['mullet']=dict(clear=[[0,1],[0,0]],line=EARS[:-3]+[[106,0],[120,-22],[140,-38],[180,-44]],part=-.04,oneway=True,layers=[(190,.024,.003,0),(170,.020,.008,0),(110,.014,.013,1),(80,.010,.016,2)],len=lambda d,e:np.where(np.abs(d)>108,np.interp(e,[-40,0,40,90],[.07,.13,.15,.13]),np.interp(e,[-10,25,60,90],[.018,.036,.055,.065])),lift=.34,stiff=.62,fwd=.55,wave=.5)
STY['curls']=dict(STY['coils'],coil=1.45)
class Head:
    """The outside of head, neck and clothes, to keep hair on top of it."""
    def __init__(s,name,cfg,cloth):
        s.r=export(name,cfg); Q=s.r['Q']; s.Q=Q; fc=[f for f in skinf]; n=np.zeros_like(Q)
        for f in fc: n[f]+=np.cross(Q[f[2]]-Q[f[0]],Q[f[3]]-Q[f[1]])
        ids=np.array(sorted(skinv)); n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
        s.c=np.array([0,s.r['eyes'][0][0][1]+.030,s.r['eyes'][0][0][2]+.070])
        if ((Q[ids]-s.c)*n[ids]).sum()<0: n=-n
        ears=(np.abs(Q[ids][:,0])>.071)&(np.abs(Q[ids][:,1]-(s.c[1]-.05))<.05)&(np.abs(Q[ids][:,2]-s.c[2])<.05)
        P=Q[ids]; N_=n[ids]; face=np.linalg.norm(P-Q[ids[0]],axis=1)>-1
        s.scalpP,s.scalpN=P[~ears],N_[~ears]
        cp,cn=cloth; k=cp[:,1]>1.25
        s.P=np.vstack([P[~ears],cp[k]]); s.N=np.vstack([N_[~ears],cn[k]]); s.t=cKDTree(s.P); s.ts=cKDTree(s.scalpP)
        s.top=Q[ids][:,1].max()
    def out(s,p):
        d,i=s.t.query(p,k=5); w=1/(d+.002); w/=w.sum(1,keepdims=True); n=(s.N[i]*w[...,None]).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True)
        return ((p[:,None]-s.P[i])*s.N[i]).sum(2).__mul__(w).sum(1),n
def angles(p,c):
    q=p-c; r=np.linalg.norm(q,axis=1); return np.degrees(np.arctan2(q[:,0],-q[:,2])),np.degrees(np.arcsin(q[:,1]/r))
def lineh(tab,d): t=np.array(tab,float); return np.interp(np.abs(d),t[:,0],t[:,1])
def roots(H,S,n,rng,margin=0.):
    m=n*30; q=rng.standard_normal((m,3)); q/=np.linalg.norm(q,axis=1,keepdims=True); d,e=angles(q,np.zeros(3)); ok=e>lineh(S['line'],d)+margin+rng.uniform(0,3,m); q=q[ok]
    p=H.c+q*.12
    for _ in range(6): dd,nn=H.out(p); p=p-nn*dd[:,None]
    # even spacing: keep points that stand apart
    keep=[]; R=np.sqrt(.052/n)*.80; g=[]
    for i in range(len(p)):
        if not g or np.min(((np.array(g)-p[i])**2).sum(1))>R*R: g.append(p[i]); keep.append(i)
        if len(g)>=n: break
    return p[keep]
def parting(H,S,rng):
    n=130; e=rng.uniform(lineh(S['line'],0)+1,125,n); q=np.column_stack([np.full(n,0.),np.sin(np.radians(e)),-np.cos(np.radians(e))]); p=H.c+q*.12
    for _ in range(6): dd,nn=H.out(p); p=p-nn*dd[:,None]
    p[:,0]=S['part']+np.where(rng.random(n)<.5,1,-1)*rng.uniform(-.0015,.010,n)
    for _ in range(3): dd,nn=H.out(p); p=p-nn*dd[:,None]
    return p
def grow(H,S,p,off,rng,step=.009):
    d,e=angles(p,H.c); L=S['len'](d,e)*rng.uniform(.90,1.06,len(p)); _,n=H.out(p); side=p[:,0]-S['part']
    s=np.where(side>=0,1.,-1.) if not S.get('oneway') else np.where(p[:,0]>S['part'],1.,-1.)
    k=np.clip((e-20)/50,0,1); back=np.clip((np.abs(d)-95)/50,0,1)
    dirn=np.column_stack([s*(.25+.75*k)*(1-.75*back),-.55*(1-k)-.35*back-.1,-S['fwd']*(1-back)*np.clip((70-np.abs(d))/50,0,1)+.75*back+.30*np.clip((np.abs(d)-60)/40,0,1)*(1-back)])
    dirn+=rng.normal(0,.10,dirn.shape); dirn-=n*(dirn*n).sum(1,keepdims=True); dirn/=np.linalg.norm(dirn,axis=1,keepdims=True)
    lift=S['lift']*np.exp(-((np.abs(side)-.012)/.03)**2)*k+.18; dirn=dirn+n*lift[:,None]; dirn/=np.linalg.norm(dirn,axis=1,keepdims=True)
    ns=int(np.ceil(L.max()/step)); path=[p.copy()]; q=p.copy(); ph=rng.uniform(0,6.28,len(p)); lay=off
    for i in range(ns):
        t=(i*step); g=(1-S['stiff'])*np.clip(t/.05,.15,1)
        dirn=dirn*(1-g)+np.array([0,-1.,0])*g
        if S.get('curl_in'): dirn+=(-(q-H.c)*[1,0,1]/.09)*(S['curl_in']*.22*np.clip((H.c[1]-.055-q[:,1])/.05,0,1))[:,None]
        if S['wave']: dirn+=np.column_stack([np.cos(ph+t*38),0*ph,np.sin(ph+t*38)])*.13*S['wave']*np.clip(t/.10,0,1)[...,None] if False else np.column_stack([np.sin(ph*.3+t*30)*s,0*ph,np.cos(ph*.3+t*30)])*.10*S['wave']*min(t/.10,1)
        # keep the face clear: hair in front of it is swept to its own side
        dq,eq=angles(q,H.c); lim=np.interp(eq,S['clear'][0],S['clear'][1]); far=np.clip((lim-np.abs(dq))/22,0,1.4); own=np.where(np.abs(dq)<6,s,np.sign(dq))
        dirn+=np.column_stack([own*far,.10*far,.45*far])
        dirn/=np.linalg.norm(dirn,axis=1,keepdims=True); q=q+dirn*step
        dd,nn=H.out(q); need=np.minimum(.0015+off*min(1,(t+step)/.022),off); push=np.maximum(need-dd,0); q=q+nn*push[:,None]
        # lying on the head, follow its surface
        c=push>0; dirn[c]-=nn[c]*np.minimum((dirn[c]*nn[c]).sum(1,keepdims=True),0)*.9; q[:,1]=np.minimum(q[:,1],H.top+off+.012); path.append(q.copy())
    return np.array(path).transpose(1,0,2),L
def cards(H,S,rng):
    R=dict(p=[],n=[],t=[],uv=[],c=[],i=[]); k0=0
    for li,(num,w,off,kind) in enumerate(S['layers']):
        p=roots(H,S,num,rng,margin=0 if kind<2 else 1)
        if kind==0: p=np.vstack([p]+[parting(H,S,rng)])
        path,L=grow(H,S,p,off,rng)
        # combed hair has no corners
        for _ in range(5): path[:,1:-1]=path[:,:-2]*.25+path[:,1:-1]*.5+path[:,2:]*.25
        for j in range(len(p)):
            seg=max(3,min(13,int(L[j]/.020)+2)); f=np.linspace(0,1,seg+1)**1.25; s=f*L[j]/.009; a=np.clip(s.astype(int),0,path.shape[1]-2); u=(s-a)[:,None]; c=path[j][a]*(1-u)+path[j][a+1]*u
            tan=np.gradient(c,axis=0); tan/=np.maximum(np.linalg.norm(tan,axis=1,keepdims=True),1e-9)
            _,n=H.out(c); n=n-tan*(n*tan).sum(1,keepdims=True); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
            for _ in range(2): n[1:-1]=(n[:-2]+n[1:-1]*2+n[2:])/4
            roll=rng.normal(0,.22 if kind==0 else .5); b=np.cross(tan,n); b=b*np.cos(roll)+n*np.sin(roll); b/=np.maximum(np.linalg.norm(b,axis=1,keepdims=True),1e-9)
            wd=w*rng.uniform(.8,1.15)*np.interp(f,[0,.12,.6,1],[.62,1,1,.62]); wd=np.minimum(wd,L[j]*.55+.004)
            col={0:rng.integers(0,4),1:rng.integers(4,6),2:6}[kind]; u0,u1=(col+.03)/8,(col+.97)/8
            if rng.random()<.5: u0,u1=u1,u0
            # cards bow round the head
            P_=np.stack([c-b*wd[:,None]/2-n*(wd[:,None]*.10),c+b*wd[:,None]/2-n*(wd[:,None]*.10)],1); sph=c-H.c; sph/=np.linalg.norm(sph,axis=1,keepdims=True); nn=n*.55+sph*.45; nn/=np.linalg.norm(nn,axis=1,keepdims=True)
            m=np.stack([nn-b*.35,nn+b*.35],1); m/=np.linalg.norm(m,axis=2,keepdims=True)
            ao=np.interp(off,[.002,.010,.020],[.42,.78,1.0])*np.interp(f,[0,.2,1],[.62,.95,1.0])*np.clip(.55+.45*(n@UPV*.5+.6),.6,1)
            idv=rng.random(); m0=len(c)
            R['p'].append(P_.reshape(-1,3));R['n'].append(m.reshape(-1,3));R['t'].append(np.repeat(tan,2,0)); sh_=np.clip(1-L[j]/.075,0,.62); v=np.repeat(sh_+(1-sh_)*f*.985+.008,2); uu=np.tile([u0,u1],m0); R['uv'].append(np.column_stack([uu,v]))
            R['c'].append(np.column_stack([np.repeat(ao,2),np.full(2*m0,idv),np.full(2*m0,0.),np.ones(2*m0)]))
            q=np.arange(m0-1)*2+k0; R['i'].append(np.vstack([np.column_stack([q,q+1,q+2]),np.column_stack([q+1,q+3,q+2])])); k0+=2*m0
    return {k:np.vstack(v) for k,v in R.items()}
def coils(H,S,rng):
    big=S.get('coil',1.)
    """Tight curls: crossed cards standing out from the scalp over a dark core."""
    R=dict(p=[],n=[],t=[],uv=[],c=[],i=[]); k0=0
    for num,h,sz in ((230,.004,.030),(260,.012,.030),(210,.020,.027),(90,.026,.022)):
        h,sz=h*big,sz*(.5+.5*big)
        p=roots(H,S,num,rng,margin=0 if h<.01 else 3); _,n=H.out(p); d,e=angles(p,H.c); fade=np.clip((e-lineh(S['line'],d))/22,.10,1)**.7
        for j in range(len(p)):
            nn=n[j]+rng.normal(0,.22,3); nn/=np.linalg.norm(nn); a=np.cross(nn,rng.standard_normal(3)); a/=np.linalg.norm(a); b=np.cross(nn,a); c=p[j]+n[j]*(h*fade[j]+.001); z=sz*rng.uniform(.75,1.2)*(.55+.45*fade[j])
            q=np.array([c-a*z*.5-b*z*.5-nn*z*.12,c+a*z*.5-b*z*.5-nn*z*.12,c-a*z*.5+b*z*.5-nn*z*.12,c+a*z*.5+b*z*.5-nn*z*.12,c+nn*z*.16]); v0=rng.uniform(.02,.62); v1=v0+.16; U=np.array([[7.03/8,v0],[7.97/8,v0],[7.03/8,v1],[7.97/8,v1],[7.5/8,(v0+v1)/2]])
            sph=c-H.c; sph/=np.linalg.norm(sph); m=np.array([sph*.8-a*.35-b*.35,sph*.8+a*.35-b*.35,sph*.8-a*.35+b*.35,sph*.8+a*.35+b*.35,sph]); m/=np.linalg.norm(m,axis=1,keepdims=True)
            ao=np.interp(h/big,[.004,.02],[.45,1.0]); R['p'].append(q);R['n'].append(m);R['t'].append(np.tile(b,(5,1)));R['uv'].append(U);R['c'].append(np.column_stack([np.full(5,ao),np.full(5,rng.random()),np.ones(5),np.ones(5)]));R['i'].append(np.array([[0,1,4],[1,3,4],[3,2,4],[2,0,4]])+k0);k0+=5
    return {k:np.vstack(v) for k,v in R.items()}
WHOSE={'boy':'curtains','girl':'long','man':'grey','boy2':'coils','woman':'bob'}
def run(name):
    cfg=PEOPLE[name]; o,q,P,s,c,tf=build(name,cfg,**CLOTHES[name]); write(o,f'{O}/{name}_body.bin')
    ids=np.array(sorted(set(i for f in tf for i in f))); N=vnorm(c,TI)[ids]; N*=np.sign((N*(c[ids]-[0,1.2,0])).sum()); H=Head(name,cfg,(c[ids],N)); S=STY[WHOSE[name]]; rng=np.random.default_rng(11)
    h=coils(H,S,rng) if WHOSE[name]=='coils' else cards(H,S,rng); r=H.r
    # hair roots on the scalp, and the shade hair throws on the skin next to it
    sk=PART==SKIN; pp=r['p0'][:len(SRC)]; d,e=angles(pp,H.c); rt=np.clip((e-lineh(S['line'],d)+2.5)/7,0,1)*(np.linalg.norm(pp-H.c,axis=1)<.16)*(e>-45); ear=(np.abs(pp[:,0])>.080)&(np.abs(pp[:,1]-(H.c[1]-.05))<.055)&(np.abs(pp[:,2]-H.c[2])<.05); rt=np.where(ear,0,rt)
    r['col'][:len(SRC),3]=np.where(sk,rt,0)
    T=cKDTree(h['p']); nb=T.query_ball_point(pp+r['n0'][:len(SRC)]*.010+np.array([0,.010,0]),.020,return_length=True); occ=1-.42*np.clip(nb/60,0,1); r['col'][:len(SRC),1]=np.where(sk,r['col'][:len(SRC),1]*occ,r['col'][:len(SRC),1])
    save(name,r)
    w=np.zeros((len(h['p']),4)); hd=np.clip((h['p'][:,1]-1.40)/.16,.25,1); w[:,0]=hd;w[:,1]=1-hd; ix=np.tile([HEAD,CHEST,0,0],(len(w),1))
    with open(f'{O}/{name}_hair.bin','wb') as f:
        f.write(struct.pack('<2i',len(h['p']),len(h['i'])))
        for a in (h['p'],h['n'],np.column_stack([h['t'],np.ones(len(w))]),h['uv'],h['c']): f.write(a.astype('<f4').tobytes())
        f.write(ix.astype('<i4').tobytes());f.write(w.astype('<f4').tobytes());f.write(h['i'].astype('<i4').tobytes())
    print(name,'hair tris',len(h['i']))
if __name__=='__main__':
    for n in sys.argv[1:] or PEOPLE: run(n)
