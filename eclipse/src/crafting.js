import {generateItem, RARITY} from './items.js?v=52';
import {CLASSES} from './classes.js?v=52';
// Planos, materiales y fabricación (datos puros + lógica sobre P.save). Persistente vía P.persist().
export const REGIONS=['Reino de las Llanuras','Bosque de los Ancestros','Desierto de las Cenizas','Tierras Heladas','Reino de las Sombras','Ciudadela Celestial','Territorio del Vacío'];
export const MATS={
  hierro:{n:'Mineral de las Llanuras',r:0,i:'🪨',reg:0,src:'Enemigos comunes y Vetas de mineral'},
  fibra:{n:'Fibra Corrupta',r:0,i:'🧵',reg:0,src:'Esbirros y Hongos corruptos'},
  fragmento_sombra:{n:'Fragmento de Sombra',r:1,i:'🔹',reg:0,src:'Acechadores Sombríos y Hongos corruptos'},
  ceniza:{n:'Ceniza Ardiente',r:1,i:'🌋',reg:0,src:'Colosos de Ceniza'},
  fragmento_fuego:{n:'Fragmento de Fuego',r:1,i:'🔥',reg:0,src:'Colosos de Ceniza y Cristales arcanos'},
  mineral_antiguo:{n:'Mineral Antiguo',r:2,i:'⛏',reg:0,src:'Colosos de Ceniza, Vetas de mineral y el Guardián'},
  cristal_arcano:{n:'Cristal Arcano',r:2,i:'💎',reg:0,src:'Cristales arcanos, Colosos de Ceniza y el Guardián'},
  esencia_sombria:{n:'Esencia Sombría',r:3,i:'🌑',reg:0,src:'Guardián del Eclipse (rara en Colosos de Ceniza)'},
  nucleo_eclipse:{n:'Núcleo del Eclipse',r:4,i:'🔮',reg:0,src:'Solo el Guardián del Eclipse'},
  aleacion:{n:'Aleación Arcana',r:2,i:'⚙',reg:0,src:'Fabricación (Plano: Aleación Arcana)'},
  piedra_refuerzo:{n:'Piedra de Refuerzo',r:2,i:'🧿',reg:0,src:'Fabricación (Plano: Piedra de Refuerzo)'},
  nucleo_dragon:{n:'Núcleo de Dragón',r:4,i:'🐉',reg:2,src:'Desierto de las Cenizas (próximamente)'},
  polvo_vacio:{n:'Polvo del Vacío',r:5,i:'🕳',reg:6,src:'Territorio del Vacío (próximamente)'},
};
export const DROPS={}; // DROPS[region][kind] = [[mat,min,max,prob]] (regiones 1-6 las registra regions.js)
export const CATS={weapon:'Armas',armor:'Armaduras',accessory:'Accesorios',char:'Personajes',component:'Componentes',upgrade:'Mejoras',cosmetic:'Cosméticos'};
export const NODES={mena:{n:'Veta de mineral',color:0xa0a8c0,give:[['hierro',2,4,1],['mineral_antiguo',1,1,.18]]},cristal:{n:'Cristal arcano',color:0x7fd6ff,give:[['cristal_arcano',1,2,.7],['fragmento_fuego',1,2,.4]]},hongo:{n:'Hongo corrupto',color:0xb060ff,give:[['fibra',2,4,1],['fragmento_sombra',1,2,.45]]}};
const I=(slot,rarity,o={})=>({kind:'item',slot,rarity,...o});
// src: enemy:{tipo:prob} · boss:1 (solo jefe) · gather:{nodo:prob} · start:1 · region:n (bloqueado hasta Fase 5)
export const BP=[
 {id:'aleacion',n:'Aleación Arcana',cat:'component',r:2,xp:6,t:10,lvl:1,mats:{hierro:8,cristal_arcano:1},out:{kind:'mat',id:'aleacion',n:2},src:{start:1},desc:'Componente: 2 aleaciones para recetas avanzadas.'},
 {id:'piedra',n:'Piedra de Refuerzo',cat:'upgrade',r:2,xp:8,t:20,lvl:1,mats:{hierro:10,ceniza:4},out:{kind:'mat',id:'piedra_refuerzo',n:1},src:{enemy:{grunt:.05}},desc:'Mejora un objeto +1 sin gastar esencia (desde el inventario).'},
 {id:'vanguardia',n:'Arma de la Vanguardia',cat:'weapon',r:2,xp:10,t:15,lvl:1,mats:{hierro:12,fibra:6},out:I('weapon',2),src:{start:1},desc:'Arma rara para tu clase actual.'},
 {id:'colmillo',n:'Colmillo de Ceniza',cat:'weapon',r:4,xp:40,t:60,lvl:3,mats:{ceniza:20,fragmento_fuego:12,mineral_antiguo:6,aleacion:2},out:I('weapon',4,{legend:['inferno'],name:'Colmillo de Ceniza'}),src:{enemy:{brute:.1}},desc:'Arma legendaria: explosiones de fuego al golpear.'},
 {id:'hoja',n:'Hoja del Guardián',cat:'weapon',r:5,xp:90,t:120,lvl:5,mats:{nucleo_eclipse:2,esencia_sombria:5,cristal_arcano:6,mineral_antiguo:8,aleacion:3},out:I('weapon',5,{legend:['vacio','tormenta'],name:'Hoja del Guardián'}),src:{boss:1},desc:'Arma mítica con dos efectos legendarios.'},
 {id:'dragon',n:'Espada Legendaria del Dragón',cat:'weapon',r:4,xp:70,t:100,lvl:6,mats:{nucleo_dragon:5,fragmento_fuego:20,mineral_antiguo:10,cristal_arcano:5},out:I('weapon',4,{legend:['inferno'],name:'Espada Legendaria del Dragón',cls:'warrior'}),src:{region:2},desc:'Arma legendaria del Guerrero. Requiere el Núcleo de Dragón.'},
 {id:'eclipse_helm',n:'Yelmo del Eclipse',cat:'armor',r:3,xp:25,t:40,lvl:2,mats:{esencia_sombria:2,aleacion:2,fibra:10},out:I('helm',3,{set:'eclipse'}),src:{boss:1},desc:'Pieza del Conjunto del Eclipse.'},
 {id:'eclipse_chest',n:'Peto del Eclipse',cat:'armor',r:3,xp:30,t:50,lvl:2,mats:{esencia_sombria:3,aleacion:3,mineral_antiguo:4},out:I('chest',3,{set:'eclipse'}),src:{boss:1},desc:'Pieza del Conjunto del Eclipse.'},
 {id:'eclipse_gloves',n:'Guanteletes del Eclipse',cat:'armor',r:3,xp:22,t:35,lvl:2,mats:{ceniza:10,aleacion:1,fibra:8},out:I('gloves',3,{set:'eclipse'}),src:{enemy:{brute:.07}},desc:'Pieza del Conjunto del Eclipse.'},
 {id:'eclipse_boots',n:'Botas del Eclipse',cat:'armor',r:3,xp:22,t:35,lvl:2,mats:{fragmento_sombra:10,aleacion:1,fibra:8},out:I('boots',3,{set:'eclipse'}),src:{enemy:{brute:.07,archer:.03}},desc:'Pieza del Conjunto del Eclipse.'},
 {id:'eclipse_set',n:'Conjunto completo del Eclipse',cat:'armor',r:4,xp:80,t:150,lvl:6,mats:{nucleo_eclipse:2,esencia_sombria:8,mineral_antiguo:10,cristal_arcano:6,aleacion:6},out:{kind:'items',pieces:['helm','chest','gloves','boots'],set:'eclipse',rarity:4},src:{boss:1},desc:'Las 4 piezas del Eclipse (legendarias) de una vez.'},
 {id:'alba_helm',n:'Yelmo del Alba',cat:'armor',r:3,xp:20,t:30,lvl:1,mats:{hierro:20,fibra:12,aleacion:1},out:I('helm',3,{set:'alba'}),src:{enemy:{grunt:.04,archer:.04}},desc:'Pieza del Conjunto del Alba.'},
 {id:'alba_chest',n:'Peto del Alba',cat:'armor',r:3,xp:24,t:40,lvl:1,mats:{hierro:24,fibra:14,aleacion:2},out:I('chest',3,{set:'alba'}),src:{enemy:{grunt:.04,brute:.05}},desc:'Pieza del Conjunto del Alba.'},
 {id:'alba_cape',n:'Capa del Alba',cat:'armor',r:3,xp:18,t:30,lvl:1,mats:{fibra:20,fragmento_sombra:6,aleacion:1},out:I('cape',3,{set:'alba'}),src:{gather:{hongo:.05}},desc:'Pieza del Conjunto del Alba.'},
 {id:'escudo',n:'Escudo del Vigía',cat:'armor',r:2,xp:12,t:25,lvl:1,mats:{hierro:14,fibra:8},out:I('shield',2),src:{enemy:{grunt:.05}},desc:'Escudo raro.'},
 {id:'amuleto',n:'Amuleto de Ceniza',cat:'accessory',r:3,xp:26,t:45,lvl:2,mats:{ceniza:12,fragmento_fuego:6,cristal_arcano:2},out:I('accessory',3),src:{enemy:{brute:.08}},desc:'Accesorio épico.'},
 {id:'anillo',n:'Anillo Arcano',cat:'accessory',r:2,xp:12,t:20,lvl:1,mats:{cristal_arcano:3,hierro:6},out:I('accessory',2),src:{gather:{cristal:.05}},desc:'Accesorio raro.'},
 {id:'char_solar',n:'Paladín Solar',cat:'char',r:4,xp:100,t:180,lvl:4,mats:{fragmento_fuego:15,cristal_arcano:8,esencia_sombria:4,nucleo_eclipse:1},out:{kind:'char',id:'sun_paladin'},src:{boss:1,enemy:{brute:.04}},desc:'Desbloquea la clase especial Paladín Solar (más vida, armadura y daño).'},
 {id:'char_lich',n:'Nigromante Ascendido',cat:'char',r:5,xp:200,t:240,lvl:8,mats:{esencia_sombria:10,nucleo_eclipse:3,polvo_vacio:8},out:{kind:'char',id:'necro_lich'},src:{region:6},desc:'Desbloquea la clase especial Nigromante Ascendido. Requiere materiales del Vacío.'},
 {id:'cosm_carmesi',n:'Capa Carmesí',cat:'cosmetic',r:2,xp:8,t:15,lvl:1,mats:{fibra:15,ceniza:5},out:{kind:'cosm',id:'carmesi',color:0xc01030},src:{enemy:{grunt:.03}},desc:'Cosmético: tiñe tu capa de carmesí.'},
 {id:'cosm_estelar',n:'Capa Estelar',cat:'cosmetic',r:3,xp:14,t:20,lvl:1,mats:{cristal_arcano:4,fibra:10},out:{kind:'cosm',id:'estelar',color:0x6ad0ff},src:{gather:{cristal:.04}},desc:'Cosmético: capa de color celeste.'},
 {id:'cosm_aura',n:'Aura Dorada',cat:'cosmetic',r:4,xp:30,t:30,lvl:2,mats:{cristal_arcano:6,fragmento_fuego:4},out:{kind:'cosm',id:'aura',color:0xffd36a},src:{boss:1},desc:'Cosmético: aro dorado sobre tu personaje.'},
];
DROPS[0]={grunt:[['hierro',1,2,.6],['fibra',1,1,.4]],archer:[['fibra',1,1,.4],['fragmento_sombra',1,1,.35]],brute:[['ceniza',1,3,.8],['fragmento_fuego',1,2,.5],['mineral_antiguo',1,1,.3],['cristal_arcano',1,1,.25],['esencia_sombria',1,1,.05]],
  boss:[['nucleo_eclipse',1,1,1],['esencia_sombria',2,4,1],['cristal_arcano',2,4,1],['mineral_antiguo',3,6,1],['fragmento_fuego',3,5,1]]};
