#!/usr/bin/env bash
#
# tests/test_modules.sh — testes dos módulos (STEP-003: tmux e bash).
#
# Usa os arquivos reais do repositório como ORIGEM (somente leitura) e um
# HOME temporário como destino. Nenhum teste altera o repositório.
#
# Uso: tests/test_modules.sh        (respeita TMPDIR)

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}"
}

# Carrega a biblioteca e os módulos a partir do repositório real.
load_all() {
    unset _DOTFILES_COMMON_LOADED REPO_DIR BACKUP_DIR
    REPO_DIR="${REPO_ROOT}"
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${REPO_ROOT}/lib/common.sh"
    # shellcheck source=SCRIPTDIR/../lib/claude-local.sh
    source "${REPO_ROOT}/lib/claude-local.sh"
    # shellcheck source=SCRIPTDIR/../modules/tmux.sh
    source "${REPO_ROOT}/modules/tmux.sh"
    # shellcheck source=SCRIPTDIR/../modules/bash.sh
    source "${REPO_ROOT}/modules/bash.sh"
    # shellcheck source=SCRIPTDIR/../modules/claude.sh
    source "${REPO_ROOT}/modules/claude.sh"
}

# `item` que só coleta os pares, um por linha: "<origem> -> <destino>".
# (SC2317: `item` é chamada indiretamente pelas funções dos módulos.)
collect_items() { # <função-do-módulo>
    # shellcheck disable=SC2317
    item() { printf '%s -> %s\n' "$1" "$2"; }
    # shellcheck disable=SC2317
    local_item() { printf '%s -> %s\n' "$2" "$3"; }
    "$1"
}

# `item` que instala de verdade.
install_module() { # <função-do-módulo>
    # shellcheck disable=SC2317
    item() { link_item "$1" "$2"; }
    # shellcheck disable=SC2317
    local_item() { local_install "$@"; }
    "$1" >/dev/null
}

# Carrega um arquivo de config num servidor tmux isolado (config inicial
# vazia). O socket fica dentro do sandbox (-S), apagado ao fim do teste:
# com -L o tmux deixaria arquivos órfãos em /tmp/tmux-<uid>/.
# Imprime a saída de erro; retorna o código do tmux.
tmux_source() { # <arquivo>
    local sock="${SANDBOX}/tmux.sock" rc=0
    # Sockets Unix aceitam ~107 bytes de caminho; com TMPDIR muito profundo
    # o tmux falharia com "File name too long", sem relação com a config.
    [[ "${#sock}" -le 100 ]] || fail "caminho do socket longo demais (${#sock} > 100); use um TMPDIR mais curto: ${sock}"
    tmux -S "${sock}" -f /dev/null start-server \; source-file "$1" 2>&1 || rc=$?
    tmux -S "${sock}" kill-server 2>/dev/null || true
    return "${rc}"
}

# Instala um TPM falso no HOME de teste: o tmux.conf termina com
# `run ~/.tmux/plugins/tpm/tpm`, que só existe após o bootstrap (STEP-007).
stub_tpm() {
    mkdir -p "${HOME}/.tmux/plugins/tpm"
    printf '#!/bin/sh\nexit 0\n' > "${HOME}/.tmux/plugins/tpm/tpm"
    chmod +x "${HOME}/.tmux/plugins/tpm/tpm"
}

# bash interativo com o HOME de teste. Em LC_ALL=C, para que os avisos de
# "sem terminal" tenham texto estável e possam ser filtrados.
# Imprime o stdout; grava o stderr filtrado em ${SANDBOX}/stderr.
bash_interactive() { # <comando>
    local raw="${SANDBOX}/stderr.raw"
    LC_ALL=C bash -ic "$1" </dev/null 2>"${raw}"
    grep -v -e '^bash: cannot set terminal process group' \
            -e '^bash: no job control in this shell' "${raw}" > "${SANDBOX}/stderr" || true
}

# ----------------------------------------------------------------------
# Contrato dos módulos (ADR-006)
# ----------------------------------------------------------------------

t_tmux_items() {
    load_all
    assert_eq "$(collect_items tmux_items)" \
        "${REPO_ROOT}/tmux/tmux.conf -> ${HOME}/.tmux.conf" "pares do módulo tmux"
}

t_bash_items() {
    load_all
    assert_eq "$(collect_items bash_items)" \
        "${REPO_ROOT}/bash/bashrc -> ${HOME}/.bashrc
${REPO_ROOT}/bash/devenv -> ${HOME}/.devenv" "pares do módulo bash"
}

t_origens_existem_e_rastreaveis() {
    load_all
    local src f n=0
    while IFS= read -r src; do
        [[ -e "${src}" ]] || fail "origem não existe: ${src}"
        # arquivo, ou cada arquivo dentro de uma skill (diretório)
        while IFS= read -r -d '' f; do
            if git -C "${REPO_ROOT}" check-ignore -q "${f}"; then fail "origem ignorada pelo .gitignore: ${f}"; fi
            n=$((n + 1))
        done < <(find "${src}" -type f -print0)
    done < <({ collect_items tmux_items; collect_items bash_items; collect_items claude_items; } | sed 's/ -> .*//' | LC_ALL=C sort -u)
    [[ "${n}" -gt 0 ]] || fail "nenhum arquivo verificado"
}

# ----------------------------------------------------------------------
# TEST-007 — tmux
# ----------------------------------------------------------------------

t007_tmux_instala_e_carrega() {
    load_all
    install_module tmux_items
    assert_link_to "${HOME}/.tmux.conf" "${REPO_ROOT}/tmux/tmux.conf"
    stub_tpm
    local out
    out="$(tmux_source "${HOME}/.tmux.conf")" || fail "tmux recusou a config instalada: ${out}"
    assert_eq "${out}" "" "saída do tmux ao carregar"
}

