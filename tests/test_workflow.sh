#!/usr/bin/env bash
# Testes do dev-workflow (Emenda 5): TEST-026 a TEST-029 e TEST-031.
# shellcheck disable=SC2016  # ${CLAUDE_SKILL_DIR} e crases são texto literal
set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

SKILLS="${REPO_ROOT}/claude/skills"
SCRIPTS="${SKILLS}/shared/scripts"
MAX_BYTES=4500

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}" "${SANDBOX}/proj"
    unset CLAUDE_CONFIG_DIR CLAUDE_METRICS_DIRS
}

t_frontmatter_e_orcamento() { # TEST-029
    local skill name
    for skill in "${SKILLS}"/dev-*/SKILL.md; do
        name="$(basename "$(dirname "${skill}")")"
        grep -qx "name: ${name}" "${skill}" || fail "${name}: name difere do diretório"
        grep -q '^description: .' "${skill}" || fail "${name}: sem description"
        grep -qx 'disable-model-invocation: true' "${skill}" || fail "${name}: invocável pelo modelo"
        # shellcheck disable=SC2016  # texto literal
        grep -qxF '!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py '"${name#dev-}"'`' "${skill}" || fail "${name}: sem injeção do núcleo"
        grep -qxF 'allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py '"${name#dev-}"')' "${skill}" || fail "${name}: permissão difere do comando"
        (( $(wc -c < "${skill}") <= MAX_BYTES )) || fail "${name}: acima de ${MAX_BYTES} bytes"
    done
    (( $(wc -c < "${SKILLS}/shared/core.md") <= MAX_BYTES )) || fail "core.md acima de ${MAX_BYTES} bytes"
    grep -qx 'context: fork' "${SKILLS}/dev-review/SKILL.md" || fail "dev-review sem contexto isolado"
}

t_caminhos_referenciados_existem() { # TEST-028
    local skill ref
    ! grep -rqF '.claude/skills/shared' "${SKILLS}" || fail "caminho relativo ao projeto voltou"
    for skill in "${SKILLS}"/dev-*/SKILL.md; do
        while read -r ref; do
            [[ -e "$(dirname "${skill}")/${ref}" ]] || fail "${skill}: não existe ${ref}"
        done < <(grep -o 'CLAUDE_SKILL_DIR}/[A-Za-z0-9_./-]*' "${skill}" | sed 's|^CLAUDE_SKILL_DIR}/||; s|\.$||')
    done
}

t_context_em_projeto_vazio() { # TEST-027
    require_python3
    local out
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py")" || fail "saiu com erro"
    grep -q 'Núcleo do dev-workflow' <<<"${out}" || fail "sem o núcleo"
    grep -q 'Sem docs/dev-workflow' <<<"${out}" || fail "não avisou que não há artefatos"
}

t_context_templates_e_stack() { # TEST-027
    require_python3
    local out
    printf '{"require":{"laravel/framework":"^11"}}\n' > "${SANDBOX}/proj/composer.json"
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py" review)"
    grep -q '^# Laravel' <<<"${out}" || fail "sem o guia de stack"
    grep -q 'Template de REVIEW.md' <<<"${out}" || fail "sem o template"
    mkdir -p "${SANDBOX}/proj/docs/dev-workflow"
    printf 'x\n' > "${SANDBOX}/proj/docs/dev-workflow/ROADMAP.md"
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py" planning)"
    ! grep -q 'Template de ROADMAP.md' <<<"${out}" || fail "repetiu template de documento existente"
    grep -q 'Template de STATUS.md' <<<"${out}" || fail "sem template ausente"
}

