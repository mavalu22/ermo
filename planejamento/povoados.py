"""Traca cidades e vilas: praca, ruas, lotes, predios, muros, postes, feira e rocas.

Usado por gerar_mapa.py. Nao desenha nada: devolve dados, que a maquete (e depois o
Godot) transformam em modelos. Coordenadas em metros, x para leste e z para o sul.
Um predio com angulo `a` tem a fachada virada para (sen a, cos a).
"""
import math

import numpy as np

# largura da fachada e profundidade de cada modelo, em metros
MODELOS = {
    "terrea6": (6.4, 10.0), "terrea9": (8.8, 11.0), "terrea12": (12.0, 11.0),
    "sobrado7": (7.2, 11.0), "sobrado10": (10.0, 12.0), "sobrado14": (14.0, 13.0),
    "platibanda6": (6.2, 10.0), "platibanda8": (8.4, 10.5),
    "madeira7": (7.5, 9.0), "madeira10": (10.0, 9.5),
    "adobe7": (7.4, 9.0), "adobe10": (10.2, 9.5),
    "taipa6": (6.4, 7.0), "taipa9": (9.0, 7.5),
    "palafita7": (7.5, 9.0), "palafita9": (9.5, 9.5),
    "matriz": (23.0, 44.0), "igreja": (16.0, 31.0), "capela": (8.4, 15.0), "capelaMadeira": (9.0, 16.0),
    "camara": (21.0, 14.0), "mercado": (28.0, 13.0), "galpao": (14.0, 10.0),
    "farol": (11.0, 11.0), "forte": (54.0, 54.0),
}

# paredes e esquadrias por estilo; o par e sorteado para cada predio
CORES = {
    "colonial": (["#f4efe2", "#f4efe2", "#efe6d0", "#f0d9a0", "#e9c9a8", "#dfe3dc", "#e8b9a0"],
                 ["#2f5f8f", "#3c6b4f", "#7c3026", "#b5862e", "#274a6b", "#5a3a24"]),
    "serra": (["#f3efe6", "#f3efe6", "#ece3cf", "#e9d3a4"], ["#7c3026", "#2f5f8f", "#3c6b4f", "#4a3325"]),
    "sertao": (["#e8a33d", "#3f8f9b", "#d9694a", "#f1e3c0", "#7fae6c", "#c9577a", "#f0c95a", "#5f86b8"],
               ["#f6efdc", "#2f4f7a", "#8c2f23", "#f6efdc", "#2c6b5a"]),
    "barro": (["#c98a5e", "#b87650", "#d6a27a", "#c67f58", "#e6cda8"], ["#3c6b4f", "#5a3a24", "#2f5f8f", "#e7d7b4"]),
    "porto": (["#f6f1e4", "#bfd8dc", "#f3d9a2", "#f6f1e4", "#e7a98c", "#cfe0c3", "#a9c6dd"],
              ["#1f5f86", "#2c7a78", "#b5472f", "#f6f1e4", "#24476b"]),
    "madeira": (["#9a6a44", "#7f5638", "#b08658", "#8d3f30", "#6f7f5a", "#c7b48c", "#54708a"],
                ["#f1e6cc", "#e9d9b5", "#d8c39a", "#f1e6cc"]),
    "agua": (["#8f7350", "#5d8c8a", "#a98a5e", "#c7714f", "#7d9a5c", "#d1b277", "#5a7fa0"],
             ["#efe2c0", "#3a2a1c", "#e0c58c", "#274a6b"]),
    "mata": (["#b99468", "#a98257", "#c4a47a", "#9c7a55"], ["#4a3325", "#3c6b4f", "#6b4a2e"]),
}

