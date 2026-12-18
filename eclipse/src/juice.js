import * as THREE from '../vendor/three.module.min.js';
import {clone} from '../vendor/SkeletonUtils.js';
/* Sensación de movimiento: afterimages del héroe (esquiva, deslizamiento, carrera, habilidades), patada de FOV,
   cámara cinematográfica orbital (ultimate, fases y muerte de jefe) y cámara lenta. */
const ease=x=>x*x*(3-2*x), wp=new THREE.Vector3(), wq=new THREE.Quaternion(), ws=new THREE.Vector3(), tg=new THREE.Vector3();
export class Juice{
  constructor(g){ this.g=g; this.gh=[]; this.gt=0; this.fov=0; this.cine=null; this.ts=1; this.slowT=0; }
  ghost(color,op=.5,life=.32){ const g=this.g, P=g.player, root=P.model?.root; if(!root||!P.wrap.visible)return; if(this.gh.length>=(g.input.touch?3:6)){ this.kill(this.gh.shift()); }
    const c=clone(root), m=new THREE.MeshBasicMaterial({color,transparent:true,opacity:op,blending:THREE.AdditiveBlending,depthWrite:false});
    c.traverse(o=>{ if(o.isMesh||o.isSkinnedMesh){ o.material=m; o.castShadow=false; o.frustumCulled=false; } });
    root.updateWorldMatrix(true,false); root.matrixWorld.decompose(wp,wq,ws); c.position.copy(wp); c.quaternion.copy(wq); c.scale.copy(ws); c.matrixAutoUpdate=true; g.scene.add(c); this.gh.push({c,m,t:0,life,op}); }
  kill(o){ this.g.scene.remove(o.c); o.m.dispose(); }
  /* cámara cinematográfica: get() devuelve la posición a seguir; ang=barrido (rad) */
  cinema(get,{dur=1.2,dist=8,h=1.6,ang=1.2,a0=.5,fov=10,ts=1,tsT=0}={}){ this.cine={get,t:0,dur,dist,h,ang,a0,fov}; if(ts<1){ this.ts=ts; this.slowT=tsT||dur; } }
  update(dt){ const g=this.g, P=g.player, sp=Math.hypot(P.vel.x,P.vel.z), st=P.state, big=st==='dodge'||st==='slide'||(P.fm&&P.fm.t>0)||(st==='cast'&&P.anim.atk?.skw);
    this.gt-=dt;
    if(g.mode==='open'&&!P.dead&&this.gt<=0){ if(st==='dodge'){ this.ghost(0x6fe0ff,.55,.3); this.gt=.045; } else if(st==='slide'){ this.ghost(0xbfe8ff,.4,.3); this.gt=.07; } else if(st==='cast'&&P.anim.atk?.skw){ this.ghost(0xc07bff,.45,.36); this.gt=.08; } else if(P.fm&&P.fm.t>0){ this.ghost(0x8fd8ff,.4,.28); this.gt=.06; } else if(sp>P.stats.speed*1.4){ this.ghost(0x3ff0d8,.22,.26); this.gt=.1; } }
    for(let i=this.gh.length-1;i>=0;i--){ const o=this.gh[i]; o.t+=dt; const k=o.t/o.life; if(k>=1){ this.kill(o); this.gh.splice(i,1); } else o.m.opacity=o.op*(1-k)*(1-k); }
    const cam=g.camera, base=g.mode==='hub'?72:58; let tf=0; if(g.mode==='open'){ tf=st==='dodge'?9:st==='slide'?7:(P.fm&&P.fm.t>0)?8:sp>P.stats.speed*1.4?5:0; }
    if(this.cine){ const c=this.cine; c.t+=dt; tf+=c.fov*Math.sin(Math.min(1,c.t/c.dur)*Math.PI); if(c.t>=c.dur)this.cine=null; }
    this.fov+=(tf-this.fov)*Math.min(1,dt*7); if(g.mode!=='hub'||this.fov>.05){ const f=base+this.fov; if(Math.abs(cam.fov-f)>.02){ cam.fov=f; cam.updateProjectionMatrix(); } }
    if(this.slowT>0){ this.slowT-=g.rawDt||dt; if(this.slowT<=0)this.ts=1; } else if(this.ts<1)this.ts=1; }
  /* se llama tras la cámara normal: sustituye posición/mirada mientras dura la escena */
  applyCam(cam){ const c=this.cine; if(!c)return; const k=c.t/c.dur, e=ease(Math.min(1,k*1.4))*(1-ease(Math.max(0,(k-.75)/.25))*.0); c.get(tg); const a=c.a0+c.ang*k+(this.g.player.facing||0), d=c.dist*(1.15-.25*ease(k));
    const x=tg.x+Math.sin(a)*d, z=tg.z+Math.cos(a)*d, y=tg.y+c.h+k*.6, w=ease(Math.min(1,k*5))*(1-ease(Math.max(0,(k-.8)/.2))); cam.position.lerp(tg.clone().setX(x).setY(y).setZ(z),Math.max(.02,w)); cam.lookAt(tg.x,tg.y+c.h*.55,tg.z); }
}