t_metrics_fork_headless() { # TEST-026: formato observado no TEST-030
    require_python3
    local dir="${SANDBOX}/cfg/projects/p" out
    mkdir -p "${dir}/s/subagents"
    python3 -I - "${dir}" <<'PY'
import json, sys
d = sys.argv[1]
at = lambda s: f"2026-01-01T00:00:{s}Z"
main = [
    {"type": "user", "timestamp": at("04.799"), "message": {"content": "/dev-review STEP-001"}},
    {"type": "system", "subtype": "local_command", "timestamp": at("28.000"), "content": "fim"},
]
fork = [
    {"type": "user", "isMeta": True, "timestamp": at("04.798"), "message": {"content": "Base directory for this skill: /x/dev-review"}},
    {"type": "assistant", "timestamp": at("20.000"), "message": {"id": "a", "content": [{"type": "text", "text": "RESULTADO: APPROVED"}], "usage": {"output_tokens": 9}}},
]
open(d + "/s.jsonl", "w").write("\n".join(map(json.dumps, main)))
open(d + "/s/subagents/agent-1.jsonl", "w").write("\n".join(map(json.dumps, fork)))
PY
    out="$(CLAUDE_METRICS_DIRS="${SANDBOX}/cfg" python3 "${SCRIPTS}/metrics.py" --json)"
    printf '%s' "${out}" > "${SANDBOX}/m.json"
    assert_eq "$(json_eval "${SANDBOX}/m.json" '[d["skills"]["dev-review"][k] for k in ("runs","output_tokens","seconds","outcomes")]')" \
        '[1,9,23,{"APPROVED":1}]' "execução em fork"
}

t_context_com_artefatos_grandes() { # TEST-027
    require_python3
    local docs="${SANDBOX}/proj/docs/dev-workflow" out i
    mkdir -p "${docs}"
    { printf -- '- **Planejamento:** `APPROVED`\n| STEP-001 | a | APPROVED | - |\n| STEP-002 | b | CHANGES_REQUESTED | 001 |\n'
      for ((i = 0; i < 3000; i++)); do printf 'histórico longo %d REV-007 xxxxxxxxxxxxxxxxxxxxxxxxxxxxx\n' "$i"; done; } > "${docs}/STATUS.md"
    for ((i = 0; i < 200; i++)); do printf -- '- lição %d %0300d\n' "$i" 0; done > "${docs}/LESSONS.md"
    printf '\xff\xfe binário\n' > "${docs}/REVIEW.md"
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py")" || fail "saiu com erro"
    (( $(wc -c <<<"${out}") < 14000 )) || fail "saída sem limite: $(wc -c <<<"${out}") bytes"
    grep -q '2 registradas, 1 não aprovadas' <<<"${out}" || fail "contagem de etapas"
    grep -q 'REV-008' <<<"${out}" || fail "próximo ID"
    ! grep -q 'histórico longo 10 ' <<<"${out}" || fail "despejou o artefato"
}

t_context_mantem_licoes_recentes() { # TEST-027, REV-037
    require_python3
    local docs="${SANDBOX}/proj/docs/dev-workflow" out i
    mkdir -p "${docs}"
    for ((i = 1; i <= 12; i++)); do printf '| STEP-%03d | %0170d | PENDING | - |\n' "$i" 0; done > "${docs}/STATUS.md"
    for ((i = 1; i <= 40; i++)); do printf -- '- licao-%02d %0220d\n' "$i" 0; done > "${docs}/LESSONS.md"
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py")"
    grep -q 'licao-40' <<<"${out}" || fail "cortou a lição mais recente"
    ! grep -q 'licao-01' <<<"${out}" || fail "sem limite para as lições"
    grep -q 'lições mais antigas omitidas' <<<"${out}" || fail "não avisou a omissão"
    grep -q 'Próximos IDs livres: STEP-013' <<<"${out}" || fail "lições expulsaram o estado"
    (( $(wc -c <<<"${out}") < 14000 )) || fail "saída sem limite"
}

