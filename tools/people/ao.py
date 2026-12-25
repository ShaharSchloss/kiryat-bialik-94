from heads import *
def ao(v,n,extra_eyes=True,dirs=160,res=170,seed=1):
    tr=SRC[TRIS]; keep=np.isin(PART[TRIS[:,0]],[SKIN,TEETH,MOUTH]); tr=tr[keep]
    rng=np.random.default_rng(seed); r=rng.dirichlet([1,1,1],40)
    pts=np.einsum('kj,njd->nkd',r,v[tr]).reshape(-1,3)
    for c,rad in eyeballs(v):
        g=rng.standard_normal((4000,3)); g/=np.linalg.norm(g,axis=1,keepdims=True); pts=np.vstack([pts,c+g*rad])
    lo=v[tr].reshape(-1,3).min(0);c0=(lo+v[tr].reshape(-1,3).max(0))/2;R=1.75
    d=rng.standard_normal((dirs,3)); d/=np.linalg.norm(d,axis=1,keepdims=True)
    d=np.vstack([d]); acc=np.zeros(len(v));wt=np.zeros(len(v))
    q=v+n*0.018
    for a in d:
        u=np.cross(a,[0.3,0.9,0.1]);u/=np.linalg.norm(u);w=np.cross(a,u)
        def proj(p): p=p-c0; return ((p@u/R*.5+.5)*res).astype(int).clip(0,res-1),((p@w/R*.5+.5)*res).astype(int).clip(0,res-1),p@a
        x,y,z=proj(pts); buf=np.full((res,res),-9.); np.maximum.at(buf,(x,y),z)
        x,y,z=proj(q); vis=z>buf[x,y]-0.035
        cs=np.maximum(n@a,0)*(1.0+0.45*a[1]); acc+=vis*cs; wt+=cs
    return acc/np.maximum(wt,1e-6)
