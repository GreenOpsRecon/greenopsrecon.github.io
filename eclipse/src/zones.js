import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=18';
import {rng, ENEMIES, CAMPS, ARENA} from './data.js?v=18';
// Las 4 zonas del Reino inicial (mapas glTF): malla visual + campo de altura/andabilidad horneado (assets/zones/<key>.bin) + trazado automático (spawn, forja, campamentos, arena del jefe, portal de ascensión…).
export const ZSC=150, ZVR=.75;   // escala horizontal (1 unidad del modelo = 150 m) y relación vertical
const H1=(g,a)=>({grunt:g,archer:a});
export const ZONES=[
 {key:'island',name:'Isla del Despertar',desc:'El claro ancestral con su círculo de piedra. Aquí despiertas.',lvl:[1,3],el:'shadow',hint:[.463,.572],arenaH:[.18,.76],dungeon:'Catacumbas del Alba',pal:{sky:['#1b1642','#7a5aa8','#f0b6a0'],fog:0xb890b8,accent:0xff4fa0},boss:'boss'},
 {key:'lake',name:'Lago de los Espejos',desc:'Aguas turquesa, puentes de piedra y ruinas sumergidas.',lvl:[3,5],el:'ice',hint:[.2,.8],arenaH:[.73,.42],dungeon:'Templo Sumergido',pal:{sky:['#0a2a4a','#3a8ac0','#d8f0ff'],fog:0x9ad0e0,accent:0x5fe8ff},boss:'z1_boss',
  names:{grunt:'Náyade Corrupta',archer:'Lancero del Lago',brute:'Golem de Coral',boss:'Reina del Lago Espejo'},col:[0x2a6a8a,0x8fffe8],weak:{lightning:1.4,fire:1.2},res:{ice:.4}},
 {key:'land',name:'Cumbres Otoñales',desc:'Bosques dorados al pie de montañas nevadas y una sima sin fondo.',lvl:[5,7],el:'fire',hint:[.25,.85],arenaH:[.73,.53],dungeon:'Mina de Hojarasca',pal:{sky:['#3a1a0a','#c0703a','#ffe0a0'],fog:0xe0b080,accent:0xffa030},boss:'z2_boss',
  names:{grunt:'Espantapájaros Ardiente',archer:'Cazador de Hojarasca',brute:'Coloso de Corteza',boss:'Señor del Otoño Eterno'},col:[0x8a4a20,0xffb040],weak:{ice:1.4,impact:1.2},res:{fire:.4}},
 {key:'sky',name:'Cielo de Aethel',desc:'Una isla flotante coronada de nieve. Aquí termina el Reino inicial.',lvl:[6,9],el:'lightning',hint:[.5,.72],arenaH:[.46,.62],dungeon:'Santuario de las Nubes',pal:{sky:['#2a4a9a','#8ab8ff','#fff4e0'],fog:0xd8e8ff,accent:0xffe45a},boss:'z3_boss',
  names:{grunt:'Centinela Nuboso',archer:'Arpista del Viento',brute:'Gárgola de Tormenta',boss:'Serafín del Temporal'},col:[0xa0a8c0,0xfff27a],weak:{shadow:1.4,physical:1.1},res:{lightning:.4}},
];
// enemigos exclusivos de cada zona (derivados de los base) + jefes con kit propio
const KITS=[null,[['cleave','barrage','ring'],['summon','slam'],['meteors','charge']],[['charge','slam','barrage'],['ring','meteors'],['cleave','summon']],[['cleave','charge','ring'],['barrage','summon'],['meteors','slam','charge']]];
const DEC=[null,'wisps','antlers','wings'];
export function registerZones(){ ENEMIES.boss.zone=0; ENEMIES.boss.zkey='z0'; ENEMIES.boss.name='Guardián del Alba Rota';
  for(let i=1;i<4;i++){ const Z=ZONES[i], res={...Z.weak,...Z.res};
    for(const k of['grunt','archer','brute','boss']){ const b=ENEMIES[k], big=k==='brute'||k==='boss';
      ENEMIES[`z${i}_${k}`]={...b,name:Z.names[k],kind:k,region:0,zone:i,zkey:'z'+i,el:Z.el,color:big?Z.col[0]:Z.col[0]+0x101010,accent:Z.col[1],resist:res,hp:k==='boss'?1500+250*i:b.hp,xp:Math.round(b.xp*(1+.25*i)),deco:big?DEC[i]:undefined,
        ...(k==='boss'?{kit:KITS[i],minion:`z${i}_grunt`,scale:2.6}:{})}; } } }
