#!/usr/bin/env python3
"""Mutação dirigida em cópia (REQ-035), chamada por tests/audit/mutate.sh.

Uso: mutate.py <raiz> <cópia> <coverage.json> <saída-dir>
Configuração por variáveis: AUDIT_CMD, AUDIT_MAX_MUTANTS, AUDIT_TIME_LIMIT, AUDIT_TEST_TIMEOUT.
Só mexe na cópia. Mutante que quebra `bash -n` é descartado e não conta.
"""
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
import time

OPS = [
    ("eq-str", re.compile(r"(?<![=!<>])==(?!=)"), "!="),
    ("ne-str", re.compile(r"!="), "=="),
    ("eq-num", re.compile(r"(?<=\s)-eq(?=\s)"), "-ne"),
    ("ne-num", re.compile(r"(?<=\s)-ne(?=\s)"), "-eq"),
    ("and-or", re.compile(r"&&"), "||"),
    ("or-and", re.compile(r"\|\|"), "&&"),
    ("sem-saida", re.compile(r"\b(?:return|exit)\s+[1-9][0-9]*"), ":"),
    ("if-inverte", re.compile(r"^(\s*(?:if|elif)\s+)(?!!\s)"), r"\1! "),
]


def outside_quotes(text, pos):
    s = d = False
    esc = False
    for ch in text[:pos]:
        if esc:
            esc = False
        elif ch == "\\" and not s:
            esc = True
        elif ch == "'" and not d:
            s = not s
        elif ch == '"' and not s:
            d = not d
    return not s and not d


def line_mutants(text):
    out = []
    for op, rx, repl in OPS:
        for m in rx.finditer(text):
            if op != "if-inverte" and not outside_quotes(text, m.start()):
                continue
            new = text[: m.start()] + m.expand(repl) + text[m.end():]
            if new != text:
                out.append((op, new))
            break
    return out


def enumerate_mutants(copy, lines):
    cache, found = {}, []
    for ref in sorted(lines, key=lambda r: (r.rsplit(":", 1)[0], int(r.rsplit(":", 1)[1]))):
        path, n = ref.rsplit(":", 1)
        n = int(n)
        if path not in cache:
            if not os.path.isfile(os.path.join(copy, path)):
                print(f"aviso: {path} não existe na cópia (coverage.json desatualizado?); ignorado", file=sys.stderr)
                cache[path] = []
                continue
            with open(os.path.join(copy, path), encoding="utf-8", errors="replace") as f:
                cache[path] = f.read().split("\n")
        src = cache[path]
        if n > len(src):
            continue
        for op, new in line_mutants(src[n - 1]):
            found.append({"file": path, "line": n, "op": op, "old": src[n - 1], "new": new})
    return found


def pick(items, limit):
    if limit <= 0 or len(items) <= limit:
        return items
    step = len(items) / limit
    return [items[int(i * step)] for i in range(limit)]


