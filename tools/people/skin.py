import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
from paint import *
from scipy.spatial import cKDTree
import os
OUT=WORK+'/f3'
if not os.path.exists(WORK+'/raster2.npz'): main()
Z=np.load(WORK+'/raster2.npz');I,M=Z['img'],Z['m']
x,y,z,A,lr,er,nx,ny,nz,sk=[I[...,k] for k in range(10)]
ax=np.abs(x)
def blob(cx,cy,sx,sy,sym=True): return bell(((ax if sym else x)-cx)/sx)*bell((y-cy)/sy)*(z>0.6)
front=(z>0.75)&(ax<0.85)&(np.abs(y)<1.2)
rows,cols=np.nonzero(front); T=cKDTree(np.column_stack([x[front],y[front]]))
def px(p):
    k=T.query(p)[1]; return cols[k]+0.5,rows[k]+0.5
SS=4
def strokes(paths,widths,vals,blur=0.0):
    im=Image.new('L',(W*SS,W*SS),0);d=ImageDraw.Draw(im)
    for p,w,val in zip(paths,widths,vals): d.line([(a*SS,b*SS) for a,b in p],fill=int(val),width=max(1,int(round(w*SS))))
    a=np.asarray(im.resize((W,W),Image.LANCZOS),float)/255
    return G(a,blur) if blur else a
# --- brows: short hairs along a curve, fanning out
def curve(P,t):
    P=np.array(P,float);s=np.linspace(0,1,len(P));return np.column_stack([np.interp(t,s,G(np.interp(np.linspace(0,1,101),s,P[:,k]),6,mode='nearest')[np.round(s*100).astype(int)] if 0 else P[:,k]) for k in range(2)])
def bez(P,t):
    P=np.array(P,float); t=np.atleast_1d(t)[:,None]
    return (1-t)**3*P[0]+3*(1-t)**2*t*P[1]+3*(1-t)*t*t*P[2]+t**3*P[3]
BROW=[(0.120,0.165),(0.24,0.215),(0.41,0.240),(0.545,0.135)]
paths=[];wd=[];vl=[]
for s in (-1,1):
    for _ in range(620):
        t=rng.beta(1.05,1.15); c=bez(BROW,t)[0]; tan=(bez(BROW,min(t+.02,1))[0]-bez(BROW,max(t-.02,0))[0]); tan/=np.linalg.norm(tan)
        half=np.interp(t,[0,.12,.5,.8,1],[.020,.037,.031,.019,.006])
        off=rng.normal(0,.5)*half; nrm=np.array([-tan[1],tan[0]]); p=c+nrm*off
        lean=np.interp(t,[0,.2,1],[1.15,.55,.12])*(1 if off<half*.2 else .3)
        dr=tan*np.cos(lean)+nrm*np.sin(lean); L=rng.uniform(.03,.055)*np.interp(t,[0,.3,1],[.9,1,.7])
        q=[p,p+dr*L*.5,p+dr*L+tan*L*.12]
        paths.append([px((s*a,b)) for a,b in q]); wd.append(rng.uniform(.55,1.0)); vl.append(rng.uniform(80,205)*np.interp(t,[0,.18,.7,1],[.62,1,1,.8]))
