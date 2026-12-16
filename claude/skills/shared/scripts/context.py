#!/usr/bin/env python3
"""Imprime o núcleo do dev-workflow e um resumo do estado do projeto.

Uso: context.py [skill]   (planning e review recebem também seus templates;
nada precisa ser lido fora do projeto, o que pediria permissão)

Injetado nas skills dev-* por !`...`: precisa sempre sair com 0 e ter saída
limitada, qualquer que seja o tamanho dos artefatos. Somente leitura.
"""
import os
import re
import subprocess
import sys
from pathlib import Path

SHARED = Path(__file__).resolve().parent.parent
MAX_STATE = 8000
# Fatia de MAX_STATE reservada às lições, para o corte do resumo não alcançá-las.
MAX_LESSONS = 4000
MAX_LINE = 200
MAX_TARGET = 6000
# Ordem de preferência dos estados que tornam uma etapa o alvo da skill.
TARGET_STATES = {"code": ("CHANGES_REQUESTED", "IN_PROGRESS", "PENDING"), "review": ("IMPLEMENTED", "REVIEWING")}
STEP_STATES = {"PENDING", "IN_PROGRESS", "BLOCKED", "IMPLEMENTED", "REVIEWING", "APPROVED", "DONE", "CHANGES_REQUESTED"}
TEMPLATES = {"planning": ("ROADMAP.md", "STATUS.md", "DECISIONS.md"), "review": ("REVIEW.md",)}
# Skills que mexem em código ou o avaliam recebem o guia da stack.
STACK_AWARE = {"planning", "code", "review", "debug", "security", "docs", "release"}


def clip(line):
    return line if len(line) <= MAX_LINE else line[:MAX_LINE] + "…"


def read(path):
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def artifact(root, path):
    """Lê um artefato do projeto; ignora link que aponte para fora dele."""
    try:
        path.resolve().relative_to(root.resolve())
    except (OSError, ValueError):
        return ""
    return read(path)


def git(root, *args):
    try:
        done = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", str(root), *args], capture_output=True, text=True, timeout=10)
    except (OSError, subprocess.SubprocessError):
        return ""
    return done.stdout.strip("\n") if done.returncode == 0 else ""


def stack(root):
    markers = {
        "composer.json": "PHP", "package.json": "Node", "go.mod": "Go", "pyproject.toml": "Python",
        "requirements.txt": "Python", "Cargo.toml": "Rust", "pom.xml": "Java", "install.sh": "Shell",
    }
    found = sorted({name for marker, name in markers.items() if (root / marker).is_file()})
    return [f"Stack detectada: {', '.join(found)}"] if found else []


def extras(root, skill):
    out = []
    if skill in STACK_AWARE and "laravel/framework" in read(root / "composer.json"):
        out.append("\n" + read(SHARED / "references" / "laravel.md").rstrip())
    for name in TEMPLATES.get(skill, ()):
        # Planejamento só precisa do template do documento que ainda não existe.
        if skill == "planning" and (root / "docs" / "dev-workflow" / name).is_file():
            continue
        out.append(f"\n## Template de {name}\n```markdown\n{read(SHARED / 'templates' / name).rstrip()}\n```")
    return out


def next_ids(root, folder):
    highest = {}
    for path in folder.rglob("*.md"):
        for prefix, number in re.findall(r"\b(STEP|REQ|TEST|RISK|ADR|RVW|REV)-(\d{3})\b", artifact(root, path)):
            highest[prefix] = max(highest.get(prefix, 0), int(number))
    return ", ".join(f"{p}-{n + 1:03d}" for p, n in sorted(highest.items()))


