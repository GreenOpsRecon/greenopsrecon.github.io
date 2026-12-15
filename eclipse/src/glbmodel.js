import * as THREE from '../vendor/three.module.min.js';
import {gm} from './actors.js?v=9';
// Modelo glTF del Nigromante (assets/necromancer.glb): sin esqueleto ni normales de origen → AUTO-RIG:
// cada malla se asigna por nombre/posición a un hueso (Object3D pivote) y se fusiona por hueso (base + brillo + contorno).
// Interfaz idéntica a buildHumanoid: {root,mats,weapon,mW,rig}. Si la carga falla el juego usa el modelo procedural.
let GEO=null; const outM=new THREE.MeshBasicMaterial({color:0x120c1c,side:THREE.BackSide});
export const glbReady=()=>!!GEO;
// hueso:[padre,pivote en espacio del modelo]  (el orden importa: padres antes que hijos)
const J={ torso:['body',[0,0,0]], head:['torso',[0,1.62,0]], hairB:['head',[0,2.02,-.1]],
  armL:['torso',[-.36,1.5,0]], foreL:['armL',[-.4,1.2,.02]], armR:['torso',[.36,1.5,0]], foreR:['armR',[.4,1.2,.02]], wp:['foreR',[.44,.9,.1]],
  cape:['torso',[0,1.58,-.17]], capeL:['cape',[-.22,1.55,-.17]], capeR:['cape',[.22,1.55,-.17]],
  hips:['body',[0,1,0]], tabard:['hips',[0,.98,.12]], panelL:['hips',[-.24,.96,0]], panelR:['hips',[.24,.96,0]],
  legL:['body',[-.13,.9,0]], shinL:['legL',[-.14,.5,0]], footL:['shinL',[-.15,.12,0]], legR:['body',[.13,.9,0]], shinR:['legR',[.14,.5,0]], footR:['shinR',[.15,.12,0]]};
const ADJ={cape:[0,0,-.17],capeL:[0,0,-.19],capeR:[0,0,-.19],tabard:[0,0,.12],vertebra:[0,0,-.1]};
const GR={wp:[.574,.664,.12]}, SC={wp:1.3}; // guadaña: se agarra por el mango (GR) y se agranda (SC) // separa piezas que el blockout dejó dentro del cuerpo
const sideOf=x=>x<0?'L':'R';
function boneFor(n,cx,cz){ const s=sideOf(cx);
  if(/scythe/.test(n))return 'wp'; if(/torn cyan cape lining/.test(n))return 'cape'+s; if(/cape/.test(n))return 'cape';
  if(/tabard/.test(n))return 'tabard'; if(/side coat/.test(n))return 'panel'+s;
  if(/hair lock [567]/.test(n))return 'hairB'; if(/hair|bang|head|face|eye|nose|skull/.test(n))return 'head';
  if(/pelvis|belt|hip cyan/.test(n))return 'hips';
  if(/thigh/.test(n))return 'leg'+s; if(/knee|shin|greave/.test(n))return 'shin'+s; if(/boot/.test(n))return 'foot'+s;
  if(/shoulder|pauldron|upper arm/.test(n))return 'arm'+s; if(/forearm|glove|finger/.test(n))return 'fore'+s;
  return 'torso'; }
