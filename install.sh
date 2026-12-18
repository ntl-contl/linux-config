#!/usr/bin/env bash
#
# install.sh — instala os dotfiles deste repositório como symlinks no HOME.
#
# Uso: ./install.sh [--dry-run] [--packages] [--only <módulo> [perfil...]]... [--uninstall | --check]
#
# Funciona a partir de qualquer caminho de clone (REQ-017): os links
# apontam para o diretório onde este script está. Nunca apaga dados:
# arquivos em conflito vão para ~/.dotfiles-backup/<data>-<pid>/ (ADR-004).

# Guarda POSIX: com `sh install.sh` o dash falharia de forma confusa (REV-020).
if [ -z "${BASH_VERSION:-}" ]; then
    echo "erro: execute com bash: ./install.sh (ou bash install.sh)" >&2
    exit 2
fi

set -euo pipefail

# readlink -f: o script pode ser chamado por um symlink (ex.: ~/bin/dotfiles).
SCRIPT_DIR="$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")"
MODULES=(tmux bash claude)

usage() {
    cat <<EOF
Uso: $(basename "$0") [opções]

Cria symlinks no HOME para as configurações deste repositório.
Arquivos existentes são movidos para ~/.dotfiles-backup/ (nunca apagados).

Opções:
  --dry-run         mostra o que seria feito, sem alterar nada
  --only <módulo>   limita a um módulo; pode repetir (${MODULES[*]})
                    após "--only claude" podem vir nomes de perfil do Claude Code:
                    ./install.sh --only claude trabalho  ->  ~/.claude-trabalho
                    (sem nome: perfil default, em ~/.claude)
  --packages        instala os pacotes de packages/apt.txt (requer sudo), o TPM
                    e, depois dos links, os plugins do tmux
  --uninstall       remove os links que apontam para este repositório
                    (os backups ficam em ~/.dotfiles-backup/)
  --check           diagnóstico somente leitura: mostra os destinos que não
                    são o link esperado (ausente, outro link, quebrado, arquivo
                    igual ou diferente do repo, órfão); sai com 1 se houver algum
  -h, --help        mostra esta ajuda

Códigos de saída: 0 sucesso; 1 houve erros (com --check: itens fora do esperado);
2 uso inválido.
EOF
}

usage_error() {
    printf 'erro: %s\n\n' "$1" >&2
    usage >&2
    exit 2
}

is_module() {
    local m
    for m in "${MODULES[@]}"; do [[ "$1" == "${m}" ]] && return 0; done
    return 1
}

# ----------------------------------------------------------------------
# Argumentos
# ----------------------------------------------------------------------

DRY_RUN=0
UNINSTALL=0
PACKAGES=0
CHECK=0
SELECTED=()
CLAUDE_PROFILE_NAMES=()
LAST_ONLY=""

add_module() {
    is_module "$1" || usage_error "módulo desconhecido: '$1' (válidos: ${MODULES[*]})"
    local m
    for m in "${SELECTED[@]+"${SELECTED[@]}"}"; do [[ "${m}" == "$1" ]] && return 0; done
    SELECTED+=("$1")
}

add_profile() {
    [[ "${LAST_ONLY}" == "claude" ]] || usage_error "argumento inesperado: '$1' (nomes de perfil só valem após '--only claude')"
    [[ "$1" =~ ^[a-z0-9][a-z0-9_-]*$ ]] || usage_error "nome de perfil inválido: '$1' (use letras minúsculas, números, - e _)"
    local p
    for p in "${CLAUDE_PROFILE_NAMES[@]+"${CLAUDE_PROFILE_NAMES[@]}"}"; do [[ "${p}" == "$1" ]] && return 0; done
    CLAUDE_PROFILE_NAMES+=("$1")
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)   DRY_RUN=1 ;;
        --uninstall) UNINSTALL=1 ;;
        --packages)  PACKAGES=1 ;;
        --check)     CHECK=1 ;;
        --only)
            [[ $# -ge 2 && -n "$2" ]] || usage_error "--only exige um módulo"
            add_module "$2"; LAST_ONLY="$2"
            shift ;;
        --only=*)    add_module "${1#--only=}"; LAST_ONLY="${1#--only=}" ;;
        -h|--help)   usage; exit 0 ;;
        -*)          usage_error "opção desconhecida: '$1'" ;;
        *)           add_profile "$1" ;;
    esac
    shift
done

if [[ "${UNINSTALL}" -eq 1 && "${PACKAGES}" -eq 1 ]]; then
    usage_error "--packages não pode ser usado com --uninstall"
fi
if [[ "${CHECK}" -eq 1 && ( "${UNINSTALL}" -eq 1 || "${PACKAGES}" -eq 1 ) ]]; then
    usage_error "--check não pode ser usado com --uninstall nem --packages"
