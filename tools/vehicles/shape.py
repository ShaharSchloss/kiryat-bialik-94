"""Rounded bodies for the four cars, and the way each point finds its place in the
painted picture. Invented designs. Forward is -Z; the ends, wheels and width are those
of game/scripts/car_mesh_90s.gd, so driving and collisions stay as they are."""
import numpy as np
W, H = 1024, 1024
CARS = {
 "saloon": dict(front=-2.10, rear=2.12, cowl=-0.94, roof0=-0.20, roof1=0.78, back=1.36, ge=1.10, w=0.84, belt=0.915,
    roof=1.40, wheel=.31, axles=(-1.36, 1.28), pil=(0.20,), hood=.17, tail=.02, nose=.24, lean=.30, bump=1),
 "wagon": dict(front=-2.10, rear=2.18, cowl=-0.94, roof0=-0.22, roof1=1.86, back=2.10, ge=1.90, w=0.84, belt=0.915,
    roof=1.44, wheel=.31, axles=(-1.36, 1.30), pil=(0.20, 1.12), hood=.13, tail=.0, nose=.17, lean=.12, bump=1),
 "hatch": dict(front=-1.78, rear=1.76, cowl=-0.88, roof0=-0.20, roof1=1.10, back=1.66, ge=1.20, w=0.79, belt=0.905,
    roof=1.43, wheel=.29, axles=(-1.19, 1.19), pil=(0.42,), hood=.17, tail=.0, nose=.26, lean=.34, bump=1),
 "pickup": dict(front=-2.14, rear=2.36, cowl=-1.10, roof0=-0.52, roof1=0.26, back=0.42, ge=0.20, w=0.85, belt=1.02,
    roof=1.66, wheel=.35, axles=(-1.40, 1.46), pil=(), hood=.12, tail=.0, nose=.14, lean=.10, bump=1),
}
Y0 = .15
def views(s):
    z0, z1 = s['front']-.12, s['rear']+.12
    k = W/(z1-z0); hs = int((s['roof']+.09-Y0)*k); ht = int(.93*k); kf = 512/1.84
    hf = min(int((s['roof']+.09-Y0)*kf), H-hs-ht)
    return dict(k=k, z0=z0, side=(0, 0, W, hs), top=(0, hs, W, ht), front=(0, hs+ht, 512, hf), rear=(512, hs+ht, 512, hf), kf=512/1.84, hf=hf,
                kfy=hf/(s['roof']+.09-Y0), ytop=s['roof']+.09)
def uv(s, v, view, p):
    p = np.asarray(p, float); x, y, z = p[..., 0], p[..., 1], p[..., 2]
    if view == 'side': a = (z-v['z0'])*v['k']; b = (v['ytop']-y)*v['k']
    if view == 'top': a = (z-v['z0'])*v['k']; b = v['top'][1]+np.abs(x)*v['k']
    if view == 'front': a = (.92-x)*v['kf']; b = v['front'][1]+(v['ytop']-y)*v['kfy']
    if view == 'rear': a = 512+(.92+x)*v['kf']; b = v['rear'][1]+(v['ytop']-y)*v['kfy']
    return np.stack([a/W, b/H], -1)

circ = lambda d, R: 1-np.sqrt(np.maximum(0, 1-(1-np.clip(d/R, 0, 1))**2))
def half(s, z):
    return s['w'] - .21*circ(z-s['front'], .62) - (.05 if s is CARS['pickup'] else .13)*circ(s['rear']-z, .16 if s is CARS['pickup'] else .5)
def belt(s, z):
    b = s['belt']
    if z < s['cowl']:
        u = (s['cowl']-z)/(s['cowl']-s['front']); b -= s['hood']*u**1.7
    elif z > s['back']: b += s['tail']*min(1, (z-s['back'])/.5)
    b -= .085*circ(z-s['front'], s['nose']) + (.012 if s is CARS['pickup'] else .07)*circ(s['rear']-z, .16)
    return b
def arch_r(s, i): return s['wheel']+(.075 if s['wheel'] > .33 else .062)
def bottom(s, z):
    b = .235+.03*circ(z-s['front'], .3)+.05*circ(s['rear']-z, .3)
    for i, a in enumerate(s['axles']):
        r = arch_r(s, i); d = abs(z-a)
        if d < r: b = max(b, s['wheel']+np.sqrt(r*r-d*d))
    return b
