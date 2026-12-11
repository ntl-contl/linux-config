#!/usr/bin/env bash
#
# scripts/install-packages.sh — prepara uma máquina nova (STEP-007).
#
# Chamado pelo `install.sh --packages`, em duas fases (ADR-009):
#   (sem argumentos)  antes dos links: instala os pacotes apt ausentes de
#                     packages/apt.txt e clona o TPM, se ausente.
#   --plugins         depois dos links (precisa de ~/.tmux.conf): instala
#                     os plugins do tmux declarados com @plugin, via TPM.
#
# Variáveis: DRY_RUN=1 só mostra o que seria feito.
#            PACKAGES_FILE (padrão: packages/apt.txt do repositório).
#            TPM_REPO (padrão: https://github.com/tmux-plugins/tpm).
# Saída: 0 sucesso; 1 erro (mensagem no stderr).

set -euo pipefail

REPO_DIR="$(cd -P "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd)"
DRY_RUN="${DRY_RUN:-0}"
PACKAGES_FILE="${PACKAGES_FILE:-${REPO_DIR}/packages/apt.txt}"
TPM_REPO="${TPM_REPO:-https://github.com/tmux-plugins/tpm}"
TPM_DIR="${HOME}/.tmux/plugins/tpm"

log()  { printf '[pacotes] %s\n' "$*"; }
err()  { printf '[pacotes] erro: %s\n' "$*" >&2; }
run()  {
    if [[ "${DRY_RUN}" == "1" ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# Lê o arquivo de pacotes: ignora comentários e linhas vazias; recusa
# nomes fora do padrão Debian (evita que uma linha vire opção do apt-get).
read_packages() {
    local line name n=0
    [[ -f "${PACKAGES_FILE}" ]] || { err "lista de pacotes não encontrada: ${PACKAGES_FILE}"; return 1; }
    while IFS= read -r line || [[ -n "${line}" ]]; do
        n=$((n + 1))
        name="${line%%#*}"
        # apara só as pontas; espaço no meio torna o nome inválido
        name="${name#"${name%%[![:space:]]*}"}"
        name="${name%"${name##*[![:space:]]}"}"
        [[ -n "${name}" ]] || continue
        if [[ ! "${name}" =~ ^[a-z0-9][a-z0-9+.-]+$ ]]; then
            err "${PACKAGES_FILE}:${n}: nome de pacote inválido: '${name}'"
            return 1
        fi
        printf '%s\n' "${name}"
    done < "${PACKAGES_FILE}"
}

is_installed() {
    [[ "$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null)" == "install ok installed" ]]
}

install_apt_packages() {
    local packages=() missing=() p sudo=() list
    list="$(read_packages)" || return 1
    [[ -n "${list}" ]] && mapfile -t packages <<<"${list}"
    for p in "${packages[@]+"${packages[@]}"}"; do
        is_installed "${p}" || missing+=("${p}")
    done
    if [[ ${#missing[@]} -eq 0 ]]; then
        log "todos os pacotes já estão instalados (${PACKAGES_FILE##*/})"
        return 0
    fi
    log "pacotes ausentes: ${missing[*]}"
    if [[ "${EUID}" -ne 0 ]]; then
        if ! command -v sudo >/dev/null; then
            err "sudo não encontrado; instale como root: apt-get install ${missing[*]}"
            return 1
        fi
        sudo=(sudo)
    fi
    run "${sudo[@]}" apt-get update || { err "apt-get update falhou"; return 1; }
    run "${sudo[@]}" apt-get install -y "${missing[@]}" || { err "apt-get install falhou"; return 1; }
}

clone_tpm() {
    if [[ -d "${TPM_DIR}" ]]; then
        log "TPM já presente: ${TPM_DIR}"
        return 0
    fi
    if ! command -v git >/dev/null && [[ "${DRY_RUN}" != "1" ]]; then
        err "git não encontrado; não é possível clonar o TPM"
        return 1
    fi
    run mkdir -p -- "$(dirname -- "${TPM_DIR}")" || return 1
    run git clone --depth 1 -- "${TPM_REPO}" "${TPM_DIR}" || { err "falha ao clonar o TPM de ${TPM_REPO}"; return 1; }
}

install_tmux_plugins() {
    local installer="${TPM_DIR}/bin/install_plugins"
    if [[ ! -e "${HOME}/.tmux.conf" && ! -e "${XDG_CONFIG_HOME:-${HOME}/.config}/tmux/tmux.conf" ]]; then
        if [[ "${DRY_RUN}" == "1" ]]; then
            # no dry-run os links ainda não existem
            log "os plugins seriam instalados com ${installer} depois dos links"
            return 0
        fi
        err "${HOME}/.tmux.conf não encontrado; instale o módulo tmux antes dos plugins"
        return 1
    fi
    if [[ ! -x "${installer}" ]]; then
        if [[ "${DRY_RUN}" == "1" ]]; then
            log "TPM ainda não clonado (dry-run); os plugins seriam instalados com ${installer}"
            return 0
        fi
        err "TPM não encontrado em ${TPM_DIR}; rode sem --plugins primeiro"
        return 1
    fi
    run "${installer}" || { err "falha ao instalar os plugins do tmux"; return 1; }
}

main() {
    case "${1:-}" in
        "")
            if ! command -v apt-get >/dev/null || ! command -v dpkg-query >/dev/null; then
                err "apt-get/dpkg não encontrados: este script suporta só Debian/Ubuntu/Mint."
                err "Instale manualmente: $(read_packages 2>/dev/null | paste -sd' ' -)"
                return 1
            fi
            install_apt_packages
            clone_tpm
            ;;
        --plugins)
            install_tmux_plugins
            ;;
        *)
            err "argumento inválido: $1 (uso: $(basename "$0") [--plugins])"
            return 2
            ;;
    esac
}

main "$@"