registerZones();
export const zoneMob=(z,kind)=>z?`z${z}_${kind}`:kind;
// ---------------- campo de altura / andabilidad ----------------
export class Field{
  constructor(buf){ const h=new Float32Array(buf,0,8), N=this.N=h[0]|0, q=new Uint16Array(buf,32,N*N*2), F=new Uint8Array(buf,32+N*N*4,N*N);
    this.X0=h[1]; this.X1=h[2]; this.Z0=h[3]; this.Z1=h[4]; const y0=h[5], y1=h[6], ky=ZSC*ZVR, cm=(this.X1-this.X0)/N; this.cs=cm*ZSC;
    const od=this.od=new Float32Array(N*N); this.F=F; const T=this.T=new Float32Array(N*N), G=this.G=new Float32Array(N*N), blocked=this.blocked=new Uint8Array(N*N), Tm=new Float32Array(N*N), Om=new Float32Array(N*N);
    for(let k=0;k<N*N;k++){ Tm[k]=y0+q[k]/65535*(y1-y0); Om[k]=y0+q[N*N+k]/65535*(y1-y0); }
    for(let j=0;j<N;j++)for(let i=0;i<N;i++){ const k=j*N+i, ia=Math.max(0,i-1), ib=Math.min(N-1,i+1), ja=Math.max(0,j-1), jb=Math.min(N-1,j+1);
      const gx=(Tm[j*N+ib]-Tm[j*N+ia])/((ib-ia)*cm), gz=(Tm[jb*N+i]-Tm[ja*N+i])/((jb-ja)*cm), steep=Math.hypot(gx,gz)*ZVR>1.05, obs=Tm[k]-Om[k]>.035;
      od[k]=Tm[k]-Om[k]; blocked[k]=F[k]||obs||steep?1:0; T[k]=Tm[k]*ky; G[k]=(blocked[k]&&!F[k]&&obs?Om[k]:Tm[k])*ky; }
    const b2=new Uint8Array(blocked); for(let j=1;j<N-1;j++)for(let i=1;i<N-1;i++){ const k=j*N+i; if(!blocked[k]&&(blocked[k-1]||blocked[k+1]||blocked[k-N]||blocked[k+N]))b2[k]=1; } this.blocked=b2; let mn=1e9; for(let k=0;k<N*N;k++)if(!F[k]&&T[k]<mn)mn=T[k]; this.minY=mn; }   // margen de 1 celda
  carve(i0,j0,i1,j1,w){ const N=this.N, n=Math.max(Math.abs(i1-i0),Math.abs(j1-j0)); for(let s=0;s<=n;s++){ const ci=Math.round(i0+(i1-i0)*s/n), cj=Math.round(j0+(j1-j0)*s/n); for(let a=-w;a<=w;a++)for(let b=-w;b<=w;b++){ const i=ci+a, j=cj+b; if(i<1||j<1||i>=N-1||j>=N-1)continue; const k=j*N+i; if(!this.F[k]&&this.od[k]<.14)this.blocked[k]=0; } } }
  fx(x){ return (x/ZSC-this.X0)/(this.X1-this.X0)*this.N-.5; } fz(z){ return (z/ZSC-this.Z0)/(this.Z1-this.Z0)*this.N-.5; }
  wx(i){ return (this.X0+(i+.5)/this.N*(this.X1-this.X0))*ZSC; } wz(j){ return (this.Z0+(j+.5)/this.N*(this.Z1-this.Z0))*ZSC; }
  _bil(A,x,z){ const N=this.N, u=Math.min(N-1.001,Math.max(0,this.fx(x))), v=Math.min(N-1.001,Math.max(0,this.fz(z))), i=u|0, j=v|0, a=u-i, b=v-j, k=j*N+i;
    return (A[k]*(1-a)+A[k+1]*a)*(1-b)+(A[k+N]*(1-a)+A[k+N+1]*a)*b; }
  h(x,z){ return this._bil(this.G,x,z); }       // altura del suelo andable
  top(x,z){ return this._bil(this.T,x,z); }     // superficie visible (copas, muros…): para la cámara
  walk(x,z){ const N=this.N, i=Math.round(this.fx(x)), j=Math.round(this.fz(z)); return i>=0&&j>=0&&i<N&&j<N&&!this.blocked[j*N+i]; }
  nearest(x,z,maxR=30){ if(this.walk(x,z))return [x,z]; const c=this.cs; for(let r=1;r*c<=maxR;r++)for(let a=0;a<8*r;a++){ const t=a/(8*r)*6.2832, px=x+Math.cos(t)*r*c, pz=z+Math.sin(t)*r*c; if(this.walk(px,pz))return [px,pz]; } return [x,z]; }
}
// ---------------- trazado automático ----------------
function labelComps(B,N,val){ const comp=new Int32Array(N*N).fill(-1), sizes=[], q=new Int32Array(N*N), D=[[-1,0],[1,0],[0,-1],[0,1],[-1,-1],[1,-1],[-1,1],[1,1]];
  for(let s=0;s<N*N;s++){ if(B[s]!==val||comp[s]>=0)continue; let h=0,t=0,id=sizes.length; q[t++]=s; comp[s]=id; while(h<t){ const k=q[h++], i=k%N, j=(k/N)|0; for(const nb of D){ const ii=i+nb[0], jj=j+nb[1]; if(ii<0||jj<0||ii>=N||jj>=N)continue; const n=jj*N+ii; if(B[n]===val&&comp[n]<0){ comp[n]=id; q[t++]=n; } } } sizes.push(t); }
  return {comp,sizes}; }
