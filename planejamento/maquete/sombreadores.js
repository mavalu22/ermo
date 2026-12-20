"use strict";
/* Programas da placa de video. Um bloco `Quadro` guarda o que vale para a cena toda. */
const NLAMP = 16;
const G_QUADRO = `precision highp float; precision highp int; precision highp sampler2DArray; precision highp sampler2DArrayShadow;
layout(std140) uniform Quadro { mat4 uVP; mat4 uLuzVP[3]; vec4 uCam,uSol,uCorSol,uAlto,uHoriz,uAmb,uAmbChao,uNevoa,uFoco,uTela,uRaio,uFrente,uN; vec4 uLampP[${NLAMP}]; vec4 uLampC[${NLAMP}]; };
// uCam.w tempo, uSol.w noite 0..1, uCorSol.w nuvens, uNevoa (densidade, base, escala, breu), uFoco.w vento, uN (lampadas, perto, longe, exposicao)
`;
const G_LUZ = `
uniform sampler2DArrayShadow uSombra; uniform sampler2D uRuido;
float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
vec3 ceu(vec3 d){ float h=clamp(d.y,0.,1.); vec3 c=mix(uHoriz.rgb,uAlto.rgb,1.-pow(1.-h,3.2)); float s=max(dot(d,uSol.xyz),0.),b=pow(1.-h,5.);
  c+=uCorSol.rgb*(pow(s,5.)*.055*(1.+2.*b)+pow(s,48.)*.12); return c*(d.y<0.?mix(1.,.72,clamp(-d.y*3.,0.,1.)):1.); }
float nuvemSombra(vec3 p){ vec2 q=(p.xz+uSol.xz/max(uSol.y,.25)*(900.-p.y))/5200.+uCam.w*vec2(.0011,.0004); float n=texture(uRuido,q).r*.65+texture(uRuido,q*3.1).g*.35; return mix(1.,.38,smoothstep(.50,.64,n)*uCorSol.w); }
float sombra(vec3 r,vec3 n){ for(int i=0;i<3;i++){ vec4 q=uLuzVP[i]*vec4(r+n*(.02+uRaio[i]*.0026),1.); float m=max(abs(q.x),abs(q.y)); if(m<.985&&q.z<1.){ vec3 s=q.xyz*.5+.5; float t=1.15/2048.,a=0.; s.z-=.0004;
    for(int k=0;k<4;k++) a+=texture(uSombra,vec4(s.xy+vec2(float(k&1)*2.-1.,float(k>>1)*2.-1.)*t*.75,float(i),s.z)); a=a*.2+.2*texture(uSombra,vec4(s.xy,float(i),s.z)); return i==2?mix(a,1.,smoothstep(.86,.985,m)):a; } } return 1.; }
vec3 lampadas(vec3 p,vec3 n,float fol){ vec3 c=vec3(0); int q=int(uN.x); for(int i=0;i<q;i++){ vec3 L=uLampP[i].xyz-p; float d2=dot(L,L),R=uLampP[i].w; if(d2>R*R) continue; float d=sqrt(d2),a=1.-d2/(R*R); a*=a/(1.+d2*.16); c+=uLampC[i].rgb*a*(max(dot(n,L/d),0.)*(1.-fol)+.30+.25*fol); } return c; }
vec3 nevoa(vec3 c,vec3 r){ float d=length(r); vec3 v=r/d; float y0=uCam.y-uNevoa.y,k=1./uNevoa.z,e=v.y*d*k; float m=exp(-max(y0,-60.)*k)*(abs(e)>1e-3?(1.-exp(-e))/e:1.); float o=d*uNevoa.x*(.32+.68*min(m,3.)); float f=1.-exp(-pow(o,1.25));
  vec3 q=ceu(normalize(vec3(v.x,max(v.y,.015)*.55+.02,v.z))); return mix(c,q,clamp(f,0.,1.)); }
vec3 iluminar(vec3 alb,vec3 n,vec3 ng,float rug,float ao,vec3 r,float fol){ vec3 p=r+uCam.xyz,v=-normalize(r),L=uSol.xyz; float s=sombra(r,ng)*nuvemSombra(p),nl=dot(n,L);
  float dif=mix(max(nl,0.),max((nl+.45)/1.45,0.)*.82,fol); vec3 luz=uCorSol.rgb*dif*s; if(fol>0.) luz+=uCorSol.rgb*vec3(.95,1.1,.35)*pow(max(dot(-v,L),0.),3.)*.62*fol*s;
  float up=n.y*.5+.5; vec3 amb=mix(uAmbChao.rgb,uAmb.rgb,up)*ao; amb+=uCorSol.rgb*.055*max(dot(n,normalize(vec3(-L.x,.15,-L.z))),0.)*ao;
  vec3 h=normalize(L+v); float a=rug*rug,a2=a*a,nh=max(dot(n,h),0.),q=nh*nh*(a2-1.)+1.,D=a2/(3.1416*q*q+1e-5),F=.04+.96*pow(1.-max(dot(h,v),0.),5.); float spec=D*F*.25*max(nl,0.);
  vec3 c=alb*(luz+amb+lampadas(p,n,fol))+uCorSol.rgb*min(spec,6.)*s*(1.-fol*.7); vec3 rf=reflect(-v,n); float fr=.04+.5*pow(1.-max(dot(n,v),0.),5.); c+=ceu(normalize(vec3(rf.x,abs(rf.y),rf.z)))*fr*(1.-rug)*ao*1.1; return c; }
`;
const LISTA = v => v.map(c => `vec3(${lin(c).map(x => x.toFixed(4)).join(",")})`).join(",");

