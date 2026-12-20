"use strict";
/* Nucleo da maquete: contas, sorteio, leitura do mundo.js e altura do chao.
   A maquete e descartavel; o que segue para o jogo sao os dados e as receitas dos modelos. */
const $ = id => document.getElementById(id);
const LADO = MUNDO.lado, N = MUNDO.n, CEL = LADO / N, MEIO = LADO / 2;
const limita = (v, a, b) => v < a ? a : v > b ? b : v;
const suave = (a, b, t) => { t = limita((t - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
const mistura = (a, b, t) => a + (b - a) * t;
const hex = s => [1, 3, 5].map(i => parseInt(s.substr(i, 2), 16) / 255);
const lin = s => hex(s).map(v => v ** 2.2), vezes = (a, k) => a.map(v => v * k);

// ------------------------------------------------------------ ruido e sorteio
function hash(x, y) { let h = Math.imul(x, 374761393) + Math.imul(y, 668265263) | 0; h = Math.imul(h ^ h >>> 13, 1274126177); return ((h ^ h >>> 16) >>> 0) / 4294967296; }
function ruido(x, y) {
  const i = Math.floor(x), j = Math.floor(y); let u = x - i, v = y - j; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
  const a = hash(i, j), b = hash(i + 1, j), c = hash(i, j + 1), d = hash(i + 1, j + 1);
  return (a + (b - a) * u + (c - a + (a - b - c + d) * u) * v) * 2 - 1;
}
function sorteador(s) { return () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }

// ------------------------------------------------------------ vetores e matrizes (coluna-maior)
const mul = (a, b) => { const r = new Float32Array(16); for (let c = 0; c < 4; c++) for (let l = 0; l < 4; l++) { let s = 0; for (let k = 0; k < 4; k++) s += a[k * 4 + l] * b[c * 4 + k]; r[c * 4 + l] = s; } return r; };
const norm = v => { const l = Math.hypot(...v) || 1; return v.map(a => a / l); };
const cruz = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const esc = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const soma3 = (a, b, k = 1) => [a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k];
function base(f) { const r = norm(cruz(f, Math.abs(f[1]) > .999 ? [0, 0, 1] : [0, 1, 0])); return [r, cruz(r, f)]; }
function visao(o, f) { const [r, u] = base(f); return [r[0], u[0], -f[0], 0, r[1], u[1], -f[1], 0, r[2], u[2], -f[2], 0, -esc(r, o), -esc(u, o), esc(f, o), 1]; }
function perspectiva(fov, asp, n, f) { const t = 1 / Math.tan(fov / 2); return [t / asp, 0, 0, 0, 0, t, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0]; }
const orto = (r, n, f) => [1 / r, 0, 0, 0, 0, 1 / r, 0, 0, 0, 0, -2 / (f - n), 0, 0, 0, -(f + n) / (f - n), 1];

// ------------------------------------------------------------ grades do mundo
const alt = new Float32Array(N * N), reg = new Uint8Array(N * N), lago = new Float32Array(N * N);   // lago: nivel da agua, ou -999
function lerPng(uri) {
  return new Promise((ok, nao) => {
    const im = new Image(); im.onerror = () => nao(new Error("png do mundo")); im.src = uri;
    im.onload = () => { const c = document.createElement("canvas"); c.width = c.height = N; const x = c.getContext("2d", { willReadFrequently: true }); x.drawImage(im, 0, 0); ok(x.getImageData(0, 0, N, N).data); };
  });
}
async function carregarMundo() {
  const [a, b] = await Promise.all([lerPng(MUNDO.relevo), lerPng(MUNDO.lagoas)]);
  for (let i = 0; i < N * N; i++) {
    alt[i] = (a[i * 4] * 256 + a[i * 4 + 1]) / 32 - 200; reg[i] = a[i * 4 + 2] & 7;
    const l = (b[i * 4] * 256 + b[i * 4 + 1]) / 32 - 200; lago[i] = l < -190 ? -999 : l;
  }
  indexar();
}
const indice = (x, z) => limita(Math.floor((z + MEIO) / CEL), 0, N - 1) * N + limita(Math.floor((x + MEIO) / CEL), 0, N - 1);
function cub(a, b, c, d, t) { return b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))); }
function relevo(x, z) {                       // Catmull-Rom sobre a grade de 16 m
  const fx = limita((x + MEIO) / CEL - .5, 1, N - 3.001), fz = limita((z + MEIO) / CEL - .5, 1, N - 3.001);
  const i = Math.floor(fx), j = Math.floor(fz), u = fx - i, v = fz - j, o = (j - 1) * N + i - 1;
  const a = cub(alt[o], alt[o + 1], alt[o + 2], alt[o + 3], u), p = o + N, b = cub(alt[p], alt[p + 1], alt[p + 2], alt[p + 3], u);
  const q = p + N, c = cub(alt[q], alt[q + 1], alt[q + 2], alt[q + 3], u), r = q + N, d = cub(alt[r], alt[r + 1], alt[r + 2], alt[r + 3], u);
  return cub(a, b, c, d, v);
}

