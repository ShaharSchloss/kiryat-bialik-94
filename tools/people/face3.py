"""One small painted picture per face: planes, brow shadow, brows and lips laid on like paint."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
from skin import *
from head2 import *
F3=WORK+'/old'; os.makedirs(F3,exist_ok=True)
LOOK={'boy':dict(skin=(.80,.60,.47),lip=(.66,.40,.34),hair=(.15,.09,.055),brow=1.35,age=0,beard=.0,red=.55),
 'girl':dict(skin=(.84,.65,.53),lip=(.74,.40,.37),hair=(.34,.21,.10),brow=1.05,age=0,beard=0,red=.7),
 'man':dict(skin=(.76,.56,.44),lip=(.60,.38,.32),hair=(.24,.20,.17),brow=1.25,age=1.0,beard=.9,red=.6),
 'boy2':dict(skin=(.47,.31,.22),lip=(.44,.25,.21),hair=(.06,.045,.04),brow=1.3,age=0,beard=.0,red=.35),
 'woman':dict(skin=(.80,.61,.49),lip=(.70,.30,.29),hair=(.26,.12,.07),brow=1.05,age=.55,beard=0,red=.6)}
def sm(a,b,t): t=np.clip((t-a)/(b-a),0,1); return t*t*(3-2*t)
def paint(name):
    c=LOOK[name]; r=export(name,PEOPLE[name]); n=r['n0'][:len(SRC)]; img,_=raster(np.column_stack([n]+[np.zeros((len(n),1))])); n=np.dstack([G(img[...,k],1.6) for k in range(3)]); n/=np.linalg.norm(n,axis=2,keepdims=True)+1e-6
    up,fr,sd=n[...,1],-n[...,2],np.abs(n[...,0]); t=.62*up+.60*fr+.10; lowf=G(t,46); det=t-lowf
    neck=step(-1.45,-1.75,y+.25*ax); t=t*(1-neck)+.55*neck; det=det*(1-neck)
    s=1.05*det+.42*(t-.45)                                   # planes, then the whole form
    face=(z>.6)
    s-=.50*blob(.27,.115,.155,.050)*1.0+.20*blob(.115,.03,.05,.10)     # under the brow, inner corners
    s-=.30*blob(.10,-.30,.030,.17)-.16*blob(0,-.30,.040,.22)            # the sides and the ridge of the nose
    s-=.42*blob(.0,-.575,.10,.030)+.55*blob(.065,-.575,.030,.018)       # below the nose
    s-=.45*blob(0,-1.005,.13,.040)+.14*blob(.30,-.80,.05,.09)           # below the lip, mouth corners
    s-=.24*blob(.56,-.62,.13,.24)-.22*blob(.42,-.28,.13,.075)           # hollow and top of the cheek
    s-=.22*blob(.26,-.165,.13,.035)-.12*blob(0,.45,.30,.16)-.16*blob(0,-1.16,.10,.06)
    s-=.60*c["age"]*np.clip(age_*.6,0,1)
    s+=.012*noise(2.5)+.028*noise(9,6)
    sk=np.array(c['skin']); dark=sk*np.array([.50,.36,.32]); mid=sk; hi=np.clip(sk*1.12+.05,0,1)
    a=sm(.10,-.70,s)[...,None]; b=sm(.05,.52,s)[...,None]; col=mid*(1-a)+dark*a; col=col*(1-b*.62)+hi*b*.62
    col*=1-np.clip(red*c['red'],0,1)[...,None]*np.array([-.02,.20,.20])
    col=col*(1-(lips*.72)[...,None])+np.array(c['lip'])*(.62+.55*np.clip(.5+s*.9,0,1))[...,None]*(lips*.72)[...,None]
    col*=(1-.70*line*(lr<5))[...,None]*(1-.62*bell((er-.2)/1.0)*np.where(upper,1,.40)*(z>.6))[...,None]
    col=col*(1-(beard*c['beard']*.55)[...,None])+col*np.array([.62,.66,.72])*(beard*c['beard']*.55)[...,None]
    bw=np.clip((brow*.75+.75*G(soft,1.5))*c['brow'],0,.93)[...,None]; col=col*(1-bw)+np.array(c['hair'])*.75*bw
    im=Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)); im.resize((512,512),Image.LANCZOS).save(f'{F3}/{name}_face.png',optimize=True); return im
age_=age; line=line
if __name__=='__main__':
    P=[paint(n) for n in PEOPLE]; s_=Image.new('RGB',(2000,800))
    for i,p in enumerate(P): s_.paste(p.crop((230,130,794,900)).resize((400,546)),(i*400,0))
    s_.save(WORK+'/s3/fp.png')
