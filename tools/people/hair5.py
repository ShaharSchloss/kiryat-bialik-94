"""All the haircuts: strands combed over a head (or laid out by rule), flattened to paint on one light shell each."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import sys, os
from groom import *
from PIL import Image
from scipy.ndimage import gaussian_filter as GF, distance_transform_edt, map_coordinates, binary_closing, label as LB, zoom
OUTP=WORK+'/w5/pieces'; ATL=WORK+'/w5/atlas'; AW,AH=2048,3072; TW=TH=512; VM=.52
NAMES=['crop','curtains','curls','mullet','long','pony','coils','buzz','bob','braids','receding','spikes','bowl']
BASE={n:'boy' for n in NAMES}; BASE.update(long='girl',pony='girl',bob='girl',braids='girl'); STY['receding']=STY['grey']
STY['receding']=dict(STY['grey'])
CELLH=lambda k:((k%7)*292+2,1970+(k//7)*400,288,396)
strands=np.asarray(Image.open(HERE+'/src/hair.png').convert('RGBA'),float)/255
def ruled(n,H):
    """Haircuts that follow a plain rule: how far they stand off the head, where they end, how they are combed."""
    rng=np.random.default_rng(NAMES.index(n)); ng=(40,64); v=np.linspace(0,1,ng[0]); u=np.linspace(0,1,ng[1]); bot=.16
    uu,vv=np.meshgrid(u,v); az=(uu-.5)*2*np.pi; el=np.where(vv<=VM,np.pi/2*(1-vv/VM),0); dy=-np.maximum(vv-VM,0)/(1-VM)*bot; dirs=np.stack([np.sin(az)*np.cos(el),np.sin(el),-np.cos(az)*np.cos(el)],-1); r=np.full(uu.shape,.11)
    for _ in range(14):
        p=H.c+dirs*r[...,None]+np.array([0,1,0])*dy[...,None]; d,_n=H.out(p.reshape(-1,3)); r=np.clip(r-d.reshape(r.shape)*.9,.02,.2)
    Rk=zoom(GF(r,1),(TH/ng[0],TW/ng[1]),order=1); U,V=np.meshgrid(np.arange(TW)/TW,np.arange(TH)/TH); D=np.abs(U-.5)*360; E=np.where(V<=VM,90*(1-V/VM),-np.degrees(np.arctan2((V-VM)/(1-VM)*bot,Rk))); D_s=(U-.5)*360
    edge={'buzz':EARS,'spikes':EARS,'braids':EARS,'pony':STY['long']['line'][:6]+[[92,0],[106,3],[120,-12],[140,-28],[180,-36]],'bowl':[[0,13],[35,12],[55,8],[75,5],[95,2],[120,-8],[180,-16]]}[n]; ln=lineh(edge,D)
    nz=lambda a,b: GF(rng.standard_normal((TH,TW)),(a,b),mode='wrap')*np.sqrt(a*b)*3.5; f=np.clip((E-ln)/90,0,1); fine=nz(9,1.); 
    if n=='buzz': h=.0045*np.clip(f*14,.3,1); sh=.50+.16*nz(.9,.9); mk=E>ln
    if n=='spikes':
        lock=np.abs(((D_s/17+np.round(E/13)%2*.5)%1)-.5)*2; tip=np.clip(1-lock,0,1); h=.006+(.010+.026*tip**1.3)*np.clip(f*4.5,0,1); sh=.42+.42*tip+.10*fine; mk=E>ln
    if n=='bowl': edge_=np.clip((E-ln)/9,0,1); h=.010+.019*np.sin(np.clip(f*2.2+.25,0,1)*np.pi/2)+.0*edge_; sh=.55+.13*fine+.10*nz(30,3)-.12*(1-edge_); mk=E>ln
    if n=='pony':
        t=np.array([0,np.sin(np.radians(22)),np.cos(np.radians(22))]); dd=np.stack([np.sin(np.radians(D_s))*np.cos(np.radians(E)),np.sin(np.radians(E)),-np.cos(np.radians(D_s))*np.cos(np.radians(E))],-1); a=np.arctan2(dd[...,0],dd[...,1]*t[2]-dd[...,2]*t[1]); k=rng.standard_normal(720); k=GF(k,1.1,mode='wrap'); k2=GF(rng.standard_normal(720),5,mode='wrap')*3; ix=((a/(2*np.pi)+.5)*719).astype(int); h=.0075*np.clip(f*10,.35,1)+.004*np.clip((dd@t-.85)/.15,0,1); sh=.55+.20*k[ix]+.16*k2[ix]; mk=E>ln
    if n=='braids':
        x=np.sin(np.radians(D_s))*np.cos(np.radians(E)); row=np.abs(((x*7.5+.5)%1)-.5)*2; z=E/90+np.where(D<90,D*0,2-E/45); kn=.5+.5*np.cos((np.where(D<90,E,180-E))/3.2*np.pi+np.sign(((x*7.5+.5)%1)-.5)*1.2); h=.003+.010*np.sqrt(np.clip(1-row**2,0,1))*np.clip(f*12,.4,1); sh=np.where(row>.86,.16,.40+.42*kn*(1-row**2)); mk=E>ln
    return Rk+h,sh,.5+.3*nz(12,2),mk,bot
def combed(n,H,S,rng):
    h=coils(H,S,rng) if n in('coils','curls') else cards(H,S,rng); p,uv,T,col=h['p'],h['uv'],h['i'],h['c']; Kk=22; a,b=np.meshgrid(np.linspace(0,1,Kk),np.linspace(0,1,Kk)); m=a+b<=1.0001; a,b=a[m],b[m]; w=np.stack([1-a-b,a,b],1); X=np.einsum('kj,tjc->tkc',w,p[T]).reshape(-1,3); U=np.einsum('kj,tjc->tkc',w,uv[T]).reshape(-1,2); C=np.einsum('kj,tjc->tkc',w,col[T]).reshape(-1,4)
    tx=strands[np.clip((U[:,1]*1024).astype(int),0,1023),np.clip((U[:,0]*1024).astype(int),0,1023)]; k=tx[:,3]>.45; X,C,tx=X[k],C[k],tx[k]; bot=max(H.c[1]-X[:,1].min(),.02)+.004; d=X-H.c; az=np.arctan2(d[:,0],-d[:,2]); r=np.linalg.norm(d,axis=1); rh=np.hypot(d[:,0],d[:,2]); el=np.arcsin(np.clip(d[:,1]/r,-1,1)); v=np.where(d[:,1]>=0,(1-el/(np.pi/2))*VM,VM+(1-VM)*(-d[:,1]/bot)); r=np.where(d[:,1]>=0,r,rh)
    key=np.clip((v*TH).astype(int),0,TH-1)*TW+np.clip(((az/(2*np.pi)+.5)*TW).astype(int),0,TW-1); o=np.argsort(r); sh,R,idv=np.zeros(TW*TH),np.zeros(TW*TH),np.zeros(TW*TH); sh[key[o]]=tx[o,0]*(.55+.45*C[o,0]); R[key[o]]=r[o]; idv[key[o]]=C[o,1]; sh,R,idv=[z.reshape(TH,TW) for z in(sh,R,idv)]; mk=R>0; top=np.arange(TH)<TH*.10; mk[top]|=mk[top].any(1)[:,None]; return R,sh,idv,mk,bot
def tails(n,o,H,cell):
    """The hair gathered behind: one tail from the back of the crown, or two plaits from behind the ears."""
    x,y,w,h=cell; c=H.c
    if n=='pony': runs=[[(0,.052,.080,.016),(0,.060,.104,.020),(0,.046,.128,.026),(0,.012,.140,.030),(0,-.040,.140,.031),(0,-.095,.134,.028),(0,-.145,.128,.020),(0,-.180,.125,.004)]]
    else: runs=[[(sx*(.050+.012*min(k,2)/2),-.040-.0125*k,.052+.020*min(k/4,1)+.006*np.sin(k*.4),(.0135+.0035*np.cos(k*np.pi))*(1 if k<13 else (.75 if k==13 else .25))) for k in range(15)] for sx in(-1,1)]
    m=10
    for run in runs:
        P=np.array([[a,b,d] for a,b,d,_ in run])+c; r=np.array([q[3] for q in run]); d,nn=H.out(P); P=P+nn*np.maximum(.4*r+.002-d,0)[:,None]; K=len(P); tg=np.gradient(P,axis=0); tg/=np.linalg.norm(tg,axis=1,keepdims=True); X=np.array([1.,0,0]); B=np.cross(tg,X); B/=np.linalg.norm(B,axis=1,keepdims=True); an=np.linspace(0,2*np.pi,m+1); N=np.cos(an)[None,:,None]*X+np.sin(an)[None,:,None]*B[:,None]; N[:]=N; Q=(P[:,None]+N*r[:,None,None]*np.array([1.15,1,1])).reshape(-1,3); N=N.reshape(-1,3)
        kk=np.repeat(np.arange(K),m+1)/(K-1); aa=np.tile(np.arange(m+1)/m,K); uv=np.column_stack([(x+w*(.38+.24*np.abs(aa*2-1)))/AW,(y+h*(.14+.34*kk))/AH]); sh=1-.25*np.clip(-N[:,2],0,1)-.12*(kk>.8); 
        if n=='pony': sh=np.where((kk>.10)&(kk<.17),.35,sh)
        else: sh=sh*(.80+.20*np.repeat(np.cos(np.arange(K)*np.pi),m+1))
        W=np.zeros((len(Q),13)); hd=np.clip((Q[:,1]-1.40)/.16,.25,1); W[:,HEAD]=hd; W[:,CHEST]=1-hd; I=np.arange(K*(m+1)).reshape(K,m+1); a,b,c_,d=I[:-1,:-1].ravel(),I[:-1,1:].ravel(),I[1:,1:].ravel(),I[1:,:-1].ravel(); t=np.vstack([np.column_stack([a,b,c_]),np.column_stack([a,c_,d])]); cr=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]])
        f=(cr*(N[t[:,0]]+N[t[:,1]]+N[t[:,2]])).sum(1)>0; t[f]=t[f][:,::-1]; o.add(Q,N,uv,3,sh,W,t)
def make(n):
    who=BASE[n]; cfg=PEOPLE[who]; o,q,P,s,c,tf=build(who,cfg,**CLOTHES[who]); ids=np.array(sorted(set(i for f in tf for i in f))); N=vnorm(c,TI)[ids]; N*=np.sign((N*(c[ids]-[0,1.2,0])).sum()); H=Head(who,cfg,(c[ids],N)); rng=np.random.default_rng(11); rule=n in('buzz','spikes','bowl','pony','braids')
    R,sh,idv,mk,bot=ruled(n,H) if rule else combed(n,H,STY[n],rng)
    wrap=lambda z,k=64: np.hstack([z[:,-k:],z,z[:,:k]]); mw=binary_closing(wrap(mk),iterations=3); lb,_=LB(~mw); cnt=np.bincount(lb.ravel()); mw|=(cnt[lb]<900)&(lb>0); ii=distance_transform_edt(~wrap(mk),return_distances=False,return_indices=True); Rw,sw,iw=[wrap(z)[ii[0],ii[1]] for z in(R,sh,idv)]; mf=mw.astype(float); g=lambda z,s: GF(z*mf,s)/np.maximum(GF(mf,s),1e-3)
    Rs=g(Rw,9) if not rule else g(Rw,2 if n in('spikes','braids') else 5); lump=g(Rw,3)-g(Rw,14); vv=(np.arange(TH)/TH)[:,None]; sheen=np.exp(-((vv-.27)/.085)**2)+.35*np.exp(-((vv-.60)/.10)**2); sf=sw-g(sw,7); flat=n in('coils','curls','buzz')
    if n in('coils','curls'): lig=.85+.28*np.clip(GF(np.random.default_rng(3).standard_normal(sw.shape),(2.2,1.8))*6,-1,1)+.8*sf+18*lump
    elif n=='buzz': lig=.80+.9*sf
    else: lig=.62+.9*sf+(19 if not rule else 10)*lump+(.42*sheen)*(.6+1.2*np.clip(sw,0,1))*(.4 if n=='braids' else 1)-.20*np.clip((vv-.55)/.45,0,1)
    lig=lig[tuple(distance_transform_edt(~mw,return_distances=False,return_indices=True))]; lig=np.clip(lig*1.12,.12,1.55)*(1+.16*(np.clip(iw,0,1)-.5)); im=np.clip(lig*.64,0,1)[...,None]*np.array([1.,.975,.95]); im=im[:,64:-64]; x,y,w,h=CELLH(NAMES.index(n)); pic=np.dstack([np.asarray(Image.fromarray((im[...,k]*255).astype(np.uint8)).resize((w,h),Image.LANCZOS)) for k in range(3)]+[np.full((h,w),255,np.uint8)]); np.savez_compressed(f'{ATL}/hair_{n}.npz',c=pic,rects=json.dumps({'c':[x,y,w,h]}))
    # the shell: each column of it runs from the crown to where the hair ends
    nu,nv={'spikes':(60,14),'braids':(60,10)}.get(n,(52,15 if n in('long','bob','mullet','curtains') else 12)); us=np.linspace(0,1,nu+1); end=np.zeros(nu+1); edge=distance_transform_edt(mw)
    for k,u in enumerate(us):
        col=mw[:,64+int(u*TW)-3:64+int(u*TW)+4].mean(1)>.5; gap=0; last=0
        for j in range(TH):
            if col[j]: last=j; gap=0
            else:
                gap+=1
                if gap>TH*.05 and j>TH*.12: break
        end[k]=last/TH
    end[0]=end[-1]=min(end[0],end[-1]); e0=end.copy(); D_=np.abs(us-.5)*360; short=end<VM+.16
    if n not in('spikes',): end=GF(np.r_[end[-7:-1],end,end[1:7]],1.0)[6:-6]
    end=np.where(short|(D_<40),np.minimum(end,e0+.01)-(.048 if n not in('bowl',) else 0),e0); end[0]=end[-1]=min(end[0],end[-1]); at=lambda z,u,v: map_coordinates(z,[v.ravel()*(TH-1),u.ravel()*TW+64],order=1,mode='nearest').reshape(v.shape); t_=np.linspace(0,1,nv+1); uu=np.tile(us,(nv+1,1)); vg=t_[:,None]*end[None]
    rr=at(Rs,uu,vg); A=(uu-.5)*2*np.pi; el=np.pi/2*(1-np.minimum(vg/VM,1)); dy=-(np.maximum(vg-VM,0)/(1-VM))*bot; rh=np.where(vg<=VM,rr*np.cos(el),rr); Y=np.where(vg<=VM,rr*np.sin(el),dy); G=np.stack([np.sin(A)*rh,Y,-np.cos(A)*rh],-1); G[0]=G[0].mean(0); Q=H.c+G.reshape(-1,3); dd,nn=H.out(Q); Q+=nn*np.maximum(.0035-dd,0)[:,None]
    dd,nn=H.out(Q); T=np.repeat(t_,nu+1); hang=np.tile(end,(nv+1))>VM+.18; thin=np.clip((T-.76)/.22,0,1)*np.where(hang|(n in('bowl',)),0.25,1); Q-=nn*((np.maximum(dd-.0015,0)+np.where(hang|(n=='bowl'),0,.007))*thin)[:,None]
    I=np.arange((nu+1)*(nv+1)).reshape(nv+1,nu+1); a,b,c_,d=I[:-1,:-1].ravel(),I[:-1,1:].ravel(),I[1:,1:].ravel(),I[1:,:-1].ravel(); t=np.vstack([np.column_stack([a,b,c_]),np.column_stack([a,c_,d])]); cr=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]]); ok=np.linalg.norm(cr,axis=1)>1e-10; t,cr=t[ok],cr[ok]; nm=np.zeros_like(Q); [np.add.at(nm,t[:,k],cr) for k in range(3)]; g0=nm.reshape(nv+1,nu+1,3); e_=g0[:,0]+g0[:,-1]; g0[:,0]=e_; g0[:,-1]=e_; g0[0]=g0[0].sum(0); nm=g0.reshape(-1,3); nm/=np.maximum(np.linalg.norm(nm,axis=1,keepdims=True),1e-12)
    if ((Q-H.c)*nm).sum()<0: nm=-nm
    if (cr*nm[t[:,0]]).sum()>0: t=t[:,::-1]
    UV_=np.column_stack([(x+.5+uu.ravel()*(w-1))/AW,(y+.5+vg.ravel()*(h-1))/AH]); W_=np.zeros((len(Q),13)); hd=np.clip((Q[:,1]-1.40)/.16,.25,1); W_[:,HEAD]=hd; W_[:,CHEST]=1-hd; o=Out(); o.add(Q,nm,UV_,3,np.ones(len(Q)),W_,t)
    if True:   # the inner side of what hangs free
        k=T[t].min(1)>(.45 if n in('long','bob','mullet') else .72); o.add(Q-nm*.001,-nm,UV_,3,np.full(len(Q),.45),W_,t[k][:,::-1])
    if n in('pony','braids'): tails(n,o,H,(x,y,w,h))
    print(n,write(o,f'{OUTP}/hair_{n}.bin'),'end',np.round(end[::11],2)); ld=STY[n]['line'] if n in STY else {'buzz':EARS,'spikes':EARS,'braids':EARS,'pony':STY['long']['line'],'bowl':EARS}[n]; json.dump(dict(line=[list(map(float,z)) for z in ld],head=who),open(f'{OUTP}/hair_{n}.json','w'))
import json
if __name__=='__main__':
    for n in sys.argv[1:] or NAMES: make(n)
