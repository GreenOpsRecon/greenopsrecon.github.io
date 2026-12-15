import * as THREE from '../vendor/three.module.min.js';
import {buildHumanoid, pose, newAnim} from './actors.js?v=12';
import {collide, H} from './world.js?v=12';
import {dealToEnemy, enemiesIn, nearestEnemy} from './combat.js?v=12';
import {ELEMENTS, angDiff, clamp} from './data.js?v=12';
// Invocaciones (esqueletos, diablillos, lobo) y trampas. Las invocaciones son temporales y atacan al enemigo más cercano.
const KINDS={
  skeleton:{speed:6.8,range:2.3,rate:1,el:'shadow',mk:()=>buildHumanoid({color:0xd8d4c0,accent:0x70ff90,hair:0xd8d4c0,skin:0xe8e4d0,weapon:'sword',scale:.85,cape:false})},
  imp:{speed:6,range:11,rate:1.3,el:'fire',ranged:true,mk:()=>buildHumanoid({color:0xb02a2a,accent:0xffa030,hair:0x400a0a,skin:0xd04a3a,weapon:'club',scale:.7,horns:true,cape:false})},
  wolf:{speed:10,range:2.2,rate:.8,el:'physical',bleed:true,mk:wolf},
};
function wolf(){ const mats=[],T=c=>{const m=new THREE.MeshToonMaterial({color:c});mats.push(m);return m;}; const root=new THREE.Group(), body=new THREE.Group(); root.add(body);
  const g=(geo,c,x,y,z)=>{const m=new THREE.Mesh(geo,T(c));m.position.set(x,y,z);m.castShadow=true;body.add(m);return m;};
  g(new THREE.BoxGeometry(.55,.5,1.1),0x8a8a96,0,.8,0); g(new THREE.BoxGeometry(.42,.4,.5),0x9a9aa6,0,.95,.75); g(new THREE.ConeGeometry(.1,.25,4),0x6a6a76,.12,1.25,.8); g(new THREE.ConeGeometry(.1,.25,4),0x6a6a76,-.12,1.25,.8); g(new THREE.BoxGeometry(.12,.12,.5),0x8a8a96,0,.95,-.75).rotation.x=-.5;
  const legs=[[-.2,.5],[.2,.5],[-.2,-.5],[.2,-.5]].map(([x,z])=>{const l=new THREE.Group();l.position.set(x,.55,z);const m=new THREE.Mesh(new THREE.BoxGeometry(.14,.55,.14).translate(0,-.27,0),T(0x6a6a76));m.castShadow=true;l.add(m);body.add(l);return l;});
  return {root,mats,rig:{body,torso:body,head:body,legL:legs[0],legR:legs[1],armL:legs[2],armR:legs[3],wp:new THREE.Group(),cape:null,core:{}}}; }
