"""Espada original «Filo del Eclipse» (pixel art): hoja de acero azulado con vena emisiva turquesa, guarda dorada curva, empuñadura oscura.
Genera assets/sword/blade.png (apunta hacia arriba, empuñadura abajo) y assets/sword/blade_glow.png (solo vena emisiva)."""
from PIL import Image, ImageDraw
W, H = 24, 104
def build(glow_only=False):
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    cx = W // 2
    if not glow_only:
        # hoja: ancho 7 con punta en bisel
        for y in range(2, 74):
            w = 3 if y > 8 else 1 + (y - 2) // 3
            for x in range(cx - w, cx + w + 1):
                t = (x - (cx - w)) / max(1, 2 * w)
                col = (214, 232, 244) if t < 0.34 else ((150, 182, 208) if t < 0.67 else (86, 112, 146))
                if x in (cx - w, cx + w): col = (30, 40, 66)
                im.putpixel((x, y), col + (255,))
        d.polygon([(cx - 1, 1), (cx + 1, 1), (cx, -1 + 1)], fill=(30, 40, 66, 255))
        # guarda dorada curva
        for x in range(cx - 8, cx + 9):
            yy = 74 + int(abs(x - cx) ** 1.5 / 8)
            for y in (yy, yy + 1, yy + 2):
                im.putpixel((x, y), ((236, 196, 90, 255) if y == yy else (168, 120, 48, 255)))
        d.rectangle([cx - 2, 77, cx + 2, 80], fill=(236, 196, 90, 255)); d.rectangle([cx - 2, 80, cx + 2, 81], fill=(110, 76, 30, 255))
        # empuñadura con vendaje
        for y in range(82, 100):
            c = (44, 34, 60, 255) if (y // 2) % 2 == 0 else (66, 50, 88, 255)
            for x in range(cx - 1, cx + 2): im.putpixel((x, y), c)
        d.ellipse([cx - 3, 99, cx + 3, 104 - 1], fill=(236, 196, 90, 255), outline=(110, 76, 30, 255))
    # vena emisiva
    for y in range(12, 70):
        im.putpixel((cx, y), (90, 255, 240, 255)) if glow_only or True else None
    if glow_only:
        g = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        for y in range(12, 70): g.putpixel((cx, y), (90, 255, 240, 255))
        for y in (78, 79): g.putpixel((cx, y), (90, 255, 240, 255))
        return g
    for y in (78, 79): im.putpixel((cx, y), (90, 255, 240, 255))
    return im
build().save("../assets/sword/blade.png")
