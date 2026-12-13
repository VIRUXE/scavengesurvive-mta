"""Languages QA (issue #51): checks the translation files against English and the code, and writes docs/languages-qa.md.

Usage: python -m tools.lang_qa [--check | --dump]

Every text a player sees has one dotted key; resources/[scavengesurvive]/data/lang/<code>.json holds each language's
texts nested by the key's parts (en.json the English, which every other language falls back to per key).

Per language it reports keys missing (shown in English), keys not in en.json (stale), values equal to English,
leftover SA-MP tokens (~x~, {C_...}, %P) and printf placeholders that differ from English (data's t() then formats
the English template instead). Over the code it reports every key literal passed to lang.text / format / textFor /
formatFor / has, tr, L or exports.data:t, or written between `-- lang:begin` and `-- lang:end` lines, that en.json
lacks, every item type, calibre, liquid and seed whose name key en.json lacks, and every en.json key nothing uses (a
key is used when the Lua code holds it as a string literal or a literal ending in "." is a prefix of it, the data keys
item.<uname>.*, calibre.<id>, liquid.<Id> and seed.<name> when that id exists).

--dump prints en.json flattened (key -> text) as JSON; --check exits 1 when docs/languages-qa.md is stale.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "resources" / "[scavengesurvive]"
DATA = RESOURCES / "data"
LANG_DIR = DATA / "lang"
ITEM_TYPES = DATA / "generated" / "item_types.lua"
LIQUIDS = RESOURCES / "items" / "shared" / "logic" / "liquids.lua"
GARDENING = RESOURCES / "items" / "shared" / "logic" / "gardening.lua"
REPORT = ROOT / "docs" / "languages-qa.md"
CODES = ["en", "es", "fr", "pt", "ptbr", "ru", "ro", "id", "bhs", "cs", "lv", "ary", "sr"]
NAMES = {"en": "English", "es": "Español", "fr": "Français", "pt": "Português", "ptbr": "Português do Brasil",
         "ru": "Russian", "ro": "Romanian", "id": "Indonesian", "bhs": "Bosanski-Hrvatski-Srpski", "cs": "Čeština",
         "lv": "Latviešu", "ary": "Darija", "sr": "Srpski"}
PLACEHOLDER_RE = re.compile(r"%(?:\d+\$)?[-+ #0]*\d*(?:\.\d+)?([a-zA-Z%])")
LEFTOVER_RE = re.compile(r"~[a-zA-Z]~|\{C_[A-Z]+\}|%P|~k~")
KEY_RE = re.compile(r"[a-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9_]+)+")
PREFIX_RE = re.compile(r"[a-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9_]+)+\.")
DATA_NAMESPACES = ("item", "calibre", "liquid", "seed")
SHOWN = 40  # entries listed per language before "…"
ESCAPES = {"n": "\n", "t": "\t", "r": "\r", '"': '"', "\\": "\\", "'": "'"}


# ---------------------------------------------------------------------------------------------------- language files

def flatten(node: dict, prefix: str = "", out: dict[str, str] | None = None) -> dict[str, str]:
    """A nested language file as key -> text ("a": {"b": "x"} -> "a.b": "x"), as data/shared/api.lua reads it."""
    out = {} if out is None else out
    for k, v in node.items():
        if isinstance(v, dict):
            flatten(v, f"{prefix}{k}.", out)
        elif isinstance(v, str):
            out[f"{prefix}{k}"] = v
    return out


def load(code: str) -> dict[str, str]:
    """A language's texts, flattened; empty when the language has no file."""
    path = LANG_DIR / f"{code}.json"
    if not path.exists():
        return {}
    return flatten(json.loads(path.read_text(encoding="utf-8")))


def placeholders(s: str) -> list[str]:
    return [p for p in PLACEHOLDER_RE.findall(s) if p != "%"]


def compare(en: dict[str, str], other: dict[str, str]) -> dict:
    missing = sorted(k for k in en if k not in other)
    extra = sorted(k for k in other if k not in en)
    same, leftovers, mismatched = [], [], []
    for k, v in sorted(other.items()):
        if k not in en:
            continue
        if v == en[k]:
            same.append(k)
        if LEFTOVER_RE.search(v):
            leftovers.append(k)
        if placeholders(v) != placeholders(en[k]):
            mismatched.append((k, "".join("%" + p for p in placeholders(en[k])) or "-",
                               "".join("%" + p for p in placeholders(v)) or "-"))
    return {"keys": len(other), "missing": missing, "extra": extra, "same": same, "leftovers": leftovers,
            "mismatched": mismatched}


