import * as THREE from '../vendor/three.module.min.js';
import {clone} from '../vendor/SkeletonUtils.js';
import {H} from './world.js?v=51';
/* Sensación de movimiento: afterimages del héroe (esquiva, deslizamiento, carrera, habilidades), patada de FOV,
   cámara cinematográfica orbital (ultimate, fases y muerte de jefe) y cámara lenta. */
const ease=x=>x*x*(3-2*x), wp=new THREE.Vector3(), wq=new THREE.Quaternion(), ws=new THREE.Vector3(), tg=new THREE.Vector3();
export class Juice{
  constructor(g){ this.g=g; this.gh=[]; this.pool=[]; this.gt=0; this.fov=0; this.cine=null; this.ts=1; this.slowT=0; }
  /* afterimages con POOL: se clona el héroe una sola vez por hueco (máx. 6 / 3 en táctil / 2 si el fotograma va lento) y se reutiliza copiando la pose de los huesos; material propio por hueco (sin alloc ni dispose por imagen) */
  ghost(color,op=.5,life=.32){ const g=this.g, P=g.player, root=P.model?.root; if(!root||!P.wrap.visible)return;
    if(this.sr!==root){ for(const o of [...this.gh,...this.pool])this.free(o); this.gh=[]; this.pool=[]; this.sr=root; this.src=[]; root.traverse(o=>this.src.push(o)); }
    const cap=Math.min(g.input.touch?3:6,(g.rawDt||0)>.034?2:9); while(this.gh.length>=cap)this.release(this.gh.shift());
    let o=this.pool.pop(); if(!o){ const c=clone(root), m=new THREE.MeshBasicMaterial({color,transparent:true,opacity:op,blending:THREE.AdditiveBlending,depthWrite:false}), nodes=[]; c.traverse(n=>{ nodes.push(n); if(n.isMesh||n.isSkinnedMesh){ n.material=m; n.castShadow=false; n.frustumCulled=false; if(n.userData.ink)n.visible=false; } }); o={c,m,nodes}; }
    const s=this.src, n=o.nodes; for(let i=0;i<n.length;i++){ n[i].position.copy(s[i].position); n[i].quaternion.copy(s[i].quaternion); n[i].scale.copy(s[i].scale); }
    root.updateWorldMatrix(true,false); root.matrixWorld.decompose(wp,wq,ws); o.c.position.copy(wp); o.c.quaternion.copy(wq); o.c.scale.copy(ws); o.m.color.setHex(color); o.col=color; o.m.opacity=op; o.t=0; o.life=life; o.op=op; g.scene.add(o.c); this.gh.push(o); }
  release(o){ this.g.scene.remove(o.c); this.pool.push(o); }
  free(o){ this.g.scene.remove(o.c); o.m.dispose(); }
  /* cámara cinematográfica: get() devuelve la posición a seguir; ang=barrido (rad) */
  cinema(get,{dur=1.2,dist=8,h=1.6,ang=1.2,a0=.5,fov=10,ts=1,tsT=0}={}){ this.cine={get,t:0,dur,dist,h,ang,a0,fov}; if(ts<1){ this.ts=ts; this.slowT=tsT||dur; } }
  update(dt){ const g=this.g, P=g.player, sp=Math.hypot(P.vel.x,P.vel.z), st=P.state, big=st==='dodge'||st==='slide'||(P.fm&&P.fm.t>0)||(st==='cast'&&P.anim.atk?.skw);
    this.gt-=dt;
    if(g.mode==='open'&&!P.dead&&this.gt<=0){ if(st==='dodge'){ this.ghost(0x6fe0ff,.55,.3); this.gt=.045; } else if(st==='slide'){ this.ghost(0xbfe8ff,.4,.3); this.gt=.07; } else if(st==='cast'&&P.anim.atk?.skw){ this.ghost(0xc07bff,.45,.36); this.gt=.08; } else if(P.fm&&P.fm.t>0){ this.ghost(0x8fd8ff,.4,.28); this.gt=.06; } else if(sp>P.stats.speed*1.4){ this.ghost(0x3ff0d8,.22,.26); this.gt=.1; } }
    for(let i=this.gh.length-1;i>=0;i--){ const o=this.gh[i]; o.t+=dt; const k=o.t/o.life; if(k>=1){ this.release(o); this.gh.splice(i,1); } else { o.m.opacity=o.op*(1-k)*(1-k); if(k>.35)o.m.color.setHex(o.col).lerp(VIO,(k-.35)*.9); } }
    const cam=g.camera, base=g.mode==='hub'?72:58; let tf=0; if(g.mode==='open'){ tf=st==='dodge'?9:st==='slide'?7:(P.fm&&P.fm.t>0)?8:sp>P.stats.speed*1.4?5:0; }
    if(this.cine){ const c=this.cine; c.t+=dt; tf+=c.fov*Math.sin(Math.min(1,c.t/c.dur)*Math.PI); if(c.t>=c.dur)this.cine=null; }
    if(!this.sl){ const d=document.createElement('div'); d.id='spl'; document.body.appendChild(d); this.sl=d; this.slo=0; }
    this.slo+=(Math.min(1,tf/9)*(g.mode==='open'&&!g.menu?1:0)-this.slo)*Math.min(1,dt*9); this.sl.style.opacity=this.slo<.02?0:this.slo.toFixed(2);   /* líneas de velocidad anime */
    this.fov+=(tf-this.fov)*Math.min(1,dt*7); if(g.mode!=='hub'||this.fov>.05){ const f=base+this.fov; if(Math.abs(cam.fov-f)>.02){ cam.fov=f; cam.updateProjectionMatrix(); } }
    if(this.slowT>0){ this.slowT-=g.rawDt||dt; if(this.slowT<=0)this.ts=1; } else if(this.ts<1)this.ts=1; }
  /* se llama tras la cámara normal: sustituye posición/mirada mientras dura la escena. Elige el ángulo de órbita libre de enemigos, árboles/rocas y suelo (nunca atraviesa personajes ni escenario) */
  clear(x,y,z,rad){ const g=this.g; if(y<H(x,z)+1.2)return false; const ux=tg.x-x,uz=tg.z-z,ul=ux*ux+uz*uz||1; for(const e of g.enemies){ if(e.dead)continue; const dx=e.pos.x-x,dz=e.pos.z-z; if(dx*dx+dz*dz<(rad+1.4+Math.max((e.rad||.5)*1.6,(e.h||2)*.8))**2&&y<e.pos.y+(e.h||2)+.8)return false; const t=Math.max(0,Math.min(1,(dx*ux+dz*uz)/ul)); if(t<.85&&(dx-ux*t)**2+(dz-uz*t)**2<(1.1+(e.rad||.5))**2&&Math.hypot(e.pos.x-tg.x,e.pos.z-tg.z)>1.6)return false; } for(const c of g.world.colliders||[]){ const dx=c.x-x,dz=c.z-z; if(dx*dx+dz*dz<(c.r+.9)**2&&y<H(c.x,c.z)+9)return false; } return true; }
  /* anti-oclusión de la cámara de seguimiento: fracción t (0.25-1) del segmento objetivo→cámara libre de enemigos y colisionadores */
  pull(tx,ty,tz,cx,cy,cz){ const g=this.g, ux=cx-tx,uz=cz-tz,ul=ux*ux+uz*uz; if(ul<1e-4)return 1; let t=1;
    const hit=(px,pz,r,ytop)=>{ const dx=px-tx,dz=pz-tz, q=(dx*ux+dz*uz)/ul; if(q<=.05||q>=1.05)return; if(dx*dx+dz*dz<(r+.3)**2)return; const ex=dx-ux*q,ez=dz-uz*q; if(ex*ex+ez*ez<r*r&&ty+(cy-ty)*q<ytop)t=Math.min(t,Math.max(.25,q-(r+.5)/Math.sqrt(ul))); };
    for(const e of g.enemies){ if(!e.dead)hit(e.pos.x,e.pos.z,(e.rad||.5)+.6,e.pos.y+(e.h||2)+.5); }
    for(const c of g.world.colliders||[]){ if(c.r>=.5)hit(c.x,c.z,c.r+.5,H(c.x,c.z)+9); }
    return t; }
  /* enemigos muy cerca de la lente: se desvanecen (opacidad) y desaparecen a <.9 m */
  lens(cam){ for(const e of this.g.enemies){ const A=e.anim; if(!A||!A.mats||!e.root)continue; const d=Math.hypot(e.pos.x-cam.position.x,e.pos.y+(e.h||2)*.5-cam.position.y,e.pos.z-cam.position.z)-(e.rad||.5), o=d>3?1:Math.max(0,(d-.9)/2.1);
    if(o>=1){ if(e._fd){ e._fd=0; e.root.visible=true; e.root.traverse(n=>{ if(n.userData.ink)n.visible=true; }); for(const m of A.mats)if(!m.userData.shared){ m.opacity=1; m.transparent=!!m.userData.tr0; } } continue; }
    e._fd=1; e.root.visible=o>0; e.root.traverse(n=>{ if(n.userData.ink)n.visible=o>.97; }); for(const m of A.mats){ if(m.userData.shared)continue; if(m.userData.tr0===undefined)m.userData.tr0=m.transparent?1:0; m.transparent=true; m.opacity=o; } } }
  applyCam(cam){ const c=this.cine; if(!c)return; const k=c.t/c.dur; c.get(tg); const a=c.a0+c.ang*k+(this.g.player.facing||0), w=ease(Math.min(1,k*5))*(1-ease(Math.max(0,(k-.8)/.2)));
    let best=null; for(const o of OFF){ for(const m of [1,.7]){ const d=c.dist*(1.15-.25*ease(k))*m, x=tg.x+Math.sin(a+o)*d, z=tg.z+Math.cos(a+o)*d, y=Math.max(tg.y+c.h+k*.6,H(x,z)+2); if(this.clear(x,y,z,1.4)){ best=[o,x,y,z]; break; } } if(best)break; }
    if(!best){ best=[c.off||0,tg.x,tg.y+c.dist*.8,tg.z]; }   /* sin hueco: vista cenital */
    c.off=(c.off===undefined?best[0]:c.off+(best[0]-c.off)*.25); if(Math.abs(best[0]-c.off)>.01&&best[0]!==0&&c.off!==best[0]){ /* suaviza el cambio de ángulo */ const d=c.dist*(1.15-.25*ease(k)), x=tg.x+Math.sin(a+c.off)*d, z=tg.z+Math.cos(a+c.off)*d, y=Math.max(tg.y+c.h+k*.6,H(x,z)+2); if(this.clear(x,y,z,1.4))best=[c.off,x,y,z]; }
    _p.set(best[1],best[2],best[3]); cam.position.lerp(_p,Math.max(.03,w)); cam.lookAt(tg.x,tg.y+c.h*.35,tg.z); }
}
const VIO=new THREE.Color(0xc07bff), OFF=[0,.45,-.45,.9,-.9,1.4,-1.4,2,-2,2.7,-2.7,3.14], _p=new THREE.Vector3();