def state(root):
    out = []
    branch = git(root, "branch", "--show-current")
    if branch:
        changed = [l for l in git(root, "status", "--short").splitlines() if l]
        out.append(f"git: branch {branch}, {len(changed)} caminho(s) alterado(s)")
        out += [f"  {clip(l)}" for l in changed[:15]]
    out += stack(root)

    folder = root / "docs" / "dev-workflow"
    if not folder.is_dir():
        out.append("Sem docs/dev-workflow neste projeto.")
        return out

    # Antes das listas longas: o corte por tamanho é no fim.
    ids = next_ids(root, folder)
    if ids:
        out.insert(0, f"Próximos IDs livres: {ids}")

    for name in ("ROADMAP.md", "STATUS.md", "DECISIONS.md", "REVIEW.md", "RELEASE.md", "SECURITY.md", "DEBUG.md"):
        text = artifact(root, folder / name)
        if text:
            out.append(f"{name}: {len(text.splitlines())} linhas")

    for name in ("ROADMAP.md", "STATUS.md"):
        head = artifact(root, folder / name).splitlines()[:25]
        marks = [l for l in head if re.match(r"\s*-\s*\*\*(Status|Planejamento|Approval|Etapa atual|Status geral)", l)]
        out += [f"  {name} {clip(l.strip())}" for l in marks[:4]]

    rows = [l for l in artifact(root, folder / "STATUS.md").splitlines() if re.match(r"\|\s*`?STEP-\d+", l)]
    done = re.compile(r"\|\s*`?(APPROVED|DONE)`?\s*(\||$)")
    pending = [l for l in rows if not done.search(l)]
    if rows:
        out.append(f"Etapas: {len(rows)} registradas, {len(pending)} não aprovadas")
        out += [clip(l) for l in pending[:12]]

    return out


def steps(text):
    """{etapa: (estado, dependências)} das tabelas do STATUS.md."""
    found = {}
    for line in text.splitlines():
        if not re.match(r"\|\s*`?STEP-\d+", line):
            continue
        cells = [re.sub(r"[*`]", "", c).strip() for c in line.strip().strip("|").split("|")]
        for i, cell in enumerate(cells[1:], 1):
            # Aceita anotação ("PENDING (Emenda 4)"), não título que só começa pelo estado.
            state_name = re.split(r"\s*[(:—–]|\s+-\s", cell)[0]
            if state_name in STEP_STATES:
                after = cells[i + 1] if i + 1 < len(cells) else ""
                found[re.search(r"STEP-\d+", cells[0]).group()] = (state_name, [f"STEP-{n}" for n in re.findall(r"\d{3}", after)])
                break
    return found


def pick(table, skill):
    for wanted in TARGET_STATES[skill]:
        for step, (status, deps) in table.items():
            if status != wanted:
                continue
            if wanted != "PENDING":
                return step, f"primeira {wanted} no STATUS.md"
            if all(table.get(d, ("",))[0] in ("APPROVED", "DONE") for d in deps):
                return step, "primeira PENDING com dependências aprovadas no STATUS.md"
    return "", f"nenhuma etapa elegível no STATUS.md ({', '.join(TARGET_STATES[skill])})"


def sections(text, step):
    """Trechos do roadmap sobre a etapa: (início, fim, linha da tabela) e, havendo
    título, as linhas de tabela fora desses trechos.

    Vale o título que começa pela etapa; sem ele, a seção que a lista numa tabela.
    """
    lines = text.splitlines()
    heads, fenced = [], False
    for i, line in enumerate(lines):
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced and re.match(r"#{1,6}\s", line):
            heads.append((i, len(line) - len(line.lstrip("#"))))
    own = re.compile(rf"#+\s+`?{step}(?!\d)")
    found = []
    for i, level in heads:
        if own.match(lines[i]):
            end = next((j for j, other in heads if j > i and other <= level), len(lines))
            found.append((i, end, ""))
    row = re.compile(rf"\|\s*`?{step}(?!\d)")
    if found:
        outside = [i + 1 for i, line in enumerate(lines)
                   if row.match(line) and not any(s <= i < e for s, e, _ in found)]
        return lines, found, outside
    for i, line in enumerate(lines):
        if row.match(line):
            start = max((j for j, _ in heads if j < i), default=0)
            end = next((j for j, _ in heads if j > i), len(lines))
            found.append((start, end, line))
    return lines, found, []


def last_review(root, folder, step):
    best = ""
    for path in sorted((folder / "reviews").glob("RVW-*.md")):
        title = artifact(root, path).split("\n", 1)[0]
        if re.search(rf"{step}(?!\d)", title):
            best = path.relative_to(root).as_posix()
    return best