brow=strokes(paths,wd,vl)
t=np.linspace(0,1,40);C=bez(BROW,t);Tb=cKDTree(C);dd,ii=Tb.query(np.column_stack([ax.ravel(),y.ravel()]));hw=np.interp(t[ii],[0,.12,.5,.8,1],[.018,.034,.030,.018,.006])
soft=(np.exp(-(dd/hw)**2*.9)).reshape(W,W)*(z>0.6)
brow=np.clip(brow*0.95+0.30*G(soft,2.2),0,1)
# --- lash line and lids
upper=y>0.0
lash=bell((er-0.4)/0.9)*np.where(upper,1.0,0.45)*(z>0.6)
# --- lips
corner=np.clip((ax-0.17)/0.10,0,1)
lips=1-step(5.7-1.6*corner,7.3-1.4*corner,lr+0.18*noise(2)); lips*= (z>.6); lips=G(lips,2.6)
line=bell(lr/1.2)
creases=np.sin(cols.max()*0+np.arange(W)[None,:]*0.55+2.2*noise(9,14))*0.5+0.5
# --- shade
A=np.where(lr<5,np.maximum(A,0.78),A)
sh=0.80*np.clip(A,0,1)**0.85
sh=sh*(1+0.010*noise(1.0)+0.012*noise(3.5)+0.010*noise(12))
sh*=1-0.30*lash-0.45*bell(er/0.8)*np.where(upper,1,.35)*(z>.6)
sh*=1-0.55*line*(lr<5)
sh*=1-0.05*lips*(creases**3)*(1-line)
sh*=1-0.10*blob(0.27,-0.155,0.13,0.05)          # under the eyes
sh*=1-0.05*blob(0.25,0.09,0.17,0.06)
sh*=1+0.05*blob(0.40,-0.33,0.14,0.10)+0.05*blob(0,0.55,0.30,0.20)+0.05*blob(0,-0.36,0.035,0.24)
sh*=1-0.45*blob(0.075,-0.585,0.045,0.028)*(nz<0.75)    # nostrils
sh*=1-0.10*blob(0.17,0.05,0.07,0.09)-0.06*blob(0.30,0.10,0.18,0.05)
sh*=1-0.07*blob(0.13,-0.30,0.045,0.22)
sh*=1-0.09*blob(0.58,-0.62,0.16,0.22)
sh*=1-0.07*blob(0.70,0.30,0.14,0.25)
sh*=1-0.12*blob(0,-1.02,0.15,0.045)+0.03*blob(0,-1.2,.15,.1)
sh*=1+0.05*blob(0.26,-0.27,0.10,0.045)
# --- redness
red=0.52*blob(0.45,-0.40,0.22,0.20)+0.42*blob(0,-0.46,0.10,0.14)+0.35*blob(0.13,-0.54,0.07,0.07)+0.22*blob(0,-1.13,0.16,0.10)
red+=0.35*bell((er-1.5)/2.5)*(z>.6)+0.30*((ax>0.78)&(np.abs(y+.2)<.4))+0.10*blob(0,0.45,0.35,0.2)
red+=0.03*noise(4)+0.018*noise(14)
# --- beard shadow / age
beard=np.maximum(step(-0.55,-0.75,y-0.55*np.maximum(ax-0.45,0)*1.6)*step(-1.62,-1.30,y),0)
beard=beard*(1-lips)*step(0.0,0.5,z)*(1-0.55*blob(0.24,-0.93,.05,.10))
st=np.clip(noise(0.8)*.35+.6,0,1); beard=G(beard,5)*st
# --- bump
h=0.30*noise(1.0)+0.34*noise(2.4)+0.25*noise(5)
h=h*(1-lips)*1.0 - lips*(creases**2)*0.9 + brow*1.6
L=[]
for s in (-1,1):
    for k,(yy,am) in enumerate(((0.52,1),(0.62,1),(0.73,.8))): L.append(([( .0,yy-.015),(s*.18,yy+.005),(s*.36,yy-.02)],2.2,200*am))
    L.append(([(s*.17,-.45),(s*.25,-.56),(s*.32,-.70),(s*.345,-.86)],3.6,255))
    for a in (-.12,0.02,.18): L.append(([(s*.50,-.02+a*.3),(s*.60,-.03+a*.9)],1.4,190))
    L.append(([(s*.14,-.13),(s*.25,-.20),(s*.40,-.15)],2.0,190))
    L.append(([(s*.045,.12),(s*.05,.24)],1.8,150))
def dens(P): 
    P=np.array(P);t=np.linspace(0,1,14);s=np.linspace(0,1,len(P));return [px((np.interp(a,s,P[:,0]),np.interp(a,s,P[:,1]))) for a in t]
age=strokes([dens(p) for p,_,_ in L],[w for _,w,_ in L],[c for *_,c in L],2.4)*1.25
h2=h-age*0
def save(name,ch): Image.fromarray((np.dstack(ch)*255).clip(0,255).astype(np.uint8),'RGBA').save(f'{OUT}/{name}.png',optimize=True)
gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5
s=0.42; nl=np.sqrt(1+(gx*s)**2+(gy*s)**2)
save('skin',[sh,red,lips,np.maximum(brow,0)])
save('detail',[-gx*s/nl*.5+.5, gy*s/nl*.5+.5, beard, age])
print([os.path.getsize(f'{OUT}/{n}.png')//1024 for n in ('skin','detail')])
Image.fromarray((np.hstack([sh,red,lips,brow,beard,age])[150:800]*255).clip(0,255).astype(np.uint8)).resize((3072,325)).save(WORK+'/layers2.png')
