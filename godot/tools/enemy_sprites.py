"""Genera assets/enemy/alien_<DIR>.png desde las 8 vistas (fondo verde croma). Uso: python3 enemy_sprites.py v0..v7 (S,SE,SW,E,N,NW,W,NE)."""
import sys
from PIL import Image
import numpy as np
# orden de las imagenes de entrada -> direccion (convencion Player.DIRS: S SE E NE N NW W SW)
ORDER = ["S", "SE", "SW", "E", "N", "NW", "W", "NE"]
def process(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    key = (g > r + 45) & (g > b + 45)          # croma + sombra verde oscura
    edge = (g > r + 18) & (g > b + 18)         # halo verdoso del borde
    a[..., 1] = np.where(edge, np.maximum(r, b), g)   # despill
    return np.dstack([a, (~key) * 255]).astype(np.uint8)
def main(paths, out="../assets/enemy"):
    X0, X1, Y0, Y1 = 600, 1450, 380, 1740
    for d, p in zip(ORDER, paths):
        im = Image.fromarray(process(p), "RGBA")
        W = im.size[0] / 2048
        im = im.crop((X0, Y0, X1, Y1)).resize((106, 170), Image.BOX)
        al = np.asarray(im)[..., 3]; px = np.asarray(im).copy(); px[..., 3] = np.where(al > 128, 255, 0)
        Image.fromarray(px, "RGBA").save(f"{out}/alien_{d}.png")
main(sys.argv[1:])
