"""Wheels: a rounded tyre and a dished face that takes its look from wheels.png."""
import sys, numpy as np
from shape import Mesh, CARS, save, views
CELL = dict(saloon=(0, 0), wagon=(1, 0), hatch=(0, 1), pickup=(1, 1))
def wheel(name, lv):
    r = CARS[name]['wheel']; c = CELL[name]; n = 26 if lv == 0 else 12; m = Mesh()
    prof = [(.02, .098), (.20, .100), (.24, .085), (.50, .070), (.60, .074), (.655, .098), (.70, .100), (.86, .110), (.955, .098), (1., .066), (1., -.066), (.955, -.095), (.86, -.105), (.6, -.08), (.02, -.08)]
    if lv: prof = [(.02, .098), (.50, .070), (.655, .098), (.90, .108), (1., .066), (1., -.066), (.86, -.105), (.02, -.08)]
    P = lambda q, a: np.array([q[1], q[0]*r*np.cos(a), q[0]*r*np.sin(a)])
    def u(q, a, side):
        k = q[0] if q[1] > .07 or q[0] < .9 else 1.0
        if q[1] <= .066: k = .985 if q[0] > .9 else .80
        return np.array([(c[0]+.5+.485*k*np.sin(a))/2, (c[1]+.5-.485*k*np.cos(a))/2])
    T, U = [], []
    for A, B in zip(prof, prof[1:]):
        for k in range(n):
            a, b = 2*np.pi*k/n, 2*np.pi*(k+1)/n
            q = [(A, a), (B, a), (B, b), (A, b)]; ps = [P(*x) for x in q]; us = [u(*x, 0) for x in q]
            o = np.array([(A[1]+B[1])/2*3, *((ps[0]+ps[2])/2)[1:]]) if A[0] > .9 else np.array([1. if A[1]+B[1] > 0 else -1., 0, 0])
            for i in ((0, 1, 2), (0, 2, 3)):
                t = [ps[j] for j in i]; w = [us[j] for j in i]; nn = np.cross(t[1]-t[0], t[2]-t[0])
                if np.linalg.norm(nn) < 1e-10: continue
                if nn@o < 0: t[1], t[2] = t[2], t[1]; w[1], w[2] = w[2], w[1]
                T.append(t); U.append(w)
    T, U = np.array(T), np.array(U); n_ = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); un = n_/np.linalg.norm(n_, axis=1, keepdims=True)
    key = {}
    for i, t in enumerate(T):
        for p in t: key.setdefault(tuple(np.round(p*3000).astype(int)), []).append(i)
    V, N, X, I, seen = [], [], [], [], {}
    for i in range(len(T)):
        for j in range(3):
            fs = [f for f in key[tuple(np.round(T[i, j]*3000).astype(int))] if un[f]@un[i] > .6]
            nn = n_[fs].sum(0); nn /= np.linalg.norm(nn)
            k = tuple(np.round(np.r_[T[i, j]*4000, nn*200, U[i, j]*4096]).astype(int))
            if k not in seen: seen[k] = len(V); V.append(T[i, j]); N.append(nn); X.append(U[i, j])
            I.append(seen[k])
    I = np.array(I).reshape(-1, 3)[:, [0, 2, 1]].ravel()
    return np.array(V, 'f4'), np.array(N, 'f4'), np.array(X, 'f4'), I.astype('u4')
if __name__ == '__main__':
    for n in CARS:
        for lv in (0, 1): p = wheel(n, lv); save(f'{sys.argv[1]}/wheel_{n}_{lv}.bin', [p]); print(n, lv, len(p[3])//3)