def ring(s, z, lv):
    """Right half of a cross-section, sill up over the shoulder to the middle."""
    w, b, t = half(s, z), bottom(s, z), belt(s, z)
    f0 = s['axles'][0]-arch_r(s, 0); r0 = s['axles'][1]+arch_r(s, 1)
    over = z < f0 or z > r0
    keys = [b, b+.035, .40, .505, .52, .60, .70, .80] if lv == 0 else [b, b+.035, .505, .52, .64]
    r = min(.085, (t-b)*.4)
    top = t-r; ys = []
    for i, y in enumerate(keys): ys.append(min(max(y, b+.010*i), top-.010*(len(keys)-i)))
    df, dr = z-s['front'], s['rear']-z
    ef, er = max(0, 1-df/.45)**2, max(0, 1-dr/.40)**2
    pts = []
    def push(x, y):
        q = 0.
        out = .045*np.exp(-((y-.42)/.12)**4)
        q -= ef*(out - s['lean']*max(0, y-.50)); q += er*(out*.8 - (.02 if s is CARS['pickup'] else .16)*max(0, y-.52))
        q += (-ef+er*(.0 if s is CARS['pickup'] else .8))*.075*(1-(x/max(w, .1))**2)
        return z+q
    for y in ys:
        u = (y-.60)/.34
        x = w*(1-(.030*u*u if u > 0 else .045*u*u))
        for i, a in enumerate(s['axles']):  # the metal swells a little round each wheel
            d = np.hypot(z-a, y-s['wheel'])-arch_r(s, i); x += .016*np.exp(-(d/.05)**2)
        if over and y < .51: x += .020
        if s is CARS['pickup'] and abs(z-.55) < .012: x -= .03
        pts.append((x, y, push(x, y)))
    x0 = pts[-1][0]
    for a in ([.0, .28, .55, .8, 1.] if lv == 0 else [.0, .5, 1.]):
        a = a*np.pi/2; pts.append((x0-(1-np.cos(a))*r*1.15-.004, top+np.sin(a)*r, 0)); pts[-1] = (*pts[-1][:2], push(*pts[-1][:2]))
    xe, crown = pts[-1][0], (.035 if z < s['cowl'] else .022)
    for q in ([.72, .4, 0.] if lv == 0 else [.5, 0.]):
        x = xe*q; pts.append((x, t+crown*(1-q*q), push(x, t)))
    return np.array(pts)
def stations(s, lv):
    f, r = s['front'], s['rear']
    zs = [f, r, s['cowl'], s['back']]
    zs += [f+d for d in ((.012, .035, .07, .12, .19, .28, .4, .55) if lv == 0 else (.05, .16, .35))]
    zs += [r-d for d in ((.012, .035, .07, .12, .2, .3, .42) if lv == 0 else (.04, .15))]
    n = 12 if lv == 0 else 5
    for i, a in enumerate(s['axles']):
        R = arch_r(s, i)
        zs += [a-np.cos(np.pi*k/n)*R*.9995 for k in range(n+1)]+([a-R-.012, a+R+.012, a-R-.06, a+R+.06] if lv == 0 else [a-R-.02, a+R+.02])
    zs += list(np.arange(f+.7, r-.5, .22 if lv == 0 else 1.1))
    if s is CARS['pickup']: zs += [.525, .54, .56, .575]
    zs = sorted(zs); out = [zs[0]]
    for z in zs[1:]:
        if z-out[-1] > .009: out.append(z)
    if out[-1] < r-.001: out.append(r)
    return out

