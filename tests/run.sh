#!/usr/bin/env bash
#
# tests/run.sh — executa toda a verificação automatizada (STEP-008):
#   1. shellcheck em todos os .sh do repositório (TEST-015);
#   2. cada tests/test_*.sh (TEST-001…TEST-016; o TEST-012 está em
#      test_security.sh).
#
# Isolamento: cada suíte roda com HOME e TMPDIR novos e vazios, dentro de
# um diretório de execução próprio. As suítes já criam um HOME temporário
# por teste; o HOME de controle serve para provar que nada foi escrito
# fora deles: se ele não estiver vazio depois da suíte, é falha.
#
# Não inclui o teste em container (tests/container/), que usa rede e docker.
#
# Uso: tests/run.sh [suíte...]     ex.: tests/run.sh test_packages
# Saída: 0 se tudo passou; 1 em qualquer falha; 2 em uso inválido.

set -euo pipefail

TESTS_DIR="$(cd -P "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd -P "${TESTS_DIR}/.." && pwd)"

failures=()
skipped_lint=0
skipped_tests=0

suites=()
if [[ $# -eq 0 ]]; then
    for f in "${TESTS_DIR}"/test_*.sh; do suites+=("$(basename -- "${f}" .sh)"); done
else
    for s in "$@"; do
        s="$(basename -- "${s}" .sh)"
        [[ -f "${TESTS_DIR}/${s}.sh" ]] || { echo "suíte desconhecida: ${s}" >&2; exit 2; }
        suites+=("${s}")
    done
fi

RUN_DIR="$(mktemp -d "${TMPDIR:-/tmp}/dt.XXXXXX")"
trap 'chmod -R u+w "${RUN_DIR}" 2>/dev/null; rm -rf -- "${RUN_DIR}"' EXIT

# ---------------------------------------------------------------- lint
echo "== shellcheck"
if command -v shellcheck >/dev/null; then
    mapfile -d '' sh_files < <(cd "${REPO_DIR}" && find . -name .git -prune -o -type f -name '*.sh' -print0 | LC_ALL=C sort -z)
    if (cd "${REPO_DIR}" && shellcheck -x "${sh_files[@]}"); then
        echo "PASS  shellcheck (${#sh_files[@]} arquivos)"
    else
        echo "FAIL  shellcheck"
        failures+=("shellcheck")
    fi
else
    echo "SKIP  shellcheck não instalado (está em packages/apt.txt)"
    skipped_lint=1
fi

# -------------------------------------------------------------- suítes
# Nomes curtos: o TEST-007 cria um socket do tmux dentro do TMPDIR, e
# sockets Unix têm limite de ~107 bytes de caminho.
i=0
for s in "${suites[@]}"; do
    i=$((i + 1))
    echo
    echo "== ${s}"
    dir="${RUN_DIR}/${i}"
    home="${dir}/h"
    tmp="${dir}/t"
    mkdir -p "${home}" "${tmp}"
    rc=0
    (cd "${dir}" && HOME="${home}" TMPDIR="${tmp}" "${TESTS_DIR}/${s}.sh" | tee "${dir}/saida") || rc=$?
    # Testes pulados aparecem no resumo final (REV-023).
    n="$(sed -nE 's/.*, ([0-9]+) pulados$/\1/p' "${dir}/saida" | tail -n 1)"
    skipped_tests=$((skipped_tests + ${n:-0}))
    if [[ "${rc}" -ne 0 ]]; then
        failures+=("${s}")
    fi
    # Nada pode sobrar no HOME de controle nem no TMPDIR da suíte.
    leftover="$(cd "${dir}" && find h t -mindepth 1 | head -n 5)"
    if [[ -n "${leftover}" ]]; then
        printf 'FAIL  %s deixou arquivos fora do sandbox:\n%s\n' "${s}" "${leftover}"
        failures+=("${s}: arquivos fora do sandbox")
    fi
done

# -------------------------------------------------------------- resumo
echo
if [[ "${#failures[@]}" -eq 0 ]]; then
    msg="OK: ${#suites[@]} suítes"
    [[ "${skipped_lint}" -eq 0 ]] && msg+=" + shellcheck" || msg+=" (shellcheck pulado)"
    [[ "${skipped_tests}" -eq 0 ]] || msg+=", ${skipped_tests} teste(s) pulado(s): veja os SKIP acima"
    echo "${msg}"
    exit 0
fi
echo "FALHAS: ${failures[*]}"
exit 1
