// Nave nodriza: interior procedural (suelo, paredes, techos, puertas) con las piezas glTF como mobiliario, en primera persona. Aquí apareces al iniciar y desde la consola de la sala central eliges la zona de despliegue.
// Ejes (metros): proa +X, popa −X, Y arriba, Z lateral. Piezas optimizadas en assets/ship (tools/optmap.mjs) con rejilla de colisión horneada por tools/bakehub.mjs (modo room).
import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=51';
import {setField} from './world.js?v=51';
import {paint} from './materials/animeMaterials.js?v=51';
import {toonRamp} from './textures/proceduralTextures.js?v=51';
import {rng} from './data.js?v=51';

const CH=2.8, DH=2.2, WT=.3, HT=WT/2, RISE=1.6, TOPH=4.4, EYE=1.7, RAD=.28;
// salas: [x0,x1,z0,z1] (ejes de pared)
const ROOMS={cab:[14,22,-4,4],cen:[0,14,-5,5],cor:[-8,0,-1.5,1.5],tal:[-8,0,1.5,7],arm:[-8,0,-7,-1.5],ram:[-18,-8,-1.5,1.5]};
// paredes: [eje,posición,desde,hasta,[puertas [centro,ancho]],opción]; 'x' = pared perpendicular al eje X (se extiende en Z)
const WALLS=[['x',22,-4,4,[],'win'],['x',14,-5,5,[[0,1.2]]],['z',4,14,22],['z',-4,14,22],['z',5,0,14],['z',-5,0,14],['x',0,-7,7,[[0,1.2]]],['x',-8,-7,7,[[0,1.2]]],
  ['z',1.5,-8,0,[[-4,1.2]]],['z',-1.5,-8,0,[[-4,1.2]]],['z',7,-8,0],['z',-7,-8,0],['z',1.5,-18,-8],['z',-1.5,-18,-8],['x',-18,-1.5,1.5]];
// mobiliario: pieza, escala, giro Y (grados), centro (x,z)
const PROPS=[{id:'central',k:2,rot:0,at:[7,0]},{id:'cabina',k:3.2,rot:0,at:[18.8,0]},{id:'taller',k:1.4,rot:0,at:[-6,4.5]},{id:'taller',k:1.4,rot:0,at:[-2,4.5]},{id:'armeria',k:2,rot:0,at:[-4,-4.8]}];
const LIGHTS=[[18,0,0xaaf0ff,26],[7,0,0xfff0dc,40],[-4,0,0xfff0dc,16],[-4,4.2,0xffc890,22],[-4,-4.2,0xfff0dc,22],[-13,0,0xffb070,18]];

let CACHE=null;
const url=f=>new URL('../assets/ship/'+f+'?v=51',import.meta.url);
const fetchBuf=(f,id)=>fetch(url(f)).then(r=>{ if(!r.ok)throw new Error(id+' '+r.status); return r.arrayBuffer(); });
async function readGeo(id,a){ const {acc,pr,T,S,image}=readGlb(a||await fetchBuf(id+'.glb',id));
  const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(acc(pr.attributes.POSITION),3)); geo.setAttribute('normal',new THREE.BufferAttribute(acc(pr.attributes.NORMAL),3)); geo.setAttribute('uv',new THREE.BufferAttribute(acc(pr.attributes.TEXCOORD_0),2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1));
  const tex=new THREE.Texture(await image()); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; return {geo,tex,S,T}; }
async function readPiece(id){ const [a,b]=await Promise.all([fetchBuf(id+'.glb',id),fetchBuf(id+'.bin',id)]), g=await readGeo(id,a);
  const [k,base,ox,oz,cell,N,,,cx,cz]=new Float32Array(b,0,10); return {...g,k,base,ox,oz,cell,N,cx,cz,hg:new Float32Array(b,40,N*N),ok:new Uint8Array(b,40+N*N*4,N*N)}; }
