// Desenha o mapa do Ermo a partir do relevo: cor da regiao, sombra de encosta, agua, estradas e ruas. Sem nomes, que o jogo escreve.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { SAIDA, PRONTO, pngRgba } from "./comum.mjs";
const L = 2048, N = 8192, F = N / L, b = readFileSync(join(SAIDA, "altura.r32")), H = new Float32Array(b.buffer, b.byteOffset, N * N), M = readFileSync(join(SAIDA, "marcas.rgba")), R = readFileSync(join(PRONTO, "regioes.u8")), g = readFileSync(join(PRONTO, "lagos.f32")), G = new Float32Array(g.buffer, g.byteOffset, 1024 * 1024);
const mundo = JSON.parse(readFileSync(join(PRONTO, "mundo.json"), "utf8")), COR = [[196, 180, 112], [104, 128, 86], [176, 172, 160], [186, 112, 78], [204, 172, 118], [228, 210, 160], [142, 166, 104], [72, 104, 66]], MAR = [78, 112, 122], o = new Uint8Array(L * L * 4), mist = (a, c, t) => a + (c - a) * t;
const agua = new Uint8Array(L * L); for (const r of mundo.rios) for (let i = 0; i + 1 < r.length; i++) { if (r[i][4] && r[i + 1][4]) continue; const [x0, z0, , w] = r[i], [x1, z1] = r[i + 1], n = Math.ceil(Math.hypot(x1 - x0, z1 - z0) / 4) + 1; for (let k = 0; k <= n; k++) { const x = (mist(x0, x1, k / n) + 8192) / 8, z = (mist(z0, z1, k / n) + 8192) / 8, q = Math.max(.7, w / 16); for (let j = Math.floor(z - q); j <= z + q; j++) for (let i2 = Math.floor(x - q); i2 <= x + q; i2++) if (i2 >= 0 && j >= 0 && i2 < L && j < L && Math.hypot(i2 + .5 - x, j + .5 - z) < q + .4) agua[j * L + i2] = 1; } }
for (let y = 0; y < L; y++) for (let x = 0; x < L; x++) {
  const i = Math.min(N - 2, x * F + 2), j = Math.min(N - 2, y * F + 2), h = H[j * N + i], e = H[j * N + Math.min(N - 1, i + 4)] - H[j * N + Math.max(0, i - 4)], s = H[Math.min(N - 1, j + 4) * N + i] - H[Math.max(0, j - 4) * N + i], q = (y >> 1) * 1024 + (x >> 1), p = (y * L + x) * 4;
  let c = COR[R[q] & 7].slice(); const luz = Math.max(.45, Math.min(1.35, 1 - (e * .62 + s * .62) / 26)); c = c.map(v => v * luz); if (h > 430) { const t = Math.min(1, (h - 430) / 160); c = c.map(v => mist(v, 238, t * .8)); }
  if (h < 0 || G[q] > h + .1) { const t = Math.min(1, Math.max(h < 0 ? -h : G[q] - h, 0) / 22); c = MAR.map(v => v * (1.12 - .35 * t)); } else if (agua[y * L + x]) c = MAR.slice();
  else { let m0 = 0, m1 = 0; for (let b2 = 0; b2 < F; b2++) for (let a = 0; a < F; a++) { const k = (Math.min(N - 1, y * F + b2) * N + Math.min(N - 1, x * F + a)) * 4; m0 = Math.max(m0, M[k]); m1 = Math.max(m1, M[k + 1]); } if (m0 > 132) c = [246, 232, 196]; else if (m1 > 138) c = c.map((v, k) => mist(v, [222, 200, 156][k], .72)); }
  for (let k = 0; k < 3; k++) o[p + k] = Math.max(0, Math.min(255, c[k])); o[p + 3] = 255;
}
writeFileSync(join(PRONTO, "mapa.png"), pngRgba(L, L, o)); console.log("mapa " + L + " px");
