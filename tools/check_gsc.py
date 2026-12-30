"""Static checker for the VANILLA+ DUO GSC scripts.

There is no offline T5 GSC compiler, so this catches the mistakes that would
make Plutonium refuse to load a script:

  * unbalanced braces / parentheses / brackets
  * statements missing a trailing semicolon
  * calls to script functions that do not exist (local, #include'd, or
    maps\\file::func qualified) - checked against the stock T5 zombie scripts
  * engine built-ins that the stock game never uses (likely typos)
  * function pointers (::name) that do not resolve
  * calls that pass more arguments than the function takes (functions in
    the same file, and maps\\file::func calls into the stock scripts)
  * custom &"..." text: the game draws nothing for it, precached or not.
    HUD text must be a plain "..." string. Only references the stock
    scripts use themselves, such as &"ZOMBIE_ROUND", are allowed

Usage:
    python tools/check_gsc.py <stock_scripts_dir> [gsc files...]

<stock_scripts_dir> holds the stock .gsc files flat (e.g. _zombiemode.gsc,
_utility.gsc, cs_utility.gsc for common_scripts\\utility). They are not
shipped with this repo.
"""

from __future__ import annotations

import io
import re
import sys
from pathlib import Path

KEYWORDS = {
    "if", "else", "for", "while", "switch", "case", "default", "return",
    "break", "continue", "wait", "waittill", "notify", "endon", "thread",
    "self", "level", "undefined", "true", "false", "isdefined", "waittillframeend",
    "__q",
}

# Engine built-ins the common zombie scripts never call, checked by hand:
# replacefunc is Plutonium's, SetTimer is used by Moon's map script on a HUD elem.
# setplayergravity / clearplayergravity: zombie_moon_gravity.gsc;
# magicbullet: _zombiemode_weap_quantum_bomb.gsc;
# setvelocity: zombie_temple_minecart.gsc (map scripts, not in the root ref).
EXTRA_BUILTINS = {"logprint", "enableinvulnerability", "addtestclient", "disableinvulnerability", "jumpbuttonpressed", "replacefunc", "settimer", "setplayergravity", "clearplayergravity", "setvelocity", "magicbullet"}

INCLUDE_MAP = {
    "maps\\_utility": "_utility.gsc",
    "common_scripts\\utility": "cs_utility.gsc",
    "maps\\_zombiemode_utility": "_zombiemode_utility.gsc",
}

FUNC_DEF = re.compile(r"^([A-Za-z_]\w*)\s*\(([^)]*)\)\s*$", re.M)
CALL = re.compile(r"(?<![\w.:])([A-Za-z_]\w*)\s*\(")
QUALIFIED = re.compile(r"([A-Za-z_]\w*(?:\\[A-Za-z_]\w*)+)::([A-Za-z_]\w*)")
LITERAL = re.compile(r'/\*.*?\*/|//[^\n]*|(?<!&)(&?)"((?:\\.|[^"\\])*)"', re.S)
PRECACHE = re.compile(r"\bprecachestring\s*\((?!\s*&)", re.I)
POINTER = re.compile(r"(?<![\w\\])::([A-Za-z_]\w*)")


def read(path: Path) -> str:
    return io.open(path, encoding="utf-8", errors="replace").read()


def strip_comments_and_strings(src: str) -> str:
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if src.startswith("//", i):
            j = src.find("\n", i)
            i = n if j < 0 else j
        elif src.startswith("/*", i):
            j = src.find("*/", i + 2)
            chunk = src[i:n if j < 0 else j + 2]
            out.append("\n" * chunk.count("\n"))
            i = n if j < 0 else j + 2
        elif src.startswith("/#", i) or src.startswith("#/", i):
            i += 2  # dev blocks: keep the body, drop the markers
        elif c == '"':
            j = i + 1
            while j < n and src[j] != '"':
                j += 2 if src[j] == "\\" else 1
            out.append('""')
            i = j + 1
        else:
            out.append(c)
            i += 1
    return "".join(out)


def localized_refs(src: str) -> list[tuple[int, str]]:
    """(line number, text) of every &"..." literal outside comments."""
    return [(src.count("\n", 0, m.start()) + 1, m.group(2)) for m in LITERAL.finditer(src) if m.group(1)]


