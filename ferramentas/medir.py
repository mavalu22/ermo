"""Monta os percursos, roda a medicao do jogo e mostra a tabela. Nao rode nada pesado junto."""
import json, math, subprocess, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
m = json.loads((R / "jogo/gerado/mundo/mundo.json").read_text(encoding="utf-8"))
P = {p["n"]: p for p in m["povoados"]}
def estrada(nome, perto=None):
    l = max((e["p"] for e in m["estradas"] if e["n"] == nome), key=lambda p: sum(math.dist(a[:2], b[:2]) for a, b in zip(p, p[1:])))
    q = [p[:2] for p in l]
    return q[::-1] if perto and math.dist(q[-1], (P[perto]["x"], P[perto]["z"])) < math.dist(q[0], (P[perto]["x"], P[perto]["z"])) else q
def volta(nome, raio, n=24):
    c = P[nome]; return [[c["x"] + raio * math.cos(i / n * 6.283), c["z"] + raio * math.sin(i / n * 6.283)] for i in range(n + 1)]
seg = float(sys.argv[1]) if len(sys.argv) > 1 else 15
t = [dict(nome="Candelária, volta na praça, dia", pontos=volta("Candelária", 24), vel=6, acima=2.2, luz="dia"),
     dict(nome="Candelária, volta na praça, noite", pontos=volta("Candelária", 24), vel=6, acima=2.2, luz="noite"),
     dict(nome="Saída de Candelária a cavalo", pontos=estrada("Estrada do Barro", "Candelária"), vel=14, acima=2.8, luz="dia"),
     dict(nome="Mata Funda a cavalo", pontos=estrada("Picada da Mata", "Clareira Grande"), vel=14, acima=2.8, luz="dia"),
     dict(nome="Pinheirais a cavalo", pontos=estrada("Caminho das Tropas", "Pinhal Alto"), vel=14, acima=2.8, luz="tarde"),
     dict(nome="Voo alto, 60 m/s", pontos=[[P["Candelária"]["x"], P["Candelária"]["z"]], [P["Clareira Grande"]["x"], P["Clareira Grande"]["z"]]], vel=60, acima=140, luz="dia", inclina=-.25)]
for q in t: q["segundos"] = seg
reg = R / "ferramentas/registro"; reg.mkdir(exist_ok=True); rot, sai = reg / "percursos.json", reg / "medida.json"
rot.write_text(json.dumps(t), encoding="utf-8"); sai.unlink(missing_ok=True)
gd = "C:/dev/ferramentas/godot-4.8/Godot_v4.8-stable_win64_console.exe"
r = subprocess.run([gd, "--path", str(R / "jogo"), "--resolution", "1920x1080", "--windowed", "--", f"--medir={sai.as_posix()}", f"--roteiro={rot.as_posix()}"], capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=seg * 6 + 240)
for l in dict.fromkeys((r.stdout + r.stderr).splitlines()):
    if "ERROR" in l or "WARNING" in l: print(l[:200])
d = json.loads(sai.read_text(encoding="utf-8"))
print(f"{d['placa']}, {d['tela'][0]} x {d['tela'][1]}, pico de memoria {d['memoria_pico_mb']:.0f} MB")
print(f"{'trecho':36}{'m':>6}{'mediana':>9}{'p99':>7}{'pior':>7}{'>16,7':>7}{'>33':>5}{'video':>7}{'desenhos':>9}{'Mi tri':>7}")
for q in d["trechos"]:
    print(f"{q['nome']:36}{q['andado_m']:6}{q['mediana_ms']:9.2f}{q['p99_ms']:7.1f}{q['pior_ms']:7.1f}{q['acima_de_16_7_pct']:6.1f}%{q['engasgos']:5}{q['video_mb']:7.0f}{q['desenhos']:9}{q['triangulos_mi']:7.1f}")
    if q["andado_m"] < q_min if (q_min := 40) else False: print("   ATENCAO: quase nao andou, medida invalida")
