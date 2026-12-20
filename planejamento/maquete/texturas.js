"use strict";
/* Materiais feitos por codigo, na placa de video: cor, relevo, sombra de fresta e aspereza.
   Nenhuma imagem baixada. Cada receita vira uma camada de 1024 px que se repete sem emenda. */
const tela = $("tela"), gl = tela.getContext("webgl2", { antialias: false, powerPreference: "high-performance", alpha: false });
if (gl) gl.getExtension("EXT_color_buffer_float");

function compilar(v, f, nome = "") {
  const p = gl.createProgram(), partes = [[gl.VERTEX_SHADER, v], [gl.FRAGMENT_SHADER, f]].map(([t, s]) => { const o = gl.createShader(t); gl.shaderSource(o, "#version 300 es\n" + s); gl.compileShader(o); gl.attachShader(p, o); return o; });
  gl.linkProgram(p); return { p, partes, nome };
}
function concluir(c) {                                        // separado para o driver compilar em paralelo
  if (!gl.getProgramParameter(c.p, gl.LINK_STATUS)) throw new Error(c.nome + ": " + (c.partes.map(o => gl.getShaderInfoLog(o)).join(" ") || gl.getProgramInfoLog(c.p)));
  c.u = {}; for (let i = 0, n = gl.getProgramParameter(c.p, gl.ACTIVE_UNIFORMS); i < n; i++) { const a = gl.getActiveUniform(c.p, i), q = a.name.replace("[0]", ""); c.u[q] = gl.getUniformLocation(c.p, a.name); }
  return c;
}
const V_TELA = `out vec2 vUV; void main(){ vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.); vUV=p*.5+.5; gl_Position=vec4(p,0.,1.); }`;
function novaTextura(alvo, fmt, w, h, camadas, mips, filtro = gl.LINEAR, borda = gl.CLAMP_TO_EDGE) {
  const t = gl.createTexture(), n = mips ? Math.floor(Math.log2(Math.max(w, h))) + 1 : 1; gl.bindTexture(alvo, t);
  alvo === gl.TEXTURE_2D ? gl.texStorage2D(alvo, n, fmt, w, h) : gl.texStorage3D(alvo, n, fmt, w, h, camadas);
  gl.texParameteri(alvo, gl.TEXTURE_MIN_FILTER, mips ? gl.LINEAR_MIPMAP_LINEAR : filtro); gl.texParameteri(alvo, gl.TEXTURE_MAG_FILTER, filtro); gl.texParameteri(alvo, gl.TEXTURE_WRAP_S, borda); gl.texParameteri(alvo, gl.TEXTURE_WRAP_T, borda);
  return t;
}
function anisotropia(alvo, n) { const x = gl.getExtension("EXT_texture_filter_anisotropic"); if (x) gl.texParameterf(alvo, x.TEXTURE_MAX_ANISOTROPY_EXT, Math.min(n, gl.getParameter(x.MAX_TEXTURE_MAX_ANISOTROPY_EXT))); }

