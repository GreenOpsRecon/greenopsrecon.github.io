"""Corta las 4 hojas de sprites del protagonista (8 direcciones x 3 poses) en fotogramas individuales con fondo transparente.
Salida: assets/hero/fx/<hoja>_<fila>_<DIR>.png (lienzo 300x400, ancla = centro del rombo del suelo en (150,330)) y fx.json (alturas).
Uso: python3 tools/sheet_cut.py [contacto.png]"""
import sys, json
import numpy as np, cv2
from PIL import Image, ImageFile
ImageFile.LOAD_TRUNCATED_IMAGES = True

DIRS = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
SHEETS = {"attack": ["a1", "a2", "a3"], "dodge": ["dash", "roll", "land"], "spin": ["sprep", "sring", "sfin"], "block": ["guard", "parry", "counter"],
          "jump": ["jmp", "fall", "slam"], "charge": ["cprep", "crel", "cwave"], "summon": ["sconj", "sman", "sequip"], "walk": ["aw1", "aw2", "gw"],
          "gshot": ["g1", "g2", "g3"], "gcharge": ["gcharge", "gaim", "gmega"], "pblock": ["pguard", "pparry", "pcounter"], "pjump": ["pjmp", "proll", "pland"],
          "psummon": ["pconj", "pman", "pequip"], "p360": ["p360a", "p360b", "p360c"], "pwalk": ["paw1", "paw2", "pgw"]}
K = 0.6   # reduccion de las imagenes guardadas (el juego las dibuja ~0.35x; en player.gd FXK)
X0, Y0, CW, CH = 354.0, 322.0, 267.6, 352.0
CAN_W, CAN_H, AX, AY = 300, 400, 150, 330   # el ancla de juego es (150, 358): pies de las poses de pie

def cell(im, r, c):
    x = int(X0 + c * CW) + 5; y = int(Y0 + r * CH) + 5
    return im[y:y + int(CH) - 10, x:x + int(CW) - 10]

def key(rgb):
    r, g, b = [rgb[..., i].astype(int) for i in range(3)]
    return (b > r + 14) & (r < 120) & (g < 150) & (b < 175)      # azul oscuro del fondo y lineas de la rejilla

def extract(c):
    # fondo = region azul oscura conectada con el borde de la celda; el contorno oscuro del personaje y los bordes
    # fuertes (gradiente) actuan de barrera para no vaciar las zonas azules del traje
    g = cv2.cvtColor(c, cv2.COLOR_RGB2GRAY)
    sob = cv2.magnitude(cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1))
    barrier = ((g < 30) | (sob > 70)).astype(np.uint8)
    barrier = cv2.morphologyEx(barrier, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    bgish = (key(c) & (barrier == 0)).astype(np.uint8)
    n, lab = cv2.connectedComponents(bgish, connectivity=4)
    border = set(lab[0, :]) | set(lab[-1, :]) | set(lab[:, 0]) | set(lab[:, -1]); border.discard(0)
    isbg = np.isin(lab, list(border)).astype(np.uint8)
    isbg = cv2.dilate(isbg, np.ones((3, 3), np.uint8)) & (key(c) | (g < 30)).astype(np.uint8)   # recupera el borde de barrera
    # rombo del suelo + lineas de la rejilla: region de color de fondo conectada con las esquinas del rombo (el contorno negro la frena)
    h, w = g.shape; cx, cy = w // 2, int(h * 0.80)
    rh = np.zeros((h, w), np.uint8)
    cv2.fillPoly(rh, [np.array([(cx - 118, cy), (cx, cy - 62), (cx + 118, cy), (cx, cy + 62)], np.int32)], 1)
    kk = (key(c) & (g >= 30)).astype(np.uint8)
    nn, ll = cv2.connectedComponents(kk, connectivity=4)
    seeds = set()
    for (sx, sy) in [(cx - 112, cy), (cx + 112, cy), (cx, cy + 58), (cx - 70, cy + 30), (cx + 70, cy + 30), (cx - 70, cy - 28), (cx + 70, cy - 28)]:
        for dx in range(-3, 4):
            for dy in range(-3, 4):
                if 0 <= sy + dy < h and 0 <= sx + dx < w and ll[sy + dy, sx + dx] > 0: seeds.add(ll[sy + dy, sx + dx])
    tile = np.isin(ll, list(seeds)).astype(np.uint8)
    isbg = isbg | tile
    alpha = (1 - isbg).astype(np.uint8) * 255
    # huecos del traje (azul oscuro tomado por fondo): cierre morfologico + relleno de huecos cerrados
    cl = cv2.morphologyEx(alpha, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
    ff = cl.copy(); msk = np.zeros((h + 2, w + 2), np.uint8); cv2.floodFill(ff, msk, (0, 0), 255)
    holes = cv2.bitwise_not(ff)
    alpha = cv2.bitwise_or(cl, holes)
    n2, l2, st, _ = cv2.connectedComponentsWithStats(alpha, connectivity=8)
    keep = np.zeros_like(alpha)
    for i in range(1, n2):
        if st[i, cv2.CC_STAT_AREA] >= 80: keep[l2 == i] = 255
    keep = cv2.GaussianBlur(keep, (3, 3), 0)
    return np.dstack([c, keep])

DETACH = {"g1", "g2", "g3", "pcounter"}   # el juego dibuja las balas: se eliminan las que el dibujo trae sueltas

def drop_detached(rgba, grow=9):
    a = (rgba[..., 3] > 24).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(a, connectivity=8)
    if n <= 2: return rgba
    big = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))
    near = cv2.dilate((lab == big).astype(np.uint8), np.ones((grow * 2 + 1, grow * 2 + 1), np.uint8))
    keep = np.zeros(a.shape, np.uint8)
    for i in range(1, n):
        if i == big or near[lab == i].any(): keep[lab == i] = 1
    rgba = rgba.copy(); rgba[..., 3] = (rgba[..., 3] * keep).astype(np.uint8); return rgba

def main():
    out = {}
    sheet_dbg = Image.new("RGBA", (8 * CAN_W // 2, 45 * CAN_H // 2), (255, 0, 255, 255))
    ri = 0
    for s, rows in SHEETS.items():
        im = np.array(Image.open(f"tools/sheets/{s}.jpg").convert("RGB"))
        for r, rn in enumerate(rows):
            for c, d in enumerate(DIRS):
                rgba = extract(cell(im, r, c))
                if rn in DETACH: rgba = drop_detached(rgba)
                h, w = rgba.shape[:2]
                can = np.zeros((CAN_H, CAN_W, 4), np.uint8)
                # el rombo esta ~ 80% de la altura de la celda; centrado horizontal
                ox = AX - w // 2; oy = AY - int(h * 0.80)
                can[oy:oy + h, ox:ox + w] = rgba
                ys, xs = np.where(can[:, :, 3] > 24)
                x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1
                im_o = Image.fromarray(can[y0:y1, x0:x1]); im_o.resize((max(1, round(im_o.width * K)), max(1, round(im_o.height * K))), Image.LANCZOS).save(f"assets/hero/fx/{rn}_{d}.png")
                out[f"{rn}_{d}"] = [x0, y0, x1 - x0, y1 - y0]      # recorte dentro del lienzo 300x400
                dbg = Image.fromarray(can).resize((CAN_W // 2, CAN_H // 2))
                sheet_dbg.alpha_composite(dbg, (c * CAN_W // 2, (ri) * CAN_H // 2))
            ri += 1
    json.dump(out, open("assets/hero/fx/fx.json", "w"))
    if len(sys.argv) > 1: sheet_dbg.save(sys.argv[1])

main()
