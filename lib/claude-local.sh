# shellcheck shell=bash
#
# lib/claude-local.sh — arquivos do Claude Code que são LOCAIS de cada máquina
# e só aproveitam a parte comum do repositório (CLAUDE.md e settings.json).
# Carregar depois de lib/common.sh.
#
#   local_install   <tipo> <origem-no-repo> <destino-no-home>
#   local_uninstall <tipo> <origem-no-repo> <destino-no-home>
#   local_check     <tipo> <origem-no-repo> <destino-no-home>
#
# tipo "import": o destino é um arquivo da máquina com uma linha
#   `@<repo>/claude/common.md`; o resto do conteúdo nunca é tocado.
# tipo "settings": o destino é um arquivo da máquina, junção em três vias da
#   base aplicada da última vez (.settings.base.json), da base atual do repo
#   e do arquivo local. O que a máquina mudou prevalece.

COUNT_WRITTEN=0

# $old, $new e $local: o que só a base mudou acompanha a base; o que a máquina
# mudou fica; listas somam, e sai delas o que saiu da base.
# shellcheck disable=SC2016  # variáveis do jq, não do bash
_SETTINGS_MERGE='
def merge($o; $n; $l):
  if ($n|type) == "object" and ($l|type) == "object" then
    ($o | if type == "object" then . else {} end) as $o
    | reduce (($l|keys_unsorted) + (($n|keys_unsorted) - ($l|keys_unsorted)))[] as $k ({};
        if ($l|has($k)) and ($n|has($k)) then .[$k] = merge($o[$k]; $n[$k]; $l[$k])
        elif ($l|has($k)) then
          (if ($o|has($k)) and $o[$k] == $l[$k] then . else .[$k] = $l[$k] end)
        elif ($o|has($k)) then .
        else .[$k] = $n[$k] end)
  elif ($n|type) == "array" and ($l|type) == "array" then
    ($o | if type == "array" then . else [] end) as $o
    | ($l - ($o - $n)) as $kept
    | $kept + (($n - $o) - $kept)
  elif $l == $o then $n
  else $l end;
merge($old[0]; $new[0]; $local[0])'

_import_line() {
    local path="$1"
    printf '@%s\n' "${path// /\\ }"
}

_settings_base_of() {
    printf '%s/.settings.base.json\n' "$(dirname -- "$1")"
}

_links_into_repo() {
    local target
    [[ -L "$1" ]] || return 1
    target="$(readlink -- "$1")"
    [[ "${target}" == /* ]] || return 1
    _is_inside "$(_normalize "${target}")" "${REPO_DIR}"
}

_assert_local_dest() {
    local dest="$1" parent_real
    _is_inside "${dest}" "${_HOME}" \
        || { _fail "destino fora do HOME (${_HOME}): ${dest}"; return 1; }
    parent_real="$(realpath -m -- "$(dirname -- "${dest}")")"
    if [[ "${parent_real}" == "${REPO_DIR}" ]] || _is_inside "${parent_real}" "${REPO_DIR}"; then
        _fail "o diretório pai de ${dest} aponta para dentro do repositório (${parent_real})"
        return 1
    fi
}

# Conteúdo desejado de um settings.json local, em stdout. Destino ausente ou
# link quebrado conta como "sem nada local": resulta na própria base.
_settings_desired() {
    local src="$1" dest="$2" base old='{}' current
    command -v jq >/dev/null || { _fail "jq ausente: instale (./install.sh --packages) para gerar ${dest}"; return 1; }
    if [[ ! -e "${dest}" ]]; then
        cat -- "${src}"
        return
    fi
    base="$(_settings_base_of "${dest}")"
    if [[ -f "${base}" && ! -L "${dest}" ]]; then
        old="$(cat -- "${base}")" || { _fail "não foi possível ler ${base}"; return 1; }
    fi
    current="$(cat -- "${dest}")" || { _fail "não foi possível ler ${dest}"; return 1; }
    jq -n --slurpfile old <(printf '%s' "${old}") --slurpfile new "${src}" \
        --slurpfile local <(printf '%s' "${current}") "${_SETTINGS_MERGE}" \
        || { _fail "JSON inválido em ${dest}, ${base} ou ${src}; nada foi alterado"; return 1; }
}

# Conteúdo desejado de um CLAUDE.md local, em stdout: a linha de import certa
# (corrige a de um clone que mudou de lugar) seguida do que já era da máquina.
_import_desired() {
    local src="$1" dest="$2" line current rest
    line="$(_import_line "${src}")"
    if [[ ! -e "${dest}" ]] || _links_into_repo "${dest}"; then
        printf '%s\n' "${line}"
        return
    fi
    current="$(cat -- "${dest}")" || { _fail "não foi possível ler ${dest}"; return 1; }
    if grep -qxF -- "${line}" <<<"${current}"; then
        printf '%s\n' "${current}"
        return
    fi
    rest="$(grep -v '^@.*/claude/common\.md$' <<<"${current}" | sed '/./,$!d' || true)"
    printf '%s\n' "${line}"
    [[ -z "${rest}" ]] || printf '\n%s\n' "${rest}"
}

_local_desired() {
    case "$1" in
        import)   _import_desired "$2" "$3" ;;
        settings) _settings_desired "$2" "$3" ;;
        *)        _fail "tipo de arquivo local desconhecido: $1"; return 1 ;;
    esac
}

