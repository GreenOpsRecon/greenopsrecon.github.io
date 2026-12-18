// Marcador de misión estilo Genshin: rombo en pantalla (o flecha en el borde) con distancia + haz de luz en el mundo.
import * as THREE from '../vendor/three.module.min.js';
export class QMark {
  constructor(g){ this.g=g; this.v=new THREE.Vector3(); const el=this.el=document.createElement('div'); el.id='qm'; el.innerHTML='<b>◆</b><span></span>'; document.body.appendChild(el); this.sp=el.querySelector('span'); this.ic=el.querySelector('b');
    const m=new THREE.MeshBasicMaterial({color:0xffd36a,transparent:true,opacity:.35,depthWrite:false,blending:THREE.AdditiveBlending,side:THREE.DoubleSide,fog:false,depthTest:false}); this.beam=new THREE.Mesh(new THREE.CylinderGeometry(.9,.9,90,14,1,true).translate(0,45,0),m); this.beam.visible=false; this.beam.frustumCulled=false; this.beam.renderOrder=999; g.scene.add(this.beam); this.t=0; }
  update(dt){ const g=this.g, el=this.el; this.t+=dt; this.tg=null; if(!g.started||g.menu||!g.quest){ el.style.display='none'; this.beam.visible=false; return; }
    if(this._c===undefined||(this._c-=dt)<=0){ this._c=.25; this.tg=this.last=g.quest.target(); } else this.tg=this.last; const t=this.tg;
    if(!t){ el.style.display='none'; this.beam.visible=false; return; }
    const P=g.player.pos, d=Math.hypot(t.x-P.x,t.z-P.z), y=(g.world.field?.h?g.world.field.h(t.x,t.z):P.y)+(g.mode==='hub'?1.2:0);
    this.beam.visible=g.mode!=='hub'&&d>6; this.beam.position.set(t.x,y,t.z); this.beam.material.opacity=.28+.1*Math.sin(this.t*3);
    this.v.set(t.x,y+(g.mode==='hub'?.6:4),t.z).project(g.camera); const W=innerWidth, Hh=innerHeight; let sx=(this.v.x*.5+.5)*W, sy=(-this.v.y*.5+.5)*Hh, behind=this.v.z>1, rot=0;
    if(behind){ sx=W-sx; sy=Hh; } const T=g.input.touch, X0=W*(T?.42:.45), ex=W*(T?.2:.27), ey=Hh*(T?.26:.3), dx=sx-X0, dy=sy-Hh/2, k=Math.hypot(dx/ex,dy/ey), off=behind||k>1, cx=off&&k>0?X0+dx/k:sx, cy=off&&k>0?Hh/2+dy/k:sy; if(off)rot=Math.atan2(cy-Hh/2,cx-X0)*180/Math.PI+90;
    el.style.display='flex'; el.style.transform=`translate(${cx}px,${cy}px) translate(-50%,-50%)`; this.ic.textContent=off?'▲':'◆'; this.ic.style.transform=off?`rotate(${rot}deg)`:`translateY(${Math.sin(this.t*4)*3}px)`; this.sp.textContent=`${t.label} · ${Math.round(d)} m`; }
}
