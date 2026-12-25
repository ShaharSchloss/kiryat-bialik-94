"""Paints the picture each car body wears: side, top half, front and rear views in one
sheet. RGB is what is painted; alpha is how much of the car's own colour shows (over the
windows it is how solid the glass is). Nothing is taken from a photo or another game."""
import sys, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter as gf
from shape import *
rng = np.random.default_rng(94)
Q = 4
def noise(h, w, sx, sy=None):
    n = gf(rng.standard_normal((h, w)), (sy or sx, sx), mode='wrap'); return (n-n.mean())/n.std()

class View:
    """One view, drawn in metres. `pt` turns (across, height) into dots."""
    def __init__(v, w, h, pt):
        v.w, v.h, v.pt = w, h, pt; v.c = np.full((h, w, 3), .70); v.a = np.ones((h, w))
    def mask(v, pts, blur=0., line=None, close=False):
        im = Image.new('L', (v.w*Q, v.h*Q)); d = ImageDraw.Draw(im); p = [tuple(np.array(v.pt(*q))*Q) for q in pts]
        if line is None: d.polygon(p, fill=255)
        else: d.line(p+(p[:1] if close else []), fill=255, width=max(1, int(line*Q)), joint='curve')
        m = np.asarray(im.resize((v.w, v.h), Image.BOX), float)/255
        return gf(m, blur) if blur else m
    def rr(v, x0, y0, x1, y1, r, blur=0., sk=0.):
        """A rounded box between two corners (metres); sk leans its top."""
        x0, x1 = min(x0, x1), max(x0, x1); y0, y1 = min(y0, y1), max(y0, y1); r = min(r, (x1-x0)/2, (y1-y0)/2); P = []
        for cx, cy, a in ((x1-r, y1-r, 0), (x0+r, y1-r, 90), (x0+r, y0+r, 180), (x1-r, y0+r, 270)):
            for t in np.linspace(a, a+90, 6): t = np.radians(t); P.append((cx+r*np.cos(t)+sk*(cy+r*np.sin(t)-y0), cy+r*np.sin(t)))
        return v.mask(P, blur)
    def put(v, m, col, a=0., k=1.):
        m = np.clip(m*k, 0, 1); col = np.asarray(col, float); v.c = v.c*(1-m[..., None])+col*m[..., None]
        if a is not None: v.a = v.a*(1-m)+a*m
    def mul(v, m, f): v.c = v.c*(1+(f-1)*m[..., None])
    def seam(v, pts, w=1.5, close=False, deep=.12):
        """A panel gap: dark, with the lower edge catching the light."""
        m = v.mask(pts, .35, w, close); hi = np.roll(v.mask(pts, .4, 1.0, close), (1, 1), (0, 1))
        v.mul(gf(m, 2.2)*1.4, .82); v.mul(hi*(1-m), 1.35); v.c = v.c*(1-m[..., None]*(1-deep))
    def edge(v, m, up=.35, dn=.35, w=2, b=.7):
        """Light on the top edge of a raised piece, shade under it."""
        s = gf(m, b); t = np.clip(s-np.roll(s, w, 0), 0, 1); u = np.clip(s-np.roll(s, -w, 0), 0, 1); o = np.clip(np.roll(s, w+1, 0)-s, 0, 1)
        v.c = np.clip(v.c+t[..., None]*up, 0, 1.); v.mul(u, 1-dn); v.mul(gf(o, 1.2)*1.3, .45)
    def grid(v):
        yy, xx = np.mgrid[0:v.h, 0:v.w]; return xx, yy

GREY = (.115, .115, .12); BLK = (.045, .045, .05)
FONT = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'

def lampface(v, m, base, ribs, n=9, vert=True, glow=.5):
    """A lens: ribbed glass, brighter above, a hot spot, a dark rim."""
    xx, yy = v.grid(); ys, xs = np.nonzero(m > .5)
    if not len(ys): return
    y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1
    f = (yy-y0)/(y1-y0); g = (xx-x0)/(x1-x0)
    rb = .5+.5*np.cos((g if vert else f)*n*2*np.pi)
    s = 1.05-.45*f+ribs*(rb-.5)
    hot = np.exp(-(((g-.42)/.22)**2+((f-.36)/.24)**2))*glow
    col = np.clip(np.asarray(base)*s[..., None]+hot[..., None], 0, 1)
    v.c = v.c*(1-m[..., None])+col*m[..., None]; v.a *= 1-m
    rim = np.clip(m-gf(m, 1.5)*1.0, 0, 1); v.mul(np.clip((1-np.abs(2*gf(m, .8)-1))*1.0, 0, 1)*m, .45)

def dirty(v, height, splash, amount, lo=.30, hi=.62):
    """Road dust from the ground up, thrown mud, chips and runs."""
    xx, yy = v.grid(); y = height
    n = noise(v.h, v.w, 9)*.35+noise(v.h, v.w, 2.2)*.25+noise(v.h, v.w, 1.2, 14)*.28
    d = np.clip((hi-y)/(hi-lo)+n*.38, 0, 1)**1.6*amount
    d = np.clip(d+splash*(1.0+n*.7), 0, .92)
    v.c = v.c*(1-d[..., None]*.62)+np.array([.40, .335, .25])*(d[..., None]*.62); v.a = v.a*(1-d*.40)
    sp = (noise(v.h, v.w, .8) > 2.55-splash*1.1)*np.clip((.75-y)/.3, 0, 1); sp = gf(sp.astype(float), .5)
    v.c = v.c*(1-sp[..., None]*.6)+np.array([.25, .19, .13])*(sp[..., None]*.6); v.a *= 1-sp*.4

