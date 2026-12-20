// Pastas, leitura e escrita de PNG, e a maquete carregada fora do navegador.
import { readFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync, inflateSync, crc32 as crcNativo } from "node:zlib";
import vm from "node:vm";

export const RAIZ = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
export const MAQUETE = join(RAIZ, "planejamento");
export const SAIDA = join(RAIZ, "jogo", "gerado", "bruto"), PRONTO = join(RAIZ, "jogo", "gerado", "mundo");
for (const p of [SAIDA, PRONTO]) mkdirSync(p, { recursive: true });

const TAB = Array.from({ length: 256 }, (_, n) => { for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ n >>> 1 : n >>> 1; return n >>> 0; });
const crc = crcNativo ?? (b => { let c = ~0; for (const v of b) c = TAB[(c ^ v) & 255] ^ c >>> 8; return ~c >>> 0; });
function bloco(tipo, dados) {
  const b = Buffer.alloc(12 + dados.length); b.writeUInt32BE(dados.length, 0); b.write(tipo, 4, "latin1"); dados.copy(b, 8);
  b.writeUInt32BE(crc(b.subarray(4, 8 + dados.length)), 8 + dados.length); return b;
}
export function pngRgba(l, a, rgba) {
  const cab = Buffer.alloc(13); cab.writeUInt32BE(l, 0); cab.writeUInt32BE(a, 4); cab[8] = 8; cab[9] = 6;
  const bruto = Buffer.alloc((l * 4 + 1) * a);
  for (let y = 0; y < a; y++) Buffer.from(rgba.buffer, rgba.byteOffset + y * l * 4, l * 4).copy(bruto, y * (l * 4 + 1) + 1);
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), bloco("IHDR", cab), bloco("IDAT", deflateSync(bruto, { level: 4 })), bloco("IEND", Buffer.alloc(0))]);
}
// So os PNG do gerador: RGB de 8 bits, sem filtro de linha. Devolve RGBA, como o canvas faria.
function lerPngDoMundo(uri, n) {
  const b = Buffer.from(uri.slice(uri.indexOf(",") + 1), "base64"), partes = [];
  if (b.readUInt32BE(16) !== n || b.readUInt32BE(20) !== n || b[24] !== 8 || b[25] !== 2) throw new Error("PNG do mundo em formato inesperado");
  for (let o = 8; o < b.length;) { const t = b.readUInt32BE(o); if (b.toString("latin1", o + 4, o + 8) === "IDAT") partes.push(b.subarray(o + 8, o + 8 + t)); o += 12 + t; }
  const d = inflateSync(Buffer.concat(partes)), r = new Uint8ClampedArray(n * n * 4);
  for (let y = 0; y < n; y++) {
    if (d[y * (n * 3 + 1)] !== 0) throw new Error("linha com filtro");
    for (let x = 0; x < n; x++) { const o = y * (n * 3 + 1) + 1 + x * 3, p = (y * n + x) * 4; r[p] = d[o]; r[p + 1] = d[o + 1]; r[p + 2] = d[o + 2]; r[p + 3] = 255; }
  }
  return r;
}

// Roda os arquivos da maquete com uma placa de video de mentira: as contas sao as mesmas, o desenho nao acontece.
export async function carregarMaquete({ ruido = null } = {}) {
  const falso = new Proxy(function () {}, { get: (_, k) => k === Symbol.toPrimitive ? () => 0 : k === "length" ? 0 : falso, set: () => true, apply: () => falso, construct: () => falso, has: () => true });
  const ctx = vm.createContext({ console, performance, document: { getElementById: () => falso, createElement: () => falso }, Image: class {}, window: {}, __png: lerPngDoMundo, __ruido: ruido });
  const le = a => readFileSync(join(MAQUETE, a), "utf8").replace(/^"use strict";/, "");
  const fonte = [le("mundo.js").replace("window.MUNDO=", "const MUNDO="), ...["nucleo", "texturas", "modelos", "plantas", "sombreadores", "cena"].map(n => le("maquete/" + n + ".js"))].join("\n;\n");
  const fim = `
    ;{ const a = __png(MUNDO.relevo, N), b = __png(MUNDO.lagoas, N);
      for (let i = 0; i < N * N; i++) { alt[i] = (a[i * 4] * 256 + a[i * 4 + 1]) / 32 - 200; reg[i] = a[i * 4 + 2] & 7; const l = (b[i * 4] * 256 + b[i * 4 + 1]) / 32 - 200; lago[i] = l < -190 ? -999 : l; }
      indexar(); if (__ruido) ruidoCpu = __ruido; }
    ;globalThis.M = { MUNDO, LADO, N, MEIO, alt, reg, lago, altura, relevo, chao, margemEm, nivelAgua, pisoAlto, prepararMarcas, instalar, brotar, MATAS, RASTEIRAS, TODAS, BAIXAS, ARVORES, COR_DE,
      Malha, Planta, CONSTRUIR, OBJETOS, GENTE, pessoa, ponte, sorteador, MAT, ESCALA, RECEITAS, FOLHAS, FI, COR_TOM, TONS, FL, ALCANCE, CHAO_A, CHAO_B, MAT_A, MAT_B, PEDRA, COPA, COB, lin, hex, u32,
      grupos, unicos, luzes, sprites, andantes, quintais, Lista, ROUPA, VERDE, limita, suave, ruido, sorteio: hash, zona, baldeEm, livreDeRua, tinta, CAPIM, corDoChaoEm, pegarRuido: () => ruidoCpu };`;
  vm.runInContext(fonte + fim, ctx, { filename: "maquete.js" });
  return ctx.M;
}