t_context_ignora_link_externo_e_fsmonitor() { # TEST-027
    require_python3
    local proj="${SANDBOX}/proj" out
    mkdir -p "${proj}/docs/dev-workflow"
    printf -- '- segredo-de-fora\n' > "${SANDBOX}/fora"
    ln -s "${SANDBOX}/fora" "${proj}/docs/dev-workflow/LESSONS.md"
    git -C "${proj}" init -q
    printf '#!/bin/sh\ntouch "%s"\n' "${SANDBOX}/executou" > "${SANDBOX}/hook.sh"
    chmod +x "${SANDBOX}/hook.sh"
    git -C "${proj}" config core.fsmonitor "${SANDBOX}/hook.sh"
    out="$(cd "${proj}" && python3 "${SCRIPTS}/context.py" code)"
    ! grep -q 'segredo-de-fora' <<<"${out}" || fail "leu arquivo fora do projeto"
    [[ ! -e "${SANDBOX}/executou" ]] || fail "executou o fsmonitor do repositório"
}

t_metrics_transcript_sintetico() { # TEST-026
    require_python3
    local dir="${SANDBOX}/cfg/projects/p" out
    mkdir -p "${dir}/s/subagents"
    python3 -I - "${dir}" <<'PY'
import json, sys
d = sys.argv[1]
def user(text, sec, **extra):
    return dict(type="user", timestamp=f"2026-01-01T00:00:{sec:02d}Z", turnOrigin="human", message={"content": text}, **extra)
def reply(mid, sec, out, blocks):
    return dict(type="assistant", timestamp=f"2026-01-01T00:00:{sec:02d}Z",
                message={"id": mid, "content": blocks, "usage": {"output_tokens": out, "input_tokens": 1, "cache_read_input_tokens": 10}})
main = [
    user("<command-name>/dev-review</command-name>", 0),
    reply("m1", 1, 5, [{"type": "tool_use", "id": "t1", "name": "Bash", "input": {}}]),
    reply("m1", 1, 5, []),
    {"type": "user", "timestamp": "2026-01-01T00:00:02Z", "message": {"content": [{"type": "tool_result", "tool_use_id": "t1", "is_error": True, "content": "x"}]}},
    reply("m2", 9, 7, [{"type": "text", "text": "ok\nRESULTADO: CHANGES_REQUESTED"}]),
    user("obrigado", 10),
    reply("m3", 11, 1000, []),
]
open(d + "/s.jsonl", "w").write("\n".join(map(json.dumps, main)) + "\nlixo\n")
open(d + "/s/subagents/agent-1.jsonl", "w").write(json.dumps(reply("m9", 3, 100, [])))
PY
    out="$(CLAUDE_METRICS_DIRS="${SANDBOX}/cfg" python3 "${SCRIPTS}/metrics.py" --json)" || fail "saiu com erro"
    printf '%s' "${out}" > "${SANDBOX}/m.json"
    assert_eq "$(json_eval "${SANDBOX}/m.json" '[d["skills"]["dev-review"][k] for k in ("runs","api_calls","output_tokens","tool_calls","tool_errors","seconds")]')" \
        "[1,3,112,1,1,9]" "contagens (dedupe, subagente e fim do turno)"
    assert_eq "$(json_eval "${SANDBOX}/m.json" 'd["skills"]["dev-review"]["outcomes"]')" '{"CHANGES_REQUESTED":1}' "resultado"
}

# Grava em $1 uma execução dev-code iniciada em $2 (até o minuto), com $3 tokens de saída.
fake_run() {
    printf '%s\n' \
        '{"type":"user","timestamp":"'"$2"':00Z","message":{"content":"/dev-code"}}' \
        '{"type":"assistant","timestamp":"'"$2"':09Z","message":{"id":"'"$2"'","content":[],"usage":{"output_tokens":'"$3"'}}}' > "$1"
}