def rust(v, x, y, r):
    px, py = v.pt(x, y); xx, yy = v.grid(); k = v.k
    d = np.hypot((xx-px), (yy-py)*1.3)/(r*k)+noise(v.h, v.w, 2)*.22
    m = np.clip((1.05-d)*3, 0, 1); hal = np.clip((1.9-d), 0, 1)*.35
    run = np.clip(1-np.abs(xx-px+noise(v.h, v.w, 3)*1)/(r*k*.5), 0, 1)*np.clip((yy-py)/(r*k), 0, 1)*np.clip(1-(yy-py)/(r*k*5), 0, 1)*.45
    v.c = v.c*(1-hal[..., None]*.5)+np.array([.42, .24, .12])*hal[..., None]*.5; v.a *= 1-hal*.4
    v.c = v.c*(1-run[..., None])+np.array([.36, .20, .10])*run[..., None]; v.a *= 1-run*.7
    c = np.array([.27, .13, .07])*(1+noise(v.h, v.w, 1)[..., None]*.25); v.c = v.c*(1-m[..., None])+np.clip(c, 0, 1)*m[..., None]; v.a *= 1-m

def window(v, pts, tint=(.10, .135, .14), strip=False, glare=(0,)):
    m = v.mask(pts); frame = v.mask(pts, .3, 5.0, True); xx, yy = v.grid()
    ys, xs = np.nonzero(m > .5); y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1
    f = np.clip((yy-y0)/(y1-y0), 0, 1); al = .40+.10*f; col = np.ones((v.h, v.w, 3))*tint
    if strip:
        s = np.clip((.17-f)/.05, 0, 1); col = col*(1-s[..., None])+np.array([.10, .22, .20])*s[..., None]; al = al+s*.30
    for g in glare:  # slanting streaks of sky
        for w, o, q in ((.10, 0, .30), (.03, .11, .22)):
            c = x0+(x1-x0)*(g+o)-(yy-y1)*.55; b = np.clip(1-np.abs(xx-c)/((x1-x0)*w), 0, 1); b = np.minimum(b*3, 1)*(1-.5*f)
            col = col*(1-(b*q*1.2)[..., None])+np.array([.80, .87, .90])*(b*q*1.2)[..., None]; al = al+b*q*.6
    dust = np.clip((f-.62)/.38, 0, 1)**2*(.55+.2*noise(v.h, v.w, 5)); col = col*(1-dust[..., None]*.6)+np.array([.55, .50, .42])*dust[..., None]*.6; al += dust*.25
    v.c = v.c*(1-m[..., None])+np.clip(col, 0, 1)*m[..., None]; v.a = v.a*(1-m)+np.clip(al, 0, .95)*m
    v.put(frame, BLK, 1.0*0+.0) if False else None
    fr = np.clip(frame, 0, 1); inside = fr*m; outside = fr*(1-m)
    v.c = v.c*(1-fr[..., None])+np.array(BLK)*fr[..., None]; v.a = v.a*(1-fr)+inside*1.0   # solid on the glass, not body colour outside
    return m

