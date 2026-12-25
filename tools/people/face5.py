"""Ten invented faces: one painted cell each in the shared picture, a light still head, and a head that moves."""
import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import sys, json, struct, numpy as np, os
import heads as HD
M=HD.MED
Y=lambda c: {'child':c,'young':1-c}
NEW={
 'f1':dict(gender='male',race={'caucasian':.86,'african':.06,'asian':.08},age=Y(.28),mods={'head/head-square':.30,'nose/nose-hump-incr':.30,'nose/nose-scale-vert-incr':.15,'chin/chin-width-incr':.15,'mouth/mouth-scale-horiz-incr':.15,'asym/asym-nose-1-r':.35,'asym/asym-mouth-1-l':.3,'asym/asym-brown-1-r':.4,'asym/asym-jaw-1-l':.3}),
 'f3':dict(gender='female',race={'caucasian':.62,'african':.28,'asian':.10},age=Y(.24),mods={'head/head-round':.40,'cheek/*-cheek-volume-incr':.30,'nose/nose-scale-horiz-incr':.10,'eyes/*-eye-scale-incr':.22,'mouth/mouth-lowerlip-volume-incr':.3,'asym/asym-mouth-1-r':.3,'asym/asym-brown-1-l':.4,'asym/asym-eye-2-r':.25}),
 'f5':dict(gender='male',race={'caucasian':.90,'african':.0,'asian':.10},age=Y(.42),mods={'head/head-round':.35,'nose/nose-point-up':.35,'nose/nose-scale-vert-decr':.25,'cheek/*-cheek-volume-incr':.45,'eyes/*-eye-scale-incr':.22,'asym/asym-nose-2-l':.3,'asym/asym-mouth-2-r':.3,'asym/asym-eye-1-l':.25}),
 'f6':dict(gender='female',race={'caucasian':.30,'african':.65,'asian':.05},age=Y(.28),mods={'head/head-oval':.40,'cheek/*-cheek-volume-incr':.30,'eyes/*-eye-scale-incr':.28,'mouth/mouth-upperlip-volume-incr':.15,'asym/asym-mouth-1-l':.3,'asym/asym-brown-2-r':.3,'asym/asym-nose-1-l':.3}),
 'f7':dict(gender='female',race={'caucasian':.92,'african':.0,'asian':.08},age=Y(.22),mods={'head/head-oval':.60,'nose/nose-hump-incr':.12,'nose/nose-scale-horiz-decr':.2,'eyes/*-eye-scale-incr':.25,'mouth/mouth-scale-horiz-incr':.12,'asym/asym-mouth-2-r':.25,'asym/asym-eye-1-r':.25,'asym/asym-jaw-1-l':.25})}
NEW['f0'],NEW['f2'],NEW['f4']=HD.PEOPLE['boy'],HD.PEOPLE['girl'],HD.PEOPLE['boy2']
# grown-ups on the shared bodies: older faces, ordinary weight, so that necks fit the collars
NEW['f8']={**HD.PEOPLE['man'],'weight':'averageweight'}; NEW['f9']={**HD.PEOPLE['woman'],'weight':'averageweight'}
HD.PEOPLE.update(NEW)
import head2; head2.STYLE.update({k:0 for k in NEW})
import face3 as FC
from face3 import *
B=FC.LOOK; LK={'f0':B['boy'],'f2':B['girl'],'f4':B['boy2'],'f8':B['man'],'f9':B['woman'],
 'f1':dict(B['boy'],skin=(.82,.63,.50),lip=(.68,.42,.36),hair=(.16,.10,.06),brow=1.2,red=.6),'f3':dict(B['girl'],skin=(.74,.54,.41),lip=(.66,.34,.31),hair=(.14,.09,.06),brow=1.15,red=.6),'f5':dict(B['boy'],skin=(.85,.67,.55),lip=(.72,.46,.41),hair=(.20,.13,.08),brow=1.0,red=.8),
 'f6':dict(B['girl'],skin=(.50,.34,.24),lip=(.50,.25,.22),hair=(.06,.045,.04),brow=1.1,red=.35),'f7':dict(B['girl'],skin=(.86,.68,.57),lip=(.76,.42,.39),hair=(.24,.15,.08),brow=.95,red=.75)}