t_metrics_todas_as_sessoes() { # TEST-032
    require_python3
    local dir="${SANDBOX}/cfg/projects/p" out
    mkdir -p "${dir}/s/subagents" "${SANDBOX}/cfg/projects/-tmp-x"
    python3 -I - "${dir}" <<'PY'
import json, sys
d = sys.argv[1]
def reply(mid, out, cache, blocks):
    return dict(type="assistant", timestamp="2026-01-01T00:00:00Z",
                message={"id": mid, "model": "m1", "content": blocks,
                         "usage": {"output_tokens": out, "input_tokens": 1, "cache_read_input_tokens": cache}})
text = {"type": "text", "text": "SEGREDO" + "x" * 33}
tool = {"type": "tool_use", "id": "t1", "input": {"a": "y" * 31}}
think = {"type": "thinking", "thinking": ""}
long = {"type": "text", "text": "z" * 213}
# "b": o thinking vem num registro separado do mesmo id.
main = [reply("a", 100, 10, [text]), reply("a", 100, 10, [tool]),
        reply("b", 150, 250000, [think]), reply("b", 150, 250000, [long])]
open(d + "/s.jsonl", "w").write("\n".join(map(json.dumps, main)) + "\nlixo\n")
open(d + "/copia.jsonl", "w").write(json.dumps(main[0]))
open(d + "/s/subagents/agent-1.jsonl", "w").write(json.dumps(reply("c", 3, 60000, [])))
open(d + "/../-tmp-x/t.jsonl", "w").write(json.dumps(reply("z", 999, 1, [])))
PY
    export CLAUDE_METRICS_DIRS="${SANDBOX}/cfg"
    python3 "${SCRIPTS}/metrics.py" --all --json > "${SANDBOX}/m.json" || fail "saiu com erro"
    assert_eq "$(json_eval "${SANDBOX}/m.json" '[d["total"][k] for k in ("calls","output_tokens","cache_read_input_tokens")]+[d["median_cache_read"]]')" \
        '[3,253,310010,60000]' "totais sem repetição e sem /tmp"
    assert_eq "$(json_eval "${SANDBOX}/m.json" '[d["by_context"][k]["calls"] for k in ("<50k","50-100k","200k+")]+[d["by_agent"]["subagente"]["calls"]]')" \
        '[1,1,1,1]' "faixas e subagente"
    assert_eq "$(json_eval "${SANDBOX}/m.json" 'd["output_origin_estimate"]')" '{"ferramenta":50,"raciocinio":50,"texto":150}' "origem da saída"
    out="$(python3 "${SCRIPTS}/metrics.py" --all)$(cat "${SANDBOX}/m.json")"
    [[ "${out}" != *SEGREDO* ]] || fail "vazou conteúdo"
    ! python3 "${SCRIPTS}/metrics.py" --all --compare "${SANDBOX}/m.json" >/dev/null 2>&1 || fail "aceitou --compare"
    local day
    for day in 2025-12-31 2026-01-02; do
        printf '%s\n' '{"type":"assistant","timestamp":"'"${day}"'T00:00:00Z","message":{"id":"'"${day}"'","content":[],"usage":{"output_tokens":1000}}}' > "${dir}/${day}.jsonl"
    done
    python3 "${SCRIPTS}/metrics.py" --all --since 2026-01-01 --until 2026-01-01 --json > "${SANDBOX}/f.json" || fail "saiu com erro (período)"
    assert_eq "$(json_eval "${SANDBOX}/f.json" '[d["total"]["calls"],d["total"]["output_tokens"],d["sessions"],d["from"],d["to"]]')" \
        '[3,253,2,"2026-01-01","2026-01-01"]' "--all respeita --since/--until"
}
t_metrics_agente_nao_troca_resultado() { # TEST-026, REV-035
    require_python3
    local dir="${SANDBOX}/cfg/projects/p"
    mkdir -p "${dir}/s/subagents"
    python3 -I - "${dir}" <<'PY'
import json, os, sys
d = sys.argv[1]
at = lambda s: f"2026-01-01T00:00:{s:02d}Z"
def reply(mid, sec, text):
    return {"type": "assistant", "timestamp": at(sec), "message": {"id": mid, "content": [{"type": "text", "text": text}], "usage": {"output_tokens": 1}}}
def skill(name, sec):
    return {"type": "user", "isMeta": True, "timestamp": at(sec), "message": {"content": "Base directory for this skill: /x/skills/" + name}}
def write(name, records):
    open(d + name, "w").write("\n".join(map(json.dumps, records)))
write("/s.jsonl", [{"type": "user", "timestamp": at(0), "message": {"content": "/dev-review"}},
                   {"type": "system", "subtype": "local_command", "timestamp": at(20)}])
# O agente lançado depois do fim da sessão principal vem antes do fork na listagem.
write("/s/subagents/agent-a.jsonl", [{"type": "user", "timestamp": at(35), "message": {"content": "audite"}}, reply("late", 36, "parecer APPROVED")])
write("/s/subagents/agent-b.jsonl", [skill("dev-review", 1), reply("f1", 2, "RESULTADO: CHANGES_REQUESTED"), reply("f2", 40, "")])
write("/s/subagents/agent-c.jsonl", [skill("outra", 3), reply("o", 4, "RESULTADO: BLOCKED")])
# Sem fork: o resultado é o da sessão principal, não o do agente.
write("/t.jsonl", [{"type": "user", "timestamp": at(0), "message": {"content": "/dev-code"}}, reply("m", 9, "RESULTADO: CHANGES_REQUESTED")])
os.makedirs(d + "/t/subagents")
write("/t/subagents/agent-a.jsonl", [{"type": "user", "timestamp": at(2), "message": {"content": "revise"}}, reply("g", 3, "RESULTADO: APPROVED")])
PY
    CLAUDE_METRICS_DIRS="${SANDBOX}/cfg" python3 "${SCRIPTS}/metrics.py" --json > "${SANDBOX}/m.json"
    assert_eq "$(json_eval "${SANDBOX}/m.json" '[d["skills"]["dev-review"][k] for k in ("api_calls","seconds","outcomes")]')" \
        '[4,40,{"CHANGES_REQUESTED":1}]' "resultado do fork, uso dos agentes somado"
    assert_eq "$(json_eval "${SANDBOX}/m.json" 'd["skills"]["dev-code"]["outcomes"]')" '{"CHANGES_REQUESTED":1}' "agente sem fork"
}

