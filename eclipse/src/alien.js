import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=52';
/* Aliens GLB riggeados con tools/aliens/rigalien.py (Blender): huesos hips/spine/chest/neck/head, up_/fo_/hand_ (L/R), thigh_/shin_/foot_, + cola (tail), alas (wingKL/R n) y capas (capeK*).
   Animación PROCEDURAL por estilo: cada hueso recibe un delta de rotación en ejes del personaje (+Z frente, +Y arriba, L = +X); los miembros se apuntan por dirección (arco desde la dirección de reposo). */
const NAMES=['creature','humanoid','winged','entity','deity'], D={}; let loading=null;
const gm=new THREE.DataTexture(new Uint8Array([105,165,222,255]),4,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const V=(x,y,z)=>new THREE.Vector3(x,y,z), Q=()=>new THREE.Quaternion(), AX=V(1,0,0), AY=V(0,1,0), AZ=V(0,0,1), QI=Q();
const qa=(ax,a)=>Q().setFromAxisAngle(ax,a), arc=(a,b)=>Q().setFromUnitVectors(a,b), ez=x=>x*x*(3-2*x), lp=(a,b,t)=>a+(b-a)*t;
async function parse(name){ const r=await fetch(new URL(`../assets/aliens/${name}.glb?v=52`,import.meta.url)); const R=readGlb(await r.arrayBuffer()), {js,acc}=R, pr=js.meshes[0].primitives[0], A=pr.attributes;
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(acc(A.POSITION),3)); g.setAttribute('normal',new THREE.BufferAttribute(acc(A.NORMAL),3)); g.setAttribute('uv',new THREE.BufferAttribute(acc(A.TEXCOORD_0),2));
  g.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1)); g.setAttribute('skinIndex',new THREE.BufferAttribute(Uint16Array.from(acc(A.JOINTS_0)),4)); g.setAttribute('skinWeight',new THREE.BufferAttribute(acc(A.WEIGHTS_0),4));
  const sk=js.skins[0], ibm=acc(sk.inverseBindMatrices), bmp=await R.image(), tex=new THREE.Texture(bmp); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=4; tex.needsUpdate=true;
  const ids=new Set(sk.joints), par={}; js.nodes.forEach((n,i)=>(n.children||[]).forEach(c=>par[c]=i));
  /* pose de reposo en mundo (jerarquía temporal) */
  const tmp=js.nodes.map(n=>{ const o=new THREE.Object3D(); if(n.translation)o.position.fromArray(n.translation); if(n.rotation)o.quaternion.fromArray(n.rotation); if(n.scale)o.scale.fromArray(n.scale); return o; });
  js.nodes.forEach((n,i)=>(n.children||[]).forEach(c=>tmp[i].add(tmp[c]))); const top=js.scenes[0].nodes; const hold=new THREE.Group(); top.forEach(i=>hold.add(tmp[i])); hold.updateMatrixWorld(true);
  const rest={}, order=[]; const visit=i=>{ const n=js.nodes[i]; if(ids.has(i)){ const p=new THREE.Vector3(), q=new THREE.Quaternion(); tmp[i].matrixWorld.decompose(p,q,new THREE.Vector3()); const pn=par[i]!=null&&ids.has(par[i])?js.nodes[par[i]].name:null; rest[n.name]={p,q,par:pn,lq:tmp[i].quaternion.clone(),kids:[]}; order.push(n.name); } (n.children||[]).forEach(visit); }; top.forEach(visit);
  for(const n of order){ const p=rest[n].par; if(p)rest[p].kids.push(n); }
  const dir=(a,b)=>rest[b].p.clone().sub(rest[a].p).normalize(); const rd={}; for(const n of order){ const k=rest[n].kids; if(k.length){ const pick=k.find(x=>/^(spine|chest|neck|head)$/.test(x))||k.find(x=>x.startsWith('fo_')||x.startsWith('shin_')||x.startsWith('hand_')||x.startsWith('foot_')||/\d$/.test(x))||k[0]; rd[n]=dir(n,pick); } }
  for(const n of order)if(!rd[n])rd[n]=rd[rest[n].par]?.clone()||AY.clone();
  D[name]={g,tex,js,ibm,joints:sk.joints,rest,order,rd,mn:-1,H:2,mesh:js.nodes.findIndex(n=>n.mesh!=null)}; }