// ------------------------------------------------------------ ruido que se repete sem emenda
const G_RUIDO = `
uvec2 _h(uvec2 v){ v=v*1664525u+1013904223u; v.x+=v.y*1664525u; v.y+=v.x*1664525u; v^=v>>16u; v.x+=v.y*1664525u; v.y+=v.x*1664525u; v^=v>>16u; return v; }
vec2 h22(vec2 p,float s){ return vec2(_h(uvec2(ivec2(p)+ivec2(int(s)*37+4096,int(s)*91+8192))))/4294967295.; }
float h21(vec2 p,float s){ return h22(p,s).x; }
float vn(vec2 p,vec2 per,float s){ vec2 i=floor(p),f=p-i; f=f*f*f*(f*(f*6.-15.)+10.); vec2 a=mod(i,per),b=mod(i+1.,per);
  return mix(mix(h21(a,s),h21(vec2(b.x,a.y),s),f.x),mix(h21(vec2(a.x,b.y),s),h21(b,s),f.x),f.y); }
float fb(vec2 uv,vec2 per,float s,int n){ float r=0.,a=.5; for(int i=0;i<n;i++){ r+=a*vn(uv*per,per,s+float(i)); per*=2.; a*=.5; } return r/(1.-pow(.5,float(n))); }
// voronoi: x = distancia ao centro, y = distancia a borda, zw = sorteio da celula
vec4 vo(vec2 uv,vec2 per,float s,float solto){ vec2 p=uv*per,i=floor(p),f=p-i,mb=vec2(0),mg=vec2(0); float m=9.;
  for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y),o=h22(mod(i+g,per),s)*solto+.5*(1.-solto),r=g+o-f; float d=dot(r,r); if(d<m){m=d;mb=g;mg=r;} }
  float e=9.; for(int y=-2;y<=2;y++)for(int x=-2;x<=2;x++){ vec2 g=mb+vec2(x,y),o=h22(mod(i+g,per),s)*solto+.5*(1.-solto),r=g+o-f; if(dot(mg-r,mg-r)>1e-5) e=min(e,dot(.5*(mg+r),normalize(r-mg))); }
  return vec4(sqrt(m),e,h22(mod(i+mb,per),s+7.)); }
// folhas ou laminas soltas: x = distancia normalizada, y = posicao ao longo, zw = sorteio
vec4 lam(vec2 uv,vec2 per,float s,float fino,float rumo){ vec2 p=uv*per,i=floor(p),f=p-i; vec4 q=vec4(9.); for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y),o=h22(mod(i+g,per),s),k=h22(mod(i+g,per),s+3.); float a=(k.x-.5)*rumo,c=cos(a),n=sin(a); vec2 r=f-g-o; r=vec2(c*r.x+n*r.y,c*r.y-n*r.x); r.x+=.25*r.y*r.y*(k.y-.5); float d=length(vec2(r.x*fino/(1.-.7*abs(r.y)),r.y)); if(d<q.x) q=vec4(d,r.y,k); } return q; }
`;
/* nome, metros por repeticao, forca do relevo, receita. A receita escreve c (sRGB), h (0..1) e r (aspereza). */
const RECEITAS = [
  ["reboco", 4.8, .5, `float m=fb(u,vec2(3),1.,6),g=fb(u,vec2(48),2.,3),e=fb(u,vec2(5,2),5.,5); vec4 v=vo(u+.02*vec2(m,g),vec2(5),3.,.9);
    float tr=smoothstep(.011,.0,v.y)*smoothstep(.64,.74,fb(u,vec2(4),9.,3)); h=.5+.22*(m-.5)+.16*(g-.5)-tr*.5; c=vec3(.96,.955,.945)*(.94+.12*(m-.5))-.10*smoothstep(.52,.8,e)*vec3(.7,.85,1.); c*=1.-.30*tr; r=.92;`],
  ["telha", 2.4, 1.7, `vec2 n=vec2(9,6),p=u*n; float cx=floor(p.x),fx=fract(p.x)-.5,capa=step(abs(fx),.31); float py=p.y+(capa>.5?0.:.5),cy=floor(py),fy=fract(py); vec2 id=vec2(mod(cx,n.x)+capa*20.,mod(cy,n.y)); float s=h21(id,1.),q=h21(id,2.);
    float al=capa>.5?.42+.58*(1.-pow(abs(fx)/.31,2.2)):.30*pow((.5-abs(fx))/.19,1.6); al+=(1.-fy)*.20+(q-.5)*.10; float gr=fb(u,vec2(40),3.,3),li=smoothstep(.52,.78,fb(u,vec2(6),6.,5)),su=fb(u,vec2(3),9.,5);
    h=al*.85+.05*gr; c=mix(mix(vec3(.56,.30,.21),vec3(.74,.47,.34),s),vec3(.45,.25,.19),step(.80,q)); c*=.82+.30*gr; c=mix(c,vec3(.35,.33,.28),li*.6); c*=.80+.36*su; c*=mix(.42,1.,smoothstep(.0,.42,al)); c*=mix(.55,1.,smoothstep(1.,.86,fy)); r=.85;`],
  ["tabua", 2.0, .8, `vec2 n=vec2(8,1),p=u*n; float cx=mod(floor(p.x),8.),fx=fract(p.x),s=h21(vec2(cx,3.),1.); vec2 g=vec2(u.x,u.y+s); float ve=fb(g,vec2(64,3),2.,4),fi=fb(g,vec2(128,6),8.,3),no=vo(vec2(u.x,g.y),vec2(8,3),4.,.9).x; float ju=smoothstep(.0,.045,min(fx,1.-fx));
    h=.35+ju*.45+.16*(ve-.5)+.08*fi-.12*smoothstep(.16,.05,no); c=vec3(.88,.84,.78)*(.66+.34*s*.8+.34*ve)*(.80+.28*fi); c*=mix(.35,1.,ju); c*=1.-.45*smoothstep(.15,.04,no); r=.8;`],
  ["pedraBruta", 2.6, 1.3, `vec2 w=u+.012*vec2(fb(u,vec2(9),1.,3),fb(u,vec2(9),2.,3)); vec4 v=vo(w,vec2(6,8),3.,.82); float g=fb(u,vec2(24),5.,5),j=smoothstep(.03,.10,v.y);
    h=j*(.55+.25*v.z+.22*smoothstep(.08,.3,v.y))+.2*(g-.5); c=mix(vec3(.50,.47,.42),vec3(.66,.60,.52),v.z)*(.72+.5*g); c=mix(vec3(.66,.61,.53)*(.8+.3*g),c,j); r=.9;`],
  ["cantaria", 2.4, .8, `vec2 p=u*vec2(3,6); float l=floor(p.y); p.x+=.5*mod(l,2.); vec2 id=vec2(mod(floor(p.x),3.),mod(l,6.)),f=fract(p); vec2 b=min(f,1.-f)/vec2(6,3)*vec2(2.,2.); float j=smoothstep(.004,.02,min(b.x,b.y)),s=h21(id,1.),g=fb(u,vec2(20),3.,5),m=fb(u,vec2(4),6.,4);
    h=.3+j*.5+.18*(g-.5); c=mix(vec3(.62,.58,.51),vec3(.74,.69,.60),s)*(.80+.34*g)*(.88+.22*m); c*=mix(.55,1.,j); r=.86;`],
  ["palha", 1.8, 1.3, `float s=0.,a=0.; for(int i=0;i<3;i++){ float fi=float(i); vec2 q=vec2(u.x+.04*sin(6.2831*(u.y*2.+fi*.3)),u.y); s+=fb(q,vec2(70.+20.*fi,4),fi*5.,3); } s/=3.; float l=fract(u.y*4.),fr=fb(u,vec2(30,8),9.,2); float k=l+.18*fr;
    h=s*.6+.4*(1.-fract(k)); c=mix(vec3(.46,.36,.21),vec3(.80,.69,.45),smoothstep(.32,.68,s)); c*=.72+.28*smoothstep(1.,.75,fract(k)); c*=.85+.3*fb(u,vec2(3),4.,4); r=.95;`],
  ["taipa", 3.0, 1.0, `float m=fb(u,vec2(4),1.,6),g=fb(u,vec2(50),2.,3); vec4 v=vo(u+.03*vec2(m,g),vec2(7),3.,.95); float t=smoothstep(.026,.0,v.y)*smoothstep(.40,.58,fb(u,vec2(3),8.,3)); float f=smoothstep(.755,.80,fb(u,vec2(4),12.,5)); vec2 p=u*vec2(15,9)+.35*vec2(fb(u,vec2(7),14.,2),fb(u,vec2(9),15.,2)); vec2 q=abs(fract(p)-.5); float ri=max(smoothstep(.30,.16,q.x),smoothstep(.26,.12,q.y));
    h=.62+.3*(m-.5)+.15*(g-.5)-.35*t-f*(.42-.28*ri); c=vec3(.93,.88,.82)*(.74+.38*m)*(.88+.22*g); c*=1.-.5*t; c=mix(c,mix(vec3(.30,.22,.15),vec3(.54,.43,.30),ri)*(.7+.5*g),f); r=.96;`],
  ["ferro", 1.0, .4, `float g=fb(u,vec2(30),1.,4),o=smoothstep(.55,.75,fb(u,vec2(8),4.,4)); h=.5+.2*g; c=mix(vec3(.17,.165,.16),vec3(.34,.20,.13),o*.6)*(.8+.4*g); r=.55;`],
  ["pano", 1.0, .35, `float a=fb(u,vec2(256,20),1.,1),b=fb(u,vec2(20,256),3.,1),m=fb(u,vec2(4),2.,6); h=.2*(a+b)+.7*m; c=vec3(.95)*(.88+.05*(a+b))*(.74+.44*m); r=.95;`],
  ["casca", 1.6, 1.5, `vec2 w=vec2(u.x+.05*fb(u,vec2(5,3),1.,4),u.y+.05*fb(u,vec2(9,4),2.,3)); float a=fb(w,vec2(22,4),2.,5),b=1.-abs(fb(w,vec2(14,2),6.,5)-.5)*4.; vec4 v=vo(w,vec2(16,3),5.,.95); float s=smoothstep(.0,.20,v.y); h=.25+.28*s+.35*max(b,0.)+.25*a; c=mix(vec3(.20,.155,.12),vec3(.55,.46,.37),.30*s+.45*a+.28*max(b,0.))*(.78+.4*fb(u,vec2(40,12),9.,3)); c=mix(c,vec3(.43,.47,.34),.35*smoothstep(.55,.75,fb(u,vec2(5),7.,4))); r=.95;`],
  ["cacto", 1.0, 1.2, `float f=fract(u.x*8.)-.5,k=1.-abs(f)*2.; vec2 p=u*vec2(8,14); vec2 q=fract(p)-.5; float e=smoothstep(.10,.03,length(q*vec2(.6,.8))); float g=fb(u,vec2(20),1.,4); h=k*.8+.15*e; c=mix(vec3(.20,.34,.21),vec3(.45,.58,.37),k)*(.8+.35*g); c=mix(c,vec3(.80,.77,.62),e*.7); r=.7;`],
  ["rocha", 6.0, 1.7, `vec2 w=u+.07*vec2(fb(u,vec2(3),1.,5),fb(u,vec2(3),2.,5)); float a=fb(w,vec2(3,6),3.,7),b=1.-abs(fb(w,vec2(3,5),5.,7)-.5)*5.,e=1.-abs(fb(w,vec2(4,9),15.,6)-.5)*4.; vec4 v=vo(w,vec2(3,5),7.,.95); float t=1.-smoothstep(.035,.0,v.y)*smoothstep(.45,.6,fb(u,vec2(4),17.,3)); float g=fb(u,vec2(48),8.,3);
    h=.45*a+.22*max(b,0.)+.16*max(e,0.)+.14*t+.10*v.z+.06*g; c=vec3(.74,.72,.69)*(.50+.40*a+.16*max(b,0.)+.10*max(e,0.))*(.80+.34*g); c*=mix(.6,1.,t); c=mix(c,vec3(.58,.60,.46),.22*smoothstep(.56,.72,fb(u,vec2(7),11.,4))); r=.9;`],
  ["grama", 2.4, 1.1, `float s=0.,q=.5,z=0.; for(int i=0;i<7;i++){ float fi=float(i); vec4 v=lam(u+fi*.137,vec2(20.+3.*fi),fi*3.+1.,7.5,6.28); float fo=smoothstep(.98,.55,v.x); if(fo>.3){ s=.18+.11*fi; q=v.z; z=v.y*.5+.5; } } float g=fb(u,vec2(90),9.,2),m=fb(u,vec2(4),4.,5);
    h=s*.9+.12*g; c=mix(vec3(.24,.25,.13),mix(vec3(.44,.52,.25),vec3(.64,.66,.36),q),smoothstep(0.,.75,s)*(.65+.35*z))*(.78+.34*g)*(.82+.36*m); r=.95;`],
  ["capimSeco", 3.0, 1.1, `float s=0.,q=.5; float m=fb(u,vec2(4),2.,5); for(int i=0;i<5;i++){ float fi=float(i); vec4 v=lam(u+fi*.171,vec2(17.+3.*fi),fi*3.+1.,9.,6.28); if(v.x<.8&&v.w<smoothstep(.30,.66,m)){ s=.30+.12*fi; q=v.z; } } float g=fb(u,vec2(60),1.,3),a=fb(u,vec2(9),13.,5); vec4 p=vo(u,vec2(24),8.,.9); float se=smoothstep(.22,.14,p.x)*step(.92,p.z);
    h=.25*g+.2*a+s*.6+.4*se; c=vec3(.54,.44,.31)*(.62+.45*a)*(.80+.4*g); if(s>0.) c=mix(vec3(.55,.46,.27),vec3(.82,.73,.48),q)*(.55+.6*s)*(.9+.2*g); c=mix(c,vec3(.56,.52,.46)*(.7+.5*p.w),se); r=.95;`],
  ["terra", 3.6, 1.0, `float a=fb(u,vec2(5),1.,6),g=fb(u,vec2(70),2.,3); vec4 p=vo(u+.006*g,vec2(46),3.,.95),b=vo(u+.010*g,vec2(21),5.,.9); float s1=smoothstep(.32,.20,p.x)*step(.80,p.z),s2=smoothstep(.24,.15,b.x)*step(.93,b.z); h=.34*a+.16*g+.16*s1+.28*s2; c=vec3(.66,.52,.37)*(.66+.42*a)*(.82+.36*g); c=mix(c,vec3(.64,.55,.44)*(.7+.5*p.w),s1*.6); c=mix(c,vec3(.56,.51,.44)*(.7+.5*b.w),s2*.85); r=.96;`],
  ["areia", 4.0, .7, `float w=fb(u,vec2(3),1.,4),o=.5+.5*sin(6.2831*(u.y*17.+2.6*w+.9*sin(6.2831*u.x))); float g=fb(u,vec2(110),2.,2); h=.55*o*(.5+w)+.15*g; c=vec3(.90,.82,.65)*(.88+.08*o)*(.90+.2*g); r=.92;`],
  ["neve", 5.0, .5, `float a=fb(u,vec2(5),1.,6),g=fb(u,vec2(90),2.,2); h=a*.8+.1*g; c=vec3(.93,.95,.98)*(.92+.1*a); r=.7;`],
  ["folhedo", 2.2, 1.2, `float s=0.; float g=fb(u,vec2(60),9.,3); vec3 k=vec3(.25,.19,.13)*(.7+.6*g); for(int i=0;i<7;i++){ float fi=float(i); vec4 v=lam(u+fi*.21,vec2(12.+2.*fi),fi*5.+2.,2.5,6.28); if(v.x<.72){ s=.22+.10*fi+.10*(1.-v.x); float ne=1.-.35*smoothstep(.06,.0,abs(v.x-.02)); k=mix(mix(vec3(.33,.23,.14),vec3(.60,.43,.25),v.z),vec3(.37,.41,.22),step(.80,v.w))*(.62+.5*v.w)*(1.12-.4*v.x); } } h=s+.10*g; c=k*(.80+.35*g); r=.95;`],
  ["calcamento", 3.0, 1.5, `vec2 w=u+.010*vec2(fb(u,vec2(8),1.,3),fb(u,vec2(8),2.,3)); vec4 v=vo(w,vec2(13),3.,.78); float g=fb(u,vec2(50),5.,4),j=smoothstep(.025,.10,v.y); h=j*(.5+.3*smoothstep(.06,.36,v.y)+.22*v.z)+.10*g; c=mix(vec3(.50,.47,.43),vec3(.70,.64,.56),v.z)*(.70+.5*g); c=mix(vec3(.31,.27,.21)*(.7+.5*g),c,j); r=mix(.96,.72,j);`],
  ["laje", 3.6, .8, `vec2 w=u+.006*vec2(fb(u,vec2(8),1.,3),fb(u,vec2(8),2.,3)); vec2 p=w*vec2(5,7); float l=floor(p.y); p.x+=.37*mod(l*3.,5.); vec2 id=vec2(mod(floor(p.x),5.),mod(l,7.)),f=fract(p),b=min(f,1.-f)/vec2(5,7); float j=smoothstep(.0008,.0048,min(b.x,b.y)),s=h21(id,1.),g=fb(u,vec2(34),4.,5),m=fb(u,vec2(5),8.,4);
    h=.2+j*(.5+.2*s)+.14*g; c=mix(vec3(.60,.55,.48),vec3(.76,.70,.60),s)*(.76+.36*g)*(.86+.26*m); c=mix(vec3(.38,.34,.27),c,j); r=mix(.95,.74,j);`],
];
const MAT = Object.fromEntries(RECEITAS.map((r, i) => [r[0], i])), ESCALA = RECEITAS.map(r => r[1]), TM = 1024;
let texCor, texRel, texRuido;

