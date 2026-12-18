# shellcheck shell=bash
#
# tests/helpers.sh — infraestrutura comum dos testes.
#
# Carregar com `source` no início de cada tests/test_*.sh. O arquivo de
# teste deve definir `setup_env`, que cria o sandbox e define SANDBOX e
# HOME (temporário). Cada teste roda em subshell próprio; o sandbox é
# apagado ao final. O HOME real nunca pode ser usado (trava em run_test).

TESTS_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC2034  # usada pelos tests/test_*.sh que carregam este arquivo
REPO_ROOT="$(cd -P "${TESTS_DIR}/.." && pwd)"
REAL_HOME="${HOME}"

PASSED=0
FAILED=0
SKIPPED=0

# Código de saída de um teste que não pôde rodar neste ambiente
# (convenção do automake). Use `skip "<motivo>"` dentro do teste.
SKIP_RC=77
skip() { printf '    (pulado: %s)\n' "$1"; exit "${SKIP_RC}"; }

# JSON sem depender de `jq`, que não vem instalado por padrão (REV-015).
# python3 é padrão no Mint/Ubuntu; sem ele, o teste é pulado com motivo.
# json_object <arquivo>: sucesso se o arquivo é JSON válido e um objeto.
json_object() {
    python3 -I -c 'import json, sys
with open(sys.argv[1]) as f:
    sys.exit(0 if isinstance(json.load(f), dict) else 1)' "$1" 2>/dev/null
}
# json_eval <arquivo> <expressão python sobre `d`>: imprime o resultado em JSON
# compacto (chaves na ordem da expressão).
json_eval() {
    python3 -I -c 'import json, sys
with open(sys.argv[1]) as f:
    d = json.load(f)
print(json.dumps(eval(sys.argv[2]), separators=(",", ":"), ensure_ascii=False))' "$1" "$2"
}
require_python3() { command -v python3 >/dev/null || skip "python3 não instalado"; }

# Encerra o teste atual. Usa `exit` (não `return`) porque cada teste roda
# em um subshell próprio: assim a falha interrompe o teste mesmo em
# contextos onde o bash desliga o `set -e` (condições de if, &&, ||).
fail() { printf '    falhou: %s\n' "$*" >&2; exit 1; }

assert_link_to() { # <link> <alvo-esperado>
    [[ -L "$1" ]] || fail "não é symlink: $1"
    [[ "$(readlink -- "$1")" == "$2" ]] || fail "$1 aponta para '$(readlink -- "$1")', esperado '$2'"
}

# chmod_safe <modo> <caminho>: único jeito de testes mudarem permissões
# (RISK-008). `chmod` segue links: um link do HOME de teste para o repo faria
# o teste alterar o repositório real (ocorreu na RVW-015). Só age em arquivo
# ou diretório REAL (não link) cujo caminho resolvido está dentro do HOME de
# teste. A limpeza do run_test restaura as permissões (u+rwx) antes do rm.
chmod_safe() {
    local mode="$1" path="$2" real
    [[ -e "${path}" && ! -L "${path}" ]] || fail "chmod_safe: não é um arquivo/diretório real: ${path}"
    real="$(realpath -- "${path}")"
    [[ "${HOME}" == "${SANDBOX}"/* && "${real}" == "${HOME}"/* ]] \
        || fail "chmod_safe: fora do HOME de teste (${real})"
    chmod "${mode}" -- "${path}"
}

assert_contains() { # <texto> <trecho> <descrição>
    [[ "$1" == *"$2"* ]] || fail "$3: '$2' ausente em: $1"
}

assert_eq() { # <obtido> <esperado> <descrição>
    [[ "$1" == "$2" ]] || fail "$3: obtido '$1', esperado '$2'"
}

# Snapshot da árvore: caminho, tipo, alvo de link e hash do conteúdo.
snapshot() {
    (cd "$1" && find . -printf '%p|%y|%l\n' | LC_ALL=C sort
     find . -type f -exec sha256sum {} + 2>/dev/null | LC_ALL=C sort)
}

_guard_sandbox() {
    if [[ -z "${SANDBOX:-}" || "${HOME}" == "${REAL_HOME}" || "${HOME}" != "${SANDBOX}"/* ]]; then
        echo "ABORT: HOME do teste não está dentro do sandbox (${HOME})" >&2
        exit 2
    fi
}

AUDIT_SEQ=0
_audit_trace_on() { # <arquivo de trace>; só com AUDIT_TRACE_DIR (tests/audit/coverage.sh)
    exec {AUDIT_TFD}>>"$1"
    export AUDIT_TRACE_FILE="$1" BASH_ENV="${TESTS_DIR}/audit/trace_env.sh"
    BASH_XTRACEFD="${AUDIT_TFD}"
    PS4='+${BASH_SOURCE:-}:${LINENO}:'
    set -x
}

run_test() { # <nome> <função>
    local name="$1" fn="$2" out rc tf=""
    [[ -z "${AUDIT_ONLY:-}" || "${AUDIT_ONLY}" == "${name}" ]] || return 0
    if [[ -n "${AUDIT_TRACE_DIR:-}" ]]; then
        local suite="${BASH_SOURCE[1]}"
        suite="${suite#"${AUDIT_ROOT:-${REPO_ROOT}}"/}"
        AUDIT_SEQ=$((AUDIT_SEQ + 1))
        tf="${AUDIT_TRACE_DIR}/${suite//\//__}.${AUDIT_SEQ}.trace"
        printf '%s\t%s\t%s\n' "${suite}" "${AUDIT_SEQ}" "${name}" >> "${AUDIT_TRACE_DIR}/index.tsv"
    fi
    # Não executar o teste dentro de `if`: nesse contexto o bash ignora o
    # `set -e` em todo o subshell e só o último comando decide o resultado.
    set +e
    out="$( (set -euo pipefail
             setup_env
             _guard_sandbox
             trap 'chmod -R u+rwx "${SANDBOX}" 2>/dev/null; rm -rf "${SANDBOX}"' EXIT
             [[ -z "${tf}" ]] || _audit_trace_on "${tf}"
             "${fn}") 2>&1 )"
    rc=$?
    set -e
    if [[ "${rc}" -eq 0 ]]; then
        printf 'PASS  %s\n' "${name}"
        PASSED=$((PASSED + 1))
    elif [[ "${rc}" -eq "${SKIP_RC}" ]]; then
        printf 'SKIP  %s\n%s\n' "${name}" "${out}"
        SKIPPED=$((SKIPPED + 1))
    else
        printf 'FAIL  %s\n%s\n' "${name}" "${out}"
        FAILED=$((FAILED + 1))
    fi
}

finish_tests() {
    if [[ "${SKIPPED}" -gt 0 ]]; then
        printf '\n%d passaram, %d falharam, %d pulados\n' "${PASSED}" "${FAILED}" "${SKIPPED}"
    else
        printf '\n%d passaram, %d falharam\n' "${PASSED}" "${FAILED}"
    fi
    [[ "${FAILED}" -eq 0 ]]
}
