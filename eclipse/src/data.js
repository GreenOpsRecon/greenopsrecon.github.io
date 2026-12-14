// Datos y utilidades compartidas de PROJECT ECLIPSE
export const ELEMENTS = {
  fire:{name:'Fuego',color:0xff6a2a}, ice:{name:'Hielo',color:0x7fd6ff}, lightning:{name:'Rayo',color:0xffe45a},
  arcane:{name:'Arcano',color:0xc07bff}, shadow:{name:'Sombra',color:0x7a4ac0}, physical:{name:'Físico',color:0xe8e8f0}, impact:{name:'Impacto',color:0xffb35a},
};
export const WORLD_R = 95;
export const ARENA = {x:0, z:-78, r:24};
export const CAMPS = [ // enemigos de zona: tipo y nivel
  {x:-26,z:-24,lvl:1,mob:['grunt','grunt','grunt','archer']},
  {x:30,z:-30,lvl:2,mob:['grunt','grunt','archer','archer']},
  {x:-38,z:-56,lvl:3,mob:['grunt','archer','archer','brute']},
  {x:36,z:-62,lvl:4,mob:['grunt','grunt','brute','archer','archer']},
];
// resist: multiplicador de daño recibido por elemento (>1 debilidad, <1 resistencia)
export const ENEMIES = {
  grunt:{name:'Esbirro del Eclipse',hp:70,def:8,speed:5.2,aggro:17,range:2.6,windup:.5,recover:.9,dmg:15,xp:14,poiseMax:30,
    resist:{ice:1.25}, color:0x6a3c9c, accent:0xc07bff, weapon:'sword', scale:1},
  archer:{name:'Acechador Sombrío',hp:52,def:4,speed:4.6,aggro:22,windup:.7,recover:1.4,dmg:11,xp:16,poiseMax:20,keepMin:7,keepMax:13,
    resist:{impact:1.3,fire:1.2}, color:0x2e5f6a, accent:0x6ee0ff, weapon:'bow', scale:.95},
  brute:{name:'Coloso de Ceniza',hp:300,def:25,speed:3.3,aggro:16,range:4,windup:1.05,recover:1.6,dmg:30,xp:55,poiseMax:110,superArmor:true,
    resist:{fire:.4,lightning:1.4,ice:.8}, color:0x8a4a30, accent:0xff6a2a, weapon:'club', scale:1.65},
  boss:{name:"Guardián del Eclipse",hp:1500,def:30,speed:4.2,aggro:0,windup:1,recover:1,dmg:30,xp:600,poiseMax:1e9,superArmor:true,
    resist:{lightning:1.25,fire:.8,shadow:.5,arcane:.6}, color:0x2a1d3d, accent:0xff4fa0, weapon:'greatsword', scale:2.7, horns:true},
};
export const BOSS_PHASES = [1, .66, .33];
export const playerStats = lvl => ({
  maxHp: 200 + 22*(lvl-1), maxEn: 100 + 5*(lvl-1), atk: 22 + 4.5*(lvl-1), armor: 15 + 3*(lvl-1), crit: .12, critMult: 1.8,
});
export const xpFor = lvl => Math.round(45 * Math.pow(lvl, 1.45));
export const MAX_LVL = 30;
export const enemyScale = lvl => ({hp: 1 + .22*(lvl-1), dmg: 1 + .13*(lvl-1)});
// utilidades
export const clamp = (v,a,b)=>Math.max(a,Math.min(b,v));
export const lerp = (a,b,t)=>a+(b-a)*t;
export const smooth = (a,b,x)=>{const t=clamp((x-a)/(b-a),0,1);return t*t*(3-2*t)};
export const angDiff = (a,b)=>{let d=(b-a)%(Math.PI*2); if(d>Math.PI)d-=Math.PI*2; if(d<-Math.PI)d+=Math.PI*2; return d};
export function rng(seed){let s=seed>>>0;return()=>{s=(s*1664525+1013904223)>>>0;return s/4294967296}}