FC.LOOK.update(LK); FC.F3=WORK+'/w5'
IRIS={'f0':0,'f1':1,'f2':2,'f3':0,'f4':0,'f5':3,'f6':0,'f7':3,'f8':1,'f9':0}
PIE,ATL=WORK+'/w5/pieces',WORK+'/w5/atlas'; AW,AH=2048,3072
CELLF=lambda i:((i%5)*408+4,1156+(i//5)*406,400,400); EYEC=lambda k:(1804+k*60,772,56,56); DARK=(1672,840,40,40)
def make(i):
    n=f'f{i}'; im=np.asarray(FC.paint(n),float)/255; sk=np.array(FC.LOOK[n]['skin']); r_=np.clip(im/sk*.80,0,1); c=CELLF(i); pic=np.dstack([np.asarray(Image.fromarray((r_[...,k]*255+.5).astype(np.uint8)).resize((c[2]-16,c[3]),Image.LANCZOS)) for k in range(3)]+[np.full((c[3],c[2]-16),255,np.uint8)]); pic=np.concatenate([pic[:,-8:],pic,pic[:,:8]],1)  # the sides meet at the nape; np.savez_compressed(f'{ATL}/face_{i}.npz',c=pic,rects=json.dumps({'c':c}))
    r=export(n,PEOPLE[n]); m=len(SRC); p,nn,uv,col,tr=r['p0'].copy(),r['n0'],r['uv'],r['col'],r['tr']; part=np.round(col[:,0]*8).astype(int)
    # the lids rest as they do when the face is calm
    w={'blink':{0:-.22,2:-.06,4:-.14,8:-.20,9:-.08}.get(i,-.12),'smile':.10}
    for k,v in w.items(): p+=v*(r['sh'][SHN.index(k)][0]-r['p0'])
    U=np.zeros((len(p),2)); s=part==SKIN; U[s]=np.column_stack([(c[0]+8+uv[s,0]*(c[2]-16))/AW,(c[1]+.5+uv[s,1]*(c[3]-1))/AH]); e=part==EYE; ec=EYEC(IRIS[n]); U[e]=np.column_stack([(ec[0]+uv[e,0]*ec[2])/AW,(ec[1]+uv[e,1]*ec[3])/AH]); l=part==LASH; U[l]=((DARK[0]+20)/AW,(DARK[1]+20)/AH)
    eye=np.array([a for a,b in r['eyes']]); 
    if l.any():   # lashes as one short dark line
        low=col[l,2]>.5; q=p[s][cKDTree(p[s]).query(p[l])[1]]; p[l]=q+(p[l]-q)*np.where(low,.12,.36)[:,None]
    keep=np.isin(part[tr[:,0]],[SKIN,EYE,LASH]); t=tr[keep]; ids=np.unique(t); mp=np.zeros(len(p),int); mp[ids]=np.arange(len(ids)); bw=np.zeros((len(p),13)); np.put_along_axis(bw,r['ix'],r['ww'],1); o=Out(); o.add(p[ids],nn[ids],U[ids],0,np.where(part[ids]==LASH,1,col[ids,1]),bw[ids],mp[t]); o.c[0][:,1]=np.clip(col[ids,1]*.8,0,1); k=write(o,f'{PIE}/face_{i}.bin')
    # where this skull lies against the ones the hair was made on
    P=r['Q'][np.array(sorted(skinv))]; top=P[P[:,1]>eye[0][1]+.035]; json.dump(dict(nk=float(P_nk(close_lips(person(**PEOPLE[n])))[2]),eye=[float(eye[0][1]),float(eye[0][2])],lo=top.min(0).tolist(),hi=top.max(0).tolist()),open(f'{PIE}/face_{i}.json','w'))
    # the moving head: only the points that move are kept, in small numbers
    n_=len(r['p0'])
    with open(f'{PIE}/live_{i}.bin','wb') as f:
        f.write(struct.pack('<3i',n_,len(tr),len(r['sh'])))
        for a in(r['p0'],r['n0'],np.column_stack([r['tan'],np.ones(n_)]),r['uv'],r['col']): f.write(a.astype('<f4').tobytes())
        f.write(r['ix'].astype('<i4').tobytes()); f.write(r['ww'].astype('<f4').tobytes()); f.write(tr.astype('<i4').tobytes()); tot=0
        for a,b in r['sh']:
            d=a-r['p0']; g=b-r['n0']; j=np.nonzero((np.abs(d).max(1)>4e-5)|(np.abs(g).max(1)>.012))[0]; f.write(struct.pack('<i',len(j))); f.write(j.astype('<i4').tobytes()); f.write(np.round(d[j]*200000).astype('<i2').tobytes()+b'\0'*((len(j)*6)%4)); f.write(np.round(np.clip(g[j]/2,-1,1)*32000).astype('<i2').tobytes()+b'\0'*((len(j)*6)%4)); tot+=len(j)
    print(n,'still',k,'moving points',tot,'top',np.round(json.load(open(f'{PIE}/face_{i}.json'))['hi'],3),np.round(eye[0],3),flush=True)
for a in sys.argv[1:]: make(int(a))
