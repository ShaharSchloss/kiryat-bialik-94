"""Loose clothes for each person: simulate, bake folds to paint, write the light mesh."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import body as B, sys, os, time, pickle
from body import *
from cloth import *
CUT={ # how much more cloth than body: (width, length) torso, sleeve, leg
 'boy':dict(t=(1.10,1.05),s=(1.10,1.08),l=(1.13,1.08),off=(.012,.016)),'girl':dict(t=(1.03,1.012),s=(1.06,1.05),l=(1.05,1.07),off=(.004,.006)),
 'man':dict(t=(1.07,1.05),s=(1.10,1.08),l=(1.10,1.07),off=(.009,.013)),'boy2':dict(t=(1.10,1.04),s=(1.12,1.12),l=(1.12,1.09),off=(.012,.012)),'woman':dict(t=(1.05,1.04),s=(1.08,1.06),l=(1.07,1.08),off=(.007,.009))}
TOPS={'tee':(dict(top='tee',loose=1.3),dict(t=(1.10,1.05),s=(1.10,1.08),l=(1.13,1.08),off=(.012,.016))),
 'shirt':(dict(top='shirt',sleeve=.80,loose=1.25),dict(t=(1.08,1.05),s=(1.12,1.10),l=(1.10,1.07),off=(.010,.013))),
 'sweat':(dict(top='sweat',loose=1.6,sleeve=1.85),dict(t=(1.10,1.04),s=(1.12,1.12),l=(1.12,1.09),off=(.013,.012))),
 'denim':(dict(top='denim',loose=1.7,sleeve=1.82,hem=.93),dict(t=(1.08,1.03),s=(1.09,1.08),l=(1.12,1.09),off=(.015,.012)))}
LEGS={'jeans':(dict(),(1.09,1.07),.012),'loose':(dict(),(1.13,1.09),.016),'baggy':(dict(),(1.20,1.12),.026),'shorts':(dict(short=.535),(1.13,1.06),.022)}
GIRL={'tee':dict(loose=1.05,sleeve=.45)}
for sx,who in(('m','boy'),('f','girl')):
    for k,(cl,cu) in TOPS.items(): PEOPLE[f'{sx}_{k}']=PEOPLE[who]; CLOTHES[f'{sx}_{k}']=dict(cl,female=sx=='f',**({} if sx=='m' or k not in GIRL else {})); CLOTHES[f'{sx}_{k}'].update(GIRL.get(k,{}) if sx=='f' else {}); CUT[f'{sx}_{k}']=dict(cu)
    for k,(cl,l,off) in LEGS.items(): PEOPLE[f'{sx}_{k}']=PEOPLE[who]; CLOTHES[f'{sx}_{k}']=dict(top='tee',loose=1.3,female=sx=='f',**cl); CUT[f'{sx}_{k}']=dict(t=(1.1,1.05),s=(1.1,1.08),l=l,off=(.012,off))
def capture(name):
    got={}; oe,ob,orim=B.emit,B.band,B.rim
    def e(o,c,N,faces,awm,kind,top,slot,nk): got[kind]=(c.copy(),N.copy(),[list(f) for f in faces],awm,nk)
    def b(o,*a): got['band']=a
    B.emit,B.band,B.rim=e,b,lambda *a:None
    try: r=B.build(name,PEOPLE[name],**{k:v for k,v in CLOTHES[name].items() if k!='short'})
    finally: B.emit,B.band,B.rim=oe,ob,orim
    got['q'],got['P'],got['s']=r[1],r[2],r[3]; return got
def edge(F):
    a,b,tw,_=halfedges(np.asarray(F)); return np.unique(np.r_[a[tw<0],b[tw<0]])
def flat(p,ref=None):
    """A loose shirt hangs over the chest as one broad curve."""
    k=np.nonzero((np.abs(p[:,0])<.19)&(p[:,1]>1.02)&(p[:,1]<1.44)&(p[:,2]<-.01))[0]; q=p[k]; w=np.clip((.185-np.abs(q[:,0]))/.05,0,1)*np.clip((q[:,1]-1.04)/.07,0,1)*np.clip((1.43-q[:,1])/.06,0,1); o=p.copy()
    d=((q[:,None,:2]-q[None,:,:2])**2/np.array([.055,.075])**2).sum(2); g=np.exp(-d); z=(g*q[None,:,2]).sum(1)/g.sum(1); o[k,2]=q[:,2]*(1-w)+(z-.012)*w; return o
def sim(name,kind,it=600):
    g=capture(name); c,N,faces,awm,nk=g['top' if kind=='top' else 'legs']; short=CLOTHES[name].get('short') if kind!='top' else None; faces=[f for f in faces if not short or c[f][:,1].mean()>short]; F=np.array(faces); ids,F=np.unique(F,return_inverse=True); F=F.reshape(-1,4); X=c[ids].copy(); cut=CUT[name]; aw=awm[ids]; n0=vn(X,F)
    if (n0*(X-[0,1.1,0])).sum()<0: F=F[:,::-1]; n0=-n0
    ed=edge(F); pin0=np.zeros(len(X)); q=g['q']; bn=vnorm(q,BF); used=np.unique([i for f in BF for i in f]); bn*=np.sign((bn[used]*(q[used]-[0,1.1,0])).sum())
    if kind=='top':
        neck=ed[(X[ed][:,1]>1.36)&(aw[ed]<.45)]; cuff=ed[aw[ed]>.45]; pin0[neck]=1; pin0[cuff]=.6; X=flat(X); X=X+n0*(cut['off'][0]*np.clip((1.44-X[:,1])/.08,0,1)*(pin0<1))[:,None]
        tuck=CLOTHES[name].get('hem',.885)>.94; hem=ed[(X[ed][:,1]<1.0)&(aw[ed]<.45)]; pin0[hem]=1 if tuck else (.8 if CLOTHES[name].get('top') in('sweat','denim') else 0)
        def rest(aw_): 
            return lambda m,a: np.where(a[:,None]>.5,[[cut['s'][0],cut['s'][1],cut['s'][0]]],[[cut['t'][0],cut['t'][1],cut['t'][0]]])
    else:
        top=ed[X[ed][:,1]>.7]; bot=ed[X[ed][:,1]<(short+.05 if short else .3)]; pin0[top]=1; pin0[bot]=.8 if not short else 0;
        X=X+n0*(cut['off'][1]*np.clip((.92-X[:,1])/.12,0,1)*np.clip((X[:,1]-.05)/.1,0,1))[:,None]
        if short: X[bot,1]=short
    x,f,p,a_=X,F,pin0,aw; ups=[]
    for _ in range(2): f,up=subdivide(f); x,p,a_=up(x),up(p),up(a_); ups.append(up)
    p=np.where(p>.99,1,np.where(p>.55,p,0)) ; hi=x
    if kind=='top': rf=lambda m: np.where((np.abs(m[:,0])>.185)[:,None],[[cut['s'][0],cut['s'][1],cut['s'][0]]],[[cut['t'][0],cut['t'][1],cut['t'][0]]])
    else: rf=lambda m: np.column_stack([np.full(len(m),cut['l'][0])]*1+[cut['l'][1]+.0*np.clip((.34-m[:,1])/.25,0,1)]+[np.full(len(m),cut['l'][0])])
    # the cloth rests on whatever it covers: skin, or trousers under a shirt
    if kind=='top':   # clothes bridge over the chest instead of clinging
        nbb=nbrs(BF); sel=[i for i in used if q[i][1]>.95 and q[i][1]<1.42 and awm[i]<.3]; q=q.copy()
        nb=[np.array(list(nbb[i])) for i in sel]
        for _ in range(60):
            m=np.array([q[n].mean(0) for n in nb]); q[sel]=q[sel]*.4+m*.6
        q=flat(q); q[sel]+=bn[sel]*(.014 if CLOTHES[name].get('female') else .004); bn=vnorm(q,BF); bn*=np.sign((bn[used]*(q[used]-[0,1.1,0])).sum())
    bp,bb=q[used],bn[used]
    t0=time.time(); y=settle(hi,f,rf,p,bp,bb,.006,it=it,seed=len(name)); print(name,kind,len(hi),round(time.time()-t0,1),'s',flush=True)
    pickle.dump(dict(y=y,f=f,F=F,ids=ids,aw=a_,n=len(X),nk=nk,X=X,start=hi,ed=ed),open(WORK+f'/w5/{name}_{kind}.pkl','wb'))
if __name__=='__main__': sim(sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 600)
