"""Facades and ground painted with real depth: everything is laid as relief, then lit once and turned to paint."""
import numpy as np, sys, os
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as G, zoom, map_coordinates
O=os.path.dirname(os.path.abspath(__file__))+'/../game/textures'; os.makedirs(O,exist_ok=True)
class Sheet:
    def __init__(s,w,h,ppm,base,seed):
        s.p=ppm; s.W,s.H=int(round(w*ppm)),int(round(h*ppm)); s.C=np.ones((s.H,s.W,3))*np.array(base,float); s.Z=np.zeros((s.H,s.W)); s.D=np.ones((s.H,s.W)); s.G=np.zeros((s.H,s.W)); s.r=np.random.default_rng(seed); s.w,s.h=w,h
    def noise(s,a,b=None): n=G(s.r.standard_normal((s.H,s.W)),((b or a)*s.p,a*s.p),mode='wrap'); n-=n.mean(); return n/(n.std()+1e-9)
    def sl(s,x0,y0,x1,y1):
        f=lambda v,m:int(np.clip(round(v*s.p),0,m)); return slice(f(y0,s.H),max(f(y1,s.H),f(y0,s.H)+1)),slice(f(x0,s.W),max(f(x1,s.W),f(x0,s.W)+1))
    def rect(s,x0,y0,x1,y1,z=None,c=None,add=False):
        k=s.sl(x0,y0,x1,y1)
        if z is not None: s.Z[k]=s.Z[k]+z if add else z
        if c is not None: s.C[k]=c
        return k
    def stain(s,x,y,w,l,a,c=(.55,.50,.42)):
        """A run of dirt that starts at y and fades downward."""
        X=(np.arange(s.W)/s.p-x+s.w/2)%s.w-s.w/2; Y=(np.arange(s.H)/s.p-y)%s.h; m=np.exp(-(X/w)**2)[None,:]*(np.exp(-Y/l)*(Y<l*3.5))[:,None]*a; m*=np.clip(.75+.35*s.noise(.02,.25),0,1.4); m=np.clip(m,0,1)[...,None]; s.C=s.C*(1-m)+s.C*np.array(c)*m
    def finish(s,name,light=(.55,.80),amb=.50,sharp=1.0,rough=.012,alpha=None,size=None):
        p=s.p; step=.012; dx,dy=light; S=np.zeros((s.H,s.W)); Z=s.Z+0.0      # shadows thrown by the relief, sun up and to the left
        for k in range(1,56):
            q=k*step*p; sh=np.roll(Z,(int(round(q*dy)),int(round(q*dx))),(0,1))-k*step*1.0; S=np.maximum(S,np.clip((sh-Z-.004)/.012,0,1))
        S=G(S,.7,mode='wrap'); zz=G(Z,.8,mode='wrap'); gx=(np.roll(zz,-1,1)-np.roll(zz,1,1))*.5*p; gy=(np.roll(zz,-1,0)-np.roll(zz,1,0))*.5*p; lit=np.clip(1+.40*np.tanh(gx*.9)*0-0+.42*np.tanh((gx*.55+gy*.85)*.55),.35,1.7)
        near=G(Z,.05*p,mode='wrap')-Z; ao=np.clip(1-3.0*np.clip(near,0,.12)-.8*np.clip(G(Z,.18*p,mode='wrap')-Z,0,.25),.35,1)
        L=(1-S*(1-amb))*lit*ao*GAIN.get(name,1.0); tone=np.stack([L**1.02,L**1.0,L**.93],2); C=np.clip(s.C*tone*s.D[...,None],0,1); C=np.clip(C+s.G[...,None],0,1)
        b=np.dstack([G(C[...,k],1.4,mode='wrap') for k in range(3)]); C=np.clip(C+(C-b)*.55*sharp,0,1); im=Image.fromarray((C*255).astype(np.uint8))
        if size: im=im.resize(size,Image.LANCZOS)
        im.save(f'{O}/{name}.png',optimize=True); return im
