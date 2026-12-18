#!/usr/bin/env bash
#
# tests/audit/mutate.sh — mutação dirigida em cópia do projeto (REQ-035).
#
# Lê AUDIT_OUT/coverage.json (gerado por coverage.sh), copia o projeto para um diretório novo
# em TMPDIR, aplica um operador por vez só nas linhas cobertas e roda apenas os testes que
# cobrem a linha (AUDIT_ONLY). Mutante que quebra `bash -n` é descartado. O projeto real nunca
# é alterado: o hash dele é conferido antes e depois.
#
# Parâmetros (variáveis; padrões reproduzem o uso em linux-config):
#   AUDIT_ROOT          raiz do projeto                          (dois níveis acima deste script)
#   AUDIT_OUT           diretório de saída e de coverage.json    (<raiz>/tests/audit/out)
#   AUDIT_CMD           comando que roda uma suíte; "{}" = caminho   (bash {})
#   AUDIT_MAX_MUTANTS   máximo de mutantes executados (0 = todos)    (50)
#   AUDIT_TIME_LIMIT    segundos totais; o restante vira NAO_EXECUTADO   (600)
#   AUDIT_TEST_TIMEOUT  segundos por execução de teste; estouro conta como morto (60)
#
# Saída: relatório em stdout e AUDIT_OUT/{mutants.tsv,mutation.json,mutation-report.txt}.
# Código: 0 ok; 2 uso inválido; 3 sem coverage.json; 4 hash do projeto mudou.

set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "uso: $(basename -- "$0")   (configuração por variáveis AUDIT_*; ver cabeçalho)" >&2
    exit 2
fi

SELF_DIR="$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${AUDIT_ROOT:-$(cd -P "${SELF_DIR}/../.." && pwd)}"
[[ -d "${ROOT}" ]] || { echo "AUDIT_ROOT inexistente: ${ROOT}" >&2; exit 2; }
ROOT="$(cd -P "${ROOT}" && pwd)"
OUT="${AUDIT_OUT:-${ROOT}/tests/audit/out}"
mkdir -p "${OUT}"
OUT="$(cd -P "${OUT}" && pwd)"
[[ -f "${OUT}/coverage.json" ]] || { echo "sem ${OUT}/coverage.json: rode coverage.sh antes" >&2; exit 3; }

BASE_TMP="$(cd -P "${TMPDIR:-/tmp}" && pwd)"
case "${BASE_TMP}/" in
    "${ROOT}/"*) echo "TMPDIR dentro do projeto (${BASE_TMP}); a cópia não pode ficar no repositório" >&2; exit 2 ;;
esac
WORK="$(mktemp -d "${BASE_TMP}/mut.XXXXXX")"
trap 'chmod -R u+w "${WORK}" 2>/dev/null; rm -rf -- "${WORK}"' EXIT
COPY="${WORK}/proj"
mkdir -p "${COPY}"

excl=(--exclude=./.git)
case "${OUT}/" in "${ROOT}/"*) excl+=("--exclude=./${OUT#"${ROOT}"/}") ;; esac

tree_hash() {
    (cd "${ROOT}" && find . -name .git -prune -o -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | grep -v -F "  ./${OUT#"${ROOT}"/}/" | sha256sum | cut -d' ' -f1)
}

before="$(tree_hash)"
tar -C "${ROOT}" "${excl[@]}" -cf - . | tar -C "${COPY}" -xf -

rc=0
python3 -I "${SELF_DIR}/mutate.py" "${ROOT}" "${COPY}" "${OUT}/coverage.json" "${OUT}" | tee "${OUT}/mutation-report.txt" || rc=$?

after="$(tree_hash)"
if [[ "${before}" != "${after}" ]]; then
    echo "ERRO: o projeto real mudou durante a mutação" >&2
    exit 4
fi
exit "${rc}"