function analyse(F,hint){ const N=F.N, B=F.blocked, q=new Int32Array(N*N), {comp,sizes}=labelComps(B,N,0);
  let big=0; sizes.forEach((s,i)=>{ if(s>sizes[big])big=i; });
  const hi=hint[0]*N, hj=hint[1]*N; let best=-1,bd=1e9; for(let k=0;k<N*N;k++){ if(comp[k]!==big)continue; const d=Math.hypot(k%N-hi,((k/N)|0)-hj); if(d<bd){ bd=d; best=k; } }
  // distancia de ruta desde el spawn (BFS 4-vecinos, en celdas) y espacio libre (transformada de distancia chamfer, en celdas)
  const dist=new Float32Array(N*N).fill(-1); let h=0,t=0; q[t++]=best; dist[best]=0; while(h<t){ const k=q[h++], i=k%N, j=(k/N)|0; for(const [di,dj] of [[-1,0],[1,0],[0,-1],[0,1]]){ const ii=i+di,jj=j+dj; if(ii<0||jj<0||ii>=N||jj>=N)continue; const n=jj*N+ii; if(!B[n]&&dist[n]<0){ dist[n]=dist[k]+1; q[t++]=n; } } }
  const bc=labelComps(B,N,1), op=new Float32Array(N*N); for(let k=0;k<N*N;k++)op[k]=B[k]&&bc.sizes[bc.comp[k]]>=80?0:1e4;   // los obstáculos pequeños (rocas) no cuentan para el espacio libre
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){ const k=j*N+i; let v=op[k]; if(i>0)v=Math.min(v,op[k-1]+1); if(j>0){ v=Math.min(v,op[k-N]+1); if(i>0)v=Math.min(v,op[k-N-1]+1.414); if(i<N-1)v=Math.min(v,op[k-N+1]+1.414); } op[k]=v; }
  for(let j=N-1;j>=0;j--)for(let i=N-1;i>=0;i--){ const k=j*N+i; let v=op[k]; if(i<N-1)v=Math.min(v,op[k+1]+1); if(j<N-1){ v=Math.min(v,op[k+N]+1); if(i<N-1)v=Math.min(v,op[k+N+1]+1.414); if(i>0)v=Math.min(v,op[k+N-1]+1.414); } op[k]=v; }
  return {spawn:best,dist,op}; }
