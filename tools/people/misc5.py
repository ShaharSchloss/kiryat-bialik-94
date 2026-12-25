"""Eyes, plain cloth, shoes, bag and skirt; then everything is laid into one picture."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import glob, json
from wear import *
S=np.asarray(Image.open(HERE+'/src/people.png').convert('RGBA'),float)/255
def eye(col,n=112):
    y,x=np.mgrid[0:n,0:n]; x=(x+.5)/n*2-1; y=-((y+.5)/n*2-1); r=np.hypot(x,y); a=np.arctan2(y,x); st=lambda u,v,t:np.clip((t-u)/(v-u),0,1)**2*(3-2*np.clip((t-u)/(v-u),0,1)); f=.5+.22*np.sin(a*19+np.sin(a*6)*2.2)+.28*np.sin(a*43+r*9); k=np.clip((r-.15)/.33,0,1); c=np.array(col)*((.65+.8*f*(1-k*.6))*(1-.72*st(.62,1,k)))[...,None]; c*=(1+.9*st(.10,-.40,y)*st(.15,.3,r))[...,None]; c=c*st(.15,.195,r)[...,None]+.012; w=st(.55,.92,r)[...,None]; white=np.array([.70,.64,.585])*(1-w)+np.array([.66,.45,.40])*w; m=st(.445,.53,r)[...,None]; c=c*(1-m)+white*m; g=st(.095,.045,np.hypot(x+.13,(y-.13)*.85))[...,None]; return np.dstack([c*(1-g*.8)+g*.8*np.array([1,.98,.95]),np.zeros((n,n))])
def skirt():
    m,k=96,30; th=np.linspace(0,2*np.pi,m+1); t=np.linspace(0,1,k+1); T,V=np.meshgrid(th,t); y=.985-V*.43; w=np.interp(V,[0,.10,.28,.62,1],[.112,.122,.150,.186,.212]); d=np.interp(V,[0,.10,.28,.62,1],[.078,.086,.112,.150,.180]); fold=(np.sin(T*13+.8*np.sin(T*3))+.45*np.sin(T*23+1.3))*np.clip((V-.12)/.7,0,1)*.0085; a=np.pi/2-T; P=np.stack([np.cos(a)*(w+fold),y+.004*np.sin(T*13)*V,.004+np.sin(a)*(d+fold)],-1); return T,V,P,fold
def skirt_paint(r):
    h,w=380*2,380*2; V,U=np.mgrid[0:h,0:w]; V=V/(h-1); T=U/(w-1)*2*np.pi; fl=(np.sin(T*13+.8*np.sin(T*3))+.45*np.sin(T*23+1.3)); g=np.gradient(fl,axis=1)*w/2/np.pi/13; s=(.42*fl/1.4-.10*g)*np.clip((V-.10)/.6,0,1); p=Pic((h,w)); nz=lambda a,b=None: (lambda q:q/q.std())(G(rng.standard_normal((h,w)),(b or a,a),mode='wrap')); p.mul(1+.02*nz(.7)+.03*nz(8,20)); p.mul(1-.45*line(V-.085,.006)); p.mul(1-.35*line(V-.965,.004)); p.mul(1-.12*sst(.3,1,V)); z=line(np.abs(T-np.pi*1.0),.0)*0; return cell(p.done(np.clip(s,-1,1)),r)
def skirt_piece():
    T,V,P,f=skirt(); P=P[::3,::2]; T,V=T[::3,::2],V[::3,::2]; h,w=T.shape; I=np.arange(h*w).reshape(h,w); r=CELL['skirt']['l']; uv=np.column_stack([(r[0]+.5+T.ravel()/(2*np.pi)*(r[2]-1))/AW,(r[1]+.5+V.ravel()*(r[3]-1))/AH]); q=P.reshape(-1,3); a,b,c,d=I[:-1,:-1].ravel(),I[:-1,1:].ravel(),I[1:,1:].ravel(),I[1:,:-1].ravel(); t=np.vstack([np.column_stack([a,b,c]),np.column_stack([a,c,d])]); cr=np.cross(q[t[:,1]]-q[t[:,0]],q[t[:,2]]-q[t[:,0]]); n=np.zeros_like(q); [np.add.at(n,t[:,k],cr) for k in range(3)]; g=n.reshape(h,w,3); e=g[:,0]+g[:,-1]; g[:,0]=e; g[:,-1]=e; n=g.reshape(-1,3); n/=np.linalg.norm(n,axis=1,keepdims=True)
    if (n*(q-[0,.8,0])).sum()<0: n=-n
    if (cr*n[t[:,0]]).sum()>0: t=t[:,::-1]
    sh=np.interp(q[:,1],[.55,.60,.75,.88,.952,.995],[.94,.92,.80,.45,.08,0])*np.clip(.55+np.abs(q[:,0])/.10,0,1); w_=np.zeros((len(q),13)); r_=np.clip(.5+q[:,0]/.18,0,1); w_[:,HIPS]=1-sh; w_[:,THIGH_L]=sh*(1-r_); w_[:,THIGH_R]=sh*r_
    for s in'mf':
        z=1.03 if s=='m' else 1.; o=Out(); o.add(q*[z,1,z],n,uv,2,np.ones(len(q)),w_,t); b=V.ravel()[t].min(1)>.6; o.add(q*[z,1,z]-n*.002,-n,uv,2,np.full(len(q),.42),w_,t[b][:,::-1]); save_piece(f'{s}_skirt',o)
def old(x,y,w,h,r,con=1.0):   # shoes and bag from the old picture, with firmer light and shade
    q=S[y:y+h,x:x+w].copy(); lo=G(q[...,:3].mean(2),(8,8)); c=q[...,:3]; c=np.clip(.80*0+(c-.5)*con+.5-.06,0,1); return cell(np.dstack([c,q[...,3]]),r)
RECTS={'shoe0':(4,2772,340,212),'shoe1':(352,2772,340,212),'shoe2':(700,2772,340,212),'bag':(1284,514,250,250),'arm':(1540,514,120,250),'hand':(1048,2772,64,128),'watch':(1116,2772,64,128)}
SRC_={'shoe0':(0,864,256,160),'shoe1':(1536,256,256,160),'shoe2':(1792,256,256,160),'bag':(640,768,256,256),'arm':(512,768,128,256),'hand':(896,896,64,128),'watch':(960,896,64,128)}
def shoe(kind,r):
    """u runs round the foot: 0 outer edge, .25 the laces, .5 inner edge, .66-.84 the rubber; v from heel to toe."""
    h,w=r[3]*2,r[2]*2; V,U=np.mgrid[0:h,0:w]; V=V/(h-1); U=U/(w-1); nz=lambda a,b=None: (lambda q:q/q.std())(G(rng.standard_normal((h,w)),(b or a,a),mode='wrap'))
    side=np.abs(U-.25)/.25   # 0 on top of the foot, 1 down at the sole
    base=[np.array([.60,.59,.565]),np.array([.60,.58,.53]),np.array([.40,.265,.155])][kind]; c=np.ones((h,w,3))*base; a=np.full((h,w),1. if kind<2 else 0.)
    def put(m,col,al=0.): 
        m=np.clip(m,0,1)[...,None]; c[:]=c*(1-m)+np.array(col)*m; a[:]=a*(1-m[...,0])+al*m[...,0]
    lu=1+.025*nz(1.2)+.05*nz(14)
    if kind==0:
        put(sst(.012,.0,np.abs(V-.50-.16*(side-.5))-.085)*sst(.30,.36,side)*sst(.96,.90,side),(.12,.17,.36)); put(sst(.30,.24,V)*sst(.05,.12,side),(.12,.17,.36)); put(sst(.012,.0,np.abs(V-.74+.25*(1-side)*.2)-.006)*0,(0,0,0))
    if kind==1: put(sst(.80,.82,V)*1.,(.66,.64,.58)); put(sst(.86,.90,side),(.66,.64,.58)); lu*=1-.05*(np.sin(U*w*.8)*np.sin(V*h*.8)>0)
    if kind==2: lu*=1+.07*nz(3); put(sst(.90,.93,side),(.24,.15,.09))
    seam=lambda d: line(d,.006)
    if kind!=1: lu*=1-.42*seam(V-.78+.10*side**2)-.42*seam(V-.27-.05*side)-.38*seam(side-.30)*(V>.27)*(V<.70)
    else: lu*=1-.45*seam(V-.81)-.4*seam(side-.32)*(V>.1)*(V<.72)-.4*seam(side-.86)
    tongue=sst(.24,.20,side)*(V>.22)*(V<.70); lu*=1-.30*tongue
    for k in range(6):   # laces crossing the tongue, each with its shadow
        z=.28+k*.075
        for sg in(-1,1):
            d=np.abs(V-z-sg*(U-.25)*.55); on=sst(.27,.24,side); lu*=1-.35*line(d-.012,.010)*on; put(sst(.011,.007,d)*on,(.80,.79,.74) if kind<2 else (.62,.50,.30))
        for sg in(-1,1): lu*=1-.6*np.exp(-((U-.25-sg*.062)**2*2.6+(V-z)**2)/.00012)
    for z,s in((.655,.030),(.70,.022),(.745,.018)): lu*=1-.20*line(V-z-.02*np.sin(U*40),s*.45)*sst(1.,.4,side); lu*=1+.08*line(V-z-.022,s*.5)
    lu*=1-.42*np.clip((side-.55)/.45,0,1)**1.6; lu*=1-.35*sst(.16,.0,V); lu*=1+.10*np.exp(-((V-.88)/.05)**2)*sst(.7,.1,side)
    dust=np.clip((side-.6)/.4,0,1)*(.35+.25*nz(6)); c[:]=c*(1-.35*np.clip(dust,0,1)[...,None])+np.array([.42,.36,.28])*.35*np.clip(dust,0,1)[...,None]
    c*=lu[...,None]
    s=(U>.655)&(U<.845); q=(U-.68)/.14; rub=[np.array([.36,.35,.33]),np.array([.60,.58,.52]),np.array([.13,.11,.10])][kind]
    c[s]=(rub*(1-.22*(np.sin(V*2*np.pi*34)>.55)[...,None])*(1+.05*nz(2))[...,None])[s]; a[s]=0
    return cell(np.dstack([c,a]),r)
if __name__=='__main__':
    at=np.zeros((AH,AW,4),np.uint8); at[...]=(204,204,204,255)
    def lay(r,a):
        x,y,w,h=r; pad=2; b=np.pad(a,((pad,pad),(pad,pad),(0,0)),'edge'); y0,x0=max(y-pad,0),max(x-pad,0); b=b[y0-(y-pad):,x0-(x-pad):]; b=b[:AH-y0,:AW-x0]; at[y0:y0+b.shape[0],x0:x0+b.shape[1]]=b
    for f in sorted(glob.glob(f'{ATLAS}/*.npz')):
        z=np.load(f); R=json.loads(str(z['rects'])); [lay(R[k],z[k]) for k in R]
    lay(CELL['skirt']['l'],skirt_paint(CELL['skirt']['l'])); skirt_piece()
    for k,c in enumerate(((.20,.115,.06),(.30,.18,.09),(.34,.25,.12),(.30,.40,.42))): lay((1804+k*60,772,56,56),cell(eye(c),(0,0,56,56)))
    lay(PLAIN,np.full((60,60,4),(204,204,204,255),np.uint8)); lay(SOCK,np.full((60,60,4),(196,194,186,0),np.uint8)); lay((1672,840,40,40),np.full((40,40,4),(26,18,15,0),np.uint8))
    for k,r in RECTS.items(): lay(r,shoe(int(k[4]),r) if k[:4]=='shoe' else old(*SRC_[k],r,1.25 if k!='hand' else 1.))
    Image.fromarray(at,'RGBA').save(WORK+'/w5/people3.png',optimize=True); print(os.path.getsize(WORK+'/w5/people3.png'))
