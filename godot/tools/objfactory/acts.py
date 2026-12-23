"""Iconos de acción (botones táctiles) y de talentos: assets/icons/acts.png + entrada «acts» de icons.json.  python3 tools/objfactory/acts.py
Se dibujan a 8x con vectores, se reducen a 64 px y se pasan a 3 tonos con contorno oscuro, como los demás glifos."""
import json, os, sys
from math import cos, sin, pi
from PIL import Image, ImageDraw, ImageChops, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'icons'); K = 8; N = 64
CY, AM, VI, RE, GR, WH, BL, PI = (92, 225, 245), (255, 205, 90), (196, 130, 255), (255, 96, 96), (130, 240, 120), (235, 248, 255), (95, 160, 255), (255, 130, 205)
class G:
    """Lienzo con capas de color: cada figura usa coordenadas 0-64."""
    def __init__(s): s.im = Image.new('RGBA', (N*K, N*K)); 
    def _put(s, c, f):
        m = Image.new('L', s.im.size); f(ImageDraw.Draw(m)); s.im.paste(Image.new('RGBA', s.im.size, c+(255,)), (0, 0), m)
    def cut(s, f): m = Image.new('L', s.im.size); f(ImageDraw.Draw(m)); a = ImageChops.subtract(s.im.getchannel('A'), m); s.im.putalpha(a)
    def poly(s, p, c): s._put(c, lambda d: d.polygon([(x*K, y*K) for x, y in p], fill=255))
    def cpoly(s, p): s.cut(lambda d: d.polygon([(x*K, y*K) for x, y in p], fill=255))
    def disc(s, x, y, r, c, ry=None): ry = ry or r; s._put(c, lambda d: d.ellipse([(x-r)*K, (y-ry)*K, (x+r)*K, (y+ry)*K], fill=255))
    def cdisc(s, x, y, r, ry=None): ry = ry or r; s.cut(lambda d: d.ellipse([(x-r)*K, (y-ry)*K, (x+r)*K, (y+ry)*K], fill=255))
    def line(s, p, w, c):   # trazo de ancho w con puntas redondeadas (w puede ser [inicio, fin])
        a, b = (w, w) if not isinstance(w, (list, tuple)) else w; n = 40; q = []
        L = [((p[i][0]-p[i-1][0])**2+(p[i][1]-p[i-1][1])**2)**.5 for i in range(1, len(p))]; T = sum(L)
        for i in range(n*len(L)+1):
            t = T*i/(n*len(L)); j = 0
            while j < len(L)-1 and t > L[j]: t -= L[j]; j += 1
            u = min(1, t/max(L[j], 1e-6)); q.append((p[j][0]+(p[j+1][0]-p[j][0])*u, p[j][1]+(p[j+1][1]-p[j][1])*u, a+(b-a)*i/(n*len(L))))
        s._put(c, lambda d: [d.ellipse([(x-r/2)*K, (y-r/2)*K, (x+r/2)*K, (y+r/2)*K], fill=255) for x, y, r in q])
    def arc(s, x, y, r, a0, a1, w, c, ry=None): ry = ry or r; s.line([(x+r*cos(a0+(a1-a0)*i/24), y+ry*sin(a0+(a1-a0)*i/24)) for i in range(25)], w, c)
    def star(s, x, y, r, r2, n, c, a=-pi/2): s.poly([(x+(r if i % 2 == 0 else r2)*cos(a+pi*i/n), y+(r if i % 2 == 0 else r2)*sin(a+pi*i/n)) for i in range(2*n)], c)
    def head(s, x, y, a, r, c): s.poly([(x+r*cos(a), y+r*sin(a)), (x+r*cos(a+2.35), y+r*sin(a+2.35)), (x+r*.25*cos(a+pi), y+r*.25*sin(a+pi)), (x+r*cos(a-2.35), y+r*sin(a-2.35))], c)
    def moon(s, x, y, r, dx, dy, r2, c):
        m = Image.new('L', s.im.size); d = ImageDraw.Draw(m); d.ellipse([(x-r)*K, (y-r)*K, (x+r)*K, (y+r)*K], fill=255); d.ellipse([(x+dx-r2)*K, (y+dy-r2)*K, (x+dx+r2)*K, (y+dy+r2)*K], fill=0); s.im.paste(Image.new('RGBA', s.im.size, c+(255,)), (0, 0), m)
    def blade(s, x0, y0, x1, y1, w, c, tip=.22):   # hoja: rombo alargado con filo claro
        dx, dy = x1-x0, y1-y0; L = (dx*dx+dy*dy)**.5; ux, uy = dx/L, dy/L; px, py = -uy*w/2, ux*w/2; mx, my = x0+dx*(1-tip), y0+dy*(1-tip)
        s.poly([(x0+px, y0+py), (mx+px, my+py), (x1, y1), (mx-px, my-py), (x0-px, y0-py)], c); s.poly([(x0, y0), (mx, my), (x1, y1), (mx-px, my-py), (x0-px, y0-py)], tuple(min(255, int(v*.45+145)) for v in c))
    def done(s):
        im = s.im.resize((N, N), Image.LANCZOS); a = im.getchannel('A').point(lambda v: 255 if v > 120 else 0); px = im.load(); o = Image.new('RGBA', (N, N))
        for y in range(N):   # tres tonos: luz arriba, sombra abajo
            for x in range(N):
                if a.getpixel((x, y)):
                    r, g, b, _ = px[x, y]; k = 1.10 if y < 22 else (1.0 if y < 43 else .80); o.putpixel((x, y), (min(255, int(r*k)), min(255, int(g*k)), min(255, int(b*k)), 255))
        e = a.filter(ImageFilter.MaxFilter(3)); bg = Image.new('RGBA', (N, N), (8, 14, 26, 255)); bg.putalpha(e); bg.alpha_composite(o); return bg