GAIN={'hood_front':1.17,'hood_side':1.17,'wall_white':1.12,'house_facade':1.05,'hood_stair':.97}
WHITE=(.80,.775,.72)
def plaster(s,age=1.0):
    s.C*=(1+.035*s.noise(.35)+.03*s.noise(1.2)+.022*s.noise(.03)+.02*s.noise(.012))[...,None]; s.Z+=.0011*s.noise(.022)+.0008*s.noise(.008)
    m=np.clip((s.noise(.45,.8)-1.05)*1.6,0,1)*.07*age; s.C*=1-m[...,None]*np.array([.7,.8,1.0])
def crack(s,x,y,n,a=.5):
    d=ImageDraw.Draw(im:=Image.new('L',(s.W,s.H),0)); 
    for _ in range(n):
        nx=x+s.r.normal(0,.05); ny=y+s.r.uniform(.03,.10); d.line([x*s.p,y*s.p,nx*s.p,ny*s.p],fill=255,width=1); x,y=nx,ny
    s.C*=1-(np.asarray(im,float)/255*a)[...,None]
def glass(s,x0,y0,x1,y1,curtain=None,seed=0):
    k=s.sl(x0,y0,x1,y1); h,w=s.Z[k].shape; yy,xx=np.mgrid[0:h,0:w]; yy=yy/max(h-1,1); xx=xx/s.p+x0; sky=np.array([.60,.74,.90])*(1-yy[...,None])+np.array([.16,.20,.25])*yy[...,None]
    ref=.5+.5*np.sin(xx*5.3+seed*2+yy*2.2); c=sky*(.45+.35*ref[...,None]*(1-yy[...,None])); roof=yy>(.52+.10*np.sin(xx*3+seed)+.05*(np.floor(xx*4+seed)%2)); c=np.where(roof[...,None],c*.62,c)
    if curtain is not None: f=.5+.5*np.sin(xx*46+3*np.sin(xx*7)); cu=np.array(curtain)*(.40+.34*f)[...,None]*(1-.35*yy[...,None]); m=((xx-x0)<(x1-x0)*.36)|((x1-xx)<(x1-x0)*.20); c=np.where(m[...,None],cu*.85+c*.25,c)
    s.C[k]=c; s.Z[k]=-.13
def window(s,x0,y0,x1,y1,shut=.4,curtain=None,bars=False,frame=(.70,.68,.63),seed=0,box=True,panes=2):
    s.rect(x0-.055,y0-.0,x1+.055,y1+.05,.022,np.array(WHITE)*.97); s.rect(x0,y0,x1,y1,-.13,(.10,.11,.13)); glass(s,x0,y0,x1,y1,curtain,seed)
    f=.05
    for a in ((x0,y0,x1,y0+f),(x0,y1-f,x1,y1),(x0,y0,x0+f,y1),(x1-f,y0,x1,y1)): s.rect(*a,-.085,frame)
    for i in range(1,panes): X=x0+(x1-x0)*i/panes; s.rect(X-.03,y0,X+.03,y1,-.080,frame)
    if box: s.rect(x0,y0,x1,y0+.17,-.02,np.array(frame)*1.02)
    ys=y0+.17; ye=ys+(y1-f-ys)*shut
    if shut>.02:
        k=s.rect(x0+f*.5,ys,x1-f*.5,ye,-.055,(.74,.715,.65)); h=s.Z[k].shape[0]; t=(np.arange(h)/s.p%.052)/.052; s.Z[k]+=(.012*np.sin(np.pi*t))[:,None]; s.C[k]*=(1-.42*(t>.86))[:,None,None]*(1+.05*s.r.standard_normal((1,s.C[k].shape[1],1)).cumsum(1)/12)
        s.rect(x0+f*.5,ye,x1-f*.5,ye+.03,-.035,(.60,.58,.53))
    s.rect(x0-.09,y1+.0,x1+.09,y1+.065,.085,np.array(WHITE)*1.02)
    if bars:
        for X in np.arange(x0+.06,x1,.115): s.rect(X-.009,y0+.02,X+.009,y1,.045,(.24,.23,.23))
        for Y in(y0+.06,(y0+y1)/2,y1-.04): s.rect(x0-.02,Y-.012,x1+.02,Y+.012,.05,(.22,.21,.21))
    for X in(x0-.04,x1+.04,x0+(x1-x0)*s.r.uniform(.2,.8)): s.stain(X,y1+.065,s.r.uniform(.02,.045),s.r.uniform(.25,.6),s.r.uniform(.45,.85))
