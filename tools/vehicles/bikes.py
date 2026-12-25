"""Bakes shade into the two-wheelers (which parts the sky can reach) and makes a
lighter version of each by drawing nearby points together."""
import sys, glob, os, numpy as np
KEYS = ['paint', 'accent', 'car_detail', 'car_tail']
def load(p):
    b = open(p, 'rb').read(); n = np.frombuffer(b, 'u4', 1)[0]; o = 4
    def take(k):
        nonlocal o
        a = np.frombuffer(b, 'f4', n*k, o).reshape(n, k); o += n*k*4; return a.astype(float)
    P, N, U = take(3), take(3), take(2); has = np.frombuffer(b, 'u4', 1, o)[0]; o += 4
    return P, N, U, (take(4) if has else np.ones((n, 4)))
def shade(P, N, T, dirs=90, R=170):
    """Share of the sky (and some of the ground's glow) that each point sees."""
    rng = np.random.default_rng(4); tri = T.reshape(-1, 3, 3); ar = np.linalg.norm(np.cross(tri[:, 1]-tri[:, 0], tri[:, 2]-tri[:, 0]), axis=1)/2
    k = np.maximum(3, (ar/ar.sum()*260000)).astype(int); ix = np.repeat(np.arange(len(tri)), k); r = rng.random((len(ix), 2)); f = r.sum(1) > 1; r[f] = 1-r[f]
    S = tri[ix, 0]+(tri[ix, 1]-tri[ix, 0])*r[:, :1]+(tri[ix, 2]-tri[ix, 0])*r[:, 1:]
    got, tot = np.zeros(len(P)), np.zeros(len(P)); g = np.pi*(3-5**.5)
    for i in range(dirs):
        y = 1-1.45*(i+.5)/dirs; q = np.sqrt(1-y*y); d = np.array([q*np.cos(g*i), y, q*np.sin(g*i)]); a = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); a /= np.linalg.norm(a); b = np.cross(d, a)
        lo = -1.5; pr = lambda X: (((X@a-lo)/3*R*1.0*3).astype(int).clip(0, R*3-1), ((X@b-lo)/3*R*3).astype(int).clip(0, R*3-1))
        Z = np.full((R*3, R*3), -9.); np.maximum.at(Z, pr(S), S@d); c = np.maximum(0, N@d)*(1. if y > 0 else .45)
        X = P+N*.006; vis = X@d > Z[pr(X)]-.010; got += c*vis; tot += c
    return got/np.maximum(tot, 1e-6)
def weld(P, N, U, C):
    k = np.round(np.c_[P*5000, N*60, U*50, C*60]).astype(int); _, i, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); return P[i], N[i], U[i], C[i], inv
def lighter(P, N, U, C, cell):
    g = np.round(P/cell).astype(int); s = (np.abs(N).argmax(1)*2+(np.take_along_axis(N, np.abs(N).argmax(1)[:, None], 1)[:, 0] > 0)); cc = np.round(C[:, :3]*8).astype(int)
    k = np.c_[g, s, cc]; _, inv = np.unique(k, axis=0, return_inverse=True); inv = inv.ravel(); m = inv.max()+1; av = lambda A: np.stack([np.bincount(inv, A[:, j], m)/np.bincount(inv, minlength=m) for j in range(A.shape[1])], 1)
    _, gi = np.unique(g, axis=0, return_inverse=True); gi = gi.ravel(); gm = gi.max()+1; pos = np.stack([np.bincount(gi, P[:, j], gm)/np.bincount(gi, minlength=gm) for j in range(3)], 1)[gi]
    P2, N2 = av(pos), av(N); N2 /= np.maximum(np.linalg.norm(N2, axis=1, keepdims=True), 1e-6); t = inv.reshape(-1, 3); gt = gi.reshape(-1, 3)
    ok = (gt[:, 0] != gt[:, 1])&(gt[:, 1] != gt[:, 2])&(gt[:, 0] != gt[:, 2]); t = t[ok]; _, u = np.unique(np.sort(gt[ok], 1), axis=0, return_index=True); return P2, N2, av(U), av(C), t[u].ravel()
raw, out = sys.argv[1:3]
names = sorted({os.path.basename(q).split('.')[0] for q in glob.glob(raw+'/*.raw')})
for name in names:
    get = lambda nm: {k: load(f'{raw}/{nm}.{k}.raw') for k in KEYS if os.path.exists(f'{raw}/{nm}.{k}.raw')}
    parts = get(name); whole = get(name.replace('frame_', '')); T = np.concatenate([p[0] for p in whole.values()]); single = name.startswith(('frame_', 'spin_'))
    for lv in (0,) if single else (0, 1):
        n = 0
        with open(f'{out}/{name}.bin' if single else f'{out}/bike_{name}_{lv}.bin', 'wb') as f:
            np.array([len(parts)], 'u4').tofile(f)
            for k, (P, N, U, C) in parts.items():
                if lv == 0: C = C.copy(); C[:, 3] = .18+.82*np.clip(shade(P, N, T)*1.12, 0, 1); parts[k] = (P, N, U, C); a = weld(P, N, U, C)
                else: a = lighter(P, N, U, C, .034 if name != 'bicycle' else .028)
                np.array([KEYS.index(k), len(a[0]), len(a[4])], 'u4').tofile(f); [q.astype('f4').tofile(f) for q in a[:4]]; a[4].astype('u4').tofile(f); n += len(a[4])//3
        print(name, lv, n)