# ------------------------------------------------------------------------------------------------------------- code

def unescape(s: str) -> str:
    out, i = [], 0
    while i < len(s):
        ch = s[i]
        if ch == "\\" and i + 1 < len(s):
            nxt = s[i + 1]
            if nxt in ESCAPES:
                out.append(ESCAPES[nxt])
                i += 2
                continue
            m = re.match(r"\d{1,3}", s[i + 1:])
            if m:
                out.append(chr(int(m.group(0))))
                i += 1 + len(m.group(0))
                continue
        out.append(ch)
        i += 1
    return "".join(out)


def strip_comments(src: str) -> str:
    """The Lua source with its comments blanked (line structure kept, `-- lang:` markers kept)."""
    out, i, n = [], 0, len(src)
    while i < n:
        ch = src[i]
        if ch in "\"'":
            j = i + 1
            while j < n and src[j] != ch and src[j] != "\n":
                j += 2 if src[j] == "\\" else 1
            out.append(src[i:j + 1])
            i = j + 1
        elif src.startswith("[[", i) or re.match(r"\[=+\[", src[i:i + 8]):
            close = "]" + src[i + 1:src.index("[", i + 1)].replace("[", "") + "]"
            j = src.find(close, i + 2)
            j = n if j < 0 else j + len(close)
            out.append(src[i:j])
            i = j
        elif src.startswith("--", i):
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                j = src.find("]" + m.group(1) + "]", i)
                j = n if j < 0 else j + len(m.group(1)) + 2
            else:
                j = src.find("\n", i)
                j = n if j < 0 else j
                if re.match(r"--\s*lang:(begin|end)\s*$", src[i:j]):
                    out.append(src[i:j])
                    i = j
                    continue
            out.append(re.sub(r"[^\n]", " ", src[i:j]))
            i = j
        else:
            out.append(ch)
            i += 1
    return "".join(out)


STRING_RE = r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\''
LITERAL_RE = re.compile(STRING_RE)
LONE_LITERAL_RE = re.compile(r"\s*(?:" + STRING_RE + r")\s*$")
# call name -> index of the argument that is the key
CALLS = {"lang.text": 0, "lang.format": 0, "lang.has": 0, "lang.textFor": 1, "lang.formatFor": 1, "tr": 0, "L": 0,
         "exports.data:t": 1, 'exports["data"]:t': 1}
CALL_RE = re.compile(r'(?<![\w.:])(lang\.(?:textFor|formatFor|text|format|has)|tr|L|exports\.data:t|exports\["data"\]:t)'
                     r'\s*\(')


def call_args(src: str, pos: int) -> list[str]:
    """The top-level arguments of the call whose "(" ends just before pos, as source text."""
    args, depth, start, i, n = [], 0, pos, pos, len(src)
    while i < n:
        ch = src[i]
        if ch in "\"'":
            m = LITERAL_RE.match(src, i)
            i = m.end() if m else i + 1
            continue
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            if depth == 0:
                args.append(src[start:i])
                return args
            depth -= 1
        elif ch == "," and depth == 0:
            args.append(src[start:i])
            start = i + 1
        i += 1
    return args


def lone_literal(arg: str) -> str | None:
    m = LONE_LITERAL_RE.match(arg)
    if not m:
        return None
    return unescape(m.group(1) if m.group(1) is not None else m.group(2))


def lua_files() -> list[Path]:
    return [p for p in sorted(RESOURCES.rglob("*.lua")) if "generated" not in p.parts]


