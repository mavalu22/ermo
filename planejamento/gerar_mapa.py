"""Gera o mundo (16,384 x 16,384 km) a partir de uma semente.

Uso:  python planejamento/gerar_mapa.py [semente]

Saidas, nesta pasta:
  mundo.js      relevo, regioes, lagoas, rios, estradas, pontes, cidades, vilas e lugares
  numeros.json  medidas do mundo, usadas no PLANO.md

O mapa ilustrado e desenhado pela maquete.html a partir do mundo.js.

Depende so de numpy. Coordenadas do mundo em metros, origem no centro,
x cresce para leste e z para o sul (igual ao Godot).
"""
import base64
import heapq
import json
import math
import struct
import sys
import time
import zlib
from pathlib import Path

import numpy as np

from povoados import MODELOS, Povoado, dist_seg

AQUI = Path(__file__).parent
SEMENTE = int(sys.argv[1]) if len(sys.argv) > 1 else 7

LADO = 16384          # metros
N = 1024              # amostras por lado do relevo
CELULA = LADO / N     # 16 m
CORRER, MONTARIA = 6.0, 14.0  # m/s

# id, nome, centro (-1..1), cor no mapa
REGIOES = [
    ("campos", "Campos do Lume Velho", (0.02, 0.20), (154, 163, 82)),
    ("pinheirais", "Pinheirais", (-0.12, 0.66), (72, 112, 84)),
    ("serra", "Serra do Cutelo", (0.56, 0.42), (134, 132, 128)),
    ("chapadas", "Chapadas Rubras", (-0.02, -0.28), (186, 106, 66)),
    ("sertao", "Sertão de Osso", (0.56, -0.16), (203, 171, 112)),
    ("areal", "Areal das Mil Lagoas", (0.40, -0.66), (234, 219, 178)),
    ("alagado", "Alagado Grande", (-0.60, 0.24), (112, 146, 104)),
    ("mata", "Mata Funda", (-0.50, -0.46), (40, 92, 62)),
]

# uma cidade principal por regiao: nome, raio, estilo, marcos proprios, estrada que leva a ela
CIDADES = [
    ("Candelária", 285, "colonial", ("matriz", "mercado"), "Estrada Real"),
    ("Pinhal Alto", 185, "madeira", (), "Caminho das Tropas"),
    ("Ouro Frio", 215, "serra", (), "Caminho do Ouro"),
    ("Barro Rubro", 180, "barro", ("mercado",), "Estrada do Barro"),
    ("Cruz do Sertão", 215, "sertao", ("mercado", "feira"), "Estrada das Boiadas"),
    ("Porto das Dunas", 225, "porto", ("mercado", "forte", "farol"), "Rota do Sal"),
    ("Carnaubal", 170, "agua", (), "Passagem das Águas"),
    ("Clareira Grande", 165, "mata", ("arvoreMae",), "Picada da Mata"),
]
VILAS = [
    ["Pouso do Tropeiro", "Curral Velho", "Três Porteiras", "Arraial do Pequi", "Boa Esperança"],
    ["Geada", "Gralha Azul", "Erval Velho", "Tropa Nova", "Pinhão"],
    ["Cascalho", "Lavra Nova", "Neblina", "Pedra Menina", "Véu de Prata"],
    ["Olaria", "Morro Vermelho", "Boqueirão", "Veredinha", "Paredão"],
    ["Umbuzeiro", "Poço Salgado", "Carcará", "Cacimba Funda", "Ossada"],
    ["Rancho das Redes", "Duna Alta", "Cajueiro", "Barra Mansa", "Água Doce"],
    ["Piracema", "Tuiuiú", "Capão das Garças", "Boca da Vazante", "Jacaré"],
    ["Sapopema", "Castanhal", "Igarapé Preto", "Cipó", "Folha Larga"],
]
ESTILO_VILA = ["colonial", "madeira", "serra", "barro", "sertao", "porto", "agua", "mata"]


# ---------------------------------------------------------------- ruido
def ruido(x, y, semente):
    """Ruido de gradiente 2D em aproximadamente [-1, 1]."""
    xi, yi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    xf, yf = x - xi, y - yi
    u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
    v = yf * yf * yf * (yf * (yf * 6 - 15) + 10)

    def canto(ix, iy, dx, dy):
        h = (ix * 374761393 + iy * 668265263 + semente * 974711) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        ang = ((h ^ (h >> 16)) & 0xFFFF) / 65536.0 * 2 * np.pi
        return np.cos(ang) * dx + np.sin(ang) * dy

    a = canto(xi, yi, xf, yf)
    b = canto(xi + 1, yi, xf - 1, yf)
    c = canto(xi, yi + 1, xf, yf - 1)
    d = canto(xi + 1, yi + 1, xf - 1, yf - 1)
    return ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v) * 1.5


def fbm(x, y, freq, semente, oitavas=5, crista=False):
    soma, amp, total = np.zeros_like(x), 1.0, 0.0
    for i in range(oitavas):
        r = ruido(x * freq, y * freq, semente + i * 31)
        soma += amp * ((1 - np.abs(r) * 2) if crista else r)
        total += amp
        amp *= 0.5
        freq *= 2.03
    return soma / total


