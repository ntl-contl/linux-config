#!/usr/bin/env python3
"""Métricas das execuções dev-* a partir dos transcripts do Claude Code.

Somente leitura. Não grava nem imprime conteúdo de conversa: só contagens.

Uso:
  metrics.py                      resumo por skill
  metrics.py --all [--json]       todas as sessões, com ou sem dev-*: modelo,
                                  faixa de contexto e origem estimada da saída
  metrics.py --since 2026-12-15   só execuções a partir da data
  metrics.py --until 2026-12-14   só execuções até a data (inclusive)
  metrics.py --json               saída em JSON (para guardar snapshots)
  metrics.py --compare antes.json compara com o snapshot só as execuções
                                  posteriores a ele
  metrics.py --compare antes.json --json
                                  snapshot só dessas execuções posteriores: o
                                  período vigente, sem o histórico anterior
"""
import argparse
import datetime as dt
import glob
import json
import os
import re
import statistics
import sys

# Interativo grava a tag; headless (claude -p) grava só o texto digitado.
COMMAND = re.compile(r"(?:<command-name>|\A)/(?:dev-workflow:)?(dev-[a-z]+)\b")
# Bloco final que o contrato do workflow pede ao fim de cada execução.
RESULT = re.compile(r"^RESULTADO:\s*([A-Z_]+)", re.M)
VERDICT = re.compile(r"\b(CHANGES_REQUESTED|APPROVED_WITH_RECOMMENDATIONS|APPROVED|BLOCKED)\b")

# (chave, rótulo) das colunas numéricas, todas agregadas por mediana.
FIELDS = [
    ("api_calls", "chamadas"),
    ("tool_calls", "tools"),
    ("tool_errors", "erros"),
    ("output_tokens", "tok_saida"),
    ("fresh_input_tokens", "tok_novos"),
    ("cache_read_tokens", "tok_cache"),
    ("peak_context", "ctx_pico"),
    ("instruction_chars", "chars_skill"),
    ("artifact_chars", "chars_artef"),
    ("seconds", "seg"),
]


def config_dirs():
    env = os.environ.get("CLAUDE_METRICS_DIRS")
    if env:
        return env.split(os.pathsep)
    home = os.path.expanduser("~")
    dirs = [os.path.join(home, ".claude"), os.path.join(home, ".claude-terminal")]
    if os.environ.get("CLAUDE_CONFIG_DIR"):
        dirs.append(os.environ["CLAUDE_CONFIG_DIR"])
    return dirs


def read_jsonl(path):
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            try:
                record = json.loads(line)
            except ValueError:
                continue
            if isinstance(record, dict):
                yield record


def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return "\n".join(b.get("text", "") for b in content if isinstance(b, dict))
    return ""


def blocks(content, kind):
    if not isinstance(content, list):
        return []
    return [b for b in content if isinstance(b, dict) and b.get("type") == kind]


def timestamp(record):
    value = record.get("timestamp")
    if not value:
        return None
    try:
        return dt.datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None