// ------------------------------------------------------------ chao
const CHAO_A = ["#8f9c4a", "#66833f", "#7b8453", "#a9603b", "#bd955f", "#dcc799", "#7f9548", "#584c31"], CHAO_B = ["#b7a35b", "#6d5c3e", "#8d8a72", "#a88a4d", "#b39258", "#d2bb88", "#93905a", "#466b36"];
const MAT_A = ["grama", "grama", "grama", "terra", "terra", "areia", "grama", "folhedo"], MAT_B = ["capimSeco", "folhedo", "capimSeco", "capimSeco", "capimSeco", "areia", "capimSeco", "grama"];
const PEDRA = ["#8f877a", "#77776d", "#8c8987", "#a35a3c", "#a98660", "#d8c394", "#7d7a64", "#5c6657"], COPA = ["#6f7f3c", "#35553a", "#566048", "#8a6a3e", "#a08a52", "#d8c898", "#6c8446", "#23492c"], COB = [.12, .9, .25, .10, .10, 0, .35, 1];
const V_CHAO = `${G_QUADRO}
layout(location=0) in vec3 aP; layout(location=1) in vec4 aN; layout(location=2) in vec4 aE; uniform vec3 uOrig; out vec3 vR,vN; out vec4 vE;
void main(){ vR=(uOrig-uCam.xyz)+aP; vN=aN.xyz; vE=aE; gl_Position=uVP*vec4(vR,1.); }`;
const F_CHAO = `${G_QUADRO}${G_LUZ}
in vec3 vR,vN; in vec4 vE; out vec4 saida; uniform sampler2DArray uCor,uRel; uniform sampler2D uReg0,uReg1,uNormalG,uMarca0,uMarca1,uMarca2; uniform vec4 uMC0,uMC1;
const vec3 CA[8]=vec3[8](${LISTA(CHAO_A)}),CB[8]=vec3[8](${LISTA(CHAO_B)}),CR[8]=vec3[8](${LISTA(PEDRA)}),CC[8]=vec3[8](${LISTA(COPA)}); const float CO[8]=float[8](${COB.map(v => v.toFixed(2)).join(",")});
const int LG=${MAT.grama},LS=${MAT.capimSeco},LT=${MAT.terra},LA=${MAT.areia},LF=${MAT.folhedo}; const int IA[8]=int[8](${MAT_A.map(m => ["grama", "capimSeco", "terra", "areia", "folhedo"].indexOf(m)).join(",")}),IB[8]=int[8](${MAT_B.map(m => ["grama", "capimSeco", "terra", "areia", "folhedo"].indexOf(m)).join(",")}); const float LY[5]=float[5](${["grama", "capimSeco", "terra", "areia", "folhedo"].map(m => MAT[m] + ".").join(",")}),LE[5]=float[5](${["grama", "capimSeco", "terra", "areia", "folhedo"].map(m => ESCALA[MAT[m]].toFixed(2)).join(",")});
vec2 gx,gy; float dist;
vec4 marcas(vec2 w){ vec2 u=(w-uMC0.xy)/uMC0.z+.5; vec4 a; float R; if(all(lessThan(abs(u-.5),vec2(.49)))){ a=texture(uMarca0,u); R=4.; } else { u=(w-uMC1.xy)/uMC1.z+.5; if(all(lessThan(abs(u-.5),vec2(.49)))){ a=texture(uMarca1,u); R=8.; } else { a=texture(uMarca2,w/${LADO}.+.5); R=16.; } } return vec4((a.rgb-.5)*2.*R,a.a); }
void por(float L,float e,vec2 w,vec2 dx,vec2 dy,vec3 tinta,float p,inout vec4 ac,inout vec4 an,bool tingir){ vec3 u=vec3(w/e,L); vec4 a=textureGrad(uCor,u,dx/e,dy/e),n=textureGrad(uRel,u,dx/e,dy/e); vec3 md=textureLod(uCor,vec3(.5,.5,L),10.).rgb; float lg=smoothstep(14.,110.,dist);
  if(lg>0.){ vec2 w2=vec2(w.y,-w.x)*.173; vec3 b=textureGrad(uCor,vec3(w2/e,L),dx*.173/e,dy*.173/e).rgb; a.rgb=mix(a.rgb,a.rgb*.45+b*.55,lg); } vec3 c=tingir?tinta*(a.rgb/md):a.rgb*tinta; float k=p*(n.z+.12)*4.; k=p*(.25+pow(n.z+.05,2.)*2.4); ac+=vec4(c,1.)*k; an+=vec4(n.xy*2.-1.,n.w,a.a)*k; }
void main(){
  dist=length(vR); vec3 p=vR+uCam.xyz,N=normalize(vN); vec2 w=p.xz; gx=dFdx(vR.xz); gy=dFdy(vR.xz); float lg=smoothstep(220.,620.,dist); if(lg>0.){ vec3 g=texture(uNormalG,w/${LADO}.+.5).xyz*2.-1.; N=normalize(mix(N,g,lg)); }
  vec4 r1=texture(uRuido,w/410.),r2=texture(uRuido,w/67.),r3=texture(uRuido,w/9.3); vec2 q=(w+(vec2(r1.g,r1.a)-.5)*110.+(r2.rg-.5)*26.)/${LADO}.+.5; vec4 a=texture(uReg0,q),b=texture(uReg1,q); float W[8]=float[8](a.x,a.y,a.z,a.w,b.x,b.y,b.z,b.w); float S=a.x+a.y+a.z+a.w+b.x+b.y+b.z+b.w;
  float t=smoothstep(.40,.60,r1.r*.6+r2.g*.4),pl[5]=float[5](0.,0.,0.,0.,0.); vec3 tl[5]=vec3[5](vec3(0),vec3(0),vec3(0),vec3(0),vec3(0)); vec3 cr=vec3(0),cc=vec3(0); float cob=0.,ver=0.;
  for(int i=0;i<8;i++){ float k=W[i]/S; if(k<.02) continue; float tb=k*t,ta=k-tb; pl[IA[i]]+=ta; tl[IA[i]]+=CA[i]*ta; pl[IB[i]]+=tb; tl[IB[i]]+=CB[i]*tb; float fx=i==3?.80+.42*step(.5,fract(p.y/23.+r1.g*1.3))*step(.28,fract(p.y/9.+r2.r*.5)):1.; cr+=CR[i]*k*fx; cc+=CC[i]*k; cob+=CO[i]*k; }
  vec4 m=marcas(w); float jag=(r3.r-.5)*1.5+(r2.a-.5)*.8; float terra=smoothstep(-.35,.45,m.y+jag*.7),pedra=smoothstep(-.12,.16,m.x+jag*.32),laje=smoothstep(-.10,.10,m.z+jag*.10)*(1.-pedra),pisado=m.w*smoothstep(.25,.75,m.w*.75+r3.g*.6);
  float ing=N.y+(r2.g-.5)*.16+(r3.r-.5)*.08,ro=smoothstep(.80,.66,ing)*(1.-max(terra,max(pedra,laje))),neve=smoothstep(470.,620.,p.y+(r1.r-.5)*260.)*smoothstep(.60,.78,ing),mar=vE.x*(1.-.8*max(pedra,laje));
  float resto=(1.-ro)*(1.-neve)*(1.-max(pedra,laje)); vec4 ac=vec4(0),an=vec4(0);
  float sujo=clamp(max(terra,pisado*.85),0.,1.); vec2 trilho=vec2(0); if(terra>0.&&m.y>.6){ float c=abs(m.y-1.45); sujo=max(sujo-.35*smoothstep(.25,.0,max(2.2-m.y,0.)*1.)*r2.g,0.); trilho.x=smoothstep(.32,.10,c); }
  pl[3]=mix(pl[3],1.,mar*.85); tl[3]=mix(tl[3],mix(vec3(.50,.39,.25),vec3(.70,.59,.40),smoothstep(0.,1.,W[5]/S)),mar*.85); for(int i=0;i<5;i++) if(i!=3){ pl[i]*=1.-mar*.85; tl[i]*=1.-mar*.85; }
  for(int i=0;i<5;i++){ float k=pl[i]*resto*(1.-sujo); if(k>.03) por(LY[i],LE[i],w,gx,gy,tl[i]/max(pl[i],1e-3),k,ac,an,true); }
  vec3 ct=mix(vec3(.36,.22,.12),cr*.95,.35); if(sujo*resto>.03) por(${MAT.terra}.,${ESCALA[MAT.terra]},w,gx,gy,ct*(1.-.22*trilho.x),sujo*resto,ac,an,true);
  if(pedra>.02) por(${MAT.calcamento}.,${ESCALA[MAT.calcamento]}.,w,gx,gy,vec3(1.02,.98,.92),pedra,ac,an,false); if(laje>.02) por(${MAT.laje}.,${ESCALA[MAT.laje]},w,gx,gy,vec3(1.,.97,.91),laje,ac,an,false); if(neve>.02) por(${MAT.neve}.,${ESCALA[MAT.neve]}.,w,gx,gy,vec3(.95),neve*(1.-ro),ac,an,false);
  vec3 n=N; vec3 nl=an.xyz/max(an.w>0.?ac.w:1.,1e-3); if(ac.w>0.){ vec2 d=nl.xy*(1.-.85*smoothstep(40.,260.,dist)); n=normalize(vec3(N.x+d.x*N.y,N.y,N.z+d.y*N.y)); } vec3 c=ac.w>0.?ac.rgb/ac.w:vec3(0); float ao=ac.w>0.?nl.z:1.,rug=ac.w>0.?an.w/ac.w:.95;
  if(ro>.02){ float e=${ESCALA[MAT.rocha]}.*1.6,L=${MAT.rocha}.; vec3 dX=dFdx(vR),dY=dFdy(vR); float kx=abs(N.x)/(abs(N.x)+abs(N.z)+1e-4); vec3 md=textureLod(uCor,vec3(.5,.5,L),10.).rgb; vec3 u1=vec3(p.zy/e,L),u2=vec3(p.xy/e,L); vec3 x1=textureGrad(uCor,u1,dX.zy/e,dY.zy/e).rgb,x2=textureGrad(uCor,u2,dX.xy/e,dY.xy/e).rgb; vec4 n1=textureGrad(uRel,u1,dX.zy/e,dY.zy/e),n2=textureGrad(uRel,u2,dX.xy/e,dY.xy/e); vec2 lado=mix(p.xy,p.zy,step(.5,kx)),lx=mix(dX.xy,dX.zy,step(.5,kx)),ly=mix(dY.xy,dY.zy,step(.5,kx)); vec3 f1=textureGrad(uCor,vec3(lado*.23/e,L),lx*.23/e,ly*.23/e).rgb,f2=textureGrad(uCor,vec3(lado.yx*.061/e+.3,L),lx.yx*.061/e,ly.yx*.061/e).rgb;
    vec3 cx=mix(x2,x1,kx); float q1=smoothstep(20.,160.,dist),q2=smoothstep(200.,1100.,dist); cx=mix(cx,f1,.55*q1); cx=mix(cx,f2,.5*q2); vec4 nx=mix(n2,n1,kx); vec2 d=(nx.xy*2.-1.)*(1.-.8*smoothstep(60.,400.,dist)); vec3 nr=normalize(N+vec3(d.x*(1.-kx),d.y,d.x*kx)*1.1); vec3 col=cr*cx/md; c=mix(c,col,ro); n=normalize(mix(n,nr,ro)); ao=mix(ao,nx.w,ro); rug=mix(rug,.88,ro); }
  float cf=cob*smoothstep(1000.,1700.,dist)*(1.-ro)*(1.-neve)*(1.-max(terra,max(pedra,laje)))*(1.-mar); c=mix(c,cc*(.75+.5*r2.g),cf*.9); c*=.86+.28*r1.g; float molhado=vE.y; c*=mix(1.,.52,molhado); rug=mix(rug,.35,molhado*.8);
  vec3 k=iluminar(c,n,N,clamp(rug,.2,1.),ao,vR,0.); saida=vec4(nevoa(k,vR),1.); }`;

