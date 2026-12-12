"""
Prova de conceito do Companion: mede, em quadros reais dos vídeos do Trading Hall,
1) quantos quadros a detecção de mudança descarta,
2) se o OCR classifica corretamente qual tela está aberta,
3) se o OCR extrai corretamente os dados do Localizar e da vitrine da Listagem Global.
Só usa imagens fornecidas voluntariamente pelo dono do projeto. Não toca no Roblox.
"""
import glob, json, re, sys, time
import cv2
import numpy as np
import pytesseract

# ---------------------------------------------------------------- rótulos feitos à mão
# índice do quadro (1 a cada 2 s) -> tela
def labels_v1():
    lab = {}
    def put(a, b, v):
        for i in range(a, b + 1): lab[i] = v
    put(0, 4, "irrelevant"); put(5, 6, "server_selector"); put(7, 21, "global_listing")
    put(22, 23, "irrelevant"); put(24, 27, "rap_index"); put(28, 28, "irrelevant")
    put(29, 32, "market_catalog"); put(33, 34, "locate"); put(35, 39, "irrelevant")
    put(40, 41, "booth"); put(42, 42, "irrelevant"); put(43, 45, "booth")
    put(46, 52, "irrelevant"); put(53, 57, "rap_index"); put(58, 58, "irrelevant")
    return lab

def labels_v2():
    lab = {}
    def put(a, b, v):
        for i in range(a, b + 1): lab[i] = v
    put(0, 26, "irrelevant"); put(27, 30, "global_listing"); put(31, 31, "item_page")
    put(32, 32, "global_listing"); put(33, 34, "item_page"); put(35, 36, "global_listing")
    return lab