// ------------------------------------------------------------ estradas, rios e pisos em baldes de 64 m
const BAL = 64, NB = LADO / BAL, baldes = new Array(NB * NB), baldePiso = new Array(NB * NB), baldeCasa = new Array(NB * NB);
const zona = new Int16Array(NB * NB).fill(-1);            // povoado que cobre o balde
const LARG = [7, 4.6, 1.9];
const baldeEm = (x, z) => limita(Math.floor((z + MEIO) / BAL), 0, NB - 1) * NB + limita(Math.floor((x + MEIO) / BAL), 0, NB - 1);
function guardar(lista, x0, z0, x1, z1, v) {
  const a = limita(Math.floor((x0 + MEIO) / BAL), 0, NB - 1), b = limita(Math.floor((x1 + MEIO) / BAL), 0, NB - 1), c = limita(Math.floor((z0 + MEIO) / BAL), 0, NB - 1), d = limita(Math.floor((z1 + MEIO) / BAL), 0, NB - 1);
  for (let j = c; j <= d; j++) for (let i = a; i <= b; i++) (lista[j * NB + i] ||= []).push(v);
}
function indexar() {
  const seg = (a, b, ya, yb, w, rio, nome) => {
    const dx = b[0] - a[0], dz = b[1] - a[1], r = w / 2 + (rio ? 18 : 12), s = { x: a[0], z: a[1], dx, dz, l2: dx * dx + dz * dz || 1e-6, y: ya, dy: yb - ya, m: w / 2, rio, nome };
    guardar(baldes, Math.min(a[0], b[0]) - r, Math.min(a[1], b[1]) - r, Math.max(a[0], b[0]) + r, Math.max(a[1], b[1]) + r, s);
  };
  for (const e of MUNDO.estradas) for (let i = 0; i + 1 < e.p.length; i++) seg(e.p[i], e.p[i + 1], e.p[i][2], e.p[i + 1][2], LARG[e.t], false, e.n);
  for (const r of MUNDO.rios) for (let i = 0; i + 1 < r.length; i++) if (!(r[i][4] && r[i + 1][4])) seg(r[i], r[i + 1], r[i][2], r[i + 1][2], r[i][3], true);
  const piso = (x, z, a, w, l, y) => { const r = Math.hypot(w, l) / 2; guardar(baldePiso, x - r, z - r, x + r, z + r, { x, z, c: Math.cos(a), s: Math.sin(a), w: w / 2, l: l / 2, y }); };
  for (const [x, z, a, w, l, y] of MUNDO.pontes) piso(x, z, a, w, l, y);
  MUNDO.povoados.forEach((p, k) => {
    p.fora = p.raio * 1.75; for (const q of p.pisos) piso(...q);
    for (let j = 0; j < NB; j++) for (let i = 0; i < NB; i++) { const x = (i + .5) * BAL - MEIO, z = (j + .5) * BAL - MEIO; if (Math.hypot(x - p.x, z - p.z) < p.fora + 46) zona[j * NB + i] = k; }
    for (const q of p.pr) {
      const [, w, d] = MUNDO.modelos[q[0]], r = Math.hypot(w, d) / 2;
      guardar(baldeCasa, q[1] - r, q[2] - r, q[1] + r, q[2] + r, { x: q[1], z: q[2], c: Math.cos(q[3]), s: Math.sin(q[3]), w: w / 2, l: d / 2, m: q[0] });
    }
  });
}
// dentro do retangulo girado? devolve a folga ate a borda (positiva por dentro)
function noRetangulo(r, x, z) { const dx = x - r.x, dz = z - r.z, u = Math.abs(r.c * dx - r.s * dz), v = Math.abs(r.s * dx + r.c * dz); return Math.min(r.w - u, r.l - v); }

