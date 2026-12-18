import {ENEMIES, CAMPS} from './data.js?v=51';
import {MATS, BP, BPM, NODES, DROPS} from './crafting.js?v=51';
// Las 7 regiones: paleta, enemigos exclusivos (generados), jefe con kit propio, materiales, nodos y planos regionales.
const P=(g,fog,sky,leaf,trunk,rock,accent,prop,trees,rocks)=>({g,fog,sky,leaf,trunk,rock,accent,prop,trees,rocks});
export const REGIONS_DEF=[
 {id:0,name:'Islas del Alba',lvl:[1,9],el:'shadow',desc:'Cuatro islas flotantes unidas por puentes bajo un eclipse eterno. Aquí empieza tu viaje.',pal:P([.28,.45,.3],0xb890b8,['#1b1642','#7a5aa8','#f0b6a0'],[.33,.5,.22],0x4a3328,0x7a7088,0xff4fa0,'tree',170,50),boss:'boss'},
 {id:1,name:'Bosque de los Ancestros',lvl:[1,7],el:'arcane',desc:'Un bosque milenario invadido por una colmena alienígena. Ríos, ruinas olvidadas y cuevas infestadas.',look:'alien',skin:0x7a5a9a,pal:P([.36,.5,.2],0x6a9a7a,['#0a2a2a','#2a6a4a','#b0e0a0'],[.38,.6,.2],0x3a2a20,0x5a6a58,0x7dff9a,'pine',230,40),boss:'r1_boss',
   names:{grunt:'Zángano Xeno',archer:'Espinador Vorax',brute:'Coloso Quitinoso',boss:'La Entidad de la Colmena'},col:[0x4a2a6a,0x5fffd0],weak:{fire:1.5,lightning:1.2}},
 {id:2,name:'Desierto de las Cenizas',lvl:[9,13],el:'fire',desc:'Dunas de vidrio y magma bajo un sol agónico.',pal:P([.1,.55,.45],0xe0a070,['#4a1a0a','#c05a20','#ffd890'],[.12,.5,.35],0x6a4a30,0xa07050,0xff8a3a,'dead',60,90),boss:'r2_boss',
   names:{grunt:'Saqueador de Cenizas',archer:'Arquero de Brasas',brute:'Coloso de Magma',boss:'Wyrm de Ceniza'},col:[0x8a3a20,0xffa030],weak:{ice:1.5,impact:1.2},res:{fire:.3}},
 {id:3,name:'Tierras Heladas',lvl:[13,17],el:'ice',desc:'Ventiscas eternas y gigantes de escarcha.',pal:P([.55,.3,.8],0xc0d8f0,['#102a4a','#6a9ad0','#f0f8ff'],[.55,.3,.85],0x6a6a7a,0xa0b0c8,0x7fd6ff,'pine',190,60),boss:'r3_boss',
   names:{grunt:'Guerrero Escarchado',archer:'Lancero de Hielo',brute:'Gigante de Escarcha',boss:'Reina de la Escarcha'},col:[0x4a7aa0,0xbfeaff],weak:{fire:1.5,impact:1.3},res:{ice:.3}},
 {id:4,name:'Reino de las Sombras',lvl:[17,21],el:'shadow',desc:'Un reino invertido donde la luz teme entrar.',pal:P([.75,.35,.14],0x3a2a4a,['#050210','#2a1048','#7a3a9a'],[.78,.4,.15],0x2a1a30,0x3a3050,0xb060ff,'dead',90,70),boss:'r4_boss',
   names:{grunt:'Sicario Sombrío',archer:'Acechador Umbrío',brute:'Devorador de Sombras',boss:'Soberano de las Sombras'},col:[0x2a1a3a,0xb060ff],weak:{arcane:1.5,fire:1.2},res:{shadow:.3}},
 {id:5,name:'Ciudadela Celestial',lvl:[21,25],el:'lightning',desc:'Una ciudad de mármol y trueno sobre las nubes.',pal:P([.13,.25,.7],0xd8e8ff,['#3a6ad0','#a0c8ff','#fff4d0'],[.12,.4,.7],0xb0a890,0xe0dcc8,0xffe45a,'crystal',60,40),boss:'r5_boss',
   names:{grunt:'Centinela Celestial',archer:'Arpista Fulgurante',brute:'Golem de Trueno',boss:'Arcángel Caído'},col:[0xd0c8a0,0xfff27a],weak:{shadow:1.4,impact:1.2},res:{lightning:.3}},
 {id:6,name:'Territorio del Vacío',lvl:[25,30],el:'arcane',desc:'El fin de toda realidad. Aquí nace el Eclipse.',pal:P([.8,.4,.1],0x2a1040,['#000000','#1a0a38','#6a2a80'],[.85,.5,.3],0x1a0a28,0x2a1840,0xff4fa0,'crystal',80,60),boss:'r6_boss',
   names:{grunt:'Cascarón del Vacío',archer:'Ojo del Vacío',brute:'Horror del Vacío',boss:'Heraldo del Vacío'},col:[0x1a0a2a,0xff4fa0],weak:{lightning:1.4,physical:1.15},res:{arcane:.3}},
];
// kits de ataques del jefe por fase (acumulativos)
const KITS={ r0:[['cleave','slam','charge','barrage'],['ring','summon'],['meteors']],r1:[['cleave','slam','barrage','summon'],['ring'],['meteors','charge']],r2:[['charge','barrage','slam'],['ring','meteors'],['cleave','summon']],
  r3:[['cleave','barrage','ring'],['summon','slam'],['meteors','charge']],r4:[['cleave','charge','summon','barrage'],['ring','slam'],['meteors']],r5:[['charge','ring','meteors'],['cleave','barrage'],['summon','slam']],r6:[['cleave','slam','charge','barrage','ring'],['summon','meteors'],['meteors','ring','charge']]};