def suave(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- relevo
def gerar_relevo():
    eixo = (np.arange(N) + 0.5) / N * 2 - 1
    x, y = np.meshgrid(eixo, eixo)
    s = SEMENTE * 1000

    # continente: quadrado arredondado com a costa recortada por ruido
    raio = (np.abs(x) ** 3 + np.abs(y) ** 3) ** (1 / 3)
    costa = 0.84 - raio + 0.20 * fbm(x, y, 2.2, s + 1) + 0.05 * fbm(x, y, 9, s + 2)
    costa = np.minimum(costa, (0.985 - np.maximum(np.abs(x), np.abs(y))) * 2)

    # regioes: voronoi com coordenadas distorcidas e pesos misturados na borda
    wx = x + 0.13 * fbm(x, y, 2.6, s + 3) + 0.03 * fbm(x, y, 11, s + 4)
    wy = y + 0.13 * fbm(x, y, 2.6, s + 5) + 0.03 * fbm(x, y, 11, s + 6)
    dist = np.stack([np.hypot(wx - cx, wy - cy) for _, _, (cx, cy), _ in REGIOES])
    regiao = dist.argmin(0)
    pesos = np.exp(-(dist - dist.min(0)) / 0.045)
    pesos /= pesos.sum(0)

    n1, n2 = fbm(x, y, 4, s + 10), fbm(x, y, 10, s + 11)
    crista = fbm(x, y, 3.4, s + 12, 6, crista=True)
    mesas = suave(0.02, 0.10, fbm(x, y, 5.5, s + 13, 4))
    mesas2 = suave(0.16, 0.22, fbm(x, y, 5.5, s + 13, 4))
    dunas = np.abs(ruido(x * 46 + 3 * n1, y * 20 + 2 * n2, s + 14))
    inselberg = suave(0.34, 0.50, fbm(x, y, 9, s + 15, 2))
    alturas = np.stack([
        62 + 55 * n1 + 22 * n2,
        185 + 130 * n1 + 50 * n2,
        240 + 620 * np.clip(crista, -0.25, 1) ** 1 + 60 * n2,
        95 + 35 * n2 + 165 * mesas + 110 * mesas2,
        88 + 35 * n1 + 12 * n2 + 170 * inselberg,
        13 + 30 * (1 - dunas * 1.6) + 12 * n1,
        6 + 9 * n1 + 7 * n2,
        48 + 60 * n1 + 25 * n2,
    ])
    h = (alturas * pesos).sum(0)
    subida = suave(0, 0.16, costa)
    h = np.where(costa > 0, 1.5 + np.maximum(h, 0.5) * subida, np.maximum(costa * 420, -120))

    # lagoas em terreno baixo: entre as dunas e no alagado
    r_lag = fbm(x, y, 26, s + 20, 2)
    areal = regiao == 5
    alag = regiao == 6
    lagoa = (costa > 0.05) & (((r_lag > 0.20) & areal) | ((r_lag > 0.12) & alag))
    return h, regiao, costa, lagoa


# ---------------------------------------------------------------- utilidades de grade
VIZ = [(-1, 0, 1.0), (1, 0, 1.0), (0, -1, 1.0), (0, 1, 1.0),
       (-1, -1, 1.414), (-1, 1, 1.414), (1, -1, 1.414), (1, 1, 1.414)]
SALTOS = VIZ + [(a, b * 2, 2.236) for a in (-1, 1) for b in (-1, 1)] + [(a * 2, b, 2.236) for a in (-1, 1) for b in (-1, 1)]


def mundo(i, j, n=N):
    return ((j + 0.5) / n - 0.5) * LADO, ((i + 0.5) / n - 0.5) * LADO


def celula(x, z, n=N):
    return min(max(int((z / LADO + 0.5) * n), 0), n - 1), min(max(int((x / LADO + 0.5) * n), 0), n - 1)


def distancia(mascara, voltas=40):
    """Distancia aproximada em metros ate a mascara, limitada a `voltas` celulas."""
    d = np.where(mascara, 0.0, 1e6)
    for _ in range(voltas):
        e = np.pad(d, 1, constant_values=1e6)
        for di, dj, w in VIZ:
            d = np.minimum(d, e[1 + di:N + 1 + di, 1 + dj:N + 1 + dj] + w)
    return np.minimum(d, voltas) * CELULA


def media_caixa(a, r):
    s = np.pad(np.pad(a.astype(float), r, mode="edge").cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    k = 2 * r + 1
    return (s[k:, k:] - s[:-k, k:] - s[k:, :-k] + s[:-k, :-k]) / k ** 2


def amostra(a, x, z):
    """Le uma grade em metros, com interpolacao bilinear."""
    fx = np.clip((np.asarray(x) / LADO + 0.5) * N - 0.5, 0, N - 1.001)
    fz = np.clip((np.asarray(z) / LADO + 0.5) * N - 0.5, 0, N - 1.001)
    i, j = fz.astype(int), fx.astype(int)
    u, v = fx - j, fz - i
    return (a[i, j] * (1 - u) + a[i, j + 1] * u) * (1 - v) + (a[i + 1, j] * (1 - u) + a[i + 1, j + 1] * u) * v


def alisar(p, sigma):
    """Media gaussiana ao longo de uma linha (n x k), com as pontas presas."""
    n = len(p)
    if n < 4:
        return p.copy()
    r = int(min(max(1, round(sigma * 3)), n - 2))
    g = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    g /= g.sum()
    q = np.concatenate([2 * p[0] - p[r:0:-1], p, 2 * p[-1] - p[-2:-r - 2:-1]])
    q = np.stack([np.convolve(q[:, k], g, "valid") for k in range(p.shape[1])], 1)
    q[0], q[-1] = p[0], p[-1]
    return q


def reamostrar(p, passo):
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p[:, :2], axis=0).T))])
    if d[-1] < passo:
        return p[[0, -1]]
    s = np.linspace(0, d[-1], max(2, int(round(d[-1] / passo)) + 1))
    return np.stack([np.interp(s, d, p[:, k]) for k in range(p.shape[1])], 1)


# ---------------------------------------------------------------- lagoas
def assentar_lagoas(h, lagoa):
    """Cada lagoa ganha um nivel de agua, fundo que aprofunda para o meio e margem acima do nivel."""
    nivel = np.full((N, N), np.nan)
    falta = lagoa.copy()
    for i0, j0 in zip(*np.nonzero(falta)):
        if not falta[i0, j0]:
            continue
        falta[i0, j0] = False
        pilha, celulas = [(i0, j0)], []
        while pilha:
            i, j = pilha.pop()
            celulas.append((i, j))
            for p, q in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                if 0 <= p < N and 0 <= q < N and falta[p, q]:
                    falta[p, q] = False
                    pilha.append((p, q))
        if len(celulas) >= 7:
            ii, jj = np.array(celulas).T
            nivel[ii, jj] = max(np.quantile(h[ii, jj], 0.15), 1.0)
    tem = ~np.isnan(nivel)
    fundo = distancia(~tem, 8) / CELULA
    margem = np.full((N, N), -1e9)
    e = np.pad(np.where(tem, nivel, -1e9), 1, constant_values=-1e9)
    for di, dj, _ in VIZ:
        margem = np.maximum(margem, e[1 + di:N + 1 + di, 1 + dj:N + 1 + dj])
    seco = np.maximum(h, np.where(margem > -1e8, margem + 0.7, h))
    return np.where(tem, nivel - np.minimum(0.5 + 0.8 * fundo, 4.5), seco), nivel