// ------------------------------------------------------------ predios, objetos, troncos e folhas
const V_OBJ = `${G_QUADRO}
layout(location=0) in vec3 aP; layout(location=1) in vec4 aN; layout(location=2) in vec2 aU; layout(location=3) in uvec4 aM; layout(location=4) in vec4 iP; layout(location=5) in vec2 iR; layout(location=6) in vec4 iA; layout(location=7) in vec4 iB;
uniform vec4 uFaixa; uniform float uInv,uBalanco; out vec3 vR,vN,vT,vL; out vec2 vU; flat out uvec2 vM; out vec3 vC; out float vA,vF; flat out float vS;
const vec3 TOM[16]=vec3[16](${LISTA(COR_TOM)});
void main(){ float s=sin(iR.x),c=cos(iR.x); vec3 q=aP*iP.w; vec3 r0=iP.xyz-uCam.xyz; float d=length(r0.xz); vF=min(uFaixa.x<0.?1.:smoothstep(uFaixa.x,uFaixa.y,d),1.-smoothstep(uFaixa.z,uFaixa.w,d)); if(vF<=0.){ gl_Position=vec4(0.,0.,-2.,1.); return; }
  vec3 w=vec3(c*q.x+s*q.z,q.y,c*q.z-s*q.x); vec3 n=vec3(c*aN.x+s*aN.z,aN.y,c*aN.z-s*aN.x); float t=uCam.w;
  if(uInv>1.5){ q.y*=vF; vF=1.; w=vec3(c*q.x+s*q.z,q.y,c*q.z-s*q.x); }
  if(uBalanco>0.){ float f=uFoco.w*uBalanco,o=iP.x*.07+iP.z*.05; w.xz+=f*vec2(sin(t*.9+o)+.5*sin(t*2.1+o*2.3),cos(t*.8+o*1.3)*.6)*q.y*q.y*.0011;
  #ifdef FOLHA
    w+=f*.045*vec3(sin(t*3.1+w.x*1.7+w.y*2.+o),sin(t*2.6+w.z*1.9+o)*.7,cos(t*2.9+w.x*1.3+w.z*1.5))*min(q.y*.5+.15,1.);
  #endif
  }
  vR=r0+w; vN=n; vec3 a=abs(aN.y)>.99?vec3(1.,0.,0.):normalize(cross(vec3(0.,1.,0.),aN.xyz)); vT=vec3(c*a.x+s*a.z,a.y,c*a.z-s*a.x); vL=aP; vU=aU; vM=uvec2(aM.x,aM.z); uint k=aM.y; vC=k==1u?pow(iA.rgb,vec3(2.2)):k==2u?pow(iB.rgb,vec3(2.2)):TOM[k]; vA=aN.w; vS=iR.y+float(aM.w)*.013; gl_Position=uVP*vec4(vR,1.); }`;
