// Entrada: teclado + ratón (pointer lock). Cámara orbital.
export class Input {
  constructor(canvas){
    this.keys=new Set(); this.pressed=new Set(); this.mouse={l:false,lPressed:false,lReleased:false};
    this.yaw=0; this.pitch=.38; this.pmin=-.1; this.sens=1; this.locked=false; this.joy=null; this.touch=matchMedia('(pointer:coarse)').matches||'ontouchstart' in window; if(this.touch)this.locked=true;
    addEventListener('keydown',e=>{ if(e.repeat)return; this.keys.add(e.code); this.pressed.add(e.code); if(['Space','Tab'].includes(e.code))e.preventDefault(); });
    addEventListener('wheel',e=>{ if(this.locked)this.pressed.add(e.deltaY>0?'WheelDown':'WheelUp'); },{passive:true});
    addEventListener('keyup',e=>this.keys.delete(e.code));
    addEventListener('blur',()=>this.keys.clear());
    canvas.addEventListener('mousedown',e=>{ if(e.button===0){ if(!this.locked){canvas.requestPointerLock?.();return;} this.mouse.l=true; this.mouse.lPressed=true; } });
    addEventListener('mouseup',e=>{ if(e.button===0&&this.mouse.l){this.mouse.l=false;this.mouse.lReleased=true;} });
    document.addEventListener('pointerlockchange',()=>{if(this.touch)return; this.locked=document.pointerLockElement===canvas; if(!this.locked)this.mouse.l=false;});
    addEventListener('mousemove',e=>{ if(this.locked){ this.yaw-=e.movementX*.0026*this.sens; this.pitch=Math.max(this.pmin,Math.min(1.2,this.pitch+e.movementY*.0022*this.sens)); }});
  }
  down(c){return this.keys.has(c)}
  hit(c){return this.pressed.has(c)}
  get attackDown(){return this.mouse.l||this.keys.has('KeyJ')}
  get attackPressed(){return this.mouse.lPressed||this.pressed.has('KeyJ')}
  get attackReleased(){return this.mouse.lReleased||false}
  endFrame(){ this.pressed.clear(); this.mouse.lPressed=false; this.mouse.lReleased=false; }
  update(dt){ const k=2.2*dt; if(this.down('ArrowLeft'))this.yaw+=k; if(this.down('ArrowRight'))this.yaw-=k; if(this.down('ArrowUp'))this.pitch=Math.max(this.pmin,this.pitch-k*.6); if(this.down('ArrowDown'))this.pitch=Math.min(1.2,this.pitch+k*.6); }
  // eje de movimiento relativo a la cámara
  moveVec(){
    if(this.joy){ const f=-this.joy.y, r=this.joy.x, s=Math.sin(this.yaw), c=Math.cos(this.yaw), x=-s*f+c*r, z=-c*f-s*r, l=Math.hypot(x,z); return {x:x/l,z:z/l}; }
    const f=(this.down('KeyW')?1:0)-(this.down('KeyS')?1:0), r=(this.down('KeyD')?1:0)-(this.down('KeyA')?1:0);
    if(!f&&!r) return null;
    const s=Math.sin(this.yaw), c=Math.cos(this.yaw);
    let x=-s*f + c*r, z=-c*f - s*r; const l=Math.hypot(x,z); return {x:x/l,z:z/l};
  }
  get fwd(){return {x:-Math.sin(this.yaw), z:-Math.cos(this.yaw)}}
}

