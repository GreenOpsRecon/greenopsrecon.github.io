// Texturas procedurales limpias (Canvas/DataTexture): colores planos, juntas geométricas y vetas estilizadas. Sin ruido fotográfico: se leen nítidas desde la vista cenital.
import * as THREE from '../../vendor/three.module.min.js';
import {rng} from '../data.js?v=43';

const cache={};
const once=(k,f)=>cache[k]||(cache[k]=f());
function canvasTex(w,h,draw,rep=1,srgb=true){ const c=document.createElement('canvas'); c.width=w; c.height=h; draw(c.getContext('2d'),w,h); const t=new THREE.CanvasTexture(c);
  t.wrapS=t.wrapT=THREE.RepeatWrapping; t.repeat.set(rep,rep); t.colorSpace=srgb?THREE.SRGBColorSpace:THREE.NoColorSpace; t.anisotropy=8; t.magFilter=THREE.LinearFilter; t.minFilter=THREE.LinearMipmapLinearFilter; return t; }

// rampa del cel-shading: n tonos escalonados (NearestFilter → cortes limpios entre sombra, medio y luz)
export const toonRamp=(tones=[.2,.52,.8,1])=>once('ramp'+tones,()=>{ const t=new THREE.DataTexture(new Uint8Array(tones.map(v=>Math.round(v*255))),tones.length,1,THREE.RedFormat); t.minFilter=t.magFilter=THREE.NearestFilter; t.generateMipmaps=false; t.needsUpdate=true; return t; });

// losas Orokin: blanco nacarado, juntas geométricas, bisel y filete dorado
export const orokinTile=()=>once('orokin',()=>canvasTex(256,256,(x,w,h)=>{ x.fillStyle='#ece8f4'; x.fillRect(0,0,w,h); x.fillStyle='#f8f6ff'; x.fillRect(8,8,w/2-12,h/2-12); x.fillRect(w/2+4,h/2+4,w/2-12,h/2-12);
  x.fillStyle='#d8d2e8'; x.fillRect(w/2+4,8,w/2-12,h/2-12); x.fillRect(8,h/2+4,w/2-12,h/2-12);
  x.strokeStyle='#8c84ac'; x.lineWidth=5; x.strokeRect(2,2,w-4,h-4); x.beginPath(); x.moveTo(w/2,0); x.lineTo(w/2,h); x.moveTo(0,h/2); x.lineTo(w,h/2); x.stroke();
  x.strokeStyle='#e0b84a'; x.lineWidth=3; x.beginPath(); x.moveTo(w/2,h/2-34); x.lineTo(w/2+34,h/2); x.lineTo(w/2,h/2+34); x.lineTo(w/2-34,h/2); x.closePath(); x.stroke(); }));

// tablones del puente: colores planos con juntas oscuras
export const plankTex=()=>once('plank',()=>{ const R=rng(3); return canvasTex(64,128,(x,w,h)=>{ for(let i=0;i<4;i++){ x.fillStyle=`hsl(${24+R()*6},${34+R()*8}%,${34+R()*8}%)`; x.fillRect(i*16,0,16,h); } x.fillStyle='#2a1a28'; for(let j=0;j<4;j++)x.fillRect(0,j*32,w,2); for(let i=1;i<4;i++)x.fillRect(i*16-1,0,2,h); }); });

// corteza: base oscura violácea y vetas verticales estilizadas de bajo contraste
export const barkTex=()=>once('bark',()=>{ const R=rng(11); return canvasTex(128,128,(x,w,h)=>{ x.fillStyle='#2b2032'; x.fillRect(0,0,w,h); for(let i=0;i<9;i++){ const px=R()*w, ww=3+R()*7; x.fillStyle=i%3?'#3a2c42':'#1f1626'; x.fillRect(px,0,ww,h); } x.fillStyle='#4f3d58'; for(let i=0;i<6;i++){ x.fillRect(R()*w,R()*h,2,h*.25+R()*h*.3); } }); });

