"""Le as tabelas de design/*.md, confere tudo e grava jogo/dados/tabelas.json, que o jogo usa.

O documento de design e a fonte: mude la e rode `python ferramentas/tabelas.py`.
Falha, sem gravar, se uma quantidade, um nome ou uma referencia nao fechar.
"""
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parent.parent
D = R / "design"
erros = []


def certo(cond, msg):
    if not cond:
        erros.append(msg)


def num(t):
    m = re.search(r"-?\d[\d.]*(?:,\d+)?", t)
    return None if not m else float(m.group().replace(".", "").replace(",", "."))


def inteiro(t):
    v = num(t)
    return None if v is None else int(v)


def tabelas(arq):
    """Cada tabela: (secao, subsecao, cabecalho, linhas)."""
    sec = sub = ""
    ls = (D / arq).read_text(encoding="utf-8").splitlines()
    i = 0
    while i < len(ls):
        l = ls[i]
        if l.startswith("## "):
            sec, sub = l[3:].strip(), ""
        elif l.startswith("### "):
            sub = l[4:].strip()
        elif l.startswith("|") and i + 1 < len(ls) and re.match(r"^\|[\s:|-]+\|$", ls[i + 1]):
            cab = [c.strip() for c in l.strip().strip("|").split("|")]
            i += 2
            linhas = []
            while i < len(ls) and ls[i].startswith("|"):
                c = [x.strip() for x in ls[i].strip().strip("|").split("|")]
                certo(len(c) == len(cab), f"{arq}:{i + 1}: {len(c)} celulas para {len(cab)} colunas")
                linhas.append(dict(zip(cab, c)))
                i += 1
            yield sec, sub, cab, linhas
            continue
        i += 1


def materiais(t):
    r = {}
    for p in t.split(","):
        m = re.match(r"\s*(\d+)\s+(.+?)\s*$", p)
        certo(m, f"material ilegivel: {t}")
        if m:
            r[m.group(2)] = int(m.group(1))
    return r


FAMILIA = {"Faca": "faca", "Facão": "facao", "Porrete": "porrete", "Machado": "machado", "Malho": "malho", "Lança": "lanca", "Vara": "vara", "Arco": "arco", "Bacamarte": "bacamarte"}
CATEGORIA = {"Leve": "leve", "Média": "media", "Pesada": "pesada"}
PRECO_FAIXA = {"De Roça": 120, "De Tropa": 600, "De Ofício": 1500, "De Mestre": 2800, "De Ouro Frio": 4000}
NIVEL_FAIXA = {"De Roça": 4, "De Tropa": 12, "De Ofício": 20, "De Mestre": 28, "De Ouro Frio": 36}
PRECO_RARO = {"Simples": 1, "Boa": 1.5, "Fina": 2.5, "De Lei": 4, "Relíquia": 0}
ESCOLAS = {"Candeia": "candeia", "Têmpera": "tempera", "Raiz": "raiz", "Toada": "toada", "Breu": "breu"}
CLASSES = {"Vaqueiro": "vaqueiro", "Mateiro": "mateiro", "Ferreiro": "ferreiro", "Acendedor": "acendedor", "Raizeiro": "raizeiro", "Cantador": "cantador"}


def preco(faixa, raro, parte=1.0):
    return round(PRECO_FAIXA[faixa] * PRECO_RARO[raro] * parte)


def preco_dito(onde):
    m = re.search(r"([\d.]+) vinténs", onde)
    return int(m.group(1).replace(".", "")) if m else None


def lasca(nome):
    return nome.startswith("Lasca")