function parse(buf){ const dv=new DataView(buf), jl=dv.getUint32(12,true), js=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,20,jl))), bin=20+jl+8;
  const CT={5126:Float32Array,5123:Uint16Array,5125:Uint32Array,5121:Uint8Array}, NC={SCALAR:1,VEC2:2,VEC3:3,VEC4:4};
  const acc=i=>{ const a=js.accessors[i], bv=js.bufferViews[a.bufferView], T=CT[a.componentType], n=NC[a.type], o=bin+(bv.byteOffset||0)+(a.byteOffset||0); return {d:new T(buf.slice(o,o+a.count*n*T.BYTES_PER_ELEMENT)),n,k:a.normalized?1/255:1}; };
  const items={}, c=new THREE.Color();
  for(const nd of js.nodes){ if(nd.mesh===undefined)continue; const pr=js.meshes[nd.mesh].primitives[0], P=acc(pr.attributes.POSITION), C=acc(pr.attributes.COLOR_0), I=acc(pr.indices).d, nv=P.d.length/3;
    let cx=0,cz=0; for(let i=0;i<nv;i++){cx+=P.d[i*3];cz+=P.d[i*3+2];} cx/=nv; cz/=nv;
    const b=boneFor(nd.name,cx,cz), adj=ADJ[b]||(/vertebra/.test(nd.name)?ADJ.vertebra:[0,0,0]);
    c.setRGB(C.d[0]*C.k,C.d[1]*C.k,C.d[2]*C.k,THREE.SRGBColorSpace); const glow=(C.d[0]<60&&C.d[1]>120&&C.d[2]>110);
    (items[b]||(items[b]=[])).push({pos:P.d,idx:I,adj,rgb:[c.r,c.g,c.b],glow,lining:C.d[1]<150}); }
  GEO={}; const T=.013;
  for(const b in items){ const pv=GR[b]||J[b][1], sc=SC[b]||1; const base={p:[],n:[],c:[]},glow={p:[],n:[],c:[]},out=[];
    for(const it of items[b]){ const tri=it.idx.length, pos=new Float32Array(tri*3), fn=new Float32Array(tri*3);
      for(let t=0;t<tri;t++){ for(let k=0;k<3;k++){ const v=it.idx[t]*3; pos[t*3+k]=(it.pos[v+k]+it.adj[k]-pv[k])*sc; } }
      const wp=pos; for(let t=0;t<tri;t+=3){ const a=t*3,b2=a+3,c2=a+6; const ux=wp[b2]-wp[a],uy=wp[b2+1]-wp[a+1],uz=wp[b2+2]-wp[a+2],vx=wp[c2]-wp[a],vy=wp[c2+1]-wp[a+1],vz=wp[c2+2]-wp[a+2];
        let nx=uy*vz-uz*vy,ny=uz*vx-ux*vz,nz=ux*vy-uy*vx; const l=Math.hypot(nx,ny,nz)||1; nx/=l;ny/=l;nz/=l; for(let k=0;k<3;k++){fn[a+k*3]=nx;fn[a+k*3+1]=ny;fn[a+k*3+2]=nz;} }
      const grp=new Map(); for(let i=0;i<tri;i++){ const k=Math.round(pos[i*3]*2000)+','+Math.round(pos[i*3+1]*2000)+','+Math.round(pos[i*3+2]*2000); let g=grp.get(k); if(!g)grp.set(k,g=[]); g.push(i); }
      const nor=new Float32Array(tri*3), sm=new Float32Array(tri*3), cos=Math.cos(.7);
      for(const g of grp.values()){ let sx=0,sy=0,sz=0; for(const i of g){sx+=fn[i*3];sy+=fn[i*3+1];sz+=fn[i*3+2];} const sl=Math.hypot(sx,sy,sz)||1;
        for(const i of g){ sm[i*3]=sx/sl;sm[i*3+1]=sy/sl;sm[i*3+2]=sz/sl; let nx=0,ny=0,nz=0; for(const j of g){ if(fn[i*3]*fn[j*3]+fn[i*3+1]*fn[j*3+1]+fn[i*3+2]*fn[j*3+2]>cos){nx+=fn[j*3];ny+=fn[j*3+1];nz+=fn[j*3+2];} } const l=Math.hypot(nx,ny,nz)||1; nor[i*3]=nx/l;nor[i*3+1]=ny/l;nor[i*3+2]=nz/l; } }
      const tg=it.glow?glow:base, rgb=it.glow?(it.lining?[.55,.55,.55]:[1,1,1]):it.rgb;
      for(let i=0;i<tri;i++){ tg.p.push(pos[i*3],pos[i*3+1],pos[i*3+2]); tg.n.push(nor[i*3],nor[i*3+1],nor[i*3+2]); tg.c.push(rgb[0],rgb[1],rgb[2]); out.push(pos[i*3]+sm[i*3]*T/sc,pos[i*3+1]+sm[i*3+1]*T/sc,pos[i*3+2]+sm[i*3+2]*T/sc); } }
    const mk=o=>{ if(!o.p.length)return null; const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(o.p,3)); g.setAttribute('normal',new THREE.Float32BufferAttribute(o.n,3)); g.setAttribute('color',new THREE.Float32BufferAttribute(o.c,3)); g.computeBoundingSphere(); return g; };
    const og=new THREE.BufferGeometry(); og.setAttribute('position',new THREE.Float32BufferAttribute(out,3)); og.computeBoundingSphere();
    GEO[b]={base:mk(base),glow:mk(glow),out:og}; }
}
export async function loadNecro(){ try{ const r=await fetch(new URL('../assets/necromancer.glb',import.meta.url)); if(!r.ok)throw new Error(r.status); parse(await r.arrayBuffer()); }catch(e){ console.warn('GLB nigromante no disponible; modelo procedural',e); GEO=null; } }
export function buildNecro({accent=0x3ff0d8}={}){
  const mats=[], root=new THREE.Group(), body=new THREE.Group(); root.add(body);
  const mB=new THREE.MeshToonMaterial({color:0xffffff,vertexColors:true,gradientMap:gm}), mG=new THREE.MeshToonMaterial({color:accent,vertexColors:true,gradientMap:gm,emissive:accent,emissiveIntensity:.9}); mB.emissive.setHex(0x17151a); mats.push(mB,mG);
  const B={body}, W={body:[0,0,0]};
  for(const n in J){ const [p,pv]=J[n], g=new THREE.Group(); g.position.set(pv[0]-W[p][0],pv[1]-W[p][1],pv[2]-W[p][2]); W[n]=pv; B[p].add(g); B[n]=g;
    const e=GEO[n]; if(!e)continue; for(const [k,m] of [['base',mB],['glow',mG]]){ if(!e[k])continue; const me=new THREE.Mesh(e[k],m); me.castShadow=true; g.add(me); } g.add(new THREE.Mesh(e.out,outM)); }
  const rig={body,torso:B.torso,head:B.head,legL:B.legL,legR:B.legR,armL:B.armL,armR:B.armR,wp:B.wp,cape:null,core:null,dec:[],bones:B};
  const E=new THREE.Euler(), Q=new THREE.Quaternion(), q0=new THREE.Quaternion().setFromEuler(new THREE.Euler(0,YAW,2.737,'YXZ'));
  rig.pose2=(a)=>poseNecro(a,rig,B,q0,E,Q,mG);
  B.wp.quaternion.copy(q0);
  return {root,mats,weapon:'scythe',mW:null,glb:true,rig};
}
const YAW=Math.PI/2, ez=x=>x*x*(3-2*x);
// Animaciones del Nigromante (capa sobre pose() genérico, que ya mueve piernas/brazos/torso): rodillas, codos, tela, pelo, guadaña y brillo.
function poseNecro(a,r,B,q0,E,Q,mG){
  const ph=a.phase, w=a.walk, run=Math.max(0,(w-.55)/.45), k=a.atk, sw=Math.sin(ph)*w*.9, cs=Math.cos(ph), idle=w<.08&&!k&&!a.stun;
  const kn=(c)=>(.1+Math.max(0,c)*(.75+.5*run))*w;
  let kL=kn(-cs), kR=kn(cs), eL=-(.22+.5*w+.3*run), eR=eL, wx=0, wy=0, wz=0, glow=.9+Math.sin(ph*.4)*.08, env=0, st=0;
  B.torso.rotation.y+=Math.sin(ph)*.13*w; B.head.rotation.y-=Math.sin(ph)*.1*w; r.body.rotation.x+=run*.08;
  eR-=.25; wx=.12; wz=-.1;                                        // la guadaña se sostiene al frente
  if(k){ const p=Math.min(1,k.t/k.dur), h=k.hitAt, rec=p<h?0:ez(Math.max(0,(p-h-(1-h)*.45)/((1-h)*.55)));
    env=p<h?ez(p/h):1-rec; st=p<h?0:ez(Math.min(1,(p-h)/Math.max(.05,(1-h)*.45)))*(1-rec);
    if(k.kind==='cast'){            // conjurar: mano libre al frente, la guadaña apunta al objetivo
      r.armL.rotation.x=-1.65*env; r.armL.rotation.z=-.18*env; eL=-.5*env; r.armR.rotation.x=-.55*env; wx=.12+.55*env; wy=.15*env; r.head.rotation.x=.08*env; r.body.position.y-=.05*env; glow=.9+1.6*env; }
    else if(k.kind==='slam'){       // siega: guadaña sobre la cabeza (preparación) y tajo descendente (golpe + recuperación)
      const u=p<h?ez(p/h):1, s=p<h?0:ez(Math.min(1,(p-h)/Math.max(.05,(1-h)*.45))), q=p<h?1:1-rec;
      r.armR.rotation.x=(p<h?-2.9*u:-2.9+3.3*s)*q; eR=-.7*(1-s)*u*q; r.armL.rotation.x=(-1.1*u+1.6*s)*q;
      r.torso.rotation.y=(-.55*u+1.25*s)*q; wx=(-.9*u+2.3*s)*q+.12*(1-q); kL=.2*u*q+.45*st; kR=.15*u*q;
      r.legL.rotation.x=-.55*st; r.legR.rotation.x=.45*st; r.body.position.y-=.1*st; glow=.9+2.2*(p<h?u*.6:q); }
    else { wx=.12+Math.max(0,-r.armR.rotation.x)*.25; }
  }
  if(a.charging){ r.armR.rotation.x=-2.4; eR=-.3; wx=-.5; glow=1.7+Math.sin(ph*6)*.5; }
  if(a.dodge){ r.legL.rotation.x=-1.1; r.legR.rotation.x=-.8; kL=1.7; kR=1.5; r.armL.rotation.x=-1.2; r.armR.rotation.x=-1.0; eL=-1.2; eR=-1.2; wx=.3; B.cape.rotation.x=1; }
  if(a.hurtT>0){ r.head.rotation.x=-.4*Math.min(1,a.hurtT*3); r.armL.rotation.z=-.5*a.hurtT; }
  B.shinL.rotation.x=kL; B.shinR.rotation.x=kR; B.foreL.rotation.x=eL; B.foreR.rotation.x=eR;
  B.footL.rotation.x=-(r.legL.rotation.x+kL)*.55; B.footR.rotation.x=-(r.legR.rotation.x+kR)*.55;
  if(idle){ r.body.position.x=Math.sin(ph*.3)*.008; r.head.rotation.x+=Math.sin(ph*.4)*.03; r.head.rotation.y+=Math.sin(ph*.23)*.08; }
  const f=w+(a.dodge?1:0)+(k?.3:0), sp=Math.sin(ph*.7);                  // tela y pelo
  if(!a.dodge)B.cape.rotation.x=.05+w*.6+sp*.05+Math.sin(ph*2)*.06*w+run*.1;
  B.capeL.rotation.set(Math.sin(ph*1.7+2)*.1*(.3+f),0,-(.04+.12*f)+Math.sin(ph*1.1)*.05*(.3+f)); B.capeR.rotation.set(Math.sin(ph*1.5)*.1*(.3+f),0,.04+.12*f+Math.sin(ph*1.3+1)*.05*(.3+f));
  B.tabard.rotation.x=-.08-.3*Math.abs(Math.sin(ph))*w-Math.sin(ph*2)*.04*w; B.panelL.rotation.set(sw*.25,0,-(.05+.2*w+Math.sin(ph*2)*.05*w)); B.panelR.rotation.set(-sw*.25,0,.05+.2*w+Math.sin(ph*2)*.05*w);
  B.hairB.rotation.x=.1+w*.55+Math.sin(ph*1.4)*.08+(k?.2:0);
  // wx = inclinación deseada de la guadaña respecto al mundo (se compensa el brazo)
  E.set(wx-r.armR.rotation.x-eR,wy,wz); Q.setFromEuler(E); B.wp.quaternion.copy(Q).multiply(q0);
  if(!(a.flash>0)&&!a.tint)mG.emissiveIntensity=glow;
}
