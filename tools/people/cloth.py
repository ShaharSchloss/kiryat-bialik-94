"""A small cloth simulation: loose garments settle on the body, and their real folds are baked into paint."""
import numpy as np, sys
from scipy.spatial import cKDTree
def subdivide(F):
    """Quads (n,4) -> 4 quads each; returns faces, weights as (parents list)."""
    F=np.asarray(F); n=F.max()+1; E=np.sort(np.stack([F,np.roll(F,-1,1)],2).reshape(-1,2),1); U,inv=np.unique(E,axis=0,return_inverse=True); inv=inv.reshape(-1).reshape(F.shape)+n
    c=np.arange(len(F))+n+len(U); m=[inv[:,k] for k in range(4)]; a=[F[:,k] for k in range(4)]
    G=np.stack([np.stack([a[0],m[0],c,m[3]],1),np.stack([m[0],a[1],m[1],c],1),np.stack([c,m[1],a[2],m[2]],1),np.stack([m[3],c,m[2],a[3]],1)],1).reshape(-1,4)
    def up(x): return np.concatenate([x,x[U].mean(1),x[F].mean(1)])
    return G,up
def halfedges(F):
    n=len(F); a=F.reshape(-1); b=np.roll(F,-1,1).reshape(-1); nxt=(np.arange(4*n).reshape(n,4)[:,[1,2,3,0]]).reshape(-1); N=F.max()+1
    key=a.astype(np.int64)*N+b; o=np.argsort(key); rk=b.astype(np.int64)*N+a; p=np.searchsorted(key[o],rk); p=np.clip(p,0,len(o)-1); tw=np.where(key[o][p]==rk,o[p],-1)
    # straight on across the next vertex
    t=tw[nxt]; cont=np.where(t>=0,nxt[t],-1); return a,b,tw,cont
def vn(p,F):
    c=np.cross(p[F[:,2]]-p[F[:,0]],p[F[:,3]]-p[F[:,1]]); n=np.zeros_like(p)
    for k in range(4):
        for j in range(3): n[:,j]+=np.bincount(F[:,k],c[:,j],len(p))
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-12)
def settle(X,F,rest,pin,body,bn,gap,it=700,grav=2.2e-5,seed=0,bend=.35,log=None):
    """X start, rest target length function(a,b)->scale of the start length, pin weights 0..1 (1 = fixed)."""
    r=np.random.default_rng(seed); a,b,tw,cont=halfedges(F); u=(tw<0)|(np.arange(len(a))<tw); A,B=[a[u]],[b[u]]; D1=np.stack([F[:,0],F[:,2]],1); D2=np.stack([F[:,1],F[:,3]],1); D=np.vstack([D1,D2])
    L0=lambda i,j: np.linalg.norm((X[i]-X[j])*rest(.5*(X[i]+X[j])),axis=1)
    # longer reaches keep small ripples out, so folds come at the size of folds
    h=np.arange(len(a)); reach=[]; e=h.copy(); ok=np.ones(len(h),bool)
    for k in range(1,7):
        e=np.where(ok,cont[e],-1); ok&=e>=0; e=np.where(ok,e,0)
        if k in(1,3,5): i,j=a[ok],b[e[ok]]; q=i<j; reach.append((i[q],j[q],k+1))
    S=[(A[0],B[0],L0(A[0],B[0]),.9,False),(D[:,0],D[:,1],L0(D[:,0],D[:,1]),.35,False)]
    for i,j,k in reach: S.append((i,j,L0(i,j)*{2:.985,4:.93,6:.86}[k],bend*{2:1.,4:.8,6:.6}[k],True))
    n=len(X); w=1-pin; deg=np.zeros(n)
    for i,j,*_ in S[:2]: deg+=np.bincount(i,minlength=n)+np.bincount(j,minlength=n)
    x=X+r.normal(0,.0010,X.shape)*w[:,None]; v=np.zeros_like(x); T=cKDTree(body); x0=X.copy()
    for t in range(it):
        if t%8==0: d,ix=T.query(x,k=3); W=1/(d+.004); W/=W.sum(1,keepdims=True); bp=(body[ix]*W[...,None]).sum(1); bb=(bn[ix]*W[...,None]).sum(1); bb/=np.maximum(np.linalg.norm(bb,axis=1,keepdims=True),1e-9)
        v=v*.96; v[:,1]-=grav*(.12 if t<it*.55 else .75); p=x+v*w[:,None]
        for (i,j,L,k,low) in S:
            d=p[j]-p[i]; l=np.sqrt((d*d).sum(1))+1e-9; c=(l-L)/l
            if low: c=np.minimum(c,0)
            wi,wj=w[i],w[j]; s=wi+wj+1e-9; g=d*(c*k)[:,None]; dx=np.empty_like(p)
            ci,cj=wi/s,wj/s; m=(c!=0) if low else None; cnt=np.bincount(i,m,n)+np.bincount(j,m,n)
            for z in range(3): dx[:,z]=np.bincount(i,g[:,z]*ci,n)-np.bincount(j,g[:,z]*cj,n)
            p+=dx/np.maximum(cnt,1)[:,None]*1.6
        dd=((p-bp)*bb).sum(1); push=np.maximum(gap-dd,0); p+=bb*(push*w)[:,None]
        nv=p-x; touching=push>0; nv[touching]*=.35; sp=np.linalg.norm(nv,axis=1,keepdims=True); nv*=np.minimum(1,.006/np.maximum(sp,1e-9)); x=x+nv; v=nv
        if log and t%100==0: print(log,t,np.linalg.norm(nv,axis=1).mean()*1000,flush=True)
    return x