function connect(F,hint){ const N=F.N, {comp,sizes}=labelComps(F.blocked,N,0); let big=0; sizes.forEach((s,i)=>{ if(s>sizes[big])big=i; }); const hi=hint[0]*N, hj=hint[1]*N; let hn=-1,bd=1e9; for(let k=0;k<N*N;k++){ if(comp[k]<0)continue; const d=Math.hypot(k%N-hi,((k/N)|0)-hj); if(d<bd){ bd=d; hn=k; } }
  if(hn<0||comp[hn]===big)return; const hx=hn%N, hy=(hn/N)|0; let bn=-1; bd=1e9; for(let k=0;k<N*N;k++){ if(comp[k]!==big)continue; const d=Math.hypot(k%N-hx,((k/N)|0)-hy); if(d<bd){ bd=d; bn=k; } } F.carve(hx,hy,bn%N,(bn/N)|0,2); }   // el claro del spawn queda unido al resto del mapa
export function makeLayout(F,Z,seed){ connect(F,Z.hint); const R=rng(seed), N=F.N, cs=F.cs, {spawn,dist,op}=analyse(F,Z.hint), at=k=>({x:F.wx(k%N),z:F.wz((k/N)|0)}), reach=[]; let maxD=0;
  for(let k=0;k<N*N;k++)if(dist[k]>=0){ reach.push(k); if(dist[k]>maxD)maxD=dist[k]; }
  const dm=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z), pick=(f)=>{ const c=reach.filter(f); return c.length?c[Math.floor(R()*c.length)]:null; }, S=at(spawn), m=v=>v/cs; // m(): metros→celdas
  const near=(p,r0,r1,open)=>{ const c=reach.filter(k=>{ const q=at(k), d=dm(q,p); return d>=r0&&d<=r1&&op[k]>=open; }); return c.length?at(c[Math.floor(R()*c.length)]):at(spawn); };
  const forge=near(S,7,13,m(3.2)), beacon=near(S,3.5,6.5,m(2)), L={spawn:S,forge,beacon};
  // arena del jefe: espacio libre máximo lejos del spawn
  let ar=null, as=-1e9; const ah=[Z.arenaH[0]*N,Z.arenaH[1]*N]; for(const k of reach){ const dh=Math.hypot(k%N-ah[0],((k/N)|0)-ah[1]); if(dh>90||dist[k]*cs<40)continue; const sc=Math.min(op[k],40)-.12*dh; if(sc>as){ as=sc; ar=k; } }   // claro abierto cerca del enclave elegido
  if(ar===null)for(const k of reach){ if(dist[k]<maxD*.38)continue; if(ar===null||op[k]>op[ar])ar=k; }
  const A=at(ar); L.arena={x:A.x,z:A.z,r:Math.max(9,Math.min(24,op[ar]*cs*.8))};
  let gt=null; for(const k of reach){ const q=at(k); if(op[k]<m(3)||dm(q,A)<55)continue; if(!gt||dist[k]>dist[gt])gt=k; } L.gate=gt?at(gt):near(S,30,60,m(3));
  L.dungeon=near(L.gate,45,140,m(3.2)); if(dm(L.dungeon,S)<30)L.dungeon=near(S,40,120,m(3.2));
  const used=[S,A,L.gate,L.dungeon], camps=[], tiers=[['grunt','grunt','grunt','archer'],['grunt','grunt','archer','archer'],['grunt','archer','archer','brute'],['grunt','grunt','brute','archer','archer'],['grunt','brute','brute','archer']];
  const cand=reach.filter(k=>op[k]>=m(2.6)&&dist[k]*cs>25&&dist[k]<maxD*.97).sort(()=>R()-.5); for(const k of cand){ if(camps.length>=5)break; const q=at(k); if(used.some(u=>dm(u,q)<38)||dm(q,A)<A.r+10)continue; camps.push(q); used.push(q); }
  const dsrt=camps.map(c=>({c,d:dist[Math.round(F.fz(c.z))*N+Math.round(F.fx(c.x))]})).sort((a,b)=>a.d-b.d); L.camps=dsrt.map((o,i)=>({x:o.c.x,z:o.c.z,lvl:1+Math.round(i/(Math.max(1,dsrt.length-1))*3),mob:tiers[Math.min(i,4)]}));
  const spots=(n,open,dmin)=>{ const o=[]; let t=0; while(o.length<n&&t++<3000){ const k=reach[Math.floor(R()*reach.length)]; if(op[k]<open)continue; const q=at(k); if(dm(q,S)<dmin||o.some(p=>dm(p,q)<9))continue; o.push(q); } return o; };
  L.chests=spots(4,m(1.8),20); L.nodes=spots(30,m(1.3),8); return L; }
