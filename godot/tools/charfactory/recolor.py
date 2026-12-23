#!/usr/bin/env python3
"""Armas de familia (weapons.RECOLOR): traduce la paleta del aspecto de origen a sus aleaciones propias y compone la hoja de reposo de los menús.
Salida: Moves/recolor.json {id: {src, pal}} (hero_moves.gd usa las páginas del origen con esa paleta) y Spritesheets/Idle/<id>_combat_idle.png + Metadata/character.json.
uso: python3 recolor.py [id,id]"""
import os, sys, re, json
import numpy as np, struct, brotli
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(os.path.dirname(H))+'/assets/characters/Eclipse'; SRC=open(H+'/stages/weapons.py').read()
ns={}; exec('import math\n'+re.search(r'^PAL=\{.*?^     .*?\}\n',SRC,re.S|re.M)[0],ns); exec(SRC[SRC.index('RECOLOR={'):],ns); PAL,RC=ns['PAL'],ns['RECOLOR']
def mats(s): b=SRC[SRC.index('def '+({'whip':'whip_handle'}.get(s,s))+'():'):]; b=b[:b.index('return')]; m=set(re.findall(r"'(\w+)'",b))&set(PAL); c=re.search(r"'"+s+r"':\('(\w+)','(\w+)'",SRC[SRC.index('CORD='):]); return m|(set(c.groups()) if c else {'cyan','white'} if s=='whip' else set())
def translate(pal,src,mp):
    """cada color de la paleta es un material con más o menos luz: se busca el material y se aplica la misma luz al color nuevo"""
    ks=sorted(mats(src)); assert set(mp)<=set(ks),(src,set(mp)-set(ks)); A=np.array([PAL[k][:3] for k in ks]); T=np.array([[int(mp[k][i:i+2],16)/255 for i in (0,2,4)] if k in mp else PAL[k][:3] for k in ks]); o=''
    for i in range(0,len(pal),6):
        c=np.array([int(pal[i+j:i+j+2],16)/255 for j in (0,2,4)]); v=c.max()
        if v>.13:
            n=c/v; N=A/A.max(1,keepdims=True); sat=1-n.min(); S=1-N.min(1); d=((N-n)**2).sum(1)+.5*(np.minimum(A.max(1),.95)-v)**2+.6*(S-sat)**2; k=int(d.argmin()); u=v/max(A[k].max(),.16); t=T[k]; m=max(t.max(),.16)
            c=t*min(u,1/m); w=max(0,min(u*m,1.35)-1)*.8+max(0,S[k]-sat)*.55; c=np.clip(c+(1-c)*min(w,.75),0,1)
        o+=''.join('%02x'%int(round(x*255)) for x in c)
    return o
if __name__=='__main__':
    only=sys.argv[1].split(',') if len(sys.argv)>1 else list(RC); fj=R+'/Moves/recolor.json'; out=json.load(open(fj)) if os.path.exists(fj) else {}; mf=R+'/Metadata/character.json'; meta=json.load(open(mf)); F=meta['frame_size']; px,py=[round(v) for v in meta['pivot']]
    J={}; G={}
    def js(k): J[k]=J.get(k) or json.load(open(f'{R}/Moves/{k}.json')); return J[k]
    def pg(c,l,i):
        if (c,l,i) not in G: b=open(f'{R}/Moves/{c}/{l}_{i}.bin','rb').read(); G[(c,l,i)]=np.frombuffer(brotli.decompress(b[4:]),np.uint8).reshape(struct.unpack('<I',b[:4])[0],2048)
        return G[(c,l,i)]
    rgb=lambda p:np.array([[0,0,0]]+[[int(p[i+j:i+j+2],16) for j in (0,2,4)] for i in range(0,len(p),6)],np.uint8)
    for w in only:
        s,mp=RC[w]; c=s.split('_')[0]; W=js('w_'+s); B=js(c); pal=translate(W['pal'],s,mp); out[w]={'src':s,'pal':pal}; idl=B['clips']['idle']; n=len(idl['t']); sh=np.zeros((8*F,n*F,4),np.uint8)
        for L,fr,P in (('body',idl['f'],rgb(B['pal'])),(s,W['f']['idle'],rgb(pal))):
            for k,(p,x,y,w_,h,dx,dy) in enumerate(fr):
                q=pg(c,L,p)[y:y+h,x:x+w_]; X,Y=px+dx,py+dy; y0,x0=max(0,-Y),max(0,-X); y1,x1=min(h,F-Y),min(w_,F-X); q=q[y0:y1,x0:x1]; t=sh[k%8*F+Y+y0:k%8*F+Y+y1,k//8*F+X+x0:k//8*F+X+x1]; m=q>0; t[m,:3]=P[q[m]]; t[m,3]=255
        im=Image.fromarray(sh,'RGBA'); f=f'Spritesheets/Idle/{w}_combat_idle.png'; im.quantize(255,method=Image.Quantize.FASTOCTREE,dither=0).save(f'{R}/{f}',optimize=True); meta['animations'][w+'_combat_idle']=dict(meta['animations'][c+'_combat_idle'],sheet=f)
    for w in [w for w in out if w not in RC]: del out[w]   # las que ya tienen forma propia
    json.dump(out,open(fj,'w'),separators=(',',':')); json.dump(meta,open(mf,'w'),separators=(',',':')); print('OK',len(only))
