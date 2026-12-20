// Gente com esqueleto: corpo, roupas, cabelos, e as armas que vao na mao. De frente para +z; esquerda e +x.
import { writeFileSync } from "node:fs";
import { join } from "node:path";
import { carregarMaquete, SAIDA } from "./comum.mjs";
import { fazerBichos } from "./bichos.mjs";
const M = await carregarMaquete(), { MAT, TONS, FL, Malha, limita, suave } = M, mist = (a, b, t) => a + (b - a) * t;
const R = MAT.reboco, T = MAT.pano, C = MAT.casca, F = MAT.ferro, TB = MAT.tabua, PA = MAT.palha;

// nome, pai, posicao da junta em repouso
export const OSSOS = [["quadril", -1, 0, .96, 0], ["coluna", 0, 0, 1.06, 0], ["peito", 1, 0, 1.24, 0], ["cabeca", 2, 0, 1.50, .005],
  ["braco_e", 2, .185, 1.40, 0], ["antebraco_e", 4, .225, 1.12, 0], ["mao_e", 5, .235, .865, .02], ["braco_d", 2, -.185, 1.40, 0], ["antebraco_d", 7, -.225, 1.12, 0], ["mao_d", 8, -.235, .865, .02],
  ["coxa_e", 0, .10, .93, 0], ["canela_e", 10, .105, .50, .01], ["pe_e", 11, .105, .09, -.01], ["coxa_d", 0, -.10, .93, 0], ["canela_d", 13, -.105, .50, .01], ["pe_d", 14, -.105, .09, -.01],
  ["capa_a", 2, 0, 1.42, -.12], ["capa_b", 16, 0, 1.02, -.16]];
const N = Object.fromEntries(OSSOS.map((o, i) => [o[0], i]));
// de cima para baixo: ossos e as alturas em que um passa ao outro
const cadeia = (ossos, juntas, h = .055) => p => { let k = 0; while (k < juntas.length && p[1] < juntas[k] + h) k++; if (!k) return [[ossos[0], 1]]; const t = limita((juntas[k - 1] + h - p[1]) / (2 * h), 0, 1), s = t * t * (3 - 2 * t); return [[ossos[k - 1], 1 - s], [ossos[k], s]]; };
const PESO = { tronco: cadeia([N.cabeca, N.peito, N.coluna, N.quadril], [1.50, 1.22, 1.03], .05), cabeca: () => [[N.cabeca, 1]] };
for (const l of ["e", "d"]) { PESO["braco_" + l] = cadeia([N.peito, N["braco_" + l], N["antebraco_" + l], N["mao_" + l]], [1.43, 1.12, .875], .045); PESO["perna_" + l] = cadeia([N.quadril, N["coxa_" + l], N["canela_" + l], N["pe_" + l]], [.93, .50, .10], .06); }
PESO.saia = p => { const k = suave(.96, .55, p[1]) * .8, e = suave(-.10, .10, p[0]); return [[N.quadril, 1 - k], [N.coxa_e, k * e], [N.coxa_d, k * (1 - e)]]; };
PESO.capa = p => { const a = suave(1.44, 1.30, p[1]), b = suave(1.12, .80, p[1]); return [[N.peito, 1 - a], [N.capa_a, a * (1 - b)], [N.capa_b, a * b]]; };