export const BPM=Object.fromEntries(BP.map(b=>[b.id,b]));
export const MAX_JOBS=2;
export const craftLevel=xp=>1+Math.floor(Math.sqrt(xp/30));
export const bpLocked=()=>false;
export const KINDN={grunt:'Esbirro',archer:'Arquero',brute:'Coloso',boss:'Jefe'};
export function srcText(b){ const s=b.src, o=[]; if(s.start)o.push('Plano inicial'); if(s.boss)o.push('Jefe: '+(s.region?window.__bossName?.(s.region):'Guardián del Eclipse')); if(s.enemy)o.push('Enemigos: '+Object.keys(s.enemy).map(k=>({grunt:'Esbirro del Eclipse',archer:'Acechador Sombrío',brute:'Coloso de Ceniza'})[k]).join(', ')); if(s.gather)o.push('Recolección: '+Object.keys(s.gather).map(k=>NODES[k].n).join(', ')); if(s.region!==undefined&&!s.boss)o.push('Región: '+REGIONS[s.region]); return o.join(' · '); }
// ---- estado persistente (P.save) ----
export function initCrafting(save){ save.bp=save.bp||{aleacion:1,vanguardia:1}; if(!save.mats){ save.mats={hierro:30,fibra:15,cristal_arcano:2}; } save.jobs=save.jobs||[]; save.craftXp=save.craftXp||0; save.log=save.log||[]; save.chars=save.chars||{}; save.cosm=save.cosm||{owned:{},cape:null,aura:false}; }
export const mat=(P,id)=>P.save.mats[id]||0;
export function addMat(P,id,n){ P.save.mats[id]=(P.save.mats[id]||0)+n; }
export const canAfford=(P,b)=>Object.entries(b.mats).every(([k,n])=>mat(P,k)>=n);
export function why(P,b){ if(!P.save.bp[b.id])return 'Plano desconocido'; if(bpLocked(b))return 'Requiere materiales de una región bloqueada'; if(craftLevel(P.save.craftXp)<b.lvl)return 'Requiere nivel de fabricación '+b.lvl; if(P.save.jobs.length>=MAX_JOBS)return 'Cola llena ('+MAX_JOBS+')'; if(!canAfford(P,b))return 'Faltan materiales'; return ''; }
export function discover(P,id){ if(P.save.bp[id])return false; P.save.bp[id]=1; P.persist(); const b=BPM[id]; P.g.ui.msg('PLANO: '+b.n.toUpperCase()); P.g.ui.float(P.pos,'Plano: '+b.n,'loot',2.8,false,RARITY[b.r].color); P.g.fx.ring(P.pos,RARITY[b.r].hex,4,.7); P.g.ui.craftHint?.(); return true; }
export function startCraft(P,id,now=Date.now()){ const b=BPM[id]; if(why(P,b))return false; for(const [k,n] of Object.entries(b.mats))P.save.mats[k]-=n; P.save.jobs.push({bp:id,start:now,end:now+b.t*1000}); P.persist(); return true; }
export const jobDone=(j,now=Date.now())=>now>=j.end;
export function claim(P,ji,now=Date.now()){ const j=P.save.jobs[ji]; if(!j||!jobDone(j,now))return null; const b=BPM[j.bp], o=b.out, cl=craftLevel(P.save.craftXp), res=[];
  const gen=(slot,rarity,extra={})=>{ let r=rarity; if(!extra.fixed&&r<5&&Math.random()<Math.min(.3,cl*.03))r++; const it=generateItem({ilvl:P.level+Math.floor(cl/2),slot,rarity:r,cls:extra.cls||CLASSES[P.cid].base||P.cid,set:extra.set}); if(extra.legend)it.legend=extra.legend.slice(); if(extra.name)it.name=extra.name; it.crafted=true; return it; };
  if(o.kind==='item'){ const it=gen(o.slot,o.rarity,{set:o.set,legend:o.legend,name:o.name,cls:o.cls,fixed:!!o.legend}); P.addItem(it); res.push(it.name); }
  else if(o.kind==='items'){ for(const s of o.pieces){ const it=gen(s,o.rarity,{set:o.set,fixed:true}); P.addItem(it); res.push(it.name); } }
  else if(o.kind==='mat'){ addMat(P,o.id,o.n); res.push(o.n+'× '+MATS[o.id].n); }
  else if(o.kind==='char'){ P.save.chars[o.id]=1; res.push('Clase desbloqueada'); P.g.ui.refreshCards?.(); }
  else if(o.kind==='cosm'){ P.save.cosm.owned[o.id]=o.color; if(o.id==='aura')P.save.cosm.aura=true; else P.save.cosm.cape=o.id; P.recalc(); res.push('Cosmético aplicado'); }
  const before=cl; P.save.craftXp+=b.xp; P.save.jobs.splice(ji,1); P.save.log.unshift({t:now,n:b.n,r:b.r,res:res.join(', ')}); P.save.log.length=Math.min(P.save.log.length,40); P.persist();
  if(craftLevel(P.save.craftXp)>before)P.g.ui.msg('FABRICACIÓN NIVEL '+craftLevel(P.save.craftXp)); return res; }
