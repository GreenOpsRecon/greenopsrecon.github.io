# Compone la entrada de la cueva: masa de roca (render 3D) + boca oscura + arco de piedra antiguo (render 3D) delante. Sale como el sprite `cave` (ancla en la base de la boca).
# uso: python3 compose_cave.py RAWDIR     (necesita cavemass.png y cavearch.png de render_props.py)
import sys, json
from PIL import Image, ImageDraw, ImageFilter
D=sys.argv[1]; meta=json.load(open(f'{D}/render_meta.json')); SS=meta['cavemass']['ss']
mass=Image.open(f'{D}/cavemass.png').convert('RGBA'); arch=Image.open(f'{D}/cavearch.png').convert('RGBA')
am=[v*SS for v in meta['cavemass']['anchor']]; aa=[v*SS for v in meta['cavearch']['anchor']]
mx=am[0]+0.18*mass.width/3; mb=am[1]-0.16*SS*60   # base de la boca: algo por encima de la base de la masa
mw=arch.width*0.36; mh=arch.height*0.50
W=max(mass.width,int(mx+arch.width)); H=mass.height+8*SS; canvas=Image.new('RGBA',(W,H),(0,0,0,0)); canvas.alpha_composite(mass,(0,0))
mouth=Image.new('RGBA',canvas.size,(0,0,0,0)); d=ImageDraw.Draw(mouth)
box=(mx-mw/2,mb-mh,mx+mw/2,mb+mh*0.14)
d.ellipse(box,fill=(5,8,20,255)); 
g=Image.new('RGBA',canvas.size,(0,0,0,0)); ImageDraw.Draw(g).ellipse((mx-mw*.28,mb-mh*.62,mx+mw*.28,mb-mh*.12),fill=(40,120,150,90)); g=g.filter(ImageFilter.GaussianBlur(14*SS))
mouth.alpha_composite(g); canvas.alpha_composite(mouth)
canvas.alpha_composite(arch,(int(mx-aa[0]),int(mb-aa[1]+mh*0.02)))
bb=canvas.getbbox(); canvas=canvas.crop(bb)
ax=(am[0]-bb[0])/SS; ay=(am[1]-bb[1])/SS; am_x=am[0]-bb[0]; am_y=am[1]-bb[1]
canvas.save(f'{D}/cave.png'); meta['cave']={'id':'cave','size':[canvas.width//SS,canvas.height//SS],'anchor':[round(ax,2),round(ay,2)],'ss':SS,'height_m':0,'width_m':0,'tris':0,'mouth':[round((mx-bb[0]-am_x)/SS,2),round((mb-bb[1]-am_y)/SS,2)]}
json.dump(meta,open(f'{D}/render_meta.json','w'),indent=1); print('cave',canvas.size)