def side(name, s, V):
    k = V['k']; w, h = W, V['side'][3]; v = View(w, h, lambda z, y: ((z-V['z0'])*k, (V['ytop']-y)*k)); v.k = k
    xx, yy = v.grid(); z = xx/k+V['z0']; y = V['ytop']-yy/k; f, r = s['front'], s['rear']; pk = name == 'pickup'
    bl = np.array([belt(s, min(max(q, f), r)) for q in z[0]])[None, :]
    # The light that sits on the flank: sky on the shoulder, a bright line, the street lower down.
    u = bl-y
    wob = .012*noise(1, w, 60)
    sh = .66+.22*np.exp(-((u-.070)/.040)**2)-.14*np.exp(-((u-.175-wob)/.045)**2)+.10*np.exp(-((y-.645+wob)/.045)**2)-.26*np.clip((.60-y)/.34, 0, 1)
    sh += .018*noise(h, w, 40, 6); v.c[:] = sh[..., None]
    top = .79+.02*noise(h, w, 30, 8); v.c = np.where((y > bl+.02)[..., None], top[..., None], v.c)
    # Swage line along the waist.
    ln = [(q, belt(s, q)-.135-(.02*np.cos(q))) for q in np.linspace(f+.16, r-.10, 60)]
    m = v.mask(ln, .8, 2.2); v.mul(m, .70); v.mul(np.roll(m, 3, 0), 1.18)
    # Windows, from the same outline the body is built on.
    c0 = [cabin_cols(s, q)[0] for q in (.085, .35, .65, .90)]; n = len(c0[0]); edge = s['roof']-.092
    ht = lambda q: s['belt']+(edge-s['belt'])*q
    cols = [7+2*i for i in range(len(s['pil'])+1)]
    drip = v.mask([(c0[0][6][1]-.02, ht(.08))]+[(c0[i][6][1]+.02, ht(q)+.012) for i, q in enumerate((.085, .35, .65, .90))]+[(c0[3][cols[-1]+1][1]+.03, ht(.92))], .5, 2.0); v.mul(drip, .35)
    for i, c in enumerate(cols):
        P = [(c0[j][c][1], ht(q)) for j, q in enumerate((.085, .35, .65, .90))]+[(c0[j][c+1][1], ht(q)) for j, q in ((3, .90), (2, .65), (1, .35), (0, .085))]
        window(v, P, glare=((.35,) if i == 0 else (.55,)))
    for p in s['pil']:  # black door frames
        v.put(v.mask([(p-.035, ht(.07)), (p+.035, ht(.07)), (p+.035, ht(.92)), (p-.035, ht(.92))], .3), BLK, 0.)
        v.mul(v.mask([(p, ht(.05)), (p, ht(.95))], .3, 1.2), 2.6)
    trim = v.mask([(c0[0][6][1]-.04, ht(.045)), (c0[0][cols[-1]+1][1]+.02, ht(.045))], .3, 3.0); v.put(trim, BLK if not pk else GREY, 0.)
    if name in ('saloon', 'wagon'): v.put(v.mask([(c0[0][6][1]-.02, ht(.02)), (c0[0][cols[-1]+1][1]+.02, ht(.02))], .3, 1.5), (.78, .80, .82), 0.)
    if name == 'saloon':  # vent in the rear pillar
        zz = c0[1][cols[-1]+1][1]+.13; m = v.rr(zz, ht(.28), zz+.10, ht(.55), .02, sk=-.35); v.put(m, BLK, 0.); 
    # Doors.
    A, B = [arch_r(s, i) for i in (0, 1)]; a0, a1 = s['axles']; sill = .30; wt = ht(.02)
    d0 = s['cowl']+.13; fd = [(d0+.02, wt), (d0-.015, .72), (d0-.01, .42), (d0+.03, sill)]
    if pk: d1 = s['back']-.06; doors = [fd+[(d1-.04, sill), (d1, sill+.05), (d1, wt)]]
    else:
        p = s['pil'][0]; doors = [fd+[(p, sill), (p, wt)]]
        d1 = min(s['ge'], a1-.02); R = B+.055
        cv = [(a1+R*np.cos(t), s['wheel']+R*np.sin(t)) for t in np.linspace(np.pi*.985, np.pi*(.62 if name != 'hatch' else .70), 10)]
        cv = [q for q in cv if q[1] > sill+.03]; last = cv[-1]
        zt = s['pil'][1] if name == 'wagon' else max(last[0]+.03, d1)
        doors.append([(p, wt), (p, sill), (cv[0][0], sill)]+cv+[(zt, last[1]+.10), (zt, wt)])
    for d in doors: v.seam(d, 1.6)
    for d, zh in zip(doors, ([d1-.17] if pk else [s['pil'][0]-.16, zt-.17])):  # handles in their cups
        yh = s['belt']-.115; v.put(v.rr(zh-.065, yh-.026, zh+.065, yh+.026, .018, .4), BLK, 0.); m = v.rr(zh-.058, yh+.0, zh+.05, yh+.021, .008); v.put(m, GREY if name != 'pickup' else (.7, .71, .72), 0.); v.edge(m, .5, .2, 1)
        px = v.rr(zh+.078, yh-.006, zh+.092, yh+.008, .007); v.put(px, (.55, .56, .57), 0.)
    # Wing behind the front wheel, repeater, filler flap.
    m = v.rr(d0-.13, .685, d0-.075, .712, .008); v.put(m, (.95, .45, .06), 0.); v.edge(m, .4, .3, 1)
    zf = (a1+.30 if not pk else .95); v.seam([(zf+x, .77+q) for x, q in ((-.07, -.06), (.07, -.06), (.07, .06), (-.07, .06))], 1.2, True)
    if pk: v.put(v.mask([(.55, .26), (.55, 1.05)], .4, 4.5), BLK, 0.); [v.seam([(.66, yy_), (r-.14, yy_)], 1.2, deep=.5) for yy_ in (.80, .93)]
    # Rubbing strip and bumpers.
    st = [a0+A+.055, a1-B-.055]; hs = .032 if name != 'hatch' else .024
    def strip(z0, z1, yc, hh):
        m = v.rr(z0, yc-hh, z1, yc+hh, .012); v.put(m, GREY, 0.); v.edge(m, .22, .4, 2)
        for d in doors:
            for q in d:
                if z0 < q[0] < z1 and abs(q[1]-sill) < .02: v.mul(v.mask([(q[0], yc-hh), (q[0], yc+hh)], 0, 1.5), .2)
    strip(st[0], st[1], .56, hs)
    if not pk: strip(a1+B+.05, r-.17, .56, hs)
    bumpcol = {'saloon': None, 'wagon': GREY, 'hatch': None, 'pickup': (.62, .63, .65)}[name]
    ink = lambda z0, z1: v.mask([(z0, .20), (z1, .20), (z1, .512), (z0, .512)], .3)
    for z0, z1 in ((f-.12, a0-A), (a1+B, r+.12)):
        m = ink(z0, z1)
        if name == 'wagon': v.mul(m, .45); m = v.mask([(z0, .325), (z1, .325), (z1, .512), (z0, .512)], .3)
        if bumpcol is not None: v.put(m, bumpcol, 0.); v.c *= (1+m*.10*noise(h, w, 1.0))[..., None]
        v.mul(m*np.clip((.44-y)/.2, 0, 1), .55); v.mul(m*np.exp(-((y-.485)/.018)**2), 1.35)
        v.mul(v.mask([(z0, .515), (z1, .515)], .5, 2.5), .22)
        if bumpcol is None or pk: g = v.mask([(z0, .425), (z1, .425), (z1, .465), (z0, .465)], .3); v.put(g, GREY if not pk else BLK, 0.); v.edge(g, .2, .3, 2)
    m = v.mask([(a0+A, .235), (a1-B, .235), (a1-B, .335), (a0+A, .335)], .5); v.put(m, (.30, .30, .30), .8, .85)
    # Lamps that come round the corners.
    q = {'saloon': (.565, .665), 'wagon': (.545, .675), 'hatch': (.56, .66), 'pickup': (.60, .70)}[name]
    m = v.rr(f-.12, q[0], f+(.17 if not pk else .13), q[1], .025); lampface(v, m, (.88, .42, .08), .22, 5, False, .25)
    y0, y1 = LAMPS[name][2:]; m = v.rr(r-(.17 if not pk else .06), y0, r+.12, y1, .02); lampface(v, m, (.62, .05, .035), .25, 5, False, .22)
    # Wheel openings: the turned-in lip, dark inside.
    for i, a in enumerate(s['axles']):
        d = np.hypot(z-a, y-s['wheel'])-arch_r(s, i); v.mul(np.exp(-((d-.030)/.012)**2)*(y > .24), 1.22); v.mul(np.exp(-((d-.052)/.010)**2)*(y > .3), .80); v.mul(np.clip(1-(d-.0)/.018, 0, 1), .30)
    if name == 'wagon' or pk:
        for zz, yy_, rr_ in (((a1-B-.10, .335, .030), (a0+A+.07, .36, .022), (a1+.10, .735, .018)) if not pk else ((a1-B-.09, .40, .045), (a1+B+.04, .60, .03), (.62, .52, .03), (a0+A+.08, .38, .04), (1.9, .98, .02))): rust(v, zz, yy_, rr_)
    if pk or name == 'hatch':  # a scrape along the doors
        zz = .1 if pk else -.35
        for q in range(5): v.put(v.mask([(zz+q*.02, .69-q*.013), (zz+.35-q*.03, .70-q*.012)], .3, .9), (.62, .62, .60), .35, .6)
    sp = sum(np.exp(-(np.hypot((z-a-.42)/.34, (y-.33)/.17))**2) for a in s['axles'])*.75
    dirty(v, y, sp, .85 if not pk else 1.0)
    return v

