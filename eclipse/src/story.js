// Historia: holograma de ORÁCULO (I.A. de la nave) y diálogos. Voz robótica con speechSynthesis (si el navegador la ofrece).
import * as THREE from '../vendor/three.module.min.js';
export const INTRO=['…Sistemas en línea. Bienvenido de vuelta, Comandante.','Soy ORÁCULO, la inteligencia de esta nave. Has pasado más de doscientos años en criosueño.','La humanidad ha sido casi extinguida. Una raza alienígena, la Colmena, conquista la galaxia mundo tras mundo y devora todo a su paso.','Eres uno de los pocos humanos que siguen con vida. Solo quedáis tú y unos pocos supervivientes dispersos.','Si nadie los detiene, la galaxia entera caerá. Tú puedes evitarlo.','Acércate a la mesa de despliegue, en la sala central. Desde allí elegiremos destino.'];
export const CONSOLE=['Mesa de despliegue conectada.','Primera zona: el Bosque de los Ancestros, infestado por la Colmena. Explora, completa misiones y derrota a su Reina para abrir el camino a la siguiente zona.','Cada zona exige completar todas sus misiones principales antes de enfrentar a su jefe. Sigue el marcador dorado. Buena suerte, Comandante.'];
export class Story {
  constructor(g){ this.g=g; this.el=document.getElementById('dlg'); this.t=0; this.mesh=null; this.q=null;
    this.el.onclick=()=>this.next(); addEventListener('keydown',e=>{ if(this.q&&(e.code==='Enter'||e.code==='KeyE'||e.code==='Space')){ e.preventDefault(); this.next(); } },true); }
  say(txt){ try{ speechSynthesis.cancel(); if(g_mute(this.g))return; const u=new SpeechSynthesisUtterance(txt); u.lang='es-ES'; u.pitch=.25; u.rate=.88; u.volume=.8; speechSynthesis.speak(u); }catch(e){} }
  start(lines,done){ this.q=[...lines]; this.done=done; this.g.menu='dlg'; if(this.g.input.locked&&!this.g.input.touch)document.exitPointerLock(); this.el.style.display='flex'; this.next(true); }
  next(first){ if(!this.q)return; const e=this.el; if(!first&&this.typing){ clearInterval(this.typing); this.typing=0; e.querySelector('p').textContent=this.cur; return; }
    if(!this.q.length){ e.style.display='none'; this.q=null; this.g.menu=null; try{ speechSynthesis.cancel(); }catch(x){} if(!this.g.input.touch&&!new URLSearchParams(location.search).has('test'))this.g.renderer.domElement.requestPointerLock?.(); this.done?.(); return; }
    const l=this.cur=this.q.shift(), p=e.querySelector('p'); p.textContent=''; let i=0; this.say(l); this.typing=setInterval(()=>{ p.textContent=l.slice(0,++i); if(i>=l.length){ clearInterval(this.typing); this.typing=0; } },22); }
  talk(){ const sv=this.g.player.save; this.start(INTRO,()=>{ if(!sv.story){ sv.story=1; this.g.player.persist(); } this.g.quest.emit('story',1,'talk'); }); }
  console(){ const sv=this.g.player.save; this.start(CONSOLE,()=>{ this.g.quest.emit('story',1,'console'); sv.story=2; this.g.player.persist(); this.g.toggleMap(true); }); }
  update(dt){ const g=this.g, hub=g.mode==='hub'&&g.world?.layout;
    if(hub&&!this.mesh){ const sp=g.world.layout.spawn, grp=new THREE.Group(), m=new THREE.MeshBasicMaterial({color:0x5fd8ff,transparent:true,opacity:.5,blending:THREE.AdditiveBlending,depthWrite:false,fog:false});
      const base=new THREE.Mesh(new THREE.CylinderGeometry(.5,.6,.12,20),new THREE.MeshStandardMaterial({color:0x2a3440,metalness:.8,roughness:.4})); grp.add(base);
      const cone=new THREE.Mesh(new THREE.ConeGeometry(.5,1.5,20,1,true).translate(0,.8,0),m); grp.add(cone); const orb=new THREE.Mesh(new THREE.IcosahedronGeometry(.28,1),m.clone()); orb.position.y=1.7; grp.add(orb); const r1=new THREE.Mesh(new THREE.TorusGeometry(.42,.015,6,32),m), r2=r1.clone(); r1.position.y=1.7; r2.position.y=1.7; grp.add(r1,r2); const lt=new THREE.PointLight(0x5fd8ff,1.2,6); lt.position.y=1.6; grp.add(lt);
      const x=sp.x-2.4, z=sp.z; grp.position.set(x,(g.world.field?.h?.(x,z)??0),z); g.scene.add(grp); this.mesh=grp; this.orb=orb; this.rs=[r1,r2]; g.holo={x,z}; }
    if(!hub&&this.mesh){ g.scene.remove(this.mesh); this.mesh=null; g.holo=null; }
    if(this.mesh){ this.t+=dt; this.orb.position.y=1.7+Math.sin(this.t*2)*.05; this.orb.rotation.y=this.t; this.rs[0].rotation.set(this.t,0,0); this.rs[1].rotation.set(0,this.t*1.3,1); this.mesh.children[1].material.opacity=.4+.1*Math.sin(this.t*5); }
    if(hub&&g.started&&!g.menu&&!g.player.save.story&&(!/test/.test(location.search)||/story/.test(location.search))){ this.auto=(this.auto||0)+dt; if(this.auto>2)this.talk(); } else if(!hub)this.auto=0; }
}
const g_mute=g=>g.cfg?.mute||g.cfg?.vol===0;
