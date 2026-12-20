"use strict";
/* Conteudo da cena: terreno em niveis de detalhe, agua, marcas no chao, vegetacao, predios, objetos e luzes. */
const u32 = h => { const n = parseInt(h.slice(1), 16); return (n >> 16 | n & 0xff00 | (n & 255) << 16 | 0xff000000) >>> 0; };
const corRgb = (r, g, b) => (limita(r * 255, 0, 255) | limita(g * 255, 0, 255) << 8 | limita(b * 255, 0, 255) << 16 | 0xff000000) >>> 0;
class Lista {                                                 // registros de 32 bytes: x y z escala, angulo semente, cor 1, cor 2
  constructor(n = 16) { this.f = new Float32Array(n * 8); this.u = new Uint32Array(this.f.buffer); this.n = 0; }
  por(x, y, z, e, a, s, c1, c2) { if ((this.n + 1) * 8 > this.f.length) { const g = new Float32Array(this.f.length * 2); new Uint32Array(g.buffer).set(this.u); this.f = g; this.u = new Uint32Array(g.buffer); } const o = this.n++ * 8, f = this.f; f[o] = x; f[o + 1] = y; f[o + 2] = z; f[o + 3] = e; f[o + 4] = a; f[o + 5] = s; this.u[o + 6] = c1; this.u[o + 7] = c2; }
}

// ------------------------------------------------------------ malhas na placa
const passoV = 28;
function ligarInstancia(ib, ini = 0) {
  gl.bindBuffer(gl.ARRAY_BUFFER, ib); const o = ini * 32; [[4, 4, gl.FLOAT, false, 0], [5, 2, gl.FLOAT, false, 16], [6, 4, gl.UNSIGNED_BYTE, true, 24], [7, 4, gl.UNSIGNED_BYTE, true, 28]].forEach(([l, n, t, k, d]) => { gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, n, t, k, 32, o + d); gl.vertexAttribDivisor(l, 1); });
}
function subir(malha, ib) {
  const n = malha.p.length / 3; if (!n) return null; const vao = gl.createVertexArray(), vb = gl.createBuffer(); gl.bindVertexArray(vao); gl.bindBuffer(gl.ARRAY_BUFFER, vb); gl.bufferData(gl.ARRAY_BUFFER, malha.pacote(), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, passoV, 0); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.BYTE, true, passoV, 12); gl.enableVertexAttribArray(2); gl.vertexAttribPointer(2, 2, gl.FLOAT, false, passoV, 16); gl.enableVertexAttribArray(3); gl.vertexAttribIPointer(3, 4, gl.UNSIGNED_BYTE, passoV, 24);
  ligarInstancia(ib); gl.bindVertexArray(null); return { vao, n, vb };
}
const enviar = (ib, l, n = l.n) => { gl.bindBuffer(gl.ARRAY_BUFFER, ib); gl.bufferData(gl.ARRAY_BUFFER, l.f.subarray(0, n * 8), gl.DYNAMIC_DRAW); };

// ------------------------------------------------------------ terreno: quadtree, do quilometro ate 2 m por celula
const Q = 32, L = Q + 3, nos = new Map(); let indices, quadro = 0, pendentes = [];
function prepararTerreno() {
  const a = []; for (let j = 0; j < L - 1; j++) for (let i = 0; i < L - 1; i++) { const p = j * L + i; a.push(p + 1, p, p + L, p + L, p + L + 1, p + 1); }
  indices = gl.createBuffer(); gl.bindVertexArray(null); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indices); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(a), gl.STATIC_DRAW); indices.n = a.length;
  // pesos de regiao e normais de longe em textura
  const p0 = new Uint8Array(N * N * 4), p1 = new Uint8Array(N * N * 4), nm = new Uint8Array(N * N * 4);
  for (let i = 0; i < N * N; i++) { const r = reg[i]; (r < 4 ? p0 : p1)[i * 4 + (r & 3)] = 255; const x = i % N, z = (i / N) | 0, gx = (alt[z * N + Math.min(x + 1, N - 1)] - alt[z * N + Math.max(x - 1, 0)]) / (2 * CEL), gz = (alt[Math.min(z + 1, N - 1) * N + x] - alt[Math.max(z - 1, 0) * N + x]) / (2 * CEL), l = 1 / Math.hypot(gx, 1, gz); nm[i * 4] = (-gx * l * .5 + .5) * 255; nm[i * 4 + 1] = (l * .5 + .5) * 255; nm[i * 4 + 2] = (-gz * l * .5 + .5) * 255; nm[i * 4 + 3] = 255; }
  const tex = d => { const t = novaTextura(gl.TEXTURE_2D, gl.RGBA8, N, N, 1, true); gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, N, N, gl.RGBA, gl.UNSIGNED_BYTE, d); gl.generateMipmap(gl.TEXTURE_2D); return t; }; return { reg0: tex(p0), reg1: tex(p1), normal: tex(nm) };
}
const bufH = new Float32Array((L + 2) * (L + 2));
function margemEm(x, z, h) {                                  // beira de agua: 0 seco, 1 praia; e quanto esta molhado
  let m = chao.rio < 8 ? suave(6, .5, chao.rio) : 0, w = chao.rio < 1 ? suave(1.0, -.4, chao.rio) : 0; if (h < 6) m = Math.max(m, suave(4.2, 1.4, h)); if (h < .9) w = Math.max(w, suave(.9, .25, h)); const o = indice(x, z);
  for (const k of [o, o - 1, o + 1, o - N, o + N]) { const n = lago[k]; if (n > -900) { m = Math.max(m, suave(2.0, .3, h - n)); w = Math.max(w, suave(.4, .05, h - n)); break; } } return [m, w];
}
function construirNo(x0, z0, lado) {
  const c = lado / Q, fino = c <= 8, R = L + 2, dado = new ArrayBuffer(L * L * 20), f = new Float32Array(dado), n8 = new Int8Array(dado), u8 = new Uint8Array(dado), mg = new Float32Array(R * R * 2); let mn = 1e9, mx = -1e9;
  for (let j = 0; j < R; j++) for (let i = 0; i < R; i++) { const x = x0 + (i - 2) * c, z = z0 + (j - 2) * c, o = j * R + i; if (fino) { bufH[o] = altura(x, z); const [m, w] = margemEm(x, z, bufH[o]); mg[o * 2] = m; mg[o * 2 + 1] = w; } else { bufH[o] = relevo(x, z); if (bufH[o] < 6) mg[o * 2] = suave(4.2, 1.4, bufH[o]); } }
  for (let j = 0; j < L; j++) for (let i = 0; i < L; i++) {
    const ii = limita(i, 1, L - 2), jj = limita(j, 1, L - 2), saia = ii !== i || jj !== j, o = (jj + 1) * R + ii + 1, h = bufH[o], k = j * L + i, nx = (bufH[o - 1] - bufH[o + 1]) / (2 * c), nz = (bufH[o - R] - bufH[o + R]) / (2 * c), l = 1 / Math.hypot(nx, 1, nz);
    f[k * 5] = (ii - 1) * c; f[k * 5 + 1] = saia ? h - c * 1.2 - 1 : h; f[k * 5 + 2] = (jj - 1) * c; if (h < mn) mn = h; if (h > mx) mx = h; n8[k * 20 + 12] = nx * l * 127; n8[k * 20 + 13] = l * 127; n8[k * 20 + 14] = nz * l * 127; u8[k * 20 + 16] = mg[o * 2] * 255; u8[k * 20 + 17] = mg[o * 2 + 1] * 255;
  }
  const vao = gl.createVertexArray(), b = gl.createBuffer(); gl.bindVertexArray(vao); gl.bindBuffer(gl.ARRAY_BUFFER, b); gl.bufferData(gl.ARRAY_BUFFER, dado, gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 20, 0); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 4, gl.BYTE, true, 20, 12); gl.enableVertexAttribArray(2); gl.vertexAttribPointer(2, 4, gl.UNSIGNED_BYTE, true, 20, 16); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, indices); gl.bindVertexArray(null); return { vao, b, x0, z0, lado, mn, mx };
}
function pegar(x0, z0, lado, d) { const k = x0 + "," + z0 + "," + lado, n = nos.get(k); if (n) { n.uso = quadro; return n; } pendentes.push([d / lado, x0, z0, lado, k]); return null; }
function percorrer(x0, z0, lado, cam, sai) {
  const dx = Math.max(x0 - cam[0], 0, cam[0] - x0 - lado), dz = Math.max(z0 - cam[2], 0, cam[2] - z0 - lado), no = pegar(x0, z0, lado, 0), d = Math.hypot(dx, dz, no ? Math.max(0, cam[1] - no.mx) : 0);
  if (lado > 64 && d < lado * 1.5) { const m = lado / 2, f = [[x0, z0], [x0 + m, z0], [x0, z0 + m], [x0 + m, z0 + m]]; let ok = true; for (const [a, b] of f) if (!pegar(a, b, m, d)) ok = false; if (ok) { for (const [a, b] of f) percorrer(a, b, m, cam, sai); return; } }
  if (no) { no.d = d; sai.push(no); }
}