# ---------------------------------------------------------------- OCR
def prep(img, scale=1.0):
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    if scale != 1.0:
        g = cv2.resize(g, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    return g

def ocr_text(img, scale=1.0, psm=11):
    return pytesseract.image_to_string(prep(img, scale), lang="por+eng", config=f"--psm {psm}")

def norm(s):
    import unicodedata
    s = unicodedata.normalize("NFD", s)
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", s.lower())

def classify(img):
    # Cada tela exige DUAS pistas próprias dela, porque textos soltos do cenário e o botão fixo
    # "Listagem Global" no canto da tela aparecem mesmo com nenhuma loja aberta.
    t = norm(ocr_text(img, 1.0))
    has = lambda *ws: all(w in t for w in ws)
    if t.count("jogadores:") >= 2: return "locate"
    if has("paises") and "players:" in t: return "server_selector"
    if has("estande de"): return "booth"
    if has("listagem global") and ("comprar" in t or "vender" in t): return "global_listing"
    if has("classificacao a", "voltar"): return "item_page"
    if has("mercado global") and ("localizar" in t or "pesquisar" in t): return "market_catalog"
    if has("indice de rap") and ("espadas ascendidas" in t or "pesquisar" in t): return "rap_index"
    if has("descoberto", "pesquisar"): return "rap_index"
    return "irrelevant"

# ---------------------------------------------------------------- detecção de mudança
def signature(img):
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    return cv2.resize(g, (64, 36), interpolation=cv2.INTER_AREA).astype(np.int16)

def changed(a, b, thr=6.0):
    return a is None or float(np.mean(np.abs(a - b))) > thr

# ---------------------------------------------------------------- extratores
SUFFIX = {"k": 1e3, "m": 1e6, "b": 1e9}
def parse_num(s):
    s = s.strip().replace(" ", "")
    m = re.fullmatch(r"(\d+(?:[.,]\d+)?)([kmb])", s, re.I)
    if m: return round(float(m.group(1).replace(",", ".")) * SUFFIX[m.group(2).lower()])
    if re.fullmatch(r"\d{1,3}(?:[,.]\d{3})+|\d+", s): return int(re.sub(r"[,.]", "", s))
    return None

def binarize(crop, scale=2.0):
    g = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    g = cv2.resize(g, None, fx=scale, fy=scale, interpolation=cv2.INTER_CUBIC)
    _, b = cv2.threshold(g, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)
    return b

PRICE = re.compile(r"\b(\d+(?:[.,]\d+)?)\s*([MKB])\b")
def extract_locate(img):
    """Lista do Localizar: nome do vendedor, 'Jogadores: x / 35' e preço (ex.: 38.99M)."""
    crop = img[300:1010, 330:1300]   # área da lista em 1920x1080 (calibrada uma vez por resolução)
    t = pytesseract.image_to_string(binarize(crop), lang="eng", config="--psm 6")
    rows, name, price = [], None, None
    for l in (x.strip() for x in t.splitlines()):
        if not l: continue
        p = PRICE.search(l)
        m = re.search(r"Jogadores:\s*(\d+)\s*/\s*(\d+)", l)
        if m:
            price = price or (parse_num(p.group(1) + p.group(2)) if p else None)
            rows.append({"seller": name, "players": int(m.group(1)), "capacity": int(m.group(2)), "price": price})
            name, price = None, None
        else:
            cand = [w for w in re.findall(r"[A-Za-z0-9_]{3,}", l) if not re.fullmatch(r"\d+", w)]
            if cand:
                name = max(cand, key=len)
            if p: price = parse_num(p.group(1) + p.group(2))
    return rows

def extract_showcase(img):
    """Vitrine 'Para você': preços e notas logo abaixo dos cards."""
    crop = img[270:1080, 570:1700]   # grade de cards da vitrine em 1920x1080
    t = pytesseract.image_to_string(binarize(crop), lang="por+eng", config="--psm 6")
    prices = [parse_num(x) for x in re.findall(r"\b\d{1,3}(?:,\d{3})+\b", t)]
    notes = re.findall(r"(\d+)%\s*abaixo do RAP|(\d+)\s*vendidos em\s*(\d+)\s*horas?", t)
    return {"prices": [p for p in prices if p], "notes": notes, "raw": t}

# ---------------------------------------------------------------- execução
def main():
    out = {}
    # 1) detecção de mudança no trecho denso (4 quadros/s, 480 px)
    seq = sorted(glob.glob("/tmp/v1_fast_*.jpg"))
    prev, kept = None, 0
    for f in seq:
        s = signature(cv2.imread(f))
        if changed(prev, s):
            kept += 1
            prev = s
    out["change_detection"] = {"frames": len(seq), "kept": kept, "discarded_pct": round(100 * (1 - kept / len(seq)), 1)}

    # 2) classificação de tela
    results, t0 = [], time.time()
    for video, labs in (("v1", labels_v1()), ("v2", labels_v2())):
        for i, expected in labs.items():
            img = cv2.imread(f"frames/{video}_{i + 1:03d}.jpg")
            got = classify(img)
            results.append((video, i, expected, got))
    elapsed = time.time() - t0
    ok = sum(1 for r in results if r[2] == r[3])
    relevant = [r for r in results if r[2] != "irrelevant"]
    ok_rel = sum(1 for r in relevant if r[2] == r[3])
    false_pos = sum(1 for r in results if r[2] == "irrelevant" and r[3] != "irrelevant")
    out["classification"] = {
        "frames": len(results), "correct": ok, "accuracy_pct": round(100 * ok / len(results), 1),
        "relevant_frames": len(relevant), "relevant_correct": ok_rel,
        "false_positives": false_pos, "seconds_per_frame": round(elapsed / len(results), 2),
        "errors": [f"{v} #{i}: esperado {e}, veio {g}" for v, i, e, g in results if e != g],
    }

    # 3) Localizar (quadros 33 e 34 do vídeo 1)
    truth = [("iov3andpeace", 6, 34_000_000), ("Vlitte", 33, 35_000_000), ("akacas3000", 31, 35_000_000),
             ("yeyuquis45349809", 7, 37_000_000), ("anostradinho4", 27, 38_990_000), ("KratosAKAThegod", 31, 40_000_000)]
    loc = []
    for i in (33, 34):
        rows = extract_locate(cv2.imread(f"frames/v1_{i + 1:03d}.jpg"))
        hit_price = sum(1 for (n, pl, pr) in truth if any(r["price"] == pr and r.get("players") == pl for r in rows))
        hit_name = sum(1 for (n, pl, pr) in truth if any(r["seller"].lower() == n.lower() for r in rows))
        loc.append({"frame": i, "rows_found": len(rows), "price_and_players_correct": hit_price,
                    "name_exact": hit_name, "expected_rows": len(truth), "rows": rows})
    out["locate"] = loc

    # 4) Vitrine "Para você" (quadro 8 do vídeo 1)
    truth_prices = [300_000_000, 10_000, 20_000, 10_000, 10_000, 850_000, 940_000, 3_000_000, 280_000_000, 1_499_000]
    sc = extract_showcase(cv2.imread("frames/v1_009.jpg"))
    got = list(sc["prices"])
    hits = 0
    for p in truth_prices:
        if p in got:
            got.remove(p); hits += 1
    out["showcase"] = {"expected_prices": len(truth_prices), "prices_found_correct": hits,
                       "extra_prices": len(got), "notes_found": len(sc["notes"]), "expected_notes": 10}
    json.dump(out, sys.stdout, ensure_ascii=False, indent=1)

if __name__ == "__main__":
    main()