def topv(name, s, V):
    k = V['k']; w, h = W, V['top'][3]; v = View(w, h, lambda z, x: ((z-V['z0'])*k, x*k)); v.k = k
    xx, yy = v.grid(); z = xx/k+V['z0']; x = yy/k; f, r = s['front'], s['rear']; pk = name == 'pickup'; ww = s['w']
    v.c[:] = (.74+.08*np.exp(-((x-.30)/.12)**2)-.10*np.clip((x-.55)/.3, 0, 1)+.02*noise(h, w, 24))[..., None]
    c = s['cowl']; hb = [(c+.10, .0), (c+.075, .35), (c+.0, ww-.14), (c-.12, ww-.105), (f+.20, ww-.23), (f+.12, ww-.36), (f+.085, 0)]
    v.seam(hb[1:-1] if False else hb, 1.7)
    for q in ((c-.10, .46, f+.30, .34),): m = v.mask([(q[0], q[1]), (q[2], q[3])], 1.4, 3); v.mul(m, 1.25); v.mul(np.roll(m, 5, 0), .80)
    if pk or name == 'wagon': v.put(v.rr(c-.55, .12, c-.30, .30, .02), BLK, 0.); [v.put(v.mask([(c-.53+q*.035, .13), (c-.53+q*.035, .29)], .3, 1.6), (.30, .30, .31), 0.) for q in range(7)]
    m = v.mask([(c+.02, 0), (c+.02, ww-.17), (c+.45, ww-.10), (c+.45, 0)], .8); v.put(m, BLK, 0.)   # the scuttle under the screen
    for q in np.arange(.08, .60, .045): v.mul(v.mask([(c+.03, q), (c+.075, q)], .2, 1.6), 3.2)
    if not pk:
        b = s['back']
        if name == 'saloon': v.seam([(b+.045, 0), (b+.02, ww-.20), (b+.10, ww-.13), (r-.09, ww-.17), (r-.07, 0)], 1.7)
        # Roof gutters.
        v.seam([(s['roof0']+.03, ww-.275), (s['roof1']-.02, ww-.275)], 1.4, deep=.4)
    else:
        m = v.mask([(.55, 0), (.55, ww-.10), (r-.05, ww-.10), (r-.05, 0)], .5); v.put(m, (.21, .21, .215), .22)
        for q in np.arange(.06, ww-.1, .13): mm = v.mask([(.60, q), (r-.09, q)], .8, 5); v.mul(mm, 1.45); v.mul(np.roll(mm, 5, 0), .6)
        n = np.clip(noise(h, w, 6)-.6, 0, 1)*m; v.c = v.c*(1-n[..., None]*.7)+np.array([.34, .22, .13])*n[..., None]*.7
        v.put(v.mask([(.55, ww-.10), (r-.05, ww-.10), (r-.05, ww-.07), (.55, ww-.07)], .4), GREY, 0.)
        v.put(v.mask([(r-.055, 0), (r-.055, ww-.1)], .4, 3), GREY, 0.)
    # Dust settles on flat panels, rain leaves marks, sun bleaches old lacquer.
    n = noise(h, w, 10)*.5+noise(h, w, 2.5)*.35; d = np.clip(.10+n*.12, 0, .4); v.c = v.c*(1-d[..., None])+np.array([.62, .58, .50])*d[..., None]; v.a *= 1-d*.55
    ch = gf((noise(h, w, .7) > 3.0).astype(float), .4)*np.clip((c-.4-z)/.6, 0, 1)*2; v.put(np.clip(ch, 0, 1), (.30, .26, .22), .2)
    if name in ('wagon', 'pickup'):
        p = np.clip((noise(h, w, 16)-1.0)*1.6, 0, 1); v.c = v.c*(1-p[..., None]*.35)+.86*p[..., None]*.35; v.a *= 1-p*.30
    return v

