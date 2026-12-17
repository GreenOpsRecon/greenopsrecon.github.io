// Mapa de la zona 1 (Bosque): usa assets/zones/forest_map.jpg + puntos de interés, caminos y puentes calculados. Se dibuja en el panel Mapa (completo) y en el minimapa del HUD (local).
import {forestCache} from './forest.js?v=51';
import {ZSC} from './zones.js?v=51';
let IMG=null; const img=()=>{ if(!IMG){ IMG=new Image(); IMG.src=new URL('../assets/zones/forest_map.jpg?v=51',import.meta.url).href; } return IMG; };
/* c = canvas; opt.local: radio en m alrededor del jugador (minimapa) o completo si no hay */
export function drawMap(c,g,opt={}){ const A=forestCache(), x=c.getContext('2d'), W=c.width; if(!A||g.region!==1||g.mode==='hub'||g.mode==='instance'){ x.clearRect(0,0,W,c.height); return false; }
  const I=A.isl[0], L=I.layout, EX=I.field.X1*ZSC, P=g.player.pos, im=img(), rad=opt.local||EX, cx=opt.local?P.x:0, cz=opt.local?P.z:0, s=W/(2*rad), X=u=>(u-cx)*s+W/2, Z=u=>(u-cz)*s+W/2;
  x.save(); x.clearRect(0,0,W,W); if(opt.local){ x.beginPath(); x.arc(W/2,W/2,W/2-2,0,7); x.clip(); } x.fillStyle='#0a1418'; x.fillRect(0,0,W,W);
  if(!im.complete)im.addEventListener('load',()=>c.isConnected&&drawMap(c,g,opt),{once:true}); if(im.complete&&im.naturalWidth){ const k=im.naturalWidth/(2*EX); x.globalAlpha=.95; x.drawImage(im,(cx-rad+EX)*k,(cz-rad+EX)*k,2*rad*k,2*rad*k,0,0,W,W); x.globalAlpha=1; }
  x.lineCap='round'; x.lineJoin='round'; x.strokeStyle='rgba(235,200,140,.9)'; x.lineWidth=Math.max(1.5,2.6*s*1.5); for(const p of I.poi.roads){ x.beginPath(); p.forEach((q,i)=>i?x.lineTo(X(q.x),Z(q.z)):x.moveTo(X(q.x),Z(q.z))); x.stroke(); }
  x.strokeStyle='#8a5a30'; x.lineWidth=Math.max(3,4*s*1.5); for(const b of A.br){ x.beginPath(); x.moveTo(X(b.ax),Z(b.az)); x.lineTo(X(b.bx),Z(b.bz)); x.stroke(); }
  const dot=(p,col,r,t)=>{ const px=X(p.x), pz=Z(p.z); if(px<-8||pz<-8||px>W+8||pz>W+8)return; x.fillStyle=col; x.strokeStyle='#000'; x.lineWidth=2; x.beginPath(); x.arc(px,pz,r,0,7); x.fill(); x.stroke(); if(t&&!opt.local){ x.fillStyle='#fff'; x.font='bold 12px sans-serif'; x.textAlign='center'; x.strokeText(t,px,pz-r-4); x.fillText(t,px,pz-r-4); } };
  const R=opt.local?4:6; dot(L.spawn,'#5dff8a',R,'Nave'); dot(L.forge,'#ffd36a',R-1,'Forja'); dot(L.dungeon,'#ff8a3a',R,'Mazmorra'); dot(L.arena,'#ff4a4a',R+1,'Jefe'); dot(L.gate,'#b04aff',R,'Ascensión');
  for(const q of L.caves||[])dot(q,['#5fffd0','#9a7aff','#ff8a4a'][q.i%3],R,'Cueva'); for(const q of L.ruins||[])dot(q,'#ffffff',R,q.name); for(const q of L.camps||[])dot(q,'#c44',2.5);
  const T=g.qm?.last; if(T){ let tx=X(T.x), tz=Z(T.z); if(opt.local){ const dx=tx-W/2, dz=tz-W/2, d=Math.hypot(dx,dz), mx2=W/2-12; if(d>mx2){ tx=W/2+dx/d*mx2; tz=W/2+dz/d*mx2; } } x.fillStyle='#ffd36a'; x.strokeStyle='#000'; x.lineWidth=2; x.beginPath(); x.moveTo(tx,tz-9); x.lineTo(tx+7,tz); x.lineTo(tx,tz+9); x.lineTo(tx-7,tz); x.closePath(); x.fill(); x.stroke(); }
  const mx=X(P.x), mz=Z(P.z); x.translate(mx,mz); x.rotate(-g.player.facing+Math.PI); x.fillStyle='#fff'; x.strokeStyle='#000'; x.lineWidth=2; x.beginPath(); x.moveTo(0,-8); x.lineTo(6,7); x.lineTo(0,4); x.lineTo(-6,7); x.closePath(); x.fill(); x.stroke(); x.restore(); return true; }