def scan_code() -> tuple[list[tuple[str, str]], set[str], set[str]]:
    """(key literals the code looks up, as (where, key)), every string literal of the code, and the literal key
    prefixes (strings like "chat.mode." that the code completes at run time)."""
    lookups: list[tuple[str, str]] = []
    literals: set[str] = set()
    for path in lua_files():
        rel = path.relative_to(RESOURCES).as_posix()
        src = strip_comments(path.read_text(encoding="utf-8"))
        for m in LITERAL_RE.finditer(src):
            literals.add(unescape(m.group(1) if m.group(1) is not None else m.group(2)))
        for m in CALL_RE.finditer(src):
            args = call_args(src, m.end())
            idx = CALLS[m.group(1)]
            key = lone_literal(args[idx]) if len(args) > idx else None
            if key is not None:
                lookups.append((f"{rel}:{src.count(chr(10), 0, m.start()) + 1}", key))
        inside = False
        for line_no, line in enumerate(src.splitlines(), 1):
            mark = line.strip()
            if mark == "-- lang:begin":
                inside = True
            elif mark == "-- lang:end":
                inside = False
            elif inside:
                for lm in LITERAL_RE.finditer(line):
                    # a table key written as ["x"] = ... is no text, nor is an empty string (a blank line)
                    text = unescape(lm.group(1) if lm.group(1) is not None else lm.group(2))
                    if text and not line[lm.end():].lstrip().startswith("]"):
                        lookups.append((f"{rel}:{line_no}", text))
    prefixes = {s for s in literals if PREFIX_RE.fullmatch(s) and s.split(".", 1)[0] not in DATA_NAMESPACES}
    return lookups, literals, prefixes


# ------------------------------------------------------------------------------------------------------------- data

def data_ids() -> dict[str, set[str]]:
    """The ids the data keys are made of: item unames, calibre ids, liquid ids, seed names (lowerCamel)."""
    types = ITEM_TYPES.read_text(encoding="utf-8")
    # an item type with an empty name (and no part template) shows no name, so it has no key
    unames = {u for u, line in re.findall(r"^M\.byUname\.(\w+) = (.*)$", types, re.M)
              if ', name = "",' not in line or "partName" in line}
    m = re.search(r"^M\.calibreNames = \{(.*)\}", types, re.M)
    calibres = set()
    for a, b in re.findall(r'\["([^"]+)"\]\s*=|(\w+)\s*=', m.group(1) if m else ""):
        calibres.add(a or b)
    liquids_src = LIQUIDS.read_text(encoding="utf-8")
    block = re.search(r"^M\.LIQUIDS = \{\n(.*?)^\}", liquids_src, re.M | re.S)
    liquids = set(re.findall(r"^    (\w+) = \{", block.group(1) if block else "", re.M))
    seeds = set()
    for name in re.findall(r'\bname = "([^"]+)"', GARDENING.read_text(encoding="utf-8")):
        name = name.split(".", 1)[1] if name.startswith("seed.") else name
        seeds.add(name[:1].lower() + name[1:].replace(" ", ""))
    every = set(re.findall(r"^M\.byUname\.(\w+) = ", types, re.M))
    return {"item": unames, "item_any": every, "calibre": calibres, "liquid": liquids, "seed": seeds}


def data_key_used(key: str, ids: dict[str, set[str]]) -> bool:
    ns, _, rest = key.partition(".")
    if ns == "item":
        return rest.split(".", 1)[0] in ids["item_any"]
    return rest in ids.get(ns, set())


def check_code(en: dict[str, str]) -> dict:
    lookups, literals, prefixes = scan_code()
    ids = data_ids()
    missing = sorted({(where, key) for where, key in lookups if key not in en}, key=lambda x: (x[1], x[0]))
    data_missing = sorted([f"item.{u}.name" for u in ids["item"] if f"item.{u}.name" not in en]
                          + [f"calibre.{c}" for c in ids["calibre"] if f"calibre.{c}" not in en]
                          + [f"liquid.{x}" for x in ids["liquid"] if f"liquid.{x}" not in en]
                          + [f"seed.{s}" for s in ids["seed"] if f"seed.{s}" not in en])
    unused = []
    for key in sorted(en):
        if key.split(".", 1)[0] in DATA_NAMESPACES:
            if not data_key_used(key, ids) and key not in literals:
                unused.append(key)
        elif key not in literals and not any(key.startswith(p) for p in prefixes):
            unused.append(key)
    return {"missing": missing, "data_missing": data_missing, "unused": unused}


# ----------------------------------------------------------------------------------------------------------- report

def shown(keys: list[str]) -> str:
    return ", ".join(f"`{k}`" for k in keys[:SHOWN]) + (" …" if len(keys) > SHOWN else "")