# ---------------------------------------------------------------- escolha de lugares
def posicionar_lumes(h, molhado):
    lumes = []
    for _, _, (cx, cy), _ in REGIOES:
        ci, cj, r = int((cy + 1) / 2 * N), int((cx + 1) / 2 * N), 40
        bloco = h[ci - r:ci + r, cj - r:cj + r].copy()
        bloco[molhado[ci - r:ci + r, cj - r:cj + r]] = -999
        i, j = np.unravel_index(bloco.argmax(), bloco.shape)
        lumes.append(mundo(ci - r + i, cj - r + j))
    return lumes


def escolher_sitios(h, regiao, nivel, lumes):
    """Um sitio plano por cidade, perto do Grande Lume; depois as vilas, espalhadas."""
    gz, gx = np.gradient(h, CELULA)
    decl = np.hypot(gx, gz)
    lago, mar = ~np.isnan(nivel), h <= 0.3
    xs = ((np.arange(N) + 0.5) / N - 0.5) * LADO
    d_mar = distancia(mar)
    X, Z = np.meshgrid(xs, xs)
    sitios = []
    for r, (nome, raio, estilo, marcos, _) in enumerate(CIDADES):
        k = int(raio / CELULA)
        outra = media_caixa(regiao != r, k)
        agua, perto = media_caixa(lago | mar, k), media_caixa(lago | mar, 4)
        dl = np.hypot(X - lumes[r][0], Z - lumes[r][1])
        custo = media_caixa(decl, k) * 9 + outra * 12 + np.abs(dl - raio - 260) / (9000 if estilo == "porto" else 1700)
        if estilo == "agua":
            custo += np.abs(agua - 0.20) * 8 + perto * 20
        else:
            custo += agua * 9 + perto * 6
        if estilo == "porto":
            custo += np.abs(d_mar - raio) / 18
        custo[(dl < raio + 120) | (d_mar < raio * 0.8)] = 1e9
        i, j = np.unravel_index(custo.argmin(), custo.shape)
        sitios.append(dict(nome=nome, tipo="cidade", r=r, raio=raio, estilo=estilo, marcos=marcos, x=X[i, j], z=Z[i, j]))
    rng = np.random.default_rng(SEMENTE + 5)
    perto, plano = media_caixa(lago | mar, 6), media_caixa(decl, 5)
    for r, nomes in enumerate(VILAS):
        ii, jj = np.nonzero((regiao == r) & (perto < (0.10 if r in (5, 6) else 0.01)) & (d_mar > 160))
        feitas, limite = 0, 0.10 if r not in (2, 3) else 0.2
        for t, q in enumerate(rng.permutation(len(ii))):
            if feitas == len(nomes):
                break
            x, z = X[ii[q], jj[q]], Z[ii[q], jj[q]]
            if plano[ii[q], jj[q]] > limite * (1 + t / 4000) or math.hypot(x - lumes[r][0], z - lumes[r][1]) < 420:
                continue
            if any(math.hypot(x - s["x"], z - s["z"]) < (1080 if s["tipo"] == "vila" else 880 + s["raio"]) for s in sitios):
                continue
            sitios.append(dict(nome=nomes[feitas], tipo="vila", r=r, raio=float(rng.uniform(74, 96)),
                               estilo=ESTILO_VILA[r], marcos=(), x=x, z=z))
            feitas += 1
    return sitios


def aplainar(h, nivel, sitios):
    """Deixa o chao de cada povoado numa rampa suave, sem apagar o relevo em volta."""
    xs = ((np.arange(N) + 0.5) / N - 0.5) * LADO
    d_mar = distancia(h <= 0.2, 12)
    for s in sitios:
        raio = s["raio"]
        fora = raio * (1.9 if s["tipo"] == "cidade" else 2.2)
        i0, j0 = celula(s["x"], s["z"])
        k = int(fora / CELULA) + 2
        I, J = slice(max(i0 - k, 0), i0 + k + 1), slice(max(j0 - k, 0), j0 + k + 1)
        X, Z = np.meshgrid(xs[J] - s["x"], xs[I] - s["z"])
        d, b = np.hypot(X, Z), h[I, J]
        lago = ~np.isnan(nivel[I, J])
        if s["estilo"] != "agua":                      # nada de lagoa dentro do povoado
            some = lago & (d < raio * 1.25)
            b = np.where(some, np.nan_to_num(nivel[I, J]) + 1.0, b)
            nivel[I, J] = np.where(some, np.nan, nivel[I, J])
            lago &= ~some
        usa = (d < raio * 1.2) & ~lago & (b > 0.5)
        A = np.stack([X[usa], Z[usa], np.ones(usa.sum())], 1)
        a, c, e = np.linalg.lstsq(A, b[usa], rcond=None)[0]
        incl, lim = math.hypot(a, c), 0.085 if s["estilo"] == "serra" else 0.045
        if incl > lim:
            a, c = a * lim / incl, c * lim / incl
        alvo = a * X + c * Z + e
        alvo = np.maximum(alvo + np.clip(b - alvo, -5, 5) * 0.28, 3.2)
        if lago.any():
            alvo = np.maximum(alvo, np.nanmax(np.where(d < raio * 1.6, nivel[I, J], np.nan)) + 0.9 if (lago & (d < raio * 1.6)).any() else 3.2)
        t = suave(fora, raio * 1.12, d) * suave(0, 48, d_mar[I, J]) * ~lago
        h[I, J] = b * (1 - t) + alvo * t
    return h


