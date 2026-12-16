// Audio procedural (WebAudio, sin archivos) + ajustes persistentes (volumen, sensibilidad, calidad, sombras).
const KEY='eclipse_cfg', DEF={vol:.6,sens:1,q:1,shadows:true,mute:false,anime:true};
export function loadCfg(test){ let c={}; if(!test){ try{ c=JSON.parse(localStorage.getItem(KEY))||{}; }catch(e){} } return {...DEF,...c}; }
export class Sfx {
  constructor(g){ this.g=g; this.ctx=null; this.amb=null; this.last={}; }
  init(){ if(this.ctx||this.g.TEST)return; const C=window.AudioContext||window.webkitAudioContext; if(!C)return; this.ctx=new C(); this.out=this.ctx.createGain(); this.out.connect(this.ctx.destination); this.apply(); this.ambient(); }
  apply(){ if(this.out)this.out.gain.value=this.g.cfg.mute?0:this.g.cfg.vol; if(this.ctx&&this.ctx.state==='suspended')this.ctx.resume(); }
  ambient(){ const c=this.ctx, o=[55,82.5,110.5].map((f,i)=>{ const x=c.createOscillator(), g=c.createGain(); x.type='sine'; x.frequency.value=f; g.gain.value=.025/(i+1); x.connect(g); g.connect(this.out); x.start(); return x; }); this.amb=o; }
  tone(f,d,type='sine',v=.25,slide=0){ const c=this.ctx, o=c.createOscillator(), g=c.createGain(), t=c.currentTime; o.type=type; o.frequency.setValueAtTime(f,t); if(slide)o.frequency.exponentialRampToValueAtTime(Math.max(30,f*slide),t+d); g.gain.setValueAtTime(v,t); g.gain.exponentialRampToValueAtTime(.001,t+d); o.connect(g); g.connect(this.out); o.start(t); o.stop(t+d); }
  noise(d,v=.3,f=1800){ const c=this.ctx, n=c.sampleRate*d|0, b=c.createBuffer(1,n,c.sampleRate), a=b.getChannelData(0); for(let i=0;i<n;i++)a[i]=(Math.random()*2-1)*(1-i/n); const s=c.createBufferSource(), fl=c.createBiquadFilter(), g=c.createGain(); fl.type='lowpass'; fl.frequency.value=f; g.gain.value=v; s.buffer=b; s.connect(fl); fl.connect(g); g.connect(this.out); s.start(); }
  play(n){ if(!this.ctx||this.g.cfg.mute)return; const t=performance.now(); if(t-(this.last[n]||0)<45)return; this.last[n]=t;
    switch(n){ case 'hit':this.noise(.09,.28,2400); this.tone(160,.08,'square',.12,.5); break; case 'crit':this.noise(.16,.4,3600); this.tone(520,.14,'sawtooth',.15,.4); break;
      case 'hurt':this.tone(110,.22,'sawtooth',.3,.5); this.noise(.12,.25,900); break; case 'kill':this.tone(300,.25,'triangle',.18,.35); break;
      case 'skill':this.noise(.22,.22,1200); this.tone(260,.2,'sine',.15,2); break; case 'dodge':this.noise(.12,.18,5000); break;
      case 'loot':this.tone(880,.12,'sine',.2); this.tone(1320,.18,'sine',.15); break; case 'msg':this.tone(440,.3,'triangle',.18); this.tone(660,.4,'triangle',.14); break;
      case 'shot':this.noise(.05,.16,3200); this.tone(440,.06,'square',.08,.5); break; case 'ui':this.tone(700,.06,'square',.08); break; case 'boss':this.tone(70,.9,'sawtooth',.35,.6); this.noise(.5,.3,500); break; } }
}
export function saveCfg(g){ if(g.TEST)return; try{ localStorage.setItem(KEY,JSON.stringify(g.cfg)); }catch(e){} }
