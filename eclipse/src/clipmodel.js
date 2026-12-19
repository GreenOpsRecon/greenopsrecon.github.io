import * as THREE from '../vendor/three.module.min.js';
import {GLTFLoader} from '../vendor/GLTFLoader.js';
import {clone} from '../vendor/SkeletonUtils.js';
import {skinOutline, tintShadows} from './materials/animeMaterials.js?v=51';
/* Enemigos GLB riggeados con animaciones REALES (Quaternius, CC0; convertidos con tools/enemies/fbx2glb.py).
   Cada GLB trae sus clips (idle/walk/attack/death/hit/flying…); pose2() elige el clip según anim y sincroniza el ataque con anim.atk (el golpe cae en hitAt). */
export const CLIPS={ spider:{h:1.3,fly:0}, wasp:{h:1.5,fly:1.1}, alien:{h:2.2,fly:0}, slime:{h:1.5,fly:0}, bat:{h:1.3,fly:1.3}, dragon:{h:2.6,fly:.5}, skeleton:{h:2.2,fly:0}, minotaur:{h:3,fly:0,m:1}, orc:{h:2.6,fly:0,m:1}, wight:{h:2.4,fly:0,m:1}, goblin:{h:1.5,fly:0,m:1}, kobold:{h:1.6,fly:0,m:1} };
const NAMES=Object.keys(CLIPS), D={}; let loading=null;
const gm=new THREE.DataTexture(new Uint8Array([105,165,222,255]),4,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const parse=(buf)=>new Promise((ok,ko)=>new GLTFLoader().parse(buf,'',ok,ko));
export function loadClips(){ return loading||(loading=Promise.all(NAMES.map(async n=>{ const r=await fetch(new URL(`../assets/enemies/${n}.glb?v=51`,import.meta.url)); const gl=await parse(await r.arrayBuffer());
  const bb=new THREE.Box3().setFromObject(gl.scene), H=bb.max.y-bb.min.y, clips={}; for(const c of gl.animations)clips[c.name.split('_').pop().toLowerCase()]=c; D[n]={scene:gl.scene,clips,H,minY:bb.min.y}; })).catch(e=>{ console.warn('enemigos GLB no disponibles',e); loading=null; for(const k in D)delete D[k]; })); }
export const clipsReady=()=>NAMES.every(n=>D[n]);
export function buildClip(name,s=1,tint=0xffffff){ const d=D[name], cf=CLIPS[name], size=cf.h*s, sc=size/d.H;
  const model=clone(d.scene), mats=[]; model.traverse(o=>{ if(!o.isMesh)return; const m0=o.material, m=new THREE.MeshToonMaterial({color:m0.color.clone().multiply(new THREE.Color(tint)),map:m0.map,gradientMap:gm,emissive:cf.m?new THREE.Color(0x3a3a3a):m0.color.clone().multiplyScalar(.22),emissiveMap:cf.m?m0.map:null,vertexColors:!!o.geometry.attributes.color}); m.onBeforeCompile=tintShadows; m.customProgramCacheKey=()=>'clipTint'; m.userData.em=m.emissive.getHex(); m.userData.ei=1; mats.push(m); o.material=m; o.castShadow=true; o.frustumCulled=false; });
  { const sk=[]; model.traverse(o=>{ if(o.isSkinnedMesh)sk.push(o); }); sk.forEach(o=>skinOutline(o,.016/sc)); }
  const root=new THREE.Group(), body=new THREE.Group(), inner=new THREE.Group(); root.add(body); body.add(inner); inner.add(model); inner.scale.setScalar(sc); inner.position.y=-d.minY*sc+cf.fly*s;
  const mx=new THREE.AnimationMixer(model), act={}; for(const k in d.clips){ act[k]=mx.clipAction(d.clips[k]); } const once=k=>{ if(act[k]){ act[k].setLoop(THREE.LoopOnce,1); act[k].clampWhenFinished=true; } }; ['attack','attack2','death','hit','punch','swordslash','spawn'].forEach(once);
  const ATK=['attack','attack2','punch','swordslash'].filter(k=>act[k]), dummy=()=>new THREE.Object3D(); let cur=null, atkK=null;
  const play=(k,fade=.18)=>{ const n=act[k]; if(!n||cur===n)return; n.reset().fadeIn(fade).play(); if(cur)cur.fadeOut(fade); cur=n; };
  const rig={body,torso:dummy(),head:dummy(),legL:dummy(),legR:dummy(),armL:dummy(),armR:dummy(),wp:dummy(),cape:null,core:null,dec:[],clip:true};
  rig.pose2=(a,dt)=>{ let sp=1;
    if(a.dead){ play(act.death?'death':'idle',.1); }
    else if(a.atk){ const k=ATK.length?ATK[a.atk.kind==='slam'&&ATK.length>1?ATK.length-1:0]:'idle'; if(atkK!==a.atk){ atkK=a.atk; } const n=act[k]; if(n){ if(cur!==n){ n.reset().play(); n.paused=true; if(cur)cur.fadeOut(.08); n.fadeIn(.08); cur=n; } n.time=Math.min(n.getClip().duration*.999,(a.atk.t/a.atk.dur)*n.getClip().duration); n.paused=true; } mx.update(0); body.rotation.x=0; return; }
    else if(a.hurtT>.05&&act.hit)play('hit',.05);
    else { atkK=null; const w=a.walk||0; if(cur&&cur.paused)cur.paused=false; if(w>.08){ const k=w>.7&&act.run?'run':act.walk?'walk':act.flying?'flying':act.running?'running':'idle'; play(k); sp=.7+w*1.1; } else play(act.flying?'flying':act.idle?'idle':'walk'); if(a.stun)sp=.3; }
    if(cur)cur.paused=false; mx.timeScale=sp; mx.update(dt); };
  return {root,mats,weapon:'none',mW:null,glb:true,clip:name,rig,height:size+cf.fly*s}; }