export class Allies {
  constructor(g){ this.g=g; this.list=[]; this.traps=[]; }
  spawn(kind,n,dur,mult){ const g=this.g,P=g.player,K=KINDS[kind];
    for(let i=0;i<n;i++){ const h=K.mk(), a=Math.random()*6.28; g.scene.add(h.root); h.root.position.set(P.pos.x+Math.cos(a)*2.5,0,P.pos.z+Math.sin(a)*2.5);
      const al={kind,K,h,pos:h.root.position,anim:newAnim(h),life:dur,cd:Math.random()*.5,mult,facing:0,rad:.5}; al.pos.y=H(al.pos.x,al.pos.z);
      g.fx.ring(al.pos,ELEMENTS[K.el].color,2,.5); g.fx.burst({x:al.pos.x,y:al.pos.y+1,z:al.pos.z},ELEMENTS[K.el].color,16,4,4,.6); this.list.push(al); }
    while(this.list.length>10) this.remove(this.list.shift()); }
  remove(a){ this.g.scene.remove(a.h.root); this.g.fx.burst({x:a.pos.x,y:a.pos.y+1,z:a.pos.z},ELEMENTS[a.K.el].color,10,3,3,.5); }
  addTrap(x,z,mult,r,life,el){ const g=this.g; const m=new THREE.Mesh(new THREE.RingGeometry(.5,.8,6).rotateX(-Math.PI/2),new THREE.MeshBasicMaterial({color:ELEMENTS[el].color,transparent:true,opacity:.9,side:THREE.DoubleSide}));
    m.position.set(x,H(x,z)+.1,z); g.scene.add(m); this.traps.push({x,z,mult,r,life,el,m,t:0}); }
  update(dt){ const g=this.g,P=g.player;
    for(let i=this.list.length-1;i>=0;i--){ const a=this.list[i]; a.life-=dt; a.cd-=dt; if(a.life<=0||P.dead){ this.remove(a); this.list.splice(i,1); continue; }
      let tgt=null,bd=24; enemiesIn(g,e=>{ const d=Math.hypot(e.pos.x-a.pos.x,e.pos.z-a.pos.z); if(d<bd&&Math.hypot(e.pos.x-P.pos.x,e.pos.z-P.pos.z)<26){bd=d;tgt=e;} });
      let dx,dz,d,sp=0; a.anim.atk=a.anim.atk&&a.anim.atk.t<a.anim.atk.dur?a.anim.atk:null; if(a.anim.atk)a.anim.atk.t+=dt;
      if(tgt){ dx=tgt.pos.x-a.pos.x;dz=tgt.pos.z-a.pos.z;d=Math.hypot(dx,dz); const want=a.K.range*(a.K.ranged?.85:.8)+tgt.rad;
        if(d>want){ sp=a.K.speed; a.pos.x+=dx/d*sp*dt; a.pos.z+=dz/d*sp*dt; } else if(a.K.ranged&&d<want*.5){ sp=a.K.speed; a.pos.x-=dx/d*sp*dt; a.pos.z-=dz/d*sp*dt; }
        a.facing+=clamp(angDiff(a.facing,Math.atan2(dx,dz)),-10*dt,10*dt);
        if(d<a.K.range+tgt.rad+.4&&a.cd<=0){ a.cd=a.K.rate; a.anim.atk={t:0,dur:.35,hitAt:.5,kind:a.K.ranged?'shoot':'swing',side:1};
          if(a.K.ranged){ const f={x:dx/d,z:dz/d}; g.projectiles.add({x:a.pos.x,y:a.pos.y+1,z:a.pos.z,dx:f.x,dz:f.z,speed:18,mult:a.mult*(1+P.mods.summonDmg),element:a.K.el,from:'player',ally:true,r:.6,life:1,size:1}); a.facing=Math.atan2(f.x,f.z); }
          else g.later(.15,()=>{ if(tgt.dead)return; dealToEnemy(g,tgt,{mult:a.mult*(1+P.mods.summonDmg),element:a.K.el,ally:true,bleed:a.K.bleed,kb:{x:dx/d,z:dz/d,f:3}}); }); } }
      else { dx=P.pos.x-a.pos.x;dz=P.pos.z-a.pos.z;d=Math.hypot(dx,dz); if(d>4){ sp=a.K.speed*(d>12?1.6:1); a.pos.x+=dx/d*sp*dt; a.pos.z+=dz/d*sp*dt; a.facing+=clamp(angDiff(a.facing,Math.atan2(dx,dz)),-10*dt,10*dt); } }
      for(const o of this.list){ if(o===a)continue; const ox=a.pos.x-o.pos.x,oz=a.pos.z-o.pos.z,od=Math.hypot(ox,oz); if(od<.9&&od>1e-3){a.pos.x+=ox/od*.03;a.pos.z+=oz/od*.03;} }
      collide(g.world,a.pos,a.rad); a.h.root.rotation.y=a.facing; a.anim.walk=Math.min(1,sp/6); pose(a.anim,dt); }
    for(let i=this.traps.length-1;i>=0;i--){ const t=this.traps[i]; t.life-=dt; t.t+=dt; t.m.rotation.y=t.t*2; let trig=false; enemiesIn(g,e=>{ if(Math.hypot(e.pos.x-t.x,e.pos.z-t.z)<2.2+e.rad)trig=true; });
      if(trig||t.life<=0){ if(trig){ g.fx.ring({x:t.x,z:t.z},ELEMENTS[t.el].color,t.r,.4); g.fx.burst({x:t.x,y:H(t.x,t.z)+.5,z:t.z},ELEMENTS[t.el].color,30,t.r*1.5,5,.6); g.fx.shake=Math.max(g.fx.shake,.35);
          enemiesIn(g,e=>{ if(Math.hypot(e.pos.x-t.x,e.pos.z-t.z)<t.r+e.rad) dealToEnemy(g,e,{mult:t.mult,element:t.el,noUlt:true,stun:.6}); }); }
        g.scene.remove(t.m); this.traps.splice(i,1); } } }
  clear(){ for(const a of this.list)this.g.scene.remove(a.h.root); this.list.length=0; for(const t of this.traps)this.g.scene.remove(t.m); this.traps.length=0; }
}