// descarga las piezas (una vez) y construye el campo de colisión
export async function loadHubAssets(){ if(CACHE)return CACHE; const ids=[...new Set(PROPS.map(p=>p.id))], P={}; await Promise.all(ids.map(async id=>{ P[id]=await readPiece(id); }));
  for(const p of PROPS){ const d=P[p.id], f=p.k/d.k; if(f!==1){ d.k=p.k; for(const n of['base','ox','oz','cell','cx','cz'])d[n]*=f; d.hg=d.hg.map(v=>v*f); } }
  const patches=PROPS.map(p=>{ const d=P[p.id], sx=p.at[0]-d.cx, sz=p.at[1]-d.cz; return {d,p,sx,sz}; });
  // suelo transitable = salas (interior) ∪ huecos de puerta; las piezas recortan con su rejilla
  const rects=Object.values(ROOMS).map(([a,b,c,e])=>[a+HT,b-HT,c+HT,e-HT]);
  for(const [ax,pos,,,doors] of WALLS) for(const [c,w] of doors||[]) rects.push(ax==='x'?[pos-HT-.05,pos+HT+.05,c-w/2,c+w/2]:[c-w/2,c+w/2,pos-HT-.05,pos+HT+.05]);
  const cl=(v,N)=>Math.max(0,Math.min(N-1,v)), ramp=(x,z)=>x<-11&&x>-18.2&&z>-1.6&&z<1.6?Math.min(RISE,(-11-x)*RISE/5):0;
  const patchAt=(x,z)=>{ for(const q of patches){ const d=q.d, i=Math.floor((x-q.sx-d.ox)/d.cell), j=Math.floor((z-q.sz-d.oz)/d.cell); if(i>=0&&j>=0&&i<d.N&&j<d.N)(q.hit=q.hit||[]).push([d,i,j]); } };
  const cp=patches, free1=(x,z)=>{ if(!rects.some(r=>x>=r[0]&&x<=r[1]&&z>=r[2]&&z<=r[3]))return false; for(const q of cp){ const d=q.d, i=Math.floor((x-q.sx-d.ox)/d.cell), j=Math.floor((z-q.sz-d.oz)/d.cell); if(i>=0&&j>=0&&i<d.N&&j<d.N&&!d.ok[j*d.N+i])return false; } return true; };
  const F={ h(x,z){ let y=ramp(x,z); for(const q of cp){ const d=q.d, fx=(x-q.sx-d.ox)/d.cell-.5, fz=(z-q.sz-d.oz)/d.cell-.5, x0=Math.floor(fx), z0=Math.floor(fz); if(x0<-1||z0<-1||x0>=d.N||z0>=d.N)continue; const tx=fx-x0, tz=fz-z0, g=(i,j)=>d.hg[cl(j,d.N)*d.N+cl(i,d.N)];
        const v=(g(x0,z0)*(1-tx)+g(x0+1,z0)*tx)*(1-tz)+(g(x0,z0+1)*(1-tx)+g(x0+1,z0+1)*tx)*tz-d.base; if(v>y)y=v; } return y; },
    top(x,z){ return F.h(x,z); },
    inside(x,z){ return rects.some(r=>x>=r[0]&&x<=r[1]&&z>=r[2]&&z<=r[3]); },
    walk(x,z){ return free1(x,z)&&free1(x+RAD,z)&&free1(x-RAD,z)&&free1(x,z+RAD)&&free1(x,z-RAD); },
    nearest(x,z){ let bd=1e9,bx=x,bz=z; for(let a=-20;a<=24;a+=.25)for(let b=-8;b<=8;b+=.25){ if(!F.walk(a,b))continue; const dd=(a-x)**2+(b-z)**2; if(dd<bd){ bd=dd; bx=a; bz=b; } } return [bx,bz]; } };
  const [sx,sz]=F.nearest(17.6,1.6), DR={frame:await readGeo('puerta_marco'),leaf:await readGeo('puerta')}; return CACHE={P,F,patches,spawn:{x:sx,z:sz},DR}; }

// caja con UV a escala de mundo (1 repetición cada 2 m)
function box(x0,x1,y0,y1,z0,z1,mat,grp){ const w=x1-x0,h=y1-y0,d=z1-z0, g=new THREE.BoxGeometry(w,h,d), uv=g.attributes.uv, S=[[d,h],[d,h],[w,d],[w,d],[w,h],[w,h]];
  for(let f=0;f<6;f++)for(let v=0;v<4;v++){ const i=f*4+v; uv.setXY(i,uv.getX(i)*S[f][0]/2,uv.getY(i)*S[f][1]/2); } const m=new THREE.Mesh(g,mat); m.position.set((x0+x1)/2,(y0+y1)/2,(z0+z1)/2); grp.add(m); return m; }

