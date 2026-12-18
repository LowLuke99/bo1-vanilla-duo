"""Static checker for the OVERDRIVE GSC scripts.

There is no offline T5 GSC compiler, so this catches the mistakes that would
make Plutonium refuse to load a script:

  * unbalanced braces / parentheses / brackets
  * statements missing a trailing semicolon
  * calls to script functions that do not exist (local, #include'd, or
    maps\\file::func qualified) - checked against the stock T5 zombie scripts
  * engine built-ins that the stock game never uses (likely typos)
  * function pointers (::name) that do not resolve

Usage:
    python tools/check_gsc.py <stock_scripts_dir> [gsc files...]

<stock_scripts_dir> holds the stock .gsc files flat (e.g. _zombiemode.gsc,
_utility.gsc, cs_utility.gsc for common_scripts\\utility). They are not
shipped with this repo; see docs/DEVELOPING.md for how to fetch them.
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
EXTRA_BUILTINS = {"replacefunc", "settimer"}

INCLUDE_MAP = {
    "maps\\_utility": "_utility.gsc",
    "common_scripts\\utility": "cs_utility.gsc",
    "maps\\_zombiemode_utility": "_zombiemode_utility.gsc",
}

FUNC_DEF = re.compile(r"^([A-Za-z_]\w*)\s*\(([^)]*)\)\s*$", re.M)
CALL = re.compile(r"(?<![\w.:])([A-Za-z_]\w*)\s*\(")
QUALIFIED = re.compile(r"([A-Za-z_]\w*(?:\\[A-Za-z_]\w*)+)::([A-Za-z_]\w*)")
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
        corpus = []
        for p in root.glob("*.gsc"):
            src = read(p)
            self.files[p.name.lower()] = defined_functions(src)
            corpus.append(strip_comments_and_strings(src))
        text = "\n".join(corpus)
        self.called = {m.group(1).lower() for m in CALL.finditer(text)}
        self.called |= {m.group(1).lower() for m in re.finditer(r"\b([A-Za-z_]\w*)\s*\(", text)}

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


def check_file(path: Path, stock: Stock, errors: list[str], warnings: list[str]) -> None:
    src = read(path)
    clean = strip_comments_and_strings(src)
    name = path.name
    check_balance(clean, errors, name)
    check_semicolons(clean, errors, name)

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