# ---------------------------------------------------------------- rios
def gerar_rios(h, nivel, sitios):
    """Inunda do mar para dentro (priority-flood), soma a agua rio acima e devolve linhas.

    Cada ponto de um rio: x, z, nivel da agua, largura, 1 se esta dentro de uma lagoa.
    """
    m = N // 2
    baixo = np.where(np.isnan(nivel), h, nivel).reshape(m, 2, m, 2).mean((1, 3))
    xs = ((np.arange(m) + 0.5) / m - 0.5) * LADO
    X, Z = np.meshgrid(xs, xs)
    alt = baixo + np.random.default_rng(SEMENTE).random((m, m)) * 2.2 + 2.0 * fbm(X / 260, Z / 260, 1, SEMENTE + 400, 2)
    for s in sitios:                                   # o rio contorna os povoados
        alt += 40 * suave(s["raio"] * 1.3, s["raio"] * 1.05, np.hypot(X - s["x"], Z - s["z"]))
    mar = baixo <= 0
    alt = alt.tolist()
    visto, destino, cheia = mar.tolist(), [-1] * (m * m), [0.0] * (m * m)
    fila = [(alt[i][j], int(i * m + j)) for i, j in zip(*np.nonzero(mar))]
    heapq.heapify(fila)
    ordem = []
    while fila:
        a, c = heapq.heappop(fila)
        ordem.append(c)
        cheia[c] = a
        i, j = divmod(c, m)
        for di, dj, _ in VIZ:
            p, q = i + di, j + dj
            if 0 <= p < m and 0 <= q < m and not visto[p][q]:
                visto[p][q] = True
                destino[p * m + q] = c
                heapq.heappush(fila, (max(a, alt[p][q]), p * m + q))
    fluxo = [1] * (m * m)
    for c in reversed(ordem):
        if destino[c] >= 0:
            fluxo[destino[c]] += fluxo[c]
    km2, no_mar, sobe = (LADO / m / 1000) ** 2, mar.ravel(), {}
    for c in ordem:
        if destino[c] >= 0 and not no_mar[c] and fluxo[c] * km2 > 1.7:
            sobe.setdefault(destino[c], []).append(c)
    nivel_m = np.where(np.isnan(nivel), -1e9, nivel).reshape(m, 2, m, 2).max((1, 3)).ravel()
    rios, pilha = [], [(c, q) for c, l in sobe.items() if no_mar[c] for q in l]
    while pilha:                                       # da foz para a nascente, seguindo o braco maior
        linha = list(pilha.pop())
        while linha[-1] in sobe:
            filhos = sorted(sobe[linha[-1]], key=lambda q: -fluxo[q])
            pilha += [(linha[-1], q) for q in filhos[1:]]
            linha.append(filhos[0])
        if len(linha) < 9:
            continue
        p = np.array([(*mundo(*divmod(c, m), m),
                       nivel_m[c] if nivel_m[c] > -1e8 else 0.0 if no_mar[c] else cheia[c] - 1.3,
                       min(4.5 + 3.0 * (fluxo[c] * km2) ** 0.5, 26), nivel_m[c] > -1e8) for c in linha[::-1]], float)
        p[:, 2] = np.minimum.accumulate(p[:, 2])
        p[:, :2] = alisar(p[:, :2], 1.6)
        p = reamostrar(p, 13)
        s = np.arange(len(p)) * 13.0
        t = np.gradient(p[:, :2], axis=0)
        t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]
        fase = len(rios) * 1.7
        onda = (np.sin(s / 47 + fase) + 0.7 * np.sin(s / 23 + 2 * fase)) * 5.5 * suave(0, 60, s) * suave(0, 60, s[-1] - s) * (1 - p[:, 4])
        p[:, 0] -= t[:, 1] * onda
        p[:, 1] += t[:, 0] * onda
        p[:, 2] = np.maximum(np.minimum.accumulate(alisar(p[:, 2:3], 3)[:, 0]), 0.0)
        p[:, 3] *= 0.55 + 0.45 * suave(0, 160, s)
        rios.append(p)
    return rios


# ---------------------------------------------------------------- estradas
LARGURA = [7.0, 4.6, 1.9]      # estrada real, vicinal, trilha


