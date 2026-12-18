import * as THREE from '../vendor/three.module.min.js';
// Filtro «anime» a pantalla completa: líneas de tinta (discontinuidades de profundidad), gradación (contraste, saturación, sombras violetas / luces cálidas),
// resplandor suave en zonas brillantes y viñeta. Escena → RT (MSAA + profundidad) → pasada final. Se desactiva solo si el dispositivo no lo soporta.
const FS=`uniform sampler2D tC,tD; uniform vec2 px; uniform float near,far,ink; varying vec2 vUv;
float lin(float d){ float z=d*2.-1.; return 2.*near*far/(far+near-z*(far-near)); }
vec3 srgb(vec3 x){ return mix(x*12.92,1.055*pow(max(x,vec3(0.)),vec3(1./2.4))-.055,step(.0031308,x)); }
void main(){
  vec3 c=texture2D(tC,vUv).rgb; float d0=lin(texture2D(tD,vUv).x);
  vec2 o=px*1.0; float d1=lin(texture2D(tD,vUv+vec2(o.x,0.)).x), d2=lin(texture2D(tD,vUv-vec2(o.x,0.)).x), d3=lin(texture2D(tD,vUv+vec2(0.,o.y)).x), d4=lin(texture2D(tD,vUv-vec2(0.,o.y)).x);
  float e=(abs(d1+d2-2.*d0)+abs(d3+d4-2.*d0))/d0;                       // 2ª derivada: ignora rampas (suelo), marca siluetas y pliegues
  float line=smoothstep(.1,.26,e)*(1.-smoothstep(28.,75.,d0))*ink;
  vec3 av=(texture2D(tC,vUv+vec2(px.x,0.)).rgb+texture2D(tC,vUv-vec2(px.x,0.)).rgb+texture2D(tC,vUv+vec2(0.,px.y)).rgb+texture2D(tC,vUv-vec2(0.,px.y)).rgb)*.25; c=max(c+(c-av)*.45,0.);   // nitidez (unsharp)
  vec3 gl=vec3(0.); for(int i=0;i<4;i++){ float a=float(i)*1.5708+.785; vec2 s=vec2(cos(a),sin(a))*px*9.; gl+=max(texture2D(tC,vUv+s).rgb-.88,0.); }
  c+=gl*.035*vec3(.9,1.,1.1);
  vec3 col=srgb(c); float lum=dot(col,vec3(.299,.587,.114));
  col=mix(vec3(lum),col,1.14);                                           // saturación
  float gr=smoothstep(.02,.18,col.g-max(col.r,col.b)); col=mix(col,vec3(col.r*1.1+col.g*.1,col.g*.9,col.b*1.12),gr*.55);   /* verdes -> más amarillo-turquesa, menos «césped» plano */
  float lq=floor(lum*5.+.5)/5.; col*=mix(1.,(lq+.04)/(lum+.04),.28);     /* cel-shading: bandas de luz suaves */
  col+=(1.-lum)*vec3(.012,0.,.04)+lum*vec3(.028,.012,0.);                // sombras violetas, luces cálidas
  col=mix(col,col*col*(3.-2.*col),.3);                                   // contraste suave
  col=mix(col,vec3(.05,.03,.09),line*.75);                                // tinta
  col*=1.-.22*pow(length(vUv-.5)*1.25,2.);                               // viñeta
  gl_FragColor=vec4(col,1.); }`;
export class Post{
  constructor(r){ this.r=r; this.on=false; this.rt=null; this.ok=true;
    this.scene=new THREE.Scene(); this.cam=new THREE.OrthographicCamera(-1,1,1,-1,0,1);
    this.mat=new THREE.ShaderMaterial({uniforms:{tC:{value:null},tD:{value:null},px:{value:new THREE.Vector2()},near:{value:.1},far:{value:600},ink:{value:1}},vertexShader:'varying vec2 vUv; void main(){ vUv=uv; gl_Position=vec4(position.xy,0.,1.); }',fragmentShader:FS,depthTest:false,depthWrite:false});
    this.scene.add(new THREE.Mesh(new THREE.PlaneGeometry(2,2),this.mat)); }
  set(v){ const ex=this.r.extensions; this.ok=this.r.capabilities.isWebGL2&&(ex.has('EXT_color_buffer_float')||ex.has('EXT_color_buffer_half_float')); this.on=!!v&&this.ok; if(this.on)this.resize(); }
  resize(){ if(!this.on)return; const s=this.r.getDrawingBufferSize(new THREE.Vector2()); if(this.rt&&this.rt.width===s.x&&this.rt.height===s.y)return; this.rt?.dispose();
    this.rt=new THREE.WebGLRenderTarget(s.x,s.y,{type:THREE.HalfFloatType,samples:matchMedia('(pointer:coarse)').matches?2:4,depthTexture:new THREE.DepthTexture(s.x,s.y)}); this.mat.uniforms.px.value.set(1/s.x,1/s.y); }
  render(scene,camera){ const r=this.r; this.resize(); const u=this.mat.uniforms; u.tC.value=this.rt.texture; u.tD.value=this.rt.depthTexture; u.near.value=camera.near; u.far.value=camera.far;
    r.setRenderTarget(this.rt); r.render(scene,camera); r.setRenderTarget(null); r.render(this.scene,this.cam); }
}
