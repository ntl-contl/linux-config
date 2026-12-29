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
#   content_compare <origem> <destino>   (0 igual, 1 diferente, 2 ilegível)
#   content_matches <origem> <destino>   (verdadeiro só se igual)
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
# Estados do --check (STEP-010): estado -> quantidade.
declare -gA CHECK_COUNT=([OK]=0 [AUSENTE]=0 [LINK_OUTRO]=0 [QUEBRADO]=0 [ARQUIVO_IGUAL]=0 [ARQUIVO_DIFERENTE]=0 [DESATUALIZADO]=0 [ORFAO]=0 [ERRO]=0)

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
# Verdadeiro se $1 é um link quebrado com alvo absoluto dentro do repositório
# (critério único do prune_orphans e do check_orphans).
_is_repo_orphan() {
    local target
    [[ -L "$1" && ! -e "$1" ]] || return 1
    target="$(readlink -- "$1")"
    [[ "${target}" == /* ]] || return 1
    _is_inside "$(_normalize "${target}")" "${REPO_DIR}"
}

prune_orphans() {
    [[ $# -eq 1 ]] || { _fail "uso: prune_orphans <diretório-no-home>"; return 1; }
    local dir link target
    [[ "$1" == /* ]] || { _fail "diretório precisa ser absoluto: $1"; return 1; }
    dir="$(_normalize "$1")"
    [[ "${dir}" == "${_HOME}" ]] || _is_inside "${dir}" "${_HOME}" \
        || { _fail "diretório fora do HOME (${_HOME}): ${dir}"; return 1; }
    [[ -d "${dir}" && ! -L "${dir}" ]] || return 0

    for link in "${dir}"/* "${dir}"/.[!.]* "${dir}"/..?*; do
        _is_repo_orphan "${link}" || continue
        target="$(readlink -- "${link}")"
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
# content_compare <origem> <destino>
# Compara o conteúdo (arquivo com arquivo, diretório com diretório). *~
# (backups de editor) não são versionados (.gitignore): ignorados. Retorna:
#   0 igual; 1 diferente (inclui tipos diferentes ou destino inexistente);
#   2 não foi possível ler (status 2 do diff/cmp: permissão ou E/S, REV-030).
content_compare() {
    local src="$1" dest="$2" rc=0
    if [[ -d "${dest}" && -d "${src}" ]]; then
        diff -rq -x '*~' -- "${src}" "${dest}" >/dev/null 2>&1 || rc=$?
    elif [[ -f "${dest}" && -f "${src}" ]]; then
        cmp -s -- "${src}" "${dest}" 2>/dev/null || rc=$?
    else
        return 1
    fi
    [[ "${rc}" -le 2 ]] || rc=2
    return "${rc}"
}

# Verdadeiro só se o conteúdo é igual (ilegível conta como "não igual").
content_matches() {
    local rc=0
    content_compare "$1" "$2" || rc=$?
    [[ "${rc}" -eq 0 ]]
}

warn_if_diverged() {
    local src="$1" dest="$2"
    [[ -e "${dest}" && ! -L "${dest}" ]] || return 0
    content_matches "${src}" "${dest}" && return 0
    log_warn "${dest} não é link e difere do repositório; vai para o backup. Se foi editado depois da instalação, compare: diff -r ${src} <backup>"
    COUNT_DIVERGED=$((COUNT_DIVERGED + 1))
    return 0
}

# warn_if_not_writable <destino>
# Para o dry-run (REV-010): avisa se a execução real falharia por falta de
# permissão no diretório do destino (ou no primeiro ancestral existente).
# _nearest_existing_dir <caminho>: o primeiro ancestral de <caminho> que
# existe (um link quebrado conta como existente: o instalador não passa por ele).
_nearest_existing_dir() {
    local dir
    dir="$(dirname -- "$(_normalize "$1")")"
    while [[ ! -e "${dir}" && ! -L "${dir}" ]]; do dir="$(dirname -- "${dir}")"; done
    printf '%s\n' "${dir}"
}

# _dir_is_writable <dir>: dá para criar e renomear entradas (precisa de w e de x).
_dir_is_writable() {
    [[ -d "$1" && -w "$1" && -x "$1" ]]
}

warn_if_not_writable() {
    local dir
    dir="$(_nearest_existing_dir "$1")"
    if ! _dir_is_writable "${dir}"; then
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
    printf '  arquivos locais:  %d\n' "${COUNT_WRITTEN:-0}"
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

# ----------------------------------------------------------------------
# Diagnóstico somente leitura (--check, STEP-010, ADR-011)
# ----------------------------------------------------------------------

# Registra o estado de um destino: conta e mostra uma linha.
# _check_erro <mensagem>: conta um ERRO do --check e o reporta no stderr.
_check_erro() {
    CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1))
    _fail "$*"
}
_check_report() { # <estado> <destino> [dica]
    CHECK_COUNT["$1"]=$((CHECK_COUNT["$1"] + 1))
    # Tudo no stdout: num diagnóstico os problemas são a saída principal e
    # precisam sobreviver a `| grep`/`| less` (REV-031). Só erros reais
    # (ERRO, via _fail) vão para o stderr.
    if [[ "$1" == "OK" ]]; then
        log_ok "OK                $2"
    else
        printf '%s[aviso]%s %-17s %s%s\n' "${_C_YELLOW}" "${_C_RESET}" "$1" "$2" "${3:+ — $3}"
    fi
}

# Classifica <destino> em relação a <origem>, sem alterar nada: nenhum
# mkdir/mv/ln/rm é executado. Sempre retorna 0, exceto em ERRO.
check_item() {
    [[ $# -eq 2 ]] || { _fail "uso: check_item <origem-no-repo> <destino-no-home>"; return 1; }
    local src="$1" dest="$2" target parent_real ancestor
    [[ "${src}" == /* && "${dest}" == /* ]] \
        || { CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1)); _fail "caminhos precisam ser absolutos: ${src} ${dest}"; return 1; }
    src="$(_normalize "${src}")"
    dest="$(_normalize "${dest}")"

    if ! _is_inside "${src}" "${REPO_DIR}" || [[ ! -e "${src}" ]]; then
        CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1))
        _fail "origem inválida ou inexistente (${REPO_DIR}): ${src}"
        return 1
    fi
    if ! _is_inside "${dest}" "${_HOME}"; then
        CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1))
        _fail "destino fora do HOME (${_HOME}): ${dest}"
        return 1
    fi
    parent_real="$(realpath -m -- "$(dirname -- "${dest}")")"
    if [[ "${parent_real}" == "${REPO_DIR}" ]] || _is_inside "${parent_real}" "${REPO_DIR}"; then
        CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1))
        _fail "o diretório pai de ${dest} aponta para dentro do repositório (${parent_real})"
        return 1
    fi

    local state hint
    if [[ -L "${dest}" ]]; then
        target="$(readlink -- "${dest}")"
        if [[ "${target}" == "${src}" ]]; then
            state=OK
        elif [[ ! -e "${dest}" ]]; then
            state=QUEBRADO; hint="link para ${target}, que não existe; rode ./install.sh"
        else
            state=LINK_OUTRO; hint="aponta para ${target}; rode ./install.sh (o link vai para o backup)"
        fi
    elif [[ -e "${dest}" ]]; then
        local cmp_rc=0
        content_compare "${src}" "${dest}" || cmp_rc=$?
        case "${cmp_rc}" in
            0) state=ARQUIVO_IGUAL; hint="não é link, mas igual ao repo; rode ./install.sh (sem perda)" ;;
            1) state=ARQUIVO_DIFERENTE; hint="não é link e difere do repo; copie as mudanças para o repo (diff -r ${src} ${dest}) e rode ./install.sh" ;;
            *) # REV-030: ilegível não é "diferente"
               _check_erro "não foi possível ler ${dest} (permissão negada ou erro de E/S); não dá para compará-lo com o repo"
               return 1 ;;
        esac
    else
        state=AUSENTE; hint="rode ./install.sh"
    fi

    # Todo estado que manda rodar o install.sh só é verdade se o instalador
    # conseguir criar/trocar o link: o primeiro ancestral existente precisa
    # ser um diretório gravável (REV-029, REV-032).
    if [[ "${state}" != OK ]]; then
        ancestor="$(_nearest_existing_dir "${dest}")"
        if [[ ! -d "${ancestor}" ]]; then
            _check_erro "${dest} não pode ser criado: ${ancestor} não é um diretório"
            return 1
        elif ! _dir_is_writable "${ancestor}"; then
            _check_erro "sem permissão de escrita em ${ancestor}: o ./install.sh falharia para ${dest}"
            return 1
        fi
    fi
    _check_report "${state}" "${dest}" "${hint:-}"
    return 0
}

# Links órfãos em <diretório> (mesmo critério do prune_orphans), sem remover.
check_orphans() {
    [[ $# -eq 1 ]] || { _fail "uso: check_orphans <diretório-no-home>"; return 1; }
    local dir link
    dir="$(_normalize "$1")"
    [[ "${dir}" == "${_HOME}" ]] || _is_inside "${dir}" "${_HOME}" \
        || { _fail "diretório fora do HOME (${_HOME}): ${dir}"; return 1; }
    [[ -d "${dir}" && ! -L "${dir}" ]] || return 0
    for link in "${dir}"/* "${dir}"/.[!.]* "${dir}"/..?*; do
        _is_repo_orphan "${link}" || continue
        _check_report ORFAO "${link}" "link para $(readlink -- "${link}"), que não existe no repo; rode ./install.sh"
    done
    return 0
}

# Itens que não estão no estado esperado (tudo menos OK).
check_problem_count() {
    local st n=0
    for st in "${!CHECK_COUNT[@]}"; do
        [[ "${st}" == "OK" ]] || n=$((n + CHECK_COUNT[${st}]))
    done
    printf '%d\n' "${n}"
}

print_check_summary() {
    local st
    printf '\nResumo (--check: nada foi alterado)\n'
    for st in OK AUSENTE LINK_OUTRO QUEBRADO ARQUIVO_IGUAL ARQUIVO_DIFERENTE DESATUALIZADO ORFAO ERRO; do
        printf '  %-18s %d\n' "${st}:" "${CHECK_COUNT[${st}]}"
    done
    if [[ "$(check_problem_count)" -gt 0 ]]; then
        printf '\nHá itens fora do estado esperado. ./install.sh corrige AUSENTE, LINK_OUTRO, QUEBRADO, ARQUIVO_IGUAL, DESATUALIZADO e ORFAO;\nem ARQUIVO_DIFERENTE, copie antes as mudanças para o repo (o original iria para ~/.dotfiles-backup/).\n'
    fi
}