const F_OBJ = `${G_QUADRO}${G_LUZ}
in vec3 vR,vN,vT,vL; in vec2 vU; flat in uvec2 vM; in vec3 vC; in float vA,vF; flat in float vS; layout(location=0) out vec4 saida;
#ifdef RETRATO
layout(location=1) out vec4 saidaN;
#endif
uniform sampler2DArray uCor,uRel,uFolha; uniform float uInv;
void main(){ if(vF<1.){ float g=ign(gl_FragCoord.xy); if((uInv>.5?1.-g:g)>vF) discard; }
#ifdef FOLHA
  vec4 a=texture(uFolha,vec3(vU,float(vM.x))); float lod=max(0.,log2(max(length(dFdx(vU)),length(dFdy(vU)))*${TF}.)); float al=a.a*(1.+lod*.22);
  vec3 md=textureLod(uFolha,vec3(.5,.5,float(vM.x)),9.).rgb; a.rgb*=(int(vM.x)==${FI.capim}?vec3(.86):int(vM.x)==${FI.flores}?vec3(.80):vec3(.56))/md;
  #ifdef RETRATO
    if(al<.45) discard; saida=vec4(a.rgb*vA,1.); saidaN=vec4(normalize(vN)*.5+.5,1.); return;
  #else
    al=clamp((al-.5)/max(fwidth(al),.0001)+.5,0.,1.); if(al<.04) discard; vec3 n=normalize(vN); vec3 c=a.rgb*vC; vec3 k=iluminar(c*mix(.55,1.,vA),n,n,.75,vA,vR,1.); saida=vec4(nevoa(k,vR),al); return;
  #endif
#else
  uint f=vM.y; vec3 N=normalize(vN); if(f==1u){ // vidro
    float nt=uSol.w; vec2 q=floor(vL.xy*vec2(.9,.6)+.5); float lig=step(.42,fract(sin(dot(q,vec2(12.9,78.2))+vS*91.7)*437.5)); vec3 v=normalize(vR),r=reflect(v,N); float fr=.10+.75*pow(1.-max(dot(-v,N),0.),4.); vec3 c=vec3(.018,.022,.028)*(uAmb.rgb+.3)+ceu(normalize(vec3(r.x,abs(r.y),r.z)))*fr*.8; c+=vec3(1.,.50,.16)*1.5*lig*nt*(.75+.35*sin(vL.y*5.+vS)); saida=vec4(nevoa(c,vR),1.); return; }
  if(f==2u){ saida=vec4(nevoa(vec3(3.6,1.75,.55)*(1.+.12*sin(uCam.w*11.+vS*9.)),vR),1.); return; }
  if(f==3u){ vec3 c=mix(vec3(.22,.21,.18)*(uAmb.rgb+uCorSol.rgb*.4),vec3(4.2,2.3,.85)*(1.+.08*sin(uCam.w*9.+vS*20.)),uSol.w); saida=vec4(nevoa(c,vR),1.); return; }
  if(f==6u){ saida=vec4(nevoa(vec3(.010,.009,.008)*(uAmb.rgb+.2)*3.,vR),1.); return; }
  vec4 a,m; vec3 n; float L=float(vM.x); vec3 T=normalize(vT-N*dot(vT,N)),B=cross(N,T);
  if(f==4u){ vec3 w=pow(abs(N),vec3(4.)); w/=w.x+w.y+w.z; vec3 u=vL/2.2+vS; a=texture(uCor,vec3(u.zy,L))*w.x+texture(uCor,vec3(u.xz,L))*w.y+texture(uCor,vec3(u.xy,L))*w.z; m=texture(uRel,vec3(u.zy,L))*w.x+texture(uRel,vec3(u.xz,L))*w.y+texture(uRel,vec3(u.xy,L))*w.z; }
  else { vec3 u=vec3(f==5u?vU+vS*vec2(5.3,2.9):vU,L); a=texture(uCor,u); m=texture(uRel,u); }
  vec2 d=(m.xy*2.-1.)*(1.-.7*smoothstep(40.,200.,length(vR))); n=normalize(N+T*d.x+B*d.y); vec3 c=a.rgb*vC; float rug=a.a;
  if(f==5u){ float h=vL.y,g=texture(uRuido,vec2(vL.x+vL.z,vL.y)*.11+vS).r,e=texture(uRuido,vec2((vL.x+vL.z)*.5,vL.y*.045)+vS*1.7).g; float su=smoothstep(1.3*g+.25,.0,h-.15)*.62; c=mix(c,c*vec3(.58,.47,.34),su); c*=1.-.24*smoothstep(.50,.72,e)*smoothstep(.5,2.6,h); }
  #ifdef RETRATO
    saida=vec4(c*mix(.5,1.,vA),1.); saidaN=vec4(N*.5+.5,0.); return;
  #else
  vec3 k=iluminar(c*mix(.45,1.,vA),n,N,rug,m.w*vA,vR,0.); saida=vec4(nevoa(k,vR),1.);
  #endif
#endif
}`;
const F_OBJ_S = `${G_QUADRO} in vec2 vU; flat in uvec2 vM; in float vF; uniform sampler2DArray uFolha;
void main(){ if(vF<.5) discard;
#ifdef FOLHA
  if(texture(uFolha,vec3(vU,float(vM.x))).a<.42) discard;
#endif
}`;