// suelo del bosque / roca facetada: base oscura de bajo contraste (parches grandes y planos)
export const groundTex=()=>once('ground',()=>{ const R=rng(21); return canvasTex(128,128,(x,w,h)=>{ x.fillStyle='#34304a'; x.fillRect(0,0,w,h); for(let i=0;i<14;i++){ x.fillStyle=i%2?'#3b3756':'#2e2a42'; x.beginPath(); x.ellipse(R()*w,R()*h,14+R()*22,8+R()*14,R()*3,0,7); x.fill(); } }); });

// cinta del sendero luminoso: banda turquesa con núcleo claro y marcas de runa (se repite a lo largo, V)
export const pathTex=()=>once('path',()=>canvasTex(64,128,(x,w,h)=>{ x.clearRect(0,0,w,h); const g=x.createLinearGradient(0,0,w,0); g.addColorStop(0,'rgba(255,214,120,0)'); g.addColorStop(.22,'rgba(255,200,90,.6)'); g.addColorStop(.5,'rgba(255,244,200,.95)'); g.addColorStop(.78,'rgba(255,200,90,.6)'); g.addColorStop(1,'rgba(255,214,120,0)'); x.fillStyle=g; x.fillRect(0,0,w,h);
  x.fillStyle='rgba(90,50,10,.55)'; for(let j=0;j<2;j++){ x.fillRect(w/2-9,j*64+8,18,3); x.fillRect(w/2-3,j*64+8,6,16); } }));

// ---- Interior de nave: paneles de acero azul-grisáceo con franja naranja y LEDs, en la paleta de las piezas (casco/cabina) ----
export const shipWall=()=>once('swall',()=>{ const R=rng(31); return canvasTex(256,256,(x,w,h)=>{ x.fillStyle='#808899'; x.fillRect(0,0,w,h);
  for(let i=0;i<2;i++)for(let j=0;j<2;j++){ x.fillStyle=(i+j)%2?'#8a92a3':'#767e90'; x.fillRect(i*128+5,j*128+5,118,118); x.strokeStyle='#4a5162'; x.lineWidth=3; x.strokeRect(i*128+5,j*128+5,118,118);
    x.fillStyle='#5a6174'; for(const [a,b] of[[12,12],[110,12],[12,110],[110,110]]){ x.beginPath(); x.arc(i*128+a+5,j*128+b+5,3,0,7); x.fill(); } }
  x.fillStyle='#e8782a'; x.fillRect(0,168,w,10); x.fillStyle='#2b2f3a'; x.fillRect(0,178,w,4); x.fillStyle='#5fe3ff'; for(let i=0;i<5;i++)x.fillRect(20+i*48+R()*6,196,10,4); }); });
export const shipFloor=()=>once('sfloor',()=>canvasTex(256,256,(x,w,h)=>{ x.fillStyle='#2f3441'; x.fillRect(0,0,w,h);
  for(let i=0;i<2;i++)for(let j=0;j<2;j++){ x.fillStyle=(i+j)%2?'#363c4b':'#2b303c'; x.fillRect(i*128+3,j*128+3,122,122); x.strokeStyle='#14171e'; x.lineWidth=4; x.strokeRect(i*128+3,j*128+3,122,122);
    x.strokeStyle='#4b5366'; x.lineWidth=2; for(let k=-128;k<256;k+=16){ x.beginPath(); x.moveTo(i*128+k,j*128+128); x.lineTo(i*128+k+128,j*128); x.stroke(); } x.clearRect(0,0,0,0); }
  x.fillStyle='#e8a22a'; for(let i=0;i<8;i++){ x.fillRect(i*32,0,16,5); x.fillRect(i*32+16,h-5,16,5); } }));
export const shipCeil=()=>once('sceil',()=>canvasTex(128,128,(x,w,h)=>{ x.fillStyle='#4a5062'; x.fillRect(0,0,w,h); x.strokeStyle='#2c313d'; x.lineWidth=3; x.strokeRect(2,2,w-4,h-4); x.beginPath(); x.moveTo(w/2,0); x.lineTo(w/2,h); x.moveTo(0,h/2); x.lineTo(w,h/2); x.stroke();
  x.fillStyle='#69718a'; for(const a of[16,112])for(const b of[16,112]){ x.beginPath(); x.arc(a,b,3,0,7); x.fill(); } }));