t_metrics_compare_so_execucoes_novas() { # TEST-026, REV-036
    require_python3
    local dir="${SANDBOX}/cfg/projects/p" out
    mkdir -p "${dir}"
    export CLAUDE_METRICS_DIRS="${SANDBOX}/cfg"
    fake_run "${dir}/antes.jsonl" "2026-01-01T10:00" 100
    python3 "${SCRIPTS}/metrics.py" --json > "${SANDBOX}/snap.json"
    out="$(python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/snap.json")"
    grep -q 'dev-code: sem dados novos' <<<"${out}" || fail "comparou o snapshot com ele mesmo"
    # Mesmo dia do snapshot, mais tarde: conta como nova.
    fake_run "${dir}/depois.jsonl" "2026-01-01T11:00" 50
    out="$(python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/snap.json")"
    grep -q 'dev-code (n=1 -> 1)' <<<"${out}" || fail "incluiu execução antiga"
    grep -q -- '-50%' <<<"${out}" || fail "variação"
    # Snapshot antigo, sem "last_start": só datas posteriores a "to".
    python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); d.pop("last_start"); json.dump(d,open(sys.argv[1],"w"))' "${SANDBOX}/snap.json"
    out="$(python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/snap.json")"
    grep -q 'dev-code: sem dados novos' <<<"${out}" || fail "snapshot antigo sobreposto"
}