def plate(v, cx, cy, text):
    """An Israeli plate of the time: yellow, black figures."""
    v.put(v.rr(cx-.275, cy-.070, cx+.275, cy+.070, .010, .3), BLK, 0.); m = v.rr(cx-.262, cy-.057, cx+.262, cy+.057, .008); v.put(m, (.93, .70, .06), 0.)
    x0, y0 = v.pt(cx, cy); im = Image.new('L', (v.w*4, v.h*4)); f = ImageFont.truetype(FONT, int(.105*v.k*4)); d = ImageDraw.Draw(im)
    d.text((x0*4, y0*4), text, fill=255, font=f, anchor='mm'); t = np.asarray(im.resize((v.w, v.h), Image.BOX), float)/255; v.put(t, BLK, 0.); v.edge(m, .18, .25, 1)

def lampbox(v, sd, x0, x1, y0, y1, r=.03, sk=0.):
    """A headlamp: chrome bowl behind ribbed glass."""
    m = v.rr(sd*x0, y0, sd*x1, y1, r, sk=sk); v.put(v.rr(sd*x0-sd*-.0-.012, y0-.012, sd*x1+.012, y1+.012, r+.01, .3) if sd > 0 else v.rr(sd*x1-.012, y0-.012, sd*x0+.012, y1+.012, r+.01, .3), BLK, 0.)
    lampface(v, m, (.70, .73, .75), .20, 11, True, .45)
    xx, yy = v.grid(); cx, cy = v.pt(sd*(x0+x1)/2, (y0+y1)/2); d = np.hypot(xx-cx, yy-cy)/v.k; rr = (y1-y0)*.40
    ring_ = np.exp(-((d-rr)/.006)**2)*m; v.mul(ring_, .55); v.c = np.clip(v.c+(np.exp(-(d/.016)**2)*m)[..., None]*.35, 0, 1); v.edge(m, .10, .25, 1)
    return m

