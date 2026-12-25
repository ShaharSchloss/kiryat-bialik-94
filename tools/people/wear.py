"""Every kind of clothing, painted once in neutral light so that each wearer brings the colour, and the light meshes that wear the paint. One shared picture: people3.png."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import sys, json
import bake as K
from bake import *
AW,AH=2048,3072
ATLAS=WORK+'/w5/atlas'; PIE=WORK+'/w5/pieces'
os.makedirs(ATLAS,exist_ok=True); os.makedirs(PIE,exist_ok=True)
# where things lie in the shared picture: x, y, width, height
TOPN=['tee','shirt','sweat','striped','flannel','denim','wind','polo']; BOTN=['jeans','cargo','shorts','skirt','baggy','track']
CELL={}
for i,n in enumerate(TOPN): x,y=(i%3)*640,(i//3)*256; CELL[n]={'t':(x+2,y+2,508,252),'s':(x+516,y+2,120,252)}
for n,x in zip(['jeans','baggy','cargo','track','shorts'],range(0,1280,256)): CELL[n]={'l':(x+2,770,252,380)}
CELL['skirt']={'l':(1282,770,380,380)}
SIMOF={'tee':'tee','striped':'tee','polo':'tee','shirt':'shirt','flannel':'shirt','sweat':'sweat','wind':'sweat','denim':'denim','jeans':'jeans','cargo':'loose','track':'loose','baggy':'baggy','shorts':'shorts'}
PLAIN=(1672,772,60,60)
KEY={'t':'t','sl':'s','sr':'s','ll':'l','lr':'l'}
class Pic:
    """Colour with a mask of how much of it is the wearer's own."""
    def __init__(p,shape=(W,W)): p.c=np.ones(shape+(3,)); p.a=np.ones(shape)
    def put(p,m,c): m=np.clip(m,0,1); p.c=p.c*(1-m[...,None])+np.array(c)*m[...,None]; p.a=p.a*(1-m)
    def mul(p,f): p.c=p.c*np.asarray(f)[...,None]
    def done(p,s,light=1.):
        d=np.clip(-s,0,1)[...,None]; l=np.clip(s,0,1)[...,None]; c=p.c*(1-d)+p.c*np.array((.40,.375,.43))*d; own=c*(1+.30*l*light); fix=c+(1-c)*l*.3*light
        a=p.a[...,None]; return np.dstack([np.clip(own*.80*a+fix*(1-a),0,1),p.a])
