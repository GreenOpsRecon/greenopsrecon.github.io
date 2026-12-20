"""Recorta el brazo derecho (vendado) del heroe en cada direccion para animarlo como pieza articulada.
Salida: assets/hero/body_<D>.png (cuerpo sin brazo, hueco relleno por inpainting donde quedaba dentro del torso),
assets/hero/arm_<D>.png (solo el brazo, mismo tamano que el sprite) y assets/hero/arm.json (hombro y puno, px de textura).
Uso: python3 tools/arm_cut.py [hoja_debug.png]"""
import json, sys
import numpy as np, cv2
from PIL import Image

A = "assets/hero/"
# poligono del brazo, hombro (pivote) y centro del puno, en px de la textura 153x285 (pose idle)
ARM = {
    "S":  {"poly": [(9,121),(22,116),(35,121),(37,150),(34,176),(31,190),(9,190),(6,160)], "pivot": (22,126), "fist": (20,180)},
    "SE": {"poly": [(17,123),(30,117),(45,123),(47,155),(45,180),(43,191),(21,191),(15,160)], "pivot": (31,126), "fist": (34,179)},
    "E":  {"poly": [(47,121),(58,115),(68,121),(73,140),(81,165),(84,186),(77,193),(57,193),(51,170),(45,145)], "pivot": (57,126), "fist": (70,182)},
    "NE": {"poly": [(99,124),(110,117),(121,123),(129,145),(138,165),(141,186),(132,193),(117,193),(107,165),(98,145)], "pivot": (109,127), "fist": (129,182)},
    "N":  {"poly": [(108,121),(122,115),(133,123),(137,150),(139,175),(138,191),(116,191),(111,165),(107,145)], "pivot": (120,126), "fist": (127,181)},
    "NW": {"poly": [(111,119),(124,113),(135,119),(138,145),(137,170),(134,183),(115,183),(111,160),(109,140)], "pivot": (122,124), "fist": (126,172)},
    "SW": {"poly": [(11,123),(24,115),(37,121),(37,150),(33,172),(31,183),(11,183),(8,160),(9,140)], "pivot": (24,126), "fist": (20,170)},
}

def cut(d):
    im = np.array(Image.open(A + f"{d}_idle.png").convert("RGBA"))
    h, w = im.shape[:2]
    m = np.zeros((h, w), np.uint8)
    cv2.fillPoly(m, [np.array(ARM[d]["poly"], np.int32)], 255)
    m = cv2.dilate(m, np.ones((2, 2), np.uint8))
    arm = im.copy(); arm[m == 0, 3] = 0
    body = im.copy(); body[m > 0, 3] = 0
    # pixeles quitados que quedan dentro del torso (hay cuerpo a ambos lados en su fila) -> inpainting
    solid = body[:, :, 3] > 128
    # dentro del torso = dentro del cierre morfologico de la silueta sin brazo (y era opaco)
    close = cv2.morphologyEx(solid.astype(np.uint8) * 255, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41)))
    hole = ((m > 0) & (close > 0) & (im[:, :, 3] > 128)).astype(np.uint8) * 255
    if hole.any():
        rgb = cv2.cvtColor(im[:, :, :3], cv2.COLOR_RGB2BGR)
        known = (solid & (hole == 0)).astype(np.uint8)
        rgb[known == 0] = 0
        fill = cv2.inpaint(rgb, ((hole > 0) | (known == 0)).astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA)
        fill = cv2.cvtColor(fill, cv2.COLOR_BGR2RGB)
        body[hole > 0, :3] = (fill[hole > 0] * 0.85).astype(np.uint8)   # algo mas oscuro: queda en sombra del brazo
        body[hole > 0, 3] = 255
    Image.fromarray(body).save(A + f"body_{d}.png")
    Image.fromarray(arm).save(A + f"arm_{d}.png")
    return Image.fromarray(body), Image.fromarray(arm)

info = {}
sheet = Image.new("RGBA", (153 * 3 * 7, 285 * 3), (70, 70, 80, 255))
for i, d in enumerate(ARM):
    b, a = cut(d)
    info[d] = {"pivot": ARM[d]["pivot"], "fist": ARM[d]["fist"]}
    if len(sys.argv) > 1:
        # debug: cuerpo + brazo rotado 70 grados (comprueba hueco y pivote)
        t = Image.new("RGBA", b.size); t.alpha_composite(b)
        t.alpha_composite(a.rotate(-70, center=ARM[d]["pivot"], resample=Image.BICUBIC))
        sheet.alpha_composite(t.resize((153 * 3, 285 * 3), Image.NEAREST), (i * 459, 0))
json.dump(info, open(A + "arm.json", "w"))
if len(sys.argv) > 1: sheet.save(sys.argv[1])