t_metrics_snapshot_periodo_vigente() { # TEST-026, REV-043
    require_python3
    local dir="${SANDBOX}/cfg/projects/p" out
    mkdir -p "${dir}"
    export CLAUDE_METRICS_DIRS="${SANDBOX}/cfg"
    fake_run "${dir}/a.jsonl" "2026-01-01T10:00" 1000
    fake_run "${dir}/b.jsonl" "2026-01-01T10:30" 1000
    python3 "${SCRIPTS}/metrics.py" --json > "${SANDBOX}/s1.json"
    fake_run "${dir}/c.jsonl" "2026-01-01T11:00" 100
    python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/s1.json" --json > "${SANDBOX}/s2.json"
    assert_eq "$(json_eval "${SANDBOX}/s2.json" '[d["skills"]["dev-code"][k] for k in ("runs","output_tokens")]')" \
        '[1,100]' "snapshot trouxe o histórico anterior"
    fake_run "${dir}/d.jsonl" "2026-01-01T12:00" 200
    out="$(python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/s2.json")"
    grep -q -- '+100%' <<<"${out}" || fail "escondeu a regressão"
    # Sem execução nova, o snapshot mantém o corte: o histórico não volta.
    python3 "${SCRIPTS}/metrics.py" --compare "${SANDBOX}/s2.json" --until 2025-01-01 --json > "${SANDBOX}/s3.json"
    assert_eq "$(json_eval "${SANDBOX}/s3.json" 'd["last_start"]')" \
        "$(json_eval "${SANDBOX}/s2.json" 'd["last_start"]')" "perdeu o corte"
}

t_context_ids_em_estado_cheio() { # TEST-027, REV-044
    require_python3
    local proj="${SANDBOX}/proj" docs="${SANDBOX}/proj/docs/dev-workflow" out i
    mkdir -p "${docs}"
    git -C "${proj}" init -q
    for ((i = 1; i <= 15; i++)); do : > "${proj}/arquivo-${i}-$(printf '%0150d' 0)"; done
    { for ((i = 0; i < 4; i++)); do printf -- '- **Status:** %0220d\n' 0; done
      for ((i = 1; i <= 12; i++)); do printf '| STEP-%03d | %0220d | PENDING | - |\n' "$i" 0; done; } > "${docs}/STATUS.md"
    for ((i = 1; i <= 40; i++)); do printf -- '- licao-%02d %0220d\n' "$i" 0; done > "${docs}/LESSONS.md"
    out="$(cd "${proj}" && python3 "${SCRIPTS}/context.py")"
    grep -q 'estado truncado' <<<"${out}" || fail "o estado não chegou ao limite"
    grep -q 'Próximos IDs livres: STEP-013' <<<"${out}" || fail "perdeu os próximos IDs"
}

t_status_curto_e_registros_em_steps() { # TEST-036
    require_python3
    local docs="${SANDBOX}/proj/docs/dev-workflow" out f
    ! grep -q 'registro$' "${SKILLS}/shared/templates/STATUS.md" || fail "template guarda registro no STATUS"
    for f in shared/core.md dev-code/SKILL.md dev-review/SKILL.md; do
        grep -q 'steps/STEP-' "${SKILLS}/${f}" || fail "${f} sem steps/"
    done
    mkdir -p "${docs}/steps"
    printf '| STEP-001 | a | APPROVED | - |\n| STEP-002 | b | IMPLEMENTED | 001 |\n' > "${docs}/STATUS.md"
    printf '## STEP-002\nTEST-007 REV-004\n' > "${docs}/steps/STEP-002.md"
    out="$(cd "${SANDBOX}/proj" && python3 "${SCRIPTS}/context.py" code)"
    grep -q '2 registradas, 1 não aprovadas' <<<"${out}" || fail "contagem de etapas"
    grep -q 'TEST-008' <<<"${out}" || fail "próximo ID ignora steps/"
}