// ------------------------------------------------------------ retratos de arvore
const TI = 192, NAZ = 8, NEL = 2, ELEV = [.10, .85];
const V_RET = `${G_QUADRO}
layout(location=4) in vec4 iP; layout(location=5) in vec2 iR; layout(location=6) in vec4 iA; uniform vec4 uFaixa; uniform vec3 uEsp; uniform float uDaLuz; out vec3 vR; out vec2 vU; flat out float vK,vGi; flat out vec3 vC; out float vF;
void main(){ vec2 k=vec2(gl_VertexID==1||gl_VertexID==2||gl_VertexID==4?1.:-1.,gl_VertexID==2||gl_VertexID==4||gl_VertexID==5?1.:-1.); vec3 r=iP.xyz-uCam.xyz; float d=length(r.xz); vF=min(uFaixa.x<0.?1.:smoothstep(uFaixa.x,uFaixa.y,d),1.-smoothstep(uFaixa.z,uFaixa.w,d)); if(vF<=0.){ gl_Position=vec4(0.,0.,-2.,1.); return; }
  vec3 c=r+vec3(0.,uEsp.z*iP.w,0.),v=uDaLuz>.5?uSol.xyz:-normalize(c); float az=atan(v.x,v.z),el=asin(clamp(v.y,-1.,1.)); float i=mod(floor((az-iR.x)/6.28319*${NAZ}.+.5),${NAZ}.),e=el>.48?1.:0.; vec3 D=vec3(cos(az),0.,-sin(az)),U=e>.5?normalize(cross(v,D)):vec3(0.,1.,0.);
  float S=uEsp.y*iP.w*.5; vR=c+D*k.x*S+U*k.y*S; vU=k*.5+.5; vK=uEsp.x+e*${NAZ}.+i; vGi=iR.x; vC=pow(iA.rgb,vec3(2.2)); gl_Position=uVP*vec4(vR,1.); }`;
const F_RET = `${G_QUADRO}${G_LUZ} in vec3 vR; in vec2 vU; flat in float vK,vGi; flat in vec3 vC; in float vF; out vec4 saida; uniform sampler2DArray uRetC,uRetN;
void main(){ if(vF<1.&&1.-ign(gl_FragCoord.xy)>vF) discard; vec4 a=texture(uRetC,vec3(vU,vK)); float al=clamp((a.a-.42)/max(fwidth(a.a),.0001)+.5,0.,1.); if(al<.06) discard; vec4 m=texture(uRetN,vec3(vU,vK)); vec3 n=normalize(m.xyz*2.-1.+1e-4); float s=sin(vGi),c=cos(vGi); n=vec3(c*n.x+s*n.z,n.y,c*n.z-s*n.x);
  vec3 alb=a.rgb*mix(vec3(1.),vC,m.a); vec3 k=iluminar(alb,n,n,.8,.95,vR,m.a); saida=vec4(nevoa(k,vR),al); }`;
const F_RET_S = `${G_QUADRO} in vec2 vU; flat in float vK; uniform sampler2DArray uRetC; void main(){ if(texture(uRetC,vec3(vU,vK)).a<.4) discard; }`;