class Mesh:
    def __init__(m): m.t = []; m.g = []; m.v = []
    def tri(m, a, b, c, view, out=None):
        a, b, c = map(np.asarray, (a, b, c)); n = np.cross(b-a, c-a); l = np.linalg.norm(n)
        if l < 1e-9: return
        if out is not None and np.dot(n, out) < 0: b, c = c, b; n = -n
        if view == 'flank': view = 'top' if abs(n[1]/l) > .74 else 'side'
        if view == 'auto':
            u = n/l
            view = 'top' if abs(u[1]) > .74 else ('side' if abs(u[0]) > abs(u[2])*.75 else ('front' if u[2] < 0 else 'rear'))
        m.t.append((a, b, c)); m.v.append(view)
    def quad(m, a, b, c, d, view='auto', out=None): m.tri(a, b, c, view, out); m.tri(a, c, d, view, out)
    def pack(m, s, v, crease=42, fixed=None):
        T = np.array(m.t); n = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); ln = np.linalg.norm(n, axis=1, keepdims=True); u = n/ln
        key = {}; 
        for i, t in enumerate(T):
            for c in t: key.setdefault(tuple(np.round(c*2000).astype(int)), []).append(i)
        cs = np.cos(np.radians(crease)); P, N, U, idx, seen = [], [], [], [], {}
        for i, t in enumerate(T):
            for c in t:
                fs = key[tuple(np.round(c*2000).astype(int))]
                q = [f for f in fs if u[f]@u[i] > cs]
                nn = n[q].sum(0); nn /= max(np.linalg.norm(nn), 1e-9)
                tx = uv(s, v, m.v[i], c) if isinstance(m.v[i], str) else np.array(m.v[i])
                k = tuple(np.round(np.r_[c*4000, nn*200, tx*4096]).astype(int))
                if k not in seen: seen[k] = len(P); P.append(c); N.append(nn); U.append(tx)
                idx.append(seen[k])
        idx = np.array(idx).reshape(-1, 3)[:, [0, 2, 1]]  # clockwise fronts
        return np.array(P, 'f4'), np.array(N, 'f4'), np.array(U, 'f4'), idx.astype('u4').ravel()
def save(path, packs):
    with open(path, 'wb') as f:
        np.array([len(packs)], 'u4').tofile(f)
        for P, N, U, I in packs:
            np.array([len(P), len(I)], 'u4').tofile(f)
            for a in (P, N, U, I): a.tofile(f)

