import {NodeIO} from '@gltf-transform/core'; import {KHRONOS_EXTENSIONS} from '@gltf-transform/extensions';
import {weld,simplify,textureCompress,prune,dedup,flatten,join,quantize} from '@gltf-transform/functions'; import {MeshoptSimplifier} from 'meshoptimizer'; import sharp from 'sharp'; import {bleed} from './fa.mjs';
const [inp,out,tris,err=0.02,px=512]=process.argv.slice(2);
const io=new NodeIO().registerExtensions(KHRONOS_EXTENSIONS);
const doc=await io.read(inp), root=doc.getRoot();
for(const m of root.listMaterials()){ m.setMetallicRoughnessTexture(null); m.setMetallicFactor(0); m.setRoughnessFactor(1); }
for(const t of root.listTextures()) if(!root.listMaterials().some(m=>m.getBaseColorTexture()===t||m.getNormalTexture()===t)) t.dispose();
await doc.transform(flatten(),join(),weld({tolerance:1e-5}));
let n0=0; for(const me of root.listMeshes()) for(const p of me.listPrimitives()) n0+=p.getIndices().getCount()/3;
await doc.transform(simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,+tris/n0),error:+err}));
for(const t of root.listTextures()){ const mt=t.getMimeType(); const alpha=root.listMaterials().some(m=>m.getBaseColorTexture()===t&&m.getAlphaMode()==='MASK');
  const img=sharp(Buffer.from(t.getImage())).resize(+px,+px,{fit:'inside'}); t.setImage(new Uint8Array(alpha?await bleed(t.getImage(),+px):await img.jpeg({quality:85}).toBuffer())); t.setMimeType(alpha?'image/png':'image/jpeg'); }
await doc.transform(prune(),dedup(),quantize({quantizePosition:14,quantizeNormal:12,quantizeTexcoord:12}));
await io.write(out,doc); let n=0; for(const me of root.listMeshes()) for(const p of me.listPrimitives()) n+=p.getIndices().getCount()/3; console.log(out,n0,'->',n);
