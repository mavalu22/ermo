// Edge sem janela, com placa de video. Uso: node --experimental-websocket navegador.mjs roteiro.mjs
// O roteiro exporta default async ({ abrir, js, esperar }) => {}
import { spawn } from "node:child_process";
import { mkdtempSync, readFileSync, writeFileSync, existsSync, rmSync } from "node:fs";
import { tmpdir } from "node:os"; import { join } from "node:path"; import { pathToFileURL } from "node:url";
const perfil = mkdtempSync(join(tmpdir(), "foto-"));
const edge = spawn("C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe", ["--headless=new", "--remote-debugging-port=0", "--user-data-dir=" + perfil, "--enable-gpu", "--use-angle=d3d11", "--force_high_performance_gpu", "--no-first-run", "--allow-file-access-from-files=false", "--disable-frame-rate-limit", "--disable-gpu-vsync", "--window-size=1920,1080", "about:blank"], { stdio: "ignore" });
const porta = join(perfil, "DevToolsActivePort"); const dorme = ms => new Promise(r => setTimeout(r, ms));
let saida = 0;
try {
  for (let i = 0; i < 200 && !existsSync(porta); i++) await dorme(50); await dorme(100);
  const p = readFileSync(porta, "utf8").split("\n")[0], alvos = await (await fetch(`http://127.0.0.1:${p}/json`)).json();
  const ws = new WebSocket(alvos.find(a => a.type === "page").webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const espera = new Map();
  ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) { const q = espera.get(d.id); espera.delete(d.id); d.error ? q[1](new Error(d.error.message)) : q[0](d.result); }
    else if (d.method === "Runtime.consoleAPICalled") console.log("[" + d.params.type + "]", ...d.params.args.map(a => a.value ?? a.description)); else if (d.method === "Runtime.exceptionThrown") console.log("[EXCECAO]", d.params.exceptionDetails.exception?.description || d.params.exceptionDetails.text); };
  const cdp = (method, params = {}) => new Promise((ok, nao) => { espera.set(++id, [ok, nao]); ws.send(JSON.stringify({ id, method, params })); });
  await cdp("Runtime.enable"); await cdp("Page.enable");
  const tamanho = (w, h, e = 1) => cdp("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: e, mobile: false });
  const js = async t => { const r = await cdp("Runtime.evaluate", { expression: t, awaitPromise: true, returnByValue: true }); if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text); return r.result.value; };
  const esperar = async (t, max = 60000) => { const i = Date.now(); while (Date.now() - i < max) { if (await js(t)) return Date.now() - i; await dorme(60); } throw new Error("demorou: " + t); };
  const foto = async (arq, q = 90) => { const r = await cdp("Page.captureScreenshot", arq.endsWith("png") ? { format: "png" } : { format: "jpeg", quality: q }); writeFileSync(arq, Buffer.from(r.data, "base64")); console.log("foto", arq); };
  await tamanho(1920, 1080);
  await (await import(pathToFileURL(process.argv[2]))).default({ abrir: u => cdp("Page.navigate", { url: u }), js, foto, esperar, tamanho, cdp, dorme });
  await cdp("Browser.close").catch(() => {});
} catch (e) { console.log("ERRO", e.stack || e); saida = 1; } finally { if (edge.exitCode === null) { await dorme(400); if (edge.exitCode === null) edge.kill(); } await dorme(300); try { rmSync(perfil, { recursive: true, force: true }); } catch {} }
process.exit(saida);