WHITE=(.86,.85,.80)
def ptop(n,i):
    x,y,z,aw=i[...,11],i[...,12],i[...,13],i[...,14]; front=z<0; arm=sst(.42,.58,aw); ax=np.abs(x); tor=arm<.5; p=Pic(); k=.80; ft=front&tor
    p.mul(1+.020*noise(.7)+.03*noise(6)); seam=line(aw-.5,.055)*(y>1.20); L=lambda d,w,m=1.,s=.4: p.mul(1-s*line(d,w)*m)
    def buttons(ys,c,r=.0075): 
        for yy in ys: q=np.hypot(x,y-yy); p.mul(1-.35*sst(r*1.5,r*.8,np.hypot(x-.001,y-yy+.003))*front); p.put(sst(r,r*.8,q)*front,c)
    def pocket(sx,top_=1.29,h=.055,w=.048,flap=True):
        px=np.abs(x-sx)-w; py=np.abs(y-(top_-h))-h; b=np.maximum(px,py); p.mul(1-.38*line(b,.0022)*ft-.10*((b<0)&ft)*sst(top_-.015,top_-.10,y)); 
        if flap: L(y-(top_-.022),.002,(px<0)*ft,.35)
    if n=='tee':   # a print of its own: sun over water
        k=.62; q=np.hypot((x+.0)/.062,(y-1.245)/.044); on=ft*1.; p.put(on*sst(1.05,.98,q)*.92,(.12,.22,.46)); p.put(on*sst(.88,.82,q),(.93,.72,.26)); sea=y-1.245+.012+.003*np.sin(x*230); p.put(on*sst(.88,.82,q)*sst(.002,-.002,sea),(.18,.44,.66)); p.put(on*sst(.88,.82,q)*line(sea+.010,.002),(.90,.93,.95)); r=np.hypot(x,y-1.253); p.put(on*sst(.022,.020,r)*sst(-.002,.002,sea),(.90,.42,.14))
    if n=='striped':
        yy=y-.55*np.clip(np.hypot(x,z)-.07,0,.13)*sst(1.30,1.42,y); p.put(sst(.35,.55,np.sin(yy*2*np.pi/.060)),WHITE)
    if n in('shirt','flannel'):
        if n=='shirt': p.mul(1+.05*np.sin(np.where(tor,x,x+z)*2*np.pi/.012))
        else:
            u=np.where(tor,np.arctan2(x,-z)*.15,x+z); a=sst(.2,.5,np.sin(u*2*np.pi/.075)); b=sst(.2,.5,np.sin(y*2*np.pi/.075)); p.mul(1-.30*a-.30*b); p.put(.45*line(np.mod(u,.075)-.056,.003)+.45*line(np.mod(y,.075)-.056,.003),(.90,.84,.66))
        L(ax-.017,.002,ft,.35); p.mul(1+.05*(ax<.016)*ft); buttons(np.arange(.93,1.44,.085),(.93,.92,.88)); pocket(-.080)
        if n=='flannel': pocket(.080)
    if n=='polo':
        L(ax-.015,.002,ft*(y>1.27)); L(y-1.27,.002,(ax<.015)*ft); buttons((1.30,1.35,1.40),(.93,.92,.90),.0065); r=np.maximum(ax*0+np.abs(x-.085)-.010,np.abs(y-1.285)-.008); p.put(sst(.001,-.001,r)*ft*.8,WHITE)
    rib=((y<.955)&tor)|((y<.885)&(arm>.5))
    if n in('sweat','wind','denim'):
        w=.70+.30*(.5+.5*np.sin(np.where(tor,np.arctan2(x,-z)*150,(x+z)*900))) if n!='denim' else 1.; p.mul(np.where(rib,w,1)); L(y-.957,.003,tor)
    if n=='sweat':
        b=np.maximum(ax-.105-.25*np.clip(1.0-y,0,1)*0,np.abs(y-1.045)-.055); cut=(ax-.075)*.8+(y-1.10)*.6; q=np.maximum(b,cut); L(q,.003,ft,.5); p.mul(1-.10*(q<0)*ft)
        s=np.abs(np.sin(x*2*np.pi/.052)); t=sst(.014,.012,np.abs(y-1.265+.0*x))*(ax<.088)*ft; let=t*(sst(.30,.45,s)); p.put(let*.9,WHITE)
        for sx in(-.022,.022): p.put(line(x-sx,.003)*ft*(y>1.33)*(y<1.47),(.85,.84,.80))
    if n=='wind':
        b=sst(.031,.029,np.abs(y-1.265)); p.put(b,WHITE); L(np.abs(y-1.265)-.031,.002); zp=line(x,.0045)*ft; p.put(zp,(.62,.62,.60)); L(ax-.011,.0035,ft,.45); L((ax-.115)+(y-1.05)*.42,.004,ft*(np.abs(y-1.05)<.065),.65)
    if n=='denim':
        st=lambda d,m=1.: p.put(line(d,.0016)*m*(np.sin((x+y+z)*1300)>-.2)*.6,(.72,.52,.28)); L(ax-.017,.002,ft); st(ax-.021,ft); buttons(np.arange(.97,1.44,.082),(.62,.50,.34),.0085); L(y-1.315,.0025,tor); st(y-1.310,tor)
        for s in(-1,1): d=(s*x-.045)*1.0-(1.315-y)*.18; L(d,.0025,ft*(y<1.315)*(y>.99),.45); st(d-.004,ft*(y<1.315)*(y>.99)); pocket(s*.088,1.315,.034,.042)
        fade=.28*np.exp(-((ax-.10)/.05)**2-((y-1.15)/.12)**2)*front; p.mul(1+fade+.06*noise(9)); L(y-.985,.0025,tor); st(y-.990,tor)
    pit=np.exp(-((ax-.185)/.035)**2-((y-1.27)/.07)**2)*tor; p.mul(1-.35*pit); p.mul(1-.30*seam)
    if n in('tee','striped','polo','shirt','flannel'): L(y-.90,.0016,tor,.3)
    if n in('tee','striped','polo'): L(y-1.255,.0018,arm>.5,.3)
    return p.done(shadeof(i,k),light=.7 if n in('tee','striped') else 1.)
