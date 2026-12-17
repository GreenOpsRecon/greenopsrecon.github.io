"""Genera el terreno de la Zona 2 (Bosque de los Ancestros): assets/zones/forest.bin (alturas+agua), forest_ctl.png (mapa de mezcla de texturas) y forest_map.jpg (minimapa).
Uso: python3 forest.py <carpeta_salida> [preview.png]   (numpy, scipy, pillow). Semilla fija → resultado reproducible."""
import sys, numpy as np
from scipy import ndimage as ndi
from PIL import Image
N = 512; HALF = 1.8; ZSC = 130.0; KY = ZSC * .75; M = HALF * ZSC          # mapa de ±234 m
rs = np.random.RandomState(7)
ax = (np.arange(N) + .5) / N * 2 * M - M; X, Z = np.meshgrid(ax, ax)           # X[j,i] = x(i), Z[j,i] = z(j)
def noise(scale):                                                              # ruido suave, valores ≈ [-1,1], escala en metros
    n = max(4, int(2 * M / scale)); g = rs.randn(n + 3, n + 3); z = ndi.zoom(g, N / n, order=3)[:N, :N]; return z / (np.abs(z).max() + 1e-6)
def fbm(s0, o=5, g=.5):
    t = np.zeros((N, N)); a = 1.; tot = 0.
    for k in range(o): t += a * noise(s0 / 2 ** k); tot += a; a *= g
    return t / tot
sm = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
R = np.hypot(X, Z) / M; ang = np.arctan2(Z, X)
wob = fbm(160, 3) * .12                                                         # borde irregular
Rn = R + wob
# --- relieve: colinas suaves en el valle, cordillera anular de crestas afiladas
base = fbm(120, 5) * 11 + fbm(40, 3) * 3.6 + fbm(200, 2) * 6
ridge = 1 - np.abs(fbm(90, 5, .55)) * 2.2; ridge = np.clip(ridge, 0, 1) ** 2
mask = sm(.52, .86, Rn); mask *= (0.65 + .55 * sm(-.2, .9, np.cos(ang - 2.4)))  # más alta al noroeste
mount = (28 + 62 * ridge) * mask
h = base * (1 - .5 * mask) + mount + 6 * sm(.3, .6, Rn)
# --- lago al sureste y río desde la cascada (noroeste) hasta el lago
LC = np.array([80., 70.]); d_l = np.hypot(X - LC[0], Z - LC[1]) + fbm(60, 3) * 14
lake = sm(62, 22, d_l)                                                          # 1 en el centro del lago
h = h * (1 - lake) + (-4.2 + .08 * np.clip(d_l - 12, 0, 40)) * lake + 0 * h
t = np.linspace(0, 1, 500); pts = np.stack([-150 + 230 * t + 28 * np.sin(t * 9) + 26 * np.sin(t * 3.3 + 1), -112 + 182 * t + 22 * np.cos(t * 7 + .5)], 1)
rv = np.zeros((N, N), bool)
for (px, pz) in pts:
    i = int((px + M) / (2 * M) * N); j = int((pz + M) / (2 * M) * N)
    if 0 <= i < N and 0 <= j < N: rv[j, i] = True
dr = ndi.distance_transform_edt(~rv) * (2 * M / N)                              # distancia al río (m)
valley = sm(60, 12, dr) * (1 - mask)                                            # el valle del río se suaviza (no en la cordillera)
h = h * (1 - valley * .6) + 1.8 * valley * .6
bed = -1.7 + sm(5, 10, dr) * 4.2                                                # lecho en V: -1,7 m en el eje
ford = np.zeros_like(bed)
for k in (170, 330):                                                            # vados: tramos poco profundos y andables
    fx, fz = pts[k]; ford = np.maximum(ford, sm(11, 4, np.hypot(X - fx, Z - fz)))
