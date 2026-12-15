import * as THREE from '../vendor/three.module.min.js';
import {H} from './world.js?v=15';
// Partículas (un solo Points aditivo) + anillos/tajos + sacudida de cámara
export class FX {
  constructor(scene){
    this.scene=scene; this.N=1800; this.i=0; this.shake=0; this.hitstop=0;
    this.pos=new Float32Array(this.N*3); this.col=new Float32Array(this.N*3); this.vel=new Float32Array(this.N*3); this.life=new Float32Array(this.N); this.max=new Float32Array(this.N); this.base=new Float32Array(this.N*3);
    this.pos.fill(-999,0);
    const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(this.pos,3)); g.setAttribute('color',new THREE.BufferAttribute(this.col,3));
    this.pts=new THREE.Points(g,new THREE.PointsMaterial({size:.5,vertexColors:true,transparent:true,blending:THREE.AdditiveBlending,depthWrite:false,sizeAttenuation:true}));
    this.pts.frustumCulled=false; scene.add(this.pts); this.fx=[];
    this.ringG=new THREE.RingGeometry(.85,1,40).rotateX(-Math.PI/2); this.arcG=new THREE.RingGeometry(.55,1,28,1,-1.1,2.2).rotateX(-Math.PI/2);
    this.c=new THREE.Color();
  }
  burst(p,color,n=14,speed=6,up=2,life=.5){
    this.c.setHex(color);
    for(let k=0;k<n;k++){ const i=this.i=(this.i+1)%this.N, a=Math.random()*6.283, s=speed*(.3+Math.random()*.7), j=i*3;
      this.pos[j]=p.x;this.pos[j+1]=p.y;this.pos[j+2]=p.z; this.vel[j]=Math.cos(a)*s;this.vel[j+1]=up*(.3+Math.random())+Math.random()*speed*.3;this.vel[j+2]=Math.sin(a)*s;
      this.base[j]=this.c.r;this.base[j+1]=this.c.g;this.base[j+2]=this.c.b; this.life[i]=this.max[i]=life*(.6+Math.random()*.6); }
  }
  ring(p,color,radius,dur=.4,y=.15){ const m=new THREE.Mesh(this.ringG,new THREE.MeshBasicMaterial({color,transparent:true,opacity:.9,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));
    m.position.set(p.x,H(p.x,p.z)+y,p.z); this.scene.add(m); this.fx.push({m,t:0,dur,r:radius,kind:'ring'}); }
  slash(p,dir,color,radius=3.2,dur=.22,y=1.2){ const m=new THREE.Mesh(this.arcG,new THREE.MeshBasicMaterial({color,transparent:true,opacity:.95,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));
    m.position.set(p.x,p.y+y,p.z); m.rotation.y=Math.atan2(dir.x,dir.z)-Math.PI/2; m.rotation.z=(Math.random()-.5)*.6; this.scene.add(m); this.fx.push({m,t:0,dur,r:radius,kind:'slash'}); }
  bolt(a,b,color,dur=.18){ const g=new THREE.BufferGeometry(); const pts=[]; const n=7;
    for(let i=0;i<=n;i++){ const t=i/n,j=(i===0||i===n)?0:.6; pts.push(a.x+(b.x-a.x)*t+(Math.random()-.5)*j, a.y+(b.y-a.y)*t+(Math.random()-.5)*j, a.z+(b.z-a.z)*t+(Math.random()-.5)*j); }
    g.setAttribute('position',new THREE.Float32BufferAttribute(pts,3)); const l=new THREE.Line(g,new THREE.LineBasicMaterial({color,transparent:true})); this.scene.add(l); this.fx.push({m:l,t:0,dur,kind:'bolt'}); }
  update(dt){
    for(let i=0;i<this.N;i++){ if(this.life[i]<=0){ continue; } const j=i*3; this.life[i]-=dt; const f=Math.max(0,this.life[i]/this.max[i]);
      this.vel[j+1]-=9*dt; this.pos[j]+=this.vel[j]*dt;this.pos[j+1]+=this.vel[j+1]*dt;this.pos[j+2]+=this.vel[j+2]*dt;
      this.col[j]=this.base[j]*f;this.col[j+1]=this.base[j+1]*f;this.col[j+2]=this.base[j+2]*f; if(this.life[i]<=0){this.pos[j+1]=-999;} }
    this.pts.geometry.attributes.position.needsUpdate=true; this.pts.geometry.attributes.color.needsUpdate=true;
    for(let k=this.fx.length-1;k>=0;k--){ const e=this.fx[k]; e.t+=dt; const p=e.t/e.dur;
      if(e.kind==='ring'){ e.m.scale.setScalar(.2+e.r*Math.min(1,p*1.3)); } else if(e.kind==='slash'){ e.m.scale.setScalar(e.r*(.6+p*.5)); }
      e.m.material.opacity=Math.max(0,1-p);
      if(p>=1){ this.scene.remove(e.m); e.m.material.dispose(); if(e.kind==='bolt')e.m.geometry.dispose(); this.fx.splice(k,1); } }
    this.shake=Math.max(0,this.shake-dt*2.5);
  }
}
