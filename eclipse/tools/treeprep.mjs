import {NodeIO} from '@gltf-transform/core'; import {KHRONOS_EXTENSIONS} from '@gltf-transform/extensions';
import {weld,simplify,textureCompress,prune,dedup,flatten,join,quantize} from '@gltf-transform/functions'; import {MeshoptSimplifier} from 'meshoptimizer'; import sharp from 'sharp'; import {bleed} from './fa.mjs';
const [inp,out,leafTris,barkTris,px=1024,boost=1]=process.argv.slice(2);
const isLeaf=p=>p.getMaterial().getAlphaMode()!=='OPAQUE';
const io=new NodeIO().registerExtensions(KHRONOS_EXTENSIONS); const doc=await io.read(inp), root=doc.getRoot();
for(const m of root.listMaterials()){ m.setMetallicRoughnessTexture(null); m.setMetallicFactor(0); m.setRoughnessFactor(1); }
for(const t of root.listTextures()) if(!root.listMaterials().some(m=>m.getBaseColorTexture()===t||m.getNormalTexture()===t)) t.dispose();
for(const m of root.listMaterials())if(m.getAlphaMode()==='BLEND'){ m.setAlphaMode('MASK'); m.setAlphaCutoff(.5); }
await doc.transform(flatten(),join());
const info=[]; for(const me of root.listMeshes()) for(const p of me.listPrimitives()){ const mask=isLeaf(p), n=p.getIndices().getCount()/3; info.push([mask,n]); console.log(mask?'hojas':'corteza',n); }
for(const me of root.listMeshes()) for(const p of me.listPrimitives()){ if(!isLeaf(p))continue;
  const ix=p.getIndices().getArray(), P=p.getAttribute('POSITION').getArray(), N=p.getAttribute('NORMAL').getArray(), UV=p.getAttribute('TEXCOORD_0').getArray(), nt=ix.length/3, K=Math.max(1,Math.round(nt/(+leafTris))), sc=Math.sqrt(K)*(+boost), pos=[],nor=[],uv=[],idx=[];
  for(let q=0;q<nt;q+=2*K){ if(q+1>=nt)break; let cx=0,cy=0,cz=0; for(let v=0;v<6;v++){ const a=ix[q*3+v]*3; cx+=P[a]/6; cy+=P[a+1]/6; cz+=P[a+2]/6; }
    for(let v=0;v<6;v++){ const a=ix[q*3+v]; idx.push(pos.length/3); pos.push(cx+(P[a*3]-cx)*sc,cy+(P[a*3+1]-cy)*sc,cz+(P[a*3+2]-cz)*sc); nor.push(N[a*3],N[a*3+1],N[a*3+2]); uv.push(UV[a*2],UV[a*2+1]); } }
  const g=p.getAttribute('POSITION'); p.getAttribute('POSITION').setArray(new Float32Array(pos)); p.getAttribute('NORMAL').setArray(new Float32Array(nor)); p.getAttribute('TEXCOORD_0').setArray(new Float32Array(uv)); p.getIndices().setArray(new Uint32Array(idx)); console.log('hojas ->',idx.length/3,'K',K,'escala',sc.toFixed(1)); }
await MeshoptSimplifier.ready;
const leaves=[]; for(const me of root.listMeshes()) for(const p of [...me.listPrimitives()]) if(isLeaf(p)){ leaves.push([me,p]); me.removePrimitive(p); }
let nb=0; for(const me of root.listMeshes()) for(const p of me.listPrimitives()) nb+=p.getIndices().getCount()/3;
await doc.transform(weld({tolerance:1e-5}),simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,(+barkTris)/nb),error:+(process.argv[8]||.5)}));
for(const me of root.listMeshes()) for(const p of me.listPrimitives()){ const c=p.getIndices().getCount()/3, tg=Math.round((+barkTris)/2); if(c>tg*1.5){ const [ni]=MeshoptSimplifier.simplifySloppy(new Uint32Array(p.getIndices().getArray()),new Float32Array(p.getAttribute('POSITION').getArray()),3,null,tg*3,.4); p.getIndices().setArray(ni); } }
for(const [me,p] of leaves) me.addPrimitive(p); let na=0; for(const me of root.listMeshes()) for(const p of me.listPrimitives()) if(!isLeaf(p))na+=p.getIndices().getCount()/3; console.log('corteza ->',na, [...root.listMeshes()].flatMap(m=>m.listPrimitives().map(p=>p.getMaterial().getName()+':'+p.getIndices().getCount()/3)).join(' '));
for(const t of root.listTextures()){ const alpha=root.listMaterials().some(m=>m.getBaseColorTexture()===t&&m.getAlphaMode()!=='OPAQUE'); const img=sharp(Buffer.from(t.getImage())).resize(+px,+px,{fit:'inside'}); t.setImage(new Uint8Array(alpha?await bleed(t.getImage(),+px):await img.jpeg({quality:85}).toBuffer())); t.setMimeType(alpha?'image/png':'image/jpeg'); }
await doc.transform(weld({tolerance:1e-6}),prune(),dedup(),quantize({quantizePosition:14,quantizeNormal:12,quantizeTexcoord:12}));
await io.write(out,doc); console.log('escrito',out);
