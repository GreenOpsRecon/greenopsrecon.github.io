// Mods estilo Warframe: cartas con rango y coste de capacidad que se equipan en Warframe / primaria / secundaria / melé. Datos aquí, lógica en player.js y modui.js.
// cat: 'frame' | 'gun' (primaria y secundaria) | 'melee'. eff: efecto por rango (porcentaje salvo indicación).
export const MODS={
 vit:{n:'Vitalidad',i:'❤',cat:'frame',max:5,cost:4,rar:0,eff:{hp:.12},d:'+12 % vida por rango'},
 redir:{n:'Redirección',i:'🛡',cat:'frame',max:5,cost:4,rar:0,eff:{sh:.14},d:'+14 % escudo por rango'},
 acero:{n:'Fibra de acero',i:'🔩',cat:'frame',max:5,cost:4,rar:0,eff:{armor:.1},d:'+10 % armadura por rango'},
 fluid:{n:'Flujo',i:'💧',cat:'frame',max:5,cost:3,rar:0,eff:{en:.12},d:'+12 % energía máxima por rango'},
 vel:{n:'Ligereza',i:'🪽',cat:'frame',max:5,cost:3,rar:1,eff:{speed:.04},d:'+4 % velocidad por rango'},
 regen:{n:'Condensador',i:'🔋',cat:'frame',max:5,cost:3,rar:1,eff:{enRegen:.15},d:'+15 % regeneración de energía por rango'},
 inten:{n:'Intensificar',i:'🔥',cat:'frame',max:5,cost:6,rar:1,eff:{abDmg:.1},d:'+10 % daño de habilidades por rango'},
 efic:{n:'Eficiencia',i:'♻',cat:'frame',max:5,cost:5,rar:2,eff:{abCost:.06},d:'−6 % coste de habilidades por rango'},
 serr:{n:'Dentado',i:'🎯',cat:'gun',max:5,cost:4,rar:0,eff:{dmg:.2},d:'+20 % daño por rango'},
 rafag:{n:'Ráfaga veloz',i:'⚡',cat:'gun',max:5,cost:5,rar:1,eff:{rate:.07},d:'+7 % cadencia por rango'},
 carg:{n:'Cargador ampliado',i:'📦',cat:'gun',max:5,cost:3,rar:0,eff:{mag:.15},d:'+15 % cargador por rango'},
 recar:{n:'Recarga veloz',i:'🔄',cat:'gun',max:5,cost:3,rar:0,eff:{rel:.12},d:'+12 % velocidad de recarga por rango'},
 prec:{n:'Precisión',i:'🔭',cat:'gun',max:5,cost:3,rar:1,eff:{spread:.15},d:'−15 % dispersión por rango'},
 perf:{n:'Perforante',i:'📍',cat:'gun',max:4,cost:5,rar:2,eff:{pierce:.5},d:'+1 enemigo atravesado cada 2 rangos'},
 multi:{n:'Multidisparo',i:'🔱',cat:'gun',max:4,cost:7,rar:2,eff:{pel:.5},d:'+1 proyectil cada 2 rangos'},
 filo:{n:'Filo',i:'🗡',cat:'melee',max:5,cost:4,rar:0,eff:{dmg:.2},d:'+20 % daño por rango'},
 furia:{n:'Furia',i:'💢',cat:'melee',max:5,cost:5,rar:1,eff:{spd:.1},d:'+10 % velocidad de ataque por rango'},
 alcan:{n:'Alcance',i:'↔',cat:'melee',max:5,cost:3,rar:0,eff:{rng:.1},d:'+10 % alcance por rango'}};
export const MOD_IDS=Object.keys(MODS);
export const SLOTS_PER=8, RAR_NAME=['Común','Poco común','Raro'], RAR_COL=['#c8c8d8','#7fd0ff','#ffd060'];
export const modCost=(id,rank)=>MODS[id].cost+rank;                                   // capacidad que ocupa
export const capacity=lvl=>Math.min(60,24+lvl*2);                                      // capacidad por categoría
export const upgradeCost=(id,rank)=>Math.round(14*(rank+1)*(1+MODS[id].rar*.6));        // esencia para subir de rango
// categoría de mod que admite cada hueco de equipo
export const catOf=slot=>slot==='frame'?'frame':slot==='melee'?'melee':'gun';
export function loadSum(ids,owned){ const o={}; for(const id of ids||[]){ const m=MODS[id], r=(owned[id]||0)+1; if(!m)continue; for(const k in m.eff)o[k]=(o[k]||0)+m.eff[k]*r; } return o; }
export function loadCost(ids,owned){ return (ids||[]).reduce((s,id)=>s+modCost(id,owned[id]||0),0); }
// reparto de mods al derrotar enemigos (rareza ponderada)
export function rollMod(boss){ const w=MOD_IDS.map(id=>[id,[10,5,2][MODS[id].rar]*(boss?(MODS[id].rar+1):1)]), t=w.reduce((s,x)=>s+x[1],0); let r=Math.random()*t; for(const [id,x] of w){ if((r-=x)<=0)return id; } return MOD_IDS[0]; }
