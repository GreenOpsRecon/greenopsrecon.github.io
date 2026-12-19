# Corta la hoja del protagonista (8 dir x idle/walk1/walk2) en PNG transparentes anclados a los pies.
import numpy as np, cv2, sys
SRC=sys.argv[1]; OUT='../assets/hero/'
im=cv2.imread(SRC); H,W=im.shape[:2]
XS=[355,620,888,1155,1423,1691,1959,2226,2494]; YS=[322,673,1026,1379]
DIRS=['S','SE','E','NE','N','NW','W','SW']; ROWS=['idle','walk1','walk2']
cells={}
for r in range(3):
  for c in range(8):
    x0,x1,y0,y1=XS[c]+8,XS[c+1]-6,YS[r]+8,YS[r+1]-6
    cell=im[y0:y1,x0:x1].astype(int); b,g,rr=cell[...,0],cell[...,1],cell[...,2]
    bg=(b-rr>18)&(rr<80)&(g<115)&(b<135)
    n,lab=cv2.connectedComponents(bg.astype(np.uint8),connectivity=4)
    edge=set(np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]))-{0}
    bgm=np.isin(lab,list(edge)); fg=(~bgm).astype(np.uint8)
    fg=cv2.morphologyEx(fg,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
    n2,l2,st,_=cv2.connectedComponentsWithStats(fg,connectivity=8)
    mx=st[1:,4].max() if n2>1 else 0
    fg=np.isin(l2,[i for i in range(1,n2) if st[i,4]>0.04*mx]).astype(np.uint8)
    cnt,_=cv2.findContours(fg,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
    fg=cv2.morphologyEx(fg,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(15,15)));cnt,_=cv2.findContours(fg,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); fg=np.zeros_like(fg); cv2.drawContours(fg,cnt,-1,1,-1); fg=fg>0
    a=(fg*255).astype(np.uint8); a=cv2.GaussianBlur(a,(3,3),0.6); a=np.where(a>127,255,0).astype(np.uint8)
    rgba=np.dstack([cell[...,0:3].astype(np.uint8),a])
    ys,xs=np.where(a>0)
    cells[(r,c)]=(rgba,xs.min(),xs.max(),ys.min(),ys.max())
# tamaño común: altura máx y ancho máx; ancla pies (borde inferior) y centro de masa x
hh=max(v[4]-v[3]+1 for v in cells.values()); 
FW=max(v[2]-v[1]+1 for v in cells.values())+8; FH=hh+4
print('frame',FW,FH)
for (r,c),(rgba,x0,x1,y0,y1) in cells.items():
    m=rgba[...,3]>0; cx=int(np.where(m)[1].mean())
    out=np.zeros((FH,FW,4),np.uint8)
    ys=FH-2-(y1-y0+1); 
    for y in range(y0,y1+1):
      for_x0=cx-FW//2
      for x in range(FW):
        sx=for_x0+x
        if 0<=sx<rgba.shape[1]: out[ys+y-y0,x]=rgba[y,sx]
    cv2.imwrite(f'{OUT}{DIRS[c]}_{ROWS[r]}.png',out)