class Figura extends Malha {
  constructor() { super(); this.os = []; this.pe = []; this.osso = PESO.tronco; }
  com(nome, f) { const a = this.osso; this.osso = PESO[nome]; f(this); this.osso = a; return this; }
  V(p, n, u, v, mat, op) { const e = mat === T ? 2.8 : 1; super.V(p, n, u * e, v * e, mat, op); const w = this.osso(p).filter(q => q[1] > .004).slice(0, 4), s = w.reduce((a, q) => a + q[1], 0); for (let i = 0; i < 4; i++) { this.os.push(w[i]?.[0] ?? 0); this.pe.push((w[i]?.[1] ?? 0) / s); } }
  fino(pts, raios, n, mat, op = {}, k = 4) {                  // tubo com aneis a mais e curva suave, para dobrar sem quinas
    const P = i => pts[limita(i, 0, pts.length - 1)], r = i => raios[limita(i, 0, raios.length - 1)], cr = (a, b, c, d, t) => b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))), q = [], s = [];
    for (let i = 0; i + 1 < pts.length; i++) for (let j = 0; j < k; j++) { const t = j / k; q.push([0, 1, 2].map(e => cr(P(i - 1)[e], P(i)[e], P(i + 1)[e], P(i + 2)[e], t))); s.push(Math.max(.002, cr(r(i - 1), r(i), r(i + 1), r(i + 2), t))); } q.push(pts.at(-1)); s.push(raios.at(-1)); return this.tubo(q, s, n, mat, op);
  }
}
// o: saia, chapeu, cabelo, barba, capa, gibao, avental, colete, manga, bota, cinto, capuz, magro, semRosto, velho, mulher
function corpo(o) {
  const m = new Figura(), n = 12, g = o.magro ? .84 : o.forte ? 1.12 : 1, ml = o.mulher ? 1 : 0, A = { s: o.camisa ?? TONS.c1 }, B = { s: o.calca ?? TONS.c2 }, K = { s: TONS.pele }, BO = { s: o.bota ?? TONS.couro };
  for (const [l, x] of [["e", 1], ["d", -1]]) {
    m.com("perna_" + l, () => {
      if (!o.saia) m.fino([[x * .088, .99, 0], [x * .10, .88, .003], [x * .104, .68, .008], [x * .105, .50, .012], [x * .105, .34, -.006], [x * .105, .15, -.008]], [.098, .100, .080, .062, .064, .050].map(r => r * g), n, T, B);
      else m.fino([[x * .10, .62, .008], [x * .105, .50, .012], [x * .105, .34, -.006], [x * .105, .12, -.008]], [.072, .058, .058, .042], n, R, K);
      const alto = o.perneira ? .46 : o.descalco ? 0 : .27; if (alto) m.fino([[x * .105, alto, .002], [x * .105, alto * .6, -.010], [x * .105, .12, -.008], [x * .105, .075, -.004]], [.074, .072, .056, .058].map(r => r * g), n, T, BO).torno(x * .105, alto - .012, .002, [[.074 * g, 0], [.080 * g, .008], [.074 * g, .022]], n, T, BO);
      if (o.descalco) m.fino([[x * .105, .30, -.006], [x * .105, .17, -.010], [x * .105, .055, -.008]], [.048, .036, .038], n, R, K, 2); const PE = o.descalco ? K : BO, MP = o.descalco ? R : T; m.fino([[x * .105, .060, -.075], [x * .105, .055, -.045], [x * .107, .058, .02], [x * .112, .046, .10], [x * .114, .036, .155]], [.030, .047, .054, .047, .020], 9, MP, { ...PE, tampa: 1 }, 2); if (!o.descalco) m.caixa(x * .108, 0, .035, .085, .020, .21, T, { s: TONS.escuro, baixo: 1 });
    });
    m.com("braco_" + l, () => {
      const manga = o.manga ?? 1, I = { s: o.gibao ? TONS.couro : A.s };
      m.fino([[x * .150, 1.425, 0], [x * .188, 1.395, 0], [x * .210, 1.26, -.004], [x * .225, 1.12, -.002], [x * .231, .99, .008], [x * .235, .885, .016]], [.044, .058, .051, .045, .042, .033].map((r, i) => r * (i < 2 ? 1 : g)), n, manga ? T : R, manga ? I : K);
      if (manga) m.torno(x * .235, .875, .017, [[.036, 0], [.044, .010], [.042, .035], [.038, .045]], 10, T, o.gibao ? BO : A); else m.torno(x * .205, 1.24, -.003, [[.057, 0], [.063, .06], [.061, .15], [.046, .19]], n, T, A);
      m.fino([[x * .234, .905, .015], [x * .236, .860, .019], [x * .237, .830, .022]], [.028, .025, .030], 9, R, K, 2).bola(x * .238, .822, .022, .035, R, K, 9, 1.22); for (let i = 0; i < 4; i++) { const z = .050 - i * .019; m.tubo([[x * .240, .800, z], [x * .244, .770, z + .002], [x * .232, .745 + i * .003, z + .004], [x * .214, .738 + i * .003, z + .004]], [.0105, .0105, .0095, .007], 5, R, { ...K, tampa: 1 }); } m.tubo([[x * .222, .840, .050], [x * .205, .812, .068], [x * .198, .785, .066]], [.013, .012, .008], 5, R, { ...K, tampa: 1 });
    });
  }
  m.com("tronco", () => {
    const G = o.gibao ? { s: TONS.couro } : A, b = ml ? .018 : 0;
    m.fino([[0, .90, 0], [0, .98, 0], [0, 1.08, .003], [0, 1.20, .004 + b], [0, 1.32, .004 + b], [0, 1.40, -.002], [0, 1.455, -.004], [0, 1.49, -.002]], [.158, .160 - b * .3, .142 - b * .8, .162, .176 - b, .160 - b, .098, .060].map((r, i) => r * (i < 5 ? g : 1)), 18, T, { ...G, fundo: .70 });
    if (!o.saia) m.fino([[0, .86, 0], [0, .92, 0], [0, 1.0, 0]], [.150 * g, .160 * g, .152 * g], 18, T, { ...B, fundo: .72 }, 2);
    m.torno(0, .985, 0, [[.166 * g, 0], [.171 * g, .004], [.171 * g, .040], [.166 * g, .044]], 18, T, { s: TONS.couro }); m.caixa(0, .988, .168 * g * .98, .05, .038, .012, F, { s: TONS.latao });
    if (o.gibao) { for (const x of [-1, 1]) m.fino([[x * .045, 1.44, .075], [x * .052, 1.30, .128], [x * .055, 1.12, .112], [x * .070, .93, .122]], [.012, .013, .013, .012], 5, T, { s: TONS.areia }, 3); m.torno(0, .86, 0, [[.178 * g, 0], [.172 * g, .06], [.160 * g, .13]], 18, T, G); }
    if (o.colete) m.torno(0, 1.02, 0, [[.166 * g, 0], [.160 * g, .06], [.178 * g, .18], [.188 * g, .30], [.170, .385]], 18, T, { s: o.colete, arco: 5.2, fase: 1.57 + 2.6 });
    if (o.avental) { const p = []; for (let i = 0; i <= 8; i++) p.push(1.34 - i * .105); for (let i = 0; i < 8; i++) { const l = [0, 1].map(k => .10 + .05 * Math.min(1, (i + k) / 3)), z = [0, 1].map(k => .142 + .012 * Math.min(1, (i + k) / 4)); m.osso = i > 3 ? PESO.saia : PESO.tronco; m.plano([[-l[1], p[i + 1], z[1]], [l[1], p[i + 1], z[1]], [l[0], p[i], z[0]], [-l[0], p[i], z[0]]], T, { s: o.avental }); } m.osso = PESO.tronco; }
    if (o.alforje) m.fino([[-.15, 1.44, .02], [-.06, 1.30, .135], [.08, 1.14, .128], [.175, .99, .03], [.10, 1.12, -.118], [-.05, 1.32, -.125], [-.15, 1.44, -.02]], [.013, .013, .013, .013, .013, .013, .013], 5, T, { s: TONS.couro }, 3).caixa(.205, .80, 0, .075, .17, .19, T, { s: TONS.couro, baixo: 1 });
    m.fino([[0, 1.45, -.004], [0, 1.50, .002], [0, 1.555, .008]], [.056, .052, .052], 12, R, K, 2); if (o.lencoPescoco) m.torno(0, 1.455, 0, [[.085, -.02], [.092, .01], [.070, .045]], 14, T, { s: o.lencoPescoco });
  });
  if (o.saia) m.com("saia", () => m.torno(0, 0, 0, [[.335, .13], [.332, .15], [.300, .34], [.262, .56], [.215, .78], [.172, .95], [.158, 1.03]], 22, T, B));
  m.com("cabeca", () => {
    const y = 1.655, z = .018; m.torno(0, y, z, [[0, -.128], [.030, -.126], [.056, -.108], [.074, -.070], [.085, -.020], [.090, .030], [.088, .070], [.072, .108], [.040, .130], [0, .136]], 16, R, K); if (!o.semRosto) {
      m.fino([[0, y + .020, z + .082], [0, y - .006, z + .096], [0, y - .022, z + .104], [0, y - .030, z + .092]], [.009, .012, .016, .008], 6, R, { ...K, tampa: 1 }, 2);
      for (const q of [-1, 1]) { m.bola(q * .034, y + .010, z + .0725, .0140, R, { s: TONS.creme }, 8).bola(q * .034, y + .0095, z + .0815, .0072, R, { s: TONS.escuro }, 7).bola(q * .034, y + .0185, z + .0705, .0168, R, K, 8, .78).bola(q * .034, y + .0005, z + .0695, .0150, R, K, 8, .60); m.tubo([[q * .016, y + .036, z + .086], [q * .034, y + .042, z + .084], [q * .054, y + .035, z + .072]], [.004, .0055, .003], 4, R, { s: o.velho ? TONS.cinza : TONS.escuro }); m.tubo([[q * .087, y + .025, z - .004], [q * .097, y + .012, z - .012], [q * .089, y - .022, z - .002]], [.012, .015, .009], 6, R, { ...K, tampa: 1 }); }
      m.tubo([[-.026, y - .062, z + .073], [0, y - .060, z + .082], [.026, y - .062, z + .073]], [.003, .0058, .003], 5, R, { s: TONS.vermelho });
    }
    const H = { s: o.velho ? TONS.cinza : o.corCabelo ?? TONS.escuro };
    if (o.cabelo) { m.torno(0, y + .006, z - .012, [[.092, -.030], [.099, .010], [.098, .060], [.082, .108], [.048, .136], [0, .144]], 16, C, { ...H, arco: 4.5, fase: 1.57 + 4.03 + 1.12 }); m.torno(0, y + .052, z - .004, [[.093, 0], [.088, .045], [.060, .085], [0, .100]], 16, C, H); if (o.cabelo === "comprido") m.fino([[0, y + .05, z - .085], [0, y - .06, z - .105], [0, y - .20, z - .125], [0, y - .31, z - .115]], [.070, .085, .070, .022], 10, C, H, 3); if (o.cabelo === "coque") m.bola(0, y + .065, z - .115, .050, C, H, 9); if (o.cabelo === "trancas") for (const q of [-1, 1]) m.fino([[q * .080, y - .01, z - .035], [q * .100, y - .12, z - .010], [q * .105, y - .24, z + .030]], [.026, .022, .010], 7, C, H, 4); if (o.cabelo === "crespo") for (let i = 0; i < 46; i++) { const h = mist(-.1, 1, i / 45), a = i * 2.4, r = Math.sqrt(1 - h * h); if (Math.sin(a) * r > .55 && h < .62) continue; m.bola(Math.cos(a) * r * .098, y + .035 + h * .098, z - .014 + Math.sin(a) * r * .098, .034, C, H, 6); } }
    if (o.barba) m.fino([[0, y - .040, z + .052], [0, y - .085, z + .062], [0, y - .140, z + .070], [0, y - (o.barba > 1 ? .25 : .17), z + .066]], [.070, .062, .040, .008], 10, C, H, 3).tubo([[-.034, y - .048, z + .072], [0, y - .040, z + .088], [.034, y - .048, z + .072]], [.006, .010, .006], 5, C, H);
    if (o.chapeu === "palha") m.torno(0, y + .052, z - .004, [[.100, -.004], [.235, -.012], [.262, .012], [.240, .010], [.104, .024], [.100, .085], [.082, .128], [0, .136]], 22, PA, { esc: .5 }).torno(0, y + .070, z - .004, [[.1045, 0], [.1045, .024]], 22, T, { s: TONS.c2 });
    if (o.chapeu === "couro") m.torno(0, y + .050, z - .004, [[.098, -.004], [.175, .004], [.196, .040], [.182, .036], [.102, .022], [.099, .078], [.072, .112], [0, .118]], 22, T, { s: TONS.couro }).fino([[-.094, y + .05, z + .01], [-.066, y - .07, z + .045], [0, y - .134, z + .05], [.066, y - .07, z + .045], [.094, y + .05, z + .01]], [.004, .004, .004, .004, .004], 4, T, { s: TONS.couro }, 4);
    if (o.chapeu === "feltro") m.torno(0, y + .050, z - .004, [[.100, -.004], [.215, -.018], [.222, -.010], [.104, .014], [.101, .10], [.080, .135], [0, .118]], 22, T, { s: TONS.c2 });
    if (o.lenco) m.torno(0, y - .002, z - .010, [[.098, -.045], [.104, .010], [.102, .065], [.084, .114], [.046, .141], [0, .148]], 16, T, { s: o.lenco, arco: 4.3, fase: 1.57 + 4.13 + 1.02 }).torno(0, y + .052, z - .004, [[.097, 0], [.091, .048], [.062, .090], [0, .104]], 16, T, { s: o.lenco });
    if (o.capuz) { const E2 = { s: o.capuz }; m.torno(0, y - .010, z - .022, [[.150, -.170], [.128, -.120], [.118, -.050], [.122, .020], [.118, .080], [.095, .130], [.050, .160], [0, .168]], 18, T, { ...E2, arco: 4.5, fase: 1.57 + 4.03 + 1.12 }).torno(0, y + .085, z - .002, [[.112, 0], [.092, .042], [.050, .072], [0, .080]], 18, T, E2); }
    if (o.semRosto) m.torno(0, y - .004, z + .004, [[.070, -.10], [.090, -.02], [.090, .05], [.07, .10]], 14, T, { s: TONS.escuro, arco: 2.2, fase: 1.57 + 1.1 });
  });
  if (o.capa) m.com("capa", () => {
    const L = 14, Y = 14, f = (u, v) => { const a = (u - .5) * 2.7, w = mist(.205, .34, v ** .8), on = .020 * Math.sin(u * 22) * v; return [Math.sin(a) * w * 1.10, 1.462 - .045 * Math.abs(Math.sin(a)) - v * (o.capaCurta ? .62 : 1.12), -Math.cos(a) * (w * .90 + on) - .012]; }, pt = [], nm = [];
    for (let j = 0; j <= Y; j++) for (let i = 0; i <= L; i++) { pt.push(f(i / L, j / Y)); const e = .01, d = (a, b) => [0, 1, 2].map(k => a[k] - b[k]), du = d(f(i / L + e, j / Y), f(i / L - e, j / Y)), dv = d(f(i / L, j / Y + e), f(i / L, Math.max(0, j / Y - e))), c = [dv[1] * du[2] - dv[2] * du[1], dv[2] * du[0] - dv[0] * du[2], dv[0] * du[1] - dv[1] * du[0]], q = Math.hypot(...c) || 1; nm.push(c.map(v => v / q)); }
    for (let j = 0; j < Y; j++) for (let i = 0; i < L; i++) { const a = j * (L + 1) + i, k = [a, a + 1, a + L + 2, a + L + 1]; for (const [t, sg] of [[[0, 1, 2, 0, 2, 3], 1], [[0, 2, 1, 0, 3, 2], -1]]) for (const d of t) { const p = k[d]; m.V(pt[p], nm[p].map(v => v * sg), p % (L + 1) / L * 1.4, (p / (L + 1) | 0) / Y * 1.4, T, { s: o.capa, ao: sg > 0 ? 1 : .6 }); } }
    m.osso = PESO.tronco; m.torno(0, 1.415, -.004, [[.215, -.06], [.205, .005], [.140, .050], [.088, .085], [.092, .105]], 18, T, { s: o.capa });
  });
  return m;
}
const t = TONS, MODELOS = {
  vaqueiro: { gibao: 1, chapeu: "couro", perneira: 1, camisa: t.creme, cabelo: "curto", alforje: 1 }, vaqueira: { mulher: 1, gibao: 1, chapeu: "couro", perneira: 1, camisa: t.creme, cabelo: "trancas", alforje: 1 },
  mateiro: { chapeu: "palha", capa: t.verde, capaCurta: 1, alforje: 1, cabelo: "curto" }, mateira: { mulher: 1, chapeu: "palha", capa: t.verde, capaCurta: 1, alforje: 1, cabelo: "comprido" },
  acendedor: { capuz: t.azul, capa: t.azul, avental: t.couro, camisa: t.azul, calca: t.couro }, acendedora: { mulher: 1, capuz: t.azul, capa: t.azul, avental: t.couro, camisa: t.azul, calca: t.couro },
  morador1: { chapeu: "palha", cabelo: "curto", manga: 0 }, morador2: { cabelo: "crespo", colete: t.couro }, morador3: { velho: 1, barba: 2, cabelo: "curto", chapeu: "feltro" }, morador4: { forte: 1, barba: 1, cabelo: "curto", avental: t.couro, manga: 0 },
  moradora1: { mulher: 1, saia: 1, lenco: t.creme, manga: 0 }, moradora2: { mulher: 1, saia: 1, cabelo: "coque", avental: t.creme }, moradora3: { mulher: 1, saia: 1, velho: 1, cabelo: "coque", lencoPescoco: t.c2 }, moradora4: { mulher: 1, saia: 1, cabelo: "crespo", manga: 0 },
  noviça: { mulher: 1, saia: 1, capuz: t.azul, camisa: t.azul, calca: t.azul }, irmao: { capuz: t.azul, capa: t.azul, saia: 1, barba: 2, velho: 1, camisa: t.azul, calca: t.azul }, custodia: { mulher: 1, capuz: t.escuro, capa: t.escuro, camisa: t.cinza, calca: t.escuro },
  sem_nome: { semRosto: 1, magro: 1, capuz: t.cinza, capa: t.cinza, capaCurta: 1, camisa: t.cinza, calca: t.cinza, descalco: 1 }, bandoleiro: { chapeu: "couro", barba: 1, cabelo: "curto", lencoPescoco: t.vermelho, colete: t.couro }, bandoleira: { mulher: 1, chapeu: "couro", cabelo: "comprido", lencoPescoco: t.vermelho, colete: t.couro } };
