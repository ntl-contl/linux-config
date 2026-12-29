# shellcheck shell=bash
#
# modules/claude.sh — mapa de links do Claude Code (STEP-004).
#
# Contrato de módulo (ADR-006): define `claude_items`, que declara cada par
# origem -> destino chamando `item <origem-no-repo> <destino-no-home>` (link)
# ou `local_item <import|settings> <origem> <destino>` (arquivo da máquina,
# ver lib/claude-local.sh). Ambas são fornecidas por quem chama. Requer
# REPO_DIR e HOME.
#
# Fonte única (ADR-003): as mesmas skills, agents e hooks do repo são
# linkados em todos os perfis. Links granulares, um por skill e por agent
# (ADR-002): os diretórios skills/ e agents/ dos perfis continuam reais,
# para que o conteúdo gerenciado pelo Claude Code (skills/synced,
# skills/.trash) nunca vá para dentro do repositório.
#
# Os itens são descobertos dinamicamente em claude/skills/*/ e
# claude/agents/*.md: para versionar uma skill nova, basta colocá-la no
# repo e rodar o instalador de novo.
#
# CLAUDE.md e settings.json NÃO são links: cada máquina tem os seus, que
# importam claude/common.md e juntam claude/settings.json (a base comum).
#
# Perfis: CLAUDE_PROFILE_NAMES (definida por quem chama; padrão "default").
#   default   -> ~/.claude
#   <nome>    -> ~/.claude-<nome>   (uso: CLAUDE_CONFIG_DIR=~/.claude-<nome> claude)
# Instalar outro perfil: ./install.sh --only claude <nome>

claude_profile_dir() {
    if [[ "$1" == "default" ]]; then printf '.claude'; else printf '.claude-%s' "$1"; fi
}

# Nomes reservados pelo Claude Code dentro de skills/: nunca linkar.
_claude_is_managed_name() {
    [[ "$1" == .* || "$1" == "synced" ]]
}

claude_items() {
    local profile dir path name
    local profiles=("${CLAUDE_PROFILE_NAMES[@]:-default}")
    for profile in "${profiles[@]}"; do
        dir="${HOME}/$(claude_profile_dir "${profile}")"

        if [[ -f "${REPO_DIR}/claude/settings.json" ]]; then
            local_item settings "${REPO_DIR}/claude/settings.json" "${dir}/settings.json"
        fi

        for path in "${REPO_DIR}"/claude/hooks/*.sh; do
            [[ -f "${path}" ]] || continue
            item "${path}" "${dir}/hooks/${path##*/}"
        done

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

        if [[ -f "${REPO_DIR}/claude/common.md" ]]; then
            local_item import "${REPO_DIR}/claude/common.md" "${dir}/CLAUDE.md"
        fi
    done
}
