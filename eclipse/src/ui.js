import {SKILLS} from './player.js';
import {xpFor} from './data.js';
const $=id=>document.getElementById(id);
export class UI {
  constructor(g){ this.g=g; this.floats=[]; this.slots=[]; this.v=new (g.THREE.Vector3)();
    const bar=$('skills'); SKILLS.forEach((s,i)=>{ const d=document.createElement('div'); d.className='slot'; d.title=s.name; d.innerHTML=`<span class=ic>${s.icon}</span><i class=cd></i><b>${s.key}</b><em class=nm>${s.name}</em>`; bar.appendChild(d); this.slots.push(d); });
    const u=document.createElement('div'); u.className='slot ult'; u.innerHTML='<span class=ic>🌑</span><i class=cd></i><b>Q</b><em class=nm>Eclipse</em>'; bar.appendChild(u); this.slots.push(u);
    const dg=document.createElement('div'); dg.className='slot dodge'; dg.innerHTML='<span class=ic>💨</span><i class=cd></i><b>␣</b><em class=nm>Esquiva</em>'; bar.appendChild(dg); this.slots.push(dg);
    this.bossE=null; this.msgT=0; }
  float(p,text,cls,h=2,crit){ const el=document.createElement('div'); el.className='fl '+(cls||''); el.textContent=text; $('floats').appendChild(el);
    this.floats.push({el,x:p.x+(Math.random()-.5)*.8,y:p.y+(h||2)*.9,z:p.z+(Math.random()-.5)*.8,t:0,vy:2.5+(crit?1:0)}); if(this.floats.length>60){const o=this.floats.shift();o.el.remove();} }
  msg(t){ const m=$('msg'); m.textContent=t; m.classList.remove('show'); void m.offsetWidth; m.classList.add('show'); }
  pulse(i){ const s=this.slots[i]; if(!s)return; s.classList.remove('pulse'); void s.offsetWidth; s.classList.add('pulse'); }
  hurt(){ const h=$('hurt'); h.style.opacity=.9; setTimeout(()=>h.style.opacity=0,120); }
  flash(){ const h=$('flash'); h.style.opacity=.85; setTimeout(()=>h.style.opacity=0,220); }
  boss(e){ this.bossE=e; $('boss').style.display='block'; $('bossname').textContent=e.def_.name; }
  death(on){ $('death').style.display=on?'flex':'none'; }
  victory(){ $('victory').style.display='flex'; }
  update(dt){ const g=this.g,P=g.player,cam=g.camera;
    $('hp').style.width=Math.max(0,P.hp/P.stats.maxHp*100)+'%'; $('hpt').textContent=Math.ceil(P.hp)+' / '+P.stats.maxHp;
    $('en').style.width=P.en/P.stats.maxEn*100+'%'; $('ent').textContent=Math.floor(P.en);
    $('lvl').textContent=P.level; $('xp').style.width=(P.level>=20?100:P.xp/xpFor(P.level)*100)+'%'; $('ult').style.width=P.ult+'%';
    P.cds.forEach((c,i)=>{ const s=this.slots[i]; s.querySelector('.cd').style.height=(c/SKILLS[i].cd*100)+'%'; s.classList.toggle('lack',P.en<SKILLS[i].cost); });
    const u=this.slots[4]; u.classList.toggle('ready',P.ult>=100); u.querySelector('.cd').style.height=(100-P.ult)+'%';
    this.slots[5].querySelector('.cd').style.height=Math.max(0,P.dodgeCd/.65*100)+'%';
    const e=this.bossE; if(e){ $('bossbar').style.width=Math.max(0,e.hp/e.maxHp*100)+'%'; if(e.dead){ $('boss').style.display='none'; this.bossE=null; } }
    // objetivo
    const bd=Math.round(Math.hypot(P.pos.x-g.ARENA.x,P.pos.z-g.ARENA.z)); $('obj').textContent=g.bossDead?'Guardián derrotado — Fase 1 completada':(e?'Derrota al Guardián del Eclipse':`Objetivo: Arena del Guardián (${bd} m al norte) — limpia campamentos para subir de nivel`);
    // números flotantes
    for(let i=this.floats.length-1;i>=0;i--){ const f=this.floats[i]; f.t+=dt; f.y+=f.vy*dt; f.vy*=.96; this.v.set(f.x,f.y,f.z).project(cam);
      if(f.t>1.1||this.v.z>1){ f.el.remove(); this.floats.splice(i,1); continue; }
      f.el.style.transform=`translate(${(this.v.x*.5+.5)*innerWidth}px,${(-this.v.y*.5+.5)*innerHeight}px) translate(-50%,-50%)`; f.el.style.opacity=Math.min(1,(1.1-f.t)*2.5); }
  }
}
