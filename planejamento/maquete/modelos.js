"use strict";
/* Arquitetura e objetos, montados por codigo. Cada modelo tem versao de perto (det) e de longe.
   Origem no chao, fachada virada para +z, medidas em metros. Pecas usam dois tons sorteados por predio:
   cor 1 (parede) e cor 2 (esquadria). */
// tons: 0 neutro, 1 parede, 2 esquadria, depois fixos
const TONS = { nada: 0, c1: 1, c2: 2, branco: 3, pele: 4, madeira: 5, escuro: 6, latao: 7, palha: 8, vermelho: 9, verde: 10, areia: 11, azul: 12, cinza: 13, couro: 14, creme: 15 };
const COR_TOM = ["#ffffff", "#ffffff", "#ffffff", "#f6f2e8", "#a8714f", "#8d6746", "#3a322b", "#c99a3f", "#d9bd7c", "#a8382b", "#4d7147", "#d8c49a", "#35618c", "#8f8d88", "#7a5236", "#efe0bd"];
const FL = { nada: 0, vidro: 1, fogo: 2, lampada: 3, tri: 4, parede: 5, escuro: 6 };

class Malha {
  constructor() { this.p = []; this.n = []; this.uv = []; this.m = []; this.c = 1; this.s = 0; this.x = this.y = this.z = 0; this.e = 1; }
  em(x, y, z, a, f, e = 1) {                                  // desenha f com o sistema deslocado, girado e escalado
    const g = [this.c, this.s, this.x, this.y, this.z, this.e], c = Math.cos(a), s = Math.sin(a);
    this.x = g[2] + g[5] * (g[0] * x + g[1] * z); this.y = g[3] + g[5] * y; this.z = g[4] + g[5] * (g[0] * z - g[1] * x); this.c = g[0] * c - g[1] * s; this.s = g[1] * c + g[0] * s; this.e = g[5] * e;
    f(this);[this.c, this.s, this.x, this.y, this.z, this.e] = g; return this;
  }
  P(q) { return [this.x + this.e * (this.c * q[0] + this.s * q[2]), this.y + this.e * q[1], this.z + this.e * (this.c * q[2] - this.s * q[0])]; }
  V(p, n, u, v, mat, op) { this.p.push(p[0], p[1], p[2]); this.n.push(n[0], n[1], n[2], op.ao ?? 1); this.uv.push(u, v); this.m.push(mat, op.s || 0, op.f || 0, op.k || 0); }
  plano(pts, mat, op = {}) {                                  // poligono convexo, visto de fora no sentido anti-horario
    const q = pts.map(p => this.P(p)); let n = null;
    for (let i = 1; i + 1 < q.length && !n; i++) { const a = soma3(q[i], q[0], -1), b = soma3(q[i + 1], q[0], -1), k = cruz(a, b); if (Math.hypot(...k) > 1e-9) n = norm(k); } if (!n) return this;
    const t = Math.abs(n[1]) > .99 ? [1, 0, 0] : norm([n[2], 0, -n[0]]), b = cruz(n, t), e = ESCALA[mat] * (op.esc || 1);
    const uv = q.map(p => { const u = esc(p, t) / e, v = esc(p, b) / e; return op.gira ? [v, u] : [u, v]; });
    for (let i = 1; i + 1 < q.length; i++) for (const k of [0, i, i + 1]) this.V(q[k], n, uv[k][0], uv[k][1], mat, op);
    return this;
  }
  quad(a, b, c, d, mat, op) { return this.plano([a, b, c, d], mat, op); }
  caixa(x, y, z, w, h, d, mat, op = {}) {                     // x, z no centro e y na base
    const a = x - w / 2, b = x + w / 2, c = z - d / 2, e = z + d / 2, t = y + h, s = op.sem || "";
    if (!s.includes("f")) this.quad([a, y, e], [b, y, e], [b, t, e], [a, t, e], mat, op); if (!s.includes("t")) this.quad([b, y, c], [a, y, c], [a, t, c], [b, t, c], mat, op);
    if (!s.includes("d")) this.quad([b, y, e], [b, y, c], [b, t, c], [b, t, e], mat, op); if (!s.includes("e")) this.quad([a, y, c], [a, y, e], [a, t, e], [a, t, c], mat, op);
    if (!s.includes("c")) this.quad([a, t, e], [b, t, e], [b, t, c], [a, t, c], mat, op); if (op.baixo) this.quad([a, y, c], [b, y, c], [b, y, e], [a, y, e], mat, op);
    return this;
  }
  viga(p, q, esp, mat, op = {}) {                             // barra de secao quadrada entre dois pontos
    const d = norm(soma3(q, p, -1)), u = norm(cruz(d, Math.abs(d[1]) > .95 ? [1, 0, 0] : [0, 1, 0])), v = cruz(u, d), w = (op.w || esp) / 2, h = esp / 2;
    const k = (o, a, b) => [0, 1, 2].map(i => o[i] + u[i] * a * w + v[i] * b * h), A = [k(p, -1, -1), k(p, 1, -1), k(p, 1, 1), k(p, -1, 1)], B = [k(q, -1, -1), k(q, 1, -1), k(q, 1, 1), k(q, -1, 1)], o = { gira: Math.abs(d[1]) < .7, ...op };
    for (let i = 0; i < 4; i++) { const j = (i + 1) % 4; this.quad(A[j], A[i], B[i], B[j], mat, o); }
    return this.quad(A[0], A[1], A[2], A[3], mat, o).quad(B[3], B[2], B[1], B[0], mat, o);
  }
  torno(x, y, z, perfil, n, mat, op = {}) {                   // perfil: [[raio, altura], ...] de baixo para cima
    const e = ESCALA[mat] * (op.esc || 1), rm = Math.max(...perfil.map(p => p[0])), f = op.fase || 0, arco = op.arco || 6.28319; let v0 = 0; const vz = Math.max(1, Math.round(rm * arco / e));
    for (let k = 0; k + 1 < perfil.length; k++) {
      const [r0, h0] = perfil[k], [r1, h1] = perfil[k + 1], c = Math.hypot(r1 - r0, h1 - h0); if (c < 1e-6) continue; const ny = (r0 - r1) / c, nr = (h1 - h0) / c, v1 = v0 + c / e;
      const N = (q, a) => { const t = op.duro ? null : perfil[q], an = op.duro ? null : perfil[q - 1], pr = perfil[q + 1]; let y = ny, r = nr; if (t && (q === k ? an : pr)) { const o = q === k ? [an, t] : [t, pr], d = Math.hypot(o[1][0] - o[0][0], o[1][1] - o[0][1]) || 1; y = (ny + (o[0][0] - o[1][0]) / d) / 2; r = (nr + (o[1][1] - o[0][1]) / d) / 2; } const l = Math.hypot(y, r) || 1; return this.R([Math.cos(a) * r / l, y / l, Math.sin(a) * r / l]); };
      for (let i = 0; i < n; i++) {
        const a = f - i / n * arco, b = f - (i + 1) / n * arco, am = (a + b) / 2, A = op.duro ? am : a, B = op.duro ? am : b, P = (r, h, t) => this.P([x + Math.cos(t) * r, y + h, z + Math.sin(t) * r]), u0 = i / n * vz, u1 = (i + 1) / n * vz;
        const q = [[P(r0, h0, a), N(k, A), u0, v0], [P(r0, h0, b), N(k, B), u1, v0], [P(r1, h1, b), N(k + 1, B), u1, v1], [P(r1, h1, a), N(k + 1, A), u0, v1]];
        for (const j of r1 < 1e-4 ? [0, 1, 2] : r0 < 1e-4 ? [1, 2, 3] : [0, 1, 2, 0, 2, 3]) this.V(...q[j], mat, op);
      }
      v0 = v1;
    }
    return this;
  }
  R(n) { return [this.c * n[0] + this.s * n[2], n[1], this.c * n[2] - this.s * n[0]]; }
  tubo(pts, raios, n, mat, op = {}) {                         // tronco, galho, braco: secao redonda ao longo de um caminho
    const e = ESCALA[mat] * (op.esc || 1); let ant = null, v = 0, u = null;
    pts.forEach((p, k) => {
      const d = norm(soma3(pts[Math.min(k + 1, pts.length - 1)], pts[Math.max(k - 1, 0)], -1)); u = u ? norm(soma3(u, d, -esc(u, d))) : norm(cruz(d, Math.abs(d[1]) > .9 ? [1, 0, 0] : [0, 1, 0])); const w = cruz(d, u), r = raios[k];
      if (k) v += Math.hypot(...soma3(p, pts[k - 1], -1)) / e; const anel = [];
      for (let i = 0; i <= n; i++) { const a = i / n * 6.28319, c = Math.cos(a), s = Math.sin(a), fu = op.fundo || 1, q = [0, 1, 2].map(j => u[j] * c * fu + w[j] * s), nq = fu === 1 ? q : norm([0, 1, 2].map(j => u[j] * c / fu + w[j] * s)); anel.push([this.P([p[0] + q[0] * r, p[1] + q[1] * r, p[2] + q[2] * r]), this.R(nq), i / n * Math.max(1, Math.round(raios[0] * 6.28 / e)), v]); }
      if (ant) for (let i = 0; i < n; i++) for (const j of [ant[i], ant[i + 1], anel[i + 1], ant[i], anel[i + 1], anel[i]]) this.V(...j, mat, op); ant = anel;
    });
    if (op.tampa) { const c = pts[pts.length - 1], d = norm(soma3(c, pts[pts.length - 2], -1)); for (let i = 0; i < n; i++) { this.V(this.P(c), this.R(d), .5, .5, mat, op); this.V(ant[i][0], this.R(d), ant[i][2], 0, mat, op); this.V(ant[i + 1][0], this.R(d), ant[i + 1][2], 0, mat, op); } }
    return this;
  }
  bola(x, y, z, r, mat, op = {}, n = 8, sy = 1) { const p = []; for (let i = 0; i <= n / 2 + 1; i++) { const a = -Math.PI / 2 + i / (n / 2 + 1) * Math.PI; p.push([Math.max(Math.cos(a) * r, 0), Math.sin(a) * r * sy]); } return this.torno(x, y, z, p, n, mat, op); }
  pacote() {                                                  // 28 bytes por vertice
    const n = this.p.length / 3, d = new ArrayBuffer(n * 28), f = new Float32Array(d), b = new Int8Array(d), u = new Uint8Array(d);
    for (let i = 0; i < n; i++) { f[i * 7] = this.p[i * 3]; f[i * 7 + 1] = this.p[i * 3 + 1]; f[i * 7 + 2] = this.p[i * 3 + 2]; for (let k = 0; k < 4; k++) { b[i * 28 + 12 + k] = Math.round(this.n[i * 4 + k] * 127); u[i * 28 + 24 + k] = this.m[i * 4 + k]; } f[i * 7 + 4] = this.uv[i * 2]; f[i * 7 + 5] = this.uv[i * 2 + 1]; }
    return d;
  }
}