class Rede:
    M = 256

    def __init__(self, h, nivel, rios, sitios):
        m, k = self.M, N // self.M
        self.h, self.nivel, self.sitios, self.rios = h, nivel, sitios, rios
        self.alt = h.reshape(m, k, m, k).mean((1, 3)).tolist()
        mol = (~np.isnan(nivel)).astype(float) * 9
        for p in rios:
            for x, z in p[:, :2]:
                mol[celula(x, z)] = max(mol[celula(x, z)], 5)
        mol = mol.reshape(m, k, m, k).mean((1, 3))
        mol += (h <= 1.0).reshape(m, k, m, k).mean((1, 3)) * 30
        self.mol = mol.tolist()
        self.tem = [[False] * m for _ in range(m)]
        self.trechos, self.linhas = [], []

    def caminho(self, a, alvo=None, limite=1e18):
        """A* ate `alvo`, ou ate a estrada mais proxima quando `alvo` e None."""
        m, passo, alt, mol, tem = self.M, LADO / self.M, self.alt, self.mol, self.tem
        falta = (lambda c: 0.42 * math.hypot(c[0] - alvo[0], c[1] - alvo[1])) if alvo else (lambda c: 0.0)
        custo, veio, fila = {a: 0.0}, {}, [(falta(a), 0.0, a)]
        while fila:
            _, g, c = heapq.heappop(fila)
            if g > custo[c]:
                continue
            if c == alvo or (alvo is None and tem[c[0]][c[1]]):
                cam = [c]
                while cam[-1] in veio:
                    cam.append(veio[cam[-1]])
                return cam[::-1]
            if g > limite:
                return None
            i, j = c
            for di, dj, d in SALTOS:
                p, q = i + di, j + dj
                if not (0 <= p < m and 0 <= q < m) or alt[p][q] <= 0.8:
                    continue
                w = d * (1 + 42 * (abs(alt[p][q] - alt[i][j]) / (passo * d)) ** 1.4 + mol[p][q])
                if tem[p][q] and tem[i][j]:
                    w *= 0.42
                if g + w < custo.get((p, q), 1e18):
                    custo[p, q] = g + w
                    veio[p, q] = c
                    heapq.heappush(fila, (g + w + falta((p, q)), g + w, (p, q)))
        return None

    def ligar(self, a, b, tipo, nome, limite=1e18, ponta=None):
        """Abre estrada de `a` (x, z) ate `b` (x, z), ou ate a rede. Guarda so os trechos novos."""
        cam = self.caminho(celula(*a, self.M), celula(*b, self.M) if b is not None else None, limite)
        if not cam:
            return False
        i = 0
        while i < len(cam):                            # corta cotovelos: o caminho que volta para perto de si mesmo
            for j in range(min(i + 14, len(cam) - 1), i + 2, -1):
                if math.hypot(cam[i][0] - cam[j][0], cam[i][1] - cam[j][1]) < 1.5:
                    del cam[i + 1:j]
                    break
            i += 1
        atual, novos = [cam[0]], []
        for c, d in zip(cam, cam[1:]):
            if self.tem[c[0]][c[1]] and self.tem[d[0]][d[1]]:
                if len(atual) > 1:
                    novos.append(atual)
                atual = [d]
            else:
                atual.append(d)
        if len(atual) > 1:
            novos.append(atual)
        if len(cam) == 1:
            novos = [cam]
        for c in cam:
            self.tem[c[0]][c[1]] = True
        for t in novos:
            self.trechos.append(dict(cel=t, tipo=tipo, nome=nome, ponta=ponta if t[0] == cam[0] else None))
        return True

    def dono(self, x, z):
        for k, s in enumerate(self.sitios):
            if math.hypot(x - s["x"], z - s["z"]) < s["raio"] * 1.1 + 14:
                return k
        return -1

    def grudar(self, p):
        """Ponto mais proximo nas estradas prontas: (distancia, x, z)."""
        melhor = (1e18, p[0], p[1])
        for l in self.linhas:
            q = l["p"]
            a, d = q[:-1, :2], np.diff(q[:, :2], axis=0)
            t = np.clip(((p - a) * d).sum(1) / np.maximum((d * d).sum(1), 1e-6), 0, 1)
            c = a + d * t[:, None]
            e = np.hypot(*(p - c).T)
            k = e.argmin()
            if e[k] < melhor[0]:
                melhor = (e[k], *c[k])
        return melhor

    def finalizar(self, trecho, portas):
        """Corta o trecho na entrada dos povoados, gruda as pontas nas portas ou nas estradas prontas e alisa."""
        pts = [np.array(mundo(*c, self.M)) for c in trecho["cel"]]
        if trecho["ponta"] is not None:
            pts[0] = np.array(trecho["ponta"], float)
        donos = [self.dono(*p) for p in pts]
        i = 0
        while i < len(pts):
            if donos[i] >= 0:
                i += 1
                continue
            f = i
            while f + 1 < len(pts) and donos[f + 1] < 0:
                f += 1
            linha = pts[i:f + 1]
            if i > 0:
                linha = [self.porta(donos[i - 1], linha[0], portas)] + linha
            elif trecho["ponta"] is None:
                linha = [np.array(self.grudar(linha[0])[1:])] + linha[1:]
            if f + 1 < len(pts):
                linha = linha + [self.porta(donos[f + 1], linha[-1], portas)]
            elif self.linhas and not (len(linha) == 1 and trecho["ponta"] is not None):
                linha = linha[:-1] + [np.array(self.grudar(linha[-1])[1:])]
            elif self.linhas:
                linha = linha + [np.array(self.grudar(linha[-1])[1:])]
            i = f + 1
            self.gravar(linha, trecho)
        # vila encostada numa estrada ja pronta: liga a porta direto nela
        if trecho["tipo"] == 1 and trecho["ponta"] is None and set(donos) == {donos[0]}:
            s = self.sitios[donos[0]]
            alvo = self.grudar(np.array([s["x"], s["z"]]))
            if alvo[0] < 1e17:
                q = np.array(alvo[1:])
                self.gravar([self.porta(donos[0], q, portas), q], trecho)

    def porta(self, k, p, portas):
        s = np.array([self.sitios[k]["x"], self.sitios[k]["z"]])
        r = (p - s) / max(np.hypot(*(p - s)), 1e-6)
        return np.array(min(portas[k], key=lambda q: np.hypot(*(p - q)) - 0.9 * float((np.array(q) - s) @ r)))

    def gravar(self, linha, trecho):
        p = np.array(linha)
        if len(p) < 2 or np.hypot(*np.diff(p, axis=0).T).sum() < 12:
            return
        p = reamostrar(alisar(reamostrar(p, 18), (4.5, 3.6, 2.6)[trecho["tipo"]]), 16)
        y = amostra(self.h, *p.T)
        self.linhas.append(dict(t=trecho["tipo"], nome=trecho["nome"], p=np.column_stack([p, alisar(y[:, None], 3.5)])))

    def pontes(self):
        """Onde uma estrada cruza um rio nasce uma ponte; perto de lagoa a estrada sobe num aterro."""
        pontes = []
        rs = np.concatenate([np.column_stack([r[:-1, :2], r[1:, :2], r[:-1, 2], r[:-1, 3]]) for r in self.rios])
        rs = rs[np.concatenate([(r[:-1, 4] < 0.5) & (r[1:, 4] < 0.5) for r in self.rios])]
        ex, ez = rs[:, 2] - rs[:, 0], rs[:, 3] - rs[:, 1]
        alto = np.pad(np.where(np.isnan(self.nivel), -50.0, self.nivel), 1, constant_values=-50)
        alto = np.max([alto[1 + a:N + 1 + a, 1 + b:N + 1 + b] for a in (-1, 0, 1) for b in (-1, 0, 1)], 0)
        for l in self.linhas:
            p = l["p"]
            p[:, 2] = np.maximum(p[:, 2], [alto[celula(x, z)] + 1.1 for x, z in p[:, :2]])
            for (x1, z1, _), (x2, z2, _) in list(zip(p.copy(), p[1:].copy())):
                dx, dz = x2 - x1, z2 - z1
                det = dx * ez - dz * ex
                det = np.where(np.abs(det) < 1e-6, 1e-6, det)
                t = ((rs[:, 0] - x1) * ez - (rs[:, 1] - z1) * ex) / det
                u = ((rs[:, 0] - x1) * dz - (rs[:, 1] - z1) * dx) / det
                for q in np.nonzero((t >= 0) & (t < 1) & (u >= 0) & (u < 1))[0]:
                    x, z = x1 + dx * t[q], z1 + dz * t[q]
                    if any(math.hypot(x - b[0], z - b[1]) < 45 for b in pontes):
                        continue
                    seno = max(abs(det[q]) / (math.hypot(dx, dz) * math.hypot(ex[q], ez[q]) + 1e-9), 0.45)
                    comp = min(rs[q, 5] / seno + 11, 52)
                    d = np.hypot(p[:, 0] - x, p[:, 1] - z)
                    y = max(rs[q, 4] + 1.9, float(np.mean(p[d < comp / 2 + 18, 2])))
                    f = suave(comp / 2 + 70, comp / 2 + 8, d)
                    p[:, 2] = p[:, 2] * (1 - f) + y * f
                    pontes.append([round(float(x), 1), round(float(z), 1), round(math.atan2(dx, dz), 3), round(LARGURA[l["t"]] + 1.4, 1),
                                   round(float(comp), 1), round(float(y), 2), l["t"], round(float(rs[q, 4]), 2)])
        return pontes


