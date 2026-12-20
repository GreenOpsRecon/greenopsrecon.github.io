"""Corta la hoja de efectos (6 filas x 6 fotogramas, fondo azul oscuro) en PNG aditivos: assets/fx/vfx_<fila>_<n>.png.
alpha = brillo sobre el fondo (se dibujan con mezcla aditiva). Uso: python3 tools/vfx_cut.py"""
import numpy as np, os
from PIL import Image
SHEETS = [("vfx", ["slash", "ring", "hit", "wave", "charge", "dash"], 175.0), ("pvfx", ["pbolt", "pdouble", "p360", "pmega", "pshield"], 211.0)]
X0, Y0, CW = 413.0, 322.0, 346.0      # rejilla de las hojas (2576x1449)
os.makedirs("assets/fx", exist_ok=True)
for sheet, ROWS, CH in SHEETS:
  im = np.array(Image.open(f"tools/sheets/{sheet}.jpg").convert("RGB")).astype(float)
  for r, rn in enumerate(ROWS):
      for c in range(6):
          x = int(X0 + c * CW) + 6; y = int(Y0 + r * CH) + 6
          cell = im[y:y + int(CH) - 12, x:x + int(CW) - 12]
          bg = np.median(cell[:6].reshape(-1, 3), axis=0)
          lum = cell.max(axis=2) - bg.max()                      # exceso de brillo sobre el fondo
          a = np.clip((lum - 18) / 90.0, 0, 1)
          col = np.clip(cell - bg * 0.5, 0, 255)
          rgba = np.dstack([col, a * 255]).astype(np.uint8)
          Image.fromarray(rgba).save(f"assets/fx/vfx_{rn}_{c + 1}.png")
