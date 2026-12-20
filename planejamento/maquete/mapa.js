"use strict";
/* Mapa ilustrado, desenhado em canvas a partir do mundo.js. Aproxima ate ver as ruas e as casas. */
const PAPEL = { claro: "#f2e6c8", tinta: "#3a2a1a", rua: "#e9d9b0", telha: "#b5573a", telhaClara: "#cc7a52", ouro: "#f3c15a", agua: "#6f9ea3" };
let mapaBase;

function pintarBaseDoMapa() {                                 // relevo sombreado, regioes e mar, uma vez so
  const c = document.createElement("canvas"); c.width = c.height = N; const x = c.getContext("2d"), im = x.createImageData(N, N), d = im.data;
  const papel = [238, 224, 190], cor = MUNDO.cores.map(q => q.map((v, i) => v * .72 + papel[i] * .28));
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) {
    const o = j * N + i, h = alt[o], e = o * 4, i0 = Math.max(i - 1, 0), i1 = Math.min(i + 1, N - 1), j0 = Math.max(j - 1, 0), j1 = Math.min(j + 1, N - 1);
    let r, g, b;
    if (h <= 0) { const f = Math.floor(limita(-h / 84, 0, .999) * 6) / 6, fio = Math.abs((-h / 14) % 1 - .5) > .44 && h > -84 ? .93 : 1; r = mistura(142, 62, f) * fio; g = mistura(180, 104, f) * fio; b = mistura(176, 118, f) * fio; }
    else if (lago[o] > -900) { r = 126; g = 170; b = 172; }
    else {
      const w = 5, q = cor[reg[limita(j + Math.round(ruido(i / 14, j / 14) * w), 0, N - 1) * N + limita(i + Math.round(ruido(i / 14 + 40, j / 14) * w), 0, N - 1)]];
      const gx = (alt[j * N + i1] - alt[j * N + i0]) / (2 * CEL), gz = (alt[j1 * N + i] - alt[j0 * N + i]) / (2 * CEL), n = Math.hypot(gx, gz, 1);
      const luz = limita(.5 + .5 * ((-gx * .62 - gz * .62 + .42) / n / .42), .36, 1.42), grao = .985 + .03 * hash(i, j), alto = suave(500, 720, h);
      r = mistura(q[0], 244, alto) * luz * grao; g = mistura(q[1], 242, alto) * luz * grao; b = mistura(q[2], 234, alto) * luz * grao;
    }
    d[e] = r; d[e + 1] = g; d[e + 2] = b; d[e + 3] = 255;
  }
  x.putImageData(im, 0, 0); mapaBase = c;
}

