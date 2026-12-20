// Modelos (casas, objetos, plantas, pontes), agua e a posicao de tudo no mundo, ja no formato que o Godot le.
import { writeFileSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { carregarMaquete, SAIDA, PRONTO } from "./comum.mjs";
const t0 = performance.now(), M = await carregarMaquete({ ruido: new Uint8Array(readFileSync(join(SAIDA, "ruido.bin"))) }), W = M.MUNDO;
const marca = t => console.log(((performance.now() - t0) / 1000).toFixed(1).padStart(5) + " s  " + t);

// ------------------------------------------------------------ malhas: vertices sem repeticao e faces no sentido do Godot
const partes = [], indiceM = {}; let fim = 0;
const guardar = v => { const b = Buffer.from(v.buffer, v.byteOffset, v.byteLength), o = fim; partes.push(b); fim += b.length; return [o, b.length]; };
function malha(nome, m) {
  const n = m.p.length / 3; if (!n) return; const vistos = new Map(), ordem = [], ind = new Int32Array(n);
  for (let i = 0; i < n; i++) { const k = [m.p[i * 3], m.p[i * 3 + 1], m.p[i * 3 + 2]].map(v => Math.round(v * 2000)).join() + "|" + [0, 1, 2, 3].map(q => Math.round(m.n[i * 4 + q] * 120) + "," + m.m[i * 4 + q]).join() + "|" + Math.round(m.uv[i * 2] * 4000) + "," + Math.round(m.uv[i * 2 + 1] * 4000); let j = vistos.get(k); if (j === undefined) { vistos.set(k, j = ordem.length); ordem.push(i); } ind[i] = j; }
  for (let i = 0; i < n; i += 3) { const t = ind[i + 1]; ind[i + 1] = ind[i + 2]; ind[i + 2] = t; }
  const q = ordem.length, p = new Float32Array(q * 3), nn = new Float32Array(q * 3), uv = new Float32Array(q * 2), c = new Uint8Array(q * 4), ao = new Float32Array(q * 4), mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  ordem.forEach((i, j) => { for (let k = 0; k < 3; k++) { const v = m.p[i * 3 + k]; p[j * 3 + k] = v; nn[j * 3 + k] = m.n[i * 4 + k]; if (v < mn[k]) mn[k] = v; if (v > mx[k]) mx[k] = v; } uv[j * 2] = m.uv[i * 2]; uv[j * 2 + 1] = m.uv[i * 2 + 1]; for (let k = 0; k < 4; k++) c[j * 4 + k] = m.m[i * 4 + k]; ao[j * 4] = ao[j * 4 + 1] = ao[j * 4 + 2] = 1; ao[j * 4 + 3] = m.n[i * 4 + 3]; });
  for (const v of p) if (!Number.isFinite(v)) throw new Error("vertice invalido em " + nome);
  indiceM[nome] = { v: q, f: n / 3, p: guardar(p), n: guardar(nn), uv: guardar(uv), c: guardar(c), ao: guardar(ao), i: guardar(ind), mn, mx };
}
const tipos = {};
for (const [nome, w, d] of W.modelos) { const f = M.CONSTRUIR[nome] || M.CONSTRUIR[nome.replace(/\d+$/, "")]; [true, false].forEach((q, l) => malha(nome + "_" + l, f(w, d, q))); tipos[nome] = { casa: true, w, d, perto: w > 18 ? 190 : 105, longe: 6500 }; }
for (const nome in M.OBJETOS) { if (nome.startsWith("gente")) continue; const a = M.ALCANCE[nome] || [34, 190]; [true, false].forEach((q, l) => { const m = new M.Malha(); M.OBJETOS[nome](m, q); malha(nome + "_" + l, m); }); tipos[nome] = { w: 0, d: 0, perto: a[0], longe: a[1] }; }
const planta = (nome, lods) => { const rec = nome === "ipeRoxo" ? "ipe" : nome; for (let q = 0; q < lods; q++) { const P = new M.Planta(); M.ARVORES[rec](P, M.sorteador(7 + rec.length * 31), q); malha(nome + "_tronco_" + q, P.tronco); malha(nome + "_copa_" + q, P.copa); } tipos[nome] = { planta: true }; };
for (const n of M.TODAS) planta(n, 2); for (const n of M.BAIXAS) planta(n, 2); for (const n of ["capim", "milho", "feijao"]) planta(n, 1);
marca(Object.keys(indiceM).length + " malhas");

// ------------------------------------------------------------ posicoes, separadas em blocos
M.prepararMarcas(); M.instalar();
const blocos = {}, LB = 256, linear = u => [u & 255, u >> 8 & 255, u >> 16 & 255].map(v => (v / 255) ** 2.2);
const chave = (x, z) => Math.floor(x / LB) + "," + Math.floor(z / LB);
function por(grade, nome, x, y, z, e, a, s, c1, c2) { const b = (grade[chave(x, z)] ||= {}), c = Math.cos(a) * e, n = Math.sin(a) * e; (b[nome] ||= []).push(c, 0, n, x, 0, e, 0, y, -n, 0, c, z, ...linear(c1), 1, ...linear(c2), s); }
let nPecas = 0; const gente = [];
for (const g of M.grupos) for (const [nome, x, y, z, e, a, s, c1, c2] of g.p) { if (nome.startsWith("gente")) { gente.push([+nome.slice(5), ...[x, y, z, a].map(v => +v.toFixed(2)), c1 >>> 0, c2 >>> 0]); continue; } por(blocos, nome, x, y, z, e, a, s, c1, c2); nPecas++; }
const matas = {}, plantas = {}; let nArv = 0;
const semear = (nome, f, u, n) => { for (let i = 0; i < n; i++) { const o = i * 8; por(matas, nome, f[o], f[o + 1], f[o + 2], f[o + 3], f[o + 4], f[o + 5], u[o + 6], u[o + 7]); nArv++; plantas[nome] = (plantas[nome] || 0) + 1; } };
for (let tz = -64; tz < 64; tz++) for (let tx = -64; tx < 64; tx++) { const s = M.brotar(M.MATAS, tx, tz, 128, 1, true); for (const n in s) semear(n, s[n].f, s[n].u, s[n].n); }
for (const l of M.quintais.values()) for (const [nome, x, y, z, e, a, s, c1, c2] of l) { por(matas, nome, x, y, z, e, a, s, c1, c2); nArv++; plantas[nome] = (plantas[nome] || 0) + 1; }
marca(`${nPecas} casas e objetos, ${nArv} arvores e pedras`);
const gravar = (arq, grade) => { const ind = {}, l = []; let o = 0; for (const k in grade) { ind[k] = {}; for (const n in grade[k]) { const v = grade[k][n], q = v.length / 20, cel = i => (Math.floor(v[i * 20 + 11] / 64) & 3) * 4 + (Math.floor(v[i * 20 + 3] / 64) & 3), ordem = Array.from({ length: q }, (_, i) => i).sort((a, b) => cel(a) - cel(b) || a - b), f = new Float32Array(v.length), conta = new Array(16).fill(0); ordem.forEach((i, j) => { for (let c = 0; c < 20; c++) f[j * 20 + c] = v[i * 20 + c]; conta[cel(i)]++; }); ind[k][n] = [o / 4, q, conta]; l.push(Buffer.from(f.buffer)); o += f.byteLength; } } writeFileSync(join(PRONTO, arq + ".bin"), Buffer.concat(l)); writeFileSync(join(PRONTO, arq + ".json"), JSON.stringify(ind)); return o; };
const tam = [gravar("pecas", blocos), gravar("matas", matas)];

// ------------------------------------------------------------ pontes e passarelas, uma malha cada
const pontes = M.unicos.map((u, i) => { malha("ponte" + i, u.f()); return [i, ...[u.x, u.y, u.z, u.a].map(v => +v.toFixed(3))]; });
writeFileSync(join(SAIDA, "malhas.bin"), Buffer.concat(partes)); writeFileSync(join(SAIDA, "malhas.json"), JSON.stringify({ malhas: indiceM, tipos }));

// ------------------------------------------------------------ agua: posicao e correnteza
const { N, MEIO, lago, limita } = M, CEL = M.LADO / N, agua = { lagos: [], rios: [] }, niv = (i, j) => Math.max(lago[j * N + i], lago[j * N + i + 1], lago[(j + 1) * N + i], lago[(j + 1) * N + i + 1]);
for (let j = 0; j < N - 1; j++) for (let i = 0; i < N - 1; i++) { const v = niv(i, j); if (v < -900) continue; let f = i; while (f + 1 < N - 1 && niv(f + 1, j) === v) f++; const a = (i + .5) * CEL - MEIO, b = (f + 1.5) * CEL - MEIO, c = (j + .5) * CEL - MEIO, d = c + CEL; for (const [x, z] of [[a, c], [b, d], [a, d], [a, c], [b, c], [b, d]]) agua.lagos.push(x, v, z, 0, 0, 0); i = f; }
for (const p of W.rios) { const B = p.map((a, i) => { const u = p[Math.max(i - 1, 0)], v = p[Math.min(i + 1, p.length - 1)], g = Math.hypot(v[0] - u[0], v[1] - u[1]) || 1, dx = (v[0] - u[0]) / g, dz = (v[1] - u[1]) / g, w = a[3] / 2 + 1.3, vel = limita(.35 + (u[2] - v[2]) / g * 9, .3, 2); return [[a[0] - dz * w, a[2], a[1] + dx * w, dx, dz, vel], [a[0] + dz * w, a[2], a[1] - dx * w, dx, dz, vel]]; }); for (let i = 0; i + 1 < p.length; i++) if (!(p[i][4] && p[i + 1][4])) { const [a, b] = B[i], [c, d] = B[i + 1]; agua.rios.push(...a, ...b, ...d, ...a, ...d, ...c); } }
for (const k in agua) writeFileSync(join(SAIDA, k + ".f32"), Buffer.from(new Float32Array(agua[k]).buffer));
const r0 = Buffer.alloc(N * N * 4), r1 = Buffer.alloc(N * N * 4); for (let i = 0; i < N * N; i++) { const r = M.reg[i]; (r < 4 ? r0 : r1)[i * 4 + (r & 3)] = 255; } writeFileSync(join(SAIDA, "regiao0.rgba"), r0); writeFileSync(join(SAIDA, "regiao1.rgba"), r1); writeFileSync(join(PRONTO, "lagos.f32"), Buffer.from(lago.buffer)); writeFileSync(join(PRONTO, "regioes.u8"), Buffer.from(M.reg.buffer));

// ------------------------------------------------------------ dados que o jogo consulta
const { relevo, lagoas, modelos, ...resto } = W; resto.povoados = resto.povoados.map(({ ob, ...p }) => p);
writeFileSync(join(PRONTO, "mundo.json"), JSON.stringify({ ...resto, pontesMalha: pontes, modelos, luzes: M.luzes.map(l => l.map(v => +v.toFixed(2))), gente, andantes: M.andantes.map(a => [a.x, a.z, a.a, a.e, a.s, a.l, a.v, a.g, a.c1 >>> 0, a.c2 >>> 0].map(v => +(+v).toFixed(3))) }));
writeFileSync(join(PRONTO, "visual.json"), JSON.stringify({ materiais: M.RECEITAS.map(r => r[0]), escala: M.ESCALA, folhas: M.FOLHAS, tons: M.COR_TOM, chaoA: M.CHAO_A, chaoB: M.CHAO_B, matA: M.MAT_A, matB: M.MAT_B, pedra: M.PEDRA, copa: M.COPA, cobertura: M.COB, tipos, capim: M.CAPIM }));
// cores e tabelas que os sombreadores usam como constantes
const v3 = h => `vec3(${M.lin(h).map(v => v.toFixed(4)).join(", ")})`, lista = (t, n, v) => `const ${t} ${n}[${v.length}] = { ${v.join(", ")} };\n`, chaoT = ["grama", "capimSeco", "terra", "areia", "folhedo"], num = v => Number(v).toFixed(3);
let inc = "// gerado por ferramentas/exportar/pecas.mjs\n"; for (const [i, r] of M.RECEITAS.entries()) inc += `const float M_${r[0].toUpperCase()} = ${i}.0;\nconst float E_${r[0].toUpperCase()} = ${num(r[1])};\n`; for (const [i, f] of M.FOLHAS.entries()) inc += `const int F_${f.toUpperCase()} = ${i};\n`;
inc += lista("vec3", "CHAO_A", M.CHAO_A.map(v3)) + lista("vec3", "CHAO_B", M.CHAO_B.map(v3)) + lista("vec3", "PEDRA", M.PEDRA.map(v3)) + lista("vec3", "COPA", M.COPA.map(v3)) + lista("float", "COBERTURA", M.COB.map(num)) + lista("int", "MAT_A", M.MAT_A.map(m => chaoT.indexOf(m))) + lista("int", "MAT_B", M.MAT_B.map(m => chaoT.indexOf(m))) + lista("float", "CAMADA", chaoT.map(m => num(M.MAT[m]))) + lista("float", "ESCALA", chaoT.map(m => num(M.ESCALA[M.MAT[m]]))) + lista("vec3", "TOM", M.COR_TOM.map(v3)) + lista("float", "CAPIM", M.CAPIM.map(c => num(c / 2900)));
writeFileSync(join(PRONTO, "..", "paleta.gdshaderinc"), inc);
marca(`${pontes.length} pontes, ${agua.lagos.length / 36} trechos de lago, ${agua.rios.length / 36} de rio, ${M.luzes.length} luzes, ${gente.length + M.andantes.length} moradores; ${(tam[0] / 1e6).toFixed(0)} + ${(tam[1] / 1e6).toFixed(0)} MB`); console.log(JSON.stringify(plantas));
