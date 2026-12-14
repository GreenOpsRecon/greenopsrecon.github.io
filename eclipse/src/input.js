// Entrada: teclado + ratón (pointer lock). Cámara orbital.
export class Input {
  constructor(canvas){
    this.keys=new Set(); this.pressed=new Set(); this.mouse={l:false,lPressed:false,lReleased:false};
    this.yaw=0; this.pitch=.38; this.locked=false;
    addEventListener('keydown',e=>{ if(e.repeat)return; this.keys.add(e.code); this.pressed.add(e.code); if(['Space','Tab'].includes(e.code))e.preventDefault(); });
    addEventListener('keyup',e=>this.keys.delete(e.code));
    addEventListener('blur',()=>this.keys.clear());
    canvas.addEventListener('mousedown',e=>{ if(e.button===0){ if(!this.locked){canvas.requestPointerLock?.();return;} this.mouse.l=true; this.mouse.lPressed=true; } });
    addEventListener('mouseup',e=>{ if(e.button===0&&this.mouse.l){this.mouse.l=false;this.mouse.lReleased=true;} });
    document.addEventListener('pointerlockchange',()=>{this.locked=document.pointerLockElement===canvas; if(!this.locked)this.mouse.l=false;});
    addEventListener('mousemove',e=>{ if(this.locked){ this.yaw-=e.movementX*.0026; this.pitch=Math.max(-.1,Math.min(1.2,this.pitch+e.movementY*.0022)); }});
  }
  down(c){return this.keys.has(c)}
  hit(c){return this.pressed.has(c)}
  get attackDown(){return this.mouse.l||this.keys.has('KeyJ')}
  get attackPressed(){return this.mouse.lPressed||this.pressed.has('KeyJ')}
  get attackReleased(){return this.mouse.lReleased||false}
  endFrame(){ this.pressed.clear(); this.mouse.lPressed=false; this.mouse.lReleased=false; }
  update(dt){ const k=2.2*dt; if(this.down('ArrowLeft'))this.yaw+=k; if(this.down('ArrowRight'))this.yaw-=k; if(this.down('ArrowUp'))this.pitch=Math.max(-.1,this.pitch-k*.6); if(this.down('ArrowDown'))this.pitch=Math.min(1.2,this.pitch+k*.6); }
  // eje de movimiento relativo a la cámara
  moveVec(){
    const f=(this.down('KeyW')?1:0)-(this.down('KeyS')?1:0), r=(this.down('KeyD')?1:0)-(this.down('KeyA')?1:0);
    if(!f&&!r) return null;
    const s=Math.sin(this.yaw), c=Math.cos(this.yaw);
    let x=-s*f + c*r, z=-c*f - s*r; const l=Math.hypot(x,z); return {x:x/l,z:z/l};
  }
  get fwd(){return {x:-Math.sin(this.yaw), z:-Math.cos(this.yaw)}}
}