def pers(g, x, y, c, k=1.0):   # figura corriendo
    g.disc(x+7*k, y-14*k, 4.6*k, c); g.line([(x+4*k, y-7*k), (x-2*k, y+5*k)], 7*k, c); g.line([(x-2*k, y+5*k), (x+7*k, y+9*k), (x+5*k, y+19*k)], 4.6*k, c); g.line([(x-2*k, y+5*k), (x-6*k, y+13*k), (x-15*k, y+14*k)], 4.6*k, c); g.line([(x+4*k, y-6*k), (x+12*k, y-1*k), (x+17*k, y-6*k)], 3.8*k, c); g.line([(x+3*k, y-6*k), (x-7*k, y-4*k), (x-9*k, y+3*k)], 3.8*k, c)
D = {}
def ic(f): D[f.__name__[1:]] = f; return f
@ic
def _a_heavy(g): g.star(20, 44, 17, 7, 8, AM); g.disc(20, 44, 5, WH); g.blade(54, 8, 23, 41, 11, CY); g.line([(47, 7), (57, 17)], 5, BL)
@ic
def _a_mega(g): g.disc(40, 32, 15, AM); g.disc(40, 32, 9, WH); g.poly([(4, 22), (30, 27), (30, 37), (4, 42)], CY); g.line([(12, 32), (34, 32)], 5, WH); g.line([(52, 14), (57, 9)], 4, AM); g.line([(52, 50), (57, 55)], 4, AM); g.line([(58, 32), (61, 32)], 4, AM)
@ic
def _a_dodge(g): pers(g, 35, 32, WH, 1.15); [g.line([(4+3*i, 20+11*i), (15+2*i, 20+11*i)], 4, CY) for i in range(3)]
@ic
def _a_jump(g): g.poly([(32, 4), (52, 25), (41, 25), (41, 40), (23, 40), (23, 25), (12, 25)], WH); g.arc(32, 46, 21, .15, pi-.15, 5, CY, 9); g.arc(32, 45, 11, .2, pi-.2, 4, BL, 5)
@ic
def _a_block(g): p = [(32, 5), (55, 13), (53, 36), (32, 59), (11, 36), (9, 13)]; g.poly(p, CY); q = [(32+(x-32)*.74, 31+(y-31)*.74) for x, y in p]; g.poly(q, (28, 78, 120)); g.star(32, 30, 14, 5, 4, WH)
@ic
def _a_swap(g):
    for s, c in ((0, WH), (pi, CY)): g.arc(32, 32, 20, s+.35, s+2.5, 7, c); a = s+2.55; g.head(32+20*cos(a), 32+20*sin(a), a+pi/2+.25, 12, c)