export function loadAliens(){ return loading||(loading=Promise.all(NAMES.map(parse)).catch(e=>{ console.warn('aliens GLB no disponibles',e); loading=null; for(const k in D)delete D[k]; })); }
export const aliensReady=()=>NAMES.every(n=>D[n]);
/* ---- estilos: [ln,tw,hy,hz,kn,hd, As,Ao,Ae, Bs,Bo,Be]  (A = brazo activo, B = otro; s=elevación frontal, o=apertura, e=codo) ---- */
const K=['ln','tw','hy','hz','kn','hd','As','Ao','Ae','Bs','Bo','Be'];
const ST={
 creature:{ao:.42,ae:.3,stride:.42,knee:.5,sway:.14,bob:.05,asw:.5,lean:.12,hover:0,rate:1,
  swing:[[-.35,-.3,.04,0,0,-.25, 2.9,.3,.5, 2.9,.3,.5],[.7,.2,-.08,.1,.4,.3, .6,.2,.2, .6,.2,.2]],
  punch:[[-.1,-.7,0,0,0,0, -.6,.5,1.2, .5,.5,1],[.4,.5,0,.12,.2,.1, 1.5,.1,.1, .2,.5,.9]], stab:'punch',
  slam:[[-.5,0,.1,0,0,-.4, 3,.35,.4, 3,.35,.4],[.95,0,-.15,.06,.7,.4, .3,.2,.1, .3,.2,.1]],
  cast:[[-.3,0,0,0,0,-.5, 2,1.2,.4, 2,1.2,.4],[.2,0,-.03,0,.2,.2, 1,.3,2, 1,.3,2]], shoot:'cast', spin:[[.2,-.9,0,0,.3,0, 1.5,1.4,.2, 1.5,1.4,.2],[.2,.4,0,0,.3,0, 1.5,1.4,.2, 1.5,1.4,.2]]},
 humanoid:{ao:.5,ae:.9,stride:.62,knee:.8,sway:.2,bob:.04,asw:.8,lean:.3,crouch:.25,hover:0,rate:1.3,
  swing:[[.1,-.8,-.03,0,.3,0, -.4,.9,.9, .6,.4,1],[.5,.9,-.06,.1,.3,.1, 1.7,1.4,.2, .2,.5,1.2]],
  punch:[[.1,-.5,-.05,-.04,.5,.1, -.5,.5,1.4, .4,.7,1.1],[.7,.2,-.1,.2,.6,.2, 1.6,.1,.1, .3,.6,1]], stab:'punch',
  slam:[[-.3,0,.15,0,.2,-.3, 2.6,.9,.7, 2.6,.9,.7],[.9,0,-.2,.1,.9,.3, .4,.7,.2, .4,.7,.2]],
  cast:[[-.4,0,0,0,.2,-.6, 1,1.5,.6, 1,1.5,.6],[.3,0,0,.04,.3,.2, 1.5,.5,.3, 1.5,.5,.3]], shoot:'cast', spin:[[.3,-1,0,0,.4,0, 1.2,1.4,.5, 1.2,1.4,.5],[.3,.3,0,0,.4,0, 1.2,1.4,.5, 1.2,1.4,.5]], tail:1},
 winged:{ao:.15,ae:.5,stride:.2,knee:.25,sway:.08,bob:.03,asw:.25,lean:.12,hover:.35,rate:1,wings:1,
  swing:[[-.2,-.4,0,0,.2,0, 2.5,.5,.4, 2.5,.5,.4],[1.1,.3,-.2,.3,.6,.2, .8,.3,.2, .8,.3,.2]], punch:'swing', stab:'swing',
  slam:[[-.6,0,.2,0,.2,-.4, 3,.4,.3, 3,.4,.3],[1.2,0,-.3,.2,.3,.4, .3,.2,.1, .3,.2,.1]],
  cast:[[-.3,0,.05,-.05,.1,-.3, 1.6,1.2,.8, 1.6,1.2,.8],[.15,0,0,.06,.1,.1, 1.5,.4,.05, 1.5,.4,.05]], shoot:'cast', spin:[[.2,-.8,0,0,.2,0, 1.3,1.3,.2, 1.3,1.3,.2],[.2,.4,0,0,.2,0, 1.3,1.3,.2, 1.3,1.3,.2]]},
 entity:{ao:.22,ae:.5,stride:.38,knee:.45,sway:.1,bob:.03,asw:.4,lean:.1,hover:0,rate:.85,capes:1,
  swing:[[-.2,-.9,0,0,.1,-.1, .5,1.5,.2, 1.2,1,.5],[.4,.9,-.03,.08,.2,.1, .5,1.5,.1, .4,.6,.6]], punch:'swing',
  stab:[[-.1,-.4,0,-.03,.2,0, -.3,.4,1.3, .3,.6,1],[.6,.2,-.05,.16,.4,.1, 1.6,.1,.1, .3,.5,.8]],
  slam:[[-.45,0,.08,0,0,-.5, 3,.5,.3, 3,.5,.3],[.8,0,-.12,.05,.5,.4, .3,.3,.1, .3,.3,.1]],
  cast:[[-.25,0,.04,0,0,-.55, 1.2,1.5,.3, 1.2,1.5,.3],[-.1,0,.06,0,0,-.35, 1.57,1.45,.05, 1.57,1.45,.05]], shoot:'cast', spin:[[.1,-.8,0,0,.2,0, 1.5,1.5,.1, 1.5,1.5,.1],[.1,.3,0,0,.2,0, 1.5,1.5,.1, 1.5,1.5,.1]]}};
