#!/usr/bin/env bash
#
# tests/audit/coverage.sh — cobertura de linhas por teste via xtrace (REQ-034).
#
# Roda cada suíte com AUDIT_TRACE_DIR; o gancho de run_test (tests/helpers.sh) grava um
# rastro por teste, inclusive dos bash filhos (BASH_ENV só dentro de cada teste). Depois
# chama analyze.py. HOME e TMPDIR da execução são novos, como em tests/run.sh. Não altera
# o repositório; as saídas vão para AUDIT_OUT.
#
# Parâmetros (variáveis de ambiente; padrões reproduzem o uso em linux-config):
#   AUDIT_ROOT    raiz do projeto                       (padrão: dois níveis acima deste script)
#   AUDIT_SUITES  globs das suítes, relativos à raiz    (tests/test_*.sh)
#   AUDIT_SRC     arquivos/diretórios-fonte, relativos à raiz   (install.sh lib modules scripts claude)
#   AUDIT_CMD     comando que roda uma suíte; "{}" vira o caminho   (bash {})
#   AUDIT_OUT     diretório de saída                    (<raiz>/tests/audit/out)
# Outro projeto precisa de um runner que honre AUDIT_TRACE_DIR/AUDIT_ONLY como o run_test daqui.
#
# Saída: relatório em stdout e AUDIT_OUT/{report.txt,coverage.json,suites.tsv,saida/}.
# Código: 0 ok; 2 uso inválido; 3 sem rastros.

set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "uso: $(basename -- "$0")   (configuração por variáveis AUDIT_*; ver cabeçalho)" >&2
    exit 2
fi

SELF_DIR="$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${AUDIT_ROOT:-$(cd -P "${SELF_DIR}/../.." && pwd)}"
SUITES_GLOB="${AUDIT_SUITES:-tests/test_*.sh}"
SRC="${AUDIT_SRC:-install.sh lib modules scripts claude}"
CMD="${AUDIT_CMD:-bash {}}"
OUT="${AUDIT_OUT:-${ROOT}/tests/audit/out}"

[[ -d "${ROOT}" ]] || { echo "AUDIT_ROOT inexistente: ${ROOT}" >&2; exit 2; }
ROOT="$(cd -P "${ROOT}" && pwd)"
mkdir -p "${OUT}"
OUT="$(cd -P "${OUT}" && pwd)"

suites=()
cd -- "${ROOT}"
for g in ${SUITES_GLOB}; do
    # shellcheck disable=SC2231  # o glob é intencional
    for f in ${g}; do [[ -f "${f}" ]] && suites+=("${f}"); done
done
[[ ${#suites[@]} -gt 0 ]] || { echo "nenhuma suíte casa com: ${SUITES_GLOB}" >&2; exit 2; }

TRACE="${OUT}/trace"
rm -rf -- "${TRACE}"
mkdir -p "${TRACE}"
: > "${OUT}/suites.tsv"
rm -rf -- "${OUT}/saida"
mkdir -p "${OUT}/saida"

RUN_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cv.XXXXXX")"
trap 'chmod -R u+w "${RUN_DIR}" 2>/dev/null; rm -rf -- "${RUN_DIR}"' EXIT

i=0
for s in "${suites[@]}"; do
    i=$((i + 1))
    mkdir -p "${RUN_DIR}/${i}/h" "${RUN_DIR}/${i}/t"
    rc=0
    # shellcheck disable=SC2086  # CMD é uma linha de comando com palavras separadas
    (cd "${RUN_DIR}/${i}" && HOME="${RUN_DIR}/${i}/h" TMPDIR="${RUN_DIR}/${i}/t" AUDIT_ROOT="${ROOT}" AUDIT_TRACE_DIR="${TRACE}" \
        ${CMD//\{\}/${ROOT}/${s}} >"${RUN_DIR}/${i}/saida" 2>&1) || rc=$?
    cp -- "${RUN_DIR}/${i}/saida" "${OUT}/saida/$(basename -- "${s}").txt"
    printf '%s\t%s\n' "${s}" "${rc}" >> "${OUT}/suites.tsv"
done

# shellcheck disable=SC2086  # AUDIT_SRC é uma lista de palavras
python3 -I "${SELF_DIR}/analyze.py" "${TRACE}" "${ROOT}" "${OUT}/coverage.json" ${SRC} | tee "${OUT}/report.txt"
