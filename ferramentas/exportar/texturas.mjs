// Pinta os materiais da maquete na placa de video e grava cada camada em PNG.
import { writeFileSync, mkdirSync } from "node:fs";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { SAIDA, MAQUETE, pngRgba } from "./comum.mjs";
export default async ({ abrir, js, esperar }) => {
  const pasta = join(SAIDA, "texturas"); mkdirSync(pasta, { recursive: true });
  await abrir(pathToFileURL(join(MAQUETE, "maquete.html")).href);
  await esperar("window.maquete && !maquete.estado().carregando", 120000);
  await js(`window.__le = (t, camada, lado) => { const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f);
    camada < 0 ? gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0) : gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, t, 0, camada);
    if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) throw new Error("camada ilegivel " + camada);
    const d = new Uint8Array(lado * lado * 4); gl.readPixels(0, 0, lado, lado, gl.RGBA, gl.UNSIGNED_BYTE, d); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(f);
    const e = gl.getError(); if (e) throw new Error("erro do GL " + e); let s = ""; for (let i = 0; i < d.length; i += 32768) s += String.fromCharCode.apply(null, d.subarray(i, i + 32768)); return btoa(s); }; 1`);
  const pega = async (tex, camada, lado) => Buffer.from(await js(`__le(${tex}, ${camada}, ${lado})`), "base64");
  const grava = (nome, lado, d) => writeFileSync(join(pasta, nome + ".png"), pngRgba(lado, lado, d));
  const nomes = await js("RECEITAS.map(r => r[0])"), folhas = await js("FOLHAS");
  for (const [i, n] of nomes.entries()) { grava("cor_" + n, 1024, await pega("texCor", i, 1024)); grava("rel_" + n, 1024, await pega("texRel", i, 1024)); }
  for (const [i, n] of folhas.entries()) grava("folha_" + n, 512, await pega("texFolhas", i, 512));
  const r = await pega("texRuido", -1, 512); grava("ruido", 512, r); writeFileSync(join(SAIDA, "ruido.bin"), r);
  console.log(`${nomes.length} materiais, ${folhas.length} folhas e o ruido gravados`);
};
