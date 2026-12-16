import {rollMod} from './mods.js?v=38';
import * as THREE from '../vendor/three.module.min.js';
import {H} from './world.js?v=38';
import {generateItem, RARITY, SLOTS} from './items.js?v=38';
// Botín en el suelo: haz de luz por rareza, recogida automática, tablas de drop.
const boxG=new THREE.OctahedronGeometry(.32), beamG=new THREE.CylinderGeometry(.07,.07,7,8,1,true).translate(0,3.5,0);
export class Loot {
  constructor(g){ this.g=g; this.list=[]; }
  drop(pos,it){ const g=this.g, R=RARITY[it.rarity], c=R.hex, m=new THREE.Mesh(boxG,new THREE.MeshBasicMaterial({color:c})), grp=new THREE.Group();
    const a=Math.random()*6.28, d=.8+Math.random()*1.6, x=pos.x+Math.cos(a)*d, z=pos.z+Math.sin(a)*d; grp.position.set(x,H(x,z),z); m.position.y=.7; grp.add(m);
    const b=new THREE.Mesh(beamG,new THREE.MeshBasicMaterial({color:c,transparent:true,opacity:.22+it.rarity*.06,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide})); b.scale.set(1+it.rarity*.25,it.rarity>=3?1.6:1,1+it.rarity*.25); grp.add(b);
    g.scene.add(grp); this.list.push({it,grp,m,life:150,t:0}); g.fx.burst({x,y:grp.position.y+.8,z},c,10+it.rarity*6,4,4,.6); }
  // tabla de drops por enemigo
  dropFrom(e){ const g=this.g,P=g.player, r=Math.random, base={ilvl:Math.max(P.level,e.level)+(e.boss?2:0)+(g.dm?.ilvl||0),cls:P.cls.base||P.cid}; const items=[];
    if(e.boss){ items.push(generateItem({...base,min:3,bonus:1.5}),generateItem({...base,min:2,bonus:1}),generateItem({...base,min:2,bonus:1}));
      if(r()<.5)items.push(generateItem({...base,slot:'weapon',cls:P.cls.base||P.cid,rarity:r()<.08?5:4})); }
    else { const k=e.def_.kind, ch={grunt:.1,archer:.1,brute:.45}[k]??.1; if(r()<ch*(1+P.mods.luck+(g.dm?.loot||0)))items.push(generateItem({...base,bonus:k==='brute'?.8:0})); }
    for(const it of items)this.drop(e.pos,it);
    if(e.boss){ for(let i=0;i<2;i++)P.addMod(rollMod(true)); } else if(r()<.07*(1+P.mods.luck+(g.dm?.loot||0)))P.addMod(rollMod(false)); }
  update(dt){ const g=this.g,P=g.player; for(let i=this.list.length-1;i>=0;i--){ const L=this.list[i]; L.t+=dt; L.life-=dt; L.m.rotation.y+=dt*2.5; L.m.position.y=.7+Math.sin(L.t*3)*.12;
      const d=Math.hypot(P.pos.x-L.grp.position.x,P.pos.z-L.grp.position.z);
      if(!P.dead&&d<2.4){ const R=RARITY[L.it.rarity], res=P.addItem(L.it); g.ui.float(P.pos,(res==='full'?'Inventario lleno · desmontado: ':'')+L.it.name,'loot',2.6,false,R.color);
        if(L.it.rarity>=4){ g.ui.msg((R.name+'!').toUpperCase()); g.fx.ring(P.pos,R.hex,5,.7); } g.sfx?.play('loot'); g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},R.hex,14,4,4,.5); L.life=0; }
      if(L.life<=0){ g.scene.remove(L.grp); L.m.material.dispose(); L.grp.children[1].material.dispose(); this.list.splice(i,1); } } }
  clear(){ for(const L of this.list)this.g.scene.remove(L.grp); this.list.length=0; }
}