mir = lambda p: p*np.array([-1, 1, 1])
def lower(s, m, lv):
    zs = stations(s, lv); R = [ring(s, z, lv) for z in zs]
    n = len(R[0]); nt = 3 if lv == 0 else 2; pk = s is CARS['pickup']
    bed0, bed1 = .58, s['rear']-.06
    for i in range(len(zs)-1):
        zm = (zs[i]+zs[i+1])/2
        for j in range(n-1):
            top = j >= n-1-nt
            if top and s['cowl']+.16 < zm < s['back']-.05: continue
            if pk and top and bed0 < zm < bed1: continue
            a, b, c, d = R[i][j], R[i][j+1], R[i+1][j+1], R[i+1][j]
            o = np.array([(a[0]+b[0])/2, (a[1]+b[1])/2-.55, 0]) if not top else np.array([0, 1, 0])
            vw = 'auto' if top or not s['front']+.7 < zm < s['rear']-.6 else ('side' if j < n-1-nt-2 else 'flank')
            m.quad(a, b, c, d, vw, o); m.quad(mir(a), mir(b), mir(c), mir(d), vw, mir(o))
    for e, o in ((0, -1), (-1, 1)):  # the two ends, crossed from side to side
        r = R[e]; ts = [1, .8, .4, 0, -.4, -.8, -1] if lv == 0 else [1, 0, -1]
        def row(p):
            # ring() bulges the ends by where a point lies across the car
            w = half(s, zs[e]); b = .075*(1 if e == 0 else (0 if pk else .8))
            return [np.array([p[0]*t, p[1], p[2]+o*b*((p[0]/w)**2-(p[0]*t/w)**2)]) for t in ts]
        rows = [row(p) for p in r[:n-nt]]
        for A, B in zip(rows, rows[1:]):
            for k in range(len(ts)-1): m.quad(A[k], B[k], B[k+1], A[k+1], 'front' if e == 0 else 'rear', np.array([0, 0, o]))
        # between the lip and the first ring of the top
        L = rows[-1]; Q = [r[j] for j in range(n-nt-1, n)]; Q = Q+[mir(q) for q in Q[-2::-1]]
        cen = L
        for k in range(len(Q)-1):
            f = lambda q: np.array([q[0], np.interp(-q[0], [-c[0] for c in cen], [c[1] for c in cen]), np.interp(-q[0], [-c[0] for c in cen], [c[2] for c in cen])])
            m.quad(f(Q[k]), Q[k], Q[k+1], f(Q[k+1]), 'top', np.array([0, .2, o]))
    dark = lambda: uv(s, v_, 'side', (0, .17, s['axles'][0]))
    v_ = views(s); dk = tuple(uv(s, v_, 'side', np.array([0, .17, s['axles'][0]])))
    for i, a in enumerate(s['axles']):  # wells
        r = arch_r(s, i); nn = 10 if lv == 0 else 4
        for sd in (1, -1):
            c = np.array([0, s['wheel'], a]); ps = [np.array([0, np.sin(q), -np.cos(q)])*r for q in np.linspace(-.35, np.pi+.35, nn+1)]
            xi = s['w']-.30
            def xo(p):
                y, z = c[1]+p[1], a+p[2]; u = (y-.60)/.34
                return half(s, z)*(1-(.030 if u > 0 else .045)*u*u)+.012
            for p, q in zip(ps, ps[1:]):
                m.quad(c+p+[sd*xo(p), 0, 0], c+q+[sd*xo(q), 0, 0], c+q+[sd*xi, 0, 0], c+p+[sd*xi, 0, 0], dk, -(p+q))
                m.tri(c+[sd*xi, 0, 0], c+p+[sd*xi, 0, 0], c+q+[sd*xi, 0, 0], dk, np.array([sd, 0, 0]))
    if pk:  # the load bed
        w = s['w']-.10; y = .60; t = belt(s, 1.5); g = lambda x, yy, z: np.array([x, yy, z])
        v = 'side'
        m.quad(g(-w, y, bed0), g(w, y, bed0), g(w, y, bed1), g(-w, y, bed1), 'top', g(0, 1, 0))
        for sd in (1, -1): m.quad(g(sd*w, y, bed0), g(sd*w, t+.0, bed0), g(sd*w, t+.0, bed1), g(sd*w, y, bed1), 'side', g(-sd, 0, 0))
        m.quad(g(-w, y, bed1), g(w, y, bed1), g(w, t+.0, bed1), g(-w, t+.0, bed1), 'rear', g(0, 0, -1))
        m.quad(g(-w, y, bed0), g(w, y, bed0), g(w, t, bed0), g(-w, t, bed0), 'rear', g(0, 0, 1))
        for i in range(len(zs)-1):  # rail tops
            if bed0-.03 < zs[i] < bed1+.03:
                a, b = R[i][n-1-nt], R[i+1][n-1-nt]
                for sd in (1, -1): q = np.array([sd, 1, 1]); m.quad(a*q, b*q, g(sd*w, t, b[2]), g(sd*w, t, a[2]), 'top', g(0, 1, 0))
    # floor under the engine and boot
    for za, zb in ((s['front']+.12, s['axles'][0]-arch_r(s, 0)), (s['axles'][0]+arch_r(s, 0), s['axles'][1]-arch_r(s, 1)), (s['axles'][1]+arch_r(s, 1), s['rear']-.1)):
        x = s['w']-.12; m.quad(np.array([-x, .26, za]), np.array([x, .26, za]), np.array([x, .26, zb]), np.array([-x, .26, zb]), dk, np.array([0, -1, 0]))

def cabin_cols(s, v):
    """Outline of the cabin at height share v, right half, middle of the screen to the middle of the back."""
    pk = s is CARS['pickup']
    wb, wt = half(s, .3)-.085, half(s, .3)-.085-.165*(s['roof']-s['belt'])/.485
    w = wb+(wt-wb)*(v**1.15)
    zf = s['cowl']+(s['roof0']-.05-s['cowl'])*(v*1.06-.06*v*v)
    zb = s['back']+(s['roof1']+.05-s['back'])*(v*1.08-.08*v*v)
    f = lambda t: (t*w, zf+.13*abs(t)**2.6)
    wr = .05 if pk else .10
    r = lambda t: (t*w, zb-wr*abs(t)**2.6)
    zA, zE = zf+.27, s['ge']+(s['roof1']-.05-s['ge'])*v*(.9 if not pk else .3)
    zE = min(zE, zb-wr-.10)
    cols = [f(0), f(.3), f(.6), f(.84), (w*.955, zf+.13), (w*.99, zf+.175), (w, zf+.215), (w, zA)]
    for p in s['pil']: cols += [(w, p-.035), (w, p+.035)]
    cols += [(w, zE), (w, max(zE+.02, zb-wr-.075)), (w*.985, zb-wr-.035), (w*.95, zb-wr+.0), r(.84), r(.6), r(.3), r(0)]
    nf = 3; nP = 7
    glass = {i for i in range(3)} | {7+2*k for k in range(len(s['pil'])+1)}
    ne = len(cols)-1; glass |= {ne-1, ne-2, ne-3}
    kind = ['front']*4+['side']*(ne-8)+['rear']*4
    return cols, glass, kind