export function buildHub(scene,A){
  setField(A.F); const root=new THREE.Group(); scene.add(root); scene.fog=null; scene.background=new THREE.Color(0x05040d);
  const inner=new THREE.Group(), outer=new THREE.Group(); root.add(inner,outer); outer.visible=false;
  // KIT DE CIERRE: paneles 2x2.8x.15 (pared) y 2x2x.1 (suelo/techo), un InstancedMesh por tipo, texturas horneadas de los GLB del kit
  const tl=new THREE.TextureLoader(), kt=f=>{ const t=tl.load(url(f).href); t.colorSpace=THREE.SRGBColorSpace; t.anisotropy=4; return t; };
  const kmk=f=>new THREE.MeshToonMaterial({map:kt(f),gradientMap:toonRamp([.42,.68,.9,1]),side:THREE.DoubleSide});
  const wallM=kmk('kit_wallf.jpg'), floorM=kmk('kit_floor.jpg'), ceilM=kmk('kit_ceil.jpg'), orange=new THREE.MeshBasicMaterial({color:0xe8782a}), ledM=new THREE.MeshBasicMaterial({color:0xfff2d0});
  const mats=[wallM,floorM,ceilM,orange,ledM], KG=(w,h,d)=>new THREE.BoxGeometry(w,h,d).translate(0,h/2,0), KI={wall:[],floor:[],ceil:[]}, kstat={}, D=new THREE.Object3D();
  /* instancia: tipo, posición (centro cara inferior), giro Y, giro Z, escala */
  const kput=(t,x,y,z,ry,sx,sy,sz,rz=0,room='')=>{ KI[t].push([x,y,z,ry,sx,sy,sz,rz]); kstat[room]=kstat[room]||{wall:0,floor:0,ceil:0}; kstat[room][t]++; };
  const DOORS=[], HANG=[{p:[22,1.7,0],rx:0,ry:Math.PI/2,w:5.2,h:1.8}], ANIM=[];
  /* divide un tramo L en paneles de m: [inicio, fracción]; el último se solapa en vez de dejar hueco */
  const tile=(L,m)=>{ if(L<=m+1e-6)return [[0,L/m,0]]; const k=Math.ceil(L/m-1e-6), o=[]; for(let i=0;i<k;i++)o.push([Math.min(i*m,L-m),1,i>0&&(k-1)*m>L-m+1e-6&&i===k-1?1:0]); return o; };
  /* el panel que solapa se hace .04 más grueso para evitar z-fighting con el vecino coplanar */
  for(const [id,[a,b,c,e]] of Object.entries(ROOMS)){
    /* suelo: cuadrícula 2x2 con junta de 2 cm, cara superior en y=0 (la rampa baja en pendiente) */
    const fl=(u0,u1,y=-.1)=>{ for(const [su,fu,o1] of tile(u1-u0,2)) for(const [sv,fv,o2] of tile(e-c,2)) kput('floor',u0+su+fu,y,c+sv+fv,0,fu*.99,o1||o2?1.04:1,fv*.99,0,id); };
    if(id==='ram'){ fl(-11,b); fl(-18,-16,RISE-.1); const L=Math.hypot(5,RISE), th=Math.atan2(RISE,5);
      for(const [su,fu,o1] of tile(L,2)) for(const [sv,fv,o2] of tile(e-c,2)){ const s=su+fu, x=-11-s*Math.cos(th)-Math.sin(th)*.1, y=s*Math.sin(th)-Math.cos(th)*.1; kput('floor',x,y,c+sv+fv,0,fu*.99,o1||o2?1.04:1,fv*.99,-th,id); } }
    else fl(a,b);
    /* techo (la sala de la rampa es más alta; el tramo superior x<-16 queda abierto: claraboya al espacio) */
    const cy=id==='ram'?TOPH:CH;
    for(const [su,fu,o1] of tile(b-a,2)) for(const [sv,fv,o2] of tile(e-c,2)){ if(id==='ram'&&su===0)continue; const ov=o1||o2; kput('ceil',a+su+fu,cy-(ov?.004:0),c+sv+fv,0,fu*.99,ov?1.04:1,fv*.99,0,id); }
    if(id==='ram')HANG.push({p:[-17,cy,0],rx:-Math.PI/2,ry:0,w:2.2,h:3.2});
    else box((a+b)/2-(b-a)*.35,(a+b)/2+(b-a)*.35,CH-.06,CH-.02,(c+e)/2-.1,(c+e)/2+.1,ledM,inner); }
  /* paredes: panel 2x2,8 (grosor x2 = 0,3 m, el de la colisión), último panel solapado; huecos de puerta/ventanal */
  for(const [ax,pos,a,b,doors=[],opt] of WALLS){ const hi=(ax==='x'&&pos===-18)||(ax==='z'&&b<=-8), y0=0, TP=hi?TOPH:CH, ops=doors.map(([c,w])=>[c-w/2,c+w/2,DH,0]).concat(opt==='win'?[[-2.5,2.5,2.5,.9]]:[]).sort((p,q)=>p[0]-q[0]), rm=Object.entries(ROOMS).find(([,r])=>ax==='x'?pos>=r[0]-.01&&pos<=r[1]+.01&&a>=r[2]-.01&&b<=r[3]+.01:pos>=r[2]-.01&&pos<=r[3]+.01&&a>=r[0]-.01&&b<=r[1]+.01)?.[0]||'';
    const seg=(u0,u1,v0,v1)=>{ if(u1-u0<.01||v1-v0<.01)return; for(const [su,fu,o1] of tile(u1-u0,2)) for(const [sv,fv,o2] of tile(v1-v0,2.8)){ const U=u0+su+fu, V=v0+sv; const t=o1||o2?2.04:2; ax==='x'?kput('wall',pos,V,U,Math.PI/2,fu,fv,t,0,rm):kput('wall',U,V,pos,0,fu,fv,t,0,rm); } };
    let u=a; for(const [s,e,top,bot] of ops){ seg(u,s,y0,TP); seg(s,e,top,TP); if(bot>0)seg(s,e,y0,bot); u=e; } seg(u,b,y0,TP);
    for(const [c,w] of doors)DOORS.push({ax,pos,c,w}); }
  for(const [su,fu] of tile(3,2))kput('wall',-8,CH,-1.5+su+fu,Math.PI/2,fu,(TOPH-CH)/2.8,2,0,'ram');   /* cierre sobre la puerta de la rampa (techo más alto) */
  for(const [t,mat,geo] of [['wall',wallM,KG(2,2.8,.15)],['floor',floorM,KG(2,.1,2)],['ceil',ceilM,KG(2,.1,2)]]){ const L=KI[t], im=new THREE.InstancedMesh(geo,mat,L.length); L.forEach(([x,y,z,ry,sx,sy,sz,rz],i)=>{ D.position.set(x,y,z); D.rotation.set(0,ry,rz); D.scale.set(sx,sy,sz); D.updateMatrix(); im.setMatrixAt(i,D.matrix); }); im.frustumCulled=false; inner.add(im); }
  window.__kit={rooms:kstat,total:Object.values(KI).reduce((n,l)=>n+l.length,0),tris:Object.values(KI).reduce((n,l)=>n+l.length*12,0)};
  /* puertas: marco + hoja corredera que se oculta dentro del muro; se abren al acercarse */
  const DM=new THREE.MeshToonMaterial({map:A.DR.frame.tex,gradientMap:toonRamp([.42,.68,.9,1]),emissive:0xffffff,emissiveMap:A.DR.frame.tex,emissiveIntensity:.15,side:THREE.DoubleSide}), LM=new THREE.MeshToonMaterial({map:A.DR.leaf.tex,gradientMap:toonRamp([.42,.68,.9,1]),emissive:0xffffff,emissiveMap:A.DR.leaf.tex,emissiveIntensity:.15,side:THREE.DoubleSide}); mats.push(DM,LM);
  const norm=(d,m,k)=>{ d.geo.computeBoundingBox(); const bb=d.geo.boundingBox, mn=bb.min.clone().multiply(new THREE.Vector3(...d.S)).add(new THREE.Vector3(...d.T)).multiplyScalar(k), mx=bb.max.clone().multiply(new THREE.Vector3(...d.S)).add(new THREE.Vector3(...d.T)).multiplyScalar(k), me=new THREE.Mesh(d.geo,m); me.scale.set(d.S[0]*k,d.S[1]*k,d.S[2]*k); me.position.set(d.T[0]*k-(mn.x+mx.x)/2,d.T[1]*k-mn.y,d.T[2]*k-(mn.z+mx.z)/2); me.frustumCulled=false; const gr=new THREE.Group(); gr.add(me); return gr; };
  for(const {ax,pos,c,w} of DOORS){ const gp=new THREE.Group(), K=DH/1.97, fr=norm(A.DR.frame,DM,K), lf=norm(A.DR.leaf,LM,K); gp.add(fr,lf); gp.position.set(ax==='x'?pos:c,0,ax==='x'?c:pos); gp.rotation.y=ax==='x'?Math.PI/2:0; inner.add(gp); ANIM.push({lf,cx:gp.position.x,cz:gp.position.z,o:0,w}); }
  /* ventanas tipo hangar: marco de acero con luces, montantes y campo de contención translúcido */
  const FM=new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,uniforms:{t:{value:0}},vertexShader:'varying vec2 u;void main(){u=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader:'varying vec2 u;uniform float t;void main(){float e=min(min(u.x,1.-u.x),min(u.y,1.-u.y));float rim=smoothstep(.07,0.,e);float sc=.5+.5*sin(u.y*60.-t*2.5);float sh=smoothstep(.0,1.,.5+.5*sin(u.x*9.+u.y*5.+t*.7));gl_FragColor=vec4(mix(vec3(.2,.55,1.),vec3(.7,.95,1.),rim),.1+.06*sc*sh+.5*rim);}'}),
    steel=new THREE.MeshToonMaterial({color:0x5a6784,gradientMap:toonRamp([.42,.68,.9,1])}), glow=new THREE.MeshBasicMaterial({color:0xff9a3c}), glowB=new THREE.MeshBasicMaterial({color:0x6fd0ff}); mats.push(FM,steel,glow,glowB);
  /* marco de puerta (puerta_marco.glb) estirado a w×h por «9-slice»: se desplazan los vértices a cada lado de un corte interior al hueco (1,2×1,9 m) */
  const fd=A.DR.frame, fk=DH/1.97, frameGeo=(w,h)=>{ const g=fd.geo.clone(), P=g.attributes.position, n=P.count; g.computeBoundingBox(); const bb=g.boundingBox, cx=((bb.min.x+bb.max.x)/2*fd.S[0]+fd.T[0])*fk, cz=((bb.min.z+bb.max.z)/2*fd.S[2]+fd.T[2])*fk, y0=(bb.min.y*fd.S[1]+fd.T[1])*fk, dx=(w-1.2)/2, dy=h-1.9;
    for(let i=0;i<n;i++){ let x=(P.getX(i)*fd.S[0]+fd.T[0])*fk-cx, y=(P.getY(i)*fd.S[1]+fd.T[1])*fk-y0, z=(P.getZ(i)*fd.S[2]+fd.T[2])*fk-cz; x+=x>.3?dx:x<-.3?-dx:0; if(y>1.1)y+=dy; P.setXYZ(i,x,y-(1.1+dy/2)+.05,z); } g.attributes.position.needsUpdate=true; g.computeBoundingSphere(); return g; };
  for(const {p,rx,ry,w,h} of HANG){ const g=new THREE.Group(), fr=new THREE.Mesh(frameGeo(w,h),DM); fr.frustumCulled=false; g.add(fr);
    const f=new THREE.Mesh(new THREE.PlaneGeometry(w,h),FM); g.add(f); g.position.set(...p); g.rotation.set(rx,ry,0); inner.add(g); }
  // mobiliario (piezas glTF)
  const pm=new Map(); for(const q of A.patches){ const d=q.d; let m=pm.get(d); if(!m){ m=new THREE.MeshToonMaterial({map:d.tex,gradientMap:toonRamp([.34,.62,.86,1]),emissive:0xffffff,emissiveMap:d.tex,emissiveIntensity:.16,side:THREE.DoubleSide}); pm.set(d,m); mats.push(m); }
    const mesh=new THREE.Mesh(d.geo,m), r=q.p.rot*Math.PI/180, c=Math.cos(r), s=Math.sin(r), tx=d.T[0]*d.k, tz=d.T[2]*d.k; mesh.scale.set(d.S[0]*d.k,d.S[1]*d.k,d.S[2]*d.k); mesh.rotation.y=r;
    mesh.position.set(tx*c+tz*s+q.sx,d.T[1]*d.k-d.base,-tx*s+tz*c+q.sz); mesh.frustumCulled=false; inner.add(mesh); }
  // luces: ambiente suave + direccional tenue + un punto por sala
  [wallM,floorM,ceilM,DM,steel].forEach(paint); pm.forEach(paint);   /* interior «ilustrado»: color cálido, bandas y sombras violetas */
  inner.add(new THREE.AmbientLight(0xfff0dc,.75)); const dl=new THREE.DirectionalLight(0xfff4e0,.45); dl.position.set(5,10,3); inner.add(dl);
  for(const [x,z,col,I] of LIGHTS){ const l=new THREE.PointLight(col,I*.6,16,1.4); l.position.set(x,2.4,z); inner.add(l); }
  // espacio (visible por el ventanal de la cabina y desde fuera): estrellas, sol lejano y planeta
  const R=rng(42), n=1800, sp=new Float32Array(n*3), sc=new Float32Array(n*3), c=new THREE.Color();
  for(let i=0;i<n;i++){ const u=R()*2-1, a=R()*6.283, r=Math.sqrt(1-u*u); sp.set([r*Math.cos(a)*600,u*600,r*Math.sin(a)*600],i*3); c.setHSL(R()<.3?.08:.62,.35,.7+R()*.3); sc.set([c.r,c.g,c.b],i*3); }
  const sg=new THREE.BufferGeometry(); sg.setAttribute('position',new THREE.BufferAttribute(sp,3)); sg.setAttribute('color',new THREE.BufferAttribute(sc,3));
  const stars=new THREE.Points(sg,new THREE.PointsMaterial({size:2.2,sizeAttenuation:false,vertexColors:true,fog:false,depthWrite:false})); stars.frustumCulled=false; root.add(stars);
  const sunM=new THREE.Mesh(new THREE.SphereGeometry(26,24,16),new THREE.MeshBasicMaterial({color:0xffe2a8,fog:false})); sunM.position.set(330,150,-380); root.add(sunM);
  const pl=new THREE.Mesh(new THREE.SphereGeometry(130,40,28),new THREE.MeshToonMaterial({color:0x9a6a4a,gradientMap:toonRamp([.18,.5,.8,1]),fog:false})); pl.position.set(380,-60,-120); root.add(pl);
  const ring=new THREE.Mesh(new THREE.RingGeometry(170,250,60),new THREE.MeshBasicMaterial({color:0xd8b88a,fog:false,transparent:true,opacity:.5,side:THREE.DoubleSide,depthWrite:false})); ring.position.copy(pl.position); ring.rotation.x=1.25; ring.rotation.y=.3; root.add(ring);
  // casco exterior: se descarga al pulsar V por primera vez
  let hull=null, hullLoading=false; const state={view:'in',person:'fp'};
  const loadHull=async()=>{ if(hull||hullLoading)return; hullLoading=true; try{ const d=await readHull(); const m=new THREE.Mesh(d.geo,new THREE.MeshToonMaterial({map:d.tex,gradientMap:toonRamp([.34,.62,.86,1]),emissive:0xffffff,emissiveMap:d.tex,emissiveIntensity:.18}));
      d.geo.computeBoundingBox(); const bb=d.geo.boundingBox, k=22, ax=[d.S[0]*k,d.S[1]*k,d.S[2]*k], ce=bb.getCenter(new THREE.Vector3()); m.scale.set(...ax); m.rotation.y=Math.PI/2;
      // giro +90°: proa (+Z del modelo) → +X; centrado en el origen y con el eje de las salas a media altura
      m.position.set(-ce.z*ax[2],1.4-ce.y*ax[1],ce.x*ax[0]); m.frustumCulled=false; outer.add(m); hull=m; mats.push(m.material); }catch(e){ console.warn('casco no disponible',e); } hullLoading=false; };
  const setView=async v=>{ state.view=v; if(v==='out')await loadHull(); inner.visible=v==='in'; outer.visible=v==='out'; };
  const layout={spawn:A.spawn,forge:{x:9999,z:0},beacon:{x:7,z:0}}, e=new THREE.Vector3();
  return {colliders:[],root,sun:{castShadow:false,position:new THREE.Vector3(),target:{position:new THREE.Vector3()}},field:A.F,layout,addIsland(){},setIsland(){},fpv:true,state,togglePerson(){ state.person=state.person==='fp'?'tp':'fp'; },toggleView(){ return setView(state.view==='in'?'out':'in'); },
    // cámara: primera persona a 1,7 m (interior) u órbita alrededor del casco (exterior)
    camera(cam,P,I){ P.wrap.visible=state.view==='in'&&state.person==='tp'; if(state.view==='in'&&state.person==='fp'){ const cp=Math.cos(I.pitch); cam.position.set(P.pos.x,P.pos.y+EYE,P.pos.z); const f=I.fwd; cam.lookAt(P.pos.x+f.x*cp,P.pos.y+EYE-Math.sin(I.pitch),P.pos.z+f.z*cp); }
      else if(state.view==='in'){ /* tercera persona: detrás del jugador, acercándose si hay pared */ const f=I.fwd, cp=Math.cos(I.pitch), sp=Math.sin(I.pitch), ty=P.pos.y+1.5; let t=3.4; for(;t>.4;t-=.2){ if(A.F.inside(P.pos.x-f.x*cp*t,P.pos.z-f.z*cp*t))break; } const y=Math.min(CH-.2,Math.max(P.pos.y+.4,ty+sp*t)); cam.position.set(P.pos.x-f.x*cp*t,y,P.pos.z-f.z*cp*t); cam.lookAt(P.pos.x,ty,P.pos.z); }
      else { const cp=Math.cos(Math.max(0,I.pitch)), d=40; cam.position.set(Math.sin(I.yaw)*cp*d,1.4+Math.sin(Math.max(.05,I.pitch))*d,Math.cos(I.yaw)*cp*d); cam.lookAt(0,1.4,0); } },
    dispose(){ setField(null); const keep=new Set([...Object.values(A.P).map(d=>d.geo),HULL?.geo]); root.traverse(o=>{ if(o.geometry&&!keep.has(o.geometry))o.geometry.dispose(); }); mats.forEach(m=>{ m.map=null; m.emissiveMap=null; m.dispose(); }); scene.remove(root); scene.background=null; },
    update(t,pp){ stars.position.copy(pp); const dt=Math.min(.1,t-(this._t||t)); this._t=t; FM.uniforms.t.value=t; for(const a of ANIM){ const near=Math.hypot(pp.x-a.cx,pp.z-a.cz)<2.1&&Math.abs(pp.y)<2.5; a.o+=Math.sign((near?1:0)-a.o)*Math.min(Math.abs((near?1:0)-a.o),dt*2.2); const e=a.o*a.o*(3-2*a.o); a.lf.position.x=e*(a.w+.15); } } };
}
/* casco de la nave como objeto suelto (aterrizaje en las zonas): grupo con la base en y=0, centrado en XZ, proa +Z; k = escala (el interior de la nave usa 22) */
export async function hullMesh(k){ const d=await readHull(); d.geo.computeBoundingBox(); const bb=d.geo.boundingBox, ax=[d.S[0]*k,d.S[1]*k,d.S[2]*k], ce=bb.getCenter(new THREE.Vector3()), m=new THREE.Mesh(d.geo,new THREE.MeshToonMaterial({map:d.tex,gradientMap:toonRamp([.34,.62,.86,1]),emissive:0xffffff,emissiveMap:d.tex,emissiveIntensity:.18}));
  m.scale.set(...ax); m.position.set(-ce.x*ax[0],-bb.min.y*ax[1],-ce.z*ax[2]); m.frustumCulled=false; m.castShadow=true; const gr=new THREE.Group(); gr.add(m); return {gr,len:(bb.max.z-bb.min.z)*ax[2],wid:(bb.max.x-bb.min.x)*ax[0]}; }
let HULL=null; async function readHull(){ if(HULL)return HULL; const r=await fetch(url('casco.glb')); if(!r.ok)throw new Error('casco '+r.status); const {acc,pr,T,S,image}=readGlb(await r.arrayBuffer());
  const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(acc(pr.attributes.POSITION),3)); geo.setAttribute('normal',new THREE.BufferAttribute(acc(pr.attributes.NORMAL),3)); geo.setAttribute('uv',new THREE.BufferAttribute(acc(pr.attributes.TEXCOORD_0),2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1));
  const tex=new THREE.Texture(await image()); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; return HULL={geo,tex,S,T}; }
