# Segmenta la imagen en regiones separadas por el contorno oscuro; devuelve etiquetas. Añade líneas de corte manuales (bases de pared).
import cv2,numpy as np
CUTS=[ [(1004,677),(1201,580),(1372,580),(1570,678)],   # base de las paredes de la sala central
       [(1645,798),(1900,938)],
       [(205,668),(462,545),(600,608)] ]   # base de las paredes de la sala izquierda                         # base de la pared frontal con puerta
def labels(path):
    im=cv2.imread(path); L=cv2.cvtColor(im,cv2.COLOR_BGR2LAB)[:,:,0]
    dark=(L<62).astype(np.uint8)
    for pl in CUTS: cv2.polylines(dark,[np.array(pl,np.int32)],False,1,3)
    dark=cv2.dilate(dark,np.ones((3,3),np.uint8))
    n,lb,st,_=cv2.connectedComponentsWithStats((1-dark).astype(np.uint8),connectivity=4)
    return im,lb