// ------------------------------------------------------------ agua: mar, lagoas e rios
let aguaLagos, aguaRios, aguaMar;
function prepararAgua() {
  const vao = d => { const v = gl.createVertexArray(); gl.bindVertexArray(v); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(d), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 3, gl.FLOAT, false, 24, 0); gl.enableVertexAttribArray(1); gl.vertexAttribPointer(1, 3, gl.FLOAT, false, 24, 12); gl.bindVertexArray(null); return { vao: v, n: d.length / 6 }; };
  const q = [], G = 32000; for (const [x, z] of [[-G, -G], [-G, G], [G, G], [-G, -G], [G, G], [G, -G]]) q.push(x, 0, z, 0, 0, 0); aguaMar = vao(q);
  const l = [], niv = (i, j) => Math.max(lago[j * N + i], lago[j * N + i + 1], lago[(j + 1) * N + i], lago[(j + 1) * N + i + 1]);
  for (let j = 0; j < N - 1; j++) for (let i = 0; i < N - 1; i++) { const v = niv(i, j); if (v < -900) continue; let f = i; while (f + 1 < N - 1 && niv(f + 1, j) === v) f++; const a = (i + .5) * CEL - MEIO, b = (f + 1.5) * CEL - MEIO, c = (j + .5) * CEL - MEIO, d = c + CEL; for (const [x, z] of [[a, c], [a, d], [b, d], [a, c], [b, d], [b, c]]) l.push(x, v, z, 0, 0, 0); i = f; } aguaLagos = vao(l);
  const r = []; for (const p of MUNDO.rios) { const B = p.map((a, i) => { const u = p[Math.max(i - 1, 0)], v = p[Math.min(i + 1, p.length - 1)], g = Math.hypot(v[0] - u[0], v[1] - u[1]) || 1, dx = (v[0] - u[0]) / g, dz = (v[1] - u[1]) / g, w = a[3] / 2 + 1.3, vel = limita(.35 + (u[2] - v[2]) / g * 9, .3, 2); return [[a[0] - dz * w, a[2], a[1] + dx * w, dx, dz, vel], [a[0] + dz * w, a[2], a[1] - dx * w, dx, dz, vel]]; }); for (let i = 0; i + 1 < p.length; i++) if (!(p[i][4] && p[i + 1][4])) { const [a, b] = B[i], [c, d] = B[i + 1]; r.push(...a, ...d, ...b, ...a, ...c, ...d); } } aguaRios = vao(r);
}
function nivelAgua(x, z) { let y = x > -MEIO && relevo(x, z) < 0 ? 0 : -999; const o = indice(x, z); for (const k of [o, o - 1, o + 1, o - N, o + N]) if (lago[k] > y) y = lago[k]; const l = baldes[baldeEm(x, z)]; if (l) for (const s of l) if (s.rio) { const px = x - s.x, pz = z - s.z, t = limita((px * s.dx + pz * s.dz) / s.l2, 0, 1); if (Math.hypot(px - t * s.dx, pz - t * s.dz) < s.m) y = Math.max(y, s.y + s.dy * t); } return y; }

