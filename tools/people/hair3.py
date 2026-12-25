"""Hair as one solid shape: the combed strands are flattened onto a light shell as paint."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import groom as GR
from groom import *
from PIL import Image
from scipy.ndimage import gaussian_filter as GF, distance_transform_edt, map_coordinates, binary_opening, binary_closing
F3=WORK+'/old'; TW=TH=512
COL={'boy':(.17,.10,.06),'girl':(.40,.25,.12),'man':(.34,.31,.29),'boy2':(.075,.055,.045),'woman':(.30,.14,.08)}
strands=np.asarray(Image.open(HERE+'/src/hair.png').convert('RGBA'),float)/255
def run3(name):
    cfg=PEOPLE[name]; o,q,P,s,c,tf=build(name,cfg,**CLOTHES[name]); ids=np.array(sorted(set(i for f in tf for i in f))); N=vnorm(c,TI)[ids]; N*=np.sign((N*(c[ids]-[0,1.2,0])).sum()); H=Head(name,cfg,(c[ids],N)); S=dict(STY[WHOSE[name]]); rng=np.random.default_rng(11)
    h=coils(H,S,rng) if WHOSE[name]=='coils' else cards(H,S,rng); p,uv,T,col=h['p'],h['uv'],h['i'],h['c']
    K=26; a,b=np.meshgrid(np.linspace(0,1,K),np.linspace(0,1,K)); m=a+b<=1.0001; a,b=a[m],b[m]; w=np.stack([1-a-b,a,b],1); X=np.einsum('kj,tjc->tkc',w,p[T]).reshape(-1,3); U=np.einsum('kj,tjc->tkc',w,uv[T]).reshape(-1,2); C=np.einsum('kj,tjc->tkc',w,col[T]).reshape(-1,4)
    tx=strands[np.clip((U[:,1]*1024).astype(int),0,1023),np.clip((U[:,0]*1024).astype(int),0,1023)]; k=tx[:,3]>.45; X,C,tx=X[k],C[k],tx[k]
    bot=H.c[1]-X[:,1].min(); bot=max(bot,.02)+.004; VM=.52
    def param(X):
        d=X-H.c; az=np.arctan2(d[:,0],-d[:,2]); r=np.linalg.norm(d,axis=1); rh=np.hypot(d[:,0],d[:,2]); el=np.arcsin(np.clip(d[:,1]/r,-1,1)); v=np.where(d[:,1]>=0,(1-el/(np.pi/2))*VM,VM+(1-VM)*(-d[:,1]/bot)); return az/(2*np.pi)+.5,v,np.where(d[:,1]>=0,r,rh)
    u,v,r=param(X); iu=np.clip((u*TW).astype(int),0,TW-1); iv=np.clip((v*TH).astype(int),0,TH-1); order=np.argsort(r); key=iv*TW+iu
    sh=np.zeros(TW*TH); R=np.zeros(TW*TH); idv=np.zeros(TW*TH); sh[key[order]]=(tx[order,0]*(.55+.45*C[order,0])); R[key[order]]=r[order]; idv[key[order]]=C[order,1]; mk=R.reshape(TH,TW)>0; sh=sh.reshape(TH,TW);R=R.reshape(TH,TW);idv=idv.reshape(TH,TW)
    wrap=lambda z,n=64: np.hstack([z[:,-n:],z,z[:,:n]])
    top=np.arange(TH)<TH*.10; mk[top]|=mk[top].any(1)[:,None]>0        # the crown has few samples for its width
    mw=wrap(mk); mw=binary_closing(mw,iterations=3); from scipy.ndimage import label as LB; lb,_n=LB(~mw); cnt=np.bincount(lb.ravel()); mw=mw|((cnt[lb]<900)&(lb>0)); lone=binary_opening(mw,iterations=1); ii=distance_transform_edt(wrap(R)==0,return_distances=False,return_indices=True); Rw=wrap(R)[ii[0],ii[1]]; sw=wrap(sh)[ii[0],ii[1]]; iw=wrap(idv)[ii[0],ii[1]]
    mf=mw.astype(float); g=lambda z,s: GF(z*mf,s)/np.maximum(GF(mf,s),1e-3)
    Rs=np.maximum(g(Rw,9),0); Rm=g(Rw,3); lump=(Rm-g(Rw,14))
    edge=distance_transform_edt(mw)
    # paint: strands, depth between locks, one soft sheen across the crown
    vv=(np.arange(TH)/TH)[:,None]; gy=np.gradient(GF(Rw,5),axis=0); sheen=np.exp(-((vv-.27)/.085)**2)+.35*np.exp(-((vv-.60)/.10)**2); sf=sw-g(sw,7)
    lig=.62+.9*sf+34*lump*.55+(.42*sheen)*(.6+1.2*np.clip(sw,0,1))*(0 if name=='boy2' else 1)-.20*np.clip((vv-.55)/.45,0,1); lig*=.55+.45*np.clip(edge/9,0,1) if name not in('boy2',) else 1.
    if name=='boy2': lig=  .85+.28*np.clip(GF(np.random.default_rng(3).standard_normal(sw.shape),(2.2,1.8))*6,-1,1)+.8*sf
    lig=np.clip(lig*1.12,.10,1.9); base=np.array(COL[name]); cc=base*(lig[...,None]*np.array([1.0,.98,.96])); cc=cc*(1+.16*(iw-.5))[...,None]; cc+=np.clip(lig-1.05,0,1)[...,None]*np.array([.20,.17,.13])
    al=np.clip(GF(mf,.8)*1.0,0,1); im=np.dstack([np.clip(cc,0,1),al])[:,64:-64]
    Image.fromarray((im*255).astype(np.uint8),'RGBA').save(f'{F3}/{name}_hair.png',optimize=True)
    # the shell
    nu,nv=44,24 if name in('girl','woman') else 20; us=np.linspace(0,1,nu+1); vs=np.linspace(0,1,nv+1)**1.0; uu,vg=np.meshgrid(us,vs); at=lambda z: map_coordinates(z,[vg.ravel()*(TH-1),uu.ravel()*TW+64],order=1,mode='nearest')
    rr=at(Rs); e=at(edge); A=(uu.ravel()-.5)*2*np.pi; V=vg.ravel(); el=np.pi/2*(1-np.minimum(V/VM,1)); dy=-(np.maximum(V-VM,0)/(1-VM))*bot; rh=np.where(V<=VM,rr*np.cos(el),rr); y=np.where(V<=VM,rr*np.sin(el),dy); Q=H.c+np.column_stack([np.sin(A)*rh,y,-np.cos(A)*rh])
    if name=='boy2':
        pass
    dd,nn=H.out(Q); thin=np.clip(1-e/16,0,1); low=np.maximum(.004-dd,0); Q+=nn*low[:,None]; pull=np.clip(dd-.007,0,.02)*thin*(V<VM+.12); Q-=nn*pull[:,None]
    G_=np.arange((nu+1)*(nv+1)).reshape(nv+1,nu+1); t=[]; mm=np.hstack([mk]); mclosed=mw[:,64:-64]
    for i in range(nv):
        for j in range(nu):
            if mclosed[int(vs[i]*TH):int(vs[i+1]*TH)+1,int(us[j]*TW):int(us[j+1]*TW)+1].any(): x=G_[i,j],G_[i,j+1],G_[i+1,j+1],G_[i+1,j]; t+=[(x[0],x[1],x[2]),(x[0],x[2],x[3])]
    t=np.array(t); n=np.zeros_like(Q); cr=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]])
    for k in range(3): np.add.at(n,t[:,k],cr)
    G0=n.reshape(nv+1,nu+1,3); se=G0[:,0]+G0[:,-1]; G0[:,0]=se;G0[:,-1]=se; G0[0]=G0[0].sum(0); n=G0.reshape(-1,3); n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
    if ((Q-H.c)*n).sum()<0: n=-n; 
    if (cr*n[t[:,0]]).sum()>0: t=t[:,::-1]
    us_,inv=np.unique(t,return_inverse=True); t=inv.reshape(-1,3); Q,n=Q[us_],n[us_]; UV_=np.column_stack([uu.ravel(),vg.ravel()])[us_]; w=np.zeros((len(Q),4)); hd=np.clip((Q[:,1]-1.40)/.16,.25,1); w[:,0]=hd;w[:,1]=1-hd; ix=np.tile([HEAD,CHEST,0,0],(len(w),1))
    with open(f'{F3}/{name}_hair.bin','wb') as f:
        f.write(struct.pack('<2i',len(Q),len(t)))
        for z in (Q,n,np.column_stack([n,np.ones(len(w))]),UV_,np.ones((len(w),4))): f.write(z.astype('<f4').tobytes())
        f.write(ix.astype('<i4').tobytes());f.write(w.astype('<f4').tobytes());f.write(t.astype('<i4').tobytes())
    # the head itself, with the scalp painted under the hair line
    r=H.r; sk=PART==SKIN; pp=r['p0'][:len(SRC)]; d_,e_=angles(pp,H.c); rt=np.clip((e_-lineh(S['line'],d_)+1.5)/5,0,1)*(np.linalg.norm(pp-H.c,axis=1)<.16)*(e_>-45); ear=(np.abs(pp[:,0])>.080)&(np.abs(pp[:,1]-(H.c[1]-.05))<.055)&(np.abs(pp[:,2]-H.c[2])<.05); r['col'][:len(SRC),3]=np.where(sk,np.where(ear,0,rt),0)
    TT=cKDTree(Q); dn,_=TT.query(pp); r['col'][:len(SRC),1]=np.where(sk,1-.38*np.clip(1-dn/.026,0,1),r['col'][:len(SRC),1]); save(name,r,f'{F3}/{name}_head.bin')
    print(name,'shell tris',len(t),'head',len(r['tr']))
if __name__=='__main__':
    for n in sys.argv[1:] or PEOPLE: run3(n)