class Run:
    def __init__(self, skill, start):
        self.skill = skill
        self.start = self.end = start
        self.usage = {}  # message id -> usage (o transcript repete por bloco)
        self.tool_calls = 0
        self.tool_errors = 0
        self.instruction_chars = 0
        self.artifact_ids = set()
        self.artifact_chars = 0
        self.agents = 0
        self.last_text = ""

    def add(self, record, subagent=False, speaks=True):
        """speaks=False soma só o uso: o texto de um agente não é o resultado."""
        moment = timestamp(record)
        # Subagentes rodam em paralelo: não podem recuar o fim. A sessão principal
        # vale pela ordem de leitura (registros de fila trazem horário adiantado).
        if moment and (not subagent or not self.end or moment > self.end):
            self.end = moment
        message = record.get("message") or {}
        content = message.get("content")
        if record.get("type") == "assistant":
            usage = message.get("usage")
            if usage and message.get("id"):
                previous = self.usage.get(message["id"], {})
                if usage.get("output_tokens", 0) >= previous.get("output_tokens", 0):
                    self.usage[message["id"]] = usage
            for tool in blocks(content, "tool_use"):
                self.tool_calls += 1
                if tool.get("name") in ("Agent", "Task"):
                    self.agents += 1
                if "docs/dev-workflow" in json.dumps(tool.get("input", {})):
                    self.artifact_ids.add(tool.get("id"))
            said = text_of(blocks(content, "text"))
            if speaks and said.strip():
                self.last_text = said
        elif record.get("type") == "user":
            for result in blocks(content, "tool_result"):
                if result.get("is_error"):
                    self.tool_errors += 1
                if result.get("tool_use_id") in self.artifact_ids:
                    self.artifact_chars += len(json.dumps(result.get("content"), ensure_ascii=False))
            if record.get("isMeta"):
                body = text_of(content)
                if body.startswith("Base directory for this skill"):
                    self.instruction_chars += len(body)

    def outcome(self):
        found = RESULT.findall(self.last_text)
        if found:
            return found[-1]
        if self.skill != "dev-review":
            return None
        found = VERDICT.findall(self.last_text)
        return found[0] if found else None

    def summary(self):
        calls = self.usage.values()

        def total(*keys):
            return sum(u.get(k, 0) or 0 for u in calls for k in keys)

        context = [
            sum(u.get(k, 0) or 0 for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"))
            for u in calls
        ]
        return {
            "skill": self.skill,
            "date": self.start.date().isoformat() if self.start else "",
            "start": self.start.isoformat() if self.start else "",
            "outcome": self.outcome(),
            "agents": self.agents,
            "api_calls": len(self.usage),
            "tool_calls": self.tool_calls,
            "tool_errors": self.tool_errors,
            "output_tokens": total("output_tokens"),
            "fresh_input_tokens": total("input_tokens", "cache_creation_input_tokens"),
            "cache_read_tokens": total("cache_read_input_tokens"),
            "peak_context": max(context, default=0),
            "instruction_chars": self.instruction_chars,
            "artifact_chars": self.artifact_chars,
            "seconds": int((self.end - self.start).total_seconds()) if self.start else 0,
        }


def starts_new_turn(record):
    """Mensagem digitada pelo usuário (encerra a execução anterior)."""
    if record.get("type") != "user" or record.get("isMeta") or record.get("isSidechain"):
        return False
    content = (record.get("message") or {}).get("content")
    if blocks(content, "tool_result"):
        return False
    if record.get("isCompactSummary") or text_of(content).startswith("This session is being continued"):
        return False
    origin = record.get("turnOrigin")
    return origin in (None, "human", "sdk") and bool(text_of(content).strip())


def runs_in(path):
    current = None
    for record in read_jsonl(path):
        if starts_new_turn(record):
            match = COMMAND.search(text_of((record.get("message") or {}).get("content")))
            if current:
                yield current
            current = Run(match.group(1), timestamp(record)) if match else None
            continue
        if current:
            current.add(record)
    if current:
        yield current


def is_own_fork(records, skill):
    """A própria skill rodando isolada (context: fork), não um agente delegado."""
    first = next((r for r in records if r.get("type") == "user"), {})
    header = text_of((first.get("message") or {}).get("content")).split("\n", 1)[0]
    return bool(
        first.get("isMeta")
        and header.startswith("Base directory for this skill")
        and os.path.basename(header.rstrip("/")) == skill
    )


def add_subagents(session_path, run):
    """Soma os subagentes iniciados durante a execução."""
    folder = os.path.join(session_path[: -len(".jsonl")], "subagents")
    found = []
    for path in glob.glob(os.path.join(folder, "**", "agent-*.jsonl"), recursive=True):
        records = list(read_jsonl(path))
        first = next((t for t in map(timestamp, records) if t), None)
        if first and run.start:
            found.append((not is_own_fork(records, run.skill), first, path, records))
    slack = dt.timedelta(seconds=5)
    # O fork vem primeiro: ele estende o fim dentro do qual os agentes são lançados.
    for delegated, first, _, records in sorted(found, key=lambda item: item[:3]):
        if run.start - slack <= first <= run.end + slack:
            for record in records:
                run.add(record, subagent=True, speaks=not delegated)


def collect(include_tmp=False):
    seen, results = set(), []
    for base in config_dirs():
        for path in sorted(glob.glob(os.path.join(base, "projects", "*", "*.jsonl"))):
            # Sessões em /tmp são testes técnicos e distorcem as medianas.
            if not include_tmp and os.path.basename(os.path.dirname(path)).startswith("-tmp"):
                continue
            for run in runs_in(path):
                # A mesma sessão pode existir nos dois perfis.
                key = (os.path.basename(path), run.skill, run.start)
                if key in seen:
                    continue
                seen.add(key)
                add_subagents(path, run)
                # Sem nenhuma resposta do modelo não houve execução.
                if run.usage:
                    results.append(run.summary())
    return results


# Faixas de contexto por chamada: (limite superior, rótulo).
BANDS = [(50_000, "<50k"), (100_000, "50-100k"), (150_000, "100-150k"),
         (200_000, "150-200k"), (float("inf"), "200k+")]
TOKENS = ("output_tokens", "input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens")
# Calibrada nas chamadas reais sem thinking (RVW-021); só reparte a saída.
CHARS_PER_TOKEN = 2.13


def block_chars(block):
    """(origem, identidade, tamanho) de um bloco de resposta; None se não conta."""
    kind = block.get("type")
    if kind == "text":
        text = block.get("text", "")
        return "texto", text, len(text)
    if kind == "tool_use":
        return "ferramenta", block.get("id"), len(json.dumps(block.get("input", {}), ensure_ascii=False))
    return None


def overview(include_tmp=False, since=None, until=None):
    """Todas as chamadas à API, uma vez por id (o transcript repete por bloco e
    a mesma sessão pode existir nos dois perfis). Só contagens saem daqui."""
    calls, sessions = {}, set()
    for base in config_dirs():
        root = os.path.join(base, "projects")
        paths = glob.glob(os.path.join(root, "*", "*.jsonl"))
        paths += glob.glob(os.path.join(root, "*", "*", "subagents", "**", "agent-*.jsonl"), recursive=True)
        for path in sorted(paths):
            parts = os.path.relpath(path, root).split(os.sep)
            if not include_tmp and parts[0].startswith("-tmp"):
                continue
            for record in read_jsonl(path):
                message = record.get("message") or {}
                usage, mid = message.get("usage"), message.get("id")
                date = str(record.get("timestamp") or "")[:10]
                if record.get("type") != "assistant" or not usage or not mid:
                    continue
                if message.get("model") == "<synthetic>" or (since and date < since) or (until and date > until):
                    continue
                sessions.add(parts[1].removesuffix(".jsonl"))
                call = calls.setdefault(mid, {"usage": {}, "blocks": {}, "date": date,
                                              "model": message.get("model") or "?",
                                              "subagent": len(parts) > 2, "thinking": False})
                if usage.get("output_tokens", 0) >= call["usage"].get("output_tokens", 0):
                    call["usage"] = usage
                content = message.get("content")
                for block in content if isinstance(content, list) else []:
                    if isinstance(block, dict) and block.get("type") in ("thinking", "redacted_thinking"):
                        call["thinking"] = True
                    found = block_chars(block) if isinstance(block, dict) else None
                    if found:
                        call["blocks"][found[:2]] = found[2]
    return summarize_calls(list(calls.values()), len(sessions))


def summarize_calls(calls, sessions):
    def group(key, labels=None):
        table = {}
        for label in labels or sorted({key(c) for c in calls}):
            chosen = [c for c in calls if key(c) == label]
            table[label] = {"calls": len(chosen)}
            for token in TOKENS:
                table[label][token] = sum(c["usage"].get(token, 0) or 0 for c in chosen)
        return table

    def context(call):
        return sum(call["usage"].get(k, 0) or 0 for k in TOKENS[1:])

    origin = {"texto": 0, "ferramenta": 0, "raciocinio": 0}
    for call in calls:
        chars = {"texto": 0, "ferramenta": 0}
        for (kind, _), size in call["blocks"].items():
            chars[kind] += size
        output = call["usage"].get("output_tokens", 0) or 0
        total = sum(chars.values())
        # O texto do raciocínio não serve para medir: nas chamadas com thinking
        # ele é o que sobra da saída; sem thinking, a saída toda é visível.
        visible = min(output, total / CHARS_PER_TOKEN) if call["thinking"] else output
        for kind, size in chars.items():
            origin[kind] += round(visible * size / total) if total else 0
        if call["thinking"]:
            origin["raciocinio"] += output - round(visible)

    dates = sorted(c["date"] for c in calls if c["date"])
    return {
        "from": dates[0] if dates else None,
        "to": dates[-1] if dates else None,
        "sessions": sessions,
        "total": group(lambda c: "total", ["total"])["total"],
        "median_cache_read": int(statistics.median(c["usage"].get(TOKENS[3], 0) or 0 for c in calls)) if calls else 0,
        "by_model": group(lambda c: c["model"]),
        "by_context": group(lambda c: next(name for top, name in BANDS if context(c) < top), [n for _, n in BANDS]),
        "by_agent": group(lambda c: "subagente" if c["subagent"] else "principal", ["principal", "subagente"]),
        "output_origin_estimate": origin,
    }


def render_overview(data):
    if not data["total"]["calls"]:
        return "Nenhuma chamada encontrada."
    header = ["", "chamadas", "tok_saida", "tok_input", "cache_escr", "cache_leit"]
    rows = [["total"] + [data["total"][k] for k in ("calls",) + TOKENS]]
    for title, key in (("modelo", "by_model"), ("contexto", "by_context"), ("agente", "by_agent")):
        rows += [[f"{title} {name}"] + [v[k] for k in ("calls",) + TOKENS] for name, v in data[key].items()]
    widths = [max(len(str(row[i])) for row in [header] + rows) for i in range(len(header))]
    lines = ["  ".join(str(v).rjust(w) if i else str(v).ljust(w) for i, (v, w) in enumerate(zip(row, widths))) for row in [header] + rows]
    origin = data["output_origin_estimate"]
    total = sum(origin.values()) or 1
    lines.append("saída por origem (estimativa): " + ", ".join(f"{k} {v / total:.0%}" for k, v in origin.items()))
    large = data["by_context"]["200k+"]["calls"] / data["total"]["calls"]
    lines.append(f"sessões: {data['sessions']}; mediana de cache lido por chamada: {data['median_cache_read']}; chamadas 200k+: {large:.0%}")
    return "\n".join(lines)


def aggregate(runs):
    table = {}
    for skill in sorted({r["skill"] for r in runs}):
        group = [r for r in runs if r["skill"] == skill]
        row = {"runs": len(group), "agents": sum(r["agents"] for r in group)}
        for key, _ in FIELDS:
            row[key] = int(statistics.median(r[key] for r in group))
        outcomes = {}
        for r in group:
            if r["outcome"]:
                outcomes[r["outcome"]] = outcomes.get(r["outcome"], 0) + 1
        row["outcomes"] = outcomes
        table[skill] = row
    return table


def render(table):
    header = ["skill", "n"] + [label for _, label in FIELDS] + ["agentes"]
    rows = [[s, r["runs"]] + [r[k] for k, _ in FIELDS] + [r["agents"]] for s, r in table.items()]
    widths = [max(len(str(row[i])) for row in [header] + rows) for i in range(len(header))]
    lines = ["  ".join(str(v).rjust(w) if i else str(v).ljust(w) for i, (v, w) in enumerate(zip(row, widths))) for row in [header] + rows]
    lines.append("(valores são medianas por execução; 'n' e 'agentes' são totais)")
    for skill, row in table.items():
        if row["outcomes"]:
            lines.append(f"{skill}: " + ", ".join(f"{k}={v}" for k, v in sorted(row["outcomes"].items())))
    return "\n".join(lines)


def newer_than(runs, snapshot):
    """Execuções que não entraram no snapshot; sem isso o "depois" conteria o "antes"."""
    last = snapshot.get("last_start")
    if last:
        cut = dt.datetime.fromisoformat(last)
        return [r for r in runs if r["start"] and dt.datetime.fromisoformat(r["start"]) > cut]
    # Snapshot antigo: só tem a data, então o dia inteiro dele fica de fora.
    to = snapshot.get("to")
    return [r for r in runs if not to or r["date"] > to]


def compare(before, after):
    lines = []
    for skill in sorted(set(before) | set(after)):
        old, new = before.get(skill), after.get(skill)
        if not old or not new:
            lines.append(f"{skill}: sem dados {'anteriores' if not old else 'novos'} para comparar")
            continue
        lines.append(f"{skill} (n={old['runs']} -> {new['runs']})")
        for key, label in FIELDS:
            a, b = old.get(key, 0), new.get(key, 0)
            delta = f"{(b - a) / a:+.0%}" if a else "n/a"
            lines.append(f"  {label:<12} {a:>10} -> {b:>10}  {delta}")
        if min(old["runs"], new["runs"]) < 5:
            lines.append("  aviso: menos de 5 execuções em um dos lados; não conclua nada.")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--since")
    parser.add_argument("--until")
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--compare", metavar="SNAPSHOT.json")
    parser.add_argument("--include-tmp", action="store_true", help="inclui sessões abertas em /tmp")
    parser.add_argument("--all", action="store_true", help="visão de todas as sessões")
    args = parser.parse_args()

    if args.all:
        if args.compare:
            parser.error("--all não aceita --compare")
        data = overview(args.include_tmp, args.since, args.until)
        print(json.dumps(data, indent=2, sort_keys=True) if args.json else render_overview(data))
        return 0

    runs = [
        r for r in collect(args.include_tmp)
        if (not args.since or r["date"] >= args.since) and (not args.until or r["date"] <= args.until)
    ]
    snapshot = {}
    if args.compare:
        with open(args.compare, encoding="utf-8") as handle:
            snapshot = json.load(handle)
    if args.compare and args.json:
        runs = newer_than(runs, snapshot)
    table = aggregate(runs)
    if args.compare and not args.json:
        cut = snapshot.get("last_start") or snapshot.get("to")
        print(f'"depois" = execuções posteriores a {cut}')
        print(compare(snapshot["skills"], aggregate(newer_than(runs, snapshot))))
    elif args.json:
        dates = sorted(r["date"] for r in runs)
        starts = [r["start"] for r in runs if r["start"]]
        print(json.dumps({
            "from": dates[0] if dates else None,
            # Sem execução nova, herda o corte: sem ele o histórico voltaria.
            "to": dates[-1] if dates else snapshot.get("to"),
            "last_start": max(starts, key=dt.datetime.fromisoformat, default=snapshot.get("last_start")),
            "skills": table,
        }, indent=2, sort_keys=True))
    elif table:
        print(render(table))
    else:
        print("Nenhuma execução dev-* encontrada.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