ST.deity={...ST.entity,rate:1.15,stride:.5,lean:.18,ao:.25};
export function buildAlien(name,size=2.3,tint=0xffffff){ const d=D[name], st=ST[name], js=d.js;
  const nodes=js.nodes.map((n,i)=>{ const o=d.joints.includes(i)?new THREE.Bone():new THREE.Object3D(); o.name=n.name||('n'+i); if(n.translation)o.position.fromArray(n.translation); if(n.rotation)o.quaternion.fromArray(n.rotation); if(n.scale)o.scale.fromArray(n.scale); return o; });
  js.nodes.forEach((n,i)=>(n.children||[]).forEach(c=>nodes[i].add(nodes[c]))); const holder=new THREE.Group(); js.scenes[0].nodes.forEach(i=>holder.add(nodes[i]));
  const m=new THREE.MeshToonMaterial({map:d.tex,gradientMap:gm,color:tint,emissive:0x2a2a2a,emissiveMap:d.tex}); m.userData.em=0x2a2a2a; m.userData.ei=1;
  const mesh=new THREE.SkinnedMesh(d.g,m); mesh.castShadow=true; mesh.frustumCulled=false; holder.add(mesh); holder.updateMatrixWorld(true);
  const bones=d.joints.map(i=>nodes[i]), B={}; bones.forEach(b=>B[b.name]=b);
  mesh.bind(new THREE.Skeleton(bones,Array.from(d.ibm).reduce((a,v,i)=>{ (a[i>>4]??=new THREE.Matrix4()).elements[i&15]=v; return a; },[])),mesh.matrixWorld);
  const root=new THREE.Group(), body=new THREE.Group(); root.add(body); body.add(holder); body.scale.setScalar(size/2); body.position.y=size/2; const dummy=()=>new THREE.Object3D();
  const rig={body:dummy(),torso:dummy(),head:dummy(),legL:dummy(),legR:dummy(),armL:dummy(),armR:dummy(),wp:dummy(),cape:null,core:null,dec:[],bones:B};
  const S={t:Math.random()*20,ph0:Math.random()*6.28,pose:new Array(12).fill(0),k:null,rd:d.rd}; rig.pose2=(a,dt)=>drive(name,d,st,S,B,a,dt||0);
  return {root,mats:[m],weapon:'none',mW:null,glb:true,alien:name,rig,height:2}; }