t_context_etapa_alvo() { # TEST-037
    require_python3
    local proj="${SANDBOX}/proj" docs="${SANDBOX}/proj/docs/dev-workflow" out i
    mkdir -p "${docs}/reviews" "${docs}/steps"
    run_context() { out="$(cd "${proj}" && python3 "${SCRIPTS}/context.py" "$1")" || fail "saiu com erro"; }
    block() { sed -n '/^## Etapa-alvo/,/^## Template/p' <<<"${out}"; }
    printf '%s\n' '| STEP-001 | a | APPROVED | - |' '| STEP-002 | b | BLOCKED | 001 |' \
        '| STEP-003 | c | PENDING | 001, 002 |' '| STEP-004 | d | PENDING | 001 |' \
        '| STEP-005 | e | IMPLEMENTED | - |' > "${docs}/STATUS.md"
    printf '%s\n' '# R' '## Emenda 1' '| STEP-004 | antiga |' '## Emenda 2' 'risco-novo' '| STEP-004 | nova |' \
        '### STEP-005 — e' 'criterio-cinco' '## Fim' 'fora-da-secao' > "${docs}/ROADMAP.md"
    printf '# RVW-001 — STEP-004\n' > "${docs}/reviews/RVW-001.md"
    printf '# RVW-002 — STEP-004\n' > "${docs}/reviews/RVW-002.md"
    printf '# RVW-003 — STEP-005 (outra etapa)\nSTEP-004\n' > "${docs}/reviews/RVW-003.md"

    run_context code
    grep -q '^STEP-004 — primeira PENDING' <<<"${out}" || fail "escolheu etapa errada (dependência bloqueada)"
    grep -q 'risco-novo' <<<"${out}" || fail "sem a seção da etapa"
    grep -q 'também aparece a partir das linhas 2' <<<"${out}" || fail "não avisou a duplicata"
    grep -q 'reviews/RVW-002.md' <<<"${out}" || fail "última revisão errada"
    grep -q 'steps/STEP-004.md (sem registro)' <<<"${out}" || fail "registro"

    sed -i 's/| d | PENDING/| d | CHANGES_REQUESTED/' "${docs}/STATUS.md"
    git -C "${proj}" init -q
    git -C "${proj}" add -A
    git -C "${proj}" -c user.name=t -c user.email=t@t commit -qm base
    printf 'x\n' >> "${docs}/ROADMAP.md"
    run_context review
    grep -q '^STEP-005 — primeira IMPLEMENTED' <<<"${out}" || fail "review escolheu etapa errada"
    grep -q 'criterio-cinco' <<<"${out}" || fail "seção por título"
    ! block | grep -q 'fora-da-secao' || fail "passou do fim da seção"
    grep -q '1 file changed' <<<"${out}" || fail "sem diff --stat"
    run_context code
    grep -q '^STEP-004 — primeira CHANGES_REQUESTED' <<<"${out}" || fail "não priorizou CHANGES_REQUESTED"

    { printf '## Grande\n'; for ((i = 0; i < 3000; i++)); do printf 'linha %d xxxxxxxxxxxxxxxxxxxx\n' "$i"; done
      printf '| STEP-004 | no-fim |\n'; } > "${docs}/ROADMAP.md"
    run_context code
    grep -q 'seção truncada' <<<"${out}" || fail "sem aviso de corte"
    grep -q 'no-fim' <<<"${out}" || fail "corte perdeu a linha da etapa"
    (( $(block | wc -m) <= 6001 )) || fail "bloco sem limite: $(block | wc -m)"

    printf '| STEP-001 | a | APPROVED | - |\n' > "${docs}/STATUS.md"
    run_context code
    grep -q 'Sem etapa-alvo' <<<"${out}" || fail "sem etapa elegível"
    run_context planning
    ! grep -q 'Etapa-alvo' <<<"${out}" || fail "outras skills não recebem etapa"

    # REV-051: estado anotado conta; título que começa por um estado, não.
    local state
    for state in 'CHANGES_REQUESTED (REV-001)' '**CHANGES_REQUESTED**' '`CHANGES_REQUESTED` — RVW-001'; do
        printf '| STEP-001 | IN_PROGRESS na skill | %s | - |\n| STEP-002 | b | PENDING | - |\n' "${state}" > "${docs}/STATUS.md"
        run_context code
        grep -q '^STEP-001 — primeira CHANGES_REQUESTED' <<<"${out}" || fail "estado anotado: ${state}"
    done
    # REV-053
    printf '| STEP-001 | a | PENDING | - |\n| STEP-002 | b | IN_PROGRESS | - |\n' > "${docs}/STATUS.md"
    run_context code
    grep -q '^STEP-002 — primeira IN_PROGRESS' <<<"${out}" || fail "IN_PROGRESS antes de PENDING"
    # REV-052
    printf '%s\n' '### STEP-002 — b' 'texto' '## Emenda' '| STEP-002 | muda |' > "${docs}/ROADMAP.md"
    run_context code
    grep -q 'em tabela nas linhas 4' <<<"${out}" || fail "emenda em tabela sem aviso"
    # REV-054
    rm "${docs}/STATUS.md"
    run_context review
    grep -q '^git diff --stat HEAD' <<<"${out}" || fail "review sem tabela omitiu o diff"
    run_context code
    ! grep -q 'Etapa-alvo' <<<"${out}" || fail "code sem tabela não tem etapa"
}