# predios do centro, do meio e da borda; calcamento das ruas (1 pedra, 0 terra); igreja; arvores de quintal
ESTILOS = {
    "colonial": dict(centro=["sobrado10", "sobrado7", "sobrado14", "sobrado7", "terrea9"],
                     meio=["terrea6", "terrea9", "terrea9", "sobrado7", "terrea12", "terrea6"],
                     borda=["terrea9", "terrea12", "adobe10", "terrea6"], pedra=1, igreja="igreja", capela="capela",
                     quintal=["mangueira", "ipe", "bananeira", "palmeira", "ipeRoxo"], cores="colonial"),
    "serra": dict(centro=["sobrado10", "sobrado7", "sobrado7", "sobrado14"],
                  meio=["terrea6", "sobrado7", "terrea9", "sobrado7"], borda=["terrea9", "terrea6", "adobe7"],
                  pedra=1, igreja="igreja", capela="capela", quintal=["araucaria", "mangueira", "ipeRoxo"], cores="serra"),
    "sertao": dict(centro=["platibanda8", "platibanda6", "platibanda8", "sobrado10"],
                   meio=["platibanda6", "platibanda8", "platibanda6", "terrea6"], borda=["adobe7", "taipa9", "platibanda6"],
                   pedra=0, igreja="igreja", capela="capela", quintal=["juazeiro", "mandacaru", "juazeiro"], cores="sertao"),
    "barro": dict(centro=["adobe10", "terrea9", "platibanda8", "adobe10"], meio=["adobe7", "adobe10", "adobe7", "platibanda6"],
                  borda=["adobe7", "taipa6"], pedra=0, igreja="igreja", capela="capela",
                  quintal=["ipe", "juazeiro", "bananeira"], cores="barro"),
    "porto": dict(centro=["sobrado7", "sobrado10", "sobrado7", "sobrado14"], meio=["terrea6", "platibanda6", "sobrado7", "terrea9", "platibanda8"],
                  borda=["terrea6", "platibanda6", "taipa6"], pedra=1, igreja="igreja", capela="capela",
                  quintal=["palmeira", "palmeira", "mangueira", "bananeira"], cores="porto"),
    "madeira": dict(centro=["madeira10", "madeira10", "madeira7"], meio=["madeira7", "madeira10", "madeira7"],
                    borda=["madeira7", "madeira10"], pedra=0, igreja="capelaMadeira", capela="capelaMadeira",
                    quintal=["araucaria", "araucaria", "ipe"], cores="madeira"),
    "agua": dict(centro=["palafita9", "palafita7"], meio=["palafita7", "palafita9"], borda=["palafita7"], pedra=0,
                 igreja="capelaMadeira", capela="capelaMadeira", quintal=["palmeira", "bananeira", "carnauba"], cores="agua"),
    "mata": dict(centro=["taipa9", "madeira10", "taipa9"], meio=["taipa6", "taipa9", "madeira7"], borda=["taipa6"], pedra=0,
                 igreja="capelaMadeira", capela="capelaMadeira", quintal=["bananeira", "embauba", "palmeira", "jequitiba"], cores="mata"),
}
CALCADA = 1.5