def front(name, s, V):
    k = V['kf']; w, h = 512, V['hf']; v = View(w, h, lambda x, y: ((.92-x)*k, (V['ytop']-y)*k)); v.k = k
    xx, yy = v.grid(); x = .92-xx/k; y = V['ytop']-yy/k; ww = s['w']; pk = name == 'pickup'; f = s['front']; lip = belt(s, f)
    v.c[:] = (.64+.14*np.clip((y-.5)/.3, 0, 1)-.16*np.clip((.45-y)/.2, 0, 1)+.02*noise(h, w, 25, 6))[..., None]
    y0, y1 = {'saloon': (.565, .672), 'wagon': (.545, .682), 'hatch': (.56, .668), 'pickup': (.60, .80)}[name]
    if name == 'saloon':
        m = v.rr(-.30, y0+.012, .30, y1-.008, .02); v.put(m, BLK, 0.)
        for q in range(4): v.put(v.mask([(-.29, y0+.027+q*.020), (.30, y0+.027+q*.020)], .3, 1.6), (.42, .43, .44), 0.)
        fr = v.rr(-.315, y0+.0, .315, y1+.004, .028)-v.rr(-.298, y0+.014, .298, y1-.010, .02); v.put(np.clip(fr, 0, 1), (.80, .82, .84), 0.)
        for sd in (1, -1): lampbox(v, sd, .33, .635, y0, y1, .03)
    if name == 'wagon':
        m = v.rr(-.62, y0-.008, .62, y1+.008, .02); v.put(m, BLK, 0.)
        for q in np.arange(-.30, .301, .040): v.put(v.mask([(q, y0+.01), (q, y1-.01)], .3, 1.5), (.30, .30, .31), 0.)
        v.put(v.mask([(-.31, (y0+y1)/2), (.31, (y0+y1)/2)], .3, 3.2), (.74, .76, .78), 0.)
        for sd in (1, -1): lampbox(v, sd, .345, .64, y0, y1, .012)
    if name == 'hatch':
        m = v.rr(-.27, y0+.045, .27, y1-.012, .02); v.put(m, BLK, 0.); v.edge(m, 0, 0)
        for sd in (1, -1): lampbox(v, sd, .30, .585, y0, y1, .045)
    if pk:
        m = v.rr(-.70, y0-.015, .70, y1+.02, .03); v.put(m, (.085, .085, .09), 0.); v.edge(m, .2, .3)
        for q in range(6): v.put(v.mask([(-.38, y0+.02+q*.033), (.38, y0+.02+q*.033)], .3, 3.0), (.36, .37, .38), 0.); v.mul(v.mask([(-.38, y0+.012+q*.033), (.38, y0+.012+q*.033)], .3, 1.2), .3)
        for sd in (1, -1):
            cx = sd*.52; C = lambda rr: v.mask([(cx+rr*np.cos(t), (y0+y1)/2+rr*np.sin(t)) for t in np.linspace(0, 6.28, 40)])
            v.put(C(.102), (.72, .74, .76), 0.); lampface(v, C(.088), (.70, .73, .75), .16, 11, True, .5)
            v.mul(np.clip(C(.106)-C(.100), 0, 1), .3)
    for sd in (1, -1):  # corner indicators
        a = {'saloon': .650, 'wagon': .655, 'hatch': .600, 'pickup': .638}[name]; m = v.rr(sd*a, y0 if not pk else y0-.0, sd*.92, y1 if not pk else y0+.10, .02) if not pk else v.rr(sd*.655, .60, sd*.92, .70, .02)
        lampface(v, m, (.90, .43, .08), .22, 5, False, .25)
    # A plain round badge, nobody's.
    if name != 'hatch':
        C = lambda rr, cy: v.mask([(rr*np.cos(t), cy+rr*np.sin(t)) for t in np.linspace(0, 6.28, 30)]); cy = (y0+y1)/2; v.put(C(.030, cy), (.75, .77, .79), 0.); v.put(C(.021, cy), (.25, .26, .28), 0.)
    # Bumper with its insert, air intake, plate.
    top = .512; m = v.mask([(-.92, .18), (.92, .18), (.92, top), (-.92, top)], .3)
    if name == 'wagon': v.mul(m, .45); m = v.mask([(-.92, .325), (.92, .325), (.92, top), (-.92, top)], .3); v.put(m, GREY, 0.)
    if pk: v.put(m, (.60, .61, .63), 0.); v.c *= (1+m*(.35*np.sin((y-.30)*24)))[..., None]
    v.mul(m*np.clip((.42-y)/.2, 0, 1), .5); v.mul(m*np.exp(-((y-.488)/.016)**2), 1.4); v.mul(v.mask([(-.92, top+.004), (.92, top+.004)], .5, 3), .22)
    if name != 'wagon': g = v.mask([(-.92, .425), (.92, .425), (.92, .465), (-.92, .465)], .3); v.put(g, GREY if not pk else BLK, 0.); v.edge(g, .2, .3, 2)
    m = v.rr(-.40, .262, .40, .335, .02); v.put(m, (.02, .02, .022), 0.); v.edge(m, .0, .0)
    for q in range(3): v.put(v.mask([(-.39, .278+q*.02), (.39, .278+q*.02)], .3, 1.4), (.14, .14, .145), 0.)
    if name in ('saloon', 'hatch'):
        for sd in (1, -1): m = v.rr(sd*.47, .268, sd*.60, .330, .018); v.put(m, BLK, 0.); lampface(v, v.rr(sd*.482, .276, sd*.588, .322, .012), (.80, .72, .42), .2, 7, True, .3)
    plate(v, 0, .412, {'saloon': '94-214-06', 'wagon': '94-587-31', 'hatch': '61-330-27', 'pickup': '94-761-18'}[name])
    # Windscreen.
    vs = (.085, .35, .65, .90); c0 = [cabin_cols(s, q)[0] for q in vs]; edge = s['roof']-.092
    hy = lambda q, zz: belt(s, max(zz, s['cowl']+.02))+(edge-belt(s, max(zz, s['cowl']+.02)))*q
    R = [(c0[j][3][0], hy(q, c0[j][3][1])) for j, q in enumerate(vs)]; P = R+[(-a, b) for a, b in R[::-1]]
    v.c = np.where((y > s['belt']+.0)[..., None], .76, v.c)
    window(v, P, strip=True, glare=(.22, .62))
    for q in (-.42, .10):  # wipers and the clean arcs they leave
        bx, by = q, hy(.10, s['cowl']); v.put(v.mask([(bx, by), (bx+.12, by+.03), (bx+.50, by+.045)], .3, 2.0), BLK, 1.)
    # Chips, flies and dust.
    dirty(v, y, 0*y, .75, .22, .58)
    return v

