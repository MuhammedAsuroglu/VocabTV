"""Turkce anlam alt kumesi: VocabTV data/cefr/wiktionary_en_tr.json -> assets/data/meanings_tr.json.

Sadece lexicon.json'daki kelimeler (levels + listed + lemmas degerleri + tireli kelime tablosu) tutulur.
Anlam eleme kurali VocabTV core/dictionary.js usable() ile ayni: argo/eski/kaba... etiketli anlam ve cevirisiz anlam atilir.
Boyut hedefi < 1.5 MB: once Ingilizce aciklama ('sense') dahil denenir; asarsa aciklama atilir, yine asarsa
anlam basina en fazla 3 ceviri ve kelime basina en fazla 4 anlam tutulur. Hangi kuralin uygulandigi ekrana yazilir.

Kullanim (repo kokunden): python tool/build_meanings.py C:/Dev/NLP
VocabTV klasorune SADECE okur. Lisans: Wiktionary CC BY-SA 4.0 (assets/data/KAYNAKLAR.md).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else "C:/Dev/NLP")
OUT = Path(__file__).resolve().parent.parent / "assets" / "data" / "meanings_tr.json"
LIMIT = 1_500_000

LABELS = re.compile(r"\(([^)]*)\)")
SKIP = {"slang", "obsolete", "archaic", "dated", "vulgar", "dialectal", "rare", "historical", "derogatory", "offensive", "euphemistic"}


def usable(sense):  # core/dictionary.js usable()
    for m in LABELS.finditer(sense.get("sense") or ""):
        if any(p.strip().lower() in SKIP for p in re.split(r"[,;]", m.group(1))):
            return False
    return bool(sense.get("tr"))


def words():
    lex = json.loads((ROOT / "mobile/www/data/lexicon.json").read_text(encoding="utf8"))
    out = set(lex["levels"]) | set(lex["listed"]) | set(lex["lemmas"].values())
    compounds = (ROOT / "mobile/www/js/core/compounds.js").read_text(encoding="utf8")
    out |= set(re.findall(r"[a-z]+(?:-[a-z]+)+", compounds))
    return out


def shrink(senses, gloss, max_tr=None, max_senses=None):
    rows = []
    for s in senses[:max_senses]:
        row = {"pos": s.get("pos", "")}
        if gloss and s.get("sense"):
            row["sense"] = s["sense"]
        row["tr"] = s["tr"][:max_tr]
        for flag in ("core", "rev"):
            if s.get(flag):
                row[flag] = 1
        rows.append(row)
    return rows


def main():
    wik = json.loads((ROOT / "data/cefr/wiktionary_en_tr.json").read_text(encoding="utf8"))
    wanted = words()
    picked = {}
    for w in sorted(wanted):
        senses = [s for s in wik.get(w) or [] if usable(s)]
        if senses:
            picked[w] = senses
    rules = [("aciklama dahil", dict(gloss=True)),
             ("aciklama atildi", dict(gloss=False)),
             ("aciklama atildi, anlam basina 3 ceviri, kelime basina 4 anlam", dict(gloss=False, max_tr=3, max_senses=4))]
    for name, kw in rules:
        data = {w: shrink(s, **kw) for w, s in picked.items()}
        text = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
        size = len(text.encode("utf8"))
        if size < LIMIT:
            break
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text + "\n", encoding="utf8")
    print(f"kelime: {len(wanted)} istenen, {len(picked)} anlamli; kural: {name}; boyut: {size} bayt")


if __name__ == "__main__":
    main()
