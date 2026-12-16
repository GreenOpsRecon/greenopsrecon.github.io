import {rng} from './data.js?v=23';
import {CLASSES, CLASS_IDS} from './classes.js?v=23';
// Objetos: generación aleatoria, rarezas, sets, efectos legendarios. Los objetos son datos puros y se guardan en localStorage.
export const RARITY=[
  {id:'common',name:'Común',color:'#b8b8c0',hex:0xb8b8c0,mult:1,w:50,aff:0,ess:2},{id:'uncommon',name:'Poco común',color:'#5dff8a',hex:0x5dff8a,mult:1.15,w:28,aff:1,ess:5},
  {id:'rare',name:'Raro',color:'#4aa8ff',hex:0x4aa8ff,mult:1.35,w:14,aff:2,ess:12},{id:'epic',name:'Épico',color:'#c07bff',hex:0xc07bff,mult:1.6,w:6,aff:3,ess:30},
  {id:'legendary',name:'Legendario',color:'#ffa030',hex:0xffa030,mult:2,w:1.8,aff:3,ess:80},{id:'mythic',name:'Mítico',color:'#ff4fa0',hex:0xff4fa0,mult:2.5,w:.25,aff:4,ess:200}];
export const SLOTS={weapon:{name:'Arma',icon:'⚔',w:18},helm:{name:'Casco',icon:'⛑',w:12},chest:{name:'Pechera',icon:'🦺',w:14},gloves:{name:'Guantes',icon:'🧤',w:11},boots:{name:'Botas',icon:'🥾',w:11},cape:{name:'Capa',icon:'🧣',w:10},shield:{name:'Escudo',icon:'🛡',w:12},accessory:{name:'Accesorio',icon:'💍',w:12}};
export const SLOT_IDS=Object.keys(SLOTS);
const BASE={weapon:{atkFlat:9},helm:{armorFlat:5,hpFlat:14},chest:{armorFlat:9,hpFlat:28},gloves:{armorFlat:3,hpFlat:8},boots:{armorFlat:3,hpFlat:8},cape:{armorFlat:2,hpFlat:12},shield:{armorFlat:7,hpFlat:10},accessory:{}};
const WNOUN={greatsword:'Espadón',dagger:'Dagas',staff:'Bastón',bow:'Arco',scythe:'Guadaña',swordshield:'Espada Sagrada',fists:'Puños de Hierro',tome:'Grimorio'};
const NOUN={helm:'Yelmo',chest:'Peto',gloves:'Guanteletes',boots:'Botas',cape:'Capa',shield:'Escudo',accessory:'Amuleto'};
// afijos: [mín,máx] a ilvl 1
const EL={fire:'Fuego',ice:'Hielo',lightning:'Rayo',arcane:'Arcano',shadow:'Sombra',physical:'Físico',impact:'Impacto'};
export const AFFIX={atk:{n:'Daño',r:[.03,.07],p:'Brutal'},hp:{n:'Vida',r:[.04,.09],p:'Robusto'},armor:{n:'Armadura',r:[.04,.10],p:'Férreo'},crit:{n:'Prob. crítico',r:[.01,.03],p:'Certero',cap:.12},critMul:{n:'Daño crítico',r:[.05,.12],p:'Letal'},
  cdr:{n:'Enfriamientos',r:[.02,.05],p:'Sabio',neg:1,cap:.12},speed:{n:'Velocidad',r:[.02,.05],p:'Veloz',cap:.1},ls:{n:'Robo de vida',r:[.01,.03],p:'Sediento',cap:.06},enRegen:{n:'Regen. energía',r:[.05,.12],p:'Fluido'},ultCharge:{n:'Carga definitiva',r:[.05,.12],p:'Eclipsado'},
  ...Object.fromEntries(Object.entries(EL).map(([k,n])=>['el_'+k,{n:'Daño de '+n,r:[.04,.10],p:{fire:'Ígneo',ice:'Glacial',lightning:'Fulgurante',arcane:'Místico',shadow:'Umbrío',physical:'Afilado',impact:'Demoledor'}[k]}]))};
export const STATNAME={atkFlat:'Ataque',armorFlat:'Armadura',hpFlat:'Vida',barrierT:'Duración de escudos',healPow:'Curación',ultDmg:'Daño de definitiva',summonN:'Invocaciones',summonDmg:'Daño de invocaciones',...Object.fromEntries(Object.entries(AFFIX).map(([k,a])=>[k,a.n]))};
export const fmtStat=(k,v)=>{ const flat=/Flat$/.test(k)||k==='barrierT'||k==='summonN'; return (v>=0?'+':'')+(flat?Math.round(v*10)/10+(k==='barrierT'?' s':''):Math.round(v*1000)/10+'%'); };
// conjuntos
export const SETS={eclipse:{name:'Conjunto del Eclipse',pieces:['helm','chest','gloves','boots'],b2:{atk:.1,crit:.05},b4:{ultDmg:.4,ultCharge:.3,cdr:.08}},
  alba:{name:'Conjunto del Alba',pieces:['helm','chest','cape','gloves','boots'],b2:{hp:.15,armor:.15},b4:{barrierT:3,healPow:.3,ls:.05,hp:.1}}};
