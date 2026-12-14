import * as THREE from '../vendor/three.module.min.js';
import {H, collide} from './world.js?v=4';
import {rng, ARENA, CAMPS} from './data.js?v=4';
import {NODES, gather, jobDone, BPM} from './crafting.js?v=4';
// Forja (base del jugador) + nodos de recolección en el mundo + sistema de interacción (E / botón táctil).
export const FORGE={x:7,z:2};
export class Station {
  constructor(g){ this.g=g; this.nodes=[]; this.near=null;
    const grp=new THREE.Group(); grp.position.set(FORGE.x,H(FORGE.x,FORGE.z),FORGE.z); const m=(geo,c,y,e)=>{ const o=new THREE.Mesh(geo,new THREE.MeshLambertMaterial({color:c,emissive:e||0})); o.position.y=y; o.castShadow=true; grp.add(o); return o; };
    m(new THREE.BoxGeometry(2.2,.9,1.2),0x4a4658,.45); m(new THREE.BoxGeometry(1.4,.35,.9),0x6a6678,1.05); m(new THREE.CylinderGeometry(.9,1.1,.6,8),0x3a2a22,.3).position.x=-2.4;
    this.fire=m(new THREE.OctahedronGeometry(.45),0xff7a30,.85,0xff5a10); this.fire.position.x=-2.4; for(const s of[-1,1]){ const p=m(new THREE.BoxGeometry(.25,2.6,.25),0x5a3a28,1.3); p.position.set(s*1.3,1.3,-.9); }
    m(new THREE.BoxGeometry(2.8,.2,.5),0x5a3a28,2.6).position.z=-.9; g.scene.add(grp); g.world.colliders.push({x:FORGE.x,z:FORGE.z,r:1.4},{x:FORGE.x-2.4,z:FORGE.z,r:1});
    const R=rng(99), types=Object.keys(NODES), geos={mena:new THREE.DodecahedronGeometry(.7),cristal:new THREE.OctahedronGeometry(.7),hongo:new THREE.ConeGeometry(.6,1,6)};
    let tries=0; while(this.nodes.length<28&&tries++<500){ const a=R()*6.28,r=14+R()*72,x=Math.cos(a)*r,z=Math.sin(a)*r; if(Math.hypot(x-ARENA.x,z-ARENA.z)<ARENA.r+5)continue; if(CAMPS.some(c=>Math.hypot(x-c.x,z-c.z)<7))continue; if(g.world.colliders.some(c=>Math.hypot(x-c.x,z-c.z)<c.r+1.8))continue;
      const t=types[Math.floor(R()*3)], mesh=new THREE.Mesh(geos[t],new THREE.MeshBasicMaterial({color:NODES[t].color})); mesh.position.set(x,H(x,z)+.7,z); mesh.scale.y=1.4; g.scene.add(mesh); this.nodes.push({type:t,x,z,mesh,cd:0}); } }
  interact(){ const g=this.g,n=this.near; if(!n||g.menu||!g.started||g.player.dead)return; if(n.kind==='forge'){ g.toggleCraft(true); } else { gather(g,n.node.type); n.node.cd=90; n.node.mesh.visible=false; g.fx.burst({x:n.node.x,y:n.node.mesh.position.y,z:n.node.z},NODES[n.node.type].color,18,5,4,.6); } }
  update(dt){ const g=this.g,P=g.player; let best=null,bd=1e9; const df=Math.hypot(P.pos.x-FORGE.x,P.pos.z-FORGE.z); if(df<6){ best={kind:'forge',label:'Forja'}; bd=df; }
    for(const n of this.nodes){ if(n.cd>0){ n.cd-=dt; if(n.cd<=0)n.mesh.visible=true; continue; } n.mesh.rotation.y+=dt; const d=Math.hypot(P.pos.x-n.x,P.pos.z-n.z); if(d<3.2&&d<bd){ bd=d; best={kind:'node',node:n,label:'Recolectar: '+NODES[n.type].n}; } }
    this.near=P.dead?null:best; const pr=document.getElementById('prompt'), ta=document.getElementById('tAct'); const show=!!this.near&&!g.menu;
    pr.style.display=show?'block':'none'; if(show){ pr.textContent=(g.input.touch?'':'[E] ')+this.near.label; } if(ta)ta.style.display=show&&g.input.touch?'block':'none';
    this.fire.scale.setScalar(1+Math.sin(g.time*9)*.15); if(Math.random()<.2)g.fx.burst({x:FORGE.x-2.4,y:H(FORGE.x,FORGE.z)+1.2,z:FORGE.z},0xff7a30,1,1,3,.6);
    for(const j of P.save.jobs){ if(!j.n&&jobDone(j)){ j.n=1; g.ui.msg('FABRICACIÓN LISTA'); g.ui.float(P.pos,'✓ '+BPM[j.bp].n+' (reclámalo en la Forja)','xp',2.8); } } }
}