# Verdadeiro se o arquivo real <destino> já tem o conteúdo desejado.
_local_is_current() {
    local tipo="$1" dest="$2" desired="$3"
    [[ -f "${dest}" && ! -L "${dest}" ]] || return 1
    if [[ "${tipo}" == "settings" ]]; then
        [[ "$(jq -S . "${dest}" 2>/dev/null)" == "$(jq -S . <<<"${desired}")" ]]
    else
        [[ "$(cat -- "${dest}")" == "${desired}" ]]
    fi
}

# Substitui <destino> por um arquivo real com <conteúdo>, de forma atômica.
_write_file() {
    local dest="$1" content="$2" mode="$3" tmp
    if [[ "${DRY_RUN}" == "1" ]]; then
        printf '[dry-run] gravar %s\n' "${dest}"
        return 0
    fi
    if ! { mkdir -p -- "$(dirname -- "${dest}")" \
        && tmp="$(mktemp "${dest}.XXXXXX")" \
        && printf '%s\n' "${content}" > "${tmp}" \
        && chmod "${mode}" "${tmp}" \
        && mv -T -- "${tmp}" "${dest}"; }; then
        rm -f -- "${tmp:-}"
        _fail "não foi possível gravar ${dest}"
        return 1
    fi
}

# Copia (ou move, se for link para fora do repo) o destino atual para o backup.
_save_previous() {
    local dest="$1" backup
    if [[ ! -e "${dest}" && ! -L "${dest}" ]] || _links_into_repo "${dest}"; then return 0; fi
    backup="$(_backup_path_for "${dest}")"
    log_info "backup: ${dest} -> ${backup}"
    if ! { _run mkdir -p -- "$(dirname -- "${backup}")" && _run cp -P -p -- "${dest}" "${backup}"; }; then
        _fail "não foi possível copiar ${dest} para o backup; nada foi alterado"
        return 1
    fi
    COUNT_BACKED_UP=$((COUNT_BACKED_UP + 1))
}

local_install() {
    local tipo="$1" src="$2" dest="$3" desired mode=644
    _assert_local_dest "${dest}" || return 1
    desired="$(_local_desired "${tipo}" "${src}" "${dest}")" || { COUNT_ERRORS=$((COUNT_ERRORS + 1)); return 1; }

    if _local_is_current "${tipo}" "${dest}" "${desired}"; then
        log_ok "já atualizado: ${dest}"
        COUNT_OK=$((COUNT_OK + 1))
    else
        [[ "${tipo}" != "settings" ]] || mode=600
        [[ ! -f "${dest}" || -L "${dest}" ]] || mode="$(stat -c %a -- "${dest}")"
        _save_previous "${dest}" || return 1
        _write_file "${dest}" "${desired}" "${mode}" || return 1
        log_ok "arquivo local: ${dest}"
        COUNT_WRITTEN=$((COUNT_WRITTEN + 1))
    fi

    [[ "${tipo}" == "settings" ]] || return 0
    local base
    base="$(_settings_base_of "${dest}")"
    cmp -s -- "${src}" "${base}" || _write_file "${base}" "$(cat -- "${src}")" 600
}

# O arquivo local é da máquina: só sai o que aponta para o repositório.
local_uninstall() {
    local tipo="$1" src="$2" dest="$3" line rest
    if [[ -L "${dest}" ]]; then
        unlink_item "${dest}"
        return
    fi
    [[ -f "${dest}" ]] || return 0
    if [[ "${tipo}" == "settings" ]]; then
        log_warn "preservado (local da máquina): ${dest}; ele ainda cita os hooks removidos"
        COUNT_SKIPPED=$((COUNT_SKIPPED + 1))
        return 0
    fi
    line="$(_import_line "${src}")"
    grep -qxF -- "${line}" "${dest}" || return 0
    _assert_local_dest "${dest}" || return 1
    rest="$(grep -vxF -- "${line}" "${dest}" | sed '/./,$!d' || true)"
    if [[ -z "${rest}" ]]; then
        _run rm -- "${dest}" || { _fail "não foi possível remover ${dest}"; return 1; }
    else
        _write_file "${dest}" "${rest}" "$(stat -c %a -- "${dest}")" || return 1
    fi
    log_ok "import removido: ${dest}"
}

local_check() {
    local tipo="$1" src="$2" dest="$3" desired ancestor
    _assert_local_dest "${dest}" || { CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1)); return 1; }
    ancestor="$(_nearest_existing_dir "${dest}")"
    if [[ -e "${dest}" && ! -L "${dest}" ]]; then
        desired="$(_local_desired "${tipo}" "${src}" "${dest}")" \
            || { CHECK_COUNT[ERRO]=$((CHECK_COUNT[ERRO] + 1)); return 1; }
        if _local_is_current "${tipo}" "${dest}" "${desired}"; then
            _check_report OK "${dest}"
            return 0
        fi
    fi
    if [[ ! -d "${ancestor}" ]]; then
        _check_erro "${dest} não pode ser criado: ${ancestor} não é um diretório"
        return 1
    elif ! _dir_is_writable "${ancestor}"; then
        _check_erro "sem permissão de escrita em ${ancestor}: o ./install.sh falharia para ${dest}"
        return 1
    fi
    if [[ -L "${dest}" ]]; then
        _check_report LINK_OUTRO "${dest}" "deveria ser um arquivo local; rode ./install.sh"
    elif [[ -e "${dest}" ]]; then
        _check_report DESATUALIZADO "${dest}" "falta a parte comum do repo; rode ./install.sh (o local é mantido)"
    else
        _check_report AUSENTE "${dest}" "rode ./install.sh"
    fi
}
