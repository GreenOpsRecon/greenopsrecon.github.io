import * as THREE from '../vendor/three.module.min.js';
import {WORLD_R, ARENA, CAMPS, smooth, rng, clamp} from './data.js?v=20';
import {applyLayout} from './zones.js?v=20';

let GRAIN=null; function grainTex(){ if(GRAIN)return GRAIN; const c=document.createElement('canvas'); c.width=c.height=128; const x=c.getContext('2d'), d=x.createImageData(128,128), R=rng(5), o=new Float32Array(32*32); for(let i=0;i<1024;i++)o[i]=R(); for(let j=0;j<128;j++)for(let i=0;i<128;i++){ const a=o[(j>>2)*32+(i>>2)], v=Math.max(0,Math.min(255,(.55*R()+.45*a)*255*1.15-20)); d.data.set([v,v,v,255],(j*128+i)*4); } x.putImageData(d,0,0); GRAIN=new THREE.CanvasTexture(c); GRAIN.wrapS=GRAIN.wrapT=THREE.RepeatWrapping; GRAIN.colorSpace=THREE.NoColorSpace; GRAIN.anisotropy=4; return GRAIN; }
// terreno de los mapas: toon de 4 bandas + nitidez (unsharp) y saturación sobre la albedo pintada + grano fino a dos escalas (la textura de 2048 px sobre ~250 m queda blanda de cerca)
let RAMP=null; const ramp=()=>RAMP||(RAMP=(()=>{ const t=new THREE.DataTexture(new Uint8Array([70,130,195,255]),4,1,THREE.RedFormat); t.minFilter=t.magFilter=THREE.NearestFilter; t.needsUpdate=true; return t; })());
function terrainMat(tex){ const dt=grainTex(), bt=dt.clone(); bt.repeat.set(210,210); bt.needsUpdate=true; const m=new THREE.MeshToonMaterial({map:tex,gradientMap:ramp(),bumpMap:bt,bumpScale:2.2}), tz=1/(tex.image.width||2048);
  m.onBeforeCompile=sh=>{ sh.uniforms.dMap={value:dt}; sh.uniforms.tsz={value:tz};
    sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform sampler2D dMap; uniform float tsz;\nvoid main() {').replace('#include <map_fragment>',`
 vec4 sc=texture2D(map,vMapUv); vec2 e=vec2(tsz*1.5); vec3 bl=.25*(texture2D(map,vMapUv+vec2(e.x,0.)).rgb+texture2D(map,vMapUv-vec2(e.x,0.)).rgb+texture2D(map,vMapUv+vec2(0.,e.y)).rgb+texture2D(map,vMapUv-vec2(0.,e.y)).rgb);
 vec3 al=clamp(sc.rgb+(sc.rgb-bl)*1.5,0.,1.); float lu=dot(al,vec3(.299,.587,.114)); al=mix(vec3(lu),al,1.04);
 float gr=texture2D(dMap,vMapUv*190.).r*.6+texture2D(dMap,vMapUv*30.).r*.4; al*=.84+.3*gr; float gn=clamp((al.g-max(al.r,al.b))*6.,0.,1.); float bl2=texture2D(dMap,vec2(vMapUv.x*140.,vMapUv.y*700.)).r; al*=1.+gn*(bl2-.5)*.7; al=mix(al,al*vec3(1.08,1.1,.9),gn*bl2); diffuseColor.rgb*=al;`); };
  return m; }
function plankTex(){ const c=document.createElement('canvas'); c.width=64; c.height=128; const x=c.getContext('2d'), R=rng(3); for(let i=0;i<4;i++){ x.fillStyle=`hsl(${25+R()*8},${40+R()*10}%,${30+R()*12}%)`; x.fillRect(i*16,0,16,128); } x.fillStyle='#2a1a10'; for(let j=0;j<4;j++)x.fillRect(0,j*32,64,2); for(let i=1;i<4;i++)x.fillRect(i*16-1,0,2,128);
  const t=new THREE.CanvasTexture(c); t.wrapS=t.wrapT=THREE.RepeatWrapping; t.colorSpace=THREE.SRGBColorSpace; t.anisotropy=4; return t; }
let FLAT=false, LIMIT=WORLD_R, FIELD=null;
export function H(x,z){
  if(FLAT)return 0; if(FIELD)return FIELD.h(x,z);
  let h = Math.sin(x*.07)*Math.cos(z*.06)*2.4 + Math.sin(x*.15+z*.11)*.8 + Math.cos(z*.05+x*.03)*1.6;
  const d0=Math.hypot(x,z), da=Math.hypot(x-ARENA.x,z-ARENA.z);
  return h*smooth(7,18,d0)*smooth(ARENA.r+2,ARENA.r+12,da);
}
export const PAL0={g:[.28,.45,.3],fog:0xb890b8,sky:['#1b1642','#7a5aa8','#f0b6a0'],leaf:[.33,.5,.22],trunk:0x4a3328,rock:0x7a7088,accent:0xff4fa0,prop:'tree',trees:170,rocks:50};
// mode 'open' = región completa; 'instance' = arena plana (actividades). Todo cuelga de root para poder liberarlo al viajar.
export function buildWorld(scene,pal=PAL0,mode='open',Z=null,sz=0){
  const colliders=[]; const R=rng(7+(pal.trees|0)), inst=mode==='instance'; if(inst)Z=null; FLAT=inst; FIELD=Z?Z.field:null; LIMIT=WORLD_R; const LY=Z?Z.isl[sz].layout:null; applyLayout(LY); const root=new THREE.Group(); scene.add(root);
  if(inst)Object.assign(ARENA,{x:0,z:0,r:44}); else Object.assign(ARENA,LY?LY.arena:{x:0,z:-78,r:24});
  const sky=document.createElement('canvas'); sky.width=2; sky.height=256; const sc=sky.getContext('2d');
  const g=sc.createLinearGradient(0,0,0,256); g.addColorStop(0,pal.sky[0]); g.addColorStop(.55,pal.sky[1]); g.addColorStop(1,pal.sky[2]); sc.fillStyle=g; sc.fillRect(0,0,2,256);
  const skyTex=new THREE.CanvasTexture(sky); scene.background=skyTex; const SKP=Z?Z.isl.map(I=>I.Z.pal):null, cur=SKP&&{s:SKP[sz].sky.map(c=>new THREE.Color(c)),f:new THREE.Color(SKP[sz].fog),a:new THREE.Color(SKP[sz].accent)}, tmp=new THREE.Color(); let tgt=sz, trans=0, lt=0;
  const drawSky=s=>{ const gr=sc.createLinearGradient(0,0,0,256); s.forEach((c,i)=>gr.addColorStop([0,.55,1][i],'#'+c.getHexString())); sc.fillStyle=gr; sc.fillRect(0,0,2,256); skyTex.needsUpdate=true; }; if(cur)drawSky(cur.s); scene.fog=new THREE.Fog(pal.fog,Z?110:60,Z?460:210);
  let seaM=null; const ecl=new THREE.Group();
  ecl.add(new THREE.Mesh(new THREE.CircleGeometry(26,48),new THREE.MeshBasicMaterial({color:0x07040f,fog:false})));
  const corona=new THREE.Mesh(new THREE.RingGeometry(26,36,48),new THREE.MeshBasicMaterial({color:pal.accent,fog:false,transparent:true,opacity:.55,blending:THREE.AdditiveBlending,depthWrite:false}));
  corona.position.z=-.1; ecl.add(corona); ecl.position.set(40,95,-300); ecl.lookAt(0,20,0); root.add(ecl);
  root.add(new THREE.HemisphereLight(0xcdb6ff,0x4a3a5a,1.05));
  const sun=new THREE.DirectionalLight(0xffd9c0,2.1); sun.position.set(40,60,25); sun.castShadow=true;
  sun.shadow.mapSize.setScalar(matchMedia('(pointer:coarse)').matches?1024:2048); const sh=sun.shadow.camera; sh.left=sh.bottom=-26; sh.right=sh.top=26; sh.near=1; sh.far=160; sun.shadow.bias=-.0004; sun.shadow.normalBias=.04; sun.shadow.radius=2;
  root.add(sun); root.add(sun.target);
  const fill=new THREE.DirectionalLight(0x8fb4ff,.65); fill.position.set(-30,22,-34); root.add(fill);   // contraluz fría: separa al personaje del fondo y aclara sombras
  const isl=[], br=[]; let addIsland=()=>{};
  if(Z){ const rock=new THREE.MeshLambertMaterial({color:0x8a8294}), wood=new THREE.MeshLambertMaterial({map:plankTex()}), glow=new THREE.MeshBasicMaterial({color:pal.accent});
    addIsland=k=>{ const I=Z.isl[k]; if(!I.geo||isl[k])return; const gm=new THREE.Mesh(I.geo,terrainMat(I.tex)); gm.position.set(I.field.ox,I.field.oy,I.field.oz); gm.receiveShadow=true; gm.frustumCulled=false; gm.userData.keep=1; root.add(gm); isl[k]=gm; };
    Z.isl.forEach((I,k)=>addIsland(k));
    for(const b of Z.field.br){ const g=new THREE.Group(), L=b.len, W=b.w, ang=Math.atan2(b.dx,b.dz); g.position.set(b.ax,b.ay,b.az); g.rotation.y=ang; const ad=(geo,mat,x,y,zz)=>{ const m=new THREE.Mesh(geo,mat); m.position.set(x,y,zz); m.castShadow=m.receiveShadow=true; g.add(m); return m; };
      const wt=wood.clone(); wt.map=wood.map.clone(); wt.map.needsUpdate=true; wt.map.repeat.set(1,L/3.2); const deck=ad(new THREE.BoxGeometry(W*2,.35,L),wt,0,-.18,L/2); deck.userData.keep=0;
      ad(new THREE.BoxGeometry(W*1.5,1.5,L-2),new THREE.MeshLambertMaterial({color:0x4a3a30}),0,-1.1,L/2);
      for(const s of[-1,1]){ ad(new THREE.BoxGeometry(.45,.9,L),rock,s*(W-.2),.35,L/2); for(let t=3;t<L-1;t+=8){ ad(new THREE.BoxGeometry(.8,1.5,.8),rock,s*(W-.2),.75,t); const c=ad(new THREE.OctahedronGeometry(.32),glow,s*(W-.2),1.8,t); c.castShadow=false; } }
      root.add(g); const bar=new THREE.Mesh(new THREE.PlaneGeometry(W*2.2,7),new THREE.MeshBasicMaterial({color:0xb04aff,transparent:true,opacity:.32,side:THREE.DoubleSide,depthWrite:false})); bar.position.set(b.ax+b.dx*1.2,b.ay+3.4,b.az+b.dz*1.2); bar.rotation.y=ang; root.add(bar); br.push({b,bar}); }
    const sea=new THREE.Mesh(new THREE.CircleGeometry(1800,40).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:pal.fog})); sea.position.y=Z.field.minY-110; sea.userData.sea=1; root.add(sea); seaM=sea; }
  else {
  // terreno (instancia: disco plano con anillo de muros)
  const N=inst?60:110, SZ=inst?120:WORLD_R*2.4, geo=new THREE.PlaneGeometry(SZ,SZ,N,N); geo.rotateX(-Math.PI/2);
  const p=geo.attributes.position, col=new Float32Array(p.count*3), c=new THREE.Color();
  for(let i=0;i<p.count;i++){
    const x=p.getX(i),z=p.getZ(i),h=H(x,z); p.setY(i,h);
    const da=Math.hypot(x-ARENA.x,z-ARENA.z), n=(Math.sin(x*.3)*Math.cos(z*.27)+1)*.5;
    c.setHSL(pal.g[0]+n*.05,pal.g[1],pal.g[2]+h*.02+n*.06);
    if(!inst&&da<ARENA.r+6) c.lerp(new THREE.Color(0x6b6478),smooth(ARENA.r+6,ARENA.r-2,da));
    if(!inst&&Math.hypot(x,z)<9) c.lerp(new THREE.Color(0xc2b48a),smooth(9,4,Math.hypot(x,z)));
    if(inst&&Math.hypot(x,z)>44) c.set(0x120a1e);
    col.set([c.r,c.g,c.b],i*3);
  }
  geo.setAttribute('color',new THREE.BufferAttribute(col,3)); geo.computeVertexNormals();
  const ground=new THREE.Mesh(geo,new THREE.MeshLambertMaterial({vertexColors:true})); ground.receiveShadow=true; root.add(ground);
  // árboles (instanciados)
  const pr=pal.prop, trunkG=new THREE.CylinderGeometry(pr==='crystal'?.05:.25,.4,pr==='dead'?3.4:2.2,6).translate(0,1.1,0), leafG=pr==='pine'?new THREE.ConeGeometry(1.2,6,7).translate(0,4.4,0):pr==='dead'?new THREE.ConeGeometry(.35,2.4,4).translate(0,3.8,0):pr==='crystal'?new THREE.OctahedronGeometry(1.1).scale(.8,3,.8).translate(0,3,0):new THREE.ConeGeometry(1.7,4.2,7).translate(0,4,0);
  const spots=[]; const free=(x,z)=>{ if(inst)return Math.hypot(x,z)>10&&Math.hypot(x,z)<42; return free0(x,z); }, free0=(x,z)=>{ if(Math.hypot(x,z)<14)return false; if(Math.hypot(x-ARENA.x,z-ARENA.z)<ARENA.r+8)return false; for(const k of CAMPS) if(Math.hypot(x-k.x,z-k.z)<13)return false; return true; };
  const NT=inst?24:pal.trees; while(spots.length<NT){ const a=R()*Math.PI*2, r=(inst?12:14)+R()*((inst?30:WORLD_R-10)), x=Math.cos(a)*r, z=Math.sin(a)*r; if(free(x,z))spots.push([x,z,.8+R()*.9]); }
  const trunks=new THREE.InstancedMesh(trunkG,new THREE.MeshLambertMaterial({color:pal.trunk}),spots.length);
  const leaves=new THREE.InstancedMesh(leafG,new THREE.MeshLambertMaterial({color:0xffffff}),spots.length);
  const m=new THREE.Matrix4(), q=new THREE.Quaternion(), s=new THREE.Vector3();
  spots.forEach(([x,z,k],i)=>{ m.compose(new THREE.Vector3(x,H(x,z),z),q,s.set(k,k,k)); trunks.setMatrixAt(i,m); leaves.setMatrixAt(i,m);
    leaves.setColorAt(i,new THREE.Color().setHSL(pal.leaf[0]+R()*.06,pal.leaf[1],pal.leaf[2]+R()*.12)); colliders.push({x,z,r:.7*k}); });
  trunks.castShadow=leaves.castShadow=true; root.add(trunks,leaves);
  // rocas
  const NR=inst?14:pal.rocks, rockG=new THREE.DodecahedronGeometry(1,0), rocks=new THREE.InstancedMesh(rockG,new THREE.MeshLambertMaterial({color:pal.rock,flatShading:true}),NR); let ri=0;
  while(ri<NR){ const a=R()*Math.PI*2,r=12+R()*(inst?30:WORLD_R-8),x=Math.cos(a)*r,z=Math.sin(a)*r; if(!free(x,z))continue; const k=.8+R()*1.6;
    m.compose(new THREE.Vector3(x,H(x,z)+k*.3,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(R(),R()*6,R())),s.set(k,k*.8,k)); rocks.setMatrixAt(ri++,m); colliders.push({x,z,r:k*.85}); }
  rocks.castShadow=true; root.add(rocks);
  }
  // pilares y cristales del anillo de la arena (en instancias: muro perimetral)
  const pillarG=new THREE.BoxGeometry(2,9,2).translate(0,4.5,0), pm=new THREE.MeshLambertMaterial({color:pal.rock}), crystalG=new THREE.OctahedronGeometry(.9), crystalM=new THREE.MeshBasicMaterial({color:pal.accent});
  const NP=inst?24:12, arenas=Z?Z.isl.map(I=>I.layout.arena):[inst?{x:0,z:0,r:44}:ARENA];
  for(const AR of arenas){ const PR=inst?44:AR.r+1; for(let i=0;i<NP;i++){ const a=i/NP*Math.PI*2, x=AR.x+Math.cos(a)*PR, z=AR.z+Math.sin(a)*PR;
    if(!inst&&i===3)continue; // entrada
    if(Z&&!Z.field.walk(x,z))continue;
    const pl=new THREE.Mesh(pillarG,pm); pl.position.set(x,H(x,z),z); pl.castShadow=true; root.add(pl);
    const cr=new THREE.Mesh(crystalG,crystalM); cr.position.set(x,H(x,z)+10.2,z); cr.scale.y=1.6; root.add(cr); colliders.push({x,z,r:1.5}); } }
  const corG=new THREE.ConeGeometry(.6,3,5).translate(0,1.5,0), corM=new THREE.MeshBasicMaterial({color:pal.accent});
  if(!inst) for(const k of Z?Z.isl.flatMap(I=>I.layout.camps):CAMPS) for(let i=0;i<5;i++){ const a=i*1.3,x=k.x+Math.cos(a)*2.2,z=k.z+Math.sin(a)*2.2; const c2=new THREE.Mesh(corG,corM); c2.position.set(x,H(x,z),z); c2.rotation.z=(R()-.5)*.5; c2.scale.setScalar(.6+R()*.9); root.add(c2); }
  const bcs=(Z?Z.isl.map(I=>I.layout.beacon):[{x:0,z:-4}]).map(({x:bx,z:bz})=>{ const m=new THREE.Mesh(new THREE.OctahedronGeometry(.8),new THREE.MeshBasicMaterial({color:0x7fe8ff})); m.position.set(bx,H(bx,bz)+2.2,bz); m.scale.y=1.7; m.visible=!inst; m.userData.b=[bx,bz]; root.add(m); if(!inst)colliders.push({x:bx,z:bz,r:.9}); return m; });
  return {colliders,root,sun,field:Z?Z.field:null,layout:LY,addIsland,setIsland(k){ tgt=k; trans=4; },dispose(){ FIELD=null; root.traverse(o=>{ if(o.userData.keep){ const m=o.material; if(m){ m.map=null; m.dispose(); } return; } o.geometry?.dispose(); const m=o.material; if(m)[].concat(m).forEach(x=>{ x.dispose(); }); }); scene.remove(root); skyTex.dispose(); }, update(t,playerPos){ const dt=Math.min(.1,Math.max(0,t-lt)); lt=t; if(cur&&trans>0){ trans-=dt; const P=SKP[tgt], k=1-Math.exp(-dt*1.6); P.sky.forEach((c,i)=>{ tmp.set(c); cur.s[i].lerp(tmp,k); }); tmp.set(P.fog); cur.f.lerp(tmp,k); tmp.set(P.accent); cur.a.lerp(tmp,k); drawSky(cur.s); scene.fog.color.copy(cur.f); seaM.material.color.copy(cur.f); corona.material.color.copy(cur.a); } for(const m of bcs){ m.rotation.y=t; m.position.y=H(m.userData.b[0],m.userData.b[1])+2.2+Math.sin(t*2)*.15; } for(const o of br)o.bar.visible=!Z.field.open(o.b.from); if(Z){ ecl.position.set(playerPos.x+40,playerPos.y+95,playerPos.z-300); ecl.lookAt(playerPos.x,playerPos.y+20,playerPos.z); seaM.position.x=playerPos.x; seaM.position.z=playerPos.z; } corona.material.opacity=.45+Math.sin(t*.8)*.1;
    sun.position.set(playerPos.x+40,60,playerPos.z+25); sun.target.position.copy(playerPos); }};
}
// resuelve colisión círculo-vs-obstáculos y límites del mundo (muta pos)
export function collide(world,pos,rad){
  for(const c of world.colliders){ const dx=pos.x-c.x,dz=pos.z-c.z,d=Math.hypot(dx,dz),m=c.r+rad; if(d<m&&d>1e-4){pos.x=c.x+dx/d*m;pos.z=c.z+dz/d*m;} }
  if(world.field){ const F=world.field, o=pos._ok; if(F.walk(pos.x,pos.z)){ if(o){ o.x=pos.x; o.z=pos.z; } else pos._ok={x:pos.x,z:pos.z}; }
    else if(o){ if(F.walk(pos.x,o.z))pos.z=o.z; else if(F.walk(o.x,pos.z))pos.x=o.x; else { pos.x=o.x; pos.z=o.z; } }   // choca con agua/árboles/acantilados: desliza por el eje libre
    else { const [nx,nz]=F.nearest(pos.x,pos.z); pos.x=nx; pos.z=nz; pos._ok={x:nx,z:nz}; } }
  else { const d=Math.hypot(pos.x,pos.z); if(d>LIMIT){pos.x*=LIMIT/d;pos.z*=LIMIT/d;} }
  pos.y=H(pos.x,pos.z);
}