def aircon(s,x,y):
    s.rect(x,y,x+.82,y+.55,.26,(.76,.75,.71)); k=s.sl(x+.07,y+.06,x+.55,y+.49); s.Z[k]=.235; s.C[k]=(.32,.32,.33); h=s.Z[k].shape[0]; t=(np.arange(h)/s.p%.045)/.045; s.C[k]*=(.6+.9*(t<.5))[:,None,None]; s.rect(x+.61,y+.1,x+.76,y+.45,.255,(.66,.65,.62))
    s.rect(x+.05,y+.55,x+.10,y+.66,.12,(.35,.33,.31)); s.rect(x+.70,y+.55,x+.75,y+.66,.12,(.35,.33,.31)); s.stain(x+.4,y+.58,.05,1.0,.95,(.42,.38,.33))
def pipe(s,x,w=.05,c=(.58,.55,.49),y0=0,y1=None):
    y1=y1 or s.h; k=s.rect(x-w,y0,x+w,y1,.0,c); u=np.linspace(-1,1,s.Z[k].shape[1]); s.Z[k]=(.02+w*1.3*np.sqrt(np.clip(1-u*u,0,1)))[None,:]
    for Y in np.arange(y0+.4,y1,1.5): s.rect(x-w*1.6,Y,x+w*1.6,Y+.035,w*1.6,np.array(c)*.75)
def washing(s,x,y,n=5):
    s.rect(x-.05,y,x+n*.36+.05,y+.012,.16,(.25,.25,.25)); pal=[(.75,.18,.15),(.85,.84,.80),(.18,.30,.55),(.86,.72,.35),(.32,.50,.40),(.80,.55,.55)]
    for i in range(n):
        w=s.r.uniform(.24,.33); h=s.r.uniform(.35,.62); X=x+i*.36; k=s.rect(X,y+.005,X+w,y+h,.14,pal[s.r.integers(len(pal))]); hh,ww=s.Z[k].shape; xx=np.arange(ww)/s.p; s.Z[k]+=(.018*np.sin(xx*42+i)*np.linspace(.4,1,hh)[:,None]); s.C[k]*=(.90+.16*np.sin(xx*42+i+.9))[None,:,None]
def slab(s,y,h=.14): s.rect(0,y,s.w,y+h,.035,np.array(WHITE)*.86); s.C[s.sl(0,y,s.w,y+h)]*=(1+.05*s.noise(.05))[s.sl(0,y,s.w,y+h)][...,None]
def front():
    s=Sheet(12,6,170,WHITE,5); plaster(s); u=6/512
    for f in range(2):
        for t in range(2):
            o=t*6; y=f*3; q=f*2+t
            window(s,o+.36,y+.66,o+2.62,y+2.18,shut=[.42,.08,.96,.30][q],curtain=[(.85,.80,.66),(.70,.45,.36),None,(.55,.62,.70)][q],bars=q==1,seed=q)
            window(s,o+3.82,y+.80,o+5.22,y+2.20,shut=[.12,.60,.30,.0][q],curtain=[None,(.8,.8,.75),(.82,.70,.42),(.78,.78,.72)][q],seed=q+5)
        slab(s,f*3+2.88)
    aircon(s,2.80,1.25); aircon(s,8.90,4.45); washing(s,6.45,2.38,6); 0
    pipe(s,5.70); pipe(s,11.72,.022,(.20,.19,.19)); s.rect(3.70,0,3.715,6,.012,(.18,.17,.17)); 
    for X,Y,n in((3.0,.2,9),(9.2,3.1,12),(5.45,3.4,8)): crack(s,X,Y,n)
    k=s.sl(8.75,.35,9.45,1.05); s.C[k]=s.C[k]*.4+np.array([.70,.69,.66])*.6
    for X in s.r.uniform(0,12,26): s.stain(X,s.r.choice([3.02,0.02]),s.r.uniform(.02,.12),s.r.uniform(.3,1.1),s.r.uniform(.15,.5))
    return s.finish('hood_front',size=(2048,1024))