def ler():
    t = {k: {} for k in ("itens", "armas", "focos", "armaduras", "acessorios", "selas", "tecnicas", "magias", "habilidades", "lembrancas", "principais", "secundarias", "vilas", "centrais", "quedas")}
    t["receitas"] = []

    def por(onde, nome, d):
        certo(nome not in t[onde], f"{onde}: nome repetido: {nome}")
        t[onde][nome] = d

    # ------------------------------------------------------------ itens
    tipo_item = {"Óleos": "oleo", "Comidas": "comida", "Preparos": "preparo", "Munições e engenhos": "engenho"}
    for sec, sub, cab, linhas in tabelas("4-itens.md"):
        if cab[0] == "Item":
            certo(sub in tipo_item, f"tipo de item desconhecido: {sub}")
            for l in linhas:
                por("itens", l["Item"], {"tipo": tipo_item.get(sub, ""), "efeito": l["Efeito"], "duracao": l["Duração"], "peso": num(l["Peso"]), "preco": num(l["Preço"]), "fase": inteiro(l["Fase"]), "v1": l["v1"] == "Sim"})
        elif cab[0] == "Material":
            for l in linhas:
                p = num(l["Preço"])
                if l["Material"] in t["itens"]:                     # a Polvora e material e municao
                    t["itens"][l["Material"]]["material"] = True
                    continue
                por("itens", l["Material"], {"tipo": "material", "material": True, "efeito": "", "onde": l["Onde se junta mais"], "usado": l["Usado em"], "peso": 0.1, "preco": p or 0, "unico": p is None})
        elif cab[0] == "Receita":
            for l in linhas:
                t["receitas"].append({"nome": l["Receita"], "estacao": l["Estação"], "materiais": materiais(l["Materiais"]), "rende": inteiro(l["Rende"]), "vintens": 0, "v1": l["v1"] == "Sim", "equipamento": False})

    # ------------------------------------------------------------ equipamento
    for sec, sub, cab, linhas in tabelas("3-equipamento.md"):
        c0 = cab[0]
        for l in linhas:
            v1 = l.get("v1") == "Sim"
            onde = l.get("Onde se consegue", "")
            if c0 == "Arma":
                certo(sub in FAMILIA, f"familia desconhecida: {sub}")
                por("armas", l["Arma"], {"familia": FAMILIA.get(sub, ""), "faixa": l["Faixa"], "nivel": inteiro(l["Nível"]), "raridade": l["Raridade"], "dano": inteiro(l["Dano leve"]), "efeito": l["Propriedade ou efeito"], "onde": onde, "preco": preco(l["Faixa"], l["Raridade"]), "v1": v1})
            elif c0 == "Foco ou escudo":
                m = re.match(r"(.+?) \((.+)\)", l["Foco ou escudo"])
                por("focos", m.group(1), {"tipo": m.group(2).lower(), "faixa": l["Faixa"], "nivel": inteiro(l["Nível"]), "raridade": l["Raridade"], "valor": inteiro(l["Poder ou bloqueio"]), "efeito": l["Propriedade ou efeito"], "onde": onde, "preco": preco(l["Faixa"], l["Raridade"]), "v1": v1})
            elif c0 == "Técnica":
                por("tecnicas", l["Técnica"], {"familia": FAMILIA[l["Família"]], "pratica": inteiro(l["Prática"]), "folego": inteiro(l["Fôlego"]), "mult": num(l["Multiplicador"]), "golpes": inteiro(re.search(r"\((\d+) ×", l["Multiplicador"]).group(1)) if "×" in l["Multiplicador"] else 1, "efeito": l["Efeito"], "v1": v1})
            elif c0 == "Conjunto":
                por("armaduras", l["Conjunto"], {"categoria": CATEGORIA[l["Categoria"]], "faixa": l["Faixa"], "nivel": NIVEL_FAIXA[l["Faixa"]], "raridade": l["Raridade"], "como": l["Como é"], "com2": l["Com 2 peças"], "com4": l["Com 4 peças"], "onde": onde, "preco": preco(l["Faixa"], l["Raridade"], .6), "v1": v1})
            elif c0 == "Acessório":
                por("acessorios", l["Acessório"], {"espaco": l["Espaço"].lower(), "faixa": l["Faixa"], "raridade": l["Raridade"], "efeito": l["Efeito"], "onde": onde, "preco": preco(l["Faixa"], l["Raridade"], .6), "v1": v1})
            elif c0 == "Peça":
                por("selas", l["Peça"], {"tipo": "aljava" if "Aljava" in l["Peça"] else "sela", "faixa": l["Faixa"], "raridade": l["Raridade"], "efeito": l["Efeito"], "onde": onde, "preco": preco_dito(onde) or preco(l["Faixa"], l["Raridade"], .6), "v1": v1})
            elif c0 == "Receita":
                t["receitas"].append({"nome": l["Receita"], "estacao": l["Estação"], "materiais": materiais(l["Materiais"]), "rende": 1, "vintens": inteiro(l["Vinténs"]), "v1": v1, "equipamento": True})

    # ------------------------------------------------------------ magias e classes
    for sec, sub, cab, linhas in tabelas("2-magias.md"):
        if cab[0] == "Magia":
            for l in linhas:
                oleo = re.search(r"mais (\d+) medidas", l["Custo"])
                por("magias", l["Magia"], {"escola": ESCOLAS[sec], "circulo": inteiro(l["Círculo"]), "custo": inteiro(l["Custo"]), "oleo": int(oleo.group(1)) if oleo else 0, "por_segundo": 3 if "por segundo" in l["Custo"] else 0, "gesto": l["Gesto"].lower(), "alcance": l["Alcance"], "efeito": l["Efeito"], "onde": l["Como se aprende"], "v1": l["v1"] == "Sim"})
    for sec, sub, cab, linhas in tabelas("1-classes.md"):
        if cab[0] == "Habilidade":
            classe = CLASSES[sec.split(" / ")[0]]
            for k, l in enumerate(linhas):
                c = l["Custo"]
                pega = lambda p: (lambda m: float(m.group(1).replace(",", ".")) if m else 0)(re.search(p, c))
                por("habilidades", l["Habilidade"], {"classe": classe, "caminho": "" if sub == "Tronco" else sub.replace("Caminho: ", ""), "ordem": k, "ativa": l["Tipo"] == "Ativa", "nivel": inteiro(l["Nível"]), "gesto": l["Gesto"], "brasa": pega(r"([\d,]+) Brasa"), "folego": pega(r"([\d,]+) fôlego"), "oleo": pega(r"([\d,]+) medidas"), "recarga": pega(r"recarga ([\d,]+) s"), "custo": c, "efeito": l["Efeito (graus 1 / 2 / 3)"], "v1": l["v1"] == "Sim"})
        elif cab[0] == "Lembrança":
            for l in linhas:
                por("lembrancas", l["Lembrança"], {"lume": l["Grande Lume"], "efeito": l["Efeito"], "combina": l["Combina com"], "v1": l["v1"] == "Sim"})

    # ------------------------------------------------------------ criaturas e historia
    for sec, sub, cab, linhas in tabelas("5-criaturas.md"):
        if cab[0] == "Criatura":
            for l in linhas:
                q = [[m.group(1).strip(), int(m.group(2)) / 100] for m in re.finditer(r"([^,;]+?) (\d+)%", l["Deixa cair"])]
                certo(q, f"{l['Criatura']} nao deixa nada")
                v = re.search(r"vinténs, (\d+) por nível", l["Deixa cair"])
                por("quedas", l["Criatura"].split(" / ")[0], {"itens": q, "vintens": int(v.group(1)) if v else 0, "fraco": [x.strip().lower() for x in l["Fraqueza"].split(",") if x.strip() != "Nenhuma"], "resiste": [x.strip().lower() for x in l["Resistência"].split(",") if x.strip() != "Nenhuma"], "faixa": l["Faixa"], "v1": l["v1"] == "Sim"})
    for sec, sub, cab, linhas in tabelas("6-historia.md"):
        for l in linhas:
            if cab[0] == "Nº":
                por("principais", l["Missão"], {"regiao": sub, "ordem": inteiro(l["Nº"]), "faz": l["O que se faz"], "muda": l["O que se descobre ou muda"], "v1": l["v1"] == "Sim"})
            elif cab[0] == "Missão":
                por("secundarias", l["Missão"], {"regiao": sub, "tipo": l["Tipo"], "pede": l["Quem pede"], "faz": l["O que se faz"], "desdobra": l["Desdobramento ou escolha"], "recompensa": l["Recompensa"], "v1": l["v1"] == "Sim"})
            elif cab[0] == "Vila":
                oficio, est = [x.strip() for x in l["Ofício e estação"].split(";")]
                por("vilas", l["Vila"], {"regiao": sub, "oficio": oficio, "estacao": est.rstrip("."), "porque": l["Por que esvaziou"]})
            elif cab[0] == "Personagem":
                por("centrais", l["Personagem"], {"quer": l["O que quer"], "esconde": l["O que esconde"], "fala": l["Como fala"], "onde": l["Onde aparece"]})
    return t


