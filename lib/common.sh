# shellcheck shell=bash
#
# lib/common.sh — primitivas do instalador de dotfiles.
#
# Carregar com `source`; não executar diretamente. O script que carrega
# deve usar `set -euo pipefail`. Funções desta biblioteca nunca apagam
# dados do usuário: arquivos em conflito são MOVIDOS para backup (ADR-004).
#
# As funções verificam o resultado de cada comando por conta própria e
# retornam 1 em caso de falha, sem depender do `set -e` de quem chama: o
# bash desliga o `set -e` dentro de funções chamadas em `if`, `&&` ou `||`
# (RVW-003, REV-005).
#
# Variáveis de configuração (podem ser definidas antes do `source`):
#   REPO_DIR    raiz do repositório. Padrão: diretório pai deste arquivo.
#               Sempre normalizada para caminho absoluto físico (REQ-017).
#   DRY_RUN     1 = só mostra as ações, sem alterar nada (REQ-005). Padrão 0.
#   BACKUP_DIR  destino dos backups desta execução. Padrão:
#               $HOME/.dotfiles-backup/<AAAAMMDD-HHMMSS>-<pid>
#
# Funções públicas:
#   link_item <origem-no-repo> <destino-no-home>
#   unlink_item <destino-no-home>
#   prune_orphans <diretório-no-home>
#   warn_if_diverged <origem> <destino>
#   warn_if_not_writable <destino>
#   print_summary
#   log_info / log_ok / log_warn / log_error <mensagem>
#
# Requer GNU coreutils (realpath -m -s, ln -T): Debian/Ubuntu/Mint.

if [[ -n "${_DOTFILES_COMMON_LOADED:-}" ]]; then
    return 0
fi

# ----------------------------------------------------------------------
# Configuração
# ----------------------------------------------------------------------