def pleg(n,i):
    x,y,z=i[...,11],i[...,12],i[...,13]; ax=np.abs(x); front=z<0; out=ax>.10; p=Pic(); p.mul(1+.022*noise(.7)+.04*noise(6,14)); L=lambda d,w,m=1.,s=.4: p.mul(1-s*line(d,w)*m)
    if n in('jeans','baggy'):
        fade=.55*np.exp(-((ax-.105)/.045)**2-((y-.62)/.22)**2)*front+.35*np.exp(-((ax-.105)/.05)**2-((y-.50)/.07)**2)*front+.25*np.exp(-((ax-.09)/.05)**2-((y-.80)/.10)**2)*(~front); p.mul(1+.55*np.clip(fade+.05*noise(9),0,1)); st=lambda m: p.put(m*(np.sin((x+z+y)*1300)>-.2)*.5,(.66,.46,.24))
        L(z,.004,out*(y<.80),.45); st(line(np.abs(z)-.007,.0014)*out*(y<.8)); [st(line(y-yy,.0016)) for yy in(.066,.074)]
        pk=line((ax-.10)*.75+(y-.90)*.9-.012,.003)*front*(y>.80)*(ax<.17)+line(y-.80,.0025)*(~front)*(np.abs(ax-.085)<.05)+line(np.abs(ax-.085)-.05,.0025)*(~front)*(y>.80)*(y<.90); p.mul(1-.5*np.clip(pk,0,1)); L(x,.003,front*(y>.80),.45)
    if n in('cargo','shorts'):
        L((ax-.13)*.8+(y-.88)*.55,.003,front*(y>.80)); L(x,.003,front*(y>.80),.35)
        yc=.60 if n=='cargo' else .66; b=np.maximum(np.abs(z-.005)-.050,np.abs(y-yc)-.060); L(b,.003,ax>.11,.5); L(y-(yc+.030),.0025,(np.abs(z-.005)<.05)*(ax>.11),.5); p.mul(1+.06*(b<0)*(ax>.11)); L(y-.525 if n=='shorts' else y-.083,.0025)
    if n=='track': s=(np.abs(z)<.012)*out; p.put(s*.9,WHITE); L(np.abs(z)-.014,.002,out); L(ax-.102,.003,front,-.10)
    if n!='shorts': p.mul(.72+.28*sst(.045,.060,y)); p.mul(1-sst(.22,.05,y)*.16)
    else: p.mul(.70+.30*sst(.530,.545,y))
    p.mul(1-.45*np.exp(-(ax/.03)**2-((y-.79)/.05)**2)); p.mul(1-.38*np.clip((.075-ax)/.05,0,1)*(y<.78)); return p.done(shadeof(i,.92))
def cell(img,r):   # colour and mask are shrunk apart, so that colour stays where the mask is empty
    b=(np.clip(img,0,1)*255+.5).astype(np.uint8); return np.dstack([np.asarray(Image.fromarray(b[...,k]).resize((r[2],r[3]),Image.LANCZOS)) for k in range(4)])