// ------------------------------------------------------------ agua
const V_AGUA = `${G_QUADRO} layout(location=0) in vec3 aP; layout(location=1) in vec3 aF; uniform float uMar; out vec3 vR; out vec3 vF;
void main(){ vec3 p=uMar>.5?vec3(aP.x+uCam.x,0.,aP.z+uCam.z):aP; vR=p-uCam.xyz; vF=aF; gl_Position=uVP*vec4(vR,1.); }`;
const F_AGUA = `${G_QUADRO}${G_LUZ} in vec3 vR,vF; out vec4 saida; uniform sampler2D uCena,uProf; uniform sampler2D uReg1;
float lz(float d){ float z=d*2.-1.; return 2.*uN.y*uN.z/(uN.z+uN.y-z*(uN.z-uN.y)); }
float on(vec2 p){ return texture(uRuido,p).r; }
vec3 onda(vec2 p,vec2 f,float e){ vec2 u1=p/31.+uCam.w*vec2(.010,.006)-f*uCam.w*.055,u2=p.yx/13.-uCam.w*vec2(.013,.008)-f.yx*uCam.w*.11,u3=p/4.3+uCam.w*vec2(.03,-.02)-f*uCam.w*.35; float h=.006; vec2 g=vec2(on(u1+vec2(h,0.))-on(u1-vec2(h,0.)),on(u1+vec2(0.,h))-on(u1-vec2(0.,h)))*1.6+vec2(on(u2+vec2(0.,h))-on(u2-vec2(0.,h)),on(u2+vec2(h,0.))-on(u2-vec2(h,0.)))*1.3+vec2(on(u3+vec2(h,0.))-on(u3-vec2(h,0.)),on(u3+vec2(0.,h))-on(u3-vec2(0.,h)))*.9; return normalize(vec3(-g.x*e,1.,-g.y*e)); }
void main(){ vec3 p=vR+uCam.xyz,v=normalize(vR); float d=length(vR); vec2 uv=gl_FragCoord.xy*uTela.zw; float e=(1.1+vF.z*1.4)*(1.-.75*smoothstep(150.,2500.,d)); vec3 n=onda(p.xz,vF.xy*vF.z,e);
  float z0=lz(gl_FragCoord.z),zs=lz(texture(uProf,uv).r),cosv=max(dot(v,uFrente.xyz),.2); float fu=max(zs-z0,0.)/cosv; vec2 uo=uv+n.xz*.045*min(fu*.5,1.)*min(6./z0,1.); float z2=lz(texture(uProf,uo).r); if(z2<z0) uo=uv; else fu=max(z2-z0,0.)/cosv; vec3 fundo=textureLod(uCena,uo,0.).rgb;
  float barro=texture(uReg1,p.xz/${LADO}.+.5).z; vec3 ab=mix(vec3(.42,.12,.085),vec3(.50,.36,.55),barro),co=mix(vec3(.020,.105,.115),vec3(.075,.082,.040),barro)*(uAmb.rgb*1.1+uCorSol.rgb*.45); vec3 tr=exp(-ab*fu*.9); vec3 c=fundo*tr+co*(1.-tr);
  float s=sombra(vR,vec3(0.,1.,0.))*nuvemSombra(p); vec3 r=reflect(v,n); r.y=abs(r.y); float fr=.02+.98*pow(1.-max(dot(-v,n),0.),5.); fr*=.86; vec3 rc=ceu(r); float nv=smoothstep(.50,.72,texture(uRuido,(r.xz/max(r.y,.08))*.07+uCam.w*.0016).r)*uCorSol.w; rc=mix(rc,uHoriz.rgb*1.15,nv*.5*smoothstep(0.,.2,r.y)); c=mix(c,rc,fr);
  c+=uCorSol.rgb*pow(max(dot(normalize(vec3(r.x,r.y,r.z)),uSol.xyz),0.),420.)*7.*s; c+=lampadas(p,n,1.)*.05*(1.+20.*pow(1.-max(dot(-v,n),0.),3.));
  float es=texture(uRuido,p.xz/5.+uCam.w*.02-vF.xy*vF.z*uCam.w*.25).g; float be=.5+.5*sin(uCam.w*1.1-fu*5.+es*5.); float esp=smoothstep(.55,.0,fu)*smoothstep(.40,.70,es*.8+be*.28)+smoothstep(.35,1.1,vF.z)*smoothstep(.50,.68,es)*.8; c=mix(c,vec3(.80,.84,.82)*(uAmb.rgb+uCorSol.rgb*.55*s),clamp(esp,0.,.85)*mix(1.,.25,smoothstep(80.,600.,d))); c=mix(fundo,c,smoothstep(0.,.10,fu));
  saida=vec4(nevoa(c,vR),0.); }`;

// ------------------------------------------------------------ ceu, brilhos, fogo e fumaca
const V_CEU = `${G_QUADRO} uniform vec3 uDir,uCima; out vec3 vD; void main(){ vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.); vD=uFrente.xyz+p.x*uDir+p.y*uCima; gl_Position=vec4(p,1.,1.); }`;
const F_CEU = `${G_QUADRO}${G_LUZ} in vec3 vD; out vec4 saida; float dn(vec2 q){ float a=texture(uRuido,q).r*.60+texture(uRuido,q*2.7+.3).g*.27+texture(uRuido,q*7.9).g*.13; return a; }
void main(){ vec3 d=normalize(vD),c=ceu(d); float nt=uSol.w; float s=max(dot(d,uSol.xyz),0.); c+=uCorSol.rgb*smoothstep(.99984,.99991,s)*26.*(1.-nt); if(d.y>0.&&nt>.1){ vec2 q=d.xz/(d.y+.35)*70.,i=floor(q); float h=fract(sin(dot(i,vec2(127.1,311.7)))*43758.5),z=length(fract(q)-.5-.3*vec2(fract(h*91.)-.5,fract(h*57.)-.5)); c+=vec3(.8,.88,1.)*smoothstep(.985,1.,h)*smoothstep(.10,.0,z)*1.6*nt*smoothstep(.05,.4,d.y)*(1.-uNevoa.w); c+=vec3(.9,.95,1.)*smoothstep(.9991,.9994,s)*2.2*(1.-uNevoa.w); }
  if(d.y>.012){ vec2 q=d.xz/(d.y+.07)*.115+uCam.xz/60000.+uCam.w*vec2(.00035,.00012); float n=dn(q),cv=smoothstep(.50,.70,n)*uCorSol.w; if(cv>0.){ float l=dn(q+uSol.xz*.022/max(uSol.y+.25,.3)); float tr=exp(-max(l-.46,0.)*7.); vec3 nu=uCorSol.rgb*(.10+.42*tr+.75*pow(s,8.)*tr*(1.-cv*.7))+uAmb.rgb*(.62+.25*(1.-cv))+uHoriz.rgb*.12; c=mix(c,nu,cv*smoothstep(.012,.16,d.y)*.93); } }
  saida=vec4(c,0.); }`;
