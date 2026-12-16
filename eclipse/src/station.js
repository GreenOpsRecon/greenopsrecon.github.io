import * as THREE from '../vendor/three.module.min.js';
import {H, collide} from './world.js?v=19';
import {rng, ARENA, CAMPS} from './data.js?v=19';
import {NODES, gather, jobDone, BPM} from './crafting.js?v=19';
import {ZONES} from './zones.js?v=19';
// Forja (base del jugador) + nodos de recolección en el mundo + sistema de interacción (E / botón táctil).
export const FORGE={x:7,z:2};
export class Station {
  // o:{forge,nodes,chests,inst}. Todo cuelga de this.grp (se libera al viajar).
  constructor(g,region=0,o={}){ this.g=g; this.region=region; this.nodes=[]; this.chests=[]; this.near=null; const grp=this.grp=new THREE.Group(); g.scene.add(grp); const inst=!!o.inst;
    const m=(geo,c,y,e)=>{ const o=new THREE.Mesh(geo,new THREE.MeshLambertMaterial({color:c,emissive:e||0})); o.position.y=y; o.castShadow=true; grp.add(o); return o; };
    if(o.forge!==false){ m(new THREE.BoxGeometry(2.2,.9,1.2),0x4a4658,.45).position.set(FORGE.x,H(FORGE.x,FORGE.z)+.45,FORGE.z); m(new THREE.BoxGeometry(1.4,.35,.9),0x6a6678,1.05).position.set(FORGE.x,H(FORGE.x,FORGE.z)+1.05,FORGE.z);
      const fy=H(FORGE.x,FORGE.z); m(new THREE.CylinderGeometry(.9,1.1,.6,8),0x3a2a22,.3).position.set(FORGE.x-2.4,fy+.3,FORGE.z);
      this.fire=m(new THREE.OctahedronGeometry(.45),0xff7a30,.85,0xff5a10); this.fire.position.set(FORGE.x-2.4,fy+.85,FORGE.z); for(const s of[-1,1]){ const p=m(new THREE.BoxGeometry(.25,2.6,.25),0x5a3a28,1.3); p.position.set(FORGE.x+s*1.3,fy+1.3,FORGE.z-.9); }
      m(new THREE.BoxGeometry(2.8,.2,.5),0x5a3a28,2.6).position.set(FORGE.x,fy+2.6,FORGE.z-.9); g.world.colliders.push({x:FORGE.x,z:FORGE.z,r:1.4},{x:FORGE.x-2.4,z:FORGE.z,r:1}); }
    const R=rng(99+region*7), types=region?['n'+region+'a','n'+region+'b']:Object.keys(NODES), geos={mena:new THREE.DodecahedronGeometry(.7),cristal:new THREE.OctahedronGeometry(.7),hongo:new THREE.ConeGeometry(.6,1,6)}, gd=new THREE.DodecahedronGeometry(.7), go=new THREE.OctahedronGeometry(.7);
    const place=(n,fn,minR,spanR,list)=>{ if(list){ list.slice(0,n).forEach((p,i)=>fn(p.x,p.z,i)); return; } let tries=0,k=0; while(k<n&&tries++<800){ const a=R()*6.28,r=minR+R()*spanR,x=Math.cos(a)*r,z=Math.sin(a)*r; if(!inst){ if(Math.hypot(x-ARENA.x,z-ARENA.z)<ARENA.r+5)continue; if(CAMPS.some(c=>Math.hypot(x-c.x,z-c.z)<7))continue; } if(g.world.colliders.some(c=>Math.hypot(x-c.x,z-c.z)<c.r+1.8))continue; fn(x,z,k++); } };
    place(o.nodes??28,(x,z,i)=>{ const t=types[Math.floor(R()*types.length)]; const geo=geos[t]||(i%2?go:gd), mesh=new THREE.Mesh(geo,new THREE.MeshBasicMaterial({color:NODES[t].color})); mesh.position.set(x,H(x,z)+.7,z); mesh.scale.y=1.4; grp.add(mesh); this.nodes.push({type:t,x,z,mesh,cd:0}); },inst?8:14,inst?30:72,o.layout?.nodes);
    place(o.chests??(inst?0:3),(x,z,i)=>{ const mesh=new THREE.Mesh(new THREE.BoxGeometry(1.2,.8,.8),new THREE.MeshLambertMaterial({color:0xd8a030,emissive:0x6a4000})); mesh.position.set(x,H(x,z)+.4,z); grp.add(mesh); this.chests.push({id:(o.layout?'z'+g.sz+'_':region+'_')+i,x,z,mesh}); },20,66,o.layout?.chests);
    if(!inst){ /* el portal queda junto al puente, no en su eje */ const G0=o.layout?.gate||{x:-10,z:-6}, bb=g.world.field?.br?.find(b=>b.from===g.sz), G=bb?{x:bb.ax-bb.dz*3.8-bb.dx*2,z:bb.az+bb.dx*3.8-bb.dz*2}:G0, ring=(x,z,c,lab,fn,hide)=>{ const y=H(x,z), pm=new THREE.MeshBasicMaterial({color:c}), a=new THREE.Mesh(new THREE.TorusGeometry(2.4,.22,8,28),pm), b=new THREE.Mesh(new THREE.CircleGeometry(2.1,24),new THREE.MeshBasicMaterial({color:c,transparent:true,opacity:.28,side:THREE.DoubleSide,depthWrite:false}));
        a.position.set(x,y+2.7,z); b.position.copy(a.position); a.castShadow=false; grp.add(a,b); if(!hide)g.world.colliders.push({x,z,r:1.2}); (this.portals=this.portals||[]).push({x,z,a,b,lab,fn,hide}); };
      ring(G.x,G.z,0xb04aff,()=>{ const L=g.ladder(), a=g.player.save.asc||0; return a>L?'Portal: viajar a la siguiente zona':g.bossDown(L)?'Portal de Ascensión: enfrentar a tu reflejo':'Portal de Ascensión (cerrado: derrota al jefe)'; },()=>g.gateUse(),()=>g.ladder()<3&&(g.player.save.asc||0)>g.ladder());
      if(o.layout&&g.region===0){ const D=o.layout.dungeon; ring(D.x,D.z,0xff8a3a,()=>'Mazmorra: '+ZONES[g.sz].dungeon,()=>g.startActivity('mazmorra',0)); } }
  }
  dispose(){ this.grp.traverse(o=>{ o.geometry?.dispose(); const m=o.material; if(m)[].concat(m).forEach(x=>x.dispose()); }); this.g.scene.remove(this.grp); }
  chestReady(c){ const t=this.g.player.save.chestT; return !t||!t[c.id]||Date.now()-t[c.id]>6e5; }
  interact(){ const g=this.g,n=this.near; if(!n||g.menu||!g.started||g.player.dead)return;
    if(n.kind==='forge'){ g.toggleCraft(true); } else if(n.kind==='map'){ g.toggleMap(true); } else if(n.kind==='act'){ n.fn(); }
    else if(n.kind==='chest'){ const P=g.player; (P.save.chestT=P.save.chestT||{})[n.c.id]=Date.now(); g.reward(this.region,'chest'); P.persist(); g.fx.burst({x:n.c.x,y:n.c.mesh.position.y+.6,z:n.c.z},0xffd36a,26,6,4,.7); g.quest?.emit('chest',this.region); }
    else { gather(g,n.node.type); n.node.cd=o_cd(g); n.node.mesh.visible=false; g.fx.burst({x:n.node.x,y:n.node.mesh.position.y,z:n.node.z},NODES[n.node.type].color,18,5,4,.6); g.quest?.emit('gather',this.region); g.activity?.onGather?.(n.node); } }
  update(dt){ const g=this.g,P=g.player; let best=null,bd=1e9; const near=(x,z,r,v)=>{ const d=Math.hypot(P.pos.x-x,P.pos.z-z); if(d<r&&d<bd){ bd=d; best=v; } };
    if(this.fire)near(FORGE.x,FORGE.z,6,{kind:'forge',label:'Forja'});
    const bc=g.world.layout?.beacon||{x:0,z:-4}; if(!g.activity)near(bc.x,bc.z,4,{kind:'map',label:'Mapa del mundo · Viajar y actividades'});
    for(const p of this.portals||[]){ const hd=p.hide?.(); p.a.visible=p.b.visible=!hd; if(hd)continue; p.a.rotation.z+=dt*.8; p.b.scale.setScalar(1+Math.sin(g.time*2)*.04); near(p.x,p.z,4.2,{kind:'act',label:p.lab(),fn:p.fn}); }
    for(const p of g.activity?.points||[]) if(!p.done)near(p.x,p.z,3.4,{kind:'act',label:p.label,fn:p.fn});
    for(const c of this.chests){ const r=this.chestReady(c); c.mesh.visible=r; if(r){ c.mesh.rotation.y+=dt; near(c.x,c.z,3,{kind:'chest',c,label:'Abrir cofre'}); } }
    for(const n of this.nodes){ if(n.cd>0){ n.cd-=dt; if(n.cd<=0)n.mesh.visible=true; continue; } n.mesh.rotation.y+=dt; near(n.x,n.z,3.2,{kind:'node',node:n,label:'Recolectar: '+NODES[n.type].n}); }
    this.near=P.dead?null:best; const pr=document.getElementById('prompt'), ta=document.getElementById('tAct'); const show=!!this.near&&!g.menu;
    pr.style.display=show?'block':'none'; if(show){ pr.textContent=(g.input.touch?'':'[E] ')+this.near.label; } if(ta)ta.style.display=show&&g.input.touch?'block':'none';
    if(this.fire){ this.fire.scale.setScalar(1+Math.sin(g.time*9)*.15); if(Math.random()<.2)g.fx.burst({x:FORGE.x-2.4,y:H(FORGE.x,FORGE.z)+1.2,z:FORGE.z},0xff7a30,1,1,3,.6); }
    for(const j of P.save.jobs){ if(!j.n&&jobDone(j)){ j.n=1; g.ui.msg('FABRICACIÓN LISTA'); g.ui.float(P.pos,'✓ '+BPM[j.bp].n+' (reclámalo en la Forja)','xp',2.8); } } }
}
const o_cd=g=>g.activity?.nodeCd??90;