def rear(name, s, V):
    k = V['kf']; w, h = 512, V['hf']; v = View(w, h, lambda x, y: ((.92+x)*k, (V['ytop']-y)*k)); v.k = k
    xx, yy = v.grid(); x = xx/k-.92; y = V['ytop']-yy/k; ww = s['w']; pk = name == 'pickup'; b = s['belt']
    v.c[:] = (.62+.14*np.clip((y-.5)/.4, 0, 1)-.16*np.clip((.45-y)/.2, 0, 1)+.02*noise(h, w, 25, 6))[..., None]
    x0, x1, y0, y1 = LAMPS[name]
    if name == 'saloon':
        v.put(v.rr(-.355, y0+.01, .355, y1-.01, .01), (.13, .13, .135), 0.); v.seam([(-.70, .54), (-.70, .80), (-.66, .90)], 1.5); v.seam([(.70, .54), (.70, .80), (.66, .90)], 1.5); v.seam([(-.70, .545), (.70, .545)], 1.5)
        plate(v, 0, (y0+y1)/2, '94-214-06')
    elif not pk:
        e = .66; v.seam([(-e, .53), (e, .53), (e, .80), (e-.05, b+.02)], 1.6); v.seam([(-e, .53), (-e, .80), (-e+.05, b+.02)], 1.6)
        plate(v, 0, .645, '94-587-31' if name == 'wagon' else '61-330-27'); m = v.rr(-.20, .735, .20, .765, .01); v.put(m, GREY, 0.); v.edge(m, .3, .3, 1)
    else:
        v.seam([(-.70, .55), (.70, .55), (.70, 1.0), (-.70, 1.0)], 1.8, True); m = v.rr(-.60, .62, .60, .92, .04); s_ = gf(m, 2); v.c = v.c*(1+(.8*(np.roll(s_, 3, 0)-np.roll(s_, -3, 0)))[..., None])
        plate(v, 0, .645, '94-761-18'); m = v.rr(-.11, .90, .11, .95, .012); v.put(m, BLK, 0.); m = v.rr(-.09, .925, .09, .94, .006); v.put(m, (.6, .61, .62), 0.)
        rust(v, .55, .585, .03); rust(v, -.30, .57, .022)
    for sd in (1, -1):
        X = lambda a, c, d, e, r=.012: v.rr(sd*a, d, sd*c, e, r)
        v.put(v.rr(sd*x0-sd*.012, y0-.012, sd*.92, y1+.012, .015, .3), BLK, 0.)
        if name in ('saloon',): parts = [((x0, x0+.10), (y0, y1), (.86, .86, .84)), ((x0+.105, .92), (y0+.075, y1), (.88, .40, .06)), ((x0+.105, .92), (y0, y0+.07), (.70, .045, .03))]
        elif name == 'hatch': parts = [((x0, .92), (y1-.07, y1), (.88, .40, .06)), ((x0, .92), (y0+.055, y1-.075), (.70, .045, .03)), ((x0, .92), (y0, y0+.05), (.84, .84, .82))]
        else: parts = [((x0, .92), (y1-.065, y1), (.88, .40, .06)), ((x0, .92), (y0+.075, y1-.07), (.70, .045, .03)), ((x0, .92), (y0, y0+.07), (.84, .84, .82))]
        for (a, c), (d, e), col in parts: lampface(v, X(a, c, d, e), col, .24, 6, False, .22)
    # Keyhole and a plain name strip with no name on it.
    if not pk: C = v.mask([(.012*np.cos(t), .80+.012*np.sin(t)) for t in np.linspace(0, 6.28, 16)]); v.put(C, (.7, .71, .72), 0.)
    top = .512; m = v.mask([(-.92, .18), (.92, .18), (.92, top), (-.92, top)], .3)
    if name == 'wagon': v.mul(m, .45); m = v.mask([(-.92, .325), (.92, .325), (.92, top), (-.92, top)], .3); v.put(m, GREY, 0.)
    if pk: v.put(m, (.17, .17, .175), 0.)
    v.mul(m*np.clip((.42-y)/.2, 0, 1), .5); v.mul(m*np.exp(-((y-.488)/.016)**2), 1.35); v.mul(v.mask([(-.92, top+.004), (.92, top+.004)], .5, 3), .22)
    if name != 'wagon' and not pk: g = v.mask([(-.92, .425), (.92, .425), (.92, .465), (-.92, .465)], .3); v.put(g, GREY, 0.); v.edge(g, .2, .3, 2)
    v.c = np.where((y > b+.03)[..., None], .76, v.c)
    vs = (.085, .35, .65, .90); c0 = [cabin_cols(s, q)[0] for q in vs]; edge = s['roof']-.092; n = len(c0[0])
    R = [(c0[j][n-4][0], b+(edge-b)*q) for j, q in enumerate(vs)]; P = R+[(-a, c) for a, c in R[::-1]]
    m = window(v, P, glare=(.3, .68))
    if not pk:
        for q in np.linspace(.18, .82, 9): v.put(v.mask([(-.5, b+(edge-b)*q), (.5, b+(edge-b)*q)], .3, .8)*m, (.30, .16, .08), .75, .8)   # demister wires
    if name in ('hatch', 'wagon'): v.put(v.mask([(0, b+.05), (.10, b+.07), (.42, b+.085)], .3, 2.2), BLK, 1.)
    # Soot on the exhaust side, dust thrown up behind.
    soot = np.exp(-(np.hypot((x+ww*.55)/.20, (y-.34)/.12))**2)*.7; v.put(soot, (.05, .045, .04), None)
    dirty(v, y, 0*y, 1.15, .22, .74)
    return v

def sheet(name):
    s = CARS[name]; V = views(s); C = np.zeros((H, W, 3)); A = np.zeros((H, W))
    for key, fn in (('side', side), ('top', topv), ('front', front), ('rear', rear)):
        v = fn(name, s, V); x, y, w, h = V[key]; h = min(h, H-y); C[y:y+h, x:x+w] = v.c[:h, :w]; A[y:y+h, x:x+w] = v.a[:h, :w]
    y, x = [int(q) for q in (uv(s, V, 'side', np.array([0, .17, s['axles'][0]]))[::-1]*[H, W])]
    C[max(0, y-5):y+6, x-5:x+6] = .03; A[max(0, y-5):y+6, x-5:x+6] = 0
    # The colours are light: store them the way pictures are.
    return Image.fromarray((np.dstack([np.clip(C, 0, 1)**(1/1.6), np.clip(A, 0, 1)])*255+.5).astype('u1'))