def garm(sx,sim):
    f=f'{sx}_{sim}'; kind='legs' if sim in LEGS else 'top'; return garment(f,kind)
def picture(n):
    """Painted on the boy's cloth; the girl's hangs a little otherwise but wears the same paint."""
    sim=SIMOF[n]; g=garm('m',sim); im=(pleg if sim in LEGS else ptop)(n,g['img']); out={}
    for c in(('ll',) if sim in LEGS else('t','sl')): a,b,w,h=RECT[c]; out[KEY[c]]=cell(im[b:b+h,a:a+w],CELL[n][KEY[c]])
    np.savez_compressed(f'{ATLAS}/{n}.npz',**{f'{k}':v for k,v in out.items()},rects=json.dumps({k:CELL[n][k] for k in out}))
def save_piece(path,o):
    print(path,write(o,f'{PIE}/{path}.bin'))
def chartuv(sim,n,gg,F_x):
    """From the painter's sheet to this garment's place in the shared picture."""
    uv=gg['uv']*W; q=np.zeros_like(uv); done=np.zeros(len(uv),bool)
    for c in(('ll','lr') if sim in LEGS else('t','sl','sr')):
        a,b,w,h=RECT[c]; k=(~done)&(uv[:,0]>=a-1)&(uv[:,0]<=a+w+1)&(uv[:,1]>=b-1)&(uv[:,1]<=b+h+1); r=CELL[n][KEY[c]]; q[k]=np.column_stack([r[0]+.5+np.clip((uv[k,0]-a)/w,0,1)*(r[2]-1),r[1]+.5+np.clip((uv[k,1]-b)/h,0,1)*(r[3]-1)]); done|=k
    return q/[AW,AH]
def body_piece(sx,n):
    sim=SIMOF[n]; gg=garm(sx,sim); d=gg['d']; m=d['n']; p=.65*d['y'][:m]+.35*gg['smooth'][:m]; ns=.45*gg['ns'][:m]+.55*gg['n'][:m]; ns/=np.linalg.norm(ns,axis=1,keepdims=True); s=gg['src']; F2=gg['F2']; t=np.vstack([F2[:,[0,1,2]],F2[:,[0,2,3]]]); aw=d['aw'][:m]; ed=np.asarray(d['ed']); sm=gg['smooth'][:m]
    if sim in LEGS:
        lo=ed[p[ed][:,1]<.30] if sim!='shorts' else ed[p[ed][:,1]<.62]; p[lo,1]=.040 if sim!='shorts' else .535
        lw,am={'baggy':(.832,.27),'loose':(.845,.23)}.get(sim,(.855,.21)); k=np.clip((p[:,1]-lw)/.05,0,1)[:,None]; p=p*(1-k*np.array([am,0,am+.02]))   # the waist lies under the shirt
    else:
        k=np.clip((p[:,1]-1.32)/.06,0,1)[:,None]*np.clip((1.05-aw)*1.6,0,1)[:,None]; p=p*(1-k*.75)+sm*k*.75; ns=ns*(1-k*.8)+gg['ns'][:m]*k*.8   # one clean line over the shoulder
        hem=ed[(p[ed][:,1]<1.02)&(aw[ed]<.45)]; p[hem,1]=np.median(p[hem,1]); k=(np.clip((1.0-p[:,1])/.09,0,1)*(aw<.45))[:,None]; p=p*(1+k*np.array([.12,0,.12]))
        for sd in(-1,1):
            q=ed[(aw[ed]>.45)&(p[ed][:,0]*sd>0)]; c=p[q].mean(0); up=p[(aw>.6)&(p[:,0]*sd>0)&(p[:,1]>c[1]+.05)&(p[:,1]<c[1]+.12)].mean(0); a=(up-c)/np.linalg.norm(up-c); p[q]-=a*((p[q]-c)@a)[:,None]
            r=p[q]-c; l=np.linalg.norm(r,axis=1,keepdims=True); p[q]=c+r/l*(l*.35+l.mean()*.65)
    p[:,1]=np.maximum(p[:,1],.035)
    o=Out(); o.add(p[s],ns[s],chartuv(sim,n,gg,None),2 if sim in LEGS else 1,np.ones(len(s)),BW[d['ids']][s],t[:,::-1])
    if sim not in LEGS:
        name=f'{sx}_{sim}'; g=capture(name); top_,skinY,nk,kind,female,_=g['band']; kind={'polo':'fold','tee':'tee','striped':'tee','sweat':'rib'}.get(n,kind); c0=g['top'][0].copy(); c0[d['ids']]=d['y'][:m]; o2=Out(); band(o2,cloth_height(c0,g['top'][2]),skinY,nk,kind,female,None); pu=((PLAIN[0]+30)/AW,(PLAIN[1]+30)/AH)
        for i in range(len(o2.p)): o.add(o2.p[i],o2.n[i],np.tile(pu,(len(o2.p[i]),1)),1,o2.c[i][:,1]/.8,o2.w[i],o2.t[i])
    save_piece(f'{sx}_{n}',o)