// ---- simbolos, todos desenhados em volta de (0, 0)
const GLIFOS = {
  arvore(c) { c.fillStyle = "#2f5f45"; c.beginPath(); c.arc(0, -3, 3.4, 0, 7); c.fill(); c.fillRect(-.6, -1, 1.2, 3.4); },
  pinho(c) { c.strokeStyle = "#31573f"; c.lineWidth = 1.1; c.beginPath(); c.moveTo(0, 3); c.lineTo(0, -4); for (const [y, w] of [[-4, 4], [-2.4, 2.8]]) { c.moveTo(-w, y - 1.6); c.quadraticCurveTo(0, y + 1.6, w, y - 1.6); } c.stroke(); },
  palma(c) { c.strokeStyle = "#4d7a3e"; c.lineWidth = 1; c.beginPath(); c.moveTo(0, 3); c.lineTo(.5, -3); for (const a of [-2.8, -2, -1.1, -.3]) { c.moveTo(.5, -3); c.quadraticCurveTo(.5 + Math.cos(a) * 3, -4.4 + Math.sin(a) * 1.6, .5 + Math.cos(a) * 4.2, -2.2 + Math.sin(a) * .6); } c.stroke(); },
  cacto(c) { c.strokeStyle = "#5f7f45"; c.lineWidth = 1.5; c.beginPath(); c.moveTo(0, 3); c.lineTo(0, -4); c.moveTo(0, 0); c.lineTo(2.4, 0); c.lineTo(2.4, -2.4); c.moveTo(0, 1); c.lineTo(-2.4, 1); c.lineTo(-2.4, -1.2); c.stroke(); },
  campo(c) { c.strokeStyle = "#7d8440"; c.lineWidth = .9; c.beginPath(); for (const x of [-2, 0, 2]) { c.moveTo(x, 1.6); c.lineTo(x * 1.5, -2); } c.stroke(); },
  duna(c) { c.strokeStyle = "#b79a62"; c.lineWidth = 1; c.beginPath(); c.moveTo(-5, 1); c.quadraticCurveTo(-1, -4, 1.5, 1); c.quadraticCurveTo(3, -1.6, 5, 1); c.stroke(); },
  chama(c, r = 1) { c.fillStyle = "#d9541e"; c.beginPath(); c.moveTo(0, -9 * r); c.bezierCurveTo(6 * r, -3 * r, 5 * r, 4 * r, 0, 4 * r); c.bezierCurveTo(-6 * r, 4 * r, -4.4 * r, -2 * r, 0, -9 * r); c.fill(); c.fillStyle = "#ffd56b"; c.beginPath(); c.moveTo(0, -4 * r); c.bezierCurveTo(3 * r, -1 * r, 2.4 * r, 3 * r, 0, 3 * r); c.bezierCurveTo(-2.8 * r, 3 * r, -2 * r, 0, 0, -4 * r); c.fill(); },
  grande_lume(c) { c.fillStyle = PAPEL.claro; c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.6; c.beginPath(); c.moveTo(-5, 11); c.lineTo(-3, 0); c.lineTo(-5, -3); c.lineTo(5, -3); c.lineTo(3, 0); c.lineTo(5, 11); c.closePath(); c.fill(); c.stroke(); c.translate(0, -5); GLIFOS.chama(c, 1.25); },
  lume_menor(c) { GLIFOS.chama(c, .72); },
  ruina(c) { c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.5; c.beginPath(); c.moveTo(-5, 4); c.lineTo(5, 4); c.moveTo(-3.5, 4); c.lineTo(-3.5, -4); c.moveTo(0, 4); c.lineTo(0, -1); c.moveTo(3.5, 4); c.lineTo(3.5, -3); c.moveTo(-5, -4.4); c.lineTo(1, -4.4); c.stroke(); },
  caverna(c) { c.fillStyle = PAPEL.tinta; c.beginPath(); c.moveTo(-5.5, 4); c.quadraticCurveTo(-5, -5, 0, -5); c.quadraticCurveTo(5, -5, 5.5, 4); c.closePath(); c.fill(); c.fillStyle = "#8d7a5c"; c.beginPath(); c.arc(0, 4, 3, Math.PI, 0); c.fill(); },
  acampamento(c) { c.fillStyle = "#a8683a"; c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.1; c.beginPath(); c.moveTo(0, -5); c.lineTo(5.5, 4); c.lineTo(-5.5, 4); c.closePath(); c.fill(); c.stroke(); c.beginPath(); c.moveTo(0, -1); c.lineTo(0, 4); c.stroke(); },
  marco(c) { c.fillStyle = "#857c6c"; c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.1; c.beginPath(); c.moveTo(-2.4, 5); c.lineTo(-1.8, -5); c.lineTo(1, -6); c.lineTo(2.6, 5); c.closePath(); c.fill(); c.stroke(); },
  casa(c, x, y, w, h, telha = PAPEL.telha) { c.fillStyle = PAPEL.claro; c.fillRect(x, y, w, h); c.strokeRect(x, y, w, h); c.fillStyle = telha; c.beginPath(); c.moveTo(x - 1.4, y); c.lineTo(x + w * .22, y - h * .72); c.lineTo(x + w * .78, y - h * .72); c.lineTo(x + w + 1.4, y); c.closePath(); c.fill(); c.stroke(); c.fillStyle = PAPEL.tinta; c.fillRect(x + w / 2 - .9, y + h - 3, 1.8, 3); },
  vila(c) { c.strokeStyle = PAPEL.tinta; c.lineWidth = 1; GLIFOS.casa(c, -8, -1, 8, 6); GLIFOS.casa(c, .5, 0, 7, 5, PAPEL.telhaClara); },
  cidade(c) {
    c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.3; GLIFOS.casa(c, -21, -1, 11, 9, PAPEL.telhaClara); GLIFOS.casa(c, 10, -1, 12, 9, PAPEL.telhaClara);
    c.fillStyle = PAPEL.claro; for (const x of [-9, 4]) { c.fillRect(x, -15, 5, 23); c.strokeRect(x, -15, 5, 23); } c.fillRect(-4, -9, 8, 17); c.strokeRect(-4, -9, 8, 17);
    c.fillStyle = PAPEL.telha; for (const x of [-6.5, 6.5]) { c.beginPath(); c.moveTo(x - 3.2, -15); c.quadraticCurveTo(x - 2.6, -20, x, -24); c.quadraticCurveTo(x + 2.6, -20, x + 3.2, -15); c.closePath(); c.fill(); c.stroke(); }
    c.beginPath(); c.moveTo(-5, -9); c.quadraticCurveTo(0, -16, 5, -9); c.closePath(); c.fill(); c.stroke(); c.fillStyle = PAPEL.tinta; c.beginPath(); c.arc(0, -4, 1.7, 0, 7); c.fill(); c.beginPath(); c.moveTo(-2, 8); c.lineTo(-2, 3); c.arc(0, 3, 2, Math.PI, 0); c.lineTo(2, 8); c.fill();
    GLIFOS.casa(c, -15, 4, 9, 7); GLIFOS.casa(c, 7, 4, 9, 7);
  },
};
const PLANTA_DO_MAPA = ["campo", "pinho", null, "campo", "cacto", "duna", "palma", "arvore"];
let matinhos;
function semearMapa() {                                       // simbolos de vegetacao longe de estrada e povoado
  matinhos = []; const rnd = sorteador(11);
  for (let j = 0; j < 150; j++) for (let i = 0; i < 150; i++) {
    const x = (i + rnd()) / 150 * LADO - MEIO, z = (j + rnd()) / 150 * LADO - MEIO, o = indice(x, z), g = PLANTA_DO_MAPA[reg[o]]; if (!g || alt[o] < 2 || lago[o] > -900) continue;
    if (rnd() > (g === "arvore" || g === "pinho" ? .85 : .3)) continue;
    const b = baldes[baldeEm(x, z)], k = zona[baldeEm(x, z)]; if (b || k >= 0) continue; matinhos.push([x, z, g, .8 + rnd() * .5]);
  }
}

