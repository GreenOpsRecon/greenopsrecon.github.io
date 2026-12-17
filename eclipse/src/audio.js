// Audio procedural (WebAudio, sin archivos) + ajustes persistentes (volumen, sensibilidad, calidad, sombras).
const KEY='eclipse_cfg', DEF={vol:.6,sens:1,q:1,shadows:true,mute:false,anime:true,mus:.5};
export function loadCfg(test){ let c={}; if(!test){ try{ c=JSON.parse(localStorage.getItem(KEY))||{}; }catch(e){} } return {...DEF,...c}; }
export class Sfx {
  constructor(g){ this.g=g; this.ctx=null; this.amb=null; this.last={}; }
  init(){ if(this.ctx||this.g.TEST)return; const C=window.AudioContext||window.webkitAudioContext; if(!C)return; this.ctx=new C(); this.out=this.ctx.createGain(); this.out.connect(this.ctx.destination); this.apply(); this.ambient(); this.music(); }
  apply(){ if(this.out)this.out.gain.value=this.g.cfg.mute?0:this.g.cfg.vol; if(this.mus)this.mus.gain.setTargetAtTime(this.g.cfg.mus*(this.mood==='hub'?.7:1),this.ctx.currentTime,.3); if(this.ctx&&this.ctx.state==='suspended')this.ctx.resume(); }
  ambient(){ const c=this.ctx, o=[55,82.5,110.5].map((f,i)=>{ const x=c.createOscillator(), g=c.createGain(); x.type='sine'; x.frequency.value=f; g.gain.value=.025/(i+1); x.connect(g); g.connect(this.out); x.start(); return x; }); this.amb=o; }
  /* música generativa: pad de acordes + bajo + arpegio pentatónico; estado según contexto (nave/calma/combate/jefe), tonalidad por isla/región */
  music(){ const c=this.ctx; this.mus=c.createGain(); this.mus.gain.value=0; this.mus.connect(this.out); this.mood='hub'; this.step=0; this.bar=0; this.nextT=c.currentTime+.3;
    const n=c.sampleRate*.1|0, b=c.createBuffer(1,n,c.sampleRate), a=b.getChannelData(0); for(let i=0;i<n;i++)a[i]=(Math.random()*2-1)*(1-i/n); this.nb=b;
    this.apply(); this.mt=setInterval(()=>this.sched(),200); }
  moodNow(){ const g=this.g; if(g.mode==='hub')return 'hub'; if(g.boss&&!g.boss.dead&&g.boss.aggro)return 'boss'; const P=g.player.pos; let n=0; for(const e of g.enemies)if(!e.dead&&e.aggro&&Math.hypot(e.pos.x-P.x,e.pos.z-P.z)<32)n++; return n>=2?'combat':'calm'; }
  mn(f,t,d,type,v,att=.01){ const c=this.ctx, o=c.createOscillator(), g=c.createGain(); o.type=type; o.frequency.value=f; g.gain.setValueAtTime(0,t); g.gain.linearRampToValueAtTime(v,t+att); g.gain.exponentialRampToValueAtTime(.0001,t+d); o.connect(g); g.connect(this.mus); o.start(t); o.stop(t+d+.05); }
  mh(t,v){ const c=this.ctx, s=c.createBufferSource(), f=c.createBiquadFilter(), g=c.createGain(); s.buffer=this.nb; f.type='highpass'; f.frequency.value=7000; g.gain.value=v; s.connect(f); f.connect(g); g.connect(this.mus); s.start(t); }
  sched(){ const c=this.ctx; if(!c||this.g.cfg.mute||this.g.cfg.mus<=0||!this.g.started)return; const mood=this.moodNow(); if(mood!==this.mood){ this.mood=mood; this.apply(); }
    const spd={hub:.62,calm:.5,combat:.27,boss:.23}[mood], root=[57,50,55,52,48,53,46][Math.min(6,this.g.region>0?this.g.region:(this.g.sz||0))]||57;
    if(this.nextT<c.currentTime)this.nextT=c.currentTime+.05;
    while(this.nextT<c.currentTime+.8){ const t=this.nextT, st=this.step%8, ch=[[0,3,7],[-4,0,3],[-2,2,5],[-7,-3,0]][this.bar%4], f=x=>440*Math.pow(2,(root+x-69)/12), R=Math.random;
      if(st===0){ ch.forEach((x,i)=>{ this.mn(f(x),t,spd*8,'triangle',.05,spd*3); this.mn(f(x+12)*(1+.003*i),t,spd*8,'sine',.03,spd*3); }); this.mn(f(ch[0]-24),t,spd*4,'sine',.12); }
      if(mood!=='hub'&&(st===4||(mood==='boss'&&st%2===0)))this.mn(f(ch[0]-24),t,spd*2,'sine',.1);
      const P=[0,3,5,7,10,12,15,17]; if(R()<{hub:.25,calm:.4,combat:.7,boss:.8}[mood])this.mn(f(ch[0]+P[R()*P.length|0]+12),t,spd*3,mood==='hub'||mood==='calm'?'sine':'square',mood==='calm'||mood==='hub'?.045:.022);
      if(mood==='combat'||mood==='boss'){ if(st%4===0)this.mn(110,t,.18,'sine',.2); this.mh(t,mood==='boss'?.05:.03); if(mood==='boss'&&st%4===2)this.mn(75,t,.25,'sawtooth',.05); }
      this.nextT+=spd; this.step++; if(this.step%8===0)this.bar++; } }
  tone(f,d,type='sine',v=.25,slide=0){ const c=this.ctx, o=c.createOscillator(), g=c.createGain(), t=c.currentTime; o.type=type; o.frequency.setValueAtTime(f,t); if(slide)o.frequency.exponentialRampToValueAtTime(Math.max(30,f*slide),t+d); g.gain.setValueAtTime(v,t); g.gain.exponentialRampToValueAtTime(.001,t+d); o.connect(g); g.connect(this.out); o.start(t); o.stop(t+d); }
  noise(d,v=.3,f=1800){ const c=this.ctx, n=c.sampleRate*d|0, b=c.createBuffer(1,n,c.sampleRate), a=b.getChannelData(0); for(let i=0;i<n;i++)a[i]=(Math.random()*2-1)*(1-i/n); const s=c.createBufferSource(), fl=c.createBiquadFilter(), g=c.createGain(); fl.type='lowpass'; fl.frequency.value=f; g.gain.value=v; s.buffer=b; s.connect(fl); fl.connect(g); g.connect(this.out); s.start(); }
  play(n){ if(!this.ctx||this.g.cfg.mute)return; const t=performance.now(); if(t-(this.last[n]||0)<45)return; this.last[n]=t;
    switch(n){ case 'hit':this.noise(.09,.28,2400); this.tone(160,.08,'square',.12,.5); break; case 'crit':this.noise(.16,.4,3600); this.tone(520,.14,'sawtooth',.15,.4); break;
      case 'hurt':this.tone(110,.22,'sawtooth',.3,.5); this.noise(.12,.25,900); break; case 'kill':this.tone(300,.25,'triangle',.18,.35); break;
      case 'skill':this.noise(.22,.22,1200); this.tone(260,.2,'sine',.15,2); break; case 'dodge':this.noise(.12,.18,5000); break;
      case 'loot':this.tone(880,.12,'sine',.2); this.tone(1320,.18,'sine',.15); break; case 'msg':this.tone(440,.3,'triangle',.18); this.tone(660,.4,'triangle',.14); break;
      case 'w_rifle':this.noise(.05,.16,3200); this.tone(620,.06,'square',.08,.4); break; case 'w_shotgun':this.noise(.22,.45,900); this.tone(90,.2,'sawtooth',.25,.4); break;
      case 'w_sniper':this.noise(.3,.4,1500); this.tone(1400,.25,'sine',.15,.2); this.tone(70,.3,'sawtooth',.3,.5); break; case 'w_lmg':this.noise(.04,.2,1800); this.tone(130,.05,'square',.12); break;
      case 'w_arc':this.tone(900,.18,'sawtooth',.14,.3); this.noise(.1,.2,6000); break; case 'w_cryo':this.tone(1200,.15,'sine',.14,.5); this.noise(.08,.18,7000); break;
      case 'w_pistol':this.noise(.05,.15,3000); this.tone(500,.06,'square',.08,.5); break; case 'w_smg':this.noise(.035,.14,2600); this.tone(330,.04,'square',.08); break;
      case 'w_revolver':this.noise(.2,.4,1100); this.tone(100,.15,'square',.2,.4); break; case 'w_dual':this.noise(.05,.15,3400); this.tone(380,.06,'square',.08,.5); break;
      case 'w_sgp':this.noise(.14,.35,1300); this.tone(120,.12,'sawtooth',.2,.5); break;
      case 'rel_a':this.noise(.03,.15,4000); this.tone(300,.05,'square',.08); break; case 'rel_b':this.tone(520,.04,'square',.1); this.noise(.04,.15,5000); break;
      case 'sw_melee':this.noise(.2,.22,1400); break; case 'sw_sword':this.noise(.12,.2,4200); this.tone(900,.1,'sine',.05,.5); break; case 'sw_hammer':this.noise(.3,.3,700); this.tone(80,.25,'sawtooth',.2,.5); break;
      case 'sw_spear':this.noise(.1,.2,3000); this.tone(400,.08,'triangle',.08,1.6); break; case 'sw_claws':this.noise(.07,.18,5200); break;
      case 'shot':this.noise(.05,.16,3200); this.tone(440,.06,'square',.08,.5); break; case 'ui':this.tone(700,.06,'square',.08); break; case 'boss':this.tone(70,.9,'sawtooth',.35,.6); this.noise(.5,.3,500); break; } }
}
export function saveCfg(g){ if(g.TEST)return; try{ localStorage.setItem(KEY,JSON.stringify(g.cfg)); }catch(e){} }