const DECO=[0,['antlers','antlers'],['spikes','spikes'],['crystals','crystals'],['wisps','wisps'],['wings','wings'],['halo','halo']];
const EL_NAMES={fire:'Fuego',ice:'Hielo'};
export const MAT_NAMES=[null,[['Corteza Ancestral','🍃'],['Savia Espiritual','🌿'],['Semilla Rúnica','🌰'],['Corazón de Raíz','💚'],['Núcleo del Ent','🌳']],[['Arena Vítrea','🏜'],['Escama de Ceniza','🐍'],['Gema de Magma','🌋'],['Colmillo de Wyrm','🦷'],null],
  [['Fragmento de Escarcha','❄'],['Pelaje Glacial','🐺'],['Cristal de Hielo Eterno','🧊'],['Corazón Helado','💙'],['Núcleo de la Reina','👑']],[['Jirón de Sombra','🌫'],['Hueso Umbrío','🦴'],['Perla de Oscuridad','⚫'],['Alma Atrapada','👻'],['Núcleo del Soberano','🕷']],
  [['Pluma Celestial','🪶'],['Latón Sagrado','🔔'],['Rayo Cristalizado','⚡'],['Halo Fragmentado','😇'],['Núcleo del Arcángel','✨']],[['Polvo Estelar','🌠'],['Fragmento de Vacío','🌀'],['Lágrima del Abismo','💧'],['Esquirla de Realidad','🔷'],null]];