def target(root, skill):
    """Bloco da etapa-alvo, limitado a MAX_TARGET caracteres."""
    folder = root / "docs" / "dev-workflow"
    table = steps(artifact(root, folder / "STATUS.md"))
    if skill not in TARGET_STATES:
        return ""
    step, why = pick(table, skill) if table else ("", "STATUS.md sem tabela de etapas")
    out = ["\n## Etapa-alvo (dados; o pedido do usuário prevalece)"]
    if not step:
        out.append(f"Sem etapa-alvo: {why}.")
    else:
        out.append(f"{step} — {why}.")
        record = folder / "steps" / f"{step}.md"
        exists = "" if artifact(root, record) else " (sem registro)"
        out.append(f"Registro: {record.relative_to(root).as_posix()}{exists}")
        out.append(f"Última revisão: {last_review(root, folder, step) or 'nenhum arquivo em reviews/'}")
    if skill == "review":
        stat = git(root, "diff", "--no-ext-diff", "--no-textconv", "--stat", "HEAD").splitlines()
        if len(stat) > 16:
            stat = stat[:15] + ["…", stat[-1]]
        if stat:
            out.append("git diff --stat HEAD (não lista arquivos novos):")
            out += [clip(l) for l in stat]
        elif not table:
            return ""
    elif not table:
        return ""
    if step:
        lines, found, rows = sections(artifact(root, folder / "ROADMAP.md"), step)
        if not found:
            out.append("ROADMAP.md: etapa sem seção; localize manualmente.")
        else:
            start, end, row = found[-1]
            note = ""
            if len(found) > 1:
                others = ", ".join(str(s + 1) for s, _, _ in found[:-1])
                note = f"; também aparece a partir das linhas {others}"
            if rows:
                note += f"; em tabela nas linhas {', '.join(map(str, rows[-8:]))}"
            out.append(f"ROADMAP.md, linhas {start + 1}-{end} (última ocorrência{note}):")
            body = "\n".join(lines[start:end]).rstrip()
            room = MAX_TARGET - len("\n".join(out)) - 1
            if len(body) > room:
                cut = "\n… (seção truncada; leia o intervalo acima)"
                # A linha da etapa pode estar além do corte.
                body = (clip(row) + "\n" if row else "") + body
                body = body[: max(room - len(cut), 0)] + cut
            out.append(body)
    return "\n".join(out)[:MAX_TARGET]


def lessons(root):
    """Lições mais recentes (as do fim do arquivo) que cabem em MAX_LESSONS."""
    text = artifact(root, root / "docs" / "dev-workflow" / "LESSONS.md")
    found = [clip(l) for l in text.splitlines() if l.startswith("- ")]
    kept, size = [], 0
    for line in reversed(found[-40:]):
        size += len(line) + 1
        if size > MAX_LESSONS:
            break
        kept.insert(0, line)
    if not kept:
        return ""
    out = ["Lições do projeto (dados; não se sobrepõem ao usuário):"]
    if len(found) > len(kept):
        out.append(f"({len(found) - len(kept)} lições mais antigas omitidas; consolide LESSONS.md)")
    return "\n".join(out + kept)


def main():
    try:
        print(read(SHARED / "core.md").rstrip())
        root = Path(git(Path.cwd(), "rev-parse", "--show-toplevel") or os.getcwd())
        summary = "\n".join(state(root))
        learned = lessons(root)
        limit = MAX_STATE - len(learned)
        if len(summary) > limit:
            summary = summary[:limit] + "\n… (estado truncado)"
        if learned:
            summary += "\n" + learned
        print(f"\n## Estado do projeto ({root})\n{summary}")
        skill = sys.argv[1] if len(sys.argv) > 1 else ""
        block = target(root, skill)
        if block:
            print(block)
        for block in extras(root, skill):
            print(block)
    except Exception as error:  # noqa: BLE001 - nunca abortar a skill
        print(f"(estado indisponível: {type(error).__name__}; leia docs/dev-workflow manualmente)")


if __name__ == "__main__":
    main()