// ------------------------------------------------------------ marcas no chao, em tres recortes
const marcas = { n: 0, tex: [], fbo: [], lado: [320, 2560, LADO], px: [1024, 2048, 4096], R: [4, 8, 16], c: [[1e9, 1e9], [1e9, 1e9], [1e9, 1e9]] }, baldeRua = new Array(NB * NB);
function prepararMarcas() {
  const d = [], seg = (a, b, h, t, f = 1) => d.push(a[0], a[1], b[0], b[1], h, t, f, 0), linha = (p, h, t) => { for (let i = 0; i + 1 < p.length; i++) seg(p[i], p[i + 1], h, t); }, cx = (x, z, a, w, l, t, f, e = 0) => { const s = Math.sin(a) * (l / 2 + e), c = Math.cos(a) * (l / 2 + e); seg([x - s, z - c], [x + s, z + c], w / 2 + e, t, f); };
  for (const e of MUNDO.estradas) { if (e.t === 0) linha(e.p, 3.2, 0); linha(e.p, [4.4, 2.5, .85][e.t], 1); }
  for (const p of MUNDO.povoados) {
    for (const r of p.ruas) { if (r.c) { linha(r.p, r.l / 2, 0); linha(r.p, r.l / 2 + 1.5, 2); } else linha(r.p, r.l / 2 + .7, 1); for (let i = 0; i + 1 < r.p.length; i++) { const [a, b] = r.p[i], [c, e] = r.p[i + 1], h = r.l / 2 + 3; guardar(baldeRua, Math.min(a, c) - h, Math.min(b, e) - h, Math.max(a, c) + h, Math.max(b, e) + h, { x: a, z: b, dx: c - a, dz: e - b, l2: (c - a) ** 2 + (e - b) ** 2 || 1e-6, m: r.l / 2 }); } }
    const [x, z, a, w, l] = p.praca; p.t === "cidade" && p.ruas[0].c ? cx(x, z, a, w, l, 2, 1) : seg([x - Math.cos(a) * w * .25, z + Math.sin(a) * w * .25], [x + Math.cos(a) * w * .25, z - Math.sin(a) * w * .25], l * .52, 1); const r = Math.hypot(w, l) / 2; guardar(baldeRua, x - r, z - r, x + r, z + r, { praca: 1, x, z, c: Math.cos(a), s: Math.sin(a), w: w / 2, l: l / 2 });
    for (const q of p.pr) { const [, W, D] = MUNDO.modelos[q[0]]; cx(q[1], q[2], q[3], W, D, 3, .8, .8); } for (const q of p.rocas) { cx(q[0], q[1], q[2], q[3], q[4], 3, 1); const g = Math.hypot(q[3], q[4]) / 2; guardar(baldeRua, q[0] - g, q[1] - g, q[0] + g, q[1] + g, { praca: 1, x: q[0], z: q[1], c: Math.cos(q[2]), s: Math.sin(q[2]), w: q[3] / 2, l: q[4] / 2 }); }
  }
  for (const [x, z, t] of MUNDO.lugares) { if (t === "grande_lume") seg([x - .1, z], [x + .1, z], 15, 2); else if (t === "acampamento") seg([x - 1, z], [x + 1, z], 7, 1); else if (t === "ruina" || t === "lume_menor") seg([x - 1, z], [x + 1, z], 9, 3, .8); }
  marcas.n = d.length / 8; marcas.vao = gl.createVertexArray(); gl.bindVertexArray(marcas.vao); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(d), gl.STATIC_DRAW); for (const l of [0, 1]) { gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 4, gl.FLOAT, false, 32, l * 16); gl.vertexAttribDivisor(l, 1); } gl.bindVertexArray(null);
  for (let i = 0; i < 3; i++) { marcas.tex[i] = novaTextura(gl.TEXTURE_2D, gl.RGBA8, marcas.px[i], marcas.px[i], 1, false); marcas.fbo[i] = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, marcas.fbo[i]); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, marcas.tex[i], 0); }
}
function atualizarMarcas(pr, x, z, alto) {
  for (let i = alto && marcas.c[0][0] < 1e8 ? 1 : 0; i < 3; i++) { const l = marcas.lado[i], g = i === 2 ? 0 : l / 10, c = marcas.c[i], nx = i === 2 ? 0 : Math.round(x / g) * g, nz = i === 2 ? 0 : Math.round(z / g) * g; if (Math.abs(nx - c[0]) < g * .9 && Math.abs(nz - c[1]) < g * .9 && c[0] < 1e8) continue; marcas.c[i] = [nx, nz];
    gl.bindFramebuffer(gl.FRAMEBUFFER, marcas.fbo[i]); gl.viewport(0, 0, marcas.px[i], marcas.px[i]); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); gl.disable(gl.DEPTH_TEST); gl.disable(gl.CULL_FACE); gl.enable(gl.BLEND); gl.blendEquation(gl.MAX); gl.blendFunc(gl.ONE, gl.ONE); gl.useProgram(pr.p); gl.uniform4f(pr.u.uC, nx, nz, l, l / marcas.px[i] * .8); gl.uniform1f(pr.u.uR, marcas.R[i]); gl.bindVertexArray(marcas.vao); gl.drawArraysInstanced(gl.TRIANGLES, 0, 6, marcas.n); gl.blendEquation(gl.FUNC_ADD); gl.disable(gl.BLEND); }
}
function ruaPerto(x, z) { const l = baldeRua[baldeEm(x, z)]; let m = 99; if (l) for (const s of l) { let d; if (s.praca) d = -noRetangulo(s, x, z); else { const px = x - s.x, pz = z - s.z, t = limita((px * s.dx + pz * s.dz) / s.l2, 0, 1); d = Math.hypot(px - t * s.dx, pz - t * s.dz) - s.m; } if (d < m) m = d; } return m; }

