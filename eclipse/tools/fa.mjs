import sharp from 'sharp';
// rellena el color de los píxeles transparentes con la media de los opacos (evita el borde oscuro al filtrar/mip)
export async function bleed(buf,px){ const {data,info}=await sharp(Buffer.from(buf)).resize(px,px,{fit:'inside'}).ensureAlpha().raw().toBuffer({resolveWithObject:true}); let r=0,g=0,b=0,n=0; for(let i=0;i<data.length;i+=4)if(data[i+3]>128){ r+=data[i]; g+=data[i+1]; b+=data[i+2]; n++; } r=Math.round(r/Math.max(1,n)); g=Math.round(g/Math.max(1,n)); b=Math.round(b/Math.max(1,n));
  for(let i=0;i<data.length;i+=4)if(data[i+3]<=128){ data[i]=r; data[i+1]=g; data[i+2]=b; } return sharp(data,{raw:info}).png({compressionLevel:9}).toBuffer(); }
