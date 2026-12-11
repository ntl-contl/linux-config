# shellcheck shell=bash
#
# modules/claude.sh — mapa de links do Claude Code (STEP-004).
#
# Contrato de módulo (ADR-006): define `claude_items`, que declara cada par
# origem -> destino chamando `item <origem-no-repo> <destino-no-home>`.
# A função `item` é fornecida por quem chama. Requer REPO_DIR e HOME.
#
# Fonte única (ADR-003): as mesmas skills, agents e CLAUDE.md do repo são
# linkados em todos os perfis. Links granulares, um por skill e por agent
# (ADR-002): os diretórios skills/ e agents/ dos perfis continuam reais,
# para que o conteúdo gerenciado pelo Claude Code (skills/synced,
# skills/.trash) nunca vá para dentro do repositório.
#
# Os itens são descobertos dinamicamente em claude/skills/*/ e
# claude/agents/*.md: para versionar uma skill nova, basta colocá-la no
# repo e rodar o instalador de novo.
#
# settings.json: um por perfil (ADR-003), em claude/profiles/<nome>/.
# O Claude Code grava através do link sem substituí-lo (validado no
# STEP-005, TEST-016), então as alterações feitas pelo /config ou por
# `claude plugin` chegam direto ao repositório.

# Perfis: "<nome>:<diretório relativo ao HOME>". O nome identifica o
# settings.json do perfil (claude/profiles/<nome>/, STEP-005).
#   default   ~/.claude            (claude)
#   terminal  ~/.claude-terminal   (claude-alt: CLAUDE_CONFIG_DIR, ver bash/devenv)
CLAUDE_PROFILES=("default:.claude" "terminal:.claude-terminal")

# Nomes reservados pelo Claude Code dentro de skills/: nunca linkar.
_claude_is_managed_name() {
    [[ "$1" == .* || "$1" == "synced" ]]
}

claude_items() {
    local profile dir path name
    for profile in "${CLAUDE_PROFILES[@]}"; do
        dir="${HOME}/${profile#*:}"

        path="${REPO_DIR}/claude/profiles/${profile%%:*}/settings.json"
        if [[ -f "${path}" ]]; then
            item "${path}" "${dir}/settings.json"
        fi

        for path in "${REPO_DIR}"/claude/skills/*/; do
            [[ -d "${path}" ]] || continue          # glob sem resultado
            path="${path%/}"
            name="${path##*/}"
            _claude_is_managed_name "${name}" && continue
            item "${path}" "${dir}/skills/${name}"
        done

        for path in "${REPO_DIR}"/claude/agents/*.md; do
            [[ -f "${path}" ]] || continue
            item "${path}" "${dir}/agents/${path##*/}"
        done

        if [[ -f "${REPO_DIR}/claude/CLAUDE.md" ]]; then
            item "${REPO_DIR}/claude/CLAUDE.md" "${dir}/CLAUDE.md"
        fi
    done
}