def run_one(cmd_tpl, copy, suite, name, timeout, tmp):
    env = {k: v for k, v in os.environ.items() if not k.startswith("AUDIT_") and k != "BASH_ENV"}
    h, t = tempfile.mkdtemp(dir=tmp), tempfile.mkdtemp(dir=tmp)
    env.update(HOME=h, TMPDIR=t, AUDIT_ROOT=copy, AUDIT_ONLY=name)
    cmd = cmd_tpl.replace("{}", os.path.join(copy, suite))
    # REV-082: grupo de processos próprio; no estouro, mata o grupo inteiro (sem órfãos).
    p = subprocess.Popen(cmd, shell=True, cwd=t, env=env, stdin=subprocess.DEVNULL,
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, start_new_session=True)
    try:
        p.communicate(timeout=timeout)
        return p.returncode
    except subprocess.TimeoutExpired:
        try:
            os.killpg(p.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        p.communicate()
        return "timeout"


def main(argv):
    if len(argv) != 5:
        print(__doc__, file=sys.stderr)
        return 2
    root, copy, cov_path, out = (os.path.realpath(a) for a in argv[1:])
    cmd_tpl = os.environ.get("AUDIT_CMD", "bash {}")
    try:
        max_mut = int(os.environ.get("AUDIT_MAX_MUTANTS", "50"))
        limit = float(os.environ.get("AUDIT_TIME_LIMIT", "600"))
        test_to = float(os.environ.get("AUDIT_TEST_TIMEOUT", "60"))
    except ValueError:
        print("AUDIT_MAX_MUTANTS, AUDIT_TIME_LIMIT e AUDIT_TEST_TIMEOUT devem ser numéricos", file=sys.stderr)
        return 2
    with open(cov_path, encoding="utf-8") as f:
        cov = json.load(f)
    tests, lines = cov["tests"], cov["lines"]
    all_mut = enumerate_mutants(copy, lines)
    chosen = pick(all_mut, max_mut)
    chosen_ids = {id(m) for m in chosen}
    start = time.monotonic()
    tmp = tempfile.mkdtemp(prefix="mut.", dir=os.path.dirname(copy))
    baseline, killed_by, covered_by = {}, {}, {}
    discarded = 0
    rows = []
    for i, m in enumerate(all_mut, 1):
        m["id"] = f"M{i:04d}"
        m["covering"] = lines.get(f"{m['file']}:{m['line']}", [])
        if id(m) not in chosen_ids:
            m["status"], m["killers"] = "NAO_SELECIONADO", []
            continue
        if time.monotonic() - start > limit:
            m["status"], m["killers"] = "NAO_EXECUTADO", []
            continue
        for key in m["covering"]:
            if key not in baseline:
                t = tests[key]
                baseline[key] = run_one(cmd_tpl, copy, t["suite"], t["name"], test_to, tmp) == 0
        target = os.path.join(copy, m["file"])
        with open(target, encoding="utf-8", errors="replace") as f:
            orig = f.read()
        body = orig.split("\n")
        body[m["line"] - 1] = m["new"]
        with open(target, "w", encoding="utf-8") as f:
            f.write("\n".join(body))
        try:
            if subprocess.run(["bash", "-n", target], capture_output=True).returncode != 0:
                m["status"], m["killers"] = "DESCARTADO", []
                discarded += 1
                continue
            killers = []
            for key in m["covering"]:
                t = tests[key]
                if not baseline[key]:
                    continue
                covered_by[key] = covered_by.get(key, 0) + 1
                if run_one(cmd_tpl, copy, t["suite"], t["name"], test_to, tmp) != 0:
                    killers.append(key)
                    killed_by[key] = killed_by.get(key, 0) + 1
            m["killers"] = killers
            m["status"] = "MORTO" if killers else "SOBREVIVENTE"
        finally:
            with open(target, "w", encoding="utf-8") as f:
                f.write(orig)
    run = [m for m in all_mut if m["status"] in ("MORTO", "SOBREVIVENTE")]
    dead = [m for m in run if m["status"] == "MORTO"]
    with open(os.path.join(out, "mutants.tsv"), "w", encoding="utf-8") as f:
        f.write("id\tarquivo\tlinha\toperador\tstatus\tmortos_por\tcobertos_por\n")
        for m in all_mut:
            f.write(f"{m['id']}\t{m['file']}\t{m['line']}\t{m['op']}\t{m['status']}\t{','.join(m['killers'])}\t{','.join(m['covering'])}\n")
    with open(os.path.join(out, "mutation.json"), "w", encoding="utf-8") as f:
        json.dump({"mutants": all_mut, "baseline_ok": baseline,
                   "tests": {k: {"name": tests[k]["name"], "mortos": killed_by.get(k, 0), "expostos": covered_by.get(k, 0)} for k in covered_by}},
                  f, ensure_ascii=False, indent=1)
    notrun = sum(1 for m in all_mut if m["status"] == "NAO_EXECUTADO")
    skipped = sum(1 for m in all_mut if m["status"] == "NAO_SELECIONADO")
    print("== resumo")
    print(f"gerados: {len(all_mut)}  selecionados: {len(chosen)}  descartados (bash -n): {discarded}  "
          f"executados: {len(run)}  mortos: {len(dead)}  sobreviventes: {len(run) - len(dead)}  "
          f"nao_executados (tempo): {notrun}  nao_selecionados (limite): {skipped}")
    bad = sorted(k for k, ok in baseline.items() if not ok)
    if bad:
        print(f"testes que já falham sem mutação (ignorados como matadores): {','.join(bad)}")
    print("\n== por teste (chave  mortos  mutantes_expostos  nome)")
    for k in sorted(covered_by):
        print(f"{k}\t{killed_by.get(k, 0)}\t{covered_by[k]}\t{tests[k]['name']}")
    print("\n== sobreviventes (id  arquivo:linha  operador  testes_que_cobrem  original)")
    for m in run:
        if m["status"] == "SOBREVIVENTE":
            print(f"{m['id']}\t{m['file']}:{m['line']}\t{m['op']}\t{','.join(m['covering'])}\t{m['old'].strip()}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