def suave(a, b, t):
    t = min(max((t - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def cantos(x, z, a, w, d):
    c, s = math.cos(a), math.sin(a)
    return [(x + c * p + s * q, z - s * p + c * q) for p, q in
            ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))]


def separados(p, q):
    """Teorema do eixo separador para dois retangulos dados pelos cantos."""
    for pol in (p, q):
        for k in range(2):
            ex, ez = pol[k + 1][0] - pol[k][0], pol[k + 1][1] - pol[k][1]
            n = math.hypot(ex, ez) or 1
            ex, ez = ex / n, ez / n
            a = [v[0] * ex + v[1] * ez for v in p]
            b = [v[0] * ex + v[1] * ez for v in q]
            if max(a) < min(b) or max(b) < min(a):
                return True
    return False


def dist_seg(px, pz, seg):
    """Distancia de um ponto a varios segmentos (matriz n x 4)."""
    ax, az, bx, bz = seg[:, 0], seg[:, 1], seg[:, 2], seg[:, 3]
    dx, dz = bx - ax, bz - az
    t = np.clip(((px - ax) * dx + (pz - az) * dz) / np.maximum(dx * dx + dz * dz, 1e-6), 0, 1)
    return np.hypot(px - ax - t * dx, pz - az - t * dz)


class Povoado:
    """Constroi um povoado. `terreno` oferece altura, declive e agua_perto em metros."""

    def __init__(self, nome, tipo, regiao, x, z, raio, estilo, eixo, terreno, entradas, semente, marcos=()):
        self.nome, self.tipo, self.regiao, self.x, self.z, self.raio = nome, tipo, regiao, x, z, raio
        self.estilo, self.eixo, self.t, self.entradas = estilo, eixo, terreno, entradas
        self.rng = np.random.default_rng(semente)
        self.e, self.marcos = ESTILOS[estilo], set(marcos)
        self.cidade = tipo == "cidade"
        self.fase = self.rng.random(6) * 6.283
        self.predios, self.caixas, self.objetos, self.ruas, self.rocas, self.pisos = [], [], [], [], [], []

    # ---- traçado
    def w(self, u, v):
        """Grade local -> mundo, com ruas levemente curvas longe da praca."""
        f, amp = self.fase, 13 if self.cidade else 6
        k = suave(self.pu * 0.7, self.pu * 2.0, math.hypot(u, v))
        u2 = u + k * amp * (math.sin(v / 71 + f[0]) + 0.5 * math.sin(u / 43 + v / 57 + f[1]))
        v2 = v + k * amp * (math.sin(u / 83 + f[2]) + 0.5 * math.sin(v / 47 - u / 61 + f[3]))
        c, s = math.cos(self.eixo), math.sin(self.eixo)
        return self.x + c * u2 + s * v2, self.z - s * u2 + c * v2

    def dentro(self, x, z, folga=0.0):
        a = math.atan2(z - self.z, x - self.x)
        f = self.fase
        r = self.raio * (0.88 + 0.10 * math.sin(2 * a + f[4]) + 0.07 * math.sin(3 * a + f[5]))
        return math.hypot(x - self.x, z - self.z) < r + folga

    def linhas(self, meia, passo_min, passo_max, primeiro):
        """Posicoes das ruas paralelas: a praca fica entre as linhas 0 e 1."""
        lado_a, lado_b = [-meia], [meia]
        for lado, sinal in ((lado_a, -1), (lado_b, 1)):
            k = 0
            while abs(lado[-1]) < self.raio * 1.1:
                passo = self.rng.uniform(passo_min, passo_max)
                if k == 0 and sinal == 1 and primeiro:
                    passo = max(passo, primeiro)
                lado.append(lado[-1] + sinal * passo)
                k += 1
        return lado_a[::-1] + lado_b, len(lado_a) - 1

    def tracar(self):
        rng, cid = self.rng, self.cidade
        igreja = "matriz" if "matriz" in self.marcos else self.e["igreja"] if cid else self.e["capela"]
        wi, di = MODELOS[igreja]
        if cid:
            self.pu, self.pv = (78, 52) if "matriz" in self.marcos else (rng.uniform(54, 64), rng.uniform(38, 44))
        else:
            self.pu, self.pv = rng.uniform(30, 36), rng.uniform(24, 28)
        us, u0 = self.linhas(self.pu / 2, *((58, 82) if cid else (36, 50)), di + 20)
        vs, v0 = self.linhas(self.pv / 2, *((42, 54) if cid else (34, 42)), 0)
        nos = {}
        for i, u in enumerate(us):
            for j, v in enumerate(vs):
                x, z = self.w(u, v)
                praca = u0 <= i <= u0 + 1 and v0 <= j <= v0 + 1
                molhado = self.t.agua_perto(x, z) < (-99 if self.estilo == "agua" else 9)
                if praca or (self.dentro(x, z) and self.t.declive(x, z) < 0.30 and not molhado):
                    nos[i, j] = (x, z)
        arestas = []
        for (i, j) in nos:
            for di_, dj_ in ((1, 0), (0, 1)):
                b = (i + di_, j + dj_)
                if b not in nos:
                    continue
                na_praca = (u0 <= i <= u0 + 1 and v0 <= j <= v0 + 1 and u0 <= b[0] <= u0 + 1 and v0 <= b[1] <= v0 + 1)
                principal = (dj_ == 0 and j == v0) or (di_ == 0 and i == u0)
                if not na_praca and not principal and rng.random() < (0.13 if cid else 0.42):
                    continue
                pa, pb = (us[i], vs[j]), (us[b[0]], vs[b[1]])
                n = max(2, int(math.hypot(pb[0] - pa[0], pb[1] - pa[1]) / 11))
                pts = [self.w(pa[0] + (pb[0] - pa[0]) * k / n, pa[1] + (pb[1] - pa[1]) * k / n) for k in range(n + 1)]
                if not na_praca and any(self.t.agua_perto(*p) < (-99 if self.estilo == "agua" else 5) for p in pts):
                    continue
                larg = (8.4 if cid else 6.0) if principal else 7.2 if na_praca else (6.0 if cid else 4.6)
                arestas.append(((i, j), b, larg, principal, pts))
        # fica so o que se liga a praca
        viz = {}
        for a, b, *_ in arestas:
            viz.setdefault(a, []).append(b)
            viz.setdefault(b, []).append(a)
        ligado, pilha = {(u0, v0)}, [(u0, v0)]
        while pilha:
            for q in viz.get(pilha.pop(), ()):
                if q not in ligado:
                    ligado.add(q)
                    pilha.append(q)
        arestas = [a for a in arestas if a[0] in ligado]
        self.ruas = [dict(l=a[2], p=a[4], c=self.e["pedra"], principal=a[3]) for a in arestas]
        # portas: pontas das duas ruas principais
        self.portas = []
        for fixo, eixo_u in ((v0, True), (u0, False)):
            for passo in (-1, 1):
                k, ant = (u0 if eixo_u else v0) + (1 if passo > 0 else 0), None
                while True:
                    no = (k, fixo) if eixo_u else (fixo, k)
                    prox = (k + passo, fixo) if eixo_u else (fixo, k + passo)
                    ant = no
                    if no not in ligado or prox not in viz.get(no, ()):
                        break
                    k += passo
                if ant in nos and ant in ligado:
                    self.portas.append(nos[ant])
        self.us, self.vs, self.u0, self.v0, self.igreja = us, vs, u0, v0, igreja
        return self

    def atualizar_segmentos(self, estradas):
        """Junta as ruas e as estradas que chegam, para nada ser construido em cima delas."""
        seg = [(*a, *b, r["l"] / 2) for r in self.ruas for a, b in zip(r["p"], r["p"][1:])]
        seg += [(a[0], a[1], b[0], b[1], l / 2) for l, p in estradas for a, b in zip(p, p[1:])
                if math.hypot(a[0] - self.x, a[1] - self.z) < self.raio * 2.2 + 80]
        self.seg = np.array(seg) if seg else np.zeros((0, 5))

    # ---- construcao
    def livre(self, x, z, a, w, d, folga_rua=0.6, na_agua=False):
        cs = cantos(x, z, a, w - 0.5, d - 0.5)
        meios = [((cs[k][0] + cs[(k + 1) % 4][0]) / 2, (cs[k][1] + cs[(k + 1) % 4][1]) / 2) for k in range(4)]
        for px, pz in cs + meios + [(x, z)]:
            if len(self.seg) and (dist_seg(px, pz, self.seg) - self.seg[:, 4]).min() < folga_rua:
                return False
            if not na_agua and self.t.agua_perto(px, pz) < 3:
                return False
        if abs(self.t.altura(*cs[0]) - self.t.altura(*cs[2])) + abs(self.t.altura(*cs[1]) - self.t.altura(*cs[3])) > 0.42 * (w + d) / 2:
            return False
        r = math.hypot(w, d) / 2
        for ox, oz, oa, ow, od, ocs in self.caixas:
            if math.hypot(ox - x, oz - z) < r + math.hypot(ow, od) / 2 and not separados(cs, ocs):
                return False
        return True

    def erguer(self, modelo, x, z, a, cores=None):
        w, d = MODELOS[modelo]
        paredes, esquadrias = CORES[cores or self.e["cores"]]
        self.predios.append([modelo, x, z, a, paredes[self.rng.integers(len(paredes))], esquadrias[self.rng.integers(len(esquadrias))]])
        self.caixas.append((x, z, a, w, d, cantos(x, z, a, w - 0.5, d - 0.5)))

    def por(self, nome, x, z, a=None, e=1.0):
        self.objetos.append([nome, x, z, self.rng.random() * 6.283 if a is None else a, e])

    def local(self, u, v, rumo):
        """Posicao da grade e angulo da fachada virada para o rumo (du, dv) local."""
        c, s = math.cos(self.eixo), math.sin(self.eixo)
        dx, dz = c * rumo[0] + s * rumo[1], -s * rumo[0] + c * rumo[1]
        return (*self.w(u, v), math.atan2(dx, dz))

    def construir(self):
        rng, cid = self.rng, self.cidade
        pu, pv = self.pu, self.pv
        # marcos da praca primeiro, porque nao podem faltar
        di = MODELOS[self.igreja][1]
        self.erguer(self.igreja, *self.local(pu / 2 + 3.6 + 3.5 + di / 2, 0, (-1, 0)),
                    cores={"capelaMadeira": "madeira"}.get(self.igreja, "serra"))
        if cid:
            dc = MODELOS["camara"][1]
            x, z, a = self.local(-pu / 2 - 3.6 - 2.2 - dc / 2, 0, (1, 0))
            if self.estilo not in ("agua", "mata") and self.livre(x, z, a, *MODELOS["camara"], folga_rua=0.2):
                self.erguer("camara", x, z, a)
            if "mercado" in self.marcos:
                x, z, a = self.local(-8, -pv / 2 - 4.2 - 2 - MODELOS["mercado"][1] / 2, (0, 1))
                if self.livre(x, z, a, *MODELOS["mercado"], folga_rua=0.2):
                    self.erguer("mercado", x, z, a)
        self.praca()
        px, pz, _ = self.local(0, 0, (1, 0))           # ninguem constroi dentro da praca
        self.caixas.append((px, pz, self.eixo, pu, pv, cantos(px, pz, self.eixo, pu, pv)))
        if "forte" in self.marcos:
            self.na_costa("forte", 48)
        if "farol" in self.marcos:
            self.na_costa("farol", 9)
        # capelas extras nas bordas da cidade
        if cid and self.igreja in ("matriz", "igreja"):
            for _ in range(2 if self.raio > 220 else 1):
                self.numa_rua(self.e["capela"], 0.45, 0.85)
        if self.estilo == "madeira" and cid:
            for _ in range(2):
                self.numa_rua("galpao", 0.6, 1.0)
        self.lotes()
        self.postes()
        self.vida()
        self.lavouras()
        return self

    def praca(self):
        rng, pu, pv = self.rng, self.pu, self.pv
        x, z, a = self.local(0, 0, (-1, 0))
        if "arvoreMae" in self.marcos:
            self.por("sumauma", x, z, a, 1.0)
        elif self.cidade:
            self.por("chafariz", x, z, a)
        else:
            self.por(["poco", "cruzeiro"][int(rng.random() < 0.45)], x, z, a)
        arvore = self.e["quintal"][0]
        mu, mv = pu / 2 - 7.5, pv / 2 - 7.0
        if self.cidade:
            for k in range(-2, 3):
                for s in (-1, 1):
                    if k:
                        self.por(arvore, *self.local(k * mu / 2, s * mv, (1, 0))[:2], None, rng.uniform(0.62, 0.8))
                    x, z, a = self.local((k + 0.5) * mu / 2, s * (mv - 0.8), (0, -s))
                    if k < 2:
                        self.por("banco", x, z, a)
            feira = 22 if "feira" in self.marcos else 8 if self.estilo != "agua" else 5
            for k in range(feira):
                fila, col = divmod(k, 6)
                u = -mu * 0.82 + (pu * 0.74) * col / 5
                v = (-1, 1, -0.36, 0.36)[fila % 4] * mv * 0.62
                if abs(u) < 9 and abs(v) < 8:
                    continue
                self.por("barraca", *self.local(u, v, (0, 1 if v < 0 else -1)))
        else:
            for s in (-1, 1):
                self.por(arvore, *self.local(-mu * 0.8, s * mv * 0.9, (1, 0))[:2], None, rng.uniform(0.6, 0.85))
                self.por("banco", *self.local(mu * 0.25, s * mv * 0.8, (0, -s)))
            for k in range(int(rng.integers(1, 4))):
                self.por("barraca", *self.local(-mu * 0.2 + 5 * k, -mv * 0.2 + rng.uniform(-1, 1) + 5, (0, 1)))
        for su in (-1, 1):
            for sv in (-1, 1):
                self.por("lampiao", *self.local(su * (pu / 2 - 4.4), sv * (pv / 2 - 4.4), (1, 0))[:2], 0.0)
        # carroca, barris e caixotes junto da feira
        for _ in range(6 if self.cidade else 3):
            u, v = rng.uniform(-0.8, 0.8) * mu, rng.choice([-1, 1]) * mv * rng.uniform(0.55, 0.72)
            self.por(["carroca", "barril", "caixotes", "vaso", "barril", "caixotes"][rng.integers(6)], *self.local(u, v, (1, 0))[:2])

    def na_costa(self, modelo, afasta):
        """Procura, em volta da cidade, terra firme na beira do mar."""
        w, d = MODELOS[modelo]
        melhor = None
        for k in range(160):
            a = k / 160 * 6.283
            for r in np.arange(self.raio * 0.55, self.raio * 2.2, 8):
                x, z = self.x + math.cos(a) * r, self.z + math.sin(a) * r
                dm = self.t.mar_perto(x, z)
                if abs(dm - afasta) < 12 and self.livre(x, z, a, w, d, 2.0):
                    custo = abs(dm - afasta) + abs(r - self.raio * 1.1) * 0.08
                    if melhor is None or custo < melhor[0]:
                        melhor = (custo, x, z, math.atan2(self.x - x, self.z - z))
        if melhor:
            self.erguer(modelo, *melhor[1:])
            if modelo == "forte":
                self.por("bandeira", *melhor[1:3])

    def numa_rua(self, modelo, r0, r1):
        w, d = MODELOS[modelo]
        for _ in range(300):
            rua = self.ruas[self.rng.integers(len(self.ruas))]
            p, k = rua["p"], self.rng.integers(len(rua["p"]) - 1)
            (x1, z1), (x2, z2) = p[k], p[k + 1]
            n = math.hypot(x2 - x1, z2 - z1) or 1
            nx, nz, s = -(z2 - z1) / n, (x2 - x1) / n, self.rng.choice([-1, 1])
            f = rua["l"] / 2 + CALCADA + 1.5 + d / 2
            x, z = (x1 + x2) / 2 + nx * s * f, (z1 + z2) / 2 + nz * s * f
            r = math.hypot(x - self.x, z - self.z) / self.raio
            a = math.atan2(-nx * s, -nz * s)
            if r0 < r < r1 and self.livre(x, z, a, w, d):
                return self.erguer(modelo, x, z, a)

    def lotes(self):
        """Percorre os dois lados de cada rua erguendo casas coladas no centro e espacadas na borda."""
        rng = self.rng
        for rua in sorted(self.ruas, key=lambda r: min(math.hypot(p[0] - self.x, p[1] - self.z) for p in r["p"])):
            p = np.array(rua["p"])
            trecho = np.hypot(*np.diff(p, axis=0).T)
            acum = np.concatenate([[0], np.cumsum(trecho)])
            for lado in (-1, 1):
                s = 4.2
                while s < acum[-1] - 6:
                    cx, cz = np.interp(s, acum, p[:, 0]), np.interp(s, acum, p[:, 1])
                    r = math.hypot(cx - self.x, cz - self.z) / self.raio
                    grupo = self.e["centro"] if r < 0.36 else self.e["meio"] if r < 0.72 else self.e["borda"]
                    modelo = grupo[rng.integers(len(grupo))]
                    w, d = MODELOS[modelo]
                    vao = 0 if self.cidade and rng.random() > 0.15 + 0.55 * r else 2 * int(rng.integers(1, 4 if self.cidade else 6))
                    if self.estilo in ("agua", "mata", "madeira"):
                        vao += 2
                    recuo = 0.0 if self.cidade and self.estilo not in ("madeira", "agua", "mata") else rng.uniform(0.3, 2.2)
                    m = s + w / 2
                    if m + w / 2 > acum[-1] - 3:
                        break
                    k = min(int(np.searchsorted(acum, m)) - 1, len(trecho) - 1)
                    tx, tz = (p[k + 1] - p[k]) / max(trecho[k], 1e-6)
                    nx, nz = -tz * lado, tx * lado
                    bx, bz = np.interp(m, acum, p[:, 0]), np.interp(m, acum, p[:, 1])
                    f = rua["l"] / 2 + CALCADA + recuo
                    x, z, a = bx + nx * (f + d / 2), bz + nz * (f + d / 2), math.atan2(-nx, -nz)
                    if rng.random() > (0.97 if r < 0.7 else 0.74) or not self.livre(x, z, a, w, d, CALCADA - 0.3, self.estilo == "agua"):
                        s += 3.0
                        continue
                    self.erguer(modelo, x, z, a)
                    # muro ou cerca fechando o vao ate a proxima casa
                    for q in range(vao // 2):
                        g = m + w / 2 + 1 + 2 * q
                        if g > acum[-1] - 4:
                            break
                        gx, gz = np.interp(g, acum, p[:, 0]), np.interp(g, acum, p[:, 1])
                        gx, gz = gx + nx * (f + 0.3), gz + nz * (f + 0.3)
                        if len(self.seg) and (dist_seg(gx, gz, self.seg) - self.seg[:, 4]).min() > 0.9 and self.t.agua_perto(gx, gz) > 2:
                            self.por("muro" if self.estilo in ("colonial", "serra", "porto", "barro") and self.cidade else "cerca", gx, gz, a)
                    if rng.random() < 0.85:      # arvore no quintal
                        q = d / 2 + rng.uniform(3.5, 8)
                        ax, az = x + nx * q + tx * rng.uniform(-2, 2), z + nz * q + tz * rng.uniform(-2, 2)
                        if self.livre(ax, az, a, 4, 4, 2.0):
                            self.por(self.e["quintal"][rng.integers(len(self.e["quintal"]))], ax, az, None, rng.uniform(0.6, 0.95))
                    if rng.random() < 0.22:
                        self.por(["barril", "vaso", "caixotes", "vaso"][rng.integers(4)], x - nx * (d / 2 + 0.55) + tx * w * 0.36,
                                 z - nz * (d / 2 + 0.55) + tz * w * 0.36)
                    s = m + w / 2 + vao
        # chacaras nas estradas que chegam
        for l, p in self.entradas:
            s = 0.0
            for (x1, z1, *_), (x2, z2, *_) in zip(p, p[1:]):
                n = math.hypot(x2 - x1, z2 - z1)
                s += n
                r = math.hypot(x1 - self.x, z1 - self.z) / self.raio
                if n < 1 or not 0.95 < r < (1.9 if self.cidade else 2.4) or s < 26:
                    continue
                s = rng.uniform(-14, 8)
                lado = rng.choice([-1, 1])
                nx, nz = -(z2 - z1) / n * lado, (x2 - x1) / n * lado
                modelo = self.e["borda"][rng.integers(len(self.e["borda"]))]
                w, d = MODELOS[modelo]
                f = l / 2 + rng.uniform(4, 9) + d / 2
                x, z, a = x1 + nx * f, z1 + nz * f, math.atan2(-nx, -nz)
                if self.livre(x, z, a, w + 3, d + 3, 2.0):
                    self.erguer(modelo, x, z, a)
                    for q in range(-4, 5):
                        if abs(q) > 0:
                            self.por("cerca", x - nx * (d / 2 + 2.6) + (x2 - x1) / n * q * 2, z - nz * (d / 2 + 2.6) + (z2 - z1) / n * q * 2, a)

    def postes(self):
        for rua in self.ruas:
            p = np.array(rua["p"])
            acum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
            passo = 25 if rua["principal"] else 34
            for q, s in enumerate(np.arange(9, acum[-1] - 4, passo)):
                k = min(int(np.searchsorted(acum, s)) - 1, len(p) - 2)
                t = (p[k + 1] - p[k]) / max(acum[k + 1] - acum[k], 1e-6)
                lado = 1 if q % 2 else -1
                x = np.interp(s, acum, p[:, 0]) - t[1] * lado * (rua["l"] / 2 + 0.75)
                z = np.interp(s, acum, p[:, 1]) + t[0] * lado * (rua["l"] / 2 + 0.75)
                if (dist_seg(x, z, self.seg) - self.seg[:, 4]).min() > 0.4:
                    self.por("lampiao", x, z, math.atan2(t[1] * lado, -t[0] * lado))

    def vida(self):
        """Gente parada e andando nas ruas."""
        rng = self.rng
        n = int(len(self.predios) * (0.40 if self.cidade else 0.7)) + 4
        for _ in range(n):
            if rng.random() < 0.4:
                x, z, _ = self.local(rng.uniform(-0.42, 0.42) * self.pu, rng.uniform(-0.40, 0.40) * self.pv, (1, 0))
            else:
                rua = self.ruas[min(int(abs(rng.normal(0, 0.35)) * len(self.ruas)), len(self.ruas) - 1)]
                k = rng.integers(len(rua["p"]) - 1)
                (x1, z1), (x2, z2) = rua["p"][k], rua["p"][k + 1]
                f, l = rng.random(), rng.uniform(-0.42, 0.42) * rua["l"]
                c = math.hypot(x2 - x1, z2 - z1) or 1
                x, z = x1 + (x2 - x1) * f - (z2 - z1) / c * l, z1 + (z2 - z1) * f + (x2 - x1) / c * l
                if rng.random() < 0.75 and self.estilo != "agua":
                    self.por("andante", x, z, math.atan2(x2 - x1, z2 - z1), rng.uniform(0.93, 1.06))
                    continue
            self.por("gente", x, z, None, rng.uniform(0.93, 1.06))

    def lavouras(self):
        if self.estilo in ("agua", "mata") and self.cidade:
            return
        rng, n, t = self.rng, 9 if self.cidade else 4, 0
        while n and t < 160:
            t += 1
            a, r = rng.random() * 6.283, self.raio * rng.uniform(1.0, 1.42)
            x, z = self.x + math.cos(a) * r, self.z + math.sin(a) * r
            w, d = rng.uniform(22, 40), rng.uniform(18, 30)
            ang = self.eixo + rng.choice([0, 1.5708]) + rng.uniform(-0.2, 0.2)
            if self.t.declive(x, z) < 0.16 and self.livre(x, z, ang, w + 4, d + 4, 4.0):
                self.rocas.append([x, z, ang, w, d, int(rng.integers(3))])
                self.caixas.append((x, z, ang, w, d, cantos(x, z, ang, w, d)))
                n -= 1

    def saida(self):
        r1 = lambda v: round(float(v), 1)
        nomes = list(MODELOS)
        x, z, a = self.local(0, 0, (1, 0))
        return dict(n=self.nome, t=self.tipo, r=self.regiao, x=r1(self.x), z=r1(self.z), raio=round(self.raio), e=self.estilo,
                    praca=[r1(x), r1(z), round(a - math.pi / 2, 4), r1(self.pu), r1(self.pv)],
                    ruas=[dict(l=r["l"], c=r["c"], p=[[r1(x), r1(z)] for x, z in r["p"]]) for r in self.ruas],
                    pr=[[nomes.index(m), r1(x), r1(z), round(float(a), 3), c1, c2] for m, x, z, a, c1, c2 in self.predios],
                    ob=[[n, r1(x), r1(z), round(float(a), 2), round(float(e), 2)] for n, x, z, a, e in self.objetos],
                    rocas=[[r1(x), r1(z), round(float(a), 3), r1(w), r1(d), t] for x, z, a, w, d, t in self.rocas],
                    pisos=[[r1(x), r1(z), round(float(a), 3), r1(w), r1(d), round(float(y), 2)] for x, z, a, w, d, y in self.pisos])