const V_SPR = `${G_QUADRO} layout(location=0) in vec4 aP; layout(location=1) in vec4 aQ; out vec2 vU; out vec3 vR; flat out vec4 vQ; void main(){ vec2 k=vec2(gl_VertexID==1||gl_VertexID==2||gl_VertexID==4?1.:-1.,gl_VertexID==2||gl_VertexID==4||gl_VertexID==5?1.:-1.); vec3 r=aP.xyz-uCam.xyz; vec3 D=normalize(vec3(-uFrente.z,0.,uFrente.x)),U=cross(D,uFrente.xyz); float d=length(r); float s=aP.w; if(aQ.x<.5){ s=max(s,d*.006*aQ.y); r-=normalize(r)*min(s*.6,d*.3); } else if(aQ.x<1.5){ U=vec3(0.,1.,0.); r.y+=k.y*s*.5; } else { float t=fract(uCam.w*.045+aQ.z); r+=vec3(t*9.+sin(t*9.+aQ.z*20.)*.8,t*15.,t*3.); s*=.35+2.6*t; } vR=r+(D*k.x*(aQ.x>.5&&aQ.x<1.5?.52:1.)+U*k.y)*s; vU=k; vQ=aQ; gl_Position=uVP*vec4(vR,1.); if(d>aQ.w) gl_Position=vec4(0.,0.,-2.,1.); }`;
const F_SPR = `${G_QUADRO}${G_LUZ} in vec2 vU; in vec3 vR; flat in vec4 vQ; out vec4 saida; void main(){ float d=length(vU); if(vQ.x<.5){ float a=pow(max(1.-d,0.),3.)*.55+.5*smoothstep(.16,.0,d); float f=exp(-length(vR)*uNevoa.x*.22); saida=vec4(vec3(1.,.50,.17)*a*uSol.w*f*(.94+.06*sin(uCam.w*8.+vQ.z*40.)),0.); return; }
  if(vQ.x<1.5){ vec2 q=vec2(vU.x,vU.y*.5+.5); float n=texture(uRuido,vec2(q.x*.22+vQ.z,q.y*.30-uCam.w*.42)).r,m=texture(uRuido,vec2(q.x*.5+vQ.z*3.,q.y*.5-uCam.w*.75)).g; float x=q.x+(n-.5)*1.1*q.y; float f=smoothstep(.0,.55,(1.-abs(x)/(.78*(1.-q.y*.75)+.04))*(1.15-q.y)+(m-.5)*.75-q.y*.28); vec3 c=mix(vec3(2.6,.45,.05),vec3(5.5,3.3,1.1),smoothstep(.25,.9,f*(1.1-q.y*.5)))*f; float b=smoothstep(0.,.08,q.y); saida=vec4(c*b,clamp(f*1.3,0.,.92)*b); return; }
  float t=fract(uCam.w*.045+vQ.z),n=texture(uRuido,vU*.16+vQ.z*7.+t*.2).r; float a=smoothstep(1.,.15,d+(n-.5)*.9)*smoothstep(0.,.12,t)*(1.-t)*.34; vec3 c=(uAmb.rgb*.9+uCorSol.rgb*.35)*vec3(.62,.61,.60); saida=vec4(nevoa(c,vR)*a,a); }`;

// ------------------------------------------------------------ marcas no chao (estradas, ruas, pracas, quintais)
const V_MAR = `precision highp float; layout(location=0) in vec4 aS; layout(location=1) in vec4 aT; uniform vec4 uC; uniform float uR; out vec2 vW; flat out vec4 vS,vT; void main(){ vec2 k=vec2(gl_VertexID==1||gl_VertexID==2||gl_VertexID==4?1.:-1.,gl_VertexID==2||gl_VertexID==4||gl_VertexID==5?1.:-1.); vec2 a=aS.xy,b=aS.zw,d=b-a; float l=length(d); d=l>1e-4?d/l:vec2(1.,0.); float h=max(aT.x,uC.w)+uR+.5; vW=(a+b)*.5+d*k.x*(l*.5+h)+vec2(-d.y,d.x)*k.y*h; vS=aS; vT=vec4(max(aT.x,uC.w),aT.yzw); gl_Position=vec4((vW-uC.xy)/uC.z*2.,0.,1.); }`;
const F_MAR = `precision highp float; in vec2 vW; flat in vec4 vS,vT; uniform float uR; out vec4 saida; void main(){ vec2 a=vS.xy,d=vS.zw-a,q=vW-a; float l=length(d),sd; if(vT.y<1.5){ float t=clamp(dot(q,d)/max(dot(d,d),1e-5),0.,1.); sd=vT.x-length(q-d*t); } else { vec2 u=l>1e-4?d/l:vec2(1.,0.); float x=dot(q,u),y=abs(dot(q,vec2(-u.y,u.x))); sd=min(vT.x-y,min(x,l-x)); } float v=clamp(.5+sd/(2.*uR),0.,1.); saida=vT.y<.5?vec4(v,0.,0.,0.):vT.y<1.5?vec4(0.,v,0.,0.):vT.y<2.5?vec4(0.,0.,v,0.):vec4(0.,0.,0.,smoothstep(-3.5,1.5,sd)*vT.z); }`;

