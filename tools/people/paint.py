import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
from ao import *
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter as G, distance_transform_edt
W=1024
def raster(attrs):
    """attrs: (render verts, k) -> image (W,W,k), mask"""
    img=np.zeros((W,W,attrs.shape[1]),np.float32);m=np.zeros((W,W),bool)
    sel=PART[TRIS[:,0]]==SKIN
    # inside of the lids under the outer skin
    for t in np.vstack([TRIS[sel][::-1]]):
        p=UV[t]*W-0.5
        for off in ((0,) if p[:,0].max()<W else (0,-W)):
            q=p+[off,0]
            x0,y0=np.floor(q.min(0)).astype(int);x1,y1=np.ceil(q.max(0)).astype(int)
            x0=max(x0,0);y0=max(y0,0);x1=min(x1,W-1);y1=min(y1,W-1)
            if x1<x0 or y1<y0: continue
            X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
            a,b,c=q; D=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(D)<1e-9: continue
            wb=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/D; wc=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/D; wa=1-wb-wc
            k=(wa>=-.02)&(wb>=-.02)&(wc>=-.02)
            img[Y[k],X[k]]=(wa[k][:,None]*attrs[t[0]]+wb[k][:,None]*attrs[t[1]]+wc[k][:,None]*attrs[t[2]]);m[Y[k],X[k]]=True
    i=distance_transform_edt(~m,return_distances=False,return_indices=True)
    return img[i[0],i[1]],m
rng=np.random.default_rng(1994)
def noise(s,sy=None):
    n=G(rng.standard_normal((W,W)),(sy or s,s),mode='wrap'); return n/n.std()
def bell(x): return np.exp(-x*x)
def step(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def main():
    v=AVG-np.array([0,EY(AVG)[1],0]) # eye level = 0
    n=normals(AVG); A=ao(AVG,n)
    big=99.
    lr=np.array([lipring.get(i,big) for i in range(len(v))],float); er=np.array([eyering.get(i,big) for i in range(len(v))],float)
    sk=np.array([1.0 if i in sockring and i not in eyeseam else 0.0 for i in range(len(v))])
    at=np.column_stack([v,A,np.minimum(lr,12),np.minimum(er,12),n,sk])[SRC]
    img,m=raster(at); np.savez_compressed(WORK+'/raster2.npz',img=img,m=m)
    return img,m
if __name__=='__main__':
    img,m=main()
    Image.fromarray((np.hstack([img[...,3],img[...,4]/12,img[...,5]/12,m*1.0])*255).clip(0,255).astype(np.uint8)).resize((2048,512)).save(WORK+'/raster.png')