export const SET_COLOR={eclipse:'#ff4fa0',alba:'#ffe070'};
// efectos de armas legendarias (se ejecutan en dealToEnemy vía onHit)
export const LEGEND={
  inferno:{name:'Corazón de Dragón',desc:'15% de prob. de provocar una explosión de fuego al golpear.'},
  tormenta:{name:'Heraldo de la Tormenta',desc:'Los críticos lanzan rayos a 2 enemigos cercanos.'},
  vampiro:{name:'Sed Carmesí',desc:'Los críticos te curan un 4% de tu vida máxima.'},
  glacial:{name:'Aliento Invernal',desc:'20% de prob. de ralentizar con hielo; +25% de daño a enemigos ralentizados.'},
  vacio:{name:'Latido del Vacío',desc:'12% de prob. de una explosión de sombra que maldice a los enemigos cercanos.'}};
export const LEGEND_IDS=Object.keys(LEGEND);
const pick=(a,r)=>a[Math.floor(r()*a.length)];
export function rollRarity(r,bonus=0,min=0){ const w=RARITY.map((x,i)=>i>=4?x.w*(1+bonus*4):i>=2?x.w*(1+bonus):x.w); const t=w.reduce((a,b)=>a+b,0); let v=r()*t; for(let i=0;i<w.length;i++){ if((v-=w[i])<0)return Math.max(min,i); } return Math.max(min,0); }
export function rollSlot(r){ const t=SLOT_IDS.reduce((s,k)=>s+SLOTS[k].w,0); let v=r()*t; for(const k of SLOT_IDS){ if((v-=SLOTS[k].w)<0)return k; } return 'weapon'; }
// opts:{ilvl,slot,rarity,cls,set,bonus,min,rand}
export function generateItem(o){
  const r=o.rand||Math.random, ilvl=Math.max(1,o.ilvl||1), ri=o.rarity??rollRarity(r,o.bonus||0,o.min||0), R=RARITY[ri];
  let slot=o.slot||rollSlot(r), set=o.set||null;
  if(!o.slot&&ri>=3&&r()<.35){ set=pick(Object.keys(SETS),r); slot=pick(SETS[set].pieces,r); }
  const cls=slot==='weapon'?(o.cls||pick(CLASS_IDS,r)):null, sc=(1+.12*(ilvl-1))*R.mult, base={};
  for(const k in BASE[slot]) base[k]=Math.round(BASE[slot][k]*sc*10)/10;
  const aff=[], pool=Object.keys(AFFIX); let n=R.aff+(ri>=4&&slot!=='weapon'?1:0); if(slot==='accessory')n+=1;
  while(aff.length<n){ const k=pick(pool,r); if(aff.some(a=>a.k===k))continue; const A=AFFIX[k]; let v=(A.r[0]+r()*(A.r[1]-A.r[0]))*(1+.03*(ilvl-1))*(1+.08*ri); if(A.cap)v=Math.min(v,A.cap); aff.push({k,v:Math.round(v*1000)/1000}); }
  const legend=[]; if(slot==='weapon'&&ri>=4){ const ids=LEGEND_IDS.slice(); for(let i=0;i<(ri>=5?2:1);i++)legend.push(ids.splice(Math.floor(r()*ids.length),1)[0]); }
  const main=aff[0]; const noun=slot==='weapon'?WNOUN[CLASSES[cls].weapon]:NOUN[slot];
  let name=noun; if(legend.length)name=noun+': '+LEGEND[legend[0]].name; else if(set)name=noun+' del '+SETS[set].name.replace('Conjunto del ','').replace('Conjunto de ',''); else { if(main)name=noun+' '+AFFIX[main.k].p; if(ri>=2)name+=' '+pick(['del Eclipse','de Ceniza','del Alba','de las Sombras','del Vacío','del Dragón','del Guardián'],r); }
  return {id:0,name,slot,rarity:ri,ilvl,base,aff,set,legend,cls,upg:0,eq:null};
}
export const MAX_UPG=10;
export const upgCost=it=>Math.round(8*(it.upg+1)*(1+it.rarity*.8)*(1+it.ilvl*.04));
export const dismantleValue=it=>Math.round(RARITY[it.rarity].ess*(1+it.ilvl*.05)*(1+it.upg*.3));
// estadísticas efectivas (con mejoras +6% por nivel)
export function statsOf(it){ const f=1+.06*it.upg, s={}; for(const k in it.base)s[k]=it.base[k]*f; for(const a of it.aff)s[a.k]=(s[a.k]||0)+a.v*f; return s; }
export function gearTotals(items){ const m={}, add=(o)=>{ for(const k in o)m[k]=(m[k]||0)+o[k]; }; const sets={}, legends=[];
  for(const it of items){ add(statsOf(it)); if(it.set)sets[it.set]=(sets[it.set]||0)+1; legends.push(...it.legend); }
  for(const id in sets){ if(sets[id]>=2)add(SETS[id].b2); if(sets[id]>=4)add(SETS[id].b4); }
  return {m,sets,legends}; }
