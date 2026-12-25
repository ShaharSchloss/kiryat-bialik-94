"""Folds, shadows and prints painted from the simulated cloth into one picture per outfit."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import pickle, sys
from garment import *
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter as G, distance_transform_edt, zoom
import struct
W=1024
RECT={'t':(0,0,880,430),'ll':(0,440,345,580),'lr':(350,440,345,580),'sl':(700,440,155,580),'sr':(864,440,155,580)}; PATCH=(885,220,139,205); SHOE=(885,0,139,210)
def lap(F,n):
    a,b,tw,_=halfedges(F); i=np.r_[a,b]; j=np.r_[b,a]; import scipy.sparse as sp
    M=sp.csr_matrix((np.ones(len(i)),(i,j)),(n,n)); M.data[:]=1; D=sp.diags(1/np.maximum(np.asarray(M.sum(1)).ravel(),1)); return D@M
def drop(p):
    """How far down the cloth from the neck: out along the shoulder, then down."""
    return np.clip(np.hypot(p[:,0],p[:,2])-.06,0,.23)+(1.50-p[:,1])
def charts(kind,F,X,aw):
    m=X[F].mean(1); fa=aw[F].mean(1); key={};src=[];uv=[];out=np.zeros_like(F)
    for k,f in enumerate(F):
        if kind=='legs': c='ll' if m[k][0]<0 else 'lr'; s=-1 if c=='ll' else 1; ang=np.arctan2(X[f][:,2]-.0,s*(X[f][:,0]-s*.100)); v=(1.0-X[f][:,1])/.97; ref=np.arctan2(m[k][2],s*(m[k][0]-s*.100))
        elif fa[k]>.5 and m[k][1]<1.375: c='sl' if m[k][0]<0 else 'sr'; s=-1 if c=='sl' else 1; ax=.215+.10*np.clip(1.42-X[f][:,1],0,1)**1; ang=np.arctan2(X[f][:,2]+.0,s*X[f][:,0]-ax); v=(1.49-X[f][:,1])/.66; ref=np.arctan2(m[k][2],s*m[k][0]-(.215+.10*np.clip(1.42-m[k][1],0,1)))
        else: c='t'; ang=np.arctan2(X[f][:,0],-(X[f][:,2]-.0)); v=drop(X[f])/.88; ref=np.arctan2(m[k][0],-m[k][2])
        ang=ref+(ang-ref+np.pi)%(2*np.pi)-np.pi; u=.5+ang/(2*np.pi)*.93; r=RECT[c]; U=(r[0]+np.clip(u,0,1)*r[2])/W; V=(r[1]+2+np.clip(v,0,1)*(r[3]-4))/W
        for z in range(4):
            q=(f[z],c,round(U[z]*W))
            if q not in key: key[q]=len(src);src.append(f[z]);uv.append((U[z],V[z]))
            out[k,z]=key[q]
    return out,np.array(src),np.array(uv)
def raster(uv,F,A):
    img=np.zeros((W,W,A.shape[1]),np.float32); m=np.zeros((W,W),bool); T=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]); p=uv*W-.5
    a,b,c=p[T[:,0]],p[T[:,1]],p[T[:,2]]; D=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(c[:,0]-a[:,0])*(b[:,1]-a[:,1]); lo=np.floor(np.minimum(np.minimum(a,b),c)).astype(int);hi=np.ceil(np.maximum(np.maximum(a,b),c)).astype(int); ok=np.abs(D)>1e-9
    n=np.clip((hi-lo).max(1)+1,1,40)
    for s in np.unique(n[ok]):            # all triangles of one size at once
        k=np.nonzero(ok&(n==s))[0]; gy,gx=np.mgrid[0:s,0:s]; X=lo[k,0][:,None]+gx.ravel(); Y=lo[k,1][:,None]+gy.ravel()
        ak,bk,ck,d=a[k],b[k],c[k],D[k][:,None]; wb=((X-ak[:,:1])*(ck[:,1:]-ak[:,1:])-(ck[:,:1]-ak[:,:1])*(Y-ak[:,1:]))/d; wc=((bk[:,:1]-ak[:,:1])*(Y-ak[:,1:])-(X-ak[:,:1])*(bk[:,1:]-ak[:,1:]))/d; wa=1-wb-wc
        q=(wa>=-.03)&(wb>=-.03)&(wc>=-.03)&(X>=0)&(Y>=0)&(X<W)&(Y<W); i,j=np.nonzero(q); t=T[k[i]]
        img[Y[i,j],X[i,j]]=wa[i,j][:,None]*A[t[:,0]]+wb[i,j][:,None]*A[t[:,1]]+wc[i,j][:,None]*A[t[:,2]]; m[Y[i,j],X[i,j]]=True
    ii=distance_transform_edt(~m,return_distances=False,return_indices=True); return img[ii[0],ii[1]],m
def garment(name,kind):
    d=pickle.load(open(WORK+f'/w5/{name}_{kind}.pkl','rb')); y,f,F,X=d['y'],d['f'],d['F'],d['X']; n=vn(y,f); L=lap(f,len(y))
    s=[y]; z=y
    for it in range(1,61):
        z=.5*z+.5*(L@z)
        if it in(4,14,60): s.append(z)
    ns=vn(s[3],f); h=np.column_stack([((s[k]-s[k+1])*ns).sum(1) for k in range(3)])
    out=y-[0,0,0]; out=out*[1,0,1]; out/=np.maximum(np.linalg.norm(out,axis=1,keepdims=True),1e-6); key=np.array([0,.78,0])+out*.62
    base=(ns*key).sum(1); fine=((n-ns)*key).sum(1)
    F2,src,uv=charts(kind,F,X,d['aw'][:len(X)]); g=F2; U=uv; idx=None
    # the same cuts on the split mesh give the fine picture coordinates
    A=[y,n,h,base[:,None],fine[:,None],d['start'],d['aw'][:,None]]; fine_f=F2; Uh=uv; mapf=f
    for _ in range(2): fine_f,up=subdivide(fine_f); Uh=up(Uh)
    at=np.hstack(A); hiv=np.zeros(len(Uh),int); hiv[fine_f.reshape(-1)]=f.reshape(-1)
    img,m=raster(Uh,fine_f,at[hiv]); return dict(d=d,F2=F2,src=src,uv=uv,img=img,m=m,ns=ns,n=n,smooth=s[1])

rng=np.random.default_rng(94)
def noise(a,b=None):
    n=G(rng.standard_normal((W,W)),(b or a,a),mode='wrap'); return n/n.std()
def sst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def line(d,w): return np.exp(-(d/w)**2)
def shadeof(i,k):
    fine=i[...,10]-np.median(i[...,10]); f=.95*fine+52*(i[...,6]*.7+i[...,7])+16*i[...,8]*.5; return np.tanh(f*1.15)*k+.10*(i[...,9])
def ink(col,s,dark=(.36,.34,.40),light=1.0):
    """Painted light: shadows sink into their own darker tone, ridges catch the sky."""
    d=np.clip(-s,0,1)[...,None]; l=np.clip(s,0,1)[...,None]; c=col*(1-d)+col*np.array(dark)*d; return c+(np.array([1,.99,.95])-c)*l*.38*light
JEAN=(.20,.29,.45)
def legs(name,i):
    x,y,z=i[...,11],i[...,12],i[...,13]; ax=np.abs(x); front=z<0; out=ax>.10; weave=.022*noise(.7)+.03*noise(6,14)
    if name in('boy','girl'):
        c=np.array(JEAN if name=='boy' else (.17,.23,.38)); fade=.55*np.exp(-((ax-.105)/.045)**2-((y-.62)/.22)**2)*(front)+.35*np.exp(-((ax-.105)/.05)**2-((y-.50)/.07)**2)*front+.25*np.exp(-((ax-.09)/.05)**2-((y-.80)/.10)**2)*(~front); col=c+(np.array([.62,.70,.80])-c)*np.clip(fade+.05*noise(9),0,1)[...,None]*.75
        seam=(line(z-.0,.004)*out*(y<.80)); st=line(np.abs(z)-.007,.0014)*out*(y<.8)*(np.sin(y*1400)>-.2); col*=(1-.45*seam-.0*st)[...,None]; col+=(np.array([.62,.42,.20])-col)*st[...,None]*.55
        for yy in (.066,.074): st=line(y-yy,.0016)*(np.sin((x+z)*1300)>-.2); col+=(np.array([.62,.42,.20])-col)*st[...,None]*.5
        pk=line((ax-.10)*.75+(y-.90)*.9-.012,.003)*front*(y>.80)*(ax<.17)+line((y-.80)-.0,.0025)*(~front)*(np.abs(ax-.085)<.05)+line(np.abs(ax-.085)-.05,.0025)*(~front)*(y>.80)*(y<.90); col*=(1-.5*np.clip(pk,0,1))[...,None]; fly=line(x-.012*0,.003)*front*(y>.80); col*=(1-.45*fly)[...,None]
    elif name=='man':
        c=np.array([.47,.41,.27]); col=c*(1+.05*noise(8,20))[...,None]; crease=line(ax-.102,.004)*front*(y<.80); col*=(1+.13*crease)[...,None]; pk=line((ax-.13)*.8+(y-.88)*.55,.003)*front*(y>.80); col*=(1-.4*pk-.35*line(x,.003)*front*(y>.80))[...,None]; b=(np.abs(ax-.085)<.055)*line(y-.835,.0025)*(~front); col*=(1-.5*b)[...,None]
    elif name=='boy2':
        c=np.array([.17,.17,.19]); col=np.ones((W,W,1))*c; s=(np.abs(z)<.012)*out; col+=(np.array([.80,.80,.78])-col)*s[...,None]*.9; col*=(1-.4*(line(np.abs(z)-.014,.002)*out))[...,None]
    else:
        c=np.array([.17,.19,.30]); col=c*(1+.05*noise(7))[...,None]
    cuff=.72+.28*sst(.045,.060,y); col=col*cuff[...,None]*(1-.35*line(y-.083,.002))[...,None]*(1+weave)[...,None]
    dirt=sst(.22,.05,y)*.16; col=col*(1-dirt)[...,None]; crotch=np.exp(-((ax)/.03)**2-((y-.79)/.05)**2); col*=(1-.45*crotch)[...,None]; inner=np.clip((.075-ax)/.05,0,1)*(y<.78); col*=(1-.38*inner)[...,None]
    return ink(np.clip(col,0,1),shadeof(i,.92))
def top(name,i):
    x,y,z,aw=i[...,11],i[...,12],i[...,13],i[...,14]; front=z<0; arm=sst(.42,.58,aw); ax=np.abs(x); weave=.018*noise(.7)+.02*noise(5); tor=arm<.5; k=.80
    seam=line(aw-.5,.055)*(y>1.20)
    if name=='boy':
        col=np.ones((W,W,1))*np.array([.80,.79,.77]); e=np.hypot((x+.075)/.050,(y-1.262)/.034)*1.; on=front&tor
        def put(m,c): 
            nonlocal col; m=np.clip(m,0,1)[...,None]; col=col*(1-m)+np.array(c)*m
        put(on*sst(1.05,.98,e),(.10,.20,.48)); put(on*sst(.86,.80,e),(.93,.70,.22)); sea=y-1.262+.010+.003*np.sin(x*260); put(on*sst(.86,.80,e)*sst(.002,-.002,sea),(.16,.42,.66)); put(on*sst(.86,.8,e)*line(sea+.008,.002),(.90,.93,.95)); r=np.hypot(x+.075,y-1.262+.008); put(on*sst(.018,.0165,r)*sst(-.002,.002,sea),(.90,.42,.12)); k=.62
        put(line(y-(1.12+.0*x),.0),(1,1,1)) if 0 else None
    elif name=='girl':
        yy=y-.55*np.clip(np.hypot(x,z)-.07,0,.13)*sst(1.30,1.42,y); s=np.sin(yy*2*np.pi/.052); w=sst(.72,.80,s); col=np.array([.66,.09,.09])*(1-w)[...,None]+np.array([.90,.86,.80])*w[...,None]; k=.80
    elif name=='man':
        c=np.array([.40,.53,.74]); st=.5+.5*np.sin(np.where(tor,x,x*1.0+z)*2*np.pi/.012); col=c*(1+.05*st)[...,None]; pl=(ax<.016)&front&tor; col*=(1+.05*pl-.35*line(ax-.017,.002)*front*tor)[...,None]
        for yy in np.arange(.93,1.44,.085): r=np.hypot(x,y-yy); b=(sst(.0075,.0060,r)*front)[...,None]; sh=(sst(.011,.006,np.hypot(x-.001,y-yy+.003))*front)[...,None]; col=col*(1-.35*sh); col=col*(1-b)+np.array([.93,.92,.88])*b
        px=np.abs(x+.080)-.048; py=np.abs(y-1.235)-.055; box=np.maximum(px,py); col*=(1-.38*line(box,.0022)*front*tor-.10*((box<0)&front&tor)*sst(1.275,1.19,y))[...,None]; col*=(1-.3*line(y-1.272,.002)*(px<0)*front*tor)[...,None]; pen=line(x+.098,.0035)*(y>1.262)*(y<1.302)*front*tor; col=col*(1-pen[...,None])+np.array([.08,.12,.35])*pen[...,None]
    elif name=='boy2':
        c=np.array([.10,.32,.19]); col=np.ones((W,W,1))*c; b=sst(.031,.029,np.abs(y-1.265)); col=col*(1-b[...,None])+np.array([.86,.86,.82])*b[...,None]; col*=(1-.4*line(np.abs(y-1.265)-.031,.002))[...,None]
        rib=((y<.955)&tor)|((y<.885)&(arm>.5)); col*=np.where(rib,.70+.30*(.5+.5*np.sin(np.where(tor,np.arctan2(x,-z)*150,(x+z)*900))),1)[...,None]; col*=(1-.4*line(y-.957,.003)*tor)[...,None]
        zp=line(x,.0045)*front*tor; col=col*(1-zp[...,None])+np.array([.70,.70,.68])*(.75+.25*np.sin(y*1500))[...,None]*zp[...,None]; col*=(1-.45*line(ax-.011,.0035)*front*tor)[...,None]; pk=line((ax-.115)+(y-1.05)*.42,.004)*front*tor*(np.abs(y-1.05)<.065); col*=(1-.65*pk)[...,None]
    else:
        c=np.array([.17,.20,.36]); col=np.ones((W,W,1))*c; pl=(ax<.014)&front&tor&(y>1.27); col*=(1-.4*line(ax-.015,.002)*front*tor*(y>1.27)-.4*line(y-1.27,.002)*(ax<.015)*front*tor)[...,None]
        for yy in(1.30,1.35,1.40): b=(sst(.0065,.005,np.hypot(x,y-yy))*front)[...,None]; col=col*(1-b)+np.array([.75,.75,.78])*b
        t=np.maximum(np.abs(x-.085)-.024,np.abs(y-1.285)-.008); b=(sst(.001,-.001,t)*front*tor)[...,None]; col=col*(1-b)+np.array([.80,.72,.42])*b
        cu=(arm>.5)*sst(.012,.008,np.abs(y-1.245)); 
    pit=np.exp(-((ax-.185)/.035)**2-((y-1.27)/.07)**2)*(tor); col*=(1-.35*pit)[...,None]*(1-.30*seam)[...,None]*(1+weave)[...,None]
    hem=line(y-.90,.0016)*tor*(name in('boy','man','woman')); col*=(1-.3*hem)[...,None]
    return ink(np.clip(col,0,1),shadeof(i,k),light=1.0 if name!='boy' else .7)
COLLAR={'boy':(.77,.76,.74),'girl':(.62,.08,.08),'man':(.43,.56,.76),'boy2':(.10,.30,.18),'woman':(.17,.20,.36)}
def person(name):
    gt,gl=garment(name,'top'),garment(name,'legs'); T_=top(name,gt['img']); L_=legs(name,gl['img']); pic=np.zeros((W,W,3)); pic[:]=COLLAR[name]
    for r in('t','sl','sr'): a,b,w_,h_=RECT[r]; pic[max(b-4,0):b+h_+4,max(a-2,0):a+w_+3]=T_[max(b-4,0):b+h_+4,max(a-2,0):a+w_+3]
    for r in('ll','lr'): a,b,w_,h_=RECT[r]; pic[b-4:b+h_+4,max(a-2,0):a+w_+3]=L_[b-4:b+h_+4,max(a-2,0):a+w_+3]
    a,b,w_,h_=PATCH; pic[b:b+h_,a:a+w_]=COLLAR[name]; return gt,gl,pic
def shoes(pic,name):
    """The shoe picture of the shared atlas, repainted in this outfit."""
    from character_rects import SHOE_A
    im=Image.open(HERE+'/src/people.png').convert('RGBA').crop(SHOE_A).resize((SHOE[2],SHOE[3]),Image.LANCZOS); q=np.asarray(im,float)/255; tint={'boy':(.88,.87,.84),'girl':(.90,.88,.86),'man':(.20,.13,.09),'boy2':(.86,.86,.88),'woman':(.16,.15,.18)}[name]; c=q[...,:3]*(1-q[...,3:])+q[...,:3]*np.array(tint)*1.25*q[...,3:]; pic[SHOE[1]:SHOE[1]+SHOE[3],SHOE[0]:SHOE[0]+SHOE[2]]=np.clip((c-.5)*1.25+.40,0,1)
def write_person(name,out):
    gt,gl,pic=person(name); shoes(pic,name); Image.fromarray((np.clip(pic,0,1)*255).astype(np.uint8)).save(f'{out}/{name}_look.png',optimize=True)
    g=capture(name); o=Out(); 
    for gg in (gl,gt):
        d=gg['d']; n=d['n']; p=.65*d['y'][:n]+.35*gg['smooth'][:n]; ns=.45*gg['ns'][:n]+.55*gg['n'][:n]; ns/=np.linalg.norm(ns,axis=1,keepdims=True); s=gg['src']; F2=gg['F2']; t=np.vstack([F2[:,[0,1,2]],F2[:,[0,2,3]]])
        p[:,1]=np.maximum(p[:,1],.035); o.add(p[s],ns[s],gg['uv'],1,np.ones(len(s)),BW[d['ids']][s],t[:,::-1])
    # collar, on the settled cloth
    top_,skinY,nk,kind,female,_=g['band']; c0=g['top'][0].copy(); c0[gt['d']['ids']]=gt['d']['y'][:gt['d']['n']]; o2=Out(); band(o2,cloth_height(c0,g['top'][2]),skinY,nk,kind,female,None); pu=((PATCH[0]+60)/W,(PATCH[1]+100)/W)
    o2.uv=[np.tile(pu,(len(p),1)) for p in o2.p]
    oc=Out(); q,n_,sf=g['skin'][0],g['skin'][1],g['skin'][2]; awm,nk=g['skin'][3],g['skin'][4]; emit(oc,q,n_,sf,awm,'skin',None,0,nk)
    pp=oc.p[0]; t_=cKDTree(pp); near=t_.query_ball_point(pp+oc.n[0]*.012,.011,return_length=True); oc.c[0][:,1]=np.clip(.8*(1.08-.55*np.clip(near/np.percentile(near,97),0,1)),0,1)
    for x_ in(o2,oc):
        for i in range(len(x_.p)): o.p.append(x_.p[i]);o.n.append(x_.n[i]);o.uv.append(x_.uv[i]);o.c.append(x_.c[i]);o.w.append(x_.w[i]);o.t.append(x_.t[i]+o.k)
        o.k+=x_.k
    print(name,write(o,f'{out}/{name}_body.bin'))
if __name__=='__main__':
    O3=WORK+'/old'; os.makedirs(O3,exist_ok=True)
    for n in sys.argv[1:] or PEOPLE: write_person(n,O3)