// ------------------------------------------------------------ paredes com vaos de verdade
const PAR = { s: 1, f: FL.parede };
function parede(m, x0, x1, y0, y1, z, vaos, mat = MAT.reboco, op = PAR) {
  const v = [...vaos].sort((a, b) => a.x - b.x); let x = x0; const Q = (a, b, c, d) => b - a > 1e-3 && d - c > 1e-3 && m.quad([a, c, z], [b, c, z], [b, d, z], [a, d, z], mat, op);
  for (const o of v) { const a = o.x - o.w / 2, b = o.x + o.w / 2; Q(x, a, y0, y1); Q(a, b, y0, o.y); Q(a, b, o.y + o.h, y1); x = b; } Q(x, x1, y0, y1);
}
function vao(m, o, z, det, mat = MAT.reboco, op = PAR) {      // o: {x, y, w, h, t, arco, aro}
  const { x, y, w, h } = o, a = x - w / 2, b = x + w / 2, t = y + h, f = o.fundo ?? .24, T = MAT.tabua, C2 = { s: 2 }, aro = o.aro ?? "madeira", A = aro === "pedra" ? MAT.cantaria : aro === "cal" ? MAT.reboco : T, Ao = aro === "pedra" ? {} : aro === "cal" ? { s: 3 } : C2;
  if (det === "relevo") {
    const l = .14, k = o.t === "porta" ? [T, C2] : [MAT.ferro, { f: FL.vidro }]; m.quad([a, y, z + .012], [b, y, z + .012], [b, t, z + .012], [a, t, z + .012], k[0], k[1]); for (const q of [a - l / 2, b + l / 2]) m.caixa(q, y, z + .035, l, h, .07, A, Ao); m.caixa(x, t, z + .04, w + 2 * l + .06, .17, .08, A, { ...Ao, baixo: 1 });
    if (o.t === "porta") { for (const q of [-1, 1]) m.caixa(x + q * w / 4, y + h * .1, z + .02, w * .34, h * .8, .03, T, C2); } else { m.caixa(x, y - .12, z + .06, w + 2 * l + .08, .12, .12, A, { ...Ao, baixo: 1 }); for (const q of [-1, 0, 1]) m.caixa(x + q * (w / 2 - .02), y, z + .02, .04, h, .025, T, { s: 3 }); for (const q of [.02, .33, .5, .66, .97]) m.caixa(x, y + h * q - .015, z + .02, w, .03, .025, T, { s: 3 }); } return;
  }
  if (!det) {
    if (o.t === "arco") m.quad([a, y, z + .02], [b, y, z + .02], [b, t, z + .02], [a, t, z + .02], MAT.ferro, { f: FL.escuro });
    else { m.quad([a - .13, y - (o.t === "janela" ? .12 : 0), z + .02], [b + .13, y - (o.t === "janela" ? .12 : 0), z + .02], [b + .13, t + .17, z + .02], [a - .13, t + .17, z + .02], A, Ao); const k = o.t === "porta" ? [T, C2] : [MAT.ferro, { f: FL.vidro }]; m.quad([a, y, z + .04], [b, y, z + .04], [b, t, z + .04], [a, t, z + .04], k[0], k[1]); }
    return;
  }
  const z1 = z - f; m.quad([a, y, z], [a, y, z1], [a, t, z1], [a, t, z], mat, op).quad([b, y, z1], [b, y, z], [b, t, z], [b, t, z1], mat, op).quad([a, y, z], [b, y, z], [b, y, z1], [a, y, z1], aro === "cal" ? mat : MAT.cantaria, {});
  const n = o.arco ? 8 : 0, ar = i => { const q = i / n * 2 - 1, r = o.arco * w / 2; return [x + q * w / 2, t - r + r * Math.sqrt(Math.max(0, 1 - q * q))]; };
  if (n) for (let i = 0; i < n; i++) { const p = ar(i), q = ar(i + 1); m.quad([p[0], p[1], z], [q[0], q[1], z], [q[0], t, z], [p[0], t, z], mat, op).quad([q[0], q[1], z], [p[0], p[1], z], [p[0], p[1], z1], [q[0], q[1], z1], mat, op); }
  else m.quad([b, t, z], [a, t, z], [a, t, z1], [b, t, z1], mat, op);
  if (aro !== "nada") {                                       // moldura com verga curva
    const l = o.la || .15, s = .07; m.caixa(a - l / 2 + .02, y, z + s / 2, l, h - (n ? o.arco * w / 2 : 0), s, A, Ao).caixa(b + l / 2 - .02, y, z + s / 2, l, h - (n ? o.arco * w / 2 : 0), s, A, Ao);
    const N = n || 6, de = i => n ? ar(i) : [a - l + (w + 2 * l) * i / N, t], para = i => { const q = i / N * 2 - 1; if (!n) return [a - l + (w + 2 * l) * i / N, t + l * .9 + .11 * (1 - q * q) * (o.reta ? 0 : 1)]; const p = ar(i); return [x + (p[0] - x) * (1 + 2 * l / w), p[1] + l * (.35 + .65 * Math.sqrt(Math.max(0, 1 - q * q)))]; };
    for (let i = 0; i < N; i++) { const p = de(i), q = de(i + 1), r = para(i + 1), k = para(i); m.quad([p[0], p[1], z + s], [q[0], q[1], z + s], [r[0], r[1], z + s], [k[0], k[1], z + s], A, Ao).quad([k[0], k[1], z + s], [r[0], r[1], z + s], [r[0], r[1], z], [k[0], k[1], z], A, Ao).quad([q[0], q[1], z + s], [p[0], p[1], z + s], [p[0], p[1], z], [q[0], q[1], z], A, Ao); }
    if (o.t === "janela") m.caixa(x, y - .13, z + .06, w + 2 * l + .1, .13, .16, A, { ...Ao, baixo: 1 });
  }
  const zi = z - f * .62;
  if (o.t === "arco") { if (o.cheio !== false) m.quad([a, y, z1], [b, y, z1], [b, t, z1], [a, t, z1], MAT.ferro, { f: FL.escuro }); return; }
  if (o.t === "porta") {
    m.quad([a, y, zi], [b, y, zi], [b, t, zi], [a, t, zi], T, C2); for (const q of [-1, 1]) for (const [k, g] of [[.10, .30], [.46, .46]]) m.caixa(x + q * w / 4, y + h * k, zi + .02, w * .34, h * g, .05, T, C2);
    m.caixa(x, y, zi + .02, .05, h, .05, T, C2).bola(x + .1, y + h * .42, zi + .07, .035, MAT.ferro, { s: TONS.latao }, 5);
  } else {                                                    // janela ou porta envidracada
    const k = o.t === "balcao" ? h * .32 : 0; if (k) m.quad([a, y, zi], [b, y, zi], [b, y + k, zi], [a, y + k, zi], T, C2);
    m.quad([a, y + k, zi], [b, y + k, zi], [b, t, zi], [a, t, zi], MAT.ferro, { f: FL.vidro }); const B = { s: 3 }, e = .035;
    for (const q of [-.5, -.17, .17, .5]) m.caixa(x + q * (w - e), y + k, zi + .015, e * (Math.abs(q) > .4 ? 1.8 : 1), h - k, .03, T, B); const nh = Math.round((h - k) / .38); for (let i = 0; i <= nh; i++) m.caixa(x, y + k + (h - k - e) * i / nh, zi + .015, w, i === nh >> 1 ? e * 1.8 : e, .03, T, B);
    if (o.folhas) for (const q of [-1, 1]) { const c = x + q * (w / 2 + .17 + w / 4); m.caixa(c, y, z + .05, w / 2, h, .05, T, C2); for (const r of [.14, .78]) m.caixa(c, y + h * r, z + .085, w / 2, .08, .03, T, C2); }
  }
  if (o.t === "balcao" && o.grade !== false) {                // sacada de ferro
    const g = o.saca || .62, l = w / 2 + .34; m.caixa(x, y - .16, z + g / 2, 2 * l, .16, g, MAT.cantaria, { baixo: 1 }); for (const q of [-l + .15, l - .15]) m.caixa(x + q, y - .42, z + g * .3, .14, .26, g * .6, MAT.cantaria, { baixo: 1 });
    const F = MAT.ferro, N = Math.round(2 * l / .14); for (const yy of [.12, .98]) { m.caixa(x, y + yy, z + g - .04, 2 * l, .035, .035, F, { baixo: 1 }); for (const q of [-l, l]) m.caixa(x + q * .985, y + yy, z + g / 2, .035, .035, g, F, { baixo: 1 }); }
    for (let i = 0; i <= N; i++) m.caixa(x - l + .02 + (2 * l - .04) * i / N, y + .12, z + g - .04, .018, .88, .018, F, { sem: "c" }); for (const q of [-1, 1]) for (let i = 1; i < 4; i++) m.caixa(x + q * l * .985, y + .12, z + g * i / 4, .018, .88, .018, F, { sem: "c" });
  }
}
const fachada = (m, x0, x1, y0, y1, z, vaos, det, mat, op) => { parede(m, x0, x1, y0, y1, z, det ? vaos : [], mat, op); for (const v of vaos) vao(m, v, z, det, mat, op); };

// ------------------------------------------------------------ telhados com galbo (a caida suaviza no beiral)
function telhado(m, w, d, y, alt, det, o = {}) {              // cumeeira ao longo de x; aguas 2 ou 4
  const be = o.be ?? .62, bl = o.aguas === 4 ? be : o.bl ?? .04, mat = o.mat ?? MAT.telha, op = o.op || {}, hd = d / 2, hw = w / 2, rl = o.aguas === 4 ? Math.max(hw - hd * .92, 0) : hw + bl, g = det ? 1 : 0, gr = o.grosso || .11;
  const N = [[hw + bl, hd + be, y - .16], ...(g ? [[o.aguas === 4 ? hw - 1.0 : hw + bl, hd - 1.0, y + alt * .30 * Math.min(1.2, 2.4 / hd + .35)]] : []), [rl, 0, y + alt]];
  for (let i = 0; i + 1 < N.length; i++) {
    const [a, b, c] = N[i], [p, q, r] = N[i + 1]; m.quad([-a, c, b], [a, c, b], [p, r, q], [-p, r, q], mat, op).quad([a, c, -b], [-a, c, -b], [-p, r, -q], [p, r, -q], mat, op);
    if (o.aguas === 4) m.plano([[a, c, b], [a, c, -b], [p, r, -q], ...(q ? [[p, r, q]] : [])], mat, op).plano([[-a, c, -b], [-a, c, b], [-p, r, q], ...(q ? [[-p, r, -q]] : [])], mat, op);
  }
  const [a, b, c] = N[0], F = o.palha ? [mat, op] : [MAT.tabua, { s: TONS.madeira, ao: .55 }], bx = c - gr; // forro e testeira
  m.quad([-a, bx, b], [-a, bx, hd - .1], [a, bx, hd - .1], [a, bx, b], ...F).quad([a, bx, -b], [a, bx, -hd + .1], [-a, bx, -hd + .1], [-a, bx, -b], ...F);
  for (const q of [1, -1]) m.quad([-a * q, bx, b * q], [a * q, bx, b * q], [a * q, c, b * q], [-a * q, c, b * q], ...F);
  if (o.aguas === 4) for (const q of [1, -1]) m.quad([a * q, bx, b * q], [a * q, bx, -b * q], [a * q, c, -b * q], [a * q, c, b * q], ...F).quad([q * a, bx, q * b], [q * (hw - .1), bx, q * b], [q * (hw - .1), bx, -q * b], [q * a, bx, -q * b], ...F);
  else for (const q of [1, -1]) {                             // empenas
    const e = o.empena || [MAT.reboco, { s: 1 }], x = q * hw, pf = N.map(n => [x, n[2] - .03, Math.min(n[1], hd)]), L = [[x, y, hd], ...pf.slice(1)], R = [...pf.slice(1, -1).reverse().map(p => [p[0], p[1], -p[2]]), [x, y, -hd]], P = [...L, ...R];
    m.plano(q > 0 ? P.reverse() : P, ...e); if (bl > .1) for (let i = 0; i + 1 < N.length; i++) for (const s of [1, -1]) { const A = [q * a, N[i][2], s * N[i][1]], B = [q * N[i + 1][0], N[i + 1][2], s * N[i + 1][1]]; const f = [A, B, soma3(B, [0, -gr * 1.6, 0]), soma3(A, [0, -gr * 1.6, 0])]; m.plano(q * s > 0 ? f.reverse() : f, MAT.tabua, o.tabeira || { s: TONS.madeira }); }
  }
  if (det && !o.palha) {                                      // bocas de telha no beiral, cimalha e cumeeira
    const p = 2.4 / 9 * (op.esc || 1), I = N[1], bica = (n, f) => { for (let i = 0; i < n; i++) f(i); }, dz = b - I[1], dy = I[2] - c, l = Math.hypot(dz, dy), u = [dy / l, -dz / l], boca = (x, s) => { const z0 = b * s, y0 = c, r = .085, A = [], B = []; for (let k = 0; k <= 3; k++) { const t = Math.PI * k / 3; A.push([x - Math.cos(t) * r * s, y0 + .02 + Math.sin(t) * r, z0 + .07 * s]); B.push([x - Math.cos(t) * r * s, y0 + .02 + Math.sin(t) * r + .30 * dy / l, z0 - .30 * dz / l * s]); } for (let k = 0; k < 3; k++) m.quad(A[k + 1], A[k], B[k], B[k + 1], mat, op); m.plano([...A].reverse(), MAT.ferro, { f: FL.escuro }); };
    const nx = Math.floor(2 * a / p); bica(nx, i => { const x = -a + (i + .5) * 2 * a / nx; boca(x, 1); boca(x, -1); });
    if (o.aguas === 4) { const nz = Math.floor(2 * b / p); m.em(0, 0, 0, Math.PI / 2, () => bica(nz, i => { const x = -b + (i + .5) * 2 * b / nz, s = b; const bb = b; boca2(m, x, a, c, dz, dy, l, mat, op); })); m.em(0, 0, 0, -Math.PI / 2, () => bica(nz, i => boca2(m, -b + (i + .5) * 2 * b / nz, a, c, dz, dy, l, mat, op))); }
    m.tubo([[-rl, y + alt + .02, 0], [rl, y + alt + .02, 0]], [.12, .12], 6, mat, { ...op, gira: 1 }); if (o.aguas === 4) for (const q of [1, -1]) for (const s of [1, -1]) m.tubo(N.map(n => [q * n[0], n[2] + .03, s * n[1]]), N.map(() => .11), 5, mat, op);
    if (o.cimalha !== false) for (const s of [1, -1]) { m.caixa(0, y - .30, s * (hd + .07), w, .14, .14, MAT.reboco, { s: 3, baixo: 1 }).caixa(0, y - .17, s * (hd + .15), w, .13, .30, MAT.reboco, { s: 3, baixo: 1 }); if (o.aguas === 4) m.caixa(s * (hw + .07), y - .30, 0, .14, .14, d, MAT.reboco, { s: 3, baixo: 1 }).caixa(s * (hw + .15), y - .17, 0, .30, .13, d + .3, MAT.reboco, { s: 3, baixo: 1 }); }
  }
}
function boca2(m, x, z0, c, dz, dy, l, mat, op) { const r = .085, A = [], B = []; for (let k = 0; k <= 3; k++) { const t = Math.PI * k / 3; A.push([x - Math.cos(t) * r, c + .02 + Math.sin(t) * r, z0 + .07]); B.push([x - Math.cos(t) * r, c + .02 + Math.sin(t) * r + .30 * dy / l, z0 - .30 * dz / l]); } for (let k = 0; k < 3; k++) m.quad(A[k + 1], A[k], B[k], B[k + 1], mat, op); m.plano([...A].reverse(), MAT.ferro, { f: FL.escuro }); }