fi
if [[ ${#CLAUDE_PROFILE_NAMES[@]} -eq 0 ]]; then
    CLAUDE_PROFILE_NAMES=(default)
fi
if [[ ${#SELECTED[@]} -eq 0 ]]; then
    SELECTED=("${MODULES[@]}")
fi

# ----------------------------------------------------------------------
# Carregamento
# ----------------------------------------------------------------------

REPO_DIR="${SCRIPT_DIR}"
# Variáveis internas da lib nunca vêm do ambiente do usuário: um BACKUP_DIR
# exportado por outra ferramenta desviaria os backups para fora de
# ~/.dotfiles-backup/ (REV-017, REQ-003); a guarda de carga herdada
# impediria a lib de inicializar (REV-018).
unset BACKUP_DIR _DOTFILES_COMMON_LOADED
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh" || exit 1

for m in "${SELECTED[@]}"; do
    # shellcheck source=/dev/null
    source "${SCRIPT_DIR}/modules/${m}.sh"
    # Contrato de módulo (ADR-006).
    if [[ "$(type -t "${m}_items")" != "function" ]]; then
        log_error "modules/${m}.sh não define a função ${m}_items"
        exit 1
    fi
done

# ----------------------------------------------------------------------
# Pacotes (STEP-007)
# ----------------------------------------------------------------------

# Script de pacotes com ambiente limpo: PACKAGES_FILE e TPM_REPO servem
# só a quem chama o script diretamente (testes); herdados do shell, fariam
# o install.sh instalar outra lista ou clonar outro repositório (REV-021).
run_pkg_script() {
    env -u PACKAGES_FILE -u TPM_REPO DRY_RUN="${DRY_RUN}" bash "${pkg_script}" "$@"
}

if [[ "${PACKAGES}" -eq 1 ]]; then
    pkg_script="${SCRIPT_DIR}/scripts/install-packages.sh"
    if [[ ! -f "${pkg_script}" ]]; then
        log_error "--packages: ${pkg_script} não encontrado; nada foi alterado"
        exit 1
    fi
    log_info "instalando pacotes (${pkg_script})"
    run_pkg_script || { log_error "falha na instalação de pacotes; links não foram criados"; exit 1; }
fi

# ----------------------------------------------------------------------
# Links
# ----------------------------------------------------------------------

# Diretórios que recebem itens; neles são procurados links órfãos (REV-013).
declare -A DEST_DIRS=()
UNLINKED_SETTINGS=0

# `item` é chamada pelas funções <módulo>_items (ADR-006). Um item com erro
# não interrompe os demais: o erro é contado e reportado no fim.
install_item() {
    DEST_DIRS["$(dirname -- "$2")"]=1
    warn_if_diverged "$1" "$2"
    if [[ "${DRY_RUN}" -eq 1 ]]; then warn_if_not_writable "$2"; fi
    link_item "$1" "$2" || true
}

uninstall_item() {
    DEST_DIRS["$(dirname -- "$2")"]=1
    local before="${COUNT_UNLINKED}"
    unlink_item "$2" || true
    if [[ "${COUNT_UNLINKED}" -gt "${before}" && "$2" == */settings.json ]]; then
        UNLINKED_SETTINGS=1
    fi
}

# Diagnóstico: só classifica, nunca altera (ADR-011).
check_item_registered() {
    DEST_DIRS["$(dirname -- "$2")"]=1
    check_item "$1" "$2" || true
}

if [[ "${CHECK}" -eq 1 ]]; then
    item() { check_item_registered "$@"; }
    action="verificando"
elif [[ "${UNINSTALL}" -eq 1 ]]; then
    item() { uninstall_item "$@"; }
    action="desinstalando"
else
    item() { install_item "$@"; }
    action="instalando"
fi

log_info "${action}: ${SELECTED[*]} (repositório: ${REPO_DIR}, HOME: ${HOME})"
[[ "${DRY_RUN}" -eq 1 ]] && log_info "modo dry-run: nada será alterado"

for m in "${SELECTED[@]}"; do
    log_info "módulo ${m}"
    "${m}_items"
done

if [[ "${CHECK}" -eq 1 ]]; then
    for d in "${!DEST_DIRS[@]}"; do
        check_orphans "${d}" || true
    done
    print_check_summary
    if [[ "$(check_problem_count)" -eq 0 && "${COUNT_ERRORS}" -eq 0 ]]; then exit 0; else exit 1; fi
fi

for d in "${!DEST_DIRS[@]}"; do
    prune_orphans "${d}" || true
done

# Plugins do tmux: depois dos links, porque o TPM lê ~/.tmux.conf (ADR-009).
PLUGINS_FAILED=0
if [[ "${PACKAGES}" -eq 1 ]]; then
    if [[ " ${SELECTED[*]} " != *" tmux "* ]]; then
        log_info "plugins do tmux: módulo tmux não selecionado; pulando"
    elif [[ "${COUNT_ERRORS}" -ne 0 ]]; then
        log_warn "plugins do tmux não instalados: houve erros nos links"
    else
        log_info "instalando plugins do tmux"
        run_pkg_script --plugins || PLUGINS_FAILED=1
    fi
fi

print_summary

if [[ "${PLUGINS_FAILED}" -eq 1 ]]; then
    log_error "falha na instalação dos plugins do tmux (os links foram criados); rode de novo: ${pkg_script} --plugins"
fi

if [[ "${UNLINKED_SETTINGS}" -eq 1 ]]; then
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        log_warn "settings.json do Claude Code seria removido: o perfil voltaria às configurações padrão até você restaurar o original de ${HOME}/.dotfiles-backup/ (ou reinstalar)."
    else
        log_warn "settings.json do Claude Code foi removido: o perfil volta às configurações padrão até você restaurar o original de ${HOME}/.dotfiles-backup/ (ou reinstalar)."
    fi
fi

[[ "${COUNT_ERRORS}" -eq 0 && "${PLUGINS_FAILED}" -eq 0 ]]