def cabin(s, m, g, lv):
    vs = [0, .035, .085, .35, .65, .90, .97] if lv == 0 else [0, .085, .90, .97]
    edge = s['roof']-.092; L = []
    for v in vs:
        cols, glass, kind = cabin_cols(s, v); ps = []
        for x, z in cols:
            y0 = belt(s, min(max(z, s['cowl']+.02), s['back']-.02))+.0
            ps.append(np.array([x, y0+(edge-y0)*v, z]))
        L.append(ps)
    ins = ((.010, .032), (.034, .060), (.080, .080), (.17, .089)) if lv == 0 else ((.03, .058), (.13, .086))
    last = L[-1]; zc = np.mean([p[2] for p in last])
    for q, (d, u) in enumerate(ins):
        ps = []
        for p in last:
            hx = last[8][0]; hz0, hz1 = last[0][2], last[-1][2]
            x = p[0]*(hx-d*1.2)/hx; z = zc+(p[2]-zc)*(1-d*2.0/((hz1-hz0)/2))
            ps.append(np.array([x, edge+u, z]))
        L.append(ps)
    for i in range(len(L)-1):
        roof = i >= len(vs)-1
        for c in range(len(L[0])-1):
            a, b, e, d = L[i][c], L[i+1][c], L[i+1][c+1], L[i][c+1]
            o = np.array([(a[0]+d[0])/2, .15, ((a[2]+d[2])/2-zc)*.6]); o = o if kind[c] != 'side' else np.array([1, .1, 0])
            isg = not roof and c in glass and vs[i] >= .08 and vs[i+1] <= .905
            M = g if isg else m
            vw = kind[c] if not roof else 'auto'
            M.quad(a, b, e, d, vw, o); M.quad(mir(a), mir(b), mir(e), mir(d), vw, mir(o))
    last = L[-1]; w = last[8][0]; ts = [1, .6, .2, -.2, -.6, -1] if lv == 0 else [1, 0, -1]
    rows = [[np.array([p[0]*t, p[1]+.020*((p[0]/w)**2-(p[0]*t/w)**2), p[2]]) for t in ts] for p in last]
    for A, B in zip(rows, rows[1:]):
        for k in range(len(ts)-1): m.quad(A[k], B[k], B[k+1], A[k+1], 'top', np.array([0, 1, 0]))

def lamp_patch(s, x0, x1, y0, y1):
    """The rear lamps again, a hair proud of the body, so that they can light up."""
    m = Mesh(); zr = s['rear']; r = ring(s, zr, 0); w = half(s, zr); b = 0 if s is CARS['pickup'] else .06
    def at(x, y):
        z = np.interp(y, r[:13, 1], r[:13, 2]); xr = np.interp(y, r[:13, 1], r[:13, 0])
        return np.array([min(x, xr-.004), y, z+b*((xr/w)**2-(min(x, xr)/w)**2)+.004])
    xs, ys = np.linspace(x0, x1, 5), np.linspace(y0, y1, 5)
    for i in range(4):
        for j in range(4):
            q = [at(xs[i], ys[j]), at(xs[i+1], ys[j]), at(xs[i+1], ys[j+1]), at(xs[i], ys[j+1])]
            m.quad(*q, 'rear', np.array([0, 0, 1])); m.quad(*[mir(p) for p in q], 'rear', np.array([0, 0, 1]))
    return m
LAMPS = {"saloon": (.36, .72, .60, .755), "wagon": (.50, .72, .56, .80), "hatch": (.47, .68, .57, .79), "pickup": (.63, .79, .56, .83)}
def build(name, lv):
    s = CARS[name]; v = views(s); m, g = Mesh(), Mesh(); lower(s, m, lv); cabin(s, m, g, lv)
    return [m.pack(s, v), g.pack(s, v), lamp_patch(s, *LAMPS[name]).pack(s, v)]
if __name__ == '__main__':
    import sys
    out = sys.argv[1]
    for n in CARS:
        for lv in (0, 1):
            p = build(n, lv); save(f'{out}/{n}_{lv}.bin', p); print(n, lv, [len(q[3])//3 for q in p], views(CARS[n]))