class Terreno:
    """O que o tracado dos povoados precisa saber do chao em volta."""

    def __init__(self, h, nivel, rios):
        self.h = h
        gz, gx = np.gradient(h, CELULA)
        self.decl = np.hypot(gx, gz)
        self.d_mar = distancia(h <= 0.1)
        self.d_agua = np.minimum(distancia(~np.isnan(nivel), 10), self.d_mar)
        self.rios = np.concatenate([np.column_stack([r[:-1, :2], r[1:, :2], r[:-1, 3] / 2]) for r in rios])

    def recorte(self, x, z, raio):
        t = object.__new__(Terreno)
        t.__dict__.update(self.__dict__)
        t.rios = self.rios[np.hypot(self.rios[:, 0] - x, self.rios[:, 1] - z) < raio]
        return t

    def altura(self, x, z):
        return float(amostra(self.h, x, z))

    def declive(self, x, z):
        return float(amostra(self.decl, x, z))

    def mar_perto(self, x, z):
        return float(amostra(self.d_mar, x, z))

    def agua_perto(self, x, z):
        d = float(amostra(self.d_agua, x, z)) - 9
        if len(self.rios):
            d = min(d, float((dist_seg(x, z, self.rios) - self.rios[:, 4]).min()))
        return d


def planejar_rede(h, nivel, rios, sitios, lumes):
    """Estradas reais entre cidades (arvore minima e alguns lacos), depois vilas, depois Grandes Lumes."""
    rede = Rede(h, nivel, rios, sitios)
    cid = [s for s in sitios if s["tipo"] == "cidade"]
    pos = np.array([(s["x"], s["z"]) for s in cid])
    D = np.hypot(*(pos[:, None] - pos[None]).transpose(2, 0, 1))
    G = np.full_like(D, 1e9)
    np.fill_diagonal(G, 0)
    dentro, elos = {0}, []

    def incluir(a, b):
        nonlocal G
        elos.append((a, b))
        G = np.minimum(G, np.minimum(G[:, [a]] + D[a, b] + G[[b], :], G[:, [b]] + D[a, b] + G[[a], :]))
    while len(dentro) < len(cid):
        a, b = min(((a, b) for a in dentro for b in range(len(cid)) if b not in dentro), key=lambda e: D[e])
        dentro.add(b)
        incluir(a, b)
    for _ in range(3):                                 # lacos: onde a volta e grande demais
        a, b = max(((a, b) for a in range(len(cid)) for b in range(a)), key=lambda e: G[e] / D[e] if D[e] < 8200 else 0)
        if G[a, b] / D[a, b] < 1.5:
            break
        incluir(a, b)
    for a, b in elos:
        rede.ligar(pos[a], pos[b], 0, CIDADES[b if b else a][4])
    vilas = [s for s in sitios if s["tipo"] == "vila"]
    for s in sorted(vilas, key=lambda s: min(np.hypot(*(pos - (s["x"], s["z"])).T))):
        rede.ligar((s["x"], s["z"]), None, 1, "Estrada de " + s["nome"])
    for a, s in enumerate(vilas):                      # atalhos entre vilas vizinhas
        perto = sorted(vilas, key=lambda q: math.hypot(q["x"] - s["x"], q["z"] - s["z"]))[1:3]
        for q in perto[:1 + a % 2]:
            if math.hypot(q["x"] - s["x"], q["z"] - s["z"]) < 2500:
                rede.ligar((s["x"], s["z"]), (q["x"], q["z"]), 1, "Estrada de " + q["nome"])
    for l in lumes:
        rede.ligar(l, None, 1, "Subida do Lume", ponta=l)
    return rede