// ------------------------------------------------------------ altura do chao
const DETALHE = [1.3, 2.4, 6.5, 2.2, 1.5, .9, .4, 1.8];
const chao = { estrada: 0, rio: 99, nome: "" };           // preenchido por altura(): util para quem chamou
function altura(x, z) {
  let h = relevo(x, z), fe = 0, ye = 0, pe = 0, dr = 99, yr = 0, mr = 0; chao.nome = "";
  const b = baldeEm(x, z), l = baldes[b], k = zona[b];
  if (l) for (let i = 0; i < l.length; i++) {
    const s = l[i], px = x - s.x, pz = z - s.z; let t = (px * s.dx + pz * s.dz) / s.l2; t = t < 0 ? 0 : t > 1 ? 1 : t;
    const ex = px - t * s.dx, ez = pz - t * s.dz, d = Math.sqrt(ex * ex + ez * ez) - s.m;
    if (s.rio) { if (d < dr) { dr = d; yr = s.y + s.dy * t; mr = s.m; } }
    else if (d < 10) { const f = 1 - suave(.4, 10, d), p = f * f + 1e-4; ye += (s.y + s.dy * t) * p; pe += p; if (f > fe) { fe = f; if (d < 3) chao.nome = s.nome; } }
  }
  let a = DETALHE[reg[indice(x, z)]] * limita(Math.abs(h) / 7, 0, 1) * (1 - fe) * (dr < 18 ? suave(0, 18, dr) : 1);
  if (k >= 0) { const p = MUNDO.povoados[k], d = Math.hypot(x - p.x, z - p.z); a *= .06 + .94 * suave(p.raio * 1.1, p.fora, d); }
  if (a > .02) h += a * (ruido(x / 46, z / 46) + .45 * ruido(x / 17 + 9, z / 17) + .16 * ruido(x / 6.3, z / 6.3 + 5));
  if (dr < 18) {
    const borda = yr + .4;
    h = dr > 0 ? borda + (h - borda) * suave(0, 18, dr) : borda - (1.0 + .09 * mr * 2) * suave(0, -Math.min(mr * .8, 5), dr);
    fe *= suave(.5, 4, dr);
  }
  if (fe > 0) h = mistura(h, ye / pe, fe);
  chao.estrada = fe; chao.rio = dr;
  return h;
}
const PISO_NADA = -1e9;
function pisoAlto(x, z) { const l = baldePiso[baldeEm(x, z)]; let y = PISO_NADA; if (l) for (const r of l) if (noRetangulo(r, x, z) > 0 && r.y > y) y = r.y; return y; }
const nivelLago = (x, z) => lago[indice(x, z)];
const casaEm = (x, z, folga = 0) => { const l = baldeCasa[baldeEm(x, z)]; if (l) for (const r of l) if (noRetangulo(r, x, z) > -folga) return r; return null; };