# Garante que tmux_source detecta erro (senão o TEST-007 nunca falharia).
t007b_tmux_detecta_config_invalida() {
    printf 'set -g opcao-inexistente on\n' > "${SANDBOX}/ruim.conf"
    if tmux_source "${SANDBOX}/ruim.conf" >/dev/null; then fail "config inválida não foi detectada"; fi
}

# ----------------------------------------------------------------------
# TEST-008 — bash
# ----------------------------------------------------------------------

t008_bash_sintaxe() {
    bash -n "${REPO_ROOT}/bash/bashrc" || fail "bashrc com erro de sintaxe"
    bash -n "${REPO_ROOT}/bash/devenv" || fail "devenv com erro de sintaxe"
}

# REV-012: a verificação do devenv não depende de um alias específico.
# Usa o primeiro alias definido no nível superior do arquivo e a definição
# que o próprio bash produz para ele (bash não interativo, sem rc).
devenv_alias_ref() { # imprime "nome<TAB>definição esperada"
    local name def
    name="$(sed -nE 's/^alias ([^=[:space:]]+)=.*/\1/p' "${REPO_ROOT}/bash/devenv" | head -n1)"
    [[ -n "${name}" ]] || skip "bash/devenv não define aliases no nível superior"
    def="$(bash --noprofile --norc -c 'shopt -s expand_aliases; eval "$(grep -E "^alias " "$1")"; alias -- "$2"' _ "${REPO_ROOT}/bash/devenv" "${name}")"
    printf '%s\t%s\n' "${name}" "${def}"
}

t008b_bash_interativo_carrega_devenv() {
    load_all
    install_module bash_items
    assert_link_to "${HOME}/.bashrc" "${REPO_ROOT}/bash/bashrc"
    assert_link_to "${HOME}/.devenv" "${REPO_ROOT}/bash/devenv"
    local out ref name def
    ref="$(devenv_alias_ref)"; name="${ref%%$'\t'*}"; def="${ref#*$'\t'}"
    # shellcheck disable=SC2016  # PS1 é expandido pelo bash interativo, de propósito
    out="$(bash_interactive "alias -- '${name}'; type -t parse_git_branch; echo \"PS1=\${PS1:+sim}\"")"
    grep -qxF -- "${def}" <<<"${out}" || fail "alias '${name}' do devenv não carregado (esperado: ${def}): ${out}"
    grep -qx 'function' <<<"${out}" || fail "parse_git_branch não definida"
    grep -qx 'PS1=sim' <<<"${out}" || fail "PS1 não definido"
    assert_eq "$(cat "${SANDBOX}/stderr")" "" "stderr do bash interativo"
}

# Máquina nova sem fzf/zoxide/nvm/go: o bash continua sem erros.
t008c_bash_sem_ferramentas_opcionais() {
    load_all
    install_module bash_items
    local p="${SANDBOX}/path" f b
    mkdir -p "${p}"
    for f in /usr/bin/* /bin/*; do
        b="${f##*/}"
        case "${b}" in fzf|zoxide|go|node|npm) continue ;; esac
        [[ -e "${p}/${b}" || -L "${p}/${b}" ]] || ln -s "${f}" "${p}/${b}"
    done
    local out ref name def
    ref="$(devenv_alias_ref)"; name="${ref%%$'\t'*}"; def="${ref#*$'\t'}"
    out="$(PATH="${p}" bash_interactive "command -v fzf zoxide || echo AUSENTES; alias -- '${name}'")"
    grep -qx 'AUSENTES' <<<"${out}" || fail "fzf/zoxide ainda visíveis no PATH de teste"
    grep -qxF -- "${def}" <<<"${out}" || fail "devenv não carregou sem as ferramentas opcionais (esperado: ${def}): ${out}"
    assert_eq "$(cat "${SANDBOX}/stderr")" "" "stderr sem ferramentas opcionais"
}

# Garante que o filtro de stderr não esconde erros reais.
t008d_bash_detecta_erro_no_devenv() {
    printf 'comando_que_nao_existe_xyz\n' > "${HOME}/.devenv"
    printf '[ -f ~/.devenv ] && source ~/.devenv\n' > "${HOME}/.bashrc"
    bash_interactive 'true' >/dev/null
    grep -q 'comando_que_nao_existe_xyz' "${SANDBOX}/stderr" || fail "erro no devenv não apareceu no stderr filtrado"
}

# ----------------------------------------------------------------------
# REQ-004/REQ-003 aplicados aos módulos
# ----------------------------------------------------------------------

t_modulos_idempotentes_e_com_backup() {
    printf 'bashrc antigo\n' > "${HOME}/.bashrc"
    load_all
    install_module tmux_items
    install_module bash_items
    assert_eq "${COUNT_LINKED}" 3 "links na 1ª execução"
    assert_eq "${COUNT_BACKED_UP}" 1 "backups na 1ª execução"
    assert_eq "$(cat "${BACKUP_DIR}/.bashrc")" "bashrc antigo" "backup do bashrc"
    load_all
    install_module tmux_items
    install_module bash_items
    assert_eq "${COUNT_OK}" 3 "já corretos na 2ª execução"
    assert_eq "${COUNT_LINKED}" 0 "links na 2ª execução"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups na 2ª execução"
}

# ----------------------------------------------------------------------
# Módulo claude (STEP-004)
# ----------------------------------------------------------------------

