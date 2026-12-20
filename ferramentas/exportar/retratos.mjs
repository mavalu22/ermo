// Grava os retratos das arvores (8 lados, 2 alturas), que o jogo usa de longe.
import { writeFileSync, openSync, writeSync, closeSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { SAIDA, PRONTO, MAQUETE } from "./comum.mjs";
export default async ({ abrir, js, esperar }) => {
  await abrir(pathToFileURL(join(MAQUETE, "maquete.html")).href); await esperar("window.maquete && !maquete.estado().carregando", 120000);
  const info = await js(`({ lado: TI, voltas: NAZ, alturas: NEL, esp: Object.fromEntries(TODAS.map(n => [n, [especies[n].ret, especies[n].S, especies[n].yc, especies[n].R, especies[n].H]])) })`);
  const n = Math.max(...Object.values(info.esp).map(e => e[0])) + info.voltas * info.alturas, L = info.lado, lote = 16; info.camadas = n;
  for (const t of ["cor", "nor"]) {
    const f = openSync(join(SAIDA, "retratos_" + t + ".rgba"), "w");
    for (let i = 0; i < n; i += lote) { const q = Math.min(lote, n - i); const b = Buffer.from(await js(`(() => { const L = ${L}, q = ${q}, d = new Uint8Array(L * L * 4 * q), f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f);
      for (let k = 0; k < q; k++) { gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, retr.${t}, 0, ${i} + k); if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) throw new Error("camada " + k); gl.readPixels(0, 0, L, L, gl.RGBA, gl.UNSIGNED_BYTE, d.subarray(L * L * 4 * k, L * L * 4 * (k + 1))); }
      gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f); const e = gl.getError(); if (e) throw new Error("erro do GL " + e); let s = ""; for (let o = 0; o < d.length; o += 32768) s += String.fromCharCode.apply(null, d.subarray(o, o + 32768)); return btoa(s); })()`), "base64"); writeSync(f, b); }
    closeSync(f);
  }
  writeFileSync(join(PRONTO, "retratos.json"), JSON.stringify(info)); console.log(n + " retratos de " + L + " px");
};