// ------------------------------------------------------------ vegetacao
const VERDE = { folha: ["#7f9a3c", "#6f8c38", "#92a04a"], cerrado: ["#8b9645", "#7a8c3c", "#a19c50"], mata: ["#3f7a3a", "#2f6a35", "#55893f", "#4a7d34"], manga: ["#3d6b30", "#487836", "#35602f"], pinho: ["#3f6b40", "#4a774a", "#365f3c"], palma: ["#6d9142", "#7f9c48", "#5c8540"], carn: ["#7c9a5a", "#8fa765"], ipe: ["#f2c21b", "#f6cf3a", "#eab30e"], roxo: ["#c779c4", "#b765b5", "#d791cf"], seco: ["#cbb48a", "#b9a27a"], juaz: ["#6f9440", "#5f8438"], nana: ["#86ab45", "#759b3e"], emb: ["#8aa35a", "#9cb06c"] };
const COR_DE = { cerrado: "cerrado", ipe: "ipe", ipeRoxo: "roxo", mangueira: "manga", juazeiro: "juaz", jequitiba: "mata", mataBaixa: "mata", embauba: "emb", araucaria: "pinho", palmeira: "palma", carnauba: "carn", bananeira: "nana", mandacaru: "palma", catingueira: "seco", sumauma: "mata", arbusto: "folha", moita: "folha", samambaia: "mata", flores: "folha", rocha: "seco", rocha2: "seco", milho: "palma", feijao: "mata" };
const CORU = Object.fromEntries(Object.entries(VERDE).map(([k, v]) => [k, v.map(hex)])), ROCHA_COR = PEDRA.map(hex), CHAO_AH = CHAO_A.map(hex), CHAO_BH = CHAO_B.map(hex);
const tinta = (esp, r, reg_) => { if (esp.startsWith("rocha")) { const c = ROCHA_COR[reg_], k = .9 + .3 * r(); return corRgb(c[0] * k, c[1] * k, c[2] * k); } const l = CORU[COR_DE[esp]], c = l[r() * l.length | 0], k = .88 + .26 * r(); return corRgb(c[0] * k, c[1] * k, c[2] * k * (.9 + .2 * r())); };
// [especie, tentativas por bloco, escala min, max, agrupamento, tom dado pela regiao]
const MATAS = [
  [["cerrado", 34, .8, 1.55, -.10], ["ipe", 3.4, .7, 1.1, -.3], ["mangueira", 1.6, .7, 1, -1], ["rocha", 2.2, .5, 1.5, -1]],
  [["araucaria", 84, .7, 1.3, -.45], ["mataBaixa", 40, .6, 1.1, -.5], ["rocha", 3, .5, 1.8, -1]],
  [["rocha", 15, .9, 3.6, -.5], ["rocha2", 8, .8, 3.4, -.5], ["araucaria", 18, .5, .9, .05]],
  [["cerrado", 18, .7, 1.2, 0], ["rocha", 10, .7, 2.8, -1], ["rocha2", 6, .7, 2.6, -1], ["ipe", 1.6, .6, .9, 0]],
  [["catingueira", 34, .7, 1.4, -.5], ["mandacaru", 17, .7, 1.5, -.5], ["juazeiro", 4.5, .7, 1.1, -.2], ["rocha", 6, .6, 2.6, -1]],
  [["palmeira", 6, .7, 1.2, .12]],
  [["carnauba", 24, .75, 1.25, -.15], ["ipeRoxo", 5, .7, 1.1, -.1], ["mangueira", 2.2, .6, 1, 0], ["palmeira", 6, .7, 1.1, 0]],
  [["jequitiba", 64, .75, 1.35, -.9], ["mataBaixa", 92, .7, 1.4, -1], ["embauba", 18, .8, 1.3, -.5], ["palmeira", 15, .7, 1.2, -.4], ["sumauma", .3, .8, 1.05, -1]],
];
const RASTEIRAS = [
  [["moita", 20, .6, 1.2, -.2], ["arbusto", 6, .6, 1.3, -.1], ["flores", 26, .7, 1.2, .05], ["rocha", 2, .10, .30, -1]],
  [["samambaia", 34, .7, 1.4, -.5], ["arbusto", 8, .6, 1.2, -.2], ["flores", 8, .7, 1, .1], ["rocha", 3, .1, .4, -1]],
  [["moita", 12, .5, 1, -.1], ["rocha", 16, .12, .6, -1], ["flores", 8, .6, .9, .1]],
  [["moita", 14, .6, 1.1, -.2], ["arbusto", 8, .6, 1.2, -.1], ["rocha", 9, .1, .45, -1]],
  [["arbusto", 12, .5, 1.1, -.3], ["moita", 10, .5, .9, 0], ["rocha", 9, .1, .45, -1]],
  [["moita", 5, .5, .9, .1]],
  [["moita", 34, .7, 1.5, -.5], ["arbusto", 8, .6, 1.2, -.1], ["flores", 10, .7, 1.1, .1]],
  [["samambaia", 70, .8, 1.9, -.9], ["moita", 24, .7, 1.5, -.5], ["arbusto", 12, .7, 1.4, -.4], ["bananeira", 2.5, .6, 1, .1]],
];
const CAPIM = [2900, 1500, 900, 800, 460, 80, 2700, 900], especies = {};
const TODAS = ["cerrado", "ipe", "ipeRoxo", "mangueira", "juazeiro", "jequitiba", "mataBaixa", "embauba", "araucaria", "palmeira", "carnauba", "bananeira", "mandacaru", "catingueira", "sumauma", "rocha", "rocha2"], BAIXAS = ["arbusto", "moita", "samambaia", "flores"];
function prepararPlantas() {
  let k = 0; const faz = (nome, lods) => { const ib = gl.createBuffer(), rec = nome === "ipeRoxo" ? "ipe" : nome, s = especies[nome] = { ib, lod: [], nome, total: 0, cortes: [0, 0, 0] }; for (let q = 0; q < lods; q++) { const P = new Planta(); ARVORES[rec](P, sorteador(7 + rec.length * 31), q); s.lod.push({ tronco: subir(P.tronco, ib), copa: subir(P.copa, ib) }); if (q === 0) { let R = 0, H = 0; for (const m of [P.tronco, P.copa]) for (let i = 0; i < m.p.length; i += 3) { R = Math.max(R, Math.hypot(m.p[i], m.p[i + 2])); H = Math.max(H, m.p[i + 1]); } s.R = R; s.H = H; s.S = Math.max(2 * R, H + .6) * 1.03; s.yc = H / 2 - .15; } } s.vaoR = gl.createVertexArray(); gl.bindVertexArray(s.vaoR); ligarInstancia(ib); gl.bindVertexArray(null); return s; };
  for (const n of TODAS) { const s = faz(n, 2); if (n === "ipeRoxo") s.ret = especies.ipe.ret; else { s.ret = k; k += NAZ * NEL; } } for (const n of BAIXAS) faz(n, 2); for (const n of ["capim", "milho", "feijao"]) faz(n, 1); return k;
}
function tiraRetratos(camadas, P, ubo) {                      // cada arvore fotografada de 16 angulos
  const cor = novaTextura(gl.TEXTURE_2D_ARRAY, gl.SRGB8_ALPHA8, TI, TI, camadas, true), nor = novaTextura(gl.TEXTURE_2D_ARRAY, gl.RGBA8, TI, TI, camadas, true), fb = gl.createFramebuffer(), db = gl.createRenderbuffer(), ib = gl.createBuffer(); const um = new Lista(1); um.por(0, 0, 0, 1, 0, 0, 0xffffffff, 0xffffffff); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.bindRenderbuffer(gl.RENDERBUFFER, db); gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT24, TI, TI); gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, db); gl.viewport(0, 0, TI, TI); gl.enable(gl.DEPTH_TEST); gl.depthMask(true); gl.disable(gl.CULL_FACE); gl.disable(gl.BLEND);
  for (const n of TODAS) { if (n === "ipeRoxo") continue; const s = especies[n]; enviar(s.ib, um); for (let e = 0; e < NEL; e++) for (let a = 0; a < NAZ; a++) { const az = a / NAZ * 6.28319, el = ELEV[e], v = [Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el)], f = vezes(v, -1), c = [v[0] * 60, v[1] * 60 + s.yc, v[2] * 60]; ubo(mul(orto(s.S / 2, 1, 120), visao(c, f))); const l = s.ret + e * NAZ + a;
    gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, cor, 0, l); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT1, nor, 0, l); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1]); gl.clearBufferfv(gl.COLOR, 0, [.14, .14, .12, 0]); gl.clearBufferfv(gl.COLOR, 1, [.5, .8, .5, 1]); gl.clear(gl.DEPTH_BUFFER_BIT); for (const [p, m] of [[P.obj, s.lod[0].tronco], [P.folha, s.lod[0].copa]]) if (m) { gl.useProgram(p.p); gl.uniform4f(p.u.uFaixa, -1, 0, 1e8, 1e9); if (p.u.uBalanco) gl.uniform1f(p.u.uBalanco, 0); if (p.u.uInv) gl.uniform1f(p.u.uInv, 0); gl.bindVertexArray(m.vao); gl.drawArraysInstanced(gl.TRIANGLES, 0, m.n, 1); } } }
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); for (const t of [cor, nor]) { gl.bindTexture(gl.TEXTURE_2D_ARRAY, t); gl.generateMipmap(gl.TEXTURE_2D_ARRAY); } gl.deleteRenderbuffer(db); gl.deleteFramebuffer(fb); return { cor, nor };
}
let ruidoCpu; function lerRuido() { const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, texRuido, 0); ruidoCpu = new Uint8Array(512 * 512 * 4); gl.readPixels(0, 0, 512, 512, gl.RGBA, gl.UNSIGNED_BYTE, ruidoCpu); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f); }
const ruidoEm = (u, v, c) => { const x = (u * 512 | 0) & 511, y = (v * 512 | 0) & 511; return ruidoCpu[(y * 512 + x) * 4 + c] / 255; };
function corDoChaoEm(x, z, k) { const r1g = ruidoEm(x / 410, z / 410, 1), r1a = ruidoEm(x / 410, z / 410, 3), r2r = ruidoEm(x / 67, z / 67, 0), r2g = ruidoEm(x / 67, z / 67, 1), o = reg[indice(x + (r1g - .5) * 110 + (r2r - .5) * 26, z + (r1a - .5) * 110 + (r2g - .5) * 26)], t = suave(.40, .60, ruidoEm(x / 410, z / 410, 0) * .6 + r2g * .4), a = CHAO_AH[o], b = CHAO_BH[o]; return [mistura(a[0], b[0], t) * k, mistura(a[1], b[1], t) * k, mistura(a[2], b[2], t) * k, o, t]; }
const livreDeRua = (x, z, f) => { const b = baldeEm(x, z); return (!baldeRua[b] || ruaPerto(x, z) > f) && (!baldeCasa[b] || !casaEm(x, z, f * .6 + .3)); };
const quintais = new Map();                                   // arvores postas pelo tracado dos povoados, por bloco de 128 m
function brotar(rec, tx, tz, lado, semente, alto) {
  const s = {}, r = sorteador(tx * 7919 + tz * 104729 + semente), cx = (tx + .5) * lado, cz = (tz + .5) * lado; if (Math.abs(cx) > MEIO || Math.abs(cz) > MEIO) return s;
  for (const [nome, n, e0, e1, grupo] of rec[reg[indice(cx, cz)]]) { const q = Math.floor(n) + (r() < n % 1 ? 1 : 0); for (let i = 0; i < q; i++) {
    const x = (tx + r()) * lado, z = (tz + r()) * lado, e = mistura(e0, e1, r()), a = r() * 6.283, g = r(), pedra_ = nome.startsWith("rocha"); if (ruido(x / 95, z / 95) < grupo) continue; const k = zona[baldeEm(x, z)]; if (k >= 0) { const p = MUNDO.povoados[k], d = Math.hypot(x - p.x, z - p.z); if (d < p.raio * (alto ? 1.12 : .4) || !livreDeRua(x, z, alto ? 5 : 1.6)) continue; }
    const h = altura(x, z); if (chao.estrada > (alto ? .02 : .35) || chao.rio < (alto ? 3 : .6) || h < 1.6 || (h > 480 && !pedra_)) continue; const nv = nivelAgua(x, z); if (nv > h - .25) continue; const d = Math.hypot(altura(x + 2, z) - h, altura(x, z + 2) - h) / 2; if (d > (pedra_ ? 1.5 : .62)) continue;
    (s[nome] ||= new Lista()).por(x, h - (pedra_ ? .25 * e : d * .35 * e), z, e, a, g, tinta(nome, r, reg[indice(x, z)]), 0xffffffff);
  } } return s;
}
const camadas = [
  { lado: 128, raio: 1500, nomes: TODAS, cache: new Map(), chave: "", gerar(x, z) { const s = brotar(MATAS, x, z, 128, 1, true), q = quintais.get(x + "," + z); if (q) for (const [n, ...p] of q) (s[n] ||= new Lista()).por(...p); return s; } },
  { lado: 48, raio: 200, nomes: BAIXAS.concat("bananeira", "rocha").filter(n => BAIXAS.includes(n)), cache: new Map(), chave: "", gerar: (x, z) => brotar(RASTEIRAS, x, z, 48, 2, false) },
  { lado: 16, raio: 74, nomes: ["capim"], cache: new Map(), chave: "", gerar(tx, tz) {
    const l = new Lista(64), r = sorteador(tx * 15485863 + tz * 32452843), n = CAPIM[reg[indice((tx + .5) * 16, (tz + .5) * 16)]] * .2 * 1.15 * capimQ; for (let i = 0; i < n; i++) {
      const x = (tx + r()) * 16, z = (tz + r()) * 16, e = .42 + r() ** 2 * .85, a = r() * 6.283, g = r(), k = zona[baldeEm(x, z)]; if (k >= 0 && !livreDeRua(x, z, 1.2)) continue; const h = altura(x, z); if (chao.estrada > .55 || chao.rio < .4 || h < 1.4 || h > 480) continue; if (nivelAgua(x, z) > h - .12) continue; const c = corDoChaoEm(x, z, .86 + .34 * r()); if (c[3] === 7 && r() > c[4] + .25 || c[3] === 1 && r() < c[4] * .6) continue; l.por(x, h - .04, z, e * (c[3] === 6 ? 1.35 : 1), a, g, corRgb(c[0] * 1.05, c[1] * 1.1, c[2] * .92), 0xffffffff); } return { capim: l }; } },
];
let capimQ = 1;
function juntarEspecie(nome, c) {                              // uma lista so por especie, dos blocos mais perto para os mais longe
  const e = especies[nome], us = [], m = c.lado * .71, limites = [[-m, FAIXA[0][1] + 8], [m, FAIXA[1][0] - 8], [-m, FAIXA[1][1] + 8], [m, FAIXA[2][0] - 8]], cortes = [null, null, null, null]; let n = 0;
  for (const [d, a, b] of c.lista) { limites.forEach(([f, l], i) => { if (cortes[i] === null && d + f > l) cortes[i] = n; }); const s = c.cache.get(a + "," + b)?.[nome]; if (s) { us.push(s); n += s.n; } }
  const f = new Float32Array(n * 8), u = new Uint32Array(f.buffer); let o = 0; for (const s of us) { u.set(s.u.subarray(0, s.n * 8), o); o += s.n * 8; } gl.bindBuffer(gl.ARRAY_BUFFER, e.ib); gl.bufferData(gl.ARRAY_BUFFER, f, gl.DYNAMIC_DRAW); e.total = n; e.cortes = cortes.map(q => q ?? n);
}
function atualizarCamada(c, x, z, limite) {
  const r = Math.ceil(c.raio / c.lado), tx = Math.floor(x / c.lado), tz = Math.floor(z / c.lado), lista = []; for (let j = -r; j <= r; j++) for (let i = -r; i <= r; i++) { const d = Math.hypot((tx + i + .5) * c.lado - x, (tz + j + .5) * c.lado - z); if (d < c.raio + c.lado * .71) lista.push([d, tx + i, tz + j]); } lista.sort((a, b) => a[0] - b[0]);
  let pronto = 0, falta = false; for (const [, a, b] of lista) { const k = a + "," + b; if (c.cache.has(k)) { pronto++; continue; } if (performance.now() > limite) { falta = true; break; } c.cache.set(k, c.gerar(a, b)); pronto++; }
  const chave = tx + "," + tz + "," + pronto; if (chave !== c.chave && !(falta && performance.now() - (c.t || 0) < (carregando ? 100 : 420))) { c.chave = chave; c.t = performance.now(); c.lista = lista; c.fila = [...c.nomes]; }
  for (let q = carregando ? 99 : 2; q > 0 && c.fila?.length; q--) juntarEspecie(c.fila.shift(), c);          // poucas especies por quadro, para nao engasgar
  if (c.cache.size > 1500) { const vivo = new Set(lista.map(l => l[1] + "," + l[2])); for (const k of c.cache.keys()) if (!vivo.has(k)) c.cache.delete(k); } return falta || c.fila?.length > 0;
}
const FAIXA = [[0, 64], [60, 190], [184, 1500]];              // distancias de troca: perto, meio, retrato

