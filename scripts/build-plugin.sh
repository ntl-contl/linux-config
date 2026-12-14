#!/usr/bin/env bash
#
# scripts/build-plugin.sh — monta o plugin dev-workflow a partir da fonte
# única (claude/ e plugin/). Não publica nada.
#
# Uso: scripts/build-plugin.sh [diretório-de-saída]   (padrão: dist/dev-workflow)
# O diretório de saída não pode existir, a menos que seja uma saída anterior:
# com o arquivo marcador e sem .git.

set -euo pipefail

REPO_DIR="$(cd -P "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
OUT="${1:-${REPO_DIR}/dist/dev-workflow}"
MARKER=".dev-workflow-build"

if [[ -e "${OUT}" ]]; then
    [[ -f "${OUT}/${MARKER}" && ! -e "${OUT}/.git" ]] \
        || { echo "recusado: '${OUT}' existe e não é uma saída deste script (sem ${MARKER} ou com .git)" >&2; exit 2; }
    rm -rf -- "${OUT}"
fi

mkdir -p "${OUT}/.claude-plugin" "${OUT}/skills" "${OUT}/agents"
: > "${OUT}/${MARKER}"
cp "${REPO_DIR}"/plugin/{plugin.json,marketplace.json,icon.png} "${OUT}/.claude-plugin/"
cp "${REPO_DIR}"/plugin/{README.md,LICENSE} "${OUT}/"
for dir in "${REPO_DIR}"/claude/skills/dev-* "${REPO_DIR}/claude/skills/shared"; do
    cp -R "${dir}" "${OUT}/skills/"
done
cp "${REPO_DIR}"/claude/agents/*.md "${OUT}/agents/"
find "${OUT}" \( -name '__pycache__' -o -name '*~' \) -prune -exec rm -rf {} +

echo "plugin gerado em ${OUT}"