bed = bed * (1 - ford) + np.maximum(bed, -.5) * ford
cut = sm(12, 7, dr); h = np.where(dr < 12, np.minimum(h, bed + 1.6) * cut + h * (1 - cut), h)
h = np.minimum(h, np.where(dr < 7.5, bed + (1 - sm(0, 7.5, dr)) * 0 + sm(4, 7.5, dr) * 2.5, 1e3))
# --- altura del lago: el fondo ya es < 0; suaviza ligeramente y asegura la orilla
h = ndi.gaussian_filter(h, 1.1)
# claro central de aldea (círculo plano) y senderos: se deja para el trazado automático
WL = -.3                                                                        # nivel del agua (m)
deep = h < WL - .55                                                             # agua profunda → no andable
F = np.zeros((N, N), np.uint8); F[deep] = 1
F[Rn > .98] = 2; F[(h < -9)] = 2
# --- islas de aire: bordes caen al vacío fuera del anillo de montañas
h = np.where(Rn > .93, h - 140 * sm(.93, 1.05, Rn), h)
# --- capas de mezcla (R: suelo de bosque/hojarasca, G: barro, B: arena de orilla, A: musgo)
gy, gx = np.gradient(h, 2 * M / N); slope = np.hypot(gx, gy)
dw = ndi.distance_transform_edt(F != 1) * (2 * M / N)                           # distancia al agua profunda (m)
forest = sm(-.3, .25, fbm(70, 4)) * sm(1.2, .5, slope) * sm(.3, 1.5, h) * (1 - sm(.55, .8, Rn) * .5)
mud = np.clip(sm(.25, .55, fbm(26, 3)) * .75 + sm(9, 2, dw) * .5, 0, 1)
sand = sm(5, 1., dw) * sm(2.4, .6, h)
moss = sm(.1, .55, fbm(30, 3)) * (1 - sm(.7, 1.2, slope))
ctl = np.stack([forest, np.clip(mud, 0, 1), sand, moss], -1)
out = sys.argv[1]
y = h / KY; y0, y1 = float(y.min()), float(y.max()); T = np.round((y - y0) / (y1 - y0) * 65535).astype(np.uint16)
with open(out + '/forest.bin', 'wb') as f:
    f.write(np.array([N, -HALF, HALF, -HALF, HALF, y0, y1, 0], np.float32).tobytes()); f.write(T.tobytes()); f.write(T.tobytes()); f.write(F.tobytes())
Image.fromarray((ctl[..., :3] * 255).astype(np.uint8), 'RGB').save(out + '/forest_ctl.png', optimize=True)
# minimapa: relieve sombreado + agua + vacío
ls = np.array([-1, -1, .6]); nx, ny = -gx * 1.4, -gy * 1.4; sh = np.clip((nx * ls[0] + ny * ls[1] + 1) / np.sqrt(nx ** 2 + ny ** 2 + 1) * .7 + .35, 0, 1.2)
col = np.zeros((N, N, 3)); gcol = np.array([.25, .45, .2]); rcol = np.array([.55, .5, .45])
col[:] = gcol * (1 - sm(.4, 1.1, slope)[..., None]) + rcol * sm(.4, 1.1, slope)[..., None]; col += (np.array([.12, .09, .03]) * ctl[..., 0:1]) * 0 + (np.array([.45, .35, .2]) - gcol) * ctl[..., 1:2] * .5 + (np.array([.8, .75, .5]) - gcol) * ctl[..., 2:3] * .6
col *= sh[..., None]; col[F == 1] = np.array([.2, .5, .7]) * (.7 + .3 * sh[F == 1][:, None]); col[F == 2] = [.05, .04, .1]
Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).resize((384, 384), Image.LANCZOS).save(out + '/forest_map.jpg', quality=85)
if len(sys.argv) > 2: Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8)).save(sys.argv[2])
print('altura', h.min(), h.max(), 'agua %', (F == 1).mean() * 100, 'vacío %', (F == 2).mean() * 100, 'y0,y1', y0, y1)
