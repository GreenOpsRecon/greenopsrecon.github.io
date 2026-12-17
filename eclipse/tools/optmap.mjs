// Optimiza un GLB de personaje (p.ej. de triverse.ai) para el juego: decodifica Draco, suelda, simplifica, reduce textura a 2048 (JPEG, sin metallic-roughness) y cuantiza.
// Uso (en una carpeta temporal con las dependencias):  npm i @gltf-transform/core @gltf-transform/extensions @gltf-transform/functions draco3dgltf meshoptimizer sharp
//   node optimize-glb.mjs entrada.glb salida.glb [triangulos=40000]   → copiar la salida a eclipse/assets/ (el auto-rig se hace en el juego: src/autorig.js)
import {NodeIO} from '@gltf-transform/core'; import {KHRONOS_EXTENSIONS,EXTTextureWebP} from '@gltf-transform/extensions';
import {weld,simplify,textureCompress,prune,dedup,quantize} from '@gltf-transform/functions'; import {MeshoptSimplifier} from 'meshoptimizer'; import draco3d from 'draco3dgltf'; import sharp from 'sharp';
const [inp,out,tris=40000]=process.argv.slice(2);
const io=new NodeIO().registerExtensions([...KHRONOS_EXTENSIONS,EXTTextureWebP]).registerDependencies({'draco3d.decoder':await draco3d.createDecoderModule()});
const doc=await io.read(inp), root=doc.getRoot(), mat=root.listMaterials()[0];
mat.setMetallicRoughnessTexture(null); mat.setMetallicFactor(0); mat.setRoughnessFactor(1);
for(const t of root.listTextures()) if(!root.listMaterials().some(m=>m.getBaseColorTexture()===t)) t.dispose();
await doc.transform(weld({tolerance:1e-6}));
const n0=root.listMeshes()[0].listPrimitives()[0].getIndices().getCount()/3;
await doc.transform(simplify({simplifier:MeshoptSimplifier,ratio:Math.min(1,tris/n0),error:+(process.argv[5]||0.02)}), // las costuras UV impiden bajar de ~60 k triángulos: es lo esperado
  textureCompress({encoder:sharp,targetFormat:'jpeg',resize:[+(process.argv[6]||2048),+(process.argv[6]||2048)],quality:90}),prune(),dedup(),quantize({quantizePosition:14,quantizeNormal:16,quantizeTexcoord:12}));
for(const e of root.listExtensionsUsed()) if(e.extensionName!=='KHR_mesh_quantization')e.dispose();
await io.write(out,doc); console.log('triángulos',root.listMeshes()[0].listPrimitives()[0].getIndices().getCount()/3);