def conferir(t):
    quantos = {"armas": 90, "focos": 10, "tecnicas": 27, "armaduras": 20, "acessorios": 48, "magias": 64, "habilidades": 132, "lembrancas": 24, "principais": 72, "secundarias": 104, "vilas": 40, "centrais": 24, "quedas": 48, "receitas": 120}
    for k, n in quantos.items():
        certo(len(t[k]) == n, f"{k}: {len(t[k])}, o documento promete {n}")
    tipos = {}
    for i in t["itens"].values():
        tipos[i["tipo"]] = tipos.get(i["tipo"], 0) + 1
    for k, n in {"oleo": 4, "comida": 24, "preparo": 16, "engenho": 16}.items():
        certo(tipos.get(k) == n, f"itens do tipo {k}: {tipos.get(k)}, esperava {n}")
    certo(sum(i.get("material", False) for i in t["itens"].values()) == 84, f"materiais: {sum(i.get('material', False) for i in t['itens'].values())}, esperava 84")
    feito = set(t["itens"]) | set(t["armas"]) | set(t["focos"]) | set(t["armaduras"]) | set(t["acessorios"]) | set(t["selas"])
    for r in t["receitas"]:
        certo(r["nome"] in feito or lasca(r["nome"]), f"receita de coisa que nao existe: {r['nome']}")
        for m in r["materiais"]:
            certo(m in t["itens"], f"{r['nome']}: material que nao existe: {m}")
            if r["v1"] and m in t["itens"] and t["itens"][m]["tipo"] != "material":
                certo(t["itens"][m].get("v1", True), f"{r['nome']} e da v1 e pede {m}, que nao e")
    for c, q in t["quedas"].items():
        for nome, _ in q["itens"]:
            certo(nome in t["itens"], f"{c} deixa {nome}, que nao existe")
    base = lambda a: (10 + 2 * a["nivel"]) * {"faca": .6, "facao": 1, "porrete": 1.1, "machado": 1.7, "malho": 2.2, "lanca": 1.2, "vara": .9, "arco": 1.3, "bacamarte": 3.5}[a["familia"]] * {"Simples": 1, "Boa": 1.05, "Fina": 1.1, "De Lei": 1.15, "Relíquia": 1.2}[a["raridade"]]
    for n, a in t["armas"].items():
        certo(abs(base(a) - a["dano"]) <= 1.0, f"{n}: a conta da {base(a):.1f} de dano, a tabela diz {a['dano']}")
    for n, m in t["magias"].items():
        certo(m["custo"], f"{n}: custo ilegivel")
    for n, h in t["habilidades"].items():
        certo(not h["ativa"] or h["brasa"] or h["folego"] or h["oleo"] or "Laço" in h["custo"], f"{n}: ativa sem custo: {h['custo']}")
    clarao = t["magias"]["Clarão"]["efeito"]
    certo("tira 25 de postura" in clarao, "o Clarao tira 25 de postura (README, secao 4), e o anexo diz outra coisa")


t = ler()
conferir(t)
if erros:
    print(f"{len(erros)} erros:")
    print("\n".join(" - " + e for e in erros[:40]))
    sys.exit(1)
s = R / "jogo/dados/tabelas.json"
s.parent.mkdir(exist_ok=True)
s.write_text(json.dumps(t, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
print("tabelas ok: " + ", ".join(f"{len(v)} {k}" for k, v in t.items()))