// ------------------------------------------------------------ predios e objetos
const pecas = {}, grupos = [], unicos = [], luzes = [], sprites = []; let spriteVao;
OBJETOS.caverna = (m, d) => { const q = d ? 3 : 1; m.em(-6.3, 0, -.6, .4, () => pedra(m, q, 31, [3.0, 4.4, 3.4], .38)); m.em(6.3, 0, -1, 2, () => pedra(m, q, 37, [3.0, 4.0, 3.2], .38)); m.em(0, 5.0, -2.4, 0, () => pedra(m, q, 41, [6.6, 2.3, 3.2], .34)); m.em(0, 0, -7.6, 0, () => pedra(m, q, 43, [7, 5.2, 3.8], .34)); m.caixa(0, -1.5, -2.2, 8.4, 6.8, .4, MAT.ferro, { f: FL.escuro }); for (const x of [-2.3, 2.3]) m.tubo([[x, -1, .2], [x * .96, 3.9, .1]], [.22, .19], 7, MAT.casca); m.viga([-3, 3.9, .1], [3, 4.0, .1], .36, MAT.tabua, { s: TONS.madeira }); };
GENTE.forEach((o, i) => { OBJETOS["gente" + i] = (m, d) => pessoa(m, { ...o, n: d ? 10 : 5, fase: 1.2, forca: .12 }); });
const ALCANCE = { lampiao: [45, 420], banco: [35, 220], barraca: [50, 420], carroca: [45, 320], barril: [30, 180], caixotes: [30, 180], vaso: [30, 160], muro: [60, 700], cerca: [45, 300], placa: [50, 350], poco: [50, 420], cruzeiro: [60, 700], chafariz: [70, 700], canoa: [50, 600], barco: [80, 2500], bandeira: [90, 2500], palheiro: [60, 500], grande_lume: [260, 14000], lume_menor: [90, 1500], ruina: [140, 1800], acampamento: [80, 900], marco: [90, 1500], caverna: [120, 1500] };
function prepararPecas() {
  for (const [nome, w, d] of MUNDO.modelos) { const f = CONSTRUIR[nome] || CONSTRUIR[nome.replace(/\d+$/, "")]; pecas[nome] = { lod: [true, false].map(q => { const ib = gl.createBuffer(); return { ...subir(f(w, d, q), ib), ib, l: new Lista(), k: 0 }; }), perto: w > 18 ? 190 : 105, longe: 6500 }; }
  for (const nome in OBJETOS) { const a = ALCANCE[nome] || [34, 190]; pecas[nome] = { lod: [true, false].map(q => { const m = new Malha(), ib = gl.createBuffer(); OBJETOS[nome](m, q); return { ...subir(m, ib), ib, l: new Lista(), k: 0 }; }), perto: a[0], longe: a[1] }; }
}
const ROUPA = ["#b8c7cf", "#8c3b2f", "#d9c08a", "#4d6b86", "#e3ddcc", "#6f7d4a", "#a6663d", "#5c4a6b", "#2f5d5a", "#c98a96"].map(u32);
function instalar() {
  const r = sorteador(42), luz = (x, y, z, raio, c, forca = 1) => luzes.push([x, y, z, raio, c[0] * forca, c[1] * forca, c[2] * forca]), AMB = [1, .50, .19], brilho = (x, y, z, t, min, longe) => sprites.push(x, y, z, t, 0, min, r(), longe), chama = (x, y, z, t) => sprites.push(x, y, z, t, 1, 1, r(), 2600 + t * 900), fumaca = (x, y, z, n = 11) => { const b = r(); for (let i = 0; i < n; i++) sprites.push(x, y, z, 1, 2, 1, (b + i / n) % 1, 900); };
  const grupo = (x, z, raio) => { const g = { x, z, raio, p: [] }; grupos.push(g); return g; }, B = 0xffffffff;
  for (const p of MUNDO.povoados) {
    const g = grupo(p.x, p.z, p.raio * 2.2);
    for (const [k, x, z, a, c1, c2] of p.pr) { const [nome, w, d] = MUNDO.modelos[k], s = Math.sin(a), c = Math.cos(a); let y = altura(x + s * (d / 2 + .6), z + c * (d / 2 + .6)); if (nome.startsWith("palafita")) { const n = nivelAgua(x, z); if (n > -900) y = Math.max(y, n - .7); } g.p.push([nome, x, y, z, 1, a, r(), u32(c1), u32(c2)]); if (nome.startsWith("madeira") && r() < .45) fumaca(x + c * (w / 2 - 1.1), y + 4 + w * .5, z - s * (w / 2 - 1.1)); if (nome === "farol") { luz(x, y + 30, z, 60, AMB, 3); brilho(x, y + 30.6, z, 9, 4, 9000); } if (nome === "adobe7" && r() < .2) fumaca(x - s * 3, y + 4.2, z - c * 3); }
    for (const [nome, x, z, a, e] of p.ob) {
      if (ARVORES[nome] || nome === "ipeRoxo") { const h = altura(x, z); if (nivelAgua(x, z) > h - .1) continue; const k = Math.floor(x / 128) + "," + Math.floor(z / 128); if (!quintais.has(k)) quintais.set(k, []); quintais.get(k).push([nome, x, h - .05, z, e, a, r(), tinta(nome, r, p.r), B]); continue; }
      if (nome === "andante") { andantes.push({ x, z, a, e, s: r() * 2, l: 12 + r() * 10, v: .85 + r() * .5, g: r() * GENTE.length | 0, c1: ROUPA[r() * ROUPA.length | 0], c2: ROUPA[r() * ROUPA.length | 0] }); continue; }
      let y = Math.max(altura(x, z), pisoAlto(x, z)), n = nome, c1 = B, c2 = B; if (nome === "canoa" || nome === "barco") { y = Math.max(nivelAgua(x, z), 0) - (nome === "barco" ? .25 : .12); c1 = u32(["#f1ead8", "#2f6f86", "#b5472f"][r() * 3 | 0]); c2 = u32(["#b5472f", "#1f5f86", "#3c6b4f"][r() * 3 | 0]); } if (nome === "gente") { n = "gente" + (r() * GENTE.length | 0); c1 = ROUPA[r() * ROUPA.length | 0]; c2 = ROUPA[r() * ROUPA.length | 0]; } if (nome === "barraca") { c1 = u32(["#b5472f", "#2f6f86", "#c99a3f", "#4d7147", "#7c3026"][r() * 5 | 0]); c2 = u32(["#d8c49a", "#8f6b45"][r() * 2 | 0]); }
      if (nome === "lampiao") { if (casaEm(x, z, .2)) continue; luz(x, y + 3.1, z, 15, AMB, 1.5); brilho(x, y + 3.12, z, 1.5, 1, 1700); } g.p.push([n, x, y, z, e, a, r(), c1, c2]);
    }
    for (const [x, z, a, w, d, t] of p.rocas) { const c = Math.cos(a), s = Math.sin(a), ce = (u, v, g2) => { const X = x + c * u + s * v, Z = z - s * u + c * v; g.p.push(["cerca", X, altura(X, Z), Z, 1, a + g2, r(), B, B]); }; for (let u = -w / 2 + 1; u < w / 2; u += 2) { ce(u, d / 2, 0); if (Math.abs(u) > 2) ce(u, -d / 2, 0); } for (let v = -d / 2 + 1; v < d / 2; v += 2) { ce(w / 2, v, Math.PI / 2); ce(-w / 2, v, Math.PI / 2); } if (t === 2) for (let i = 0; i < 5; i++) { const u = (r() - .5) * w * .8, v = (r() - .5) * d * .8, X = x + c * u + s * v, Z = z - s * u + c * v; g.p.push(["palheiro", X, altura(X, Z), Z, .7 + r() * .5, r() * 6, r(), B, B]); } }
    for (const q of p.pisos) unicos.push({ x: q[0], z: q[1], y: q[5], a: q[2], f: () => ponte(q[3], q[4], 1, 2.5), raio: 700 });
  }
  const m = new Map(), solto = (x, z) => { const k = Math.floor(x / 1024) + "," + Math.floor(z / 1024); if (!m.has(k)) m.set(k, grupo((Math.floor(x / 1024) + .5) * 1024, (Math.floor(z / 1024) + .5) * 1024, 730)); return m.get(k).p; };
  for (const [x, z, t, rr] of MUNDO.lugares) { const y = altura(x, z), a = r() * 6.283, c = corRgb(...ROCHA_COR[rr].map(v => Math.min(1, v * 1.25))); let l = solto(x, z); if (t === "grande_lume") { grupo(x, z, 40).p.push([t, x, y, z, 1, 0, r(), B, B]); luz(x, y + 46, z, 130, AMB, 14); luz(x, y + 6, z + 14, 30, AMB, 2); brilho(x, y + 44, z, 46, 5, 16000); chama(x, y + 41.2, z, 11); chama(x + .5, y + 41, z - .4, 8); fumaca(x, y + 50, z, 14); continue; } l.push([t, x, y, z, 1, a, r(), c, B]); if (t === "lume_menor") { luz(x, y + 5.2, z, 34, AMB, 3); brilho(x, y + 5.3, z, 7, 2, 5000); chama(x, y + 4.5, z, 1.9); } if (t === "acampamento") { luz(x, y + .9, z, 22, AMB, 2.4); brilho(x, y + .7, z, 3.4, 1.5, 2500); chama(x, y + .15, z, 1.5); fumaca(x, y + 1.6, z); g0(l, x, z, y); } }
  function g0(l, x, z) { for (let i = 0; i < 2; i++) { const a = 1 + i * 2.1, X = x + Math.cos(a) * 2.3, Z = z + Math.sin(a) * 2.3; l.push(["gente" + (i * 3 % 5), X, altura(X, Z), Z, 1, Math.atan2(x - X, z - Z), r(), ROUPA[i + 2], ROUPA[i + 5]]); } }
  for (const [x, z, a] of MUNDO.placas) solto(x, z).push(["placa", x, altura(x, z), z, 1, a, r(), B, B]);
  for (const e of MUNDO.estradas) if (e.t === 0) { let s = 40, l = 1; for (let i = 0; i + 1 < e.p.length; i++) { const [a, b] = e.p[i], [c, d] = e.p[i + 1], n = Math.hypot(c - a, d - b); s += n; if (s < 92 || pisoAlto(a, b) > -1e8) continue; s = 0; l = -l; const x = a - (d - b) / n * l * 5, z = b + (c - a) / n * l * 5, y = altura(x, z); if (nivelAgua(x, z) > y - .3 || zona[baldeEm(x, z)] >= 0 && !livreDeRua(x, z, 1)) continue; solto(x, z).push(["lampiao", x, y, z, 1, 0, r(), B, B]); luz(x, y + 3.1, z, 15, AMB, 1.5); brilho(x, y + 3.12, z, 1.5, 1, 2200); } }
  for (const [x, z, a, w, l, y, t, n] of MUNDO.pontes) unicos.push({ x, z, y, a, f: () => ponte(w, l, t ? 1 : 0, y - n), raio: 1800 });
  spriteVao = gl.createVertexArray(); gl.bindVertexArray(spriteVao); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(sprites), gl.STATIC_DRAW); for (const l of [0, 1]) { gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 4, gl.FLOAT, false, 32, l * 16); gl.vertexAttribDivisor(l, 1); } gl.bindVertexArray(null);
}
const andantes = [], QA = 12, andaM = [];
function prepararAndantes() { GENTE.forEach((o, i) => { andaM[i] = []; for (let f = 0; f < QA; f++) { const m = new Malha(), ib = gl.createBuffer(); pessoa(m, { ...o, n: 9, fase: f / QA * 6.28319, forca: .62 }); andaM[i].push({ ...subir(m, ib), ib, l: new Lista(), k: 0 }); } }); }
function moverAndantes(cam, t) {                              // vao e voltam num pedaco de rua
  for (const q of andaM) for (const m of q) m.l.n = 0;
  for (const a of andantes) { const d = Math.hypot(a.x - cam[0], a.z - cam[2]); if (d > 170) continue; const p = (t * a.v / a.l + a.s) % 2, ida = p < 1, u = (ida ? p : 2 - p) * a.l - a.l / 2, x = a.x + Math.sin(a.a) * u, z = a.z + Math.cos(a.a) * u, f = Math.floor((t * a.v * 1.45 / a.e + a.s * 7) % 1 * QA); andaM[a.g][f].l.por(x, Math.max(altura(x, z), pisoAlto(x, z)), z, a.e, ida ? a.a : a.a + Math.PI, a.s, a.c1, a.c2); }
  for (const q of andaM) for (const m of q) if (m.l.n || m.k) { enviar(m.ib, m.l); m.k = m.l.n; }
}
let ultimaVista = [1e9, 0, 1e9];
function escolherPecas(cam) {                                 // separa cada peca entre versao de perto e de longe
  if (Math.hypot(cam[0] - ultimaVista[0], cam[1] - ultimaVista[1], cam[2] - ultimaVista[2]) < 4) return; ultimaVista = [...cam]; for (const n in pecas) for (const l of pecas[n].lod) l.l.n = 0;
  for (const g of grupos) { const dg = Math.hypot(g.x - cam[0], g.z - cam[2]) - g.raio; if (dg > 14000) continue; for (const q of g.p) { const p = pecas[q[0]]; if (dg > p.longe) continue; const d = Math.hypot(q[1] - cam[0], q[3] - cam[2], Math.max(0, cam[1] - q[2] - 10)); if (d > p.longe) continue; p.lod[d < p.perto ? 0 : 1].l.por(q[1], q[2], q[3], q[4], q[5], q[6], q[7], q[8]); } }
  for (const n in pecas) for (const l of pecas[n].lod) if (l.l.n || l.k) { enviar(l.ib, l.l); l.k = l.l.n; }
}
function construirUnicos(cam) { let feito = false; for (const u of unicos) { const d = Math.hypot(u.x - cam[0], u.z - cam[2]); u.ver = d < u.raio; if (u.ver && !u.m && !feito) { const ib = gl.createBuffer(), l = new Lista(1); l.por(u.x, u.y, u.z, 1, u.a, .3, 0xffffffff, 0xffffffff); enviar(ib, l); u.m = subir(u.f(), ib); feito = !carregando; } } }
const rocaEsp = { milho: new Lista(), feijao: new Lista(), chave: "" };
function plantarRocas(x, z) {
  const perto = []; for (const p of MUNDO.povoados) if (Math.hypot(p.x - x, p.z - z) < p.raio * 1.5 + 210) p.rocas.forEach((q, i) => { if (q[5] < 2 && Math.hypot(q[0] - x, q[1] - z) < 200) perto.push([p.n + i, q]); }); const chave = perto.map(q => q[0]).join(); if (chave === rocaEsp.chave) return; rocaEsp.chave = chave; rocaEsp.milho.n = rocaEsp.feijao.n = 0;
  for (const [, q] of perto) { const [cx, cz, a, w, d, t] = q, r = sorteador(cx * 13 + cz * 7 | 0), c = Math.cos(a), s = Math.sin(a), nome = t ? "milho" : "feijao"; for (let v = -d / 2 + 1; v < d / 2 - .6; v += t ? .95 : .8) for (let u = -w / 2 + 1; u < w / 2 - .6; u += t ? .62 : .5) { const U = u + (r() - .5) * .2, V = v + (r() - .5) * .14, X = cx + c * U + s * V, Z = cz - s * U + c * V; rocaEsp[nome].por(X, altura(X, Z) - .03, Z, (t ? .8 : .9) + r() * .35, r() * 6.28, r(), tinta(nome, r, 0), 0xffffffff); } }
  for (const n of ["milho", "feijao"]) { enviar(especies[n].ib, rocaEsp[n]); especies[n].total = rocaEsp[n].n; }
}
