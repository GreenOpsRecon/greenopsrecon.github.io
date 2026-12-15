// Auto-rig: pesos de piel (4 influencias/vértice) para una malla humanoide FUSIONADA y sin huesos.
// Entrada: posiciones (espacio del modelo), color de textura por vértice y una plantilla (spec) con huesos y cápsulas del cuerpo.
//  - Cuerpo: peso gaussiano según la distancia a las cápsulas (relativa a la más cercana → articulaciones suaves).
//  - Tela suelta (capa): vértices fuera de la envolvente del cuerpo → cadena de huesos por altura (arriba pegada al torso, el bajo se mueve libre).
//  - Pelo: se detecta por color (plateado/claro) → cadenas de coleta y mechones laterales; el pelo pegado al cráneo sigue a la cabeza.
const sst=(a,b,x)=>{ const t=Math.min(1,Math.max(0,(x-a)/(b-a))); return t*t*(3-2*t); };
function segD(px,py,pz,a,b){ const x=b[0]-a[0],y=b[1]-a[1],z=b[2]-a[2], L=x*x+y*y+z*z||1; let t=((px-a[0])*x+(py-a[1])*y+(pz-a[2])*z)/L; t=t<0?0:t>1?1:t; return Math.hypot(px-a[0]-x*t,py-a[1]-y*t,pz-a[2]-z*t); }
// reparto por niveles de altura: devuelve [[índiceNivel,peso],...] (nivel 0 = hueso superior)
function levelW(y,lv){ const n=lv.length; if(y>=lv[0])return[[0,1]]; if(y<=lv[n-1])return[[n-1,1]]; for(let i=0;i<n-1;i++) if(y<=lv[i]&&y>=lv[i+1]){ const f=(lv[i]-y)/(lv[i]-lv[i+1]); return[[i,1-f],[i+1,f]]; } return[[0,1]]; }
export function autoSkin({pos,rgb,names,spec}){
  const n=pos.length/3, ix={}; names.forEach((s,i)=>ix[s]=i); const ji=new Uint16Array(n*4), w=new Float32Array(n*4), caps=spec.caps.map(c=>({b:ix[c[0]],a:c[1],e:c[2],r:c[3],arm:spec.cloak.arm.test(c[0]),sk:c[4]==='skirt'}));
  const C=spec.cloak, H=spec.hair, acc=new Map(), add=(b,v)=>{ if(v>1e-4)acc.set(b,(acc.get(b)||0)+v); };
  const headCap=caps.find(c=>c.b===ix[H.head]);
  for(let v=0;v<n;v++){ const x=pos[v*3],y=pos[v*3+1],z=pos[v*3+2]; acc.clear();
    // 1) cuerpo
    let gm=1e9, ga=1e9; const g=caps.map(c=>{ const d=Math.max(0,segD(x,y,z,c.a,c.e)-c.r); if(d<gm)gm=d; if(c.arm&&d<ga)ga=d; return d; });
    const body=new Map(); let bs=0; caps.forEach((c,i)=>{ const k=Math.exp(-(((g[i]-gm)/.04)**2)); if(k>.02){ if(c.sk){ const ls=sst(.95,.6,y)*.4, own=.5+.5*sst(0,.12,Math.abs(x)), L=ix[spec.skirt.L], R=ix[spec.skirt.R]; // faldón: la parte baja sigue a los muslos
        body.set(c.b,(body.get(c.b)||0)+k*(1-ls)); body.set(x<0?L:R,(body.get(x<0?L:R)||0)+k*ls*own); body.set(x<0?R:L,(body.get(x<0?R:L)||0)+k*ls*(1-own)); } else body.set(c.b,(body.get(c.b)||0)+k); bs+=k; } });
    // 2) tela suelta (solo por debajo del cuello)
    const lo=sst(1.05,.8,y), yk=sst(C.yTop,C.yTop-.18,y), cl=Math.max(sst(C.gap0+.03*lo,C.gap1+.04*lo,gm)*(1-sst(-.02,.05,z)*sst(.26,.14,Math.abs(x))),Math.max(sst(-.09,-.18,z),sst(.2,.28,Math.abs(x))*sst(1.1,.9,y)*sst(.02,.07,ga)))*yk*sst(.05,.17,y)*(1-.9*sst(.2,.07,ga)*sst(-.08,.0,z)*sst(.8,1.0,y)*(y<1.58?1:0)); // la tela sobre los brazos sigue al brazo (si no se «pierden»); lo que cuelga por detrás (z<-.1) también es capa // bajo la cadera se exige más separación del cuerpo
    const cw=new Map(); if(cl>0){ const t=sst(-.02,-.14,z)*1, sd=x<0?'L':'R', own=.5+.5*sst(0,.18,Math.abs(x)); // t: espalda vs lateral
      const lw=levelW(y,C.levels); const put=(chain,f)=>{ if(f<=0)return; for(const [li,lwt] of lw){ cw.set(li===0?ix[C.top]:ix[chain[li-1]],(cw.get(li===0?ix[C.top]:ix[chain[li-1]])||0)+lwt*f); } };
      put(C.back,t); put(C[sd],(1-t)*own); put(C[sd==='L'?'R':'L'],(1-t)*(1-own)); }
    for(const [b,k] of body)add(b,k/bs*(1-cl)); for(const [b,k] of cw){ let s=0; for(const q of cw.values())s+=q; add(b,k/s*cl); }
    // 3) pelo (detección por color)
    const r=rgb[v*3],gg=rgb[v*3+1],bb=rgb[v*3+2], mx=Math.max(r,gg,bb), mn=Math.min(r,gg,bb), lum=(r+gg+bb)/3, sat=mx>0?(mx-mn)/mx:0;
    const hair=sst(.5,.62,lum)*(1-sst(.14,.26,sat))*(y>1.1?1:0);
    if(hair>.01){ const gh=Math.max(0,segD(x,y,z,headCap.a,headCap.e)-headCap.r), onHead=1-sst(.025,.075,gh);
      const tail=(1-onHead)*sst(-.04,-.12,z), side=(1-onHead)*(1-tail)*sst(.07,.13,Math.abs(x))*sst(1.72,1.45,y);
      const hw=new Map(); const hd=1-tail-side; if(hd>0)hw.set(ix[H.head],hd);
      if(tail>0){ for(const [li,lwt] of levelW(y,H.levels)){ const bn=li===0?H.head:H.tail[li-1]; hw.set(ix[bn],(hw.get(ix[bn])||0)+lwt*tail); } }
      if(side>0){ const bn=x<0?H.L:H.R; hw.set(ix[bn],(hw.get(ix[bn])||0)+side); }
      for(const [b,k] of acc)acc.set(b,k*(1-hair)); for(const [b,k] of hw)add(b,k*hair); }
    // top-4 normalizado
    const arr=[...acc].sort((p,q)=>q[1]-p[1]).slice(0,4); let s=0; for(const a of arr)s+=a[1]; if(!s){arr.length=0;arr.push([ix[spec.root],1]);s=1;}
    for(let k=0;k<4;k++){ const a=arr[k]; ji[v*4+k]=a?a[0]:0; w[v*4+k]=a?a[1]/s:0; } }
  return {ji,w};
}