# Itens autorais esperados, derivados do repositório (sem lista fixa de
# nomes pessoais): skills = diretórios em claude/skills, agents = *.md.
expected_claude_names() {
    (cd "${REPO_ROOT}/claude" && { find skills -mindepth 1 -maxdepth 1 -type d ! -name '.*' ! -name synced
                                   find agents -mindepth 1 -maxdepth 1 -type f -name '*.md'; } | LC_ALL=C sort)
}

t_claude_items_contrato() {
    load_all
    local items profile dir expected got
    items="$(collect_items claude_items)"
    [[ -n "$(expected_claude_names)" ]] || fail "repositório sem itens do claude"
    dir="${HOME}/.claude"
    expected="$(expected_claude_names | sed "s|.*|${REPO_ROOT}/claude/& -> ${dir}/&|")"
    got="$(grep -F -- "-> ${dir}/" <<<"${items}" | grep -v -e '/settings.json$' -e '/CLAUDE.md$' -e '/hooks/' | LC_ALL=C sort)"
    assert_eq "${got}" "${expected}" "pares do perfil default"
    # + settings.json, CLAUDE.md e hooks (t_claude_settings_e_hooks)
    local extra=$(( 2 + $(find "${REPO_ROOT}/claude/hooks" -name '*.sh' | wc -l) ))
    assert_eq "$(wc -l <<<"${items}")" "$(( $(expected_claude_names | wc -l) + extra ))" "total de pares"
    if grep -qE '~ ->|/synced|/\.trash' <<<"${items}"; then fail "item gerenciado ou backup na lista: ${items}"; fi
}

# Repo falso com conteúdo que NÃO pode ser linkado: synced/, .trash/,
# backup de editor, arquivo que não é .md, e sem common.md.
t_claude_ignora_conteudo_gerenciado() {
    CLAUDE_PROFILE_NAMES=(default terminal)
    local repo="${SANDBOX}/repo"
    mkdir -p "${repo}/claude/skills/"{boa,synced/x,.trash/y} "${repo}/claude/agents"
    printf 'x\n' > "${repo}/claude/skills/boa/SKILL.md"
    printf 'x\n' > "${repo}/claude/agents/a.md"
    printf 'x\n' > "${repo}/claude/agents/a.md~"
    printf 'x\n' > "${repo}/claude/agents/notas.txt"
    REPO_DIR="${repo}"
    # shellcheck source=SCRIPTDIR/../modules/claude.sh
    source "${REPO_ROOT}/modules/claude.sh"
    shopt -s dotglob   # mesmo com dotglob ligado, .trash não pode entrar
    local got
    got="$(collect_items claude_items | sed "s|${repo}/claude/||; s|${HOME}/||" | LC_ALL=C sort)"
    assert_eq "${got}" "agents/a.md -> .claude-terminal/agents/a.md
agents/a.md -> .claude/agents/a.md
skills/boa -> .claude-terminal/skills/boa
skills/boa -> .claude/skills/boa" "itens do repo falso"
}