def defined_signatures(src: str) -> dict[str, int]:
    """Top-level function name -> number of parameters."""
    clean = strip_comments_and_strings(src)
    sigs: dict[str, int] = {}
    depth = 0
    for line in clean.splitlines():
        if depth == 0:
            m = FUNC_DEF.match(line.strip())
            if m and m.group(1).lower() not in KEYWORDS:
                params = m.group(2).strip()
                sigs[m.group(1).lower()] = len(params.split(",")) if params else 0
        depth += line.count("{") - line.count("}")
    return sigs


def count_args(text: str, open_idx: int) -> int | None:
    """Arguments in the call whose '(' is at open_idx; None if unbalanced."""
    depth = 0
    commas = 0
    seen = False
    for i in range(open_idx, len(text)):
        ch = text[i]
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
            if depth == 0:
                return commas + 1 if seen else 0
        elif ch == "," and depth == 1:
            commas += 1
        elif depth >= 1 and not ch.isspace():
            seen = True
    return None


def check_arity(clean: str, sigs: dict[str, int], stock: "Stock", errors: list[str], name: str) -> None:
    line_starts = [0]
    for i, ch in enumerate(clean):
        if ch == "\n":
            line_starts.append(i + 1)

    def lineno(idx: int) -> int:
        lo, hi = 0, len(line_starts) - 1
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if line_starts[mid] <= idx:
                lo = mid
            else:
                hi = mid - 1
        return lo + 1

    for m in re.finditer(r"([A-Za-z_]\w*(?:\\[A-Za-z_]\w*)+)::([A-Za-z_]\w*)\s*\(", clean):
        target = m.group(1).split("\\")[-1] + ".gsc"
        want = stock.params(target, m.group(2))
        got = count_args(clean, m.end() - 1)
        if want is not None and got is not None and got > want:
            errors.append(f"{name}:{lineno(m.start())}: {m.group(2)}() takes {want} args, call passes {got}")

    for m in re.finditer(r"(?<![\w.:\\])([A-Za-z_]\w*)\s*\(", clean):
        func = m.group(1).lower()
        if func not in sigs:
            continue
        # Skip the definition itself (start of a line at depth 0).
        line_start = clean.rfind("\n", 0, m.start()) + 1
        if clean[line_start:m.start()].strip() == "":
            before = clean[:line_start]
            if before.count("{") == before.count("}"):
                continue
        got = count_args(clean, m.end() - 1)
        if got is not None and got > sigs[func]:
            errors.append(f"{name}:{lineno(m.start())}: {m.group(1)}() takes {sigs[func]} args, call passes {got}")


def defined_functions(src: str) -> set[str]:
    clean = strip_comments_and_strings(src)
    names = set()
    depth = 0
    for line in clean.splitlines():
        if depth == 0:
            m = FUNC_DEF.match(line.strip())
            if m and m.group(1).lower() not in KEYWORDS:
                names.add(m.group(1).lower())
        depth += line.count("{") - line.count("}")
    return names


