"""Espada «Filo del Eclipse» (estilo de las hojas del protagonista): hoja cian luminosa con nucleo mas oscuro, guarda de madera,
empuñadura oscura con vendaje. Genera assets/sword/blade.png (punta arriba; empuñadura (centro) en (14, 100)). Uso: python3 tools/sword_sprite.py"""
from PIL import Image, ImageDraw
W, H, CX, GY = 28, 120, 14, 100
S = 4   # superresolucion
im = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
def P(pts): return [(x * S, y * S) for x, y in pts]
OUT = (22, 40, 62, 255)
# hoja (ancha, punta cortada en diagonal, como en las ilustraciones)
blade = [(CX - 6, 76), (CX - 6, 14), (CX + 5, 1), (CX + 6, 4), (CX + 6, 76)]
d.polygon(P(blade), fill=OUT)
d.polygon(P([(CX - 5, 75), (CX - 5, 15), (CX + 4.5, 3), (CX + 5, 5), (CX + 5, 75)]), fill=(96, 214, 236, 255))
d.polygon(P([(CX - 5, 75), (CX - 5, 15), (CX - 2, 11), (CX - 2, 75)]), fill=(178, 248, 255, 255))     # filo claro
d.polygon(P([(CX - 0.6, 74), (CX - 0.6, 17), (CX + 1.0, 14), (CX + 1.0, 74)]), fill=(40, 140, 178, 255))    # canal central
d.polygon(P([(CX + 3, 74), (CX + 3, 12), (CX + 5, 7), (CX + 5, 74)]), fill=(60, 176, 208, 255))
# guarda de madera
d.rounded_rectangle([(CX - 10) * S, 76 * S, (CX + 10) * S, 81 * S], radius=2 * S, fill=OUT)
d.rounded_rectangle([(CX - 9) * S, 77 * S, (CX + 9) * S, 80 * S], radius=2 * S, fill=(150, 104, 62, 255))
d.rectangle([(CX - 9) * S, 79 * S, (CX + 9) * S, 80 * S], fill=(102, 66, 40, 255))
# empuñadura + vendaje
d.rectangle([(CX - 2.5) * S, 81 * S, (CX + 2.5) * S, 104 * S], fill=OUT)
for y in range(82, 104):
    d.rectangle([(CX - 1.6) * S, y * S, (CX + 1.6) * S, (y + 1) * S], fill=(66, 52, 62, 255) if (y // 2) % 2 else (40, 32, 44, 255))
d.ellipse([(CX - 3.6) * S, 103 * S, (CX + 3.6) * S, 110 * S], fill=OUT)
d.ellipse([(CX - 2.8) * S, 104 * S, (CX + 2.8) * S, 109 * S], fill=(150, 104, 62, 255))
im = im.resize((W, H), Image.LANCZOS)
im.save("assets/sword/blade.png")