if [[ -z "${HOME:-}" || "${HOME}" != /* || ! -d "${HOME}" ]]; then
    printf 'erro: HOME inválido: "%s"\n' "${HOME:-}" >&2
    return 1
fi

# Normalização léxica: resolve `.`, `..` e barras repetidas/finais, sem
# seguir symlinks e sem exigir que o caminho exista.
_normalize() {
    realpath -m -s -- "$1"
}

# HOME normalizado, usado em todas as checagens (REV-008).
_HOME="$(_normalize "${HOME}")"
if [[ "${_HOME}" == "/" ]]; then
    printf 'erro: HOME não pode ser a raiz do sistema\n' >&2
    return 1
fi

REPO_DIR="${REPO_DIR:-$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
REPO_DIR="$(cd -P "${REPO_DIR}" && pwd)"   # absoluto, sem symlinks
DRY_RUN="${DRY_RUN:-0}"
BACKUP_DIR="${BACKUP_DIR:-${_HOME}/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)-$$}"

_DOTFILES_COMMON_LOADED=1

# Contadores para o resumo final.
COUNT_LINKED=0
COUNT_OK=0
COUNT_BACKED_UP=0
COUNT_UNLINKED=0
COUNT_SKIPPED=0
COUNT_PRUNED=0
COUNT_DIVERGED=0
COUNT_ERRORS=0

# ----------------------------------------------------------------------
# Logging (só caminhos; nunca conteúdo de arquivos)
# ----------------------------------------------------------------------

if [[ -t 1 ]]; then
    _C_RESET=$'\033[0m' _C_BLUE=$'\033[0;34m' _C_GREEN=$'\033[0;32m'
    _C_YELLOW=$'\033[0;33m' _C_RED=$'\033[0;31m'
else
    _C_RESET='' _C_BLUE='' _C_GREEN='' _C_YELLOW='' _C_RED=''
fi

log_info()  { printf '%s[info]%s %s\n' "${_C_BLUE}" "${_C_RESET}" "$*"; }
log_ok()    { printf '%s[ok]%s   %s\n' "${_C_GREEN}" "${_C_RESET}" "$*"; }
log_warn()  { printf '%s[aviso]%s %s\n' "${_C_YELLOW}" "${_C_RESET}" "$*" >&2; }
log_error() { printf '%s[erro]%s %s\n' "${_C_RED}" "${_C_RESET}" "$*" >&2; }

# ----------------------------------------------------------------------
# Auxiliares internos
# ----------------------------------------------------------------------

# Executa o comando, ou apenas o descreve em modo dry-run.
# Retorna o código de saída do comando.
_run() {
    if [[ "${DRY_RUN}" == "1" ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# Registra um erro, conta e retorna 1.
_fail() {
    log_error "$*"
    COUNT_ERRORS=$((COUNT_ERRORS + 1))
    return 1
}

# Verdadeiro se $1 está estritamente dentro de $2 (não é igual a $2).
# Os dois argumentos devem estar normalizados.
_is_inside() {
    [[ "$1" == "$2"/* ]]
}

# Caminho de backup que preserva o caminho relativo ao HOME (REQ-003).
# Se o caminho já existir no backup (ex.: dois conflitos no mesmo destino
# na mesma execução), acrescenta um sufixo numérico em vez de sobrescrever.
_backup_path_for() {
    local dest="$1" rel candidate n=1
    rel="${dest#"${_HOME}"/}"
    candidate="${BACKUP_DIR}/${rel}"
    while [[ -e "${candidate}" || -L "${candidate}" ]]; do
        candidate="${BACKUP_DIR}/${rel}.${n}"
        n=$((n + 1))
    done
    printf '%s\n' "${candidate}"
}

# ----------------------------------------------------------------------
# API pública
# ----------------------------------------------------------------------

# link_item <origem> <destino>
# Cria <destino> -> <origem>. Idempotente (REQ-004). Conflitos vão para
# backup (REQ-003, REQ-016). Retorna 1, sem alterar nada, em entrada
# inválida; retorna 1 e informa o estado em falha de comando.
link_item() {
    [[ $# -eq 2 ]] || { _fail "uso: link_item <origem-no-repo> <destino-no-home>"; return 1; }
    local src="$1" dest="$2" current backup parent_real dest_real

    [[ "${src}" == /* ]]  || { _fail "origem precisa ser absoluta: ${src}"; return 1; }
    [[ "${dest}" == /* ]] || { _fail "destino precisa ser absoluto: ${dest}"; return 1; }
    src="$(_normalize "${src}")"
    dest="$(_normalize "${dest}")"

    _is_inside "${src}" "${REPO_DIR}" \
        || { _fail "origem fora do repositório (${REPO_DIR}): ${src}"; return 1; }
    [[ -e "${src}" ]] || { _fail "origem não existe: ${src}"; return 1; }
    _is_inside "${dest}" "${_HOME}" \
        || { _fail "destino fora do HOME (${_HOME}): ${dest}"; return 1; }
    # Pai do destino resolvendo para dentro do repo = gravaríamos links no
    # próprio repositório (ex.: um diretório inteiro já linkado).
    parent_real="$(realpath -m -- "$(dirname -- "${dest}")")"
    if [[ "${parent_real}" == "${REPO_DIR}" ]] || _is_inside "${parent_real}" "${REPO_DIR}"; then
        _fail "o diretório pai de ${dest} aponta para dentro do repositório (${parent_real}); remova o link do diretório antes"
        return 1
    fi
    # Destino que é a raiz do repo ou um diretório acima dela: o backup
    # moveria o próprio repositório (REV-009). Resolve só o pai: se o
    # destino for um symlink, quem vai para o backup é o link, não o alvo.
    dest_real="${parent_real%/}/$(basename -- "${dest}")"
    if [[ "${dest_real}" == "${REPO_DIR}" ]] || _is_inside "${REPO_DIR}" "${dest_real}"; then
        _fail "destino ${dest} contém o repositório (${REPO_DIR}); recusado"
        return 1
    fi

    if [[ -L "${dest}" ]]; then
        current="$(readlink -- "${dest}")"
        if [[ "${current}" == "${src}" ]]; then
            log_ok "já linkado: ${dest}"
            COUNT_OK=$((COUNT_OK + 1))
            return 0
        fi
    fi

    if [[ -e "${dest}" || -L "${dest}" ]]; then
        backup="$(_backup_path_for "${dest}")"
        log_info "backup: ${dest} -> ${backup}"
        _run mkdir -p -- "$(dirname -- "${backup}")" \
            || { _fail "não foi possível criar o diretório de backup de ${dest}; nada foi alterado"; return 1; }
        _run mv -- "${dest}" "${backup}" \
            || { _fail "não foi possível mover ${dest} para o backup; nada foi alterado"; return 1; }
        COUNT_BACKED_UP=$((COUNT_BACKED_UP + 1))
    fi

    _run mkdir -p -- "$(dirname -- "${dest}")" \
        || { _fail "não foi possível criar o diretório de ${dest}${backup:+ (original em ${backup})}"; return 1; }
    # -T: trata o destino sempre como arquivo; nunca grava dentro de um
    # diretório existente.
    _run ln -s -T -- "${src}" "${dest}" \
        || { _fail "não foi possível criar o link ${dest}${backup:+ (original em ${backup})}"; return 1; }
    log_ok "link: ${dest} -> ${src}"
    COUNT_LINKED=$((COUNT_LINKED + 1))
}

# unlink_item <destino>
# Remove <destino> somente se for um symlink com alvo absoluto dentro do
# repositório (REQ-012). Qualquer outra coisa é preservada.
unlink_item() {
    [[ $# -eq 1 ]] || { _fail "uso: unlink_item <destino-no-home>"; return 1; }
    local dest="$1" target target_norm

    [[ "${dest}" == /* ]] || { _fail "destino precisa ser absoluto: ${dest}"; return 1; }
    # Sem normalizar, um destino com barra final faria `-L` seguir o link.
    dest="$(_normalize "${dest}")"
    _is_inside "${dest}" "${_HOME}" \
        || { _fail "destino fora do HOME (${_HOME}): ${dest}"; return 1; }

    if [[ -L "${dest}" ]]; then
        target="$(readlink -- "${dest}")"
        if [[ "${target}" == /* ]]; then
            target_norm="$(_normalize "${target}")"
            if _is_inside "${target_norm}" "${REPO_DIR}"; then
                _run rm -- "${dest}" \
                    || { _fail "não foi possível remover o link ${dest}"; return 1; }
                log_ok "link removido: ${dest}"
                COUNT_UNLINKED=$((COUNT_UNLINKED + 1))
                return 0
            fi
        fi
        log_warn "preservado (link não gerenciado pelo repo): ${dest} -> ${target}"
        COUNT_SKIPPED=$((COUNT_SKIPPED + 1))
    elif [[ -e "${dest}" ]]; then
        log_warn "preservado (não é link do repo): ${dest}"
        COUNT_SKIPPED=$((COUNT_SKIPPED + 1))
    fi
    return 0
}

# prune_orphans <diretório>
# Remove, só no nível imediato de <diretório>, symlinks órfãos deixados por
# itens que saíram do repositório (REV-013): alvo absoluto, dentro do
# REPO_DIR e inexistente. Links para fora do repo, links válidos e
# arquivos comuns nunca são tocados.
prune_orphans() {
    [[ $# -eq 1 ]] || { _fail "uso: prune_orphans <diretório-no-home>"; return 1; }
    local dir link target
    [[ "$1" == /* ]] || { _fail "diretório precisa ser absoluto: $1"; return 1; }
    dir="$(_normalize "$1")"
    [[ "${dir}" == "${_HOME}" ]] || _is_inside "${dir}" "${_HOME}" \
        || { _fail "diretório fora do HOME (${_HOME}): ${dir}"; return 1; }
    [[ -d "${dir}" && ! -L "${dir}" ]] || return 0

    for link in "${dir}"/* "${dir}"/.[!.]* "${dir}"/..?*; do
        [[ -L "${link}" && ! -e "${link}" ]] || continue
        target="$(readlink -- "${link}")"
        [[ "${target}" == /* ]] || continue
        _is_inside "$(_normalize "${target}")" "${REPO_DIR}" || continue
        _run rm -- "${link}" \
            || { _fail "não foi possível remover o link órfão ${link}"; return 1; }
        log_ok "link órfão removido: ${link} -> ${target}"
        COUNT_PRUNED=$((COUNT_PRUNED + 1))
    done
    return 0
}

# warn_if_diverged <origem> <destino>
# Se <destino> existe, não é symlink e tem conteúdo DIFERENTE da origem no
# repo, avisa antes que link_item o mova para backup (REV-011): é o sinal
# de que o link foi substituído (ex.: `sed -i`) e editado fora do repo.
# Conteúdo idêntico (caso normal da primeira migração) não gera aviso.
warn_if_diverged() {
    local src="$1" dest="$2"
    [[ -e "${dest}" && ! -L "${dest}" ]] || return 0
    if [[ -d "${dest}" && -d "${src}" ]]; then
        # *~ (backups de editor) não são versionados (.gitignore): ignorar.
        diff -rq -x '*~' -- "${src}" "${dest}" >/dev/null 2>&1 && return 0
    elif [[ -f "${dest}" && -f "${src}" ]]; then
        cmp -s -- "${src}" "${dest}" && return 0
    fi
    log_warn "${dest} não é link e difere do repositório; vai para o backup. Se foi editado depois da instalação, compare: diff -r ${src} <backup>"
    COUNT_DIVERGED=$((COUNT_DIVERGED + 1))
    return 0
}

# warn_if_not_writable <destino>
# Para o dry-run (REV-010): avisa se a execução real falharia por falta de
# permissão no diretório do destino (ou no primeiro ancestral existente).
warn_if_not_writable() {
    local dir
    dir="$(dirname -- "$(_normalize "$1")")"
    while [[ ! -e "${dir}" ]]; do dir="$(dirname -- "${dir}")"; done
    if [[ ! -w "${dir}" ]]; then
        log_warn "sem permissão de escrita em ${dir}: a execução real falharia para $1"
        COUNT_ERRORS=$((COUNT_ERRORS + 1))
    fi
    return 0
}

print_summary() {
    local mode=""
    [[ "${DRY_RUN}" == "1" ]] && mode=" (dry-run: nada foi alterado)"
    printf '\nResumo%s\n' "${mode}"
    printf '  links criados:    %d\n' "${COUNT_LINKED}"
    printf '  já corretos:      %d\n' "${COUNT_OK}"
    printf '  backups:          %d\n' "${COUNT_BACKED_UP}"
    printf '  links removidos:  %d\n' "${COUNT_UNLINKED}"
    printf '  preservados:      %d\n' "${COUNT_SKIPPED}"
    printf '  órfãos removidos: %d\n' "${COUNT_PRUNED}"
    if [[ "${COUNT_DIVERGED}" -gt 0 ]]; then
        printf '  divergentes:      %d (ver avisos acima; originais no backup)\n' "${COUNT_DIVERGED}"
    fi
    printf '  erros:            %d\n' "${COUNT_ERRORS}"
    if [[ "${COUNT_BACKED_UP}" -gt 0 ]]; then
        printf '  backups em:       %s\n' "${BACKUP_DIR}"
    fi
    if [[ "${COUNT_UNLINKED}" -gt 0 ]]; then
        printf '  backups antigos (se houver): %s\n' "${_HOME}/.dotfiles-backup"
    fi
}