def side():
    s=Sheet(6,6,170,WHITE,9); plaster(s,1.4)
    for f in range(2):
        window(s,1.22,f*3+.90,2.22,f*3+2.06,shut=[.35,.75][f],curtain=[(.8,.75,.6),None][f],seed=f,panes=2,bars=f==1); y=f*3; s.rect(4.22,y+1.12,4.74,y+1.58,-.09,(.09,.10,.11))
        for k in range(5): s.rect(4.22,y+1.14+k*.09,4.74,y+1.185+k*.09,-.03,(.70,.68,.62))
        s.rect(4.16,y+1.58,4.80,y+1.63,.05,WHITE); s.stain(4.5,y+1.63,.16,.7,.7); slab(s,f*3+2.88)
    pipe(s,5.60); pipe(s,3.5,.03,(.50,.47,.42)); crack(s,3.0,.3,14); crack(s,.6,3.3,10)
    for X in s.r.uniform(0,6,16): s.stain(X,s.r.choice([3.02,.02]),s.r.uniform(.03,.16),s.r.uniform(.4,1.3),s.r.uniform(.2,.6))
    return s.finish('hood_side',size=(1024,1024))
def stair():
    s=Sheet(2.4,6,200,WHITE,11); plaster(s); s.rect(.32,0,2.08,6,.05,np.array(WHITE)*.92); n=5; w=(2.08-.32)/n
    for j in range(16):
        for i in range(n):
            x,y=.32+i*w,j*6/16; k=s.rect(x+.035,y+.035,x+w-.035,y+6/16-.035,-.16,(.13,.14,.16)); hh,ww=s.Z[k].shape; yy,xx=np.mgrid[0:hh,0:ww]; d=np.abs(yy/hh-(1-xx/ww)); m=d<.09; s.Z[k]=np.where(m,-.01,s.Z[k]); s.C[k]=np.where(m[...,None],np.array(WHITE)*.88,s.C[k])
    for X in s.r.uniform(.3,2.1,9): s.stain(X,s.r.uniform(0,6),.05,.8,.5)
    return s.finish('hood_stair',size=(512,1024))
def house():
    s=Sheet(6,6,170,(.80,.70,.50),13); plaster(s)
    for f in range(2):
        window(s,.38,f*3+.58,2.60,f*3+2.12,shut=[.75,.45][f],curtain=(.8,.75,.65),seed=f); window(s,3.38,f*3+.58,5.60,f*3+2.12,shut=[.40,.0][f],curtain=[None,(.72,.60,.45)][f],seed=f+3); s.rect(0,f*3+2.86,6,f*3+3,.035,(.62,.53,.38))
    for X in s.r.uniform(0,6,16): s.stain(X,s.r.choice([3.02,.02]),s.r.uniform(.03,.12),s.r.uniform(.3,1.),s.r.uniform(.2,.5))
    return s.finish('house_facade',size=(1024,1024))
def wall(name,base,seed,panel=3.4):
    s=Sheet(7,7,146,base,seed); plaster(s,1.8); 
    for y in(1.2,4.7): s.rect(0,y,7,y+.02,-.012,np.array(base)*.72)
    for x in(1.7,5.2): s.rect(x,0,x+.018,7,-.010,np.array(base)*.76)
    for X in s.r.uniform(0,7,34): s.stain(X,s.r.choice([1.2,4.7,0,s.r.uniform(0,7)]),s.r.uniform(.02,.17),s.r.uniform(.5,1.8),s.r.uniform(.15,.62))
    for _ in range(5): crack(s,s.r.uniform(0,7),s.r.uniform(0,5),int(s.r.uniform(6,20)),.35)
    k=s.sl(2.6,2.2,3.7,3.0); s.C[k]=s.C[k]*.72+np.array(base)*.28*1.08
    return s.finish(name,size=(1024,1024))