// ------------------------------------------------------------ casas
const alicerce = (m, w, d, h = .3, mat = MAT.pedraBruta) => m.caixa(0, -3, 0, w + .12, 3 + h, d + .12, mat);
function corpo(m, w, d, y0, y1, mat = MAT.reboco, op = PAR, frente = true) { m.caixa(0, y0, 0, w, y1 - y0, d, mat, { ...op, sem: "c" + (frente ? "f" : "") }); }
function espalha(w, n, f) { const s = w / n; return Array.from({ length: n }, (_, i) => f(-w / 2 + s * (i + .5), i)); }
function cunhais(m, w, d, y0, y1, mat = MAT.reboco, op = { s: 2 }, l = .34) { for (const q of [-1, 1]) { m.caixa(q * (w / 2 - l / 2 + .04), y0, d / 2 + .03, l, y1 - y0, .08, mat, op).caixa(q * (w / 2 + .03), y0, d / 2 - l / 2 + .05, .06, y1 - y0, l, mat, op); } }
const REL = det => det ? "relevo" : false;
function fundos(m, w, d, y, det, n = 2, op) { m.em(0, 0, 0, Math.PI, () => { for (const v of espalha(w * .9, n, (x, i) => i ? { x, y: y + 1.1, w: .95, h: 1.2, t: "janela" } : { x, y, w: 1, h: 2.2, t: "porta" })) vao(m, v, d / 2, REL(det), MAT.reboco, op); }); }

function terrea(w, d, det) {
  const m = new Malha(), b = .3, h = 3.75, n = w < 7 ? 3 : w < 10 ? 4 : 6, ip = n === 3 ? 0 : n === 4 ? 1 : 3, pe = n === 4 || n === 6;
  alicerce(m, w, d, b); corpo(m, w, d, b, h); const s = w / n;
  fachada(m, -w / 2, w / 2, b, h, d / 2, espalha(w - .5, n, (x, i) => i === ip ? { x, y: b, w: 1.18, h: 2.5, t: "porta", aro: pe ? "pedra" : "madeira" } : { x, y: 1.25, w: 1.02, h: 1.6, t: "janela", aro: pe ? "pedra" : "madeira", folhas: s > 2.05 && i % 2 === 0 }), det);
  if (det) { cunhais(m, w, d, b, h - .2); const px = espalha(w - .5, n, x => x)[ip]; for (const [a, c] of [[-w / 2 + .3, px - .76], [px + .76, w / 2 - .3]]) if (c - a > .2) m.caixa((a + c) / 2, b, d / 2 + .012, c - a, .62, .024, MAT.reboco, { s: 2 }); m.caixa(px, 0, d / 2 + .3, 1.7, .17, .55, MAT.cantaria).caixa(px, -.4, d / 2 + .45, 1.9, .42, .85, MAT.cantaria); }
  fundos(m, w, d, b, det, w > 8 ? 3 : 2); telhado(m, w, d, h, w > 11 ? 2.5 : 2.5, det, { aguas: w > 11 ? 4 : 2 }); return m;
}
function sobrado(w, d, det) {
  const m = new Malha(), b = .3, p = 3.65, h = 7.25, n = w < 8 ? 3 : w < 11 ? 4 : 5, meio = n >> 1, rico = w > 11, aro = w > 8 ? "pedra" : "madeira", C = aro === "pedra" ? [MAT.cantaria, {}] : [MAT.reboco, { s: 2 }];
  alicerce(m, w, d, b); corpo(m, w, d, b, h);
  fachada(m, -w / 2, w / 2, b, p, d / 2, espalha(w - .6, n, (x, i) => rico && i === meio ? { x, y: b, w: 1.7, h: 2.85, t: "porta", aro, la: .24, arco: .5 } : i % 2 === (n === 4 ? 1 : 0) ? { x, y: b, w: 1.15, h: 2.55, t: "porta", aro } : { x, y: 1.2, w: 1.0, h: 1.65, t: "janela", aro }), det);
  fachada(m, -w / 2, w / 2, p, h, d / 2, espalha(w - .6, n, (x, i) => ({ x, y: p + .22, w: 1.08, h: 2.5, t: "balcao", aro, grade: !(rico && Math.abs(i - meio) < 2) })), det);
  if (det) {
    cunhais(m, w, d, b, h - .2, ...C, .42); m.caixa(0, p - .02, d / 2 + .05, w + .1, .16, .12, ...C); m.caixa(0, -.4, d / 2 + .3, w, .55, .6, MAT.cantaria);
    if (rico) { const l = (w - .6) / n * 1.5, g = .95, y = p + .22, F = MAT.ferro; m.caixa(0, y - .18, d / 2 + g / 2, 2 * l, .18, g, MAT.cantaria, { baixo: 1 }); for (const q of [-.92, -.45, 0, .45, .92]) m.caixa(q * l, y - .52, d / 2 + .25, .2, .36, .5, MAT.cantaria, { baixo: 1 }); for (const yy of [.1, 1]) { m.caixa(0, y + yy, d / 2 + g - .05, 2 * l, .04, .04, F, { baixo: 1 }); for (const q of [-l, l]) m.caixa(q, y + yy, d / 2 + g / 2, .04, .04, g, F, { baixo: 1 }); } const N = Math.round(2 * l / .15); for (let i = 0; i <= N; i++) m.caixa(-l + 2 * l * i / N, y + .1, d / 2 + g - .05, .02, .9, .02, F, { sem: "c" }); }
  }
  fundos(m, w, d, b, det, 2); m.em(0, p, 0, Math.PI, () => { for (const v of espalha(w * .9, n - 1, x => ({ x, y: .9, w: .95, h: 1.4, t: "janela" }))) vao(m, v, d / 2, REL(det)); });
  if (rico) for (const a of [1, -1]) m.em(0, p, 0, a * Math.PI / 2, () => { for (const v of espalha(d * .85, 4, x => ({ x, y: .9, w: 1, h: 1.5, t: "janela", aro }))) vao(m, v, w / 2, REL(det), MAT.reboco); });
  telhado(m, w, d, h, rico ? 2.9 : 2.8, det, { aguas: rico ? 4 : 2, be: .75 }); return m;
}
function platibanda(w, d, det) {                              // casinha de fachada enfeitada do sertao
  const m = new Malha(), b = .22, h = 3.9, L = w > 7, n = L ? 4 : 3, z = d / 2, B = { s: 3 }, D = { s: 2 }, R = MAT.reboco;
  alicerce(m, w, d, b, MAT.cantaria); corpo(m, w, d, b, h); fachada(m, -w / 2, w / 2, b, h, z, espalha(w - .5, n, (x, i) => i === (L ? 1 : 0) ? { x, y: b, w: 1.1, h: 2.45, t: "porta", aro: "cal", la: .2, reta: 1 } : { x, y: 1.15, w: .98, h: 1.5, t: "janela", aro: "cal", la: .2, reta: 1 }), det);
  const H = w / 2, pf = L ? [[-H, .75], [-H * .62, .75], [-H * .62, 1.15], [-H * .3, 1.15], [-H * .24, 1.5], [0, 1.72], [H * .24, 1.5], [H * .3, 1.15], [H * .62, 1.15], [H * .62, .75], [H, .75]] : [[-H, .7], [-H * .72, 1.0], [-H * .4, 1.0], [-H * .4, 1.42], [H * .4, 1.42], [H * .4, 1.0], [H * .72, 1.0], [H, .7]];
  for (let i = 0; i + 1 < pf.length; i++) { const [a, p] = pf[i], [c, q] = pf[i + 1]; if (c - a > .01) m.quad([a, h, z], [c, h, z], [c, h + q, z], [a, h + p, z], R, { s: 1 }).quad([c, h, z - .25], [a, h, z - .25], [a, h + p, z - .25], [c, h + q, z - .25], R, { s: 1 }); m.quad([a, h + p, z + .06], [c, h + q, z + .06], [c, h + q, z - .25], [a, h + p, z - .25], R, B); if (det && c - a > .01) m.quad([a, h + p - .12, z + .06], [c, h + q - .12, z + .06], [c, h + q, z + .06], [a, h + p, z + .06], R, B); else if (det) m.caixa((a + c) / 2, h + Math.min(p, q) - .12, z + .03, .12, Math.abs(q - p) + .12, .07, R, B); }
  m.quad([H, h, z], [H, h, z - .25], [H, h + .7, z - .25], [H, h + .7, z], R, { s: 1 }).quad([-H, h, z - .25], [-H, h, z], [-H, h + .7, z], [-H, h + .7, z - .25], R, { s: 1 });
  m.caixa(0, h - .12, z + .05, w, .16, .12, R, { ...B, baixo: 1 });
  if (det) { m.caixa(0, b, z + .015, w, .0, .03, R, D); for (const q of [-1, 1]) m.caixa(q * (H - .16), b, z + .03, .3, h - b - .12, .07, R, D); m.caixa(0, 3.3, z + .02, w - .7, .1, .05, R, D); const losango = (x, y, r, o) => m.quad([x, y - r, z + .05], [x + r, y, z + .05], [x, y + r, z + .05], [x - r, y, z + .05], R, o); losango(0, h + .78, .42, D); losango(0, h + .78, .22, B); for (const q of [-.46, .46]) if (L) { losango(q * w, h + .42, .0, D); losango(q * w * .78, h + .5, .24, D); } for (const v of espalha(w - .5, n, x => x)) losango(v, 3.55, .13, B); m.caixa(0, -.3, z + .35, w, .42, .75, MAT.cantaria); }
  fundos(m, w, d, b, det, 2); m.em(0, 0, -.15, 0, () => telhado(m, w - .1, d - .5, h - .1, 1.25, false, { be: .12 })); return m;
}
function porch(m, w, z0, f, y, h, det, n, mat = [MAT.telha, {}], ga = true) {  // varanda com esteios
  const z = z0 + f; m.caixa(0, -3, z0 + f / 2, w, 3 + y, f, MAT.pedraBruta); m.quad([-w / 2, y + .02, z], [w / 2, y + .02, z], [w / 2, y + .02, z0], [-w / 2, y + .02, z0], MAT.tabua, { s: TONS.madeira, gira: 1 });
  for (const x of espalha(w * n / (n - 1) - .3, n, q => q)) { m.caixa(x, y, z - .18, .15, h - .05, .15, MAT.tabua, { s: 2 }); if (det) for (const s of [-1, 1]) m.viga([x, y + h - .62, z - .18], [x + s * .45, y + h - .1, z - .18], .08, MAT.tabua, { s: 2 }); }
  m.caixa(0, y + h - .1, z - .18, w, .16, .16, MAT.tabua, { s: 2, gira: 1, baixo: 1 }); m.quad([-w / 2 - .2, y + h - .1, z + .4], [w / 2 + .2, y + h - .1, z + .4], [w / 2 + .2, y + h + .75, z0], [-w / 2 - .2, y + h + .75, z0], ...mat).quad([w / 2 + .2, y + h - .17, z + .4], [-w / 2 - .2, y + h - .17, z + .4], [-w / 2 - .2, y + h + .68, z0], [w / 2 + .2, y + h + .68, z0], MAT.tabua, { s: TONS.madeira, ao: .6 });
  if (det && ga) { const e = espalha(w * n / (n - 1) - .3, n, q => q); for (let i = 0; i + 1 < n; i++) if (i !== (n - 1 >> 1)) { for (const yy of [.45, .9]) m.caixa((e[i] + e[i + 1]) / 2, y + yy, z - .18, e[i + 1] - e[i], .07, .07, MAT.tabua, { s: 2, gira: 1, baixo: 1 }); const k = Math.round((e[i + 1] - e[i]) / .22); for (let j = 1; j < k; j++) m.caixa(e[i] + (e[i + 1] - e[i]) * j / k, y + .1, z - .18, .05, .8, .04, MAT.tabua, { s: 2, sem: "c" }); } }
}
function madeira(w, d, det) {                                 // casa de araucaria com lambrequim
  const m = new Malha(), b = .75, h = 3.95, T = MAT.tabua, P = { s: 1 }, f = 1.9, D = d - f, z = D / 2 - f / 2 + .0, L = w > 9;
  m.em(0, 0, -f / 2, 0, () => {
    alicerce(m, w, D, b); corpo(m, w, D, b, h, T, P); fachada(m, -w / 2, w / 2, b, h, D / 2, espalha(w - .8, L ? 4 : 3, (x, i) => i === 1 ? { x, y: b, w: 1.05, h: 2.25, t: "porta", reta: 1 } : { x, y: b + .85, w: 1.05, h: 1.35, t: "janela", reta: 1, folhas: L }), det, T, P);
    if (det) { for (const q of [-1, 1]) for (const s of [-1, 1]) m.caixa(q * w / 2, b, s * D / 2, .2, h - b, .2, T, { s: 2 }); m.caixa(0, b, 0, w + .1, .16, D + .1, T, { s: 2, gira: 1 }); }
    for (const a of [1, -1]) m.em(0, 0, 0, a * Math.PI / 2, () => { for (const v of espalha(D * .8, 2, x => ({ x, y: b + .85, w: 1, h: 1.3, t: "janela", reta: 1 }))) vao(m, v, w / 2, REL(det), T, P); }); fundos(m, w, D, b, det, 2, P);
    m.em(0, 0, 0, Math.PI / 2, () => telhado(m, D, w, h, w * .50, det, { be: .65, bl: .75, empena: [T, P], cimalha: false, tabeira: { s: 2 } }));
    for (const s of [1, -1]) m.em(0, 0, 0, s > 0 ? 0 : Math.PI, () => {
      vao(m, { x: 0, y: h + .75, w: .95, h: 1.15, t: "janela", reta: 1 }, D / 2 + .01, REL(det), T, P);
      if (det) { const N = Math.round(w / .3), zz = D / 2 + .78; for (const q of [-1, 1]) for (let i = 0; i < N / 2 + 1; i++) { const t = (i + .5) / (N / 2 + 1), hh = t < .24 ? mistura(h - .2, h + w * .15, t / .24) : mistura(h + w * .15, h + w * .5, (t - .24) / .76), x = q * mistura(w / 2 + .65, 0, t), y = hh - .12; m.plano(q > 0 ? [[x - .13, y, zz], [x - .13, y - .16, zz], [x, y - .36, zz], [x + .13, y - .16, zz], [x + .13, y, zz]] : [[x - .13, y, zz], [x - .13, y - .16, zz], [x, y - .36, zz], [x + .13, y - .16, zz], [x + .13, y, zz]], T, { s: 2 }); } }
    });
    m.caixa(w / 2 - 1.1, h - .5, -D * .2, .75, w * .5 + 1.3, .75, MAT.pedraBruta).caixa(w / 2 - 1.1, h + w * .5 + .75, -D * .2, .95, .15, .95, MAT.cantaria, { baixo: 1 });
  });
  porch(m, w * .94, D / 2 - f / 2, f, b - .12, 2.35, det, L ? 5 : 4); for (let i = 0; i < 3; i++) m.caixa(-w * (L ? .12 : 0), -.6, d / 2 + .18 + i * .3, 1.6, .55 + .6 - i * .21, .3, MAT.tabua, { s: TONS.madeira }); return m;
}
function adobe(w, d, det) {
  const m = new Malha(), b = .25, h = 3.1, f = w > 9 ? 2.1 : 0, D = d - f; m.em(0, 0, -f / 2, 0, () => {
    alicerce(m, w, D, b); corpo(m, w, D, b, h); const n = w > 9 ? 4 : 3; fachada(m, -w / 2, w / 2, b, h, D / 2, espalha(w - .7, n, (x, i) => i === 1 ? { x, y: b, w: 1.1, h: 2.15, t: "porta", reta: 1, la: .18 } : { x, y: 1.1, w: .95, h: 1.15, t: "janela", reta: 1, la: .18 }), det);
    if (det) { for (const q of [-1, 1]) m.caixa(q * (w / 2 - .06), b, D / 2 - .06, .26, h - b, .26, MAT.tabua, { s: TONS.madeira }); m.caixa(0, h - .22, D / 2 + .02, w, .2, .14, MAT.tabua, { s: TONS.madeira, gira: 1, baixo: 1 }); for (let i = 0; i < 6; i++) m.viga([-w / 2 + .5 + i * (w - 1) / 5, h - .06, D / 2 - .3], [-w / 2 + .5 + i * (w - 1) / 5, h - .16, D / 2 + .62], .11, MAT.tabua, { s: TONS.madeira }); }
    fundos(m, w, D, b, det, 2); telhado(m, w, D, h, 2.1, det, { aguas: w > 9 ? 4 : 2, bl: .35, cimalha: false, be: .7 });
  }); if (f) porch(m, w, D / 2 - f / 2, f, .2, 2.25, det, 5, [MAT.telha, {}], false); return m;
}
function taipa(w, d, det) {                                   // pau a pique coberto de palha
  const m = new Malha(), b = .12, h = 2.6, T = MAT.taipa, P = { s: 1 }, M = { s: TONS.madeira }; alicerce(m, w, d, b); corpo(m, w, d, b, h, T, P); fachada(m, -w / 2, w / 2, b, h, d / 2, [{ x: -w * .12, y: b, w: 1.05, h: 1.95, t: "porta", reta: 1 }, { x: w * .27, y: 1.0, w: .9, h: .9, t: "janela", reta: 1 }], det, T, P);
  for (const x of [-w / 2, w / 2, w * .08]) for (const z of [-d / 2, d / 2]) m.tubo([[x, -.6, z], [x + .03, h + .1, z]], [.1, .085], det ? 6 : 4, MAT.casca); fundos(m, w, d, b, det, 2, P);
  telhado(m, w, d, h, 2.5, det, { be: .85, bl: .55, mat: MAT.palha, palha: 1, grosso: .26, empena: [MAT.palha, {}], tabeira: { s: TONS.palha } }); m.tubo([[-w / 2 - .55, h + 2.5, 0], [w / 2 + .55, h + 2.5, 0]], [.22, .22], 6, MAT.palha);
  if (det) for (let i = 0; i < 7; i++) { const x = -w / 2 + i * w / 6; for (const s of [-1, 1]) m.viga([x, h + 2.72, s * .02], [x + .05 * s, h + 2.1, s * .72], .06, MAT.casca); } return m;
}
function palafita(w, d, det) {
  const m = new Malha(), b = 1.7, h = 4.4, T = MAT.tabua, P = { s: 1 }, M = { s: TONS.madeira }, f = 2, D = d - f; for (const x of espalha(w, 4, q => q * 1.25)) for (const z of espalha(d, 4, q => q * 1.25)) m.tubo([[x, -3.4, z], [x, b, z]], [.13, .12], det ? 6 : 4, MAT.casca);
  m.caixa(0, b - .16, 0, w + .5, .16, d + .3, T, { ...M, gira: 1, baixo: 1 }); if (det) for (const z of espalha(d, 4, q => q * 1.25)) m.viga([-w / 2, b - .22, z], [w / 2, b - .22, z], .16, T, M);
  m.em(0, 0, -f / 2, 0, () => {
    corpo(m, w, D, b, h, T, P); fachada(m, -w / 2, w / 2, b, h, D / 2, espalha(w - .6, 3, (x, i) => i === 1 ? { x, y: b, w: 1, h: 2.05, t: "porta", reta: 1 } : { x, y: b + .8, w: 1, h: 1.1, t: "janela", reta: 1, folhas: w > 8 }), det, T, P); fundos(m, w, D, b, det, 2, P); for (const q of [-1, 1]) for (const s of [-1, 1]) m.caixa(q * w / 2, b, s * D / 2, .16, h - b, .16, T, { s: 2 });
    const pa = w < 8; telhado(m, w, D, h, 2.2, det, pa ? { be: .7, bl: .5, mat: MAT.palha, palha: 1, grosso: .22, empena: [T, P], tabeira: { s: TONS.palha } } : { be: .6, bl: .5, empena: [T, P], cimalha: false, tabeira: { s: 2 } });
  });
  const z = d / 2; for (const x of [-w / 2, -w / 4, w / 4, w / 2]) m.caixa(x, b, z - .1, .12, 2.3, .12, T, M); m.quad([-w / 2 - .4, b + 2.25, z + .45], [w / 2 + .4, b + 2.25, z + .45], [w / 2 + .4, h + .15, z - f], [-w / 2 - .4, h + .15, z - f], w < 8 ? MAT.palha : MAT.telha, {}).quad([w / 2 + .4, b + 2.18, z + .45], [-w / 2 - .4, b + 2.18, z + .45], [-w / 2 - .4, h + .05, z - f], [w / 2 + .4, h + .05, z - f], T, { ...M, ao: .6 });
  for (const s of [-1, 1]) for (const yy of [.5, .95]) m.caixa(s * w * .375, b + yy, z - .1, w * .25, .07, .06, T, M); for (let i = 0; i < 6; i++) m.caixa(0, b - .3 - i * .28, z + .25 + i * .26, 1.3, .07, .3, T, { ...M, baixo: 1 }); for (const s of [-1, 1]) m.viga([s * .65, b - .05, z + .1], [s * .65, -.1, z + 1.75], .1, T, M);
  if (det) { m.viga([-w / 2 + .3, b + 1.9, z - .3], [-w / 4, b + 1.5, z - .3], .03, MAT.pano, { s: TONS.creme }); m.quad([-w / 2 + .3, b + 1.1, z - .3], [-w / 4, b + 1.0, z - .3], [-w / 4, b + 1.5, z - .3], [-w / 2 + .3, b + 1.9, z - .3], MAT.pano, { s: 2 }); } return m;
}