@ic
def _s_sword(g): [g.line([(32-25*cos(a), 32-25*sin(a)), (32, 32+3*sin(a*3)), (32+25*cos(a), 32+25*sin(a))], [1, 9] if i % 2 else [9, 1], c) for i, (a, c) in enumerate(((-.7, CY), (.75, BL), (.02, WH)))]; g.star(32, 32, 9, 3, 4, WH)
@ic
def _s_pistol(g): [(g.line([(32+11*cos(a), 32+11*sin(a)), (32+22*cos(a), 32+22*sin(a))], [2, 5], BL), g.disc(32+24*cos(a), 32+24*sin(a), 4, WH)) for a in [2*pi*i/8 for i in range(8)]]; g.disc(32, 32, 9, CY); g.disc(32, 32, 4, WH)
@ic
def _s_scythe(g): g.moon(30, 32, 26, 11, -6, 21, CY); g.moon(40, 34, 14, 6, -4, 11, WH)
@ic
def _s_spear(g): [(g.line([(6, y+dy), (40, y)], [2, 5], BL), g.poly([(38, y-6), (59-abs(i-1)*7, y), (38, y+6), (43, y)], WH if i == 1 else CY)) for i, (y, dy) in enumerate(((14, 6), (32, 0), (50, -6)))]
@ic
def _s_whip(g): g.line([(32+(3+i*.47)*cos(i*.23), 32+(3+i*.42)*sin(i*.23)) for i in range(54)], [3, 7], CY); g.line([(32+(3+i*.47)*cos(i*.23+pi), 32+(3+i*.42)*sin(i*.23+pi)) for i in range(40)], [2, 5], WH)
@ic
def _s_dagger(g): g.blade(12, 54, 50, 8, 11, CY); g.blade(52, 54, 14, 8, 11, WH); g.line([(9, 44), (20, 55)], 5, BL); g.line([(55, 44), (44, 55)], 5, BL)
def _sol(g, c=AM): g.star(32, 32, 30, 20, 12, c); g.disc(32, 32, 18, (12, 20, 38))
@ic
def _u_sword(g): _sol(g); g.blade(32, 54, 32, 8, 12, WH); g.line([(22, 46), (42, 46)], 5, CY); g.line([(32, 47), (32, 58)], 5, BL)
@ic
def _u_pistol(g): _sol(g); [g.poly([(x-3, 12+d), (x+3, 12+d), (x+1.5, 40+d), (x-1.5, 40+d)], WH) for x, d in ((22, 4), (32, -2), (42, 4))]; [g.disc(x, 46-abs(x-32)*.2, 4, CY) for x in (22, 32, 42)]
@ic
def _u_scythe(g): _sol(g, VI); g.moon(32, 32, 17, 7, -4, 13, WH); g.disc(38, 30, 3.5, VI)
@ic
def _u_spear(g): _sol(g); g.poly([(38, 4), (20, 34), (30, 34), (24, 60), (46, 27), (35, 27), (44, 4)], WH)
@ic
def _u_whip(g): _sol(g, PI); g.line([(32+(2+i*.36)*cos(i*.26), 32+(2+i*.36)*sin(i*.26)) for i in range(42)], [3, 6], WH)
@ic
def _u_dagger(g): _sol(g, CY); [g.poly([(32+4*cos(a+1.5), 32+4*sin(a+1.5)), (32+17*cos(a), 32+17*sin(a)), (32+8*cos(a-.7), 32+8*sin(a-.7))], WH) for a in [2*pi*i/5 for i in range(5)]]
@ic
def _t_tal(g): g.line([(32, 58), (32, 34)], 6, CY); g.line([(32, 40), (14, 24)], 5, CY); g.line([(32, 40), (50, 24)], 5, CY); [(g.disc(x, y, 9, c), g.disc(x, y, 4, WH)) for x, y, c in ((32, 14, AM), (12, 22, BL), (52, 22, VI))]
@ic
def _k_parry(g): _a_block(g); g.star(47, 16, 15, 5, 4, AM); g.disc(47, 16, 3, WH)
@ic
def _k_clone(g): pers(g, 22, 34, BL, .95); pers(g, 40, 32, WH, 1.05)
@ic
def _k_pull(g): [(g.line([(32+28*cos(a), 32+28*sin(a)), (32+17*cos(a), 32+17*sin(a))], 5, CY), g.head(32+15*cos(a), 32+15*sin(a), a+pi, 9, CY)) for a in [pi/4+pi/2*i for i in range(4)]]; g.disc(32, 32, 7, WH)
@ic
def _k_echo(g): [g.arc(10, 32, 14+13*i, -.85, .85, 6-i, c) for i, c in enumerate((WH, CY, BL))]
@ic
def _k_field(g): g.disc(32, 40, 28, CY, 16); g.disc(32, 40, 23, (20, 60, 96), 12); g.disc(32, 40, 13, CY, 7); g.disc(32, 40, 9, (20, 60, 96), 4.5); [g.poly([(x-3, 40), (x+3, 40), (x, 8+abs(x-32)*.5)], WH) for x in (18, 32, 46)]
@ic
def _k_quake(g): [g.poly([(x-7, 54-i*3), (x-3, 54-i*3-h), (x+2, 54-i*3-h-7), (x+6, 54-i*3)], c) for i, (x, h, c) in enumerate(((12, 12, BL), (28, 24, CY), (48, 38, WH)))]; g.line([(4, 57), (60, 52)], 5, AM)
@ic
def _k_twice(g): g.moon(26, 34, 21, 9, -5, 17, CY); g.moon(42, 30, 21, 9, -5, 17, WH)
@ic
def _k_ritmo(g): g.line([(4, 36), (15, 36), (21, 18), (30, 54), (38, 10), (45, 40), (50, 32), (60, 32)], 5.5, PI)
@ic
def _k_aire(g): g.star(32, 18, 15, 6, 4, AM); g.disc(32, 18, 4, WH); g.head(32, 40, -pi/2, 13, CY); g.head(32, 53, -pi/2, 13, BL)
@ic
def _k_rebote(g): g.line([(6, 12), (26, 46), (46, 14)], [3, 6], CY); g.head(50, 9, -.95, 11, WH); g.line([(12, 54), (42, 54)], 6, AM)
@ic
def _k_alma(g): g.line([(30, 28), (20, 46), (34, 52), (22, 60)], [20, 2], BL); g.disc(32, 24, 17, CY); g.disc(26, 23, 4, (10, 20, 40)); g.disc(38, 23, 4, (10, 20, 40)); g.disc(32, 33, 3, (10, 20, 40), 4)
@ic
def _k_punta(g): g.line([(4, 58), (34, 28)], 5, BL); g.poly([(28, 26), (56, 6), (38, 36)], WH); g.star(52, 11, 12, 3, 4, AM)
@ic
def _k_cometa(g): g.poly([(3, 14), (38, 24), (38, 42), (10, 50), (24, 36), (2, 32), (22, 28)], BL); g.disc(43, 33, 15, CY); g.disc(46, 33, 8, WH)
@ic
def _k_caida(g): g.poly([(32, 42), (14, 22), (25, 22), (25, 5), (39, 5), (39, 22), (50, 22)], WH); [g.line([(32+s*10, 52), (32+s*26, 44)], 5, AM) for s in (-1, 1)]; g.line([(16, 58), (48, 58)], 5, CY)
@ic
def _k_vuelo(g): g.line([(6, 20), (18, 50), (30, 24), (42, 50), (54, 14)], [3, 6], CY); g.head(56, 9, -1.25, 11, WH); [g.line([(x-8, 57), (x+8, 57)], 4.5, AM) for x in (18, 42)]
@ic
def _k_lazo(g): g.disc(40, 22, 19, AM, 14); g.cdisc(40, 22, 13, 8.5); g.line([(26, 32), (16, 40), (22, 50), (8, 58)], [6, 4], AM); g.disc(40, 22, 4, WH)
@ic
def _k_atar(g): [(g.disc(x, y, 12, c, 9), g.cdisc(x, y, 6.5, 4)) for x, y, c in ((16, 20, CY), (32, 32, WH), (48, 44, CY))]
@ic
def _k_tormenta(g): [g.disc(x, y, r, BL) for x, y, r in ((20, 22, 13), (36, 17, 15), (48, 25, 11))]; g.poly([(35, 28), (20, 47), (30, 47), (24, 62), (45, 40), (34, 40), (42, 28)], AM)
@ic
def _k_espalda(g): g.disc(20, 14, 8, BL); g.poly([(8, 26), (32, 26), (29, 58), (11, 58)], BL); g.blade(58, 20, 24, 40, 9, WH); g.line([(50, 14), (59, 27)], 4.5, RE)
@ic
def _k_velo(g): g.poly([(32, 5), (54, 26), (56, 58), (8, 58), (10, 26)], VI); g.poly([(32, 16), (45, 30), (42, 46), (22, 46), (19, 30)], (18, 12, 36)); [g.poly([(32+s*4, 34), (32+s*11, 30), (32+s*10, 35)], WH) for s in (-1, 1)]
@ic
def _k_veneno(g): g.poly([(32, 5), (48, 32), (50, 42), (14, 42), (16, 32)], GR); g.disc(32, 42, 18, GR); g.disc(25, 42, 5, (16, 46, 20)); g.disc(39, 42, 5, (16, 46, 20)); g.poly([(30, 50), (34, 50), (32, 45)], (16, 46, 20)); g.line([(26, 55), (38, 55)], 3, (16, 46, 20))
@ic
def _k_plaga(g): [g.line([(32, 32), (32+22*cos(a), 32+22*sin(a))], 4, GR) for a in [2*pi*i/6 for i in range(6)]]; [g.disc(32+24*cos(a), 32+24*sin(a), 6, GR) for a in [2*pi*i/6 for i in range(6)]]; g.disc(32, 32, 11, GR); g.disc(32, 32, 5, WH)
@ic
def _k_doble(g): [(g.disc(x, 32, 14, c), g.poly([(x+3, 21), (x-7, 34), (x-1, 34), (x-4, 44), (x+7, 30), (x+1, 30)], (14, 26, 46))) for x, c in ((17, CY), (47, AM))]
@ic
def _k_rapido(g): g.disc(36, 32, 22, AM); g.disc(36, 32, 16, (14, 26, 46)); g.line([(36, 32), (36, 20)], 4.5, WH); g.line([(36, 32), (45, 36)], 4.5, WH); [g.line([(2, y), (12-abs(y-32)*.1, y)], 4, CY) for y in (22, 32, 42)]
@ic
def _k_marcha(g): _a_heavy(g); [g.head(12+11*i, 14, 0, 10, WH) for i in range(2)]
@ic
def _k_reloj(g): g.poly([(14, 6), (50, 6), (36, 32), (50, 58), (14, 58), (28, 32)], CY); g.poly([(21, 12), (43, 12), (32, 28)], (14, 26, 46)); g.poly([(20, 54), (44, 54), (32, 40)], AM); g.line([(32, 28), (32, 42)], 3, AM)
@ic
def _k_torreta(g): g.poly([(20, 56), (44, 56), (38, 40), (26, 40)], BL); g.disc(30, 30, 14, CY); g.line([(34, 28), (58, 22)], 7, WH); g.disc(28, 30, 5, AM)
@ic
def _k_luna(g): g.moon(32, 32, 27, 10, -7, 21, RE); g.poly([(42, 26), (50, 40), (34, 40)], RE); g.disc(42, 41, 8, RE); g.disc(39, 42, 2.5, WH)
if __name__ == '__main__':
    J = os.path.join(OUT, 'icons.json'); d = json.load(open(J)); ids = list(D); cols = 10; at = Image.new('RGBA', (N*cols, N*((len(ids)-1)//cols+1)))
    for i, k in enumerate(ids): g = G(); D[k](g); at.paste(g.done(), (i % cols*N, i//cols*N))
    at.save(os.path.join(OUT, 'acts.png'), optimize=True); d['acts'] = {'n': N, 'cols': cols, 'ids': ids}; json.dump(d, open(J, 'w')); print(len(ids), at.size)
