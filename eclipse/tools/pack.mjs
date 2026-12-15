import fs from 'fs'; import sharp from 'sharp';
const OUT='/home/user/greenopsrecon.github.io/eclipse/assets/zones/';
for(const n of ['island','lake','land','sky']){ const m=JSON.parse(fs.readFileSync(`maps/${n}.meta.json`)), body=fs.readFileSync(`maps/${n}.bin`); const hd=Buffer.alloc(32); [m.N,m.X0,m.X1,m.Z0,m.Z1,m.y0,m.y1,0].forEach((v,i)=>hd.writeFloatLE(v,i*4));
  fs.writeFileSync(OUT+n+'.bin',Buffer.concat([hd,body])); fs.copyFileSync(`maps/z_${n}.glb`,OUT+n+'.glb'); await sharp(`maps/${n}_top.png`).resize(384,384).jpeg({quality:80}).toFile(OUT+n+'_map.jpg'); }
