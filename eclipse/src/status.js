// Estados elementales de los enemigos: quemadura, ralentización(hielo), descarga, vulnerabilidad(arcano), maldición(sombra), sangrado.
export const TINT={burn:0xff5a20,bleed:0xc01030,chill:0x3a8aff,curse:0x7a3ac0,vuln:0xc07bff,shock:0xffe45a};
export const newStatus=()=>({burn:0,burnDps:0,chill:0,shock:0,vuln:0,curse:0,bleed:0,bleedDps:0});
export function tickStatus(g,e,dt){ const S=e.status; let tint=0;
  for(const k of Object.keys(TINT)){ if(S[k]>0){ S[k]=Math.max(0,S[k]-dt); if(S[k]>0)tint=TINT[k]; } }
  if(S.burn>0||S.bleed>0){ e.dotAcc=(e.dotAcc||0)+dt; if(e.dotAcc>=.5){ e.dotAcc=0; if(S.burn>0)g.applyDot(e,S.burnDps*.5,'fire'); if(!e.dead&&S.bleed>0)g.applyDot(e,S.bleedDps*.5,'physical'); } }
  e.anim.tint=tint; }
