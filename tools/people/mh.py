import os
HERE=os.path.dirname(os.path.abspath(__file__)); WORK=os.environ.get('WORK','/tmp/people')
import numpy as np, os, glob, warnings
warnings.filterwarnings('ignore',message='loadtxt')
D=os.environ['MAKEHUMAN']+'/data/'
def load():
    v=[];vt=[];F={};g=None
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0]=='g': g=p[1]
        elif p[0]=='f': F.setdefault(g,[]).append([tuple(int(x or 0)-1 for x in (q.split('/')+['0'])[:2]) for q in p[1:]])
    return np.array(v),np.array(vt),F
_c={}
def target(name):
    if name not in _c:
        a=np.loadtxt(D+'targets/'+name+'.target',comments=['#','"'],ndmin=2)
        if a.size==0: a=np.zeros((0,4))
        _c[name]=(a[:,0].astype(int),a[:,1:4])
    return _c[name]
def apply(v,name,w=1.0):
    i,d=target(name); v[i]+=d*w