// ---------------- carga (async) ----------------
let ZC=null;
export const zoneCache=()=>ZC;
export async function loadZone(i){ if(ZC&&ZC.i===i)return ZC; if(ZC){ ZC.geo.dispose(); ZC.tex.dispose(); ZC=null; }
  const Z=ZONES[i], base=new URL('../assets/zones/',import.meta.url), [gb,bb]=await Promise.all([fetch(new URL(Z.key+'.glb?v=18',base)).then(r=>r.arrayBuffer()), fetch(new URL(Z.key+'.bin?v=18',base)).then(r=>r.arrayBuffer())]);
  const {acc,pr,T,S,image}=readGlb(gb), P=acc(pr.attributes.POSITION), Nn=acc(pr.attributes.NORMAL), UV=acc(pr.attributes.TEXCOORD_0), I=acc(pr.indices), nv=P.length/3, ky=ZSC*ZVR;
  for(let v=0;v<nv;v++){ P[v*3]=(P[v*3]*S[0]+T[0])*ZSC; P[v*3+1]=(P[v*3+1]*S[1]+T[1])*ky; P[v*3+2]=(P[v*3+2]*S[2]+T[2])*ZSC; let nx=Nn[v*3]/ZSC, ny=Nn[v*3+1]/ky, nz=Nn[v*3+2]/ZSC; const l=Math.hypot(nx,ny,nz)||1; Nn[v*3]=nx/l; Nn[v*3+1]=ny/l; Nn[v*3+2]=nz/l; }
  const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(P,3)); geo.setAttribute('normal',new THREE.BufferAttribute(Nn,3)); geo.setAttribute('uv',new THREE.BufferAttribute(UV,2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(I),1));
  const bmp=await image(), tex=new THREE.Texture(bmp); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true;
  const field=new Field(bb), layout=makeLayout(field,Z,1000+i*77); ZC={i,geo,tex,field,layout}; return ZC; }

const CAMPS0=CAMPS.map(c=>({...c}));
// aplica el trazado a los globales del juego (campamentos; la arena la fija buildWorld). Sin trazado: restaura los campamentos de las regiones procedurales
export function applyLayout(L){ CAMPS.length=0; CAMPS.push(...(L?L.camps:CAMPS0).map(c=>({...c}))); }