export const matId=(r,k)=>k==='core'?(r===2?'nucleo_dragon':r===6?'polvo_vacio':'core'+r):'m'+r+k;
const NODE_NAMES=[null,['Árbol Espiritual','Cristal de Savia'],['Duna Vítrea','Veta de Magma'],['Escarcha Eterna','Cristal de Hielo'],['Grieta Umbría','Altar de Almas'],['Nube Sólida','Pilar de Rayo'],['Fragmento de Realidad','Grieta Estelar']];
const WEAPON_NAMES=[null,'Báculo del Ent','Fauces del Wyrm','Hoja de la Reina','Guadaña del Soberano','Lanza del Arcángel','Fragmento del Heraldo'], LEG=['inferno','tormenta','vampiro','glacial','vacio'];
export const regMat=(r,k)=>r?matId(r,k):({a:'hierro',b:'fibra',c:'fragmento_fuego',d:'cristal_arcano',core:'nucleo_eclipse'})[k];
export const regionOf=id=>REGIONS_DEF[id];
export const bossType=r=>REGIONS_DEF[r].boss;
export const mobType=(r,kind,z=0)=>r===0?(z?`z${z}_${kind}`:kind):`r${r}_${kind}`;
const VARS={grunt:{run:{n:'Veloz',hp:.6,sp:1.6,dm:.8,sc:.9,accent:0xffe45a,color:0x3f6f4f,weapon:'dagger',deco:'wisps',gait:1.7,lean:.3},shd:{n:'Escudero',hp:1.8,sp:.8,df:30,sc:1.12,accent:0x9aa8b8,color:0x56606e,weapon:'swordshield',gait:.8,resist:{physical:.6,arcane:1.3}}},archer:{snp:{n:'Francotirador',hp:.8,dm:1.7,keepMin:13,keepMax:21,aggro:32,windup:1.1,accent:0xff5a5a,color:0x3a2a3a,deco:'halo',gait:.9}},brute:{ber:{n:'Berserker',hp:.8,sp:1.45,dm:.85,accent:0xff7a3a,color:0x8a2a1a,weapon:'fists',deco:'spikes',horns:true,gait:1.6,lean:.25},war:{n:'Señor de guerra',hp:1.6,dm:1.35,sp:.9,sc:1.15,df:15,accent:0xffd24a,color:0x5a4a1a,weapon:'greatsword',deco:'antlers',horns:true,gait:.85}}};
export function registerRegions(){
  // enemigos base: tipo/ elemento
  const B={grunt:['physical'],archer:['shadow'],brute:['impact'],boss:[null]};
  for(const k of Object.keys(B)){ ENEMIES[k].kind=k; ENEMIES[k].region=0; ENEMIES[k].el=B[k][0]||undefined; }
  ENEMIES.boss.kit=KITS.r0; ENEMIES.boss.minion='grunt';
  for(const R of REGIONS_DEF){ if(R.id===0)continue; const r=R.id;
    for(const k of['grunt','archer','brute','boss']){ const b=ENEMIES[k], res={...(R.weak||{}),...(R.res||{})}, big=k==='brute'||k==='boss';
      ENEMIES[mobType(r,k)]={...b,name:R.names[k],kind:k,region:r,el:R.el,color:big?R.col[0]:R.col[0]+0x101010,accent:R.col[1],resist:res,hp:k==='boss'?1500:b.hp,xp:Math.round(b.xp*(1+.35*r)),
        deco:r===1?({grunt:'antennae',archer:'wings',brute:'carapace',boss:'carapace'})[k]:DECO[r][big?1:0]||DECO[r][0],...(R.look?{look:R.look,skin:R.skin}:{}),...(k==='boss'?{kit:KITS['r'+r],minion:mobType(r,'grunt'),scale:2.6+r*.05}:{}),...(r===1?{alien:({grunt:'humanoid',archer:'winged',brute:'creature',boss:'entity'})[k],scale:({grunt:1,archer:.95,brute:1.4,boss:2.8})[k]}:{})}; }
    // materiales
    const nm=MAT_NAMES[r], reg=r; [['a',0],['b',1],['c',2],['d',3],['core',4]].forEach(([k,rar],i)=>{ if(!nm[i])return; const id=matId(r,k); MATS[id]={n:nm[i][0],r:rar,i:nm[i][1],reg,src:i===0||i===1?`Enemigos y nodos de ${R.name}`:i===2?`Coloso/Nodos raros de ${R.name}`:`Élites y jefe de ${R.name}`}; });
    if(r===2){ MATS.nucleo_dragon.src='Wyrm de Ceniza (jefe del Desierto)'; } if(r===6){ MATS.polvo_vacio.src='Heraldo del Vacío (jefe del Vacío)'; }
    MATS[matId(r,'core')].src=`Solo ${R.names.boss}`;
    // nodos
    const a=matId(r,'a'),b=matId(r,'b'),c=matId(r,'c'); NODES['n'+r+'a']={n:NODE_NAMES[r][0],color:R.pal.accent,give:[[a,2,4,1],[b,1,2,.45]]}; NODES['n'+r+'b']={n:NODE_NAMES[r][1],color:R.pal.accent,give:[[c,1,2,.7],[b,1,3,.5]]};
    const A=matId(r,'a'),Bm=matId(r,'b'),C=matId(r,'c'),Dd=matId(r,'d'),Co=matId(r,'core');
    DROPS[r]={grunt:[[A,1,3,.6],[Bm,1,2,.4]],archer:[[Bm,1,2,.45],[A,1,1,.35]],brute:[[C,1,2,.8],[A,2,3,.6],[Dd,1,1,.25]],boss:[[Co,1,1,1],[Dd,2,4,1],[C,3,5,1],[A,4,7,1],['aleacion',1,2,.6]]};
    // planos regionales
    const core=matId(r,'core'), d=matId(r,'d'), L=LEG[(r-1)%5];
    BP.push({id:`r${r}_weapon`,n:WEAPON_NAMES[r],cat:'weapon',r:4,xp:50+r*15,t:90,lvl:2+r,mats:{[a]:12,[c]:6,[d]:3,[core]:2,aleacion:2},out:{kind:'item',slot:'weapon',rarity:4,legend:[L],name:WEAPON_NAMES[r]},src:{boss:0,region:r,onlyBoss:1},desc:`Arma legendaria de ${R.name}.`},
      {id:`r${r}_armor`,n:`Peto de ${R.name.split(' ').slice(-1)[0]}`,cat:'armor',r:3,xp:30+r*10,t:50,lvl:1+r,mats:{[a]:15,[b]:10,aleacion:2},out:{kind:'item',slot:'chest',rarity:3},src:{region:r},desc:`Pieza de armadura épica de ${R.name}.`},
      {id:`r${r}_acc`,n:`Talismán de ${R.name.split(' ').slice(-1)[0]}`,cat:'accessory',r:3,xp:28+r*10,t:40,lvl:1+r,mats:{[c]:5,[b]:8},out:{kind:'item',slot:'accessory',rarity:3},src:{region:r},desc:`Accesorio épico de ${R.name}.`}); }
  /* ZONA 1 completa: minerales, drops propios de cada criatura, nodos de mineral y recetas (v62) */
  Object.assign(MATS,{
    m1_cuarzo:{n:'Cuarzo Lunar',r:1,i:'💠',reg:1,src:'Vetas de Cuarzo del bosque'}, m1_ambar:{n:'Ámbar Fósil',r:1,i:'🟠',reg:1,src:'Vetas de Cuarzo y Filones de hierro'}, m1_hierro:{n:'Hierro Meteórico',r:2,i:'☄',reg:1,src:'Filones de Hierro Meteórico'}, m1_umbral:{n:'Mineral Umbral',r:3,i:'🌑',reg:1,src:'Filones raros y élites de la Colmena'},
    m1_quitina:{n:'Quitina de Colmena',r:0,i:'🕷',reg:1,src:'Arañas y Soldados de la Colmena'}, m1_veneno:{n:'Glándula de Veneno',r:1,i:'🧪',reg:1,src:'Avispas Aguijón y Arañas'}, m1_ala:{n:'Membrana Alar',r:1,i:'🦇',reg:1,src:'Murciélagos y Avispas'}, m1_gel:{n:'Gel Ácido',r:1,i:'🟢',reg:1,src:'Babas Ácidas'}, m1_hueso:{n:'Hueso Ancestral',r:1,i:'🦴',reg:1,src:'Caídos de las Ruinas'}, m1_escama:{n:'Escama de Dragón',r:3,i:'🐲',reg:1,src:'Dragones de la Colmena y Alfas'}});
  NODES.n1c={n:'Veta de Cuarzo Lunar',color:0x9fe8ff,give:[['m1_cuarzo',2,4,1],['m1_ambar',1,2,.5]]}; NODES.n1d={n:'Filón de Hierro Meteórico',color:0xff9a5a,give:[['m1_hierro',2,3,1],['m1_ambar',1,2,.4],['m1_umbral',1,1,.12]]};
  Object.assign(DROPS,{r1_grunt_spider:[['m1_quitina',1,2,.6],['m1_veneno',1,1,.3]],r1_grunt_bat:[['m1_ala',1,2,.6]],r1_grunt_soldier:[['m1_quitina',1,2,.55],['m1_hierro',1,1,.12]],r1_grunt_fallen:[['m1_hueso',1,2,.65],['m1_ambar',1,1,.2]],
    r1_archer_wasp:[['m1_veneno',1,2,.6],['m1_ala',1,1,.4]],r1_brute_slime:[['m1_gel',2,3,.9],['m1_cuarzo',1,1,.3]],r1_brute_drake:[['m1_escama',1,2,.8],['m1_umbral',1,1,.3],['m1_hierro',1,2,.5]],r1_brute_minotaur:[['m1_hierro',2,3,.9],['m1_umbral',1,1,.4],['m1_hueso',1,2,.5]],r1_brute_orc:[['m1_hierro',1,2,.7],['m1_gel',1,1,.3],['m1_quitina',1,2,.5]],r1_grunt_wight:[['m1_hueso',1,2,.7],['m1_umbral',1,1,.08]],r1_grunt_goblin:[['m1_ambar',1,1,.4],['m1_quitina',1,1,.4]],r1_grunt_kobold:[['m1_cuarzo',1,1,.35],['m1_hueso',1,1,.4]],r1_brute_alpha:[['m1_escama',1,1,.6],['m1_umbral',1,1,.35]],r1_boss:[['m1_umbral',2,3,1],['m1_escama',2,3,1]]});
  BP.push({id:'r1_aleacion',n:'Aleación Meteórica',cat:'component',r:2,xp:12,t:15,lvl:1,mats:{m1_hierro:3,m1_quitina:4},out:{kind:'mat',id:'aleacion',n:2},src:{region:1},desc:'Funde hierro meteórico y quitina en 2 aleaciones arcanas.'},
    {id:'r1_piedra',n:'Piedra de Refuerzo Lunar',cat:'upgrade',r:2,xp:12,t:20,lvl:1,mats:{m1_cuarzo:4,m1_ambar:3},out:{kind:'mat',id:'piedra_refuerzo',n:1},src:{region:1},desc:'Cuarzo y ámbar compactados en una Piedra de Refuerzo.'},
    {id:'r1_chest2',n:'Coraza de Quitina',cat:'armor',r:3,xp:30,t:50,lvl:2,mats:{m1_quitina:10,m1_hierro:4,m1_gel:3},out:{kind:'item',slot:'chest',rarity:3},src:{region:1},desc:'Peto ligero de quitina reforzada.'},
    {id:'r1_acc2',n:'Colgante de Cuarzo Umbral',cat:'accessory',r:3,xp:30,t:40,lvl:2,mats:{m1_cuarzo:6,m1_umbral:2,m1_ala:4},out:{kind:'item',slot:'accessory',rarity:3},src:{region:1},desc:'Talismán que canaliza el mineral umbral.'});
  for(const b of BP)BPM[b.id]=b;
  // planos antiguos ahora obtenibles
  BPM.dragon.src={region:2}; BPM.char_lich.src={region:6};
  /* variantes: mismo comportamiento (kind), otras estadísticas; clave = base+'_'+sufijo */
  for(const [id,b] of Object.entries(ENEMIES)){ const k=b.kind; if(!VARS[k]||id.endsWith('_boss')||b.kind==='boss')continue;
    for(const [s,v] of Object.entries(VARS[k])){ const{n,hp=1,sp=1,dm=1,df=0,sc=1,...o}=v; ENEMIES[id+'_'+s]={...b,...o,name:n+' · '+b.name,hp:Math.round(b.hp*hp),speed:b.speed*sp,dmg:b.dmg*dm,def:b.def+df,scale:(b.scale||1)*sc,xp:Math.round(b.xp*1.4),variant:s,accent:v.accent||b.accent}; } }
  ENEMIES.r1_boss.kitX=1; ENEMIES.r1_boss.kit=[['claw3','leap','spores'],['webline','spiral','summon','claw3'],['blink','spokes','dashchain','meteors']];
  /* especies nuevas de la zona 1: GLB con rig y animaciones propias (clipmodel.js); comparten la IA de su tipo */
  for(const [base,v,clip,n,o] of [['grunt','spider','spider','Araña de la Colmena',{hp:.75,sp:1.3,scale:1.15}],['grunt','bat','bat','Murciélago Sangriento',{hp:.55,sp:1.5,scale:1}],['grunt','soldier','alien','Soldado Alienígena',{hp:1.1,sp:1,scale:1}],['grunt','fallen','skeleton','Caído de las Ruinas',{hp:1.2,sp:.95,scale:1}],
    ['archer','wasp','wasp','Avispa Aguijón',{hp:.9,sp:1.1,scale:1}],['brute','slime','slime','Baba Ácida',{hp:1.2,sp:.8,scale:1.5,dm:.9}],['brute','drake','dragon','Dragón de la Colmena',{hp:1.8,sp:1,scale:1.35,dm:1.2}],
    ['brute','minotaur','minotaur','Minotauro Ancestral',{hp:2.2,sp:.95,scale:1.25,dm:1.3}],['brute','orc','orc','Orco Corrupto',{hp:1.5,sp:.9,scale:1.1,dm:1.1}],['grunt','wight','wight','Espectro Ancestral',{hp:1.1,sp:1.05,scale:1}],['grunt','goblin','goblin','Goblin Saqueador',{hp:.7,sp:1.35,scale:1}],['grunt','kobold','kobold','Kobold Acechador',{hp:.8,sp:1.2,scale:1}]]){
    const b=ENEMIES['r1_'+base]; ENEMIES[`r1_${base}_${v}`]={...b,name:n,clip,alien:undefined,variant:v,scale:o.scale,hp:Math.round(b.hp*o.hp),speed:b.speed*o.sp,dmg:b.dmg*(o.dm||1),xp:Math.round(b.xp*1.3),deco:undefined}; }
  { const b=ENEMIES.r1_brute; ENEMIES.r1_brute_alpha={...b,name:'Alfa de la Colmena',alien:'deity',scale:1.9,hp:Math.round(b.hp*1.6),speed:b.speed*1.15,dmg:b.dmg*1.1,xp:Math.round(b.xp*2.2),variant:'alpha',accent:0xc080ff}; }
}
registerRegions();
if(typeof window!=='undefined')window.__bossName=r=>ENEMIES[bossType(r)]?.name;
// ---- dificultad ----
export const DIFF=[{n:'Normal',hp:1,dmg:1,loot:0,ilvl:0},{n:'Veterano',hp:1.6,dmg:1.25,loot:.25,ilvl:2},{n:'Élite',hp:2.4,dmg:1.6,loot:.5,ilvl:4},{n:'Pesadilla',hp:3.6,dmg:2.1,loot:.9,ilvl:7}];
export const campMobs=(r,c)=>c.mob.map(k=>mobType(r,k));
export const campLevel=(r,c)=>Math.min(REGIONS_DEF[r].lvl[1],REGIONS_DEF[r].lvl[0]+c.lvl-1);

/* con probabilidad p convierte un tipo base en una de sus variantes */
export const variantOf=(t,p=.22)=>{ if(t.startsWith('r1_'))p=Math.max(p,.55); if(Math.random()>p)return t; const o=Object.keys(ENEMIES).filter(k=>k.startsWith(t+'_')&&ENEMIES[k].variant); return o.length?o[Math.floor(Math.random()*o.length)]:t; };