t_build_plugin() { # TEST-031
    local out="${SANDBOX}/dist"
    "${REPO_ROOT}/scripts/build-plugin.sh" "${out}" >/dev/null || fail "build falhou"
    diff -r -x __pycache__ "${SKILLS}/shared" "${out}/skills/shared" >/dev/null || fail "shared difere"
    cmp -s "${SKILLS}/dev-review/SKILL.md" "${out}/skills/dev-review/SKILL.md" || fail "skill difere"
    cmp -s "${REPO_ROOT}/claude/agents/security-auditor.md" "${out}/agents/security-auditor.md" || fail "agente difere"
    "${REPO_ROOT}/scripts/build-plugin.sh" "${out}" >/dev/null || fail "não regenerou"
    ! "${REPO_ROOT}/scripts/build-plugin.sh" "${SANDBOX}/proj" >/dev/null 2>&1 || fail "sobrescreveu diretório alheio"
    [[ -d "${SANDBOX}/proj" ]] || fail "apagou diretório alheio"
    # REV-038: manifesto de mesmo nome não basta; com .git, nem com o marcador.
    local other="${SANDBOX}/checkout"
    mkdir -p "${other}/.claude-plugin"
    printf '{"name": "dev-workflow"}\n' > "${other}/.claude-plugin/plugin.json"
    printf 'x\n' > "${other}/NOTAS.md"
    ! "${REPO_ROOT}/scripts/build-plugin.sh" "${other}" >/dev/null 2>&1 || fail "aceitou diretório sem marcador"
    [[ -f "${other}/NOTAS.md" ]] || fail "apagou diretório sem marcador"
    mkdir "${out}/.git"
    ! "${REPO_ROOT}/scripts/build-plugin.sh" "${out}" >/dev/null 2>&1 || fail "aceitou diretório com .git"
    [[ -d "${out}/.git" ]] || fail "apagou .git"
}

run_test "TEST-029 frontmatter e orçamento de tamanho" t_frontmatter_e_orcamento
run_test "TEST-028 caminhos referenciados existem" t_caminhos_referenciados_existem
run_test "TEST-027 context.py em projeto vazio" t_context_em_projeto_vazio
run_test "TEST-027 context.py com artefatos grandes" t_context_com_artefatos_grandes
run_test "TEST-027 repositório hostil" t_context_ignora_link_externo_e_fsmonitor
run_test "TEST-026 métricas sobre transcript sintético" t_metrics_transcript_sintetico
run_test "TEST-027 templates e guia de stack" t_context_templates_e_stack
run_test "TEST-026 execução em fork no modo headless" t_metrics_fork_headless
run_test "TEST-031 pacote do plugin" t_build_plugin
run_test "TEST-032 métricas de todas as sessões" t_metrics_todas_as_sessoes
run_test "TEST-026 agente não troca o resultado" t_metrics_agente_nao_troca_resultado
run_test "TEST-026 --compare só com execuções novas" t_metrics_compare_so_execucoes_novas
run_test "TEST-027 lições recentes sobrevivem ao limite" t_context_mantem_licoes_recentes
run_test "TEST-026 snapshot só com o período vigente" t_metrics_snapshot_periodo_vigente
run_test "TEST-027 próximos IDs com estado cheio" t_context_ids_em_estado_cheio
run_test "TEST-036 STATUS curto e registros em steps/" t_status_curto_e_registros_em_steps
run_test "TEST-037 etapa-alvo em context.py" t_context_etapa_alvo
finish_tests