def skin_piece(sx,sim):
    """Bare arms and hands for each length of sleeve; legs with socks for shorts and skirts."""
    pu=((PLAIN[0]+30)/AW,(PLAIN[1]+30)/AH); o=Out()
    if sim=='legs':
        g=capture(f'{sx}_tee'); q=g['q']; aw=np.maximum(*ARMW); N=vnorm(q,BF); k=[f for f in BF if .055<q[f][:,1].mean()<.605 and aw[f].max()<.1]; ids,F=np.unique(np.array(k),return_inverse=True); F=F.reshape(-1,4); p=q[ids].copy(); n=N[ids]; side=np.sign(p[:,0]); n*=np.sign((n*(p-np.column_stack([side*.1,p[:,1],0*side]))).sum())
        # the sock: thicker, white, just over the ankle
        s=np.clip((.205-p[:,1])/.012,0,1); p+=n*(.0035*s)[:,None]; t=np.vstack([F[:,[0,1,2]],F[:,[0,2,3]]]); m=p[t].mean(1); sock=m[:,1]<.198; sh=np.clip(.72+.30*np.clip(-n[:,2]*.4+.6,0,1)-.10*np.exp(-((p[:,1]-.52)/.03)**2)*(n[:,2]>0),0,1.1)
        ug=lambda r: np.tile(((r[0]+r[2]/2)/AW,(r[1]+r[3]/2)/AH),(len(ids),1))
        edge=np.intersect1d(t[sock],t[~sock]); p[edge,1]=.200   # the top of the sock runs level
        fl=(np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])*n[t].sum(1)).sum()
        if fl>0: t=t[:,::-1]
        o.add(p,n,ug(PLAIN),0,sh,BW[ids],t[~sock]); o.add(p,n,ug(SOCK),0,np.ones(len(p)),BW[ids],t[sock])
    else:
        g=capture(f'{sx}_{sim}'); q,n_,sf,awm,nk=g['skin']; emit(o,q,n_,sf,awm,'skin',None,0,nk); pp=o.p[0]; t_=cKDTree(pp); near=t_.query_ball_point(pp+o.n[0]*.012,.011,return_length=True); o.c[0][:,1]=np.clip(.8*(1.08-.55*np.clip(near/np.percentile(near,97),0,1)),0,1); o.uv[0][:]=pu
    save_piece(f'{sx}_{"bare" if sim=="legs" else "arms_"+sim}',o)
SOCK=(1740,772,60,60)
if __name__=='__main__':
    for a in sys.argv[1:]:
        k,n=a.split(':')
        if k=='pic': picture(n)
        elif k in 'mf': skin_piece(k,n[1:]) if n[0]=='@' else body_piece(k,n)