// ------------------------------------------------------------ igrejas e predios publicos
const cruzeta = (m, x, y, z, h, mat = MAT.ferro, op = {}, e = .09) => m.caixa(x, y, z, e, h, e, mat, op).caixa(x, y + h * .58, z, h * .56, e, e, mat, { ...op, baixo: 1 });
const BULBO = [[1.02, 0], [1.1, .10], [1.02, .28], [.80, .55], [.62, .92], [.50, 1.25], [.34, 1.52], [.16, 1.72], [.12, 1.95], [.20, 2.08], [.12, 2.22], [0, 2.32]], URNA = [[.28, 0], [.28, .12], [.14, .2], [.3, .48], [.34, .66], [.2, .86], [.08, .98], [.12, 1.1], [0, 1.28]];
function frontao(m, pts, y, z, g, det, mat = MAT.reboco, op = { s: 1 }) {     // recorte curvo simetrico, extrudado
  for (let i = 0; i + 1 < pts.length; i++) { const [a, p] = pts[i], [b, q] = pts[i + 1]; if (b - a > .005) m.quad([a, y, z], [b, y, z], [b, y + q, z], [a, y + p, z], mat, op).quad([b, y, z - g], [a, y, z - g], [a, y + p, z - g], [b, y + q, z - g], mat, op); m.quad([a, y + p, z + .12], [b, y + q, z + .12], [b, y + q, z - g - .05], [a, y + p, z - g - .05], MAT.cantaria, {}); if (det && b - a > .005) m.quad([a, y + p - .22, z + .12], [b, y + q - .22, z + .12], [b, y + q, z + .12], [a, y + p, z + .12], MAT.cantaria, {}).quad([b, y + q - .22, z + .12], [a, y + p - .22, z + .12], [a, y + p - .22, z], [b, y + q - .22, z], MAT.cantaria, {}); }
}
const voluta = (W, H) => { const p = []; for (let i = 0; i <= 24; i++) { const t = i / 24 * 2 - 1, a = Math.abs(t); p.push([t * W, H * (a > .78 ? .18 + .30 * Math.sin((1 - a) / .22 * 1.57) : a > .42 ? .48 + .10 * Math.cos((a - .42) / .36 * 3.1) : .58 + .42 * Math.sqrt(Math.max(0, 1 - (a / .42) ** 2)))]); } return p; };
function igreja(w, d, det) {
  const m = new Malha(), k = w / 16, tw = 3.9 * k, A = 10.2 * k, z = d / 2, nw = w * .64, fw = w - 2 * tw, C = MAT.cantaria, R = MAT.reboco, b = .9, seg = det ? 14 : 8, M = w > 20;
  m.caixa(0, -3, z * .0, w + 1.2, 3 + b, d + .6, C); for (let i = 0; i < 4; i++) m.caixa(0, -.6, z + .5 + i * .42, w * .72, .6 + b - (i + 1) * .18, .42, C);
  // corpo: nave, capela-mor e sacristia
  const cm = d * .30, nv = d - tw - cm; m.em(0, 0, z - tw - nv / 2, 0, () => {
    corpo(m, nw, nv, b, A * .86, R, PAR, false); m.em(0, 0, 0, Math.PI / 2, () => telhado(m, nv, nw, A * .86, nw * .34, det, { be: .6, bl: .02, cimalha: true }));
    for (const a of [1, -1]) m.em(0, 0, 0, a * Math.PI / 2, () => { const n = M ? 5 : 4; for (const v of espalha(nv * .94, n, x => ({ x, y: A * .42, w: 1.25 * k, h: 2.5 * k, t: "janela", aro: "pedra" }))) { vao(m, v, nw / 2, REL(det), R); m.caixa(v.x + nv * .94 / n / 2, b, nw / 2 + .09, .5 * k, A * .80, .2, C); } vao(m, { x: -nv * .2, y: b, w: 1.4, h: 2.6, t: "porta", aro: "pedra" }, nw / 2 + .01, REL(det)); });
  });
  m.em(0, 0, -z + cm / 2, 0, () => { const cw = nw * .74; corpo(m, cw, cm, b, A * .68, R, PAR, false); m.em(0, 0, 0, Math.PI / 2, () => telhado(m, cm, cw, A * .68, cw * .34, det, { be: .5, bl: .25 })); m.em(0, 0, 0, Math.PI, () => vao(m, { x: 0, y: A * .34, w: 1.5 * k, h: 1.5 * k, t: "janela", aro: "pedra", arco: 1 }, cm / 2, false)); m.em(cw / 2 + 1.5 * k, 0, 0, 0, () => { m.caixa(0, b, 0, 3 * k, A * .34, cm * .9, R, PAR); m.quad([1.6 * k, b + A * .33, cm * .5], [1.6 * k, b + A * .33, -cm * .5], [-1.5 * k, b + A * .46, -cm * .5], [-1.5 * k, b + A * .46, cm * .5], MAT.telha, {}); }); });
  // frontispicio
  const p = [{ x: 0, y: b, w: 2.3 * k, h: 4.0 * k, t: "porta", aro: "pedra", la: .42 * k, arco: .45 }]; if (M) for (const q of [-1, 1]) p.push({ x: q * fw * .33, y: b, w: 1.5, h: 3.9, t: "porta", aro: "pedra", la: .32, arco: .45 });
  const y1 = b + 5.4 * k; fachada(m, -fw / 2, fw / 2, b, y1, z, p, det, R); fachada(m, -fw / 2, fw / 2, y1, A, z, [-1, 0, 1].map(q => ({ x: q * fw * .31, y: y1 + .5 * k, w: 1.2 * k, h: 2.5 * k, t: "balcao", aro: "pedra", la: .24 * k, arco: .5, grade: M })), det, R);
  m.caixa(0, b, z - .6, fw, A - b, 1.1, R, { s: 1, sem: "fdec" }); if (det) { m.caixa(0, y1 - .12, z + .1, fw, .22, .24, C, { baixo: 1 }); m.em(0, b + 4.1 * k, z, 0, () => { m.torno(0, .62 * k, .06, [[.62 * k, 0], [.5 * k, .12], [0, .16]], 10, C, { arco: 6.283 }); m.caixa(0, .1 * k, .12, 2.9 * k, .2 * k, .34, C, { baixo: 1 }); for (const q of [-1, 1]) m.torno(q * 1.35 * k, .3 * k, .16, URNA.map(u => u.map(v => v * .7 * k)), 8, C); }); }
  m.caixa(0, A, z + .05, fw + .1, .34 * k, .5, C, { baixo: 1 }); const fy = A + .34 * k, FH = 4.4 * k; frontao(m, voluta(fw / 2, FH), fy, z, .55, det);
  m.em(0, fy + FH * .46, z, 0, () => { m.torno(0, 0, 0, [[0, 0]], 3, C); const n = 16, r = .62 * k; const a = [], f = []; for (let i = 0; i < n; i++) { const t = i / n * 6.283; a.push([Math.cos(t) * r * 1.35, Math.sin(t) * r * 1.35, .05]); f.push([Math.cos(t) * r, Math.sin(t) * r, .09]); } m.plano(a, C, {}).plano(f, MAT.ferro, { f: FL.vidro }); });
  cruzeta(m, 0, fy + FH, z - .2, 1.7 * k, C, {}, .16 * k); if (det) for (const q of [-1, 1]) m.torno(q * fw * .40, fy + FH * .40, z - .25, URNA.map(u => u.map(v => v * 1.1 * k)), 8, C);
  // torres com sineira aberta e coruchel bulboso
  const T1 = A + .34 * k, T2 = T1 + 3.7 * k; for (const q of [-1, 1]) m.em(q * (w / 2 - tw / 2), 0, z - tw / 2, 0, () => {
    const h = tw / 2; corpo(m, tw, tw, b, T1, R, { s: 1, f: FL.parede }, true); fachada(m, -h, h, b, T1, h, [{ x: 0, y: b + 2.4 * k, w: .8 * k, h: 1.7 * k, t: "janela", aro: "pedra" }], det, R); vao(m, { x: 0, y: y1 + .8 * k, w: .85 * k, h: 1.7 * k, t: "janela", aro: "pedra" }, h + .01, REL(det)); m.em(0, 0, 0, q * Math.PI / 2, () => { for (const y of [b + 2.4 * k, y1 + .8 * k]) vao(m, { x: 0, y, w: .85 * k, h: 1.7 * k, t: "janela", aro: "pedra" }, h, REL(det)); });
    m.caixa(0, T1 - .05, 0, tw + .5, .32 * k, tw + .5, C, { baixo: 1 });
    for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2, () => { const o = { x: 0, y: T1 + .9 * k, w: 1.5 * k, h: 2.3 * k, t: "arco", arco: 1, aro: "pedra", la: .2 * k, cheio: false, fundo: .5 * k }; if (det) { fachada(m, -h, h, T1 + .2, T2, h, [o], true, R); parede(m, -h, h, T1 + .2, T2, h - .55 * k, [], R, { s: 1 }); } else { m.quad([-h, T1, h], [h, T1, h], [h, T2, h], [-h, T2, h], R, { s: 1 }); vao(m, o, h, false); } for (const s of [-1, 1]) m.caixa(s * (h - .18 * k), b, h + .06, .5 * k, T2 - b, .16, C, { sem: "c" }); });
    if (det) m.torno(0, T1 + 1.3 * k, 0, [[.02, 1.0 * k], [.2 * k, .95 * k], [.3 * k, .7 * k], [.36 * k, .3 * k], [.55 * k, 0]].reverse(), 10, MAT.ferro, { s: TONS.latao });
    m.caixa(0, T2 - .05, 0, tw + .7, .4 * k, tw + .7, C, { baixo: 1 }); m.torno(0, T2 + .35 * k, 0, BULBO.map(u => [u[0] * tw * .46, u[1] * 1.75 * k]), seg, R, { s: 2 }); for (const [a, c] of [[1, 1], [1, -1], [-1, 1], [-1, -1]]) if (det) m.torno(a * h * .94, T2 + .35 * k, c * h * .94, URNA.map(u => u.map(v => v * .85 * k)), 7, C); cruzeta(m, 0, T2 + .35 * k + 2.3 * 1.75 * k, 0, 1.2 * k);
  }); return m;
}
function capela(w, d, det) {
  const m = new Malha(), b = .5, h = 5, z = d / 2, C = MAT.cantaria, R = MAT.reboco, cm = d * .3, nv = d - cm; m.caixa(0, -3, 0, w + .8, 3 + b, d + .5, C); for (let i = 0; i < 2; i++) m.caixa(0, -.6, z + .4 + i * .4, 3.2, .6 + b - (i + 1) * .18, .4, C);
  m.em(0, 0, z - nv / 2, 0, () => { corpo(m, w, nv, b, h); m.em(0, 0, 0, Math.PI / 2, () => telhado(m, nv, w, h, 2.7, det, { be: .55, bl: .02 })); for (const a of [1, -1]) m.em(0, 0, 0, a * Math.PI / 2, () => { for (const v of espalha(nv * .9, 2, x => ({ x, y: 2.3, w: .95, h: 1.5, t: "janela", aro: "pedra" }))) vao(m, v, w / 2, REL(det)); }); });
  m.em(0, 0, -z + cm / 2, 0, () => { corpo(m, w * .7, cm, b, h * .8, R, PAR, false); m.em(0, 0, 0, Math.PI / 2, () => telhado(m, cm, w * .7, h * .8, 1.9, det, { be: .4, bl: .2 })); });
  fachada(m, -w / 2, w / 2, b, h, z, [{ x: 0, y: b, w: 1.6, h: 2.8, t: "porta", aro: "pedra", la: .26, arco: .5 }, ...[-1, 1].map(q => ({ x: q * w * .31, y: 2.5, w: .85, h: 1.4, t: "janela", aro: "pedra", la: .18 }))], det); for (const q of [-1, 1]) m.caixa(q * (w / 2 - .18), b, z + .04, .42, h - b, .14, C);
  m.caixa(0, h - .02, z + .04, w + .3, .2, .34, C, { baixo: 1 }); const H = 3.3, sx = 1.15; for (const q of [-1, 1]) frontao(m, voluta(w / 2, H).filter(p => p[0] * q > sx), h + .18, z, .42, det); // sineira no alto
  m.em(0, h + .18, z - .21, 0, () => { const y0 = 0, y1 = H + .5, o = { x: 0, y: H * .42, w: 1.0, h: 1.65, t: "arco", arco: 1, aro: "pedra", la: .14, cheio: false, fundo: .42 }; if (det) { fachada(m, -sx, sx, y0, y1, .21, [o], true, R, { s: 1 }); m.em(0, 0, 0, Math.PI, () => { parede(m, -sx, sx, y0, y1, .21, [o], R, { s: 1 }); }); for (const q of [-1, 1]) m.em(0, 0, 0, q * Math.PI / 2, () => parede(m, -.21, .21, y0, y1, sx, [], R, { s: 1 })); m.torno(0, H * .62, 0, [[.36, 0], [.24, .2], [.2, .46], [.02, .62]], 10, MAT.ferro, { s: TONS.latao }); } else m.caixa(0, y0, 0, 2 * sx, y1, .42, R, { s: 1 }); m.caixa(0, y1, 0, 2 * sx + .3, .16, .62, C, { baixo: 1 }); m.plano([[-sx, y1 + .16, .2], [sx, y1 + .16, .2], [0, y1 + .85, .2]], R, { s: 1 }).plano([[sx, y1 + .16, -.2], [-sx, y1 + .16, -.2], [0, y1 + .85, -.2]], R, { s: 1 }).quad([sx + .1, y1 + .12, .3], [sx + .1, y1 + .12, -.3], [0, y1 + .92, -.3], [0, y1 + .92, .3], C, {}).quad([-sx - .1, y1 + .12, -.3], [-sx - .1, y1 + .12, .3], [0, y1 + .92, .3], [0, y1 + .92, -.3], C, {}); cruzeta(m, 0, y1 + .85, 0, 1.15); });
  if (det) for (const q of [-1, 1]) m.torno(q * (w / 2 - .25), h + .8, z - .2, URNA, 8, C); return m;
}
function capelaMadeira(w, d, det) {
  const m = new Malha(), b = .7, h = 4.3, z = d / 2, T = MAT.tabua, P = { s: 1 }, B = { s: 2 }, t = 3.0, D = d - 1.6; m.em(0, 0, -.8, 0, () => {
    alicerce(m, w, D, b); corpo(m, w, D, b, h, T, P, false); m.em(0, 0, 0, Math.PI / 2, () => telhado(m, D, w, h, w * .55, det, { be: .6, bl: .6, empena: [T, P], cimalha: false, tabeira: B })); for (const a of [1, -1]) m.em(0, 0, 0, a * Math.PI / 2, () => { for (const v of espalha(D * .9, 4, x => ({ x, y: 1.9, w: .9, h: 1.7, t: "janela" }))) vao(m, v, w / 2, REL(det), T, P); });
    for (const q of [-1, 1]) m.em(0, 0, 0, 0, () => vao(m, { x: q * w * .34, y: 1.9, w: .85, h: 1.6, t: "janela" }, D / 2 + .01, false, T, P));
  });
  const hz = z - t / 2, H = 8.6; m.em(0, 0, hz, 0, () => { alicerce(m, t, t, b); corpo(m, t, t, b, H, T, P); fachada(m, -t / 2, t / 2, b, H, t / 2, [{ x: 0, y: b, w: 1.5, h: 2.5, t: "porta" }], det, T, P); vao(m, { x: 0, y: 4.6, w: 1, h: 1, t: "janela", reta: 1 }, t / 2 + .01, false, T, P); for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2, () => { vao(m, { x: 0, y: H - 1.9, w: 1.3, h: 1.5, t: "arco", reta: 1 }, t / 2 + .012, false, T, P); m.caixa(t / 2, b, t / 2, .2, H - b, .2, T, B); m.plano([[-t / 2 - .4, H - .05, t / 2 + .4], [t / 2 + .4, H - .05, t / 2 + .4], [.28, H + 1.1, .28], [-.28, H + 1.1, .28]].map(q => q), MAT.telha, {}); m.plano([[-.75, H + .65, .75], [.75, H + .65, .75], [0, H + 4.2, 0]], MAT.telha, {}); m.quad([t / 2 + .4, H - .05, t / 2 + .4], [-t / 2 - .4, H - .05, t / 2 + .4], [-t / 2 + .1, H - .05, t / 2 - .1], [t / 2 - .1, H - .05, t / 2 - .1], T, { s: TONS.madeira, ao: .5 }); }); cruzeta(m, 0, H + 4.1, 0, 1.2); });
  for (let i = 0; i < 3; i++) m.caixa(0, -.6, z + .2 + i * .34, 2.2, .6 + b - (i + 1) * .2, .34, MAT.cantaria); return m;
}
function camara(w, d, det) {                                  // casa de camara, com relogio
  const m = new Malha(), b = .5, p = 4.5, h = 8.6, z = d / 2, C = MAT.cantaria, R = MAT.reboco, n = 7; m.caixa(0, -3, 0, w + .5, 3 + b, d + .5, C); corpo(m, w, d, b, h);
  fachada(m, -w / 2, w / 2, b, p, z, espalha(w - 1, n, (x, i) => i === 3 ? { x, y: b, w: 1.9, h: 3.2, t: "porta", aro: "pedra", la: .3, arco: .6 } : { x, y: b, w: 1.7, h: 3.1, t: "arco", aro: "pedra", la: .22, arco: 1, fundo: .7 }), det); fachada(m, -w / 2, w / 2, p, h, z, espalha(w - 1, n, x => ({ x, y: p + .35, w: 1.25, h: 2.75, t: "balcao", aro: "pedra", la: .2, arco: .4 })), det);
  for (const a of [1, -1]) m.em(0, 0, 0, a * Math.PI / 2, () => { for (const y of [b + 1.1, p + .9]) for (const v of espalha(d * .9, 4, x => ({ x, y, w: 1.15, h: 1.9, t: "janela", aro: "pedra" }))) vao(m, v, w / 2, REL(det)); }); m.em(0, 0, 0, Math.PI, () => { for (const y of [b + 1.1, p + .9]) for (const v of espalha(w * .9, 6, x => ({ x, y, w: 1.15, h: 1.9, t: "janela", aro: "pedra" }))) vao(m, v, d / 2, REL(det)); });
  if (det) { cunhais(m, w, d, b, h, C, {}, .7); m.caixa(0, p - .1, z + .08, w + .2, .26, .2, C, { baixo: 1 }); } telhado(m, w, d, h, 3, det, { aguas: 4, be: .8 });
  const t = 4.4, H = 14.4; m.em(0, 0, z - t / 2 + .25, 0, () => { m.caixa(0, h - .6, 0, t, H - h + .6, t, R, { s: 1, sem: "c" }); for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2, () => { m.caixa(t / 2 - .2, h - .4, t / 2 - .2, .5, H - h + .4, .5, C); const r = .95, q = [], f = []; for (let k = 0; k < 18; k++) { const a = k / 18 * 6.283; q.push([Math.cos(a) * r * 1.22, h + 2.2 + Math.sin(a) * r * 1.22, t / 2 + .04]); f.push([Math.cos(a) * r, h + 2.2 + Math.sin(a) * r, t / 2 + .08]); } m.plano(q, C, {}).plano(f, R, { s: 3 }); m.viga([0, h + 2.2, t / 2 + .12], [.18, h + 2.95, t / 2 + .12], .06, MAT.ferro).viga([0, h + 2.2, t / 2 + .12], [.48, h + 2.35, t / 2 + .12], .07, MAT.ferro); vao(m, { x: 0, y: h + 3.6, w: 1.3, h: 1.6, t: "arco" }, t / 2, false); }); m.caixa(0, H, 0, t + .7, .35, t + .7, C, { baixo: 1 }).torno(0, H + .35, 0, BULBO.map(u => [u[0] * t * .46, u[1] * 1.7]), det ? 14 : 8, R, { s: 2 }); cruzeta(m, 0, H + 4.2, 0, 1.4); });
  for (let i = 0; i < 3; i++) m.caixa(0, -.5, z + .3 + i * .4, w * .6, .5 + b - (i + 1) * .16, .4, C); return m;
}
function mercado(w, d, det) {
  const m = new Malha(), b = .35, h = 4.8, C = MAT.cantaria, R = MAT.reboco; m.caixa(0, -3, 0, w + 1.6, 3 + b, d + 1.6, C);
  for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2, () => { const L = i % 2 ? d : w, D = (i % 2 ? w : d) / 2, n = i % 2 ? 3 : 7, v = espalha(L - .6, n, x => ({ x, y: b, w: (L - .6) / n - 1.0, h: 3.7, t: "arco", arco: 1, aro: "pedra", la: .2, cheio: false, fundo: .55 })); if (det) { fachada(m, -L / 2, L / 2, b, h, D, v, true); m.em(0, 0, 0, Math.PI, () => parede(m, -L / 2, L / 2, b, h, -(D - .55), v, R, { s: 1 })); } else fachada(m, -L / 2, L / 2, b, h, D, v, false); });
  if (det) { cunhais(m, w, d, b, h, C, {}, .6); const k = sorteador(5); for (let i = 0; i < 14; i++) { const x = (k() - .5) * w * .8, z = (k() - .5) * d * .55; m.em(x, b, z, k() * 6, () => i % 3 ? m.caixa(0, 0, 0, 1.1, .5 + k() * .5, .8, MAT.tabua, { s: TONS.madeira }).bola(0, .95, 0, .3, MAT.pano, { s: [8, 9, 10, 7][i % 4] }, 7, .7) : barrilNo(m)); } for (const x of espalha(w, 5, q => q)) for (const z of [-d / 6, d / 6]) m.caixa(x, b, z, .3, 4.6, .3, MAT.tabua, { s: TONS.madeira }); }
  telhado(m, w, d, h, 3.4, det, { aguas: 4, be: .95 }); return m;
}
function galpao(w, d, det) {
  const m = new Malha(), T = MAT.tabua, M = { s: 1 }, h = 4.2; m.caixa(0, -3, 0, w, 3.12, d, MAT.terra); for (const x of espalha(w, 5, q => q * 1.22)) for (const z of [-d / 2 + .2, d / 2 - .2]) { m.caixa(x, 0, z, .28, h, .28, T, { s: TONS.madeira }); if (det) m.viga([x, h - 1, z], [x + (x < 0 ? .9 : -.9), h - .05, z], .14, T, { s: TONS.madeira }); }
  m.caixa(0, .1, -d / 2 + .15, w, h - .1, .12, T, M).caixa(-w / 2 + .1, .1, -d / 4, .12, h - .1, d / 2, T, M); telhado(m, w, d, h, 3.2, det, { bl: .6, be: .8, empena: [T, M], cimalha: false, tabeira: { s: 2 } });
  const tora = (x, z, n) => { for (let i = 0, f = n; f > 0; f--, i++) for (let j = 0; j < f; j++) m.tubo([[x - 2.6, .36 + i * .58, z + (j - f / 2 + .5) * .68], [x + 2.6, .36 + i * .58, z + (j - f / 2 + .5) * .68]], [.33, .30], det ? 9 : 5, MAT.casca, { tampa: 1 }); }; tora(2.6, 0, 4); tora(-3.4, 1.6, 3); m.caixa(-3.6, 0, -2.2, 3.4, .95, 1.2, T, { s: TONS.madeira }); return m;
}
function farol(w, d, det) {
  const m = new Malha(), n = det ? 20 : 10, R = MAT.reboco, H = 27; m.torno(0, -3, 0, [[5.4, 0], [5.4, 4.2], [5.0, 4.2], [0, 4.25]], n, MAT.cantaria, { duro: 0 }); const r = y => mistura(3.4, 2.1, y / H); for (let i = 0; i < 6; i++) { const a = 1.2 + i * H / 6, c = a + H / 6; m.torno(0, 0, 0, [[r(a), a], [r(c), c]], n, R, { s: i % 2 ? TONS.vermelho : 3 }); }
  vao(m, { x: 0, y: 1.2, w: 1.2, h: 2.4, t: "porta", aro: "pedra", la: .25 }, 3.42, false); for (let i = 1; i < 5; i++) m.em(0, 0, 0, i * 1.3, () => vao(m, { x: 0, y: 2 + i * 4.6, w: .7, h: 1.1, t: "janela", aro: "pedra" }, r(2 + i * 4.6) + .02, false)); const t = H + 1.2; m.torno(0, t - .7, 0, [[2.1, 0], [3.0, .6], [3.0, .85], [0, .86]], n, MAT.cantaria);
  for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283; m.caixa(Math.cos(a) * 2.85, t + .1, Math.sin(a) * 2.85, .05, 1, .05, MAT.ferro); } m.torno(0, t + 1.05, 0, [[2.86, 0], [2.9, .04], [2.86, .08]], 16, MAT.ferro); m.torno(0, t + .1, 0, [[1.35, 0], [1.35, .9]], n, R, { s: 3 }).torno(0, t + 1, 0, [[1.25, 0], [1.25, 2.1]], 12, MAT.ferro, { f: FL.lampada }).torno(0, t + 3.1, 0, [[1.7, 0], [1.6, .2], [.9, .9], [.2, 1.3], [.1, 2], [0, 2.1]], n, R, { s: TONS.vermelho }); return m;
}
function forte(w, d, det) {
  const m = new Malha(), P = MAT.pedraBruta, C = MAT.cantaria, h = 6.4, s = w / 2, t = 1.9; m.caixa(0, -4, 0, w - 2, 4.3, d - 2, MAT.laje);
  for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2, () => { const pt = i === 0; const F = (a, b) => { m.quad([a, -4, s], [b, -4, s], [b - (b > 0 ? 0 : 0), h, s - 1.4], [a, h, s - 1.4], P, {}).quad([b, 0, s - 4.4], [a, 0, s - 4.4], [a, h - 1.2, s - 4.4], [b, h - 1.2, s - 4.4], P, {}).quad([a, h - 1.2, s - 2], [b, h - 1.2, s - 2], [b, h - 1.2, s - 4.4], [a, h - 1.2, s - 4.4], MAT.laje, {}).quad([b, h - 1.2, s - 2], [a, h - 1.2, s - 2], [a, h, s - 2], [b, h, s - 2], P, {}).quad([a, h, s - 1.4], [b, h, s - 1.4], [b, h, s - 2], [a, h, s - 2], C, {}); }; if (pt) { F(-s + 1.4, -2.4); F(2.4, s - 1.4); m.quad([-2.4, -1, s - .4], [-2.4, -1, s - 4.4], [-2.4, h, s - 4.4], [-2.4, h, s - 1.4], P, {}).quad([2.4, -1, s - 4.4], [2.4, -1, s - .4], [2.4, h, s - 1.4], [2.4, h, s - 4.4], P, {}); m.em(0, 0, s - .9, 0, () => { const o = { x: 0, y: 0, w: 3, h: 4.2, t: "arco", arco: 1, aro: "pedra", la: .4, cheio: false, fundo: 1.4 }; fachada(m, -2.6, 2.6, 0, h + .8, 0, [o], det, C, {}); m.caixa(0, h + .8, -.6, 5.8, .4, 1.8, C, { baixo: 1 }); frontao(m, voluta(2.4, 2), h + 1.2, -.1, .6, det, C, {}); }); } else F(-s + 1.4, s - 1.4);
    if (det) for (let k = -4; k <= 4; k++) if (!pt || Math.abs(k) > 1) { m.caixa(k * (s - 5) / 4.5, h, s - 1.7, 1.5, .7, .9, C); if (k % 2 && !pt) m.em(k * (s - 5) / 4.5 + 1.6, h - 1.2, s - 3, 0, () => { m.tubo([[0, .75, -.9], [0, .8, 1.5]], [.28, .2], 9, MAT.ferro, { tampa: 1 }); m.caixa(0, 0, -.3, .8, .55, 1.3, MAT.tabua, { s: TONS.madeira }); for (const q of [-1, 1]) m.em(q * .5, .35, .1, Math.PI / 2, () => m.torno(0, -.0, 0, [[0, 0]], 3, MAT.ferro)); }); }
    m.em(s - 1.6, h - 1.6, s - 1.6, 0, () => { m.torno(0, 0, 0, [[.3, -1.6], [1.35, 0], [1.25, .2], [1.25, 2.8], [1.5, 2.9], [1.5, 3.1], [1.1, 3.6], [.5, 4.2], [.1, 4.5], [.16, 4.8], [0, 5]], det ? 12 : 6, C); if (det) for (let k = 0; k < 4; k++) m.em(0, 0, 0, k * 1.57 + .78, () => m.quad([-.14, 1.3, 1.27], [.14, 1.3, 1.27], [.14, 2.1, 1.27], [-.14, 2.1, 1.27], MAT.ferro, { f: FL.escuro })); }); });
  m.em(0, .3, -s * .42, 0, () => { const q = terrea(12, 9, det); for (let i = 0; i < q.p.length; i += 3) { const p = m.P([q.p[i], q.p[i + 1], q.p[i + 2]]); m.p.push(...p); } m.n.push(...q.n); m.uv.push(...q.uv); m.m.push(...q.m); }); return m;
}
const CONSTRUIR = { terrea, sobrado, platibanda, madeira, adobe, taipa, palafita, matriz: igreja, igreja, capela, capelaMadeira, camara, mercado, galpao, farol, forte };

