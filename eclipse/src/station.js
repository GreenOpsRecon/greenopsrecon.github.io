import * as THREE from '../vendor/three.module.min.js';
import {H, collide} from './world.js?v=52';
import {rng, ARENA, CAMPS} from './data.js?v=52';
import {hullMesh} from './hub.js?v=52';
import {NODES, gather, jobDone, BPM} from './crafting.js?v=52';
import {ZONES} from './zones.js?v=52';
import {CAVES} from './cave.js?v=52';
import {M, outline} from './materials/animeMaterials.js?v=52';
// Forja (base del jugador) + nodos de recolección en el mundo + sistema de interacción (E / botón táctil).
export const FORGE={x:7,z:2};
export class Station {
  // o:{forge,nodes,chests,inst}. Todo cuelga de this.grp (se libera al viajar).
  constructor(g,region=0,o={}){ this.g=g; this.region=region; this.nodes=[]; this.chests=[]; this.near=null; const grp=this.grp=new THREE.Group(); g.scene.add(grp); const inst=!!o.inst;
    const m=(geo,c,y,e)=>{ const o=new THREE.Mesh(geo,e?M.crystal(e):M.dark(c)); o.position.y=y; o.castShadow=true; grp.add(o); if(!e)outline(o,.05); return o; };
    if(o.forge!==false){ m(new THREE.BoxGeometry(2.2,.9,1.2),0x4a4658,.45).position.set(FORGE.x,H(FORGE.x,FORGE.z)+.45,FORGE.z); m(new THREE.BoxGeometry(1.4,.35,.9),0xe0b040,1.05).position.set(FORGE.x,H(FORGE.x,FORGE.z)+1.05,FORGE.z);
      const fy=H(FORGE.x,FORGE.z); m(new THREE.CylinderGeometry(.9,1.1,.6,8),0x3a2a22,.3).position.set(FORGE.x-2.4,fy+.3,FORGE.z);
      this.fire=m(new THREE.OctahedronGeometry(.45),0xff7a30,.85,0xff7a30); this.fire.position.set(FORGE.x-2.4,fy+.85,FORGE.z); for(const s of[-1,1]){ const p=m(new THREE.BoxGeometry(.25,2.6,.25),0x5a3a28,1.3); p.position.set(FORGE.x+s*1.3,fy+1.3,FORGE.z-.9); }
      m(new THREE.BoxGeometry(2.8,.2,.5),0x5a3a28,2.6).position.set(FORGE.x,fy+2.6,FORGE.z-.9); g.world.colliders.push({x:FORGE.x,z:FORGE.z,r:1.4},{x:FORGE.x-2.4,z:FORGE.z,r:1}); }
    const R=rng(99+region*7), types=region?['n'+region+'a','n'+region+'b',...(NODES['n'+region+'c']?['n'+region+'c','n'+region+'d','n'+region+'c','n'+region+'d']:[])]:Object.keys(NODES), geos={mena:new THREE.DodecahedronGeometry(.7),cristal:new THREE.OctahedronGeometry(.7),hongo:new THREE.ConeGeometry(.6,1,6)}, gd=new THREE.DodecahedronGeometry(.7), go=new THREE.OctahedronGeometry(.7);
    const place=(n,fn,minR,spanR,list)=>{ if(list){ list.slice(0,n).forEach((p,i)=>fn(p.x,p.z,i)); return; } let tries=0,k=0; while(k<n&&tries++<800){ const a=R()*6.28,r=minR+R()*spanR,x=Math.cos(a)*r,z=Math.sin(a)*r; if(!inst){ if(Math.hypot(x-ARENA.x,z-ARENA.z)<ARENA.r+5)continue; if(CAMPS.some(c=>Math.hypot(x-c.x,z-c.z)<7))continue; } if(g.world.colliders.some(c=>Math.hypot(x-c.x,z-c.z)<c.r+1.8))continue; fn(x,z,k++); } };
    place(o.nodes??28,(x,z,i)=>{ const t=types[Math.floor(R()*types.length)]; const geo=geos[t]||(i%2?go:gd), mesh=new THREE.Mesh(geo,M.crystal(NODES[t].color)); mesh.position.set(x,H(x,z)+.7,z); mesh.scale.y=1.4; grp.add(mesh); this.nodes.push({type:t,x,z,mesh,cd:0}); },inst?8:14,inst?30:72,o.layout?.nodes);
    place(o.chests??(inst?0:3),(x,z,i)=>{ const mesh=new THREE.Mesh(new THREE.BoxGeometry(1.2,.8,.8),M.gold()); mesh.position.set(x,H(x,z)+.4,z); grp.add(mesh); outline(mesh,.05); this.chests.push({id:(o.layout&&!region?'z'+g.sz+'_':region+'_')+i,x,z,mesh}); },20,66,o.layout?.chests);
    if(!inst&&g.mode==='open')this.landShip(o.layout?.spawn||{x:0,z:3});
    if(!inst){ const G=o.layout?.gate||{x:-10,z:-6}, ring=(x,z,c,lab,fn,hide)=>{ const y=H(x,z), pm=M.crystal(c), a=new THREE.Mesh(new THREE.TorusGeometry(2.4,.22,8,28),pm), b=new THREE.Mesh(new THREE.CircleGeometry(2.1,24),M.glow(c,{t:.28}));
        outline(a,.06,0x140c28); a.position.set(x,y+2.7,z); b.position.copy(a.position); a.castShadow=false; grp.add(a,b); if(!hide)g.world.colliders.push({x,z,r:1.2}); (this.portals=this.portals||[]).push({x,z,a,b,lab,fn,hide}); };
      if(!o.layout||g.sz===3||g.region>0)ring(G.x,G.z,0xb04aff,()=>{ const L=g.ladder(), a=g.player.save.asc||0; return a>L?'Portal: viajar a la siguiente zona':'Portal (cerrado: derrota al jefe final de la zona)'; },()=>g.gateUse());
      this.poiL=[...(o.layout?.ruins||[]),...(o.layout?.caves||[])].map(c=>({...c}));
      for(const C of o.layout?.caves||[])ring(C.x+Math.sin(C.ang)*2.6,C.z+Math.cos(C.ang)*2.6,CAVES[C.i%3].glow,()=>'Cueva: '+CAVES[C.i%3].n,()=>g.openCave(C.i));
      if(o.layout){ const D=o.layout.dungeon; ring(D.x,D.z,0xff8a3a,()=>'Mazmorra: '+(g.region?'Ruinas Arcanas':ZONES[g.sz].dungeon),()=>g.startActivity('mazmorra',g.region)); } }
  }
  /* tu nave aterrizada junto al spawn de la zona (baja del cielo si vienes de la nave); acercarte = «Volver a órbita» */
  async landShip(sp){ const g=this.g, f=g.landFx; g.landFx=false; let d; try{ d=await hullMesh(16); }catch(e){ return; } if(this.dead)return;
    const dx=FORGE.x-sp.x, dz=FORGE.z-sp.z, l=Math.hypot(dx,dz)||1, ux=-dx/l, uz=-dz/l, ax=-uz, az=ux, cx=sp.x+ux*(d.wid/2+16), cz=sp.z+uz*(d.wid/2+16), hs=[-12,-6,0,6,12].map(o=>H(cx+ax*o,cz+az*o)), y=Math.min(...hs)-.6;
    d.gr.rotation.y=Math.atan2(ax,az); d.gr.position.set(cx,y+(f?70:0),cz); this.grp.add(d.gr); for(const o of[-12,-6,0,6,12])g.world.colliders.push({x:cx+ax*o,z:cz+az*o,r:d.wid*.42});
    this.ship={gr:d.gr,x:cx,z:cz,ax,az,y,t:f?0:9}; }
  dispose(){ this.dead=true; this.grp.traverse(o=>{ o.geometry?.dispose(); const m=o.material; if(m)[].concat(m).forEach(x=>x.userData.shared||x.dispose()); }); this.g.scene.remove(this.grp); }
  chestReady(c){ const t=this.g.player.save.chestT; return !t||!t[c.id]||Date.now()-t[c.id]>6e5; }
  interact(){ const g=this.g,n=this.near; if(!n||g.menu||!g.started||g.player.dead)return;
    if(n.kind==='ship'){ g.loadHub(); } else if(n.kind==='forge'){ g.toggleCraft(true); } else if(n.kind==='holo'){ g.story.talk(); } else if(n.kind==='map'){ if(g.mode==='hub'&&(g.player.save.story||0)<2)g.story.console(); else g.toggleMap(true); } else if(n.kind==='act'){ n.fn(); }
    else if(n.kind==='chest'){ const P=g.player; (P.save.chestT=P.save.chestT||{})[n.c.id]=Date.now(); g.reward(this.region,'chest'); P.persist(); g.fx.burst({x:n.c.x,y:n.c.mesh.position.y+.6,z:n.c.z},0xffd36a,26,6,4,.7); g.quest?.emit('chest',this.region); }
    else { gather(g,n.node.type); n.node.cd=o_cd(g); n.node.mesh.visible=false; g.fx.burst({x:n.node.x,y:n.node.mesh.position.y,z:n.node.z},NODES[n.node.type].color,18,5,4,.6); g.quest?.emit('gather',this.region); g.activity?.onGather?.(n.node); } }
  update(dt){ const g=this.g,P=g.player; if(this.poiL){ for(const q of this.poiL)if(!q.f&&Math.hypot(P.pos.x-q.x,P.pos.z-q.z)<10){ q.f=1; g.quest?.emit('poi',q.id); g.ui.msg('📍 Descubierto: '+(q.name||CAVES[q.i%3].n)); } } let best=null,bd=1e9; const near=(x,z,r,v)=>{ const d=Math.hypot(P.pos.x-x,P.pos.z-z); if(d<r&&d<bd){ bd=d; best=v; } };
    if(this.fire)near(FORGE.x,FORGE.z,6,{kind:'forge',label:'Forja'});
    const sh=this.ship; if(sh){ if(sh.t<3.5){ sh.t+=dt; const k=Math.min(1,sh.t/3.5), e=1-(1-k)*(1-k)*(1-k); sh.gr.position.y=sh.y+70*(1-e); if(k>=1){ g.fx.burst({x:sh.x,y:sh.y+.5,z:sh.z},0xd8c8a0,40,10,3,1); g.fx.shake=Math.max(g.fx.shake,.4); } } else for(const o of[-12,-6,0,6,12])near(sh.x+sh.ax*o,sh.z+sh.az*o,8,{kind:'ship',label:'🛰 Nave · Volver a órbita'}); }
    if(g.holo)near(g.holo.x,g.holo.z,3,{kind:'holo',label:'Hablar con ORÁCULO'});
    const bc=g.world.layout?.beacon||{x:0,z:-4}; if(!g.activity)near(bc.x,bc.z,g.mode==='hub'?3.4:4,{kind:'map',label:g.mode==='hub'?'Consola de despliegue · Elegir zona':'Mapa del mundo · Viajar y actividades'});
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
