"""lib/core/srs/spec.dart uretir: kaynak VocabTV shared/scheduler.json (tekrar zamanlamasinin TEK kaynagi).

VocabTV'de bilgisayar (scheduler.py) ve telefon (core/spec.js, build_shared.py uretir) ayni dosyayi okur; Flutter da ayni sayilari
kullansin diye spec.dart ELLE yazilmaz, bu betikle uretilir.
Kullanim (repo kokunden): python tool/build_spec.py C:/Dev/NLP   (VocabTV klasorune SADECE okur)
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else "C:/Dev/NLP")
OUT = Path(__file__).resolve().parent.parent / "lib" / "core" / "srs" / "spec.dart"


def camel(key):
    return re.sub(r"_([a-z])", lambda m: m.group(1).upper(), key)


def dart_type(value):
    if isinstance(value, bool):
        return "bool"
    if isinstance(value, int):
        return "int"
    if isinstance(value, float):
        return "double"
    if isinstance(value, list):
        kinds = {dart_type(v) for v in value}
        return f"List<{kinds.pop() if len(kinds) == 1 else 'num' if kinds <= {'int', 'double'} else 'Object'}>"
    if isinstance(value, dict):
        kinds = {dart_type(v) for v in value.values()}
        inner = kinds.pop() if len(kinds) == 1 else "num" if kinds <= {"int", "double"} else "Object"
        return f"Map<String, {inner}>"
    return "String"


def literal(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, dict):
        return "{" + ", ".join(f"'{k}': {literal(v)}" for k, v in value.items()) + "}"
    if isinstance(value, list):
        return "[" + ", ".join(literal(v) for v in value) + "]"
    if isinstance(value, str):
        return json.dumps(value)
    return repr(value)  # 1.0 float kalir (Dart'ta double), 1 int


def main():
    spec = json.loads((ROOT / "shared/scheduler.json").read_text(encoding="utf8"))
    lines = [
        "// OTOMATIK URETILDI - elle degistirme. Kaynak: VocabTV shared/scheduler.json, elle degil oradan.",
        "// Yeniden uret: python tool/build_spec.py C:/Dev/NLP  (VocabTV'de bilgisayar ve telefon da ayni dosyayi okur).",
        "",
    ]
    for key, value in spec.items():
        if key.startswith("_"):
            continue
        lines.append(f"const {dart_type(value)} {camel(key)} = {literal(value)};")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
    print(OUT)


if __name__ == "__main__":
    main()