class Stock:
    def __init__(self, root: Path):
        self.root = root
        self.files: dict[str, set[str]] = {}
        self.sigs: dict[str, dict[str, int]] = {}
        corpus = []
        for p in root.glob("*.gsc"):
            src = read(p)
            self.files[p.name.lower()] = defined_functions(src)
            self.sigs[p.name.lower()] = defined_signatures(src)
            corpus.append(strip_comments_and_strings(src))
        # Map scripts may sit in a sub folder, so look there for text too.
        self.localized = {text for p in root.rglob("*.gsc") for _, text in localized_refs(read(p))}
        text = "\n".join(corpus)
        self.called = {m.group(1).lower() for m in CALL.finditer(text)}
        self.called |= {m.group(1).lower() for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\(", text)}

    def params(self, filename: str, func: str) -> int | None:
        return self.sigs.get(filename.lower(), {}).get(func.lower())

    def defines(self, filename: str, func: str) -> bool | None:
        funcs = self.files.get(filename.lower())
        if funcs is None:
            return None
        return func.lower() in funcs


def check_balance(clean: str, errors: list[str], name: str) -> None:
    pairs = {"(": ")", "[": "]", "{": "}"}
    stack = []
    for lineno, line in enumerate(clean.splitlines(), 1):
        for ch in line:
            if ch in pairs:
                stack.append((ch, lineno))
            elif ch in pairs.values():
                if not stack or pairs[stack[-1][0]] != ch:
                    errors.append(f"{name}:{lineno}: unbalanced '{ch}'")
                    return
                stack.pop()
    for ch, lineno in stack:
        errors.append(f"{name}:{lineno}: unclosed '{ch}'")


def check_semicolons(clean: str, errors: list[str], name: str) -> None:
    lines = clean.splitlines()
    paren = 0
    for lineno, raw in enumerate(lines, 1):
        line = raw.strip()
        start_paren = paren
        paren += line.count("(") - line.count(")")
        if not line or line.startswith("#"):
            continue
        if start_paren > 0 or paren > 0:
            continue  # multi-line expression
        if line in ("{", "}") or line.endswith(("{", "}", ";", ":")):
            continue
        if re.match(r"^(if|else|for|while|switch)\b", line):
            continue
        if FUNC_DEF.match(line):
            continue
        errors.append(f"{name}:{lineno}: statement may be missing ';' -> {line}")


def check_hud_text(src: str, clean: str, stock: Stock, errors: list[str], name: str) -> None:
    for lineno, text in localized_refs(src):
        if text not in stock.localized:
            errors.append(f'{name}:{lineno}: custom &"{text}" is invisible in game, use a plain "..." string')
    for lineno, line in enumerate(clean.splitlines(), 1):
        if PRECACHE.search(line):
            errors.append(f"{name}:{lineno}: PrecacheString only takes a stock reference, plain text needs none")


def check_file(path: Path, stock: Stock, errors: list[str], warnings: list[str]) -> None:
    src = read(path)
    clean = strip_comments_and_strings(src)
    name = path.name
    check_balance(clean, errors, name)
    check_semicolons(clean, errors, name)
    check_arity(clean, defined_signatures(src), stock, errors, name)
    check_hud_text(src, clean, stock, errors, name)

    local = defined_functions(src)
    includes = [INCLUDE_MAP.get(m.group(1).strip(), None)
                for m in re.finditer(r"^#include\s+([^;]+);", src, re.M)]
    for inc, raw in zip(includes, re.findall(r"^#include\s+([^;]+);", src, re.M)):
        if inc is None:
            errors.append(f"{name}: unknown #include {raw}")

    def resolvable(func: str) -> bool:
        if func in local:
            return True
        return any(inc and stock.defines(inc, func) for inc in includes)

    for lineno, line in enumerate(clean.splitlines(), 1):
        for m in QUALIFIED.finditer(line):
            target = m.group(1).split("\\")[-1] + ".gsc"
            found = stock.defines(target, m.group(2))
            if found is None:
                warnings.append(f"{name}:{lineno}: no stock copy of {target} to verify {m.group(2)}")
            elif not found:
                errors.append(f"{name}:{lineno}: {m.group(1)}::{m.group(2)} does not exist")
        stripped = QUALIFIED.sub("__q", line)
        for m in POINTER.finditer(stripped):
            if not resolvable(m.group(1).lower()):
                errors.append(f"{name}:{lineno}: function pointer ::{m.group(1)} not found")
        for m in CALL.finditer(stripped):
            func = m.group(1).lower()
            if func in KEYWORDS or func in EXTRA_BUILTINS or resolvable(func):
                continue
            if func not in stock.called:
                errors.append(f"{name}:{lineno}: unknown function/builtin {m.group(1)}()")


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    stock = Stock(Path(argv[1]))
    files = [Path(p) for p in argv[2:]] or sorted(Path("scripts").rglob("*.gsc"))
    errors: list[str] = []
    warnings: list[str] = []
    for f in files:
        check_file(f, stock, errors, warnings)
    for w in warnings:
        print("WARN ", w)
    for e in errors:
        print("ERROR", e)
    print(f"{len(files)} files, {len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
