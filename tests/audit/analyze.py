#!/usr/bin/env python3
"""Analisa os rastros de xtrace de tests/audit/coverage.sh (REQ-034).

Uso: analyze.py <diretório-de-trace> <raiz> <saída.json> <fonte>...
Cada <fonte> é arquivo ou diretório relativo à raiz. Só arquivos shell entram.
Relatório em stdout: resumo, cobertura por teste, subconjuntos, nunca cobertas.
"""
import json
import os
import re
import sys

TRACE_LINE = re.compile(r"^\++([^:\n]*):(\d+):")
SKIP_LINE = re.compile(
    r"^(fi|done|else|esac|then|do|\{|\}|;;|[A-Za-z0-9_@-]+\(\)\s*\{?|(function\s+)?[A-Za-z0-9_:.-]+\s*\(\)\s*\{|[^\s]+\))$"
)
HEREDOC = re.compile(r"<<-?\s*[\"']?([A-Za-z0-9_]+)")


def is_shell(path):
    if path.endswith(".sh"):
        return True
    try:
        with open(path, "rb") as f:
            return b"bash" in f.readline()
    except OSError:
        return False


def source_files(root, sources):
    found = []
    for s in sources:
        full = os.path.join(root, s)
        if os.path.isfile(full):
            found.append(os.path.normpath(full))
        for base, dirs, files in os.walk(full):
            dirs[:] = [d for d in dirs if d not in (".git", "tests", "out")]
            found += [os.path.join(base, n) for n in files]
    return sorted({f for f in found if is_shell(f)})


def candidate_lines(path):
    """Linhas que o xtrace pode registrar: sem comentário, sem palavra-chave solta, sem heredoc."""
    lines, pending, cont = set(), None, False
    with open(path, encoding="utf-8", errors="replace") as f:
        for n, raw in enumerate(f, 1):
            text = raw.strip()
            if pending is not None:
                if text == pending:
                    pending = None
                continue
            was_cont, cont = cont, text.endswith("\\")
            if was_cont or not text or text.startswith("#") or SKIP_LINE.match(text):
                continue
            lines.add(n)
            m = HEREDOC.search(text)
            if m:
                pending = m.group(1)
    return lines


def resolver(root, files):
    """Mapeia o caminho do rastro para o arquivo-fonte; cópias do repo no sandbox casam pelo sufixo relativo."""
    rels = sorted((os.path.relpath(f, root) for f in files), key=len, reverse=True)
    wanted, cache = set(files), {}

    def resolve(src):
        if src not in cache:
            norm = os.path.normpath(src)
            if norm in wanted:
                cache[src] = os.path.relpath(norm, root)
            else:
                cache[src] = next((r for r in rels if norm.endswith("/" + r) and not norm.startswith(root + "/")), None)
        return cache[src]

    return resolve


def read_trace(path, resolve):
    hit = set()
    with open(path, encoding="utf-8", errors="replace") as f:
        for raw in f:
            m = TRACE_LINE.match(raw)
            if not m:
                continue
            rel = resolve(m.group(1))
            if rel:
                hit.add((rel, int(m.group(2))))
    return hit


def ranges(nums):
    out, start, prev = [], None, None
    for n in sorted(nums):
        if start is None:
            start = prev = n
        elif n == prev + 1:
            prev = n
        else:
            out.append((start, prev))
            start = prev = n
    if start is not None:
        out.append((start, prev))
    return ",".join(str(a) if a == b else f"{a}-{b}" for a, b in out)


def main(argv):
    if len(argv) < 5:
        print(__doc__, file=sys.stderr)
        return 2
    trace_dir, root, out_json = argv[1], os.path.realpath(argv[2]), argv[3]
    files = source_files(root, argv[4:])
    cands = {os.path.relpath(f, root): candidate_lines(f) for f in files}
    index = os.path.join(trace_dir, "index.tsv")
    if not os.path.isfile(index):
        print("sem rastros: o runner não aplicou o gancho (AUDIT_TRACE_DIR)", file=sys.stderr)
        return 3
    resolve = resolver(root, files)
    tests = {}
    with open(index, encoding="utf-8") as f:
        for row in f:
            suite, seq, name = row.rstrip("\n").split("\t", 2)
            tf = os.path.join(trace_dir, f"{suite.replace(chr(47), chr(95) * 2)}.{seq}.trace")
            hit = read_trace(tf, resolve) if os.path.isfile(tf) else set()
            hit = {(p, n) for p, n in hit if n in cands.get(p, ())}
            tests[f"{suite}#{seq}"] = {"suite": suite, "name": name, "lines": hit}
    by_line = {}
    for key, t in tests.items():
        for ln in t["lines"]:
            by_line.setdefault(ln, set()).add(key)
    total = {(p, n) for p, ns in cands.items() for n in ns}
    never = total - set(by_line)
    with open(out_json, "w", encoding="utf-8") as f:
        json.dump(
            {
                "tests": {k: {"suite": t["suite"], "name": t["name"], "lines": [f"{p}:{n}" for p, n in sorted(t["lines"])]} for k, t in tests.items()},
                "lines": {f"{p}:{n}": sorted(v) for (p, n), v in sorted(by_line.items())},
                "never": [f"{p}:{n}" for p, n in sorted(never)],
            },
            f, ensure_ascii=False, indent=1,
        )
    print(f"== resumo\ntestes: {len(tests)}  arquivos-fonte: {len(files)}  linhas candidatas: {len(total)}  cobertas: {len(total) - len(never)}  nunca cobertas: {len(never)}")
    print("\n== por teste (chave  linhas  exclusivas  nome)")
    for key, t in tests.items():
        excl = sum(1 for ln in t["lines"] if len(by_line[ln]) == 1)
        print(f"{key}\t{len(t['lines'])}\t{excl}\t{t['name']}")
    print("\n== subconjuntos (A cobre só o que B também cobre)")
    for a, ta in tests.items():
        supers = [b for b, tb in tests.items() if b != a and ta["lines"] <= tb["lines"]]
        if not ta["lines"]:
            print(f"{a}\tSEM_COBERTURA\t{ta['name']}")
        elif supers:
            supers.sort(key=lambda b: len(tests[b]["lines"]))
            tag = "IGUAL_A" if tests[supers[0]]["lines"] == ta["lines"] else "SUBCONJUNTO_DE"
            print(f"{a}\t{tag}\t{','.join(supers[:3])}\t{ta['name']}")
    print("\n== nunca cobertas (heurística: linhas executáveis por padrão de texto)")
    for p in sorted(cands):
        miss = [n for q, n in never if q == p]
        if miss:
            print(f"{p}\t{len(miss)}\t{ranges(miss)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
