/* Cinemática + pantalla de carga real + menú principal. Script clásico: va antes de main.js. */
(()=>{
const $=id=>document.getElementById(id), TEST=location.search.includes('test');
const B=window.BOOT={bytes:0,total:50e6,st:0,label:'Iniciando…',done:false,stage(f,l){ if(f>B.st){ B.st=f; } if(l)B.label=l; },ready(go){ B.go=go; B.done=true; B.label='Nave lista'; }};
if(TEST){ $('intro')?.remove(); return; }
/* progreso real: cuenta los bytes de cada fetch (GLB, bin, etc.) */
const of=window.fetch; window.fetch=async function(...a){ const r=await of.apply(this,a); try{ const c=r.clone(); if(c.body){ const rd=c.body.getReader(); (async()=>{ for(;;){ const o=await rd.read(); if(o.done)break; B.bytes+=o.value.length; } })().catch(()=>{}); } }catch(e){} return r; };
const KEY='eclipse_save_v2', CINE_END=5.9, LOOP_A=6.3, FAST=sessionStorage.getItem('ecl_fast')==='1';
const v=$('iv'), intro=$('intro'); let phase='gate', looped=false, shown=0, lastTick=0, lastLab='', ac=null, hum=null, humG=null, t0=0, end=false;
const hasSave=()=>{ try{ return !!localStorage.getItem(KEY); }catch(e){ return false; } }, had=hasSave();
/* ---- sonido de la pantalla de carga (WebAudio procedural) ---- */
const tone=(f,d,type='sine',vol=.1,f2)=>{ if(!ac)return; const o=ac.createOscillator(),g=ac.createGain(),t=ac.currentTime; o.type=type; o.frequency.setValueAtTime(f,t); if(f2)o.frequency.exponentialRampToValueAtTime(f2,t+d); g.gain.setValueAtTime(vol,t); g.gain.exponentialRampToValueAtTime(.0001,t+d); o.connect(g); g.connect(ac.destination); o.start(t); o.stop(t+d+.02); };
const startHum=()=>{ if(!ac||hum)return; hum=ac.createOscillator(); humG=ac.createGain(); hum.type='sawtooth'; hum.frequency.value=48; const fl=ac.createBiquadFilter(); fl.type='lowpass'; fl.frequency.value=180; humG.gain.value=0; humG.gain.linearRampToValueAtTime(.05,ac.currentTime+1.5); hum.connect(fl); fl.connect(humG); humG.connect(ac.destination); hum.start(); };
const stopHum=()=>{ if(!hum)return; humG.gain.linearRampToValueAtTime(0,ac.currentTime+.6); hum.stop(ac.currentTime+.7); hum=null; };
const chime=()=>{ [523,659,784,1047].forEach((f,i)=>setTimeout(()=>tone(f,.5,'triangle',.14),i*110)); setTimeout(()=>tone(130,1,'sine',.18,60),0); };
/* ---- fases ---- */
const goFull=()=>{ const d=document.documentElement; try{ if(!document.fullscreenElement)(d.requestFullscreen||d.webkitRequestFullscreen)?.call(d)?.catch?.(()=>{}); }catch(e){} try{ screen.orientation?.lock?.('landscape').catch(()=>{}); }catch(e){} };
const toLoad=()=>{ phase='load'; intro.classList.add('ld'); $('skip').style.display='none'; startHum(); tone(220,.5,'sawtooth',.08,880); };
$('gate').onclick=()=>{ if(phase!=='gate')return; goFull(); try{ const C=window.AudioContext||window.webkitAudioContext; ac=new C(); ac.resume?.(); }catch(e){} $('gate').style.display='none'; t0=performance.now();
  const noVid=v.error||v.networkState===3; if(noVid){ toLoad(); return; }
  phase='cine'; if(FAST){ v.currentTime=LOOP_A; toLoad(); looped=true; } else $('skip').style.display='block'; v.volume=1; v.play().catch(()=>{ toLoad(); }); v.onerror=()=>{ if(phase==='cine')toLoad(); }; };
$('skip').onclick=()=>{ v.currentTime=CINE_END; };
const finish=mode=>{ if(end)return; end=true; const fade=setInterval(()=>{ v.volume=Math.max(0,v.volume-.08); if(v.volume<=0)clearInterval(fade); },40); stopHum(); tone(440,.4,'triangle',.12,880); intro.classList.add('out'); setTimeout(()=>{ intro.remove(); v.pause(); },900); B.go?.(); };
$('bCont').onclick=()=>finish('cont');
$('bNew').onclick=()=>{ if(had){ if(!confirm('Ya tienes una partida guardada. ¿Empezar una nueva y BORRAR la anterior?'))return; try{ localStorage.removeItem(KEY); sessionStorage.setItem('ecl_fast','1'); }catch(e){} location.reload(); return; } finish('new'); };
if(!had)$('bCont').disabled=true; if(FAST)$('gate').querySelector('b').textContent='NUEVA PARTIDA';
const loop=()=>{ requestAnimationFrame(loop); if(end)return; const t=v.currentTime||0, dur=v.duration||16;
  if(phase==='cine'&&(t>=CINE_END||v.ended))toLoad();
  if(phase==='load'||phase==='menu'){ if(t>=dur-.1||v.ended){ v.currentTime=LOOP_A; looped=true; v.play().catch(()=>{}); }
    v.volume=Math.max(0,Math.min(.55,(dur-t)/.5*.55,looped&&t>=LOOP_A&&t<LOOP_A+.4?(t-LOOP_A)/.4*.55:1)); }
  if(phase!=='load')return;
  /* progreso mostrado = bytes reales (hasta 85 %) o hitos de la carga, el mayor; suavizado */
  const target=B.done?1:Math.max(Math.min(.85,B.bytes/B.total*.85),Math.min(.99,B.st)); shown+=(target-shown)*.06+.0008*(target>shown); if(shown>target)shown=target;
  const p=Math.min(1,shown), pc=Math.floor(p*100); $('lbf').style.width=pc+'%'; $('lbp').textContent=pc+'%';
  const lab=B.done?'NAVE LISTA':(B.bytes<B.total*.85&&!B.st?'DESCARGANDO · '+(B.bytes/1e6).toFixed(0)+' MB':(B.label||'').toUpperCase()); if(lab!==lastLab){ lastLab=lab; $('lbl').textContent=lab; if(!/DESCARGANDO/.test(lab))tone(660,.12,'square',.05); }
  if(pc>=lastTick+4){ lastTick=pc; tone(300+pc*8,.06,'square',.04); }
  if(B.done&&p>=.995){ phase='menu'; $('lbf').style.width='100%'; $('lbp').textContent='100%'; chime(); intro.classList.add('menu'); } };
loop();
})();