def espalhar_lugares(h, regiao, lumes, sitios, terreno, minimo=620):
    """Amostragem de Poisson: nenhum lugar a menos de 620 m de outro."""
    rng = np.random.default_rng(SEMENTE + 99)
    tipos = [("ruina", 0.27), ("caverna", 0.18), ("acampamento", 0.23), ("lume_menor", 0.15), ("marco", 0.17)]
    nomes, probs = [t for t, _ in tipos], np.array([p for _, p in tipos])
    pts, grade = [], {}

    def guarda(p):
        grade.setdefault((int(p[0] // minimo), int(p[1] // minimo)), []).append(p)
    for q, (x, z) in enumerate(lumes):
        pts.append((x, z, "grande_lume", q))
        guarda(pts[-1])
    for s in sitios:
        if s["tipo"] == "vila":
            guarda((s["x"], s["z"]))
    for x, z in (rng.random((60000, 2)) - 0.5) * LADO:
        i, j = celula(x, z)
        if h[i, j] < 2.5 or terreno.d_agua[i, j] < 40:
            continue
        gx, gz = int(x // minimo), int(z // minimo)
        if any((x - a[0]) ** 2 + (z - a[1]) ** 2 < minimo ** 2
               for u in (-1, 0, 1) for v in (-1, 0, 1) for a in grade.get((gx + u, gz + v), ())):
            continue
        if any(math.hypot(x - s["x"], z - s["z"]) < s["raio"] * 1.5 + 260 for s in sitios if s["tipo"] == "cidade"):
            continue
        if terreno.agua_perto(x, z) < 30:
            continue
        pts.append((x, z, nomes[rng.choice(len(nomes), p=probs)], int(regiao[i, j])))
        guarda(pts[-1])
    return pts


# ---------------------------------------------------------------- saida
def png(img):
    a, l = img.shape[:2]
    bruto = np.concatenate([np.zeros((a, 1), np.uint8), img.reshape(a, -1)], 1).tobytes()

    def bloco(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return (b"\x89PNG\r\n\x1a\n" + bloco(b"IHDR", struct.pack(">IIBBBBB", l, a, 8, 2, 0, 0, 0))
            + bloco(b"IDAT", zlib.compress(bruto, 9)) + bloco(b"IEND", b""))


def em_png(a, extra):
    """Grade em metros -> PNG: altura = (R * 256 + G) / 32 - 200, e `extra` no canal B."""
    v = np.clip((a + 200) * 32, 0, 65535).astype(np.uint16)
    return "data:image/png;base64," + base64.b64encode(png(np.stack([v >> 8, v & 255, extra], -1).astype(np.uint8))).decode()


def por_estrada(rede, origem, destinos):
    """Distancia por estrada, em km, da origem a cada destino (None se nao ha ligacao)."""
    m, passo = rede.M, LADO / rede.M / 1000
    a = celula(*origem, m)
    dist, fila = {a: 0.0}, [(0.0, a)]
    while fila:
        g, c = heapq.heappop(fila)
        if g > dist[c]:
            continue
        for di, dj, d in SALTOS:
            q = (c[0] + di, c[1] + dj)
            if 0 <= q[0] < m and 0 <= q[1] < m and rede.tem[q[0]][q[1]] and g + d * passo < dist.get(q, 1e9):
                dist[q] = g + d * passo
                heapq.heappush(fila, (g + d * passo, q))
    return [dist.get(celula(*p, m)) for p in destinos]


def passarelas(p, nivel):
    """Na cidade do alagado, o pedaco de rua que passa sobre a agua vira passarela de madeira."""
    for r in p.ruas:
        for (x1, z1), (x2, z2) in zip(r["p"], r["p"][1:]):
            i, j = celula((x1 + x2) / 2, (z1 + z2) / 2)
            v = nivel[max(i - 1, 0):i + 2, max(j - 1, 0):j + 2]
            if not np.isnan(v).all():
                p.pisos.append([(x1 + x2) / 2, (z1 + z2) / 2, math.atan2(x2 - x1, z2 - z1), r["l"],
                                math.hypot(x2 - x1, z2 - z1) + 0.8, float(np.nanmax(v)) + 0.95])


def cais(p, h, terreno):
    """Da porta mais proxima do mar para dentro dele, com barcos amarrados."""
    x0, z0 = min(p.portas, key=lambda q: terreno.mar_perto(*q))
    alt = lambda a, s: float(amostra(h, x0 + math.cos(a) * s, z0 + math.sin(a) * s))
    a = min(np.arange(0, 6.283, 0.05), key=lambda a: alt(a, 150) + alt(a, 220))
    ini = next((s for s in range(0, 400, 4) if alt(a, s) < 1.2), None)
    if ini is None:
        return
    c, s, rumo = math.cos(a), math.sin(a), math.atan2(math.cos(a), math.sin(a))
    for d in range(ini - 6, ini + 74, 8):
        p.pisos.append([x0 + c * (d + 4), z0 + s * (d + 4), rumo, 5.0, 8.2, 1.9])
    for q, d in enumerate(range(ini + 14, ini + 74, 14)):
        lado = 1 if q % 2 else -1
        p.por("barco" if q % 2 else "canoa", x0 + c * d - s * lado * 7, z0 + s * d + c * lado * 7, rumo + 0.15 * lado)


def por_placas(rede):
    """Uma placa perto de cada encontro de estradas."""
    placas = []
    for l in rede.linhas:
        if l["t"] == 2:
            continue
        for p in (l["p"], l["p"][::-1]):
            x, z = p[0, :2]
            if rede.dono(x, z) >= 0 or any(math.hypot(x - q[0], z - q[1]) < 60 for q in placas):
                continue
            t = p[1, :2] - p[0, :2]
            t = t / max(np.hypot(*t), 1e-6)
            placas.append([round(float(x + t[0] * 8 - t[1] * 5.2), 1), round(float(z + t[1] * 8 + t[0] * 5.2), 1),
                           round(math.atan2(-t[0], -t[1]), 2)])
    return placas


def main():
    t0 = time.time()

    def marca(t):
        print("%5.1f s  %s" % (time.time() - t0, t), flush=True)
    h, regiao, _, lagoa = gerar_relevo()
    h, nivel = assentar_lagoas(h, lagoa & (h > 0))
    lumes = posicionar_lumes(h, ~np.isnan(nivel))
    sitios = escolher_sitios(h, regiao, nivel, lumes)
    h = aplainar(h, nivel, sitios)
    marca("relevo, lagoas e %d povoados escolhidos" % len(sitios))
    rios = gerar_rios(h, nivel, sitios)
    marca("%d rios" % len(rios))
    rede = planejar_rede(h, nivel, rios, sitios, lumes)
    terreno = Terreno(h, nivel, rios)
    lugares = espalhar_lugares(h, regiao, lumes, sitios, terreno)
    sorte = np.random.default_rng(SEMENTE + 17)
    for x, z, t, _ in lugares:
        if t != "grande_lume" and sorte.random() < (0.75 if t == "lume_menor" else 0.4):
            rede.ligar((x, z), None, 2, "", limite=24, ponta=(x, z))
    marca("%d trechos de estrada, %d lugares" % (len(rede.trechos), len(lugares)))

    povoados = []
    for k, s in enumerate(sitios):                     # o eixo aponta para a primeira estrada que chega
        chegada = (mundo(*c, rede.M) for t in rede.trechos for c in t["cel"])
        chegada = next(((x, z) for x, z in chegada if s["raio"] * 0.8 < math.hypot(x - s["x"], z - s["z"]) < s["raio"] * 1.6 + 60), (s["x"] + 1, s["z"]))
        eixo = math.atan2(-(chegada[1] - s["z"]), chegada[0] - s["x"])
        p = Povoado(s["nome"], s["tipo"], s["r"], s["x"], s["z"], s["raio"], s["estilo"], eixo,
                    terreno.recorte(s["x"], s["z"], s["raio"] * 3), [], SEMENTE * 1000 + k, s["marcos"])
        povoados.append(p.tracar())
    portas = [p.portas for p in povoados]
    for t in rede.trechos:
        rede.finalizar(t, portas)
    pontes = rede.pontes()
    marca("%d pontes" % len(pontes))
    for p in povoados:
        perto = [(LARGURA[l["t"]], l["p"].tolist()) for l in rede.linhas
                 if np.hypot(l["p"][:, 0] - p.x, l["p"][:, 1] - p.z).min() < p.raio * 2.2 + 60]
        longe = lambda q: math.hypot(q[0] - p.x, q[1] - p.z)
        p.entradas = [(l, q if longe(q[0]) < longe(q[-1]) else q[::-1]) for l, q in perto if l > 2]
        p.atualizar_segmentos(perto)
        p.construir()
        if p.estilo == "agua" and p.cidade:
            passarelas(p, nivel)
        if "farol" in p.marcos:
            cais(p, h, terreno)
    marca("%d predios" % sum(len(p.predios) for p in povoados))

    r1 = lambda v: round(float(v), 1)
    pacote = dict(
        lado=LADO, n=N, semente=SEMENTE, regioes=[r[1] for r in REGIOES], cores=[r[3] for r in REGIOES],
        modelos=[[n, *d] for n, d in MODELOS.items()],
        lugares=[[round(float(x)), round(float(z)), t, r] for x, z, t, r in lugares],
        povoados=[p.saida() for p in povoados],
        estradas=[dict(t=l["t"], n=l["nome"], p=[[r1(x), r1(z), round(float(y), 2)] for x, z, y in l["p"]]) for l in rede.linhas],
        rios=[[[r1(x), r1(z), round(float(y), 2), r1(w), int(g > 0.5)] for x, z, y, w, g in p] for p in rios],
        pontes=pontes, placas=por_placas(rede),
        relevo=em_png(h, regiao), lagoas=em_png(np.where(np.isnan(nivel), -200, nivel), np.zeros((N, N), int)))
    (AQUI / "mundo.js").write_text("window.MUNDO=" + json.dumps(pacote, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")

    cel, terra = (CELULA / 1000) ** 2, h > 0
    P = np.array([(x, z) for x, z, *_ in lugares] + [(p.x, p.z) for p in povoados])
    d = np.hypot(P[:, None, 0] - P[None, :, 0], P[:, None, 1] - P[None, :, 1])
    np.fill_diagonal(d, 1e9)
    contagem = dict(cidade=sum(p.cidade for p in povoados), vila=sum(not p.cidade for p in povoados))
    for *_, t, _ in lugares:
        contagem[t] = contagem.get(t, 0) + 1
    ida = por_estrada(rede, (sitios[0]["x"], sitios[0]["z"]), [(s["x"], s["z"]) for s in sitios])
    km = lambda t: round(sum(np.hypot(*np.diff(l["p"][:, :2], axis=0).T).sum() for l in rede.linhas if l["t"] == t) / 1000, 1)
    num = dict(
        semente=SEMENTE, area_total_km2=round((LADO / 1000) ** 2, 1), area_terra_km2=round(float(terra.sum() * cel), 1),
        altura_maxima_m=round(float(h.max())),
        regioes={r[1]: dict(area_km2=round(float(((regiao == q) & terra).sum() * cel), 1),
                            lugares=sum(1 for *_, t in lugares if t == q) + sum(p.regiao == q for p in povoados)) for q, r in enumerate(REGIOES)},
        cidades={p.nome: dict(regiao=REGIOES[p.regiao][1], predios=len(p.predios), por_estrada_km=None if ida[k] is None else round(ida[k], 1))
                 for k, p in enumerate(povoados) if p.cidade},
        povoados_sem_estrada=[s["nome"] for s, i in zip(sitios, ida) if i is None],
        lugares=contagem, lugares_total=len(lugares) + len(povoados), predios_total=sum(len(p.predios) for p in povoados),
        estradas_km=dict(real=km(0), vicinal=km(1), trilha=km(2)), pontes=len(pontes),
        rios_km=round(float(sum(np.hypot(*np.diff(p[:, :2], axis=0).T).sum() for p in rios)) / 1000, 1),
        distancia_media_ao_vizinho_m=round(float(d.min(1).mean())),
        cruzar_mapa_min=dict(correndo=round(LADO / CORRER / 60, 1), montado=round(LADO / MONTARIA / 60, 1)))
    (AQUI / "numeros.json").write_text(json.dumps(num, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(num, ensure_ascii=False, indent=1))
    marca("pronto")


if __name__ == "__main__":
    main()