// ------------------------------------------------------------ objetos
const barrilNo = m => { m.torno(0, 0, 0, [[.27, 0], [.36, .25], [.38, .48], [.36, .7], [.27, .95], [.24, .95], [0, .92]], 10, MAT.tabua, { s: TONS.madeira }); for (const y of [.18, .72]) m.torno(0, y, 0, [[.365, 0], [.375, .035], [.365, .07]], 10, MAT.ferro); };
function toldo(m, det, L = 3, P = 2.1) { const n = 8; for (let i = 0; i < n; i++) { const a = -L / 2 - .2 + (L + .4) * i / n, b = a + (L + .4) / n, o = { s: i % 2 ? 1 : 3 }, y = 2.35, z = P / 2 + .35, z0 = -P / 2; m.quad([a, y, z], [b, y, z], [b, 3, z0], [a, 3, z0], MAT.pano, o).quad([b, y - .03, z], [a, y - .03, z], [a, 2.97, z0], [b, 2.97, z0], MAT.pano, o); m.plano([[a, y, z], [a, y - .2, z], [(a + b) / 2, y - .32, z], [b, y - .2, z], [b, y, z]], MAT.pano, o); m.plano([[b, y, z - .01], [b, y - .2, z - .01], [(a + b) / 2, y - .32, z - .01], [a, y - .2, z - .01], [a, y, z - .01]], MAT.pano, o); } }
const OBJETOS = {
  lampiao(m, d) { const F = MAT.ferro; m.torno(0, 0, 0, [[.2, 0], [.2, .22], [.12, .3], [.07, .5], [.05, 2.6], [.08, 2.66], [.04, 2.72], [.04, 2.9]], d ? 8 : 5, F); m.torno(0, 2.9, 0, [[.1, 0], [.19, .42]], 4, F, { f: FL.lampada, duro: 1, fase: .785 }).torno(0, 3.32, 0, [[.26, 0], [.1, .2], [.04, .3], [0, .38]], 4, F, { duro: 1, fase: .785 }); if (d) { for (let i = 0; i < 4; i++) { const a = i * 1.571 + .785; m.viga([Math.cos(a) * .1, 2.9, Math.sin(a) * .1], [Math.cos(a) * .19, 3.32, Math.sin(a) * .19], .02, F); } m.viga([-.32, 2.62, 0], [.32, 2.62, 0], .03, F); } },
  chafariz(m, d) { const C = MAT.cantaria, n = d ? 16 : 8; m.torno(0, -.4, 0, [[3.6, 0], [3.6, .55], [3.4, .6]], 8, C, { duro: 1 }).torno(0, .2, 0, [[3.4, 0], [2.95, 0]], 8, C, { duro: 1 }).torno(0, 0, 0, [[2.75, .15], [2.85, .75], [3.0, .85], [3.0, .98], [2.7, .98], [2.55, .5]], 8, C, { duro: 1 }).torno(0, .78, 0, [[2.66, 0], [0, .01]], 8, MAT.ferro, { f: FL.vidro, k: 1 }); m.torno(0, 0, 0, [[.7, .2], [.6, .9], [.34, 1.2], [.3, 2], [.5, 2.2], [1.35, 2.45], [1.42, 2.6], [1.25, 2.62], [.2, 2.5], [.22, 3.1], [.34, 3.3], [.7, 3.45], [.72, 3.55], [.15, 3.52], [.16, 3.9], [.3, 4.1], [.22, 4.4], [.06, 4.55], [0, 4.9]], n, C); if (d) for (let i = 0; i < 4; i++) { const a = i * 1.571; m.tubo([[Math.cos(a) * .3, 1.7, Math.sin(a) * .3], [Math.cos(a) * .7, 1.75, Math.sin(a) * .7], [Math.cos(a) * 1.0, 1.3, Math.sin(a) * 1.0], [Math.cos(a) * 1.12, .8, Math.sin(a) * 1.12]], [.05, .045, .05, .07], 5, MAT.neve, { s: 0 }); } },
  poco(m, d) { m.torno(0, -.5, 0, [[1, 0], [1, 1.35], [.75, 1.35], [.75, .5]], d ? 12 : 7, MAT.pedraBruta).torno(0, .2, 0, [[.75, 0], [0, .01]], 8, MAT.ferro, { f: FL.escuro }); const M = { s: TONS.madeira }; for (const q of [-1, 1]) m.caixa(q * .95, 0, 0, .14, 2.3, .14, MAT.tabua, M); m.em(0, 2.2, 0, 0, () => { for (const q of [1, -1]) m.em(0, 0, 0, q > 0 ? 0 : Math.PI, () => m.quad([-1.3, 0, .95], [1.3, 0, .95], [1.3, .75, 0], [-1.3, .75, 0], MAT.telha, {}).quad([1.3, -.05, .95], [-1.3, -.05, .95], [-1.3, .7, 0], [1.3, .7, 0], MAT.tabua, M)); }); m.tubo([[-.95, 1.8, 0], [.95, 1.8, 0]], [.1, .1], 7, MAT.casca).caixa(0, 1.05, 0, .02, .75, .02, MAT.palha).torno(0, .8, 0, [[.13, 0], [.17, .28]], 8, MAT.tabua, M); },
  cruzeiro(m) { const C = MAT.cantaria; for (let i = 0; i < 3; i++) m.caixa(0, -.5, 0, 3 - i * .8, .5 + (i + 1) * .3, 3 - i * .8, C); m.caixa(0, .9, 0, .9, .8, .9, C).caixa(0, 1.7, 0, 1.1, .16, 1.1, C, { baixo: 1 }); cruzeta(m, 0, 1.85, 0, 4.2, MAT.tabua, { s: TONS.madeira }, .26); },
  banco(m) { m.caixa(0, 0, 0, .18, .45, .5, MAT.cantaria); for (const q of [-.75, .75]) m.caixa(q, 0, 0, .2, .45, .5, MAT.cantaria); m.caixa(0, .45, 0, 2, .12, .56, MAT.tabua, { s: TONS.madeira, gira: 1, baixo: 1 }); m.caixa(0, .72, -.26, 2, .32, .06, MAT.tabua, { s: TONS.madeira, gira: 1, baixo: 1 }); },
  barraca(m, d) { const M = { s: TONS.madeira }; for (const x of [-1.5, 1.5]) for (const [z, h] of [[-1, 3], [1, 2.45]]) m.caixa(x, 0, z, .09, h, .09, MAT.tabua, M); toldo(m, d); m.caixa(0, .78, .35, 2.9, .07, 1.0, MAT.tabua, { ...M, gira: 1, baixo: 1 }); m.quad([-1.45, .15, .86], [1.45, .15, .86], [1.45, .8, .86], [-1.45, .8, .86], MAT.pano, { s: 2 }); if (d) { const r = sorteador(3), t = [9, 10, 8, 7, 15, 14]; for (let i = 0; i < 5; i++) { const x = -1.15 + i * .57; m.caixa(x, .85, .35, .5, .16, .8, MAT.tabua, { s: TONS.palha }); for (let k = 0; k < 5; k++) m.bola(x + (r() - .5) * .34, 1.03, .35 + (r() - .5) * .6, .1, MAT.reboco, { s: t[i] }, 6); } } else m.caixa(0, .85, .35, 2.7, .25, .8, MAT.reboco, { s: TONS.vermelho }); m.caixa(-.9, 0, -.6, .6, .55, .6, MAT.tabua, M); },
  carroca(m, d) { const M = { s: TONS.madeira }, T = MAT.tabua, n = d ? 14 : 8; m.caixa(0, .85, 0, 1.5, .1, 2.6, T, { ...M, baixo: 1 }); for (const q of [-1, 1]) { m.caixa(q * .75, .9, 0, .07, .5, 2.6, T, M); m.em(q * .95, .72, 0, Math.PI / 2, () => { for (let i = 0; i < n; i++) { const a = i / n * 6.283, b = (i + 1) / n * 6.283; m.viga([Math.cos(a) * .68, Math.sin(a) * .68, 0], [Math.cos(b) * .68, Math.sin(b) * .68, 0], .1, T, M); if (d && i % 2 === 0) m.viga([0, 0, 0], [Math.cos(a) * .66, Math.sin(a) * .66, 0], .06, T, M); } m.caixa(0, -.12, 0, .24, .24, .22, T, M); }); m.viga([q * .45, .88, 1.2], [q * .4, .62, 3.2], .09, T, M); } m.caixa(0, .9, -1.28, 1.5, .5, .07, T, M); for (const [x, z, s] of [[-.3, -.6, 8], [.32, -.1, 15], [-.2, .6, 8]]) m.bola(x, 1.2, z, .36, MAT.pano, { s }, 8, .75); },
  barril: barrilNo,
  caixotes(m) { const M = { s: TONS.madeira }; m.caixa(0, 0, 0, .8, .7, .8, MAT.tabua, M); m.em(.85, 0, .15, .4, () => m.caixa(0, 0, 0, .65, .55, .65, MAT.tabua, { s: TONS.palha })); m.em(.1, .7, 0, .25, () => m.caixa(0, 0, 0, .6, .5, .6, MAT.tabua, { s: TONS.couro })); },
  vaso(m, d) { m.torno(0, 0, 0, [[.2, 0], [.34, .25], [.36, .42], [.26, .6], [.3, .68], [.22, .66]], d ? 10 : 6, MAT.reboco, { s: TONS.couro }); const r = sorteador(9); for (let i = 0; i < (d ? 9 : 4); i++) { const a = r() * 6.28, q = r() * .22; m.bola(Math.cos(a) * q, .8 + r() * .2, Math.sin(a) * q, .14, MAT.grama, { s: i % 3 ? TONS.verde : TONS.vermelho }, 5); } },
  muro(m) { m.caixa(0, -2.5, 0, 2.04, 4.55, .34, MAT.reboco, { s: 3, f: FL.parede }); for (const q of [1, -1]) m.em(0, 0, 0, q > 0 ? 0 : Math.PI, () => m.quad([-1.02, 2.0, .32], [1.02, 2.0, .32], [1.02, 2.28, 0], [-1.02, 2.28, 0], MAT.telha, {}).quad([1.02, 1.98, .32], [-1.02, 1.98, .32], [-1.02, 2.06, .1], [1.02, 2.06, .1], MAT.telha, {})); },
  cerca(m) { const M = { s: TONS.madeira }; m.tubo([[-1, -.6, 0], [-1, 1.25, 0]], [.08, .07], 5, MAT.casca, { tampa: 1 }); for (const y of [.35, .72, 1.08]) m.viga([-1.05, y, .02], [1.05, y + .03, -.02], .08, MAT.tabua, M); },
  placa(m) { const M = { s: TONS.madeira }; m.tubo([[0, -.6, 0], [.02, 2.7, 0]], [.08, .065], 6, MAT.casca, { tampa: 1 }); for (const [y, a, s] of [[2.2, .2, 1], [1.8, 2.3, 1], [1.4, 4.2, 1]]) m.em(0, y, 0, a, () => { for (const z of [.07, -.07]) { const p = [[.05, 0, z], [1.15, 0, z], [1.42, .15, z], [1.15, .3, z], [.05, .3, z]]; m.plano(z > 0 ? p : p.reverse(), MAT.tabua, { s: TONS.creme, gira: 1 }); } m.caixa(.62, .3, 0, 1.1, .02, .14, MAT.tabua, M); }); m.caixa(0, -.3, 0, .6, .42, .6, MAT.pedraBruta); },
  canoa(m, d) { const L = 2.6, f = [], T = MAT.tabua, M = { s: TONS.couro }, n = d ? 10 : 6; for (let i = 0; i <= n; i++) { const t = i / n * 2 - 1, w = .55 * Math.sqrt(Math.max(0, 1 - t ** 4)) + .02, y = .35 * t ** 4; f.push([[-w, .5 + y, t * L], [-w * .6, .05 + y * .7, t * L], [w * .6, .05 + y * .7, t * L], [w, .5 + y, t * L]]); } for (let i = 0; i < n; i++) for (let k = 0; k < 3; k++) m.quad(f[i][k], f[i][k + 1], f[i + 1][k + 1], f[i + 1][k], T, M).quad(f[i][k + 1], f[i][k], f[i + 1][k], f[i + 1][k + 1], T, M); for (const z of [-1.1, .3, 1.4]) m.caixa(0, .36, z, 1, .05, .25, T, { s: TONS.madeira, baixo: 1 }); m.viga([.2, .55, -1.2], [.5, .6, 1.5], .05, T, M); },
  barco(m, d) { const L = 4.4, f = [], T = MAT.tabua, n = d ? 12 : 7; for (let i = 0; i <= n; i++) { const t = i / n * 2 - 1, w = 1.35 * Math.sqrt(Math.max(0, 1 - Math.max(t, -.82) ** 4 * (t > 0 ? 1 : .55))) + .03, y = .6 * Math.max(t, 0) ** 3 + .15 * t * t; f.push([[-w, 1.05 + y, t * L], [-w * .8, .45 + y * .6, t * L], [0, -.35 + y * .5, t * L], [w * .8, .45 + y * .6, t * L], [w, 1.05 + y, t * L]]); } for (let i = 0; i < n; i++) for (let k = 0; k < 4; k++) m.quad(f[i][k], f[i][k + 1], f[i + 1][k + 1], f[i + 1][k], T, { s: k % 3 ? 2 : 1 }).quad(f[i][k + 1], f[i][k], f[i + 1][k], f[i + 1][k + 1], T, { s: TONS.madeira }); m.plano([f[0][0], f[0][1], f[0][2], f[0][3], f[0][4]].reverse(), T, { s: 1 }); m.caixa(0, .62, 0, 2.1, .06, 6.8, T, { s: TONS.madeira }); m.tubo([[0, 0, .9], [0, 7.6, .7]], [.12, .06], 7, MAT.casca); const V = (a, b, c) => m.plano([a, b, c], MAT.pano, { s: TONS.creme }).plano([c, b, a], MAT.pano, { s: TONS.creme }); V([0, 7.3, .68], [.15, 1.6, .75], [.55, 1.7, -3.2]); V([0, 7.0, .8], [.15, 1.7, 3.9], [.1, 1.7, .95]); m.viga([0, 1.55, .8], [.5, 1.6, -3.3], .09, T, { s: TONS.madeira }); },
  bandeira(m) { m.tubo([[0, 0, 0], [0, 15, 0]], [.14, .07], 7, MAT.casca); for (let i = 0; i < 8; i++) { const a = i * .42, b = a + .42, w = t => .22 * Math.sin(t * 1.9), p = [[a, 12.4, w(a)], [b, 12.4, w(b)], [b, 14.6, w(b)], [a, 14.6, w(a)]]; m.plano(p, MAT.pano, { s: i < 4 ? 9 : 7 }).plano([...p].reverse(), MAT.pano, { s: i < 4 ? 9 : 7 }); } },
  palheiro(m, d) { m.torno(0, -.2, 0, [[1.5, 0], [1.75, .7], [1.6, 1.7], [1.0, 2.6], [.3, 3.2], [.06, 3.5]], d ? 12 : 7, MAT.palha); m.tubo([[0, 3, 0], [0, 4, 0]], [.05, .04], 5, MAT.casca); },
  // marcos do mundo
  grande_lume(m, d) { const C = MAT.cantaria, P = MAT.pedraBruta, n = d ? 16 : 8; m.torno(0, -6, 0, [[13.5, 0], [12, 6.2], [11.6, 6.6], [0, 6.62]], 8, P, { duro: 1 }); m.torno(0, .6, 0, [[9, 0], [8.8, .9], [0, .92]], 8, C, { duro: 1 }); m.torno(0, 1.5, 0, [[6.4, 0], [6.1, 1.2], [5.2, 1.6], [4.3, 16], [3.8, 34]], 8, C, { duro: 1 }); for (const [y, r] of [[8, 4.9], [17, 4.4], [26, 4.15]]) m.torno(0, y, 0, [[r, 0], [r + .55, .35], [r + .55, .8], [r, 1.1]], 8, C, { duro: 1 });
    for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2 + Math.PI / 8 * 0, () => { m.plano([[-.8, 1.5, 9.2], [.8, 1.5, 9.2], [.8, 13, 4.7], [-.8, 13, 4.7]], C, {}).plano([[.8, 1.5, 9.2], [.8, 1.5, 4.2], [.8, 13, 4.2], [.8, 13, 4.7]], C, {}).plano([[-.8, 1.5, 4.2], [-.8, 1.5, 9.2], [-.8, 13, 4.7], [-.8, 13, 4.2]], C, {}); }); for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * Math.PI / 2 + Math.PI / 4, () => { for (const y of [10.2, 19.2, 28]) vao(m, { x: 0, y, w: 1.3, h: 3.4, t: "janela", aro: "pedra", la: .3, arco: 1 }, mistura(5.0, 3.85, (y - 1.5) / 34) * .965, false); if (i === 0) vao(m, { x: 0, y: 1.5, w: 2.6, h: 4.6, t: "porta", aro: "pedra", la: .6, arco: 1 }, 6.1, d); });
    if (d) for (let i = 0; i < 34; i++) { const t = i / 34, a = t * 10.5 + .9, r = mistura(5.2, 4.2, t); m.em(0, 2.6 + t * 26, 0, a, () => m.caixa(0, 0, r + .6, 1.1, .24, 1.7, C, { baixo: 1 })); } m.torno(0, 35.5, 0, [[3.8, 0], [6.2, 2.4], [6.4, 3], [6.4, 4.2], [5.9, 4.2], [5.9, 3.1], [0, 3.15]], n, C); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283 + .39; m.em(Math.cos(a) * 6.15, 39.6, Math.sin(a) * 6.15, 0, () => m.torno(0, 0, 0, URNA.map(u => u.map(v => v * 1.6)), 6, C)); } m.torno(0, 38.6, 0, [[1.4, 0], [1.2, 1], [2.9, 2.2], [3.3, 3.1], [3.1, 3.2], [2.6, 2.5], [0, 2.4]], n, MAT.ferro, { s: TONS.latao }); for (let i = 0; i < 6; i++) { const a = i / 6 * 6.283; m.tubo([[Math.cos(a) * 3.2, 41.6, Math.sin(a) * 3.2], [Math.cos(a) * 3.7, 43.4, Math.sin(a) * 3.7], [Math.cos(a) * 2.6, 45.6, Math.sin(a) * 2.6]], [.14, .13, .05], 5, MAT.ferro, { s: TONS.latao }); } },
  lume_menor(m, d) { const C = MAT.cantaria; for (let i = 0; i < 3; i++) m.torno(0, -1, 0, [[2.8 - i * .6, 0], [2.8 - i * .6, 1.3 + i * .28], [0, 1.31 + i * .28]], 8, C, { duro: 1 }); m.torno(0, .8, 0, [[.75, 0], [.62, .3], [.46, .6], [.4, 3], [.6, 3.2], [1.1, 3.7], [1.2, 4.1], [1.0, 4.1], [.8, 3.8], [0, 3.75]], d ? 12 : 7, C); if (d) for (let i = 0; i < 4; i++) m.em(0, 0, 0, i * 1.571, () => m.torno(2.1, .2, 0, URNA, 6, C)); },
  ruina(m, d) { const C = MAT.cantaria, P = MAT.pedraBruta, r = sorteador(77), n = d ? 10 : 6; m.caixa(0, -2, 0, 17, 2.3, 13, MAT.laje).caixa(0, -2, 0, 18.4, 2.05, 14.4, C); const col = (x, z, h, q) => { m.caixa(x, .3, z, 1.5, .4, 1.5, C).torno(x, .7, z, [[.62, 0], [.55, .3], [.5, h * .6], [.46, h]], n, C); if (!q) m.torno(x, .7 + h, z, [[.46, 0], [.75, .35], [.8, .5]], n, C).caixa(x, 1.2 + h, z, 1.6, .3, 1.6, C); else m.torno(x, .7 + h, z, [[.46, 0], [.3, .25], [0, .3]], n, C); }; for (const [x, z, h, q] of [[-6, -4, 6, 0], [-2, -4, 6, 0], [2, -4, 6, 0], [6, -4, 3.1, 1], [-6, 4, 1.6, 1], [-2, 4, 4.2, 1], [6, 4, 2.2, 1]]) col(x, z, h, q); m.caixa(-2, 7.5, -4, 9.6, 1.1, 1.7, C, { baixo: 1 });
    const muro = (x0, x1, z, hs) => { for (let i = 0; i + 1 < hs.length; i++) { const a = mistura(x0, x1, i / (hs.length - 1)), b = mistura(x0, x1, (i + 1) / (hs.length - 1)); m.quad([a, .3, z], [b, .3, z], [b, hs[i + 1], z], [a, hs[i], z], P, {}).quad([b, .3, z - .7], [a, .3, z - .7], [a, hs[i], z - .7], [b, hs[i + 1], z - .7], P, {}).quad([a, hs[i], z], [b, hs[i + 1], z], [b, hs[i + 1], z - .7], [a, hs[i], z - .7], P, {}); } m.quad([x1, .3, z], [x1, .3, z - .7], [x1, hs[hs.length - 1], z - .7], [x1, hs[hs.length - 1], z], P, {}).quad([x0, .3, z - .7], [x0, .3, z], [x0, hs[0], z], [x0, hs[0], z - .7], P, {}); }; muro(-8, 3, -5.6, [4.2, 5, 4.6, 3.1, 3.4, 1.2]); m.em(8, 0, 0, Math.PI / 2, () => muro(-5, 4, 0, [1.4, 2.8, 3.6, 2.2, .9])); m.tubo([[2.5, .75, 1.5], [6, .85, 2.6]], [.5, .46], n, C, { tampa: 1 }); for (let i = 0; i < (d ? 16 : 6); i++) m.em((r() - .5) * 20, .0, (r() - .5) * 16, r() * 6, () => m.caixa(0, -.2, 0, .5 + r(), .4 + r() * .6, .5 + r() * .7, C)); },
  acampamento(m, d) { const lona = (x, z, a, s) => m.em(x, 0, z, a, () => { const p = [[-1.7, 0, 2.2], [1.7, 0, 2.2], [0, 2.4, 2.2], [-1.7, 0, -2.2], [1.7, 0, -2.2], [0, 2.4, -2.2]], o = { s }; m.quad(p[3], p[0], p[2], p[5], MAT.pano, o).quad(p[1], p[4], p[5], p[2], MAT.pano, o).quad(p[0], p[3], p[5], p[2], MAT.pano, { s, ao: .5 }).quad(p[4], p[1], p[2], p[5], MAT.pano, { s, ao: .5 }).plano([p[4], p[3], p[5]], MAT.pano, o); m.tubo([[0, 0, 2.15], [0, 2.7, 2.15]], [.05, .04], 5, MAT.casca); for (const q of [-1, 1]) m.viga([q * 1.65, .05, 2.1], [0, 2.4, 2.15], .07, MAT.casca); }); lona(-4.2, -1, .9, TONS.creme); lona(3.8, -2.2, -.8, TONS.couro); lona(.5, 5, 3.3, TONS.palha); for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283; m.bola(Math.cos(a) * .8, .08, Math.sin(a) * .8, .2, MAT.pedraBruta, {}, 5); } for (let i = 0; i < 4; i++) m.viga([Math.cos(i * 1.6) * .6, .08, Math.sin(i * 1.6) * .6], [0, .45, 0], .12, MAT.casca); m.em(2, 0, 1.6, .5, () => m.tubo([[-.9, .25, 0], [.9, .25, 0]], [.24, .22], 7, MAT.casca, { tampa: 1 })); m.em(-1.9, 0, 1.4, -.8, barrilNo); m.em(-2.6, 0, 1.9, 0, OBJETOS.caixotes); },
  marco(m, d) { const r = (x, z, h, w, a, k) => m.em(x, 0, z, a, () => { const n = d ? 5 : 3, f = []; for (let i = 0; i <= n; i++) { const t = i / n, s = w * (1 - .35 * t * t) * (.92 + .16 * hash(i, k)), q = h * .07 * t * (hash(i, k + 3) - .3); f.push([[-s / 2 + q, -1 + t * (h + 1), .36], [s / 2 + q, -1 + t * (h + 1), .36], [s / 2 * .9 + q, -1 + t * (h + 1), -.36], [-s / 2 * .9 + q, -1 + t * (h + 1), -.36]]); } for (let i = 0; i < n; i++) for (let j = 0; j < 4; j++) { const l = (j + 1) % 4; m.quad(f[i][j], f[i][l], f[i + 1][l], f[i + 1][j], MAT.rocha, {}); } m.plano(f[n], MAT.rocha, {}); }); r(0, 0, 6.4, 1.9, 0, 1); r(3.2, .8, 3.8, 1.3, .7, 2); r(-3, .9, 3.2, 1.4, -.8, 3); r(1.6, 3, 2.2, 1.2, 1.4, 4); r(-1.8, 3.2, 1.6, 1.3, 2.2, 5); m.torno(0, -.6, 1.4, [[3.6, 0], [3.6, .68], [0, .7]], d ? 16 : 8, MAT.laje); },
};
// pontes e passarelas sao unicas: nascem com a medida do lugar
function ponte(w, l, tipo, fundo) {
  const m = new Malha(), h = fundo + 2.5; if (tipo === 0) {
    const C = MAT.cantaria, P = MAT.pedraBruta, n = l > 26 ? 2 : 1, vl = (l - 6) / n, seg = 12; m.quad([-w / 2, 0, l / 2], [w / 2, 0, l / 2], [w / 2, 0, -l / 2], [-w / 2, 0, -l / 2], MAT.calcamento, {});
    for (const q of [1, -1]) m.em(0, 0, 0, q * Math.PI / 2, () => { const z = w / 2, arc = z => { let y = -h; for (let k = 0; k < n; k++) { const c = -l / 2 + 3 + vl * (k + .5), r = vl / 2 - .8, t = (z - c) / r; if (Math.abs(t) < 1) y = Math.max(y, -.7 - (1 - Math.sqrt(1 - t * t)) * Math.min(r, h - .7)); } return y; }; const N = seg * n * 2; for (let i = 0; i < N; i++) { const a = -l / 2 + l * i / N, b = a + l / N, p = arc(a), s = arc(b); m.quad([a, p, z], [b, s, z], [b, 0, z], [a, 0, z], P, {}); if (q > 0) m.quad([b, s, z], [a, p, z], [a, p, -z], [b, s, -z], C, { ao: .6 }); } m.caixa(0, -.15, z + .02, l, .18, .3, C, { baixo: 1 }); m.caixa(0, 0, z - .16, l, .85, .32, P).caixa(0, .85, z - .16, l, .14, .46, C, { baixo: 1 }); for (const x of [-l / 2, l / 2]) m.caixa(x, -1, z - .16, .7, 2.5, .7, C).torno(x, 1.5, z - .16, URNA, 8, C); });
  } else {
    const T = MAT.tabua, M = { s: TONS.madeira }, n = Math.ceil(l / 3); m.caixa(0, -.14, 0, w, .14, l, T, { ...M, baixo: 1, gira: 1 }); for (const q of [-1, 1]) { m.viga([q * w * .36, -.28, -l / 2], [q * w * .36, -.28, l / 2], .28, T, M); for (let i = 0; i <= n; i++) { const z = -l / 2 + l * i / n; m.tubo([[q * (w / 2 - .06), -h, z], [q * (w / 2 - .06), 1.05, z]], [.13, .1], 6, MAT.casca, { tampa: 1 }); } for (const y of [.5, .95]) m.viga([q * (w / 2 - .06), y, -l / 2], [q * (w / 2 - .06), y, l / 2], .08, T, M); }
  } return m;
}