// armas e objetos de mao: a pega na origem, a ponta para +y
const ARMAS = {
  facao(m) { m.viga([0, -.07, 0], [0, .06, 0], .032, TB, { s: t.madeira, w: .026 }).caixa(0, .058, 0, .016, .018, .075, F, { s: t.latao }); const e = [[.07, -.018, .024], [.30, -.020, .030], [.50, -.016, .042], [.60, .004, .036], [.66, .030, .032]]; for (let i = 0; i + 1 < e.length; i++) { const [a, b, c] = e[i], [d, f, g] = e[i + 1]; for (const s of [-1, 1]) { const q = [[s * .004, a, b], [0, a, c], [0, d, g], [s * .003, d, f]]; m.plano(s > 0 ? q : [...q].reverse(), F, { s: t.cinza }); } m.plano([[-.004, a, b], [.004, a, b], [.003, d, f], [-.003, d, f]], F, { s: t.cinza }); } },
  lanca(m) { m.fino([[0, -.95, 0], [0, .2, .004], [0, 1.25, 0]], [.015, .0165, .013], 8, TB, { s: t.madeira }); m.torno(0, 1.22, 0, [[.016, 0], [.022, .02], [.018, .08], [.012, .11]], 8, F, { s: t.latao }); m.torno(0, 1.32, 0, [[.010, 0], [.026, .07], [.016, .18], [0, .27]], 4, F, { s: t.cinza, duro: 1 }); for (let i = 0; i < 5; i++) m.tubo([[Math.cos(i) * .014, 1.20, Math.sin(i) * .014], [Math.cos(i) * .03, 1.10, Math.sin(i) * .03]], [.005, .002], 4, T, { s: t.vermelho }); },
  arco(m) { m.fino([[0, -.74, -.22], [0, -.60, -.10], [0, -.30, .012], [0, 0, .03], [0, .30, .012], [0, .60, -.10], [0, .74, -.22]], [.007, .011, .015, .017, .015, .011, .007], 7, TB, { s: t.madeira }, 5).tubo([[0, -.735, -.215], [0, 0, -.215], [0, .735, -.215]], [.0022, .0022, .0022], 3, T, { s: t.creme }).torno(0, -.07, .03, [[.019, 0], [.021, .01], [.021, .13], [.019, .14]], 8, T, { s: t.couro }); },
  vara(m) { m.fino([[0, -.80, 0], [0, 0, .006], [0, .86, 0]], [.015, .017, .014], 8, TB, { s: t.madeira }); m.torno(0, .84, 0, [[.018, 0], [.024, .02], [.02, .06]], 8, F, { s: t.latao }).viga([0, .88, 0], [0, .97, .05], .014, F).viga([0, .97, .05], [0, .97, .10], .014, F); m.torno(0, .90, 0, [[.012, 0], [.020, .03], [.012, .08], [0, .12]], 7, F, { f: FL.fogo, duro: 1 }); },
  faca(m) { m.viga([0, -.055, 0], [0, .045, 0], .026, TB, { s: t.madeira, w: .022 }).caixa(0, .044, 0, .014, .012, .045, F, { s: t.latao }); for (const s of [-1, 1]) { const q = [[s * .003, .055, -.012], [0, .055, .016], [0, .20, .018], [0, .28, -.004]]; m.plano(s > 0 ? q : q.reverse(), F, { s: t.cinza }); } },
  flecha(m) { m.tubo([[0, 0, 0], [0, .70, 0]], [.005, .005], 5, TB, { s: t.madeira }).torno(0, .70, 0, [[.005, 0], [.014, .012], [0, .06]], 4, F, { s: t.cinza, duro: 1 }); for (let i = 0; i < 3; i++) { const a = i * 2.094, c = Math.cos(a), s = Math.sin(a); for (const r of [1, -1]) { const q = [[c * .004, .02, s * .004], [c * .03, .015, s * .03], [c * .03, .10, s * .03], [c * .004, .14, s * .004]]; m.plano(r > 0 ? q : q.reverse(), T, { s: t.creme }); } } },
  escudo(m) { m.torno(0, 0, 0, [[0, .050], [.12, .044], [.25, .020], [.285, .004], [.285, -.008], [.24, .004], [0, .028]], 20, T, { s: t.couro }).torno(0, 0, 0, [[.278, .006], [.292, .010], [.292, -.010], [.278, -.010]], 20, F, { s: t.latao }).torno(0, .046, 0, [[.05, 0], [.045, .02], [0, .032]], 10, F, { s: t.latao }); },
  candeia(m) { m.torno(0, -.30, 0, [[0, 0], [.052, 0], [.056, .012], [.050, .030]], 10, F, { s: t.latao }).torno(0, -.272, 0, [[.030, 0], [.036, .03], [.028, .075], [.010, .105]], 8, F, { f: FL.fogo }).torno(0, -.155, 0, [[.050, 0], [.054, .010], [.030, .045], [.012, .06], [0, .062]], 10, F, { s: t.latao }); for (let i = 0; i < 4; i++) { const a = i * 1.5708 + .78; m.viga([Math.cos(a) * .048, -.275, Math.sin(a) * .048], [Math.cos(a) * .048, -.15, Math.sin(a) * .048], .006, F, { s: t.latao }); } m.tubo([[-.045, -.15, 0], [-.04, -.05, 0], [0, -.008, 0], [.04, -.05, 0], [.045, -.15, 0]], [.004, .004, .004, .004, .004], 5, F, {}); },
  cabaca(m) { m.torno(0, -.14, 0, [[0, 0], [.05, .01], [.066, .05], [.05, .095], [.026, .12], [.032, .15], [.018, .185], [.014, .20]], 12, T, { s: t.areia }).torno(0, .055, 0, [[.013, 0], [.014, .02], [0, .025]], 7, TB, { s: t.madeira }); },
};
const partes = [], ind = {}; let fim = 0; const guarda = v => { const b = Buffer.from(v.buffer, v.byteOffset, v.byteLength), o = fim; partes.push(b); fim += b.length; return [o, b.length]; };
function grava(nome, m) {
  const n = m.p.length / 3, vistos = new Map(), ordem = [], ix = new Int32Array(n);
  for (let i = 0; i < n; i++) { const k = [0, 1, 2].map(q => Math.round(m.p[i * 3 + q] * 5000)).join() + "|" + [0, 1, 2, 3].map(q => Math.round(m.n[i * 4 + q] * 100) + "," + m.m[i * 4 + q]).join() + "|" + Math.round(m.uv[i * 2] * 2000) + "," + Math.round(m.uv[i * 2 + 1] * 2000); let j = vistos.get(k); if (j === undefined) { vistos.set(k, j = ordem.length); ordem.push(i); } ix[i] = j; }
  for (let i = 0; i < n; i += 3) [ix[i + 1], ix[i + 2]] = [ix[i + 2], ix[i + 1]]; const q = ordem.length, pega = (a, w, T2) => { const r = new T2(q * w); ordem.forEach((i, j) => { for (let k = 0; k < w; k++) r[j * w + k] = a[i * w + k]; }); return r; };
  const p = pega(m.p, 3, Float32Array), n4 = pega(m.n, 4, Float32Array), no = new Float32Array(q * 3), ao = new Float32Array(q * 4).fill(1); for (let i = 0; i < q; i++) { for (let k = 0; k < 3; k++) no[i * 3 + k] = n4[i * 4 + k]; ao[i * 4 + 3] = n4[i * 4 + 3]; } for (const v of p) if (!Number.isFinite(v)) throw new Error("vertice invalido em " + nome); for (const v of no) if (!Number.isFinite(v)) throw new Error("normal invalida em " + nome);
  ind[nome] = { v: q, f: n / 3, p: guarda(p), n: guarda(no), uv: guarda(pega(m.uv, 2, Float32Array)), c: guarda(pega(m.m, 4, Uint8Array)), ao: guarda(ao), i: guarda(ix) }; if (m.os) { ind[nome].os = guarda(pega(m.os, 4, Int32Array)); ind[nome].pe = guarda(pega(m.pe, 4, Float32Array)); }
}
for (const k in MODELOS) grava(k.replace("ç", "c"), corpo(MODELOS[k])); for (const k in ARMAS) { const m = new Figura(); ARMAS[k](m); delete m.os; grava("mao_" + k, m); }
const bichos = {}; fazerBichos({ TONS, MAT, FL, Figura, grava, PESO, GENTE: OSSOS, guardaOssos: (n, ossos, mais) => { bichos[n] = { ossos, ...mais }; } });
writeFileSync(join(SAIDA, "figuras.bin"), Buffer.concat(partes)); writeFileSync(join(SAIDA, "figuras.json"), JSON.stringify({ ossos: OSSOS, bichos, malhas: ind }));
const g = Object.entries(ind).filter(e => e[1].os).map(e => e[1].f); console.log(`${g.length} corpos (${Math.min(...g)} a ${Math.max(...g)} faces) e ${Object.keys(ARMAS).length} objetos de mao`);
