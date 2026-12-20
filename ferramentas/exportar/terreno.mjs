// Altura, marcas (estradas, ruas, pracas) e beira de agua do mapa inteiro, a 2 m por ponto, em varias linhas de execucao.
import { Worker, isMainThread, parentPort, workerData } from "node:worker_threads";
import { writeFileSync, readFileSync } from "node:fs";
import { availableParallelism } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { carregarMaquete, SAIDA } from "./comum.mjs";
const PASSO = 2, FAIXA = 64, R = 8;                          // R: metros que a distancia ate a borda alcanca
if (isMainThread) {
  const t0 = performance.now(), n = 16384 / PASSO, b = t => new SharedArrayBuffer(n * n * t), alt = b(4), mar = b(4), beira = b(4), vez = new SharedArrayBuffer(4);
  const q = Math.max(2, Math.min(8, availableParallelism() - 4));
  const r = await Promise.all(Array.from({ length: q }, () => new Promise((ok, nao) => { const w = new Worker(fileURLToPath(import.meta.url), { workerData: { n, alt, mar, beira, vez } }); w.once("message", ok); w.once("error", nao); w.once("exit", c => c && nao(new Error("saida " + c))); })));
  writeFileSync(join(SAIDA, "altura.r32"), new Uint8Array(alt)); writeFileSync(join(SAIDA, "marcas.rgba"), new Uint8Array(mar)); writeFileSync(join(SAIDA, "controle.u32"), new Uint8Array(beira));
  const h = new Float32Array(alt); let mn = 1e9, mx = -1e9, ruim = 0; for (const v of h) { if (!Number.isFinite(v)) ruim++; if (v < mn) mn = v; if (v > mx) mx = v; }
  if (ruim) throw new Error(ruim + " alturas invalidas");
  console.log(`terreno ${n} x ${n}: de ${mn.toFixed(1)} a ${mx.toFixed(1)} m, ${r.reduce((a, b) => a + b, 0)} linhas, ${q} linhas de execucao, ${((performance.now() - t0) / 1000).toFixed(1)} s`);
} else {
  const { n, alt, mar, beira, vez } = workerData, M = await carregarMaquete(), H = new Float32Array(alt), C = new Uint8Array(mar), B = new Uint32Array(beira), V = new Int32Array(vez);
  const marcas = listarMarcas(M), BL = 64, nb = M.LADO / BL, baldes = new Array(nb * nb), meio = M.MEIO; let feitas = 0;
  marcas.forEach(m => { const g = m.h + R + .5, f = v => Math.max(0, Math.min(nb - 1, Math.floor((v + meio) / BL))); for (let j = f(Math.min(m.z, m.z + m.dz) - g); j <= f(Math.max(m.z, m.z + m.dz) + g); j++) for (let i = f(Math.min(m.x, m.x + m.dx) - g); i <= f(Math.max(m.x, m.x + m.dx) + g); i++) (baldes[j * nb + i] ||= []).push(m); });
  for (let y0; (y0 = Atomics.add(V, 0, FAIXA)) < n;) for (let y = y0; y < Math.min(n, y0 + FAIXA); y++, feitas++) {
    const z = y * PASSO - meio, lj = Math.min(nb - 1, Math.floor((z + meio) / BL)) * nb;
    for (let i = 0; i < n; i++) {
      const x = i * PASSO - meio, o = y * n + i, h = M.altura(x, z), [seca, molha] = M.margemEm(x, z, h); H[o] = h; B[o] = 0x3F800000 | Math.round(seca * 255) << 7 | Math.round(molha * 255) << 15;   // expoente fixo: nunca vira NaN na placa
      const l = baldes[lj + Math.min(nb - 1, Math.floor((x + meio) / BL))]; if (!l) continue; let a = 0, b = 0, c = 0, d = 0;
      for (const m of l) {
        const px = x - m.x, pz = z - m.z; let s;
        if (m.t < 2) { let t = (px * m.dx + pz * m.dz) / m.l2; t = t < 0 ? 0 : t > 1 ? 1 : t; s = m.h - Math.hypot(px - m.dx * t, pz - m.dz * t); }
        else { const u = (px * m.dx + pz * m.dz) / m.c, w = Math.abs(pz * m.dx - px * m.dz) / m.c; s = Math.min(m.h - w, u, m.c - u); }
        if (m.t === 3) { const v = M.suave(-3.5, 1.5, s) * m.f; if (v > d) d = v; } else { const v = .5 + s / (2 * R); if (m.t === 0) { if (v > a) a = v; } else if (m.t === 1) { if (v > b) b = v; } else if (v > c) c = v; }
      }
      C[o * 4] = Math.min(1, a) * 255; C[o * 4 + 1] = Math.min(1, b) * 255; C[o * 4 + 2] = Math.min(1, c) * 255; C[o * 4 + 3] = Math.min(1, d) * 255;
    }
  }
  parentPort.postMessage(feitas);
}
// A mesma lista que cena.js monta para pintar o chao. Tipos: 0 calcamento, 1 terra, 2 laje, 3 pisado.
function listarMarcas(M) {
  const l = [], W = M.MUNDO, seg = (a, b, h, t, f = 1) => { const dx = b[0] - a[0], dz = b[1] - a[1], l2 = dx * dx + dz * dz || 1e-6; l.push({ x: a[0], z: a[1], dx, dz, l2, c: Math.sqrt(l2), h, t, f }); };
  const linha = (p, h, t) => { for (let i = 0; i + 1 < p.length; i++) seg(p[i], p[i + 1], h, t); }, cx = (x, z, a, w, c, t, f, e = 0) => { const s = Math.sin(a) * (c / 2 + e), k = Math.cos(a) * (c / 2 + e); seg([x - s, z - k], [x + s, z + k], w / 2 + e, t, f); };
  for (const e of W.estradas) { if (e.t === 0) linha(e.p, 3.2, 0); linha(e.p, [4.4, 2.5, .85][e.t], 1); }
  for (const p of W.povoados) {
    for (const r of p.ruas) if (r.c) { linha(r.p, r.l / 2, 0); linha(r.p, r.l / 2 + 1.5, 2); } else linha(r.p, r.l / 2 + .7, 1);
    const [x, z, a, w, c] = p.praca; p.t === "cidade" && p.ruas[0].c ? cx(x, z, a, w, c, 2, 1) : seg([x - Math.cos(a) * w * .25, z + Math.sin(a) * w * .25], [x + Math.cos(a) * w * .25, z - Math.sin(a) * w * .25], c * .52, 1);
    for (const q of p.pr) { const [, w2, d2] = W.modelos[q[0]]; cx(q[1], q[2], q[3], w2, d2, 3, .8, .8); } for (const q of p.rocas) cx(q[0], q[1], q[2], q[3], q[4], 3, 1);
  }
  for (const [x, z, t] of W.lugares) if (t === "grande_lume") seg([x - .1, z], [x + .1, z], 15, 2); else if (t === "acampamento") seg([x - 1, z], [x + 1, z], 7, 1); else if (t === "ruina" || t === "lume_menor") seg([x - 1, z], [x + 1, z], 9, 3, .8);
  return l;
}