# TEST-009 — fonte única: a mesma skill nos dois perfis resolve para o
# mesmo caminho no repositório.
t009_fonte_unica_nos_dois_perfis() {
    CLAUDE_PROFILE_NAMES=(default terminal)
    load_all
    install_module claude_items
    local name
    while IFS= read -r name; do
        assert_link_to "${HOME}/.claude/${name}" "${REPO_ROOT}/claude/${name}"
        assert_link_to "${HOME}/.claude-terminal/${name}" "${REPO_ROOT}/claude/${name}"
        assert_eq "$(readlink -f "${HOME}/.claude/${name}")" "$(readlink -f "${HOME}/.claude-terminal/${name}")" "fonte única de ${name}"
    done < <(expected_claude_names)
    [[ -f "${HOME}/.claude/skills/dev-planning/SKILL.md" ]] || fail "SKILL.md não acessível pelo link"
    # skills/ e agents/ continuam diretórios reais (links granulares, ADR-002)
    local d
    for d in .claude/skills .claude/agents .claude-terminal/skills .claude-terminal/agents; do
        [[ -d "${HOME}/${d}" && ! -L "${HOME}/${d}" ]] || fail "${d} deveria ser diretório real"
    done
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# TEST-010 — conteúdo gerenciado pelo Claude Code (synced/, .trash/) e
# arquivos de estado do perfil ficam intactos na instalação e na remoção.
t010_conteudo_gerenciado_intacto() {
    CLAUDE_PROFILE_NAMES=(default terminal)
    local p
    for p in .claude .claude-terminal; do
        mkdir -p "${HOME}/${p}/skills/synced/sk" "${HOME}/${p}/skills/.trash/old" "${HOME}/${p}/plugins"
        printf 'gerenciado\n' > "${HOME}/${p}/skills/synced/sk/SKILL.md"
        printf 'lixo\n' > "${HOME}/${p}/skills/.trash/old/f"
        printf '{}\n' > "${HOME}/${p}/.credentials.json"
        printf '{}\n' > "${HOME}/${p}/plugins/known_marketplaces.json"
    done
    local before after
    before="$(snapshot "${HOME}")"
    load_all
    install_module claude_items
    # remove os links criados e compara com o estado inicial
    # shellcheck disable=SC2317  # chamada indiretamente por claude_items
    item() { unlink_item "$2"; }
    # shellcheck disable=SC2317
    local_item() { local_uninstall "$@"; }
    claude_items >/dev/null
    # A instalação cria <perfil>/agents/, que fica vazio após a remoção dos
    # links. Remove só esse diretório, com rmdir (falha se não estiver vazio),
    # para que qualquer outro diretório criado por engano apareça na
    # comparação (REV-014).
    for p in .claude .claude-terminal; do
        rmdir -- "${HOME}/${p}/hooks" || fail "${p}/hooks ausente ou não vazio após a remoção"
        rmdir -- "${HOME}/${p}/agents" || fail "${p}/agents ausente ou não vazio após a remoção"
    done
    # o settings.json é da máquina e fica; a base aplicada também
    for p in .claude .claude-terminal; do
        rm -- "${HOME}/${p}/settings.json" "${HOME}/${p}/.settings.base.json"
    done
    after="$(snapshot "${HOME}")"
    assert_eq "${after}" "${before}" "HOME após instalar e remover"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# Estado real desta máquina: skills/agents como diretórios/arquivos reais
# em ambos os perfis. Vão para backup com conteúdo intacto e viram links.
t_claude_migracao_de_copias_reais() {
    CLAUDE_PROFILE_NAMES=(default terminal)
    load_all
    local name p n
    n="$(expected_claude_names | wc -l)"
    for p in .claude .claude-terminal; do
        while IFS= read -r name; do
            mkdir -p "$(dirname "${HOME}/${p}/${name}")"
            cp -r "${REPO_ROOT}/claude/${name}" "${HOME}/${p}/${name}"
        done < <(expected_claude_names)
    done
    install_module claude_items
    assert_eq "${COUNT_BACKED_UP}" "$(( 2 * n ))" "backups das cópias reais"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
    diff -r "${BACKUP_DIR}/.claude/skills/dev-planning" "${REPO_ROOT}/claude/skills/dev-planning" >/dev/null \
        || fail "backup da skill diferente do original"
    assert_link_to "${HOME}/.claude-terminal/skills/dev-planning" "${REPO_ROOT}/claude/skills/dev-planning"
    # 2ª execução: nada a fazer
    load_all
    install_module claude_items
    assert_eq "${COUNT_LINKED}" 0 "links na 2ª execução"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups na 2ª execução"
}


# ----------------------------------------------------------------------
# settings.json por perfil (STEP-005)
# ----------------------------------------------------------------------

# A base do settings.json vira um arquivo local; os hooks são links.
t_claude_settings_e_hooks() {
    load_all
    local items
    items="$(collect_items claude_items | grep -e '/settings.json$' -e '/hooks/' | sed "s|${REPO_ROOT}/claude/||; s|${HOME}/||" | LC_ALL=C sort)"
    assert_contains "${items}" "settings.json -> .claude/settings.json" "settings"
    assert_contains "${items}" "hooks/guard-git.sh -> .claude/hooks/guard-git.sh" "hook"
    install_module claude_items
    [[ -f "${HOME}/.claude/settings.json" && ! -L "${HOME}/.claude/settings.json" ]] || fail "settings.json deveria ser arquivo local"
    assert_eq "$(cat "${HOME}/.claude/CLAUDE.md")" "@${REPO_ROOT// /\\ }/claude/common.md" "import do comum"
    assert_link_to "${HOME}/.claude/hooks/guard-git.sh" "${REPO_ROOT}/claude/hooks/guard-git.sh"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# ----------------------------------------------------------------------
# Arquivos locais da máquina (CLAUDE.md e settings.json)
# ----------------------------------------------------------------------

# Repo falso com a parte comum, para poder mudar a base.
fake_common() { # <json-da-base>
    REPO="${SANDBOX}/repo"
    mkdir -p "${REPO}/claude"
    printf 'comum\n' > "${REPO}/claude/common.md"
    printf '%s\n' "$1" > "${REPO}/claude/settings.json"
    unset _DOTFILES_COMMON_LOADED REPO_DIR BACKUP_DIR
    REPO_DIR="${REPO}"
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${REPO_ROOT}/lib/common.sh"
    # shellcheck source=SCRIPTDIR/../lib/claude-local.sh
    source "${REPO_ROOT}/lib/claude-local.sh"
    mkdir -p "${HOME}/.claude"
}

put_settings() { local_install settings "${REPO}/claude/settings.json" "${HOME}/.claude/settings.json" >/dev/null; }
put_memory() { local_install import "${REPO}/claude/common.md" "${HOME}/.claude/CLAUDE.md" >/dev/null; }
setting() { jq -c "$1" "${HOME}/.claude/settings.json"; }

t_local_import() {
    fake_common '{}'
    local md="${HOME}/.claude/CLAUDE.md" line="@${REPO}/claude/common.md"
    # link antigo, já quebrado pelo rename no repo
    ln -s "${REPO}/claude/CLAUDE.md" "${md}"
    put_memory
    [[ -f "${md}" && ! -L "${md}" ]] || fail "deveria virar arquivo"
    assert_eq "$(cat "${md}")" "${line}" "só o import"
    # o que é da máquina fica; o import de um clone que mudou de lugar é trocado
    printf '@/antigo/claude/common.md\n\n## Só desta máquina\n' > "${md}"
    put_memory
    assert_eq "$(cat "${md}")" "${line}"$'\n\n## Só desta máquina' "import corrigido"
    assert_eq "${COUNT_BACKED_UP}" 1 "backup do arquivo alterado"
    put_memory
    assert_eq "${COUNT_BACKED_UP}" 1 "2ª execução não grava"
    local_uninstall import "${REPO}/claude/common.md" "${md}" >/dev/null
    assert_eq "$(cat "${md}")" "## Só desta máquina" "uninstall tira só o import"
}

t_local_settings_tres_vias() {
    command -v jq >/dev/null || skip "jq ausente"
    fake_common '{"theme":"dark","old":1,"window":1,"permissions":{"allow":["a","b"]}}'
    local file="${HOME}/.claude/settings.json"
    put_settings
    assert_eq "$(setting .theme)" '"dark"' "cópia inicial"
    jq '.theme = "light" | .mine = true | .permissions.allow += ["local"]' "${file}" > "${file}.new"
    mv "${file}.new" "${file}"
    printf '%s\n' '{"theme":"dark","window":2,"added":3,"permissions":{"allow":["a","c"]}}' > "${REPO}/claude/settings.json"
    put_settings
    assert_eq "$(setting .theme)" '"light"' "a máquina prevalece"
    assert_eq "$(setting .mine)" true "chave local fica"
    assert_eq "$(setting .window)" 2 "mudança da base chega"
    assert_eq "$(setting .added)" 3 "chave nova chega"
    assert_eq "$(setting '.old // "fora"')" '"fora"' "chave retirada da base sai"
    assert_eq "$(setting .permissions.allow)" '["a","local","c"]' "listas: soma e remoção"
    # o que a máquina apagou não volta
    jq 'del(.added)' "${file}" > "${file}.new" && mv "${file}.new" "${file}"
    put_settings
    assert_eq "$(setting '.added // "fora"')" '"fora"' "apagado localmente"
}

t_local_settings_converte_link() {
    command -v jq >/dev/null || skip "jq ausente"
    fake_common '{"theme":"dark"}'
    local file="${HOME}/.claude/settings.json"
    ln -s "${REPO}/claude/settings.json" "${file}"
    put_settings
    [[ -f "${file}" && ! -L "${file}" ]] || fail "deveria virar arquivo"
    assert_eq "$(setting .theme)" '"dark"' "conteúdo preservado"
    assert_eq "$(cat "${REPO}/claude/settings.json")" '{"theme":"dark"}' "repo intacto"
}

t_local_dry_run_e_json_invalido() {
    command -v jq >/dev/null || skip "jq ausente"
    fake_common '{"theme":"dark"}'
    local before
    before="$(snapshot "${HOME}")"
    DRY_RUN=1
    put_settings; put_memory
    assert_eq "$(snapshot "${HOME}")" "${before}" "dry-run não grava"
    DRY_RUN=0
    printf '{ruim' > "${HOME}/.claude/settings.json"
    if put_settings 2>/dev/null; then fail "JSON inválido deveria falhar"; fi
    assert_eq "$(cat "${HOME}/.claude/settings.json")" '{ruim' "arquivo intacto"
}

# Perfil extra: ~/.claude-<nome>, mesmos itens; sem nome, só o default.
t_claude_perfis() {
    load_all
    CLAUDE_PROFILE_NAMES=(trabalho)
    local items
    items="$(collect_items claude_items)"
    assert_contains "${items}" "-> ${HOME}/.claude-trabalho/settings.json" "perfil extra"
    if grep -qF -- "-> ${HOME}/.claude/" <<<"${items}"; then fail "default instalado sem ser pedido"; fi
    CLAUDE_PROFILE_NAMES=(default terminal)
    items="$(collect_items claude_items)"
    assert_contains "${items}" "-> ${HOME}/.claude/settings.json" "default"
    assert_contains "${items}" "-> ${HOME}/.claude-terminal/settings.json" "terminal"
    unset CLAUDE_PROFILE_NAMES
}

# Repo sem settings.json: nenhum item de settings.
t_claude_settings_ausente() {
    local repo="${SANDBOX}/repo"
    mkdir -p "${repo}/claude"
    REPO_DIR="${repo}"
    # shellcheck source=SCRIPTDIR/../modules/claude.sh
    source "${REPO_ROOT}/modules/claude.sh"
    assert_eq "$(collect_items claude_items)" "" "itens"
}

# Hooks: bloqueiam o que devem e deixam passar o resto.
t_claude_hooks() {
    command -v jq >/dev/null || skip "jq ausente"
    local h="${REPO_ROOT}/claude/hooks" rc cmd
    guard() { RC=0; jq -n --arg c "$1" '{tool_input:{command:$c}}' | "${h}/guard-git.sh" >/dev/null 2>&1 || RC=$?; }
    for cmd in 'git push --force origin x' 'git push -f' 'git reset --hard HEAD~1' 'git clean -fd' 'ls && git push --force-with-lease'; do
        guard "${cmd}"; assert_eq "${RC}" 2 "deveria bloquear: ${cmd}"
    done
    for cmd in 'git status' 'git push origin feature/x' 'git commit -m "fix: a; b"' 'ls -la'; do
        guard "${cmd}"; assert_eq "${RC}" 0 "deveria permitir: ${cmd}"
    done
    for cmd in 'git push -fu origin main' 'git push origin :main' 'git push --delete origin main' 'git -C /tmp reset --hard'; do
        guard "${cmd}"; assert_eq "${RC}" 2 "deveria bloquear: ${cmd}"
    done
    for cmd in "echo it's; git push -f origin main; echo 'x'" 'git push origin "--force"' 'git reset "--hard"' 'git status & git push -f' '(git push -f)' "echo \$(git push -f)" 'git push --mirror' 'git push -d origin x' 'git -c alias.s=push s' $'git commit -m "x"\ngit push -f'; do
        guard "${cmd}"; assert_eq "${RC}" 2 "deveria bloquear: ${cmd}"
    done
    for cmd in 'git stash drop' 'git stash clear' 'git checkout -f main' 'git reflog expire --expire=now --all' 'git gc --prune=now' 'git branch -D x' 'git branch -d -f x'; do
        guard "${cmd}"; assert_eq "${RC}" 2 "deveria bloquear: ${cmd}"
    done
    for cmd in 'git stash' 'git stash pop' 'git branch -d x' 'git branch --list' 'git gc'; do
        guard "${cmd}"; assert_eq "${RC}" 0 "deveria permitir: ${cmd}"
    done
    local hd='<''<' nl=$'\n'
    for cmd in "git commit -m \"feat: x${nl}${nl}- git reset --hard no hook${nl}- git push -f\"" "git commit -m \"\$(cat ${hd}'EOF'${nl}feat: x${nl}git push -f bloqueado; git reset --hard${nl}EOF${nl})\"" "git commit -F - ${hd}EOF${nl}it's git push -f${nl}EOF" "git commit -m \"don't git push -f\""; do
        guard "${cmd}"; assert_eq "${RC}" 0 "deveria permitir: ${cmd}"
    done
    for cmd in "git push \\${nl}  -f origin main" "git push --force \\${nl}origin main" "git reset \\${nl}--hard" 'git restore .' 'git restore --worktree --staged .' 'git clean -fd' 'git clean -f -n -d x; git clean -f'; do
        guard "${cmd}"; assert_eq "${RC}" 2 "deveria bloquear: ${cmd}"
    done
    for cmd in 'git restore --staged .' 'git restore -S .' 'git clean -nfd' 'git clean -n -f' 'git clean --dry-run -fd' 'git commit -m x -- f --amend' "git push origin \\${nl}feature/x"; do
        guard "${cmd}"; assert_eq "${RC}" 0 "deveria permitir: ${cmd}"
    done
    local repo="${SANDBOX}/gg" up="${SANDBOX}/gg-up.git"
    git init -q --bare "${up}"
    git init -q "${repo}"
    git -C "${repo}" -c user.name=t -c user.email=t@t commit -q --allow-empty -m a
    git -C "${repo}" remote add origin "${up}"
    git -C "${repo}" push -q -u origin HEAD 2>/dev/null
    for cmd in 'git reset HEAD file.txt' 'git reset --soft HEAD~1' 'git commit -m "docs: bloqueia git reset --hard no hook"' 'git commit -m "push -f e bloqueado"'; do
        ( cd "${repo}" && guard "${cmd}"; exit "${RC}" ) || fail "deveria permitir em branch sincronizada: ${cmd}"
    done
    ( cd "${repo}" && guard 'git rebase main'; exit "${RC}" ) && fail "rebase em branch sincronizada deveria bloquear"
    printf '{bad' > "${SANDBOX}/x.json"
    RC=0; jq -n --arg f "${SANDBOX}/x.json" '{tool_input:{file_path:$f}}' | "${h}/post-edit-check.sh" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc:-0}" 2 "JSON inválido deve voltar ao Claude"
    printf '{}' > "${SANDBOX}/x.json"
    jq -n --arg f "${SANDBOX}/x.json" '{tool_input:{file_path:$f}}' | "${h}/post-edit-check.sh" || fail "JSON válido bloqueado"
    mkdir -p "${SANDBOX}/ts"
    printf '{ // comentário\n}' > "${SANDBOX}/ts/tsconfig.json"
    jq -n --arg f "${SANDBOX}/ts/tsconfig.json" '{tool_input:{file_path:$f}}' | "${h}/post-edit-check.sh" || fail "tsconfig com comentário bloqueado"
}

# guard-secrets: bloqueia valor de segredo e arquivo de credencial.
t_claude_hook_secrets() {
    command -v jq >/dev/null || skip "jq ausente"
    local h="${REPO_ROOT}/claude/hooks/guard-secrets.sh" fake
    secret() { RC=0; jq -n --arg f "$1" --arg c "$2" '{tool_input:{file_path:$f,content:$c}}' | "${h}" >/dev/null 2>&1 || RC=$?; }
    fake="gh""p_$(printf 'a%.0s' {1..36})"
    secret /x/a.php "token=${fake}"; assert_eq "${RC}" 2 "token do GitHub"
    secret /x/a.txt "-----BEGIN RSA PRIVATE ""KEY-----"; assert_eq "${RC}" 2 "chave privada"
    secret /x/.env "A=1"; assert_eq "${RC}" 2 ".env"
    secret /x/chave.pem "x"; assert_eq "${RC}" 2 ".pem"
    secret /x/.env.example "A="; assert_eq "${RC}" 0 ".env.example liberado"
    secret /x/.npmrc "x=1"; assert_eq "${RC}" 2 ".npmrc"
    secret /x/.netrc "x"; assert_eq "${RC}" 2 ".netrc"
    secret /x/prod.env "A=1"; assert_eq "${RC}" 2 "prod.env"
    printf 'A=1' > "${SANDBOX}/real.env"; ln -sf "${SANDBOX}/real.env" "${SANDBOX}/link.txt"
    secret "${SANDBOX}/link.txt" "A=2"; assert_eq "${RC}" 2 "symlink para .env"
    secret /x/a.php '<?php echo "oi";'; assert_eq "${RC}" 0 "código comum"
    RC=0; jq -n --arg f /x/a.php --arg c "k=${fake}" '{tool_input:{file_path:$f,edits:[{new_string:$c}]}}' | "${h}" >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 2 "MultiEdit com segredo"
}

# session-context lista comandos detectados; stop-check pede registro uma vez.
t_claude_hooks_sessao() {
    command -v jq >/dev/null || skip "jq ausente"
    command -v git >/dev/null || skip "git ausente"
    local h="${REPO_ROOT}/claude/hooks" d="${SANDBOX}/proj" out
    mkdir -p "${d}"
    git -C "${d}" init -q
    out="$(cd "${d}" && "${h}/session-context.sh")"
    assert_eq "${out}" "" "projeto vazio: sem saída"
    printf '{"scripts":{"test":"x","lint":"y"}}\n' > "${d}/package.json"
    printf 'build:\n\ttrue\ntest:\n\ttrue\n' > "${d}/Makefile"
    out="$(cd "${d}" && "${h}/session-context.sh")"
    assert_contains "${out}" "npm scripts: lint, test" "npm"
    assert_contains "${out}" "make: build,test" "make"

    mkdir -p "${d}/docs/dev-workflow/steps"
    printf '| STEP-001 | x | IN_PROGRESS | - |\n' > "${d}/docs/dev-workflow/STATUS.md"
    git -C "${d}" add -A; git -C "${d}" -c user.name=t -c user.email=t@t commit -qm base
    RC=0; echo '{}' | (cd "${d}" && "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 0 "sem código alterado: não bloqueia"
    printf 'x\n' > "${d}/codigo.txt"
    RC=0; echo '{}' | (cd "${d}" && "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 2 "código alterado sem registro: bloqueia"
    RC=0; echo '{"stop_hook_active":true}' | (cd "${d}" && "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 0 "stop_hook_active: não repete"
    printf '# STEP-001\n' > "${d}/docs/dev-workflow/steps/STEP-001.md"
    RC=0; echo '{}' | (cd "${d}" && "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 0 "com registro: libera"
    rm "${d}/docs/dev-workflow/steps/STEP-001.md"
    RC=0; echo '{"session_id":"s-rev067"}' | (cd "${d}" && TMPDIR="${SANDBOX}" "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 2 "primeiro turno da sessão: bloqueia"
    RC=0; echo '{"session_id":"s-rev067"}' | (cd "${d}" && TMPDIR="${SANDBOX}" "${h}/stop-check.sh") >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 0 "mesma sessão: lembra uma vez só"
    printf '{"scripts":{"ok":"x","a b; rm":"y"}}\n' > "${d}/package.json"
    out="$(cd "${d}" && "${h}/session-context.sh")"
    assert_contains "${out}" "npm scripts: ok" "filtro de chaves"
    [[ "${out}" != *"rm"* ]] || fail "chave com caractere inválido entrou no contexto"
}

# Todo hook citado no settings.json existe, é executável e tem sintaxe válida.
t_claude_settings_hooks_existem() {
    command -v jq >/dev/null || skip "jq ausente"
    local cmd name n=0
    while IFS= read -r cmd; do
        name="$(grep -oE '[a-z-]+\.sh' <<<"${cmd}")"
        [[ -x "${REPO_ROOT}/claude/hooks/${name}" ]] || fail "hook ausente ou sem permissão de execução: ${name}"
        bash -n "${REPO_ROOT}/claude/hooks/${name}" || fail "sintaxe inválida: ${name}"
        n=$((n + 1))
    done < <(jq -r '.hooks[][].hooks[].command' "${REPO_ROOT}/claude/settings.json")
    [[ "${n}" -ge 5 ]] || fail "hooks no settings: ${n}"
    local f
    for f in "${REPO_ROOT}"/claude/hooks/*.sh; do
        grep -q "${f##*/}" "${REPO_ROOT}/claude/settings.json" || fail "hook não registrado no settings: ${f##*/}"
    done
}

# REV-071: barreiras próprias para settings/hooks e leitura de .env via allow.
t_claude_permissions_barreiras() {
    command -v jq >/dev/null || skip "jq ausente"
    local f="${REPO_ROOT}/claude/settings.json" p
    jq -e '.permissions.allow | index("Bash(grep:*)") | not' "${f}" >/dev/null || fail "grep:* no allow lê .env sem passar pelo deny Read"
    for p in 'Edit(**/.claude*/settings*.json)' 'Write(**/.claude*/hooks/**)' 'Edit(**/claude/hooks/**)' 'Write(**/claude/settings.json)' 'Edit(**/.git/hooks/**)' 'Write(**/.git/hooks/**)'; do
        jq -e --arg p "${p}" '.permissions.ask | index($p)' "${f}" >/dev/null || fail "ask sem: ${p}"
    done
    jq -e '.permissions.allow | index("Bash(git branch:*)") | not' "${f}" >/dev/null || fail "git branch:* no allow libera branch -D"
    for p in 'Bash(git push*--force*)' 'Bash(git push* -f*)' 'Bash(git reset --hard*)' 'Bash(git clean*-f*)' 'Bash(git branch -D*)'; do
        jq -e --arg p "${p}" '.permissions.deny | index($p)' "${f}" >/dev/null || fail "deny sem: ${p}"
    done
    jq -e '[.hooks.PreToolUse[].hooks[].timeout] | all(. != null)' "${f}" >/dev/null || fail "guards sem timeout"
    jq -e '.hooks.PreToolUse[] | select(.hooks[0].command | test("guard-secrets")) | .matcher | contains("NotebookEdit")' "${f}" >/dev/null || fail "guard-secrets sem NotebookEdit"
    for p in 'Bash(git diff*--output*)' 'Bash(git diff*--no-index*)' 'Bash(git log*--output*)'; do
        jq -e --arg p "${p}" '.permissions.deny | index($p)' "${f}" >/dev/null || fail "deny sem: ${p}"
    done
}

# TEST-011 — settings válidos.
t011_settings_json_validos() {
    require_python3
    json_object "${REPO_ROOT}/claude/settings.json" || fail "settings.json inválido ou não é um objeto"
}

# Meta-teste: o validador usado pelo TEST-011 rejeita o que deve rejeitar.
t011b_validador_json_sensivel() {
    require_python3
    local f="${SANDBOX}/x.json"
    printf '{"a": 1}\n' > "${f}";   json_object "${f}" || fail "objeto válido rejeitado"
    printf '{"a": 1,}\n' > "${f}";  if json_object "${f}"; then fail "JSON inválido aceito"; fi
    printf '[{"a": 1}]\n' > "${f}"; if json_object "${f}"; then fail "array aceito como objeto"; fi
    : > "${f}";                      if json_object "${f}"; then fail "arquivo vazio aceito"; fi
    if json_object "${SANDBOX}/inexistente.json"; then fail "arquivo inexistente aceito"; fi
}

# TEST-016 (automatizado) — o Claude Code grava no settings.json através do
# link, sem substituí-lo (RISK-001). Ambiente isolado: HOME e
# CLAUDE_CONFIG_DIR no sandbox, marketplace local (sem rede nem login).
# Os comandos `claude plugin` gravam no settings.json do usuário.
t016_claude_grava_atraves_do_link() {
    local cl
    cl="$(command -v claude)" || skip "claude não instalado"
    require_python3
    cl="$(readlink -f "${cl}")"
    local cfg="${SANDBOX}/cfg" repo="${SANDBOX}/repo" mkt="${SANDBOX}/mkt"
    mkdir -p "${cfg}" "${repo}" "${mkt}/.claude-plugin" "${mkt}/plugins/p1/.claude-plugin"
    printf '{\n  "theme": "dark-ansi",\n  "model": "sonnet"\n}\n' > "${repo}/settings.json"
    chmod 664 "${repo}/settings.json"
    ln -s "${repo}/settings.json" "${cfg}/settings.json"
    printf '{"name":"probe-mkt","owner":{"name":"probe"},"plugins":[{"name":"p1","source":"./plugins/p1","description":"probe"}]}\n' \
        > "${mkt}/.claude-plugin/marketplace.json"
    printf '{"name":"p1","version":"0.0.1","description":"probe"}\n' > "${mkt}/plugins/p1/.claude-plugin/plugin.json"

    local cmd
    for cmd in "plugin marketplace add ${mkt}" "plugin install p1@probe-mkt --scope user" "plugin disable p1@probe-mkt --scope user"; do
        # shellcheck disable=SC2086  # cmd é dividido em argumentos de propósito
        (cd "${SANDBOX}" && env -i PATH="/usr/bin:/bin" HOME="${HOME}" CLAUDE_CONFIG_DIR="${cfg}" TERM=dumb \
            DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 \
            timeout 120 "${cl}" ${cmd} >"${SANDBOX}/out" 2>&1) || fail "claude ${cmd} falhou: $(cat "${SANDBOX}/out")"
        [[ -L "${cfg}/settings.json" ]] || fail "link substituído por arquivo após: claude ${cmd}"
    done
    assert_link_to "${cfg}/settings.json" "${repo}/settings.json"
    local got
    got="$(json_eval "${repo}/settings.json" \
        '{"theme": d.get("theme"), "model": d.get("model"), "enabledPlugins": d.get("enabledPlugins"), "mkt": sorted(d.get("extraKnownMarketplaces", {}))}')" \
        || fail "settings.json do alvo ilegível após a gravação"
    assert_eq "${got}" \
        '{"theme":"dark-ansi","model":"sonnet","enabledPlugins":{"p1@probe-mkt":false},"mkt":["probe-mkt"]}' "conteúdo gravado no alvo"
    assert_eq "$(stat -c %a "${repo}/settings.json")" 664 "permissões do alvo"
}

# ----------------------------------------------------------------------

run_test "contrato: tmux_items"                          t_tmux_items
run_test "contrato: bash_items"                          t_bash_items
run_test "origens existem e são rastreáveis no git"      t_origens_existem_e_rastreaveis
run_test "TEST-007 tmux instala e carrega"               t007_tmux_instala_e_carrega
run_test "TEST-007b tmux detecta config inválida"        t007b_tmux_detecta_config_invalida
run_test "TEST-008 sintaxe do bashrc e devenv"           t008_bash_sintaxe
run_test "TEST-008b bash interativo carrega o devenv"    t008b_bash_interativo_carrega_devenv
run_test "TEST-008c bash sem ferramentas opcionais"      t008c_bash_sem_ferramentas_opcionais
run_test "TEST-008d filtro de stderr não esconde erro"   t008d_bash_detecta_erro_no_devenv
run_test "módulos idempotentes e com backup"             t_modulos_idempotentes_e_com_backup
run_test "contrato: claude_items"                        t_claude_items_contrato
run_test "claude ignora conteúdo gerenciado"             t_claude_ignora_conteudo_gerenciado
run_test "TEST-009 fonte única nos dois perfis"          t009_fonte_unica_nos_dois_perfis
run_test "TEST-010 conteúdo gerenciado intacto"          t010_conteudo_gerenciado_intacto
run_test "claude: migração de cópias reais"              t_claude_migracao_de_copias_reais
run_test "claude: settings e hooks"                     t_claude_settings_e_hooks
run_test "claude: perfis nomeados"                      t_claude_perfis
run_test "claude: hooks (guard-git e post-edit)"        t_claude_hooks
run_test "claude: hook guard-secrets"                   t_claude_hook_secrets
run_test "claude: hooks session-context e stop-check"   t_claude_hooks_sessao
run_test "claude: settings referencia hooks existentes" t_claude_settings_hooks_existem
run_test "claude: settings ausente no repo"             t_claude_settings_ausente
run_test "claude: permissions protegem settings, hooks e .env" t_claude_permissions_barreiras
run_test "TEST-011 settings.json válidos"               t011_settings_json_validos
run_test "TEST-011b validador JSON sensível"           t011b_validador_json_sensivel
run_test "TEST-016 claude grava através do link"        t016_claude_grava_atraves_do_link
run_test "local: import do CLAUDE.md"                      t_local_import
run_test "local: settings em três vias"                   t_local_settings_tres_vias
run_test "local: settings converte link"                  t_local_settings_converte_link
run_test "local: dry-run e JSON inválido"                 t_local_dry_run_e_json_invalido

finish_tests