// ------------------------------------------------------------ acabamento
const F_OCL = `${G_QUADRO} in vec2 vUV; out vec4 saida; uniform sampler2D uProf; uniform vec4 uProj; uniform vec3 uSolT; float lz(float d){ float z=d*2.-1.; return 2.*uN.y*uN.z/(uN.z+uN.y-z*(uN.z-uN.y)); } float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
vec3 pos(vec2 u){ float z=lz(textureLod(uProf,u,0.).r); return vec3((u*2.-1.)*uProj.xy*z,z); }
void main(){ float d0=textureLod(uProf,vUV,0.).r; float g=ign(gl_FragCoord.xy),ao=1.; if(d0<1.){ vec3 p=pos(vUV); vec2 e=uTela.zw*2.; vec3 a=pos(vUV+vec2(e.x,0.))-p,a2=p-pos(vUV-vec2(e.x,0.)),b=pos(vUV+vec2(0.,e.y))-p,b2=p-pos(vUV-vec2(0.,e.y)); a=abs(a.z)<abs(a2.z)?a:a2; b=abs(b.z)<abs(b2.z)?b:b2; vec3 n=normalize(cross(b,a)); if(dot(n,p)>0.) n=-n; float R=clamp(p.z*.045,.45,3.2),o=0.; vec2 r=R/(p.z*uProj.xy)*.5; for(int i=0;i<12;i++){ float f=(float(i)+g)/12.,t=(float(i)+g*6.28)*2.39996; vec3 q=pos(vUV+vec2(cos(t),sin(t))*r*sqrt(f))-p; float l=length(q); o+=max(dot(q/l,n)-.10-.0012*p.z/max(l,.01),0.)*smoothstep(R*1.9,R*.4,l); } ao=pow(clamp(1.-o/12.*2.5,0.,1.),1.3); ao=mix(ao,1.,smoothstep(160.,420.,p.z)); }
  float ra=0.; if(uSolT.z>0.){ vec2 D=(uSolT.xy-vUV)/18.; vec2 u=vUV+D*g; for(int i=0;i<18;i++){ if(all(lessThan(abs(u-.5),vec2(.5)))) ra+=step(1.,textureLod(uProf,u,0.).r); u+=D; } ra=ra/18.*uSolT.z*pow(max(1.-length((uSolT.xy-vUV)*vec2(uProj.x/uProj.y,1.))*.85,0.),1.6); } saida=vec4(ao,ra,0.,1.); }`;
const F_DESCE = `precision highp float; in vec2 vUV; out vec4 saida; uniform sampler2D uT; uniform vec3 uE; void main(){ vec2 e=uE.xy; vec3 c=texture(uT,vUV+e*vec2(-1,-1)).rgb+texture(uT,vUV+e*vec2(1,-1)).rgb+texture(uT,vUV+e*vec2(-1,1)).rgb+texture(uT,vUV+e).rgb; c*=.25; if(uE.z>0.){ c=min(c,vec3(24.)); float l=max(c.r,max(c.g,c.b)); c*=max(l-uE.z,0.)/max(l,1e-4); } saida=vec4(c,1.); }`;
const F_SOBE = `precision highp float; in vec2 vUV; out vec4 saida; uniform sampler2D uT; uniform vec3 uE; void main(){ vec2 e=uE.xy; vec3 c=texture(uT,vUV).rgb*4.; c+=(texture(uT,vUV+vec2(e.x,0)).rgb+texture(uT,vUV-vec2(e.x,0)).rgb+texture(uT,vUV+vec2(0,e.y)).rgb+texture(uT,vUV-vec2(0,e.y)).rgb)*2.; c+=texture(uT,vUV+e).rgb+texture(uT,vUV-e).rgb+texture(uT,vUV+vec2(e.x,-e.y)).rgb+texture(uT,vUV+vec2(-e.x,e.y)).rgb; saida=vec4(c/16.*uE.z,1.); }`;
const F_FIM = `${G_QUADRO} in vec2 vUV; out vec4 saida; uniform sampler2D uCena,uOcl,uBri,uProf; uniform vec3 uTom; float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
float lz(float d){ float z=d*2.-1.; return 2.*uN.y*uN.z/(uN.z+uN.y-z*(uN.z-uN.y)); }
void main(){ vec4 c=textureLod(uCena,vUV,0.); vec2 e=uTela.zw*2.; float z=lz(textureLod(uProf,vUV,0.).r),s=0.,w=0.,ra=0.; for(int y=-1;y<=2;y++)for(int x=-1;x<=2;x++){ vec2 u=vUV+(vec2(x,y)-.5)*e; vec2 o=textureLod(uOcl,u,0.).rg; float k=exp(-abs(lz(textureLod(uProf,u,0.).r)-z)/max(z*.02,.05))+1e-4; s+=o.r*k; w+=k; ra+=o.g; }
  vec3 k=c.rgb*mix(1.,s/w,clamp(c.a,0.,1.)); k+=texture(uBri,vUV).rgb*.11; k+=uCorSol.rgb*uTom*ra/16.*.16; k*=uN.w; k=max(k,0.);
  mat3 A=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777),B=mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602); k=A*(k*1.15); k=(k*(k+.0245786)-.000090537)/(k*(.983729*k+.4329510)+.238081); k=clamp(B*k,0.,1.); k=pow(k,vec3(1./2.2)); float l=dot(k,vec3(.3,.59,.11)); k=mix(vec3(l),k,1.10); vec2 q=vUV-.5; k*=1.-.42*dot(q,q); k+=(ign(gl_FragCoord.xy)-.5)/255.*1.5; saida=vec4(k,1.); }`;