function desenharMapa(c, W, H, cam, op = {}) {                // cam: {x, z, e} com e em pixels por metro
  const { e } = cam, X = x => (x - cam.x) * e + W / 2, Z = z => (z - cam.z) * e + H / 2, perto = e > .34, u = op.traco || 1;
  const na = (x, z, f = 60) => { const a = X(x), b = Z(z); return a > -f && b > -f && a < W + f && b < H + f; };
  c.save(); c.fillStyle = "#3e6876"; c.fillRect(0, 0, W, H); c.imageSmoothingEnabled = true; c.imageSmoothingQuality = "high"; c.drawImage(mapaBase, X(-MEIO), Z(-MEIO), LADO * e, LADO * e);
  c.lineCap = c.lineJoin = "round";
  if (e > .03) for (const [x, z, g, k] of matinhos) if (na(x, z, 10)) { c.save(); c.globalAlpha = .62; c.translate(X(x), Z(z)); const s = k * u * limita(e / .075, .75, 1.9); c.scale(s, s); GLIFOS[g](c); c.restore(); }
  const linha = p => { c.beginPath(); let fora = true; for (let i = 0; i < p.length; i++) { const a = X(p[i][0]), b = Z(p[i][1]); i ? c.lineTo(a, b) : c.moveTo(a, b); if (a > -80 && b > -80 && a < W + 80 && b < H + 80) fora = false; } return !fora; };
  // rios
  for (const r of MUNDO.rios) for (let i = 0; i + 1 < r.length; i += 6) { const p = r.slice(i, i + 7); if (p.every(q => q[4]) || !linha(p)) continue; c.strokeStyle = "#5d8f97"; c.lineWidth = Math.max(p[0][3] * e, (.9 + p[0][3] * .10) * u); c.stroke(); }
  // rocas
  if (perto) for (const p of MUNDO.povoados) if (na(p.x, p.z, p.raio * 2 * e)) for (const [x, z, a, w, d, t] of p.rocas) { c.save(); c.translate(X(x), Z(z)); c.rotate(-a); c.fillStyle = ["#b9a04c", "#8da04e", "#a8794a"][t]; c.globalAlpha = .8; c.fillRect(-w / 2 * e, -d / 2 * e, w * e, d * e); c.strokeStyle = "#6f5a34"; c.lineWidth = u; c.strokeRect(-w / 2 * e, -d / 2 * e, w * e, d * e); c.restore(); }
  // estradas: contorno escuro e miolo claro na principal; linha nas vicinais; pontilhado nas trilhas
  for (const [tipo, passe] of [[2, 0], [1, 0], [1, 1], [0, 0], [0, 1]]) {
    const w = Math.max(LARG[tipo] * e * 1.3, [4.2, 2.3, 1.3][tipo] * u);
    for (const r of MUNDO.estradas) if (r.t === tipo && linha(r.p)) {
      c.setLineDash(tipo === 2 ? [4 * u, 4 * u] : []); c.strokeStyle = tipo === 2 ? "#5b4327" : passe ? (tipo ? "#f0dca6" : "#ffd877") : "#4a3018"; c.lineWidth = passe ? w : tipo === 2 ? w : w + 2.2 * u; c.stroke();
    }
  }
  c.setLineDash([]);
  // pontes
  for (const [x, z, a, w, l, , t] of MUNDO.pontes) if (t < 2 && na(x, z)) { c.save(); c.translate(X(x), Z(z)); c.rotate(-a); const m = Math.max(l * e, 9 * u) / 2, q = Math.max(w * e, 6 * u) / 2; c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.5 * u; c.beginPath(); c.moveTo(-q, -m); c.lineTo(-q, m); c.moveTo(q, -m); c.lineTo(q, m); c.stroke(); c.restore(); }
  // ruas e casas, quando perto
  if (e > .16) for (const p of MUNDO.povoados) {
    if (!na(p.x, p.z, p.raio * 2 * e)) continue;
    for (const passe of [0, 1]) for (const r of p.ruas) if (linha(r.p)) { c.strokeStyle = passe ? PAPEL.rua : "#6b5130"; c.lineWidth = Math.max(r.l * e, 1.1 * u) + (passe ? 0 : 1.4 * u); c.stroke(); }
    const [x, z, a, w, l] = p.praca; c.save(); c.translate(X(x), Z(z)); c.rotate(-a); c.fillStyle = PAPEL.rua; c.fillRect(-w / 2 * e, -l / 2 * e, w * e, l * e); c.restore();
    for (const q of p.pisos) { c.save(); c.translate(X(q[0]), Z(q[1])); c.rotate(-q[2]); c.fillStyle = "#a5814f"; c.fillRect(-q[3] / 2 * e, -q[4] / 2 * e, q[3] * e, q[4] * e); c.restore(); }
    for (const q of p.pr) {
      const [nome, W2, D2] = MUNDO.modelos[q[0]], marco = /matriz|igreja|capela|camara|mercado|farol|forte/.test(nome); c.save(); c.translate(X(q[1]), Z(q[2])); c.rotate(-q[3]);
      c.fillStyle = marco ? "#8f2f22" : /taipa/.test(nome) ? "#b89a58" : (q[1] * 7 | 0) % 3 ? PAPEL.telha : PAPEL.telhaClara; c.fillRect(-W2 / 2 * e, -D2 / 2 * e, W2 * e, D2 * e);
      if (perto) { c.strokeStyle = "#4a2416"; c.lineWidth = .7 * u; c.strokeRect(-W2 / 2 * e, -D2 / 2 * e, W2 * e, D2 * e); c.beginPath(); c.moveTo(-W2 / 2 * e, 0); c.lineTo(W2 / 2 * e, 0); c.stroke(); }
      c.restore();
    }
  }
  const regiaoEm = (px, pz, r) => { const o = indice((px - W / 2) / e + cam.x, (pz - H / 2) / e + cam.z); return reg[o] === r && alt[o] > 0; };
  // lugares, icones e nomes; um nome que bateria em outro nao entra
  const caixas = [], cabe = (x, y, w, h) => { if (caixas.some(q => x < q[2] && x + w > q[0] && y < q[3] && y + h > q[1])) return false; caixas.push([x, y, x + w, y + h]); return true; };
  const texto = (s, x, y, tam, cor, peso = "600", reta = true) => {
    if (op.semNomes) return false;
    c.font = `${peso} ${tam * u}px "Palatino Linotype",Palatino,Georgia,serif`; const w = c.measureText(s).width; if (reta && !cabe(x - w / 2 - 3, y - tam * u, w + 6, tam * u * 1.25)) return false;
    c.textAlign = "center"; c.lineJoin = "round"; c.lineWidth = tam * u * .24; c.strokeStyle = "rgba(250,240,214,.92)"; c.strokeText(s, x, y); c.fillStyle = cor; c.fillText(s, x, y); return true;
  };
  const icone = (g, x, z, s) => { c.save(); c.translate(X(x), Z(z)); c.scale(s * u, s * u); GLIFOS[g](c); c.restore(); };
  const cresce = limita(.72 + e * 3.2, .8, 1.7), cidades = MUNDO.povoados.filter(p => p.t === "cidade"), vilas = MUNDO.povoados.filter(p => p.t === "vila");
  if (e > .045 || op.tudo) for (const [x, z, t] of MUNDO.lugares) if (t !== "grande_lume" && na(x, z)) icone(t, x, z, cresce * .82);
  for (const p of vilas) if (na(p.x, p.z) && !perto) { icone("vila", p.x, p.z, cresce * .95); caixas.push([X(p.x) - 10 * u, Z(p.z) - 8 * u, X(p.x) + 10 * u, Z(p.z) + 2 * u]); }
  for (const p of cidades) if (na(p.x, p.z) && !perto) { icone("cidade", p.x, p.z, cresce * 1.12); caixas.push([X(p.x) - 26 * u, Z(p.z) - 27 * u, X(p.x) + 26 * u, Z(p.z) + 8 * u]); }
  for (const [x, z, t] of MUNDO.lugares) if (t === "grande_lume" && na(x, z)) { icone(t, x, z, cresce * 1.15); caixas.push([X(x) - 8 * u, Z(z) - 18 * u, X(x) + 8 * u, Z(z) + 14 * u]); }
  for (const p of cidades) if (na(p.x, p.z, 200) && !op.semNomes) {
    const tam = 19 * Math.min(cresce, 1.35), cx = X(p.x), cz = Z(p.z), k = u * cresce; c.font = `700 ${tam * u}px "Palatino Linotype",Palatino,Georgia,serif`; const meio = c.measureText(p.n).width / 2 + 34 * k;
    const lugares = perto ? [[0, -p.raio * e * .2]] : [[0, 33 * k], [0, -36 * k], [meio, 6 * k], [-meio, 6 * k], [meio, 24 * k], [-meio, 24 * k], [0, 50 * k]];
    if (!lugares.some(([dx, dz]) => texto(p.n, cx + dx, cz + dz, tam, "#5a1d12", "700"))) texto(p.n, cx, cz + 33 * k, tam, "#5a1d12", "700", false);
  }
  if (e > .05 || op.tudo) for (const p of vilas) if (na(p.x, p.z, 120) && !op.semNomes) {
    const tam = 12.5 * Math.min(cresce, 1.25), k = u * cresce, cx = X(p.x), cz = Z(p.z); c.font = `600 ${tam * u}px "Palatino Linotype",Palatino,Georgia,serif`; const meio = c.measureText(p.n).width / 2 + 13 * k;
    if (perto) texto(p.n, cx, cz - p.raio * e * .6, tam, PAPEL.tinta); else [[0, 18 * k], [0, -11 * k], [meio, 4 * k], [-meio, 4 * k], [meio, 14 * k], [-meio, 14 * k], [meio, -8 * k], [-meio, -8 * k], [0, 30 * k]].some(([dx, dz]) => texto(p.n, cx + dx, cz + dz, tam, PAPEL.tinta));
  }
  // nome das estradas reais ao longo do tracado, num trecho livre de outros nomes
  if (!op.semNomes) {
    const porNome = {}; for (const r of MUNDO.estradas) if (r.t === 0 && r.p.length > (porNome[r.n]?.p.length || 24)) porNome[r.n] = r;
    for (const r of Object.values(porNome)) busca: for (const [tam, forca] of [[13, 0], [11, 0], [11, 1]]) for (const lado of [-7, 4 + tam]) for (let i0 = 0; i0 < 21; i0++) {
      const f = .5 + (i0 % 2 ? 1 : -1) * Math.ceil(i0 / 2) * .04;
      const k = Math.round(r.p.length * f), a = r.p[Math.max(k - 9, 0)], b = r.p[Math.min(k + 9, r.p.length - 1)], x = X(r.p[k][0]), y = Z(r.p[k][1]); if (!na(r.p[k][0], r.p[k][1], -20)) continue;
      let g = Math.atan2(b[1] - a[1], b[0] - a[0]); if (g > Math.PI / 2) g -= Math.PI; if (g < -Math.PI / 2) g += Math.PI; c.font = `italic 600 ${tam * u}px "Palatino Linotype",Palatino,Georgia,serif`; const w = c.measureText(r.n).width, n = Math.ceil(w / (16 * u)), q = []; for (let i = 0; i <= n; i++) { const t = (i / n - .5) * w; q.push([x + Math.cos(g) * t - Math.sin(g) * (lado - 4) * u - 7 * u, y + Math.sin(g) * t + Math.cos(g) * (lado - 4) * u - tam * .54 * u, 14 * u, tam * 1.08 * u]); }
      if (!forca && q.some(([X0, Y0, W0, H0]) => caixas.some(z => X0 < z[2] && X0 + W0 > z[0] && Y0 < z[3] && Y0 + H0 > z[1]))) continue; for (const [X0, Y0, W0, H0] of q) caixas.push([X0, Y0, X0 + W0, Y0 + H0]); c.save(); c.translate(x, y); c.rotate(g); texto(r.n, 0, lado * u, tam, "#6b3a12", "italic 600", false); c.restore(); break busca;
    }
  }
  if (!perto && !op.semNomes) MUNDO.regioes.forEach((nome, r) => {
    const q = centroDaRegiao(r); c.save(); c.globalAlpha = .82; const tenta = (tam, aperto) => { c.font = `italic 600 ${tam * u}px "Palatino Linotype",Palatino,Georgia,serif`; c.letterSpacing = `${tam * .13 * u}px`; const w = c.measureText(nome).width;
    const cand = []; for (let dy = -200; dy <= 200; dy += 20) for (let dx = -160; dx <= 160; dx += 40) cand.push([dx * u, dy * u]); cand.sort((a, b) => Math.hypot(...a) - Math.hypot(...b));
    for (const [dx, dy] of cand) { const x = X(q[0]) + dx, y = Z(q[1]) + dy; if (regiaoEm(x - w * aperto, y, r) && regiaoEm(x + w * aperto, y, r) && cabe(x - w / 2, y - tam * .86 * u, w, tam * 1.1 * u)) { c.textAlign = "center"; c.lineWidth = 5 * u; c.strokeStyle = "rgba(250,240,214,.72)"; c.strokeText(nome, x, y); c.fillStyle = "#33432f"; c.fillText(nome, x, y); return true; } } return false; }; tenta(23, .42) || tenta(18, .40) || tenta(15, .34);
    c.restore();
  });
  if (op.eu) { const { x, z, g } = op.eu; c.save(); c.translate(X(x), Z(z)); c.rotate(-g + Math.PI); c.scale(u * (op.seta || 1), u * (op.seta || 1)); c.fillStyle = "#e23b2e"; c.strokeStyle = "#fff"; c.lineWidth = 2; c.beginPath(); c.moveTo(0, -11); c.lineTo(7.5, 8); c.lineTo(0, 4); c.lineTo(-7.5, 8); c.closePath(); c.fill(); c.stroke(); c.restore(); }
  c.restore();
}
const centros = {};
function centroDaRegiao(r) {
  if (centros[r]) return centros[r]; let x = 0, z = 0, n = 0;
  for (let j = 4; j < N; j += 8) for (let i = 4; i < N; i += 8) { const o = j * N + i; if (reg[o] === r && alt[o] > 0) { x += i; z += j; n++; } }
  return centros[r] = [(x / n + .5) * CEL - MEIO, (z / n + .5) * CEL - MEIO];
}
// legenda desenhada com os mesmos simbolos
const LEGENDA = [["cidade", "Cidade principal", .62], ["vila", "Vila", 1], ["real", "Estrada real"], ["vicinal", "Estrada de terra"], ["trilha", "Trilha"], ["ponte", "Ponte"], ["grande_lume", "Grande Lume", .8], ["lume_menor", "Lume menor", 1], ["ruina", "Ruína", 1], ["caverna", "Caverna", 1], ["acampamento", "Acampamento", 1], ["marco", "Marco", 1]];
function simboloDaLegenda(nome, s) {
  const k = document.createElement("canvas"), d = 2; k.width = 40 * d; k.height = 26 * d; k.style.width = "40px"; k.style.height = "26px"; const c = k.getContext("2d"); c.scale(d, d); c.translate(20, 13); c.lineCap = "round";
  if (GLIFOS[nome]) { if (nome === "cidade") c.translate(0, 5); if (nome === "grande_lume") c.translate(0, 3); if (nome === "lume_menor") c.translate(0, 2); c.scale(s, s); GLIFOS[nome](c); return k; }
  const reta = (cor, w, t = []) => { c.setLineDash(t); c.strokeStyle = cor; c.lineWidth = w; c.beginPath(); c.moveTo(-15, 3); c.bezierCurveTo(-5, -8, 5, 9, 15, -2); c.stroke(); };
  if (nome === "real") { reta("#4a3018", 6.4); reta("#ffd877", 4.2); } else if (nome === "vicinal") { reta("#4a3018", 4.5); reta("#f0dca6", 2.3); } else if (nome === "trilha") reta("#5b4327", 1.6, [4, 4]);
  else { c.strokeStyle = PAPEL.tinta; c.lineWidth = 1.6; c.beginPath(); for (const y of [-4, 4]) { c.moveTo(-9, y); c.lineTo(9, y); } c.stroke(); }
  return k;
}