def render(en: dict[str, str], results: dict[str, dict], code: dict) -> str:
    out = ["# Languages QA", "",
           "Generated by `python -m tools.lang_qa` from `resources/[scavengesurvive]/data/lang/<code>.json` (issue #51). "
           "Every text a player sees has one dotted key; `en.json` holds the English and the other files their "
           "translations, nested by the key's parts and edited by hand. A key a language lacks shows in English; a "
           "translation whose placeholders differ from English makes `data`'s `t()` format the English template "
           "instead. Players pick a language with `/lang <code>` (stored on the account).", "",
           f"English has {len(en)} keys.", "",
           "| Code | Language | Keys | Missing (shown in English) | Same as English | Placeholder mismatches | "
           "Leftover SA-MP tokens | Not in English (stale) |",
           "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |"]
    for c in CODES[1:]:
        r = results[c]
        out.append(f"| `{c}` | {NAMES[c]} | {r['keys']} | {len(r['missing'])} | {len(r['same'])} | "
                   f"{len(r['mismatched'])} | {len(r['leftovers'])} | {len(r['extra'])} |")
    out += ["", "Texts kept the same as English are model names, brands, acronyms and the like.", "",
            "## Placeholder mismatches", "",
            "The translation's placeholders differ from English (type or count); the player sees the English text "
            "until the translation is fixed.", ""]
    lines = [f"- `{c}` `{k}`: English `{e}`, translation `{t}`" for c in CODES[1:] for k, e, t in results[c]["mismatched"]]
    out += lines or ["None."]
    out += ["", "## Leftover SA-MP tokens", ""]
    lines = [f"- `{c}` `{k}`" for c in CODES[1:] for k in results[c]["leftovers"]]
    out += lines or ["None."]
    out += ["", "## Missing and stale keys per language", ""]
    common = set(results[CODES[1]]["missing"])
    for c in CODES[2:]:
        common &= set(results[c]["missing"])
    out.append(f"{len(common)} keys exist only in English: " + (shown(sorted(common)) or "none") + ".")
    out.append("")
    for c in CODES[1:]:
        r = results[c]
        only = [k for k in r["missing"] if k not in common]
        if only:
            out.append(f"- `{c}` also lacks: {shown(only)}")
        if r["extra"]:
            out.append(f"- `{c}` has keys no longer in English: {shown(r['extra'])}")
    if out[-1] != "":
        out.append("")
    out += ["## Keys in the code that English lacks", "",
            "Key literals passed to `lang.text/format/has(\"…\")`, `lang.textFor/formatFor(player, \"…\")`, `tr(\"…\")`, "
            "`L(\"…\")` and `exports.data:t(code, \"…\")`, or written between `-- lang:begin` and `-- lang:end` lines, "
            "that `en.json` does not have: the player sees the key itself.", ""]
    out += [f"- `{k}` ({w})" for w, k in code["missing"]] or ["None."]
    out += ["", "## Data without a name in English", "",
            "Item types, calibres, liquids and seeds whose `item.<uname>.name`, `calibre.<id>`, `liquid.<Id>` or "
            "`seed.<name>` key `en.json` lacks.", ""]
    out += [f"- `{k}`" for k in code["data_missing"]] or ["None."]
    out += ["", "## Keys nothing uses", "",
            "`en.json` keys no Lua code holds as a string literal (nor completes from a literal prefix ending in `.`), "
            "and data keys whose item type, calibre, liquid or seed is gone.", ""]
    out += [f"- `{k}`" for k in code["unused"]] or ["None."]
    out.append("")
    return "\n".join(out)


def build() -> str:
    en = load("en")
    results = {c: compare(en, load(c)) for c in CODES[1:]}
    return render(en, results, check_code(en))


def main(argv=None) -> int:
    argv = sys.argv[1:] if argv is None else argv
    if "--dump" in argv:
        sys.stdout.reconfigure(encoding="utf-8")
        print(json.dumps(load("en"), ensure_ascii=False, indent=1))
        return 0
    text = build()
    if "--check" in argv:
        current = REPORT.read_text(encoding="utf-8") if REPORT.exists() else ""
        if current != text:
            print("docs/languages-qa.md is stale; run python -m tools.lang_qa")
            return 1
        print("docs/languages-qa.md is current")
        return 0
    REPORT.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote {REPORT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