def ribbon():
    s=Sheet(12,1.6,170,(.62,.60,.55),17); 
    for i in range(8):
        x=i*1.5; seed=i; s.rect(x+.05,.06,x+1.45,1.50,-.10,(.1,.1,.1)); glass(s,x+.05,.06,x+1.45,1.50,[None,(.80,.72,.50),None,(.55,.62,.66),(.82,.78,.66),None,(.75,.60,.42),None][i],seed)
        fr=(.66,.65,.61)
        for a in((x+.05,.06,x+1.45,.11),(x+.05,1.45,x+1.45,1.50),(x+.05,.06,x+.10,1.50),(x+1.40,.06,x+1.45,1.50),(x+.72,.06,x+.78,1.50),(x+.05,.44,x+1.45,.48)): s.rect(*a,-.05,fr)
        if i in(0,2,6):
            h=[.75,0,.45,0,0,0,.95][i]; k=s.rect(x+.09,.10,x+1.41,.10+h,-.04,(.76,.72,.60)); t=(np.arange(s.Z[k].shape[0])/s.p%.055)/.055; s.C[k]*=(1-.40*(t>.80))[:,None,None]; s.Z[k]+=(.010*np.sin(np.pi*t))[:,None]
    s.C[s.sl(0,1.50,12,1.6)]*=.75
    return s.finish('ribbon_window',size=(2048,288))
def asphalt():
    s=Sheet(6,6,170,(.335,.335,.345),21); n=s.noise(.006)*.5+s.noise(.012)*.5; s.C*=(1+.13*n+.05*s.noise(.25)+.06*s.noise(.9))[...,None]; s.Z+=.0016*n
    im=Image.new('L',(s.W,s.H),0); d=ImageDraw.Draw(im); P=[(1.0,1.2),(2.9,1.05),(3.05,2.5),(1.15,2.65)]; d.polygon([(a*170,b*170) for a,b in P],fill=255); m=G(np.asarray(im,float)/255,1); s.C*=(1-.30*m)[...,None]; e=np.abs(G(m,2)-G(m,5)); s.C*=(1-1.2*np.clip(e,0,.4))[...,None]
    for _ in range(9):          # cracks sealed with tar
        x,y,a=s.r.uniform(.3,5.7),s.r.uniform(.3,5.7),s.r.uniform(0,6.3); im=Image.new('L',(s.W,s.H),0); d=ImageDraw.Draw(im); w=int(s.r.integers(2,7))
        for _k in range(int(s.r.integers(8,26))): a+=s.r.normal(0,.45); nx,ny=x+np.cos(a)*.13,y+np.sin(a)*.13; d.line([x*170,y*170,nx*170,ny*170],fill=255,width=w); x,y=nx,ny
        s.C*=(1-.50*G(np.asarray(im,float)/255,.8))[...,None]
    for _ in range(7): x,y,r=s.r.uniform(.5,5.5),s.r.uniform(.5,5.5),s.r.uniform(.05,.28); Y,X=np.mgrid[0:s.H,0:s.W]/170.; s.C*=(1-.34*np.clip(1.2-np.hypot(X-x,(Y-y)*1.3)/r+.25*s.noise(.05),0,1))[...,None]
    pale=np.clip((s.noise(.5)-.9),0,1)*.16; s.C=s.C*(1-pale[...,None])+np.array([.52,.50,.46])*pale[...,None]
    return s.finish('asphalt',size=(1024,1024),sharp=.6)