function pintarMateriais() {
  const n = RECEITAS.length, pr = RECEITAS.map(([nome, , , g]) => compilar(V_TELA, `precision highp float; precision highp int; in vec2 vUV; out vec4 saida; ${G_RUIDO} void main(){ vec2 u=vUV; vec3 c=vec3(.5); float h=.5,r=.9; { ${g} } saida=vec4(clamp(c,0.,1.),clamp(h,0.,1.6)+floor(r*63.)*4.); }`, "material " + nome));
  const fim = compilar(V_TELA, `precision highp float; in vec2 vUV; uniform sampler2D uT; uniform float uF; layout(location=0) out vec4 a; layout(location=1) out vec4 b;
    float al(vec2 u,float l){ return textureLod(uT,u,l).a; }
    void main(){ float e=1./${TM}.; vec4 t=textureLod(uT,vUV,0.); float q=floor(t.a/4.),h=t.a-q*4.; float off=q*4.;
      float x0=al(vUV-vec2(e,0),0.),x1=al(vUV+vec2(e,0),0.),y0=al(vUV-vec2(0,e),0.),y1=al(vUV+vec2(0,e),0.); x0-=floor(x0/4.)*4.; x1-=floor(x1/4.)*4.; y0-=floor(y0/4.)*4.; y1-=floor(y1/4.)*4.;
      vec3 n=normalize(vec3((x0-x1)*uF,(y0-y1)*uF,1.)); float m=0.; for(int i=0;i<12;i++){ float g=float(i)*2.4,r=e*(3.+float(i)*2.2); float s=al(vUV+vec2(cos(g),sin(g))*r,0.); s-=floor(s/4.)*4.; m+=max(s-h,0.); }
      a=vec4(pow(t.rgb,vec3(2.2)),q/63.); b=vec4(n.xy*.5+.5,clamp(h,0.,1.),clamp(1.-m/12.*2.4,0.,1.)); }`, "relevo");
  const ruidoP = compilar(V_TELA, `precision highp float; precision highp int; in vec2 vUV; out vec4 o; ${G_RUIDO} void main(){ o=vec4(fb(vUV,vec2(4),1.,7),fb(vUV,vec2(16),11.,6),vo(vUV,vec2(8),3.,.95).x,fb(vUV,vec2(8),23.,7)); }`, "ruido");
  pr.forEach(concluir); concluir(fim); concluir(ruidoP);
  texCor = novaTextura(gl.TEXTURE_2D_ARRAY, gl.SRGB8_ALPHA8, TM, TM, n, true, gl.LINEAR, gl.REPEAT); anisotropia(gl.TEXTURE_2D_ARRAY, 8);
  texRel = novaTextura(gl.TEXTURE_2D_ARRAY, gl.RGBA8, TM, TM, n, true, gl.LINEAR, gl.REPEAT); anisotropia(gl.TEXTURE_2D_ARRAY, 4);
  const meio = novaTextura(gl.TEXTURE_2D, gl.RGBA32F, TM, TM, 1, false, gl.NEAREST, gl.REPEAT), f1 = gl.createFramebuffer(), f2 = gl.createFramebuffer(), vazio = gl.createVertexArray(); gl.bindVertexArray(vazio);
  gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND); gl.viewport(0, 0, TM, TM); gl.activeTexture(gl.TEXTURE0);
  for (let i = 0; i < n; i++) {
    gl.bindFramebuffer(gl.FRAMEBUFFER, f1); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, meio, 0); gl.useProgram(pr[i].p); gl.drawArrays(gl.TRIANGLES, 0, 3);
    gl.bindFramebuffer(gl.FRAMEBUFFER, f2); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, texCor, 0, i); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT1, texRel, 0, i); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1]);
    gl.useProgram(fim.p); gl.bindTexture(gl.TEXTURE_2D, meio); gl.uniform1i(fim.u.uT, 0); gl.uniform1f(fim.u.uF, RECEITAS[i][2] * TM / 170 / RECEITAS[i][1] * 2.2); gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
  texRuido = novaTextura(gl.TEXTURE_2D, gl.RGBA8, 512, 512, 1, true, gl.LINEAR, gl.REPEAT); gl.bindFramebuffer(gl.FRAMEBUFFER, f1); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texRuido, 0); gl.viewport(0, 0, 512, 512); gl.useProgram(ruidoP.p); gl.drawArrays(gl.TRIANGLES, 0, 3);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); for (const [a, t] of [[gl.TEXTURE_2D_ARRAY, texCor], [gl.TEXTURE_2D_ARRAY, texRel], [gl.TEXTURE_2D, texRuido]]) { gl.bindTexture(a, t); gl.generateMipmap(a); }
  gl.deleteTexture(meio); gl.deleteFramebuffer(f1); gl.deleteFramebuffer(f2); for (const p of [...pr, fim, ruidoP]) gl.deleteProgram(p.p);
}