// ---- drops de materiales y planos ----
export function rollDrops(g,e){ const P=g.player, r=Math.random, lk=1+P.mods.luck, out=[], D=g.dm||{loot:0}, d=e.def_, rg=d.region||0, kind=d.kind||e.type, give=(id,n)=>{ n=Math.max(1,Math.round(n*(1+D.loot))); addMat(P,id,n); out.push([id,n]); };
  const T=[...((DROPS[rg]||DROPS[0])[kind]||[]),...(DROPS[e.type]||[])];
  for(const [id,a,b,p] of T) if(r()<p*(p<1?lk*(1+D.loot*.5):1))give(id,a+Math.floor(r()*(b-a+1)));
  const ck={grunt:.03,archer:.03,brute:.08,boss:.3}[kind]||.03;
  for(const b of BP){ if(P.save.bp[b.id])continue; const c=b.src.enemy&&b.src.enemy[e.type]; if(c&&r()<c*lk){ discover(P,b.id); continue; }
    if(b.src.region===rg&&rg>0&&(b.src.onlyBoss?e.boss&&r()<.45:r()<ck*lk))discover(P,b.id); }
  if(e.boss&&rg>0&&!(P.save.bossKills||{})[rg]&&!P.save.bp['r'+rg+'_weapon'])discover(P,'r'+rg+'_weapon');
  if(e.boss){ const un=BP.filter(b=>b.src.boss&&(b.src.region||0)===rg&&!P.save.bp[b.id]); let got=0; for(const b of un)if(r()<.4){discover(P,b.id);got++;} if(!got&&un.length)discover(P,un[Math.floor(r()*un.length)].id); }
  if(out.length)P.g.ui.float(e.pos,out.map(([id,n])=>MATS[id].i+n).join(' '),'mat',e.h+.6,false,'#ffe9a0'); P.persist(); }
export function gather(g,type){ const P=g.player,N=NODES[type],r=Math.random,out=[]; for(const [id,a,b,p] of N.give) if(r()<p)out.push([id,a+Math.floor(r()*(b-a+1))]); if(!out.length)out.push([N.give[0][0],1]); out.forEach(([id,n])=>addMat(P,id,n));
  g.ui.float(P.pos,out.map(([id,n])=>MATS[id].i+' +'+n+' '+MATS[id].n).join(' · '),'mat',2.6,false,'#ffe9a0');
  for(const b of BP){ if(!P.save.bp[b.id]&&b.src.gather&&b.src.gather[type]&&r()<b.src.gather[type])discover(P,b.id); } P.persist(); }