/* ---- animación ---- */
function drive(name,d,st,S,B,a,dt){ S.t+=dt*st.rate; const t=S.t, w=a.walk||0, ph=a.phase, rest=d.rest, rd=d.rd, P=S.pose, cos=Math.cos, sin=Math.sin;
  /* pose base (locomoción + respiración) */
  const side=a.atk&&(a.atk.side||1)<0?-1:1, br=sin(t*2.2), sw=sin(ph), cw=cos(ph), base=new Array(12).fill(0), sg=side>0?1:-1;
  base[0]=w*st.lean+br*.015+(st.crouch||0)*.4; base[1]=sw*st.sway*w*.5; base[2]=-Math.abs(cw)*st.bob*w+br*.01-(st.crouch||0)*.1; base[4]=(st.crouch||0)+w*.1; base[5]=-br*.03;
  base[6]=sg*sw*st.asw*w+br*.03; base[9]=-sg*sw*st.asw*w-br*.03; base[7]=base[10]=st.ao; base[8]=base[11]=st.ae+w*.3;
  /* reposo vivo: mira alrededor, se estira de vez en cuando; rugido al detectarte (a.alert) */
  const rl=Math.max(0,1-w*4), fx=Math.max(0,sin(t*.7+S.ph0)*2-1.2)*rl; base[1]+=sin(t*.55+S.ph0)*.3*rl; base[5]+=sin(t*.9+S.ph0)*.1*rl-fx*.1; base[6]+=fx*1.1; base[9]+=fx*1.1; base[8]+=fx*.4; base[11]+=fx*.4;
  if(a.alert>0){ const q=Math.min(1,a.alert/.75), r=Math.sin(q*Math.PI); base[0]-=.35*r; base[5]-=.5*r; base[6]+=2.2*r; base[9]+=2.2*r; base[7]=base[10]=.6; base[8]=base[11]=.5; }
  let pose=base; let spin=0, extra=0;
  const k=a.atk; if(k&&!a.stun){ const p=Math.min(1,k.t/k.dur), h=k.hitAt||.4; let tb=st[k.kind]; if(typeof tb==='string')tb=st[tb]; if(!Array.isArray(tb))tb=st.swing;
    let W=tb[0], Sx=tb[1]; const sd=k.side||1; const mir=x=>{ if(sd>0)return x; const y=x.slice(); y[1]=-y[1]; return y; }; W=mir(W); Sx=mir(Sx);
    /* A = brazo activo = derecho (R) si side>0: se intercambia al aplicar */
    const mix=(A,Bv,f)=>A.map((v,i)=>lp(v,Bv[i],f)); const strikeEnd=h+(1-h)*.3;
    if(p<h)pose=mix(base,W,ez(p/h)); else if(p<strikeEnd)pose=mix(W,Sx,ez((p-h)/(strikeEnd-h))); else pose=mix(Sx,base,ez((p-strikeEnd)/(1-strikeEnd)));
    if(k.kind==='spin')spin=(p<h?0:Math.min(1,(p-h)/(1-h)))*Math.PI*2*sd; extra=p<h?p/h:1-(p-h)/(1-h); S.atkK=k.kind; S.extra=Math.max(0,extra); }
  else S.extra=Math.max(0,(S.extra||0)-dt*3);
  if(a.hurtT>0){ pose=pose.slice(); pose[0]-=a.hurtT*1.4; pose[5]-=a.hurtT; } if(a.stun){ pose=pose.slice(); pose[0]=-.25; pose[5]=.3+sin(t*9)*.15; }
  /* deltas en mundo por hueso */
  const Dw={}; const set=(n,q)=>{ if(B[n])Dw[n]=q; };
  const [ln,tw,hy,hz,kn,hd]=pose, Lq=(x,y)=>qa(AY,y).multiply(qa(AX,x));
  const hips=Lq(ln*.25,tw*.4+spin); Dw.hips=hips; const sp=Lq(ln*.3,tw*.3).multiply(hips); Dw.spine=sp; const ch=Lq(ln*.3,tw*.3).multiply(sp); Dw.chest=ch; const nk=qa(AX,hd*.4).multiply(ch); Dw.neck=nk; Dw.head=qa(AX,hd*.6).multiply(nk);
  const dirOf=(vec,qq)=>vec.applyQuaternion(qq);
  for(const [sn,s,o] of [['L',1,0],['R',-1,3]]){ /* brazos: campos A/B -> L/R según quién ataca */
    const idx=(s>0)===(side<0)?6:9; const sa=pose[idx], oa=pose[idx+1], ea=pose[idx+2];
    const u=V(s*sin(oa),-cos(oa),0).applyAxisAngle(AX,-sa), fo=u.clone().applyAxisAngle(AX,-ea); const uw=dirOf(u,ch), fw=dirOf(fo,ch);
    if(B['up_'+sn]){ Dw['up_'+sn]=arc(rd['up_'+sn],uw); Dw['fo_'+sn]=arc(rd['fo_'+sn],fw); Dw['hand_'+sn]=Dw['fo_'+sn].clone(); }
    const lo=Math.atan2(Math.abs(rd['thigh_'+sn].x),-rd['thigh_'+sn].y); const phs=sn==='L'?ph:ph+Math.PI, ls=sin(phs)*st.stride*w, kb=Math.max(0,cos(phs))*st.knee*w+kn;
    const hv=st.hover?1:0; const lsx=hv?.25+sin(t*2)*.08:ls, kbx=hv?.5+sin(t*2+1)*.1:kb;
    const th=V(s*sin(lo),-cos(lo),0).applyAxisAngle(AX,-lsx-kn*.5), sh=th.clone().applyAxisAngle(AX,kbx+kn*.5); Dw['thigh_'+sn]=arc(rd['thigh_'+sn],dirOf(th,hips)); Dw['shin_'+sn]=arc(rd['shin_'+sn],dirOf(sh,hips)); Dw['foot_'+sn]=hv?qa(AX,.5):QI.clone(); }
  /* alas */
  if(st.wings){ const act=!!k&&(a.atk.kind==='cast'||a.atk.kind==='shoot'); const fl=(S.fl=(S.fl||0)+dt*(7+w*5+(S.extra||0)*8)); const amp=.45+.25*(S.extra||0)+w*.2;
    for(const s of[1,-1]){ const sn=s>0?'L':'R'; for(let kk=0;kk<3;kk++){ let prev=ch; for(let i=1;i<=5;i++){ const nm=`wing${kk}${sn}${i}`; if(!B[nm])break; const lag=i*.5, f=sin(fl-lag)*amp*(kk?0.6:1)*(i===1?1:.55)+(kk?.1:.25)*(i===1?1:.2), fold=(S.extra||0)*(kk?0:.2)+(w>.1?.15:0); const q=qa(AZ,s*f).multiply(qa(AY,s*fold)); prev=Dw[nm]=q.multiply(prev); } } } }
  /* cola */
  if(st.tail){ const sp2=(S.atkK==='stab'||S.atkK==='swing'||S.atkK==='spin')?S.extra:0; let prev=hips; for(let i=1;i<=8;i++){ const nm='tail'+i; if(!B[nm])break; const q=qa(AY,sin(t*2.6-i*.7)*(.1+w*.12+sp2*.5)*(1+i*.1)+sp2*.12*i*(S.tailDir||1)).multiply(qa(AX,cos(t*2.1-i*.6)*.05)); prev=Dw[nm]=q.multiply(prev); } }
  /* capas */
  if(st.capes){ for(const nm of Object.keys(B)){ const mm=/^cape(\d)([LRC])(\d)$/.exec(nm); if(!mm)continue; const i=+mm[3]; const par=B[nm].parent.name; const q=qa(AX,(.06+w*.3+Math.sin(t*1.7-i*.8+ +mm[1])*.05*i)*(i===1?.8:1)); Dw[nm]=q.multiply(Dw[par]||ch); } }
  /* aplicar: q' = Wp^-1 · (Dw[p]^-1 Dw[b]) · Wp · qrest */
  const D0={}; for(const n of d.order){ const r=rest[n], b=B[n]; const dp=r.par?(D0[r.par]):QI; let db=Dw[n]; if(!db)db=dp; D0[n]=db; const dl=dp.clone().invert().multiply(db); const Wp=r.par?rest[r.par].q:QI; b.quaternion.copy(Wp.clone().invert().multiply(dl).multiply(Wp).multiply(r.lq)); }
  /* traslación de caderas */
  const hb=B.hips, r0=rest.hips; hb.position.set(r0.p.x,r0.p.y+hy+(st.hover?st.hover+sin(t*2)*.05:0),r0.p.z+hz); }