// Controles táctiles: joystick izquierdo, arrastrar a la derecha = cámara, botones de acción
export function setupTouch(g){
  const I=g.input; document.body.classList.add('touch'); const $=id=>document.getElementById(id);
  const stick=$('stick'), knob=$('knob'); let sid=null,ox=0,oy=0, cid=null,cx=0,cy=0, lock=false; const R=55;
  /* correr: arrastrar el joystick MÁS ALLÁ del borde (×1,3); fijar: seguir hasta el candado de arriba (×2,2) → corre solo al soltar; tocar el joystick lo libera */
  const lk=document.createElement('div'); lk.textContent='🔒'; lk.style.cssText='position:fixed;display:none;width:44px;height:44px;margin:-22px 0 0 -22px;border-radius:50%;background:rgba(255,255,255,.12);border:2px solid rgba(255,255,255,.4);text-align:center;font:22px/40px sans-serif;z-index:30;pointer-events:none'; document.body.appendChild(lk);
  addEventListener('touchstart',e=>{ for(const t of e.changedTouches){ const el=document.elementFromPoint(t.clientX,t.clientY); if(el&&el.closest('.tb'))continue;
      if(t.clientX<innerWidth*.45&&sid===null){ if(lock){lock=false;I.joy=null;} sid=t.identifier; ox=t.clientX; oy=t.clientY; stick.style.cssText=`display:block;left:${ox-70}px;top:${oy-70}px`; lk.style.cssText+=`;display:block;left:${ox}px;top:${oy-R*2.2}px;opacity:.6;background:rgba(255,255,255,.12)`; knob.style.transform='translate(0,0)'; }
      else if(t.clientX>=innerWidth*.45&&cid===null){ cid=t.identifier; cx=t.clientX; cy=t.clientY; } } },{passive:true});
  addEventListener('touchmove',e=>{ e.preventDefault(); for(const t of e.changedTouches){
      if(t.identifier===sid){ let dx=t.clientX-ox,dy=t.clientY-oy; const l=Math.hypot(dx,dy); const fx=dx,fy=dy; if(l>R){dx*=R/l;dy*=R/l;} knob.style.transform=`translate(${dx}px,${dy}px)`; const run=l>R*1.3; lock=run&&Math.hypot(fx,fy+R*2.2)<R*.8; lk.style.opacity=lock?1:run?.85:.6; lk.style.background=lock?'rgba(255,200,60,.6)':'rgba(255,255,255,.12)'; I.joy=l>12?{x:dx/R,y:dy/R,run}:null; }
      else if(t.identifier===cid){ I.yaw-=(t.clientX-cx)*.006*I.sens; I.pitch=Math.max(I.pmin,Math.min(1.2,I.pitch+(t.clientY-cy)*.004*I.sens)); cx=t.clientX; cy=t.clientY; } } },{passive:false});
  const end=e=>{ for(const t of e.changedTouches){ if(t.identifier===sid){ sid=null; stick.style.display='none'; lk.style.display='none'; I.joy=lock?{x:0,y:-1,run:true}:null; } if(t.identifier===cid)cid=null; } };
  addEventListener('touchend',end); addEventListener('touchcancel',end);
  const bind=(el,down,up)=>{ el.classList.add('tb'); el.addEventListener('touchstart',e=>{e.preventDefault();e.stopPropagation();down();},{passive:false}); if(up){el.addEventListener('touchend',e=>{e.preventDefault();up();});el.addEventListener('touchcancel',up);} };
  bind($('tAtk'),()=>{I.keys.add('KeyJ');I.pressed.add('KeyJ');},()=>I.keys.delete('KeyJ'));
  bind($('tAct'),()=>g.station.interact());
  bind($('tJmp'),()=>{I.pressed.add('KeyF');I.keys.add('KeyF');},()=>I.keys.delete('KeyF')); bind($('tDsh'),()=>I.pressed.add('ShiftLeft')); bind($('tWpn'),()=>I.pressed.add('KeyX')); bind($('tSld'),()=>I.pressed.add('KeyC')); bind($('tCam'),()=>g.world.togglePerson?.()); bind($('tExt'),()=>g.world.toggleView?.());
  const ks=['Digit1','Digit2','Digit3','Digit4','KeyQ','Space']; g.bindSlots=()=>document.querySelectorAll('#skills .slot').forEach((s,i)=>{ if(!s._b){ s._b=1; bind(s,()=>I.pressed.add(ks[i])); } }); g.bindSlots();
}