def wheels():
    n = 256; out = Image.new('RGBA', (512, 512))
    for i, (cx, cy) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))):
        yy, xx = np.mgrid[0:n, 0:n]; x, y = (xx+.5)/n*2-1, (yy+.5)/n*2-1; r = np.hypot(x, y)/.97; a = np.arctan2(x, -y); c = np.full((n, n, 3), .075)
        lt = .5-.5*y  # light from above
        tyre = (r > .66); c[...] = .085
        c *= (1+.25*np.exp(-((r-.92)/.02)**2)-.5*np.exp(-((r-.80)/.008)**2)+.3*np.exp(-((r-.785)/.006)**2))[..., None]
        blk = (np.cos(a*46) > .1)&(r > .945); c[blk] *= .45
        scuff = np.clip(noise(n, n, 5)*.4+.35, 0, 1)*np.clip((r-.70)/.1, 0, 1); c = c*(1-scuff[..., None]*.35)+np.array([.32, .28, .22])*scuff[..., None]*.35
        cap = r <= .655; sil = np.array([.60, .61, .63])
        f = np.full((n, n), 1.)
        if i == 0:  # a plastic cap with nine leaning spokes
            s = np.cos(a*9+r*2.2); hole = (s > .35)&(r > .30)&(r < .56); f = .80+.28*lt; f = np.where(hole, .10, f); e = np.clip(gf(hole.astype(float), 1.4)-hole, 0, 1); f *= 1+.5*e*(y > 0)-.5*e*(y <= 0)
        if i == 1:  # steel with slots and a chrome dome
            s = np.cos(a*10); hole = (s > .45)&(r > .43)&(r < .55); f = .62+.25*lt; f = np.where(hole, .08, f); dome = r < .30; f = np.where(dome, .55+.8*np.clip(.5-.9*y/.3*.5+.25*np.sin(y*26), 0, 1), f); f *= 1-.6*np.exp(-((r-.31)/.015)**2)
        if i == 2:  # three broad blades
            s = np.cos(a*6); hole = (s > .0)&(r > .24)&(r < .54)&(np.abs(r-.39-.10*s) < .13); f = .82+.26*lt; f = np.where(hole, .12, f)
        if i == 3:  # a white steel wheel with round holes, rusty
            s = np.zeros((n, n), bool)
            for q in range(8): t = q*np.pi/4; s |= np.hypot(x-.47*np.sin(t), y+.47*np.cos(t)) < .058
            f = .95+.25*lt; f = np.where(s, .06, f); f = np.where(r < .22, .30+.5*lt, f); f *= 1-.55*np.exp(-((r-.23)/.014)**2)
            for q in range(5): t = q*2*np.pi/5; f = np.where(np.hypot(x-.30*np.sin(t), y+.30*np.cos(t)) < .028, .35, f)
        f = f*(1-.55*np.exp(-((r-.60)/.018)**2)); f = np.where(np.abs(r-.635) < .02, (.75+.6*lt), f)
        d = np.clip(noise(n, n, 4)*.3+noise(n, n, 1)*.12+.30+(r-.3)*.5, 0, .75)
        rimc = sil*f[..., None]*(1.0 if i != 3 else 1.1); rimc = rimc*(1-d[..., None]*.55)+np.array([.26, .20, .14])*np.minimum(1, f+.2)[..., None]*d[..., None]*.55
        m = gf(cap.astype(float), .6)[..., None]; c = c*(1-m)+rimc*m; c *= (1-.75*np.exp(-((r-.675)/.014)**2))[..., None]
        c[r > .985] = .06
        im = Image.fromarray((np.dstack([np.clip(c, 0, 1)**(1/1.6), 0*r])*255).astype('u1')); out.paste(im, (cx*n, cy*n))
    return out

def grime(n=512):
    """Red: wear and shade, green: dust, blue: mud and oil. Repeats."""
    r = .55+.10*noise(n, n, 14)+.06*noise(n, n, 3)+.05*noise(n, n, 1)
    for _ in range(90):
        im = Image.new('L', (n, n)); d = ImageDraw.Draw(im); x, y = rng.integers(0, n, 2); a = rng.uniform(-.5, .5); l = rng.integers(8, 60); d.line((x, y, x+l*np.cos(a), y+l*np.sin(a)), fill=255); r += np.asarray(im, float)/255*rng.choice([.22, -.3])
    g = np.clip(.28+.22*noise(n, n, 10)+.12*noise(n, n, 1.5, 12), 0, 1); b = np.clip(.18+.26*noise(n, n, 8)+.16*noise(n, n, 1.6), 0, 1)
    return Image.fromarray((np.dstack([np.clip(r, 0, 1), g, b])*255).astype('u1'))

if __name__ == '__main__':
    out = sys.argv[1]
    for n in sys.argv[2:] or list(CARS)+['wheels', 'grime']: (wheels() if n == 'wheels' else grime() if n == 'grime' else sheet(n)).save(f'{out}/{n}.png')
