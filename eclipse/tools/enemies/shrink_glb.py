# Recomprime las texturas embebidas de un GLB a JPEG (PIL). Uso: python shrink_glb.py in.glb out.glb [lado=1024] [calidad=82]
import sys,json,struct,io
from PIL import Image
i,o=sys.argv[1],sys.argv[2]; side=int(sys.argv[3]) if len(sys.argv)>3 else 1024; q=int(sys.argv[4]) if len(sys.argv)>4 else 82
f=open(i,'rb').read(); jl=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+jl]); bs=20+jl+8; bin_=f[bs:]
bvs=j['bufferViews']; chunks=[]; off=0; new=[]
imgs={im['bufferView']:k for k,im in enumerate(j.get('images',[]))}
for k,bv in enumerate(bvs):
    d=bin_[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]
    if k in imgs:
        im=Image.open(io.BytesIO(d)).convert('RGB'); im.thumbnail((side,side)); b=io.BytesIO(); im.save(b,'JPEG',quality=q,optimize=True); d=b.getvalue(); j['images'][imgs[k]]['mimeType']='image/jpeg'
    pad=(-off)%4; chunks.append(b'\0'*pad); off+=pad; nb=dict(bv); nb['byteOffset']=off; nb['byteLength']=len(d); new.append(nb); chunks.append(d); off+=len(d)
j['bufferViews']=new; j['buffers']=[{'byteLength':off}]; bj=json.dumps(j,separators=(',',':')).encode(); bj+=b' '*((-len(bj))%4); bb=b''.join(chunks); bb+=b'\0'*((-len(bb))%4)
open(o,'wb').write(b'glTF'+struct.pack('<II',2,12+8+len(bj)+8+len(bb))+struct.pack('<I',len(bj))+b'JSON'+bj+struct.pack('<I',len(bb))+b'BIN\0'+bb)