def pavers():
    s=Sheet(2,2,256,(.62,.57,.50),23); n=8; w=2/n
    for j in range(n):
        for i in range(n):
            x=(i+(j%2)*.5)*w; red=3<=j<6; c=np.array([.60,.40,.32] if red else [.62,.58,.51])*s.r.uniform(.80,1.14)*np.array([1,s.r.uniform(.97,1.03),s.r.uniform(.94,1.04)]); t=s.r.uniform(0,.006)
            for o in(0,-2): s.rect(max(x+o+.006,0) if x+o+w>0 else 0,j*w+.006,x+o+w-.006,(j+1)*w-.006,.012+t,c) if x+o<2 and x+o+w>.01 else None
    gap=s.Z<.005; s.C[gap]=(.33,.30,.25); s.Z+=.0010*s.noise(.008); s.C*=(1+.05*s.noise(.02)+.06*s.noise(.3))[...,None]
    for _ in range(9): x,y=s.r.uniform(.1,1.9,2); Y,X=np.mgrid[0:s.H,0:s.W]/256.; s.C*=(1-.35*np.clip(1.4-np.hypot(X-x,Y-y)/.018,0,1))[...,None]
    return s.finish('sidewalk',size=(512,512))
def bark():
    s=Sheet(.9,.9,284,(.42,.35,.27),25); n=s.noise(.008,.07)+.7*s.noise(.02,.13); s.Z+=.007*np.tanh(n*1.2); s.C*=(1+.10*np.tanh(n)+.10*s.noise(.1))[...,None]; s.C[...,1]*=1+.03*s.noise(.12); return s.finish('bark',size=(256,256))
def leaves():
    W=1024; r=np.random.default_rng(27); im=Image.new('RGBA',(W,W),(40,62,24,0)); 
    for k in range(2600):
        t=k/2600; a=r.uniform(0,6.283); q=np.sqrt(r.uniform(0,1))*.93; lob=1-.16*np.cos(a*5+1)**2; x,y=W/2+np.cos(a)*q*lob*W*.49,W/2+np.sin(a)*q*lob*W*.49; up=1-(y/W); l=np.clip(.26+.62*t*.75+.34*(up-.5)+r.normal(0,.09),.10,1.0); warm=r.uniform(0,1); c=np.array([.34+.16*warm,.50+.05*warm,.16])*l*1.45; L=r.uniform(17,34); b=r.uniform(0,6.283); ca,sa=np.cos(b),np.sin(b); pts=[(-1,0),(-.35,-.34),(.35,-.30),(1,0),(.35,.30),(-.35,.34)]; P=[(x+(u*ca-v*sa)*L,y+(u*sa+v*ca)*L) for u,v in pts]; d=ImageDraw.Draw(im); col=tuple(int(np.clip(z,0,1)*255) for z in c); d.polygon(P,fill=col+(255,)); d.line([P[0],P[3]],fill=tuple(int(z*.72) for z in col)+(255,),width=2); d.polygon([P[0],P[1],P[2],P[3]],fill=tuple(min(255,int(z*1.13)) for z in col)+(255,))
    A=np.asarray(im.resize((512,512),Image.LANCZOS)).copy(); m=A[...,3]>20; from scipy.ndimage import distance_transform_edt as E; i=E(~m,return_distances=False,return_indices=True); A[...,:3]=A[i[0],i[1],:3]; Image.fromarray(A,'RGBA').save(f'{O}/leaves_card.png',optimize=True)
def concrete():
    s=Sheet(2.4,2.4,213,(.62,.60,.56),29); plaster(s,1.5); s.C*=(1+.05*s.noise(.02))[...,None]
    for y in(.0,.8,1.6): s.rect(0,y,2.4,y+.008,-.006,(.48,.46,.43))
    for X in s.r.uniform(0,2.4,10): s.stain(X,s.r.choice([0,.8,1.6]),s.r.uniform(.02,.1),.5,.4)
    return s.finish('concrete',size=(512,512))
JOB=dict(front=front,side=side,stair=stair,house=house,white=lambda:wall('wall_white',(.82,.79,.72),31),tan=lambda:wall('wall_tan',(.74,.64,.47),33),ribbon=ribbon,asphalt=asphalt,pavers=pavers,bark=bark,leaves=leaves,concrete=concrete)
if __name__=='__main__':
    for n in sys.argv[1:]: JOB[n](); print(n)
