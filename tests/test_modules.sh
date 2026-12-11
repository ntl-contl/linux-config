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
    "$1"
}

# `item` que instala de verdade.
install_module() { # <função-do-módulo>
    # shellcheck disable=SC2317
    item() { link_item "$1" "$2"; }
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
                                   find agents -mindepth 1 -maxdepth 1 -type f -name '*.md'
                                   [[ -f CLAUDE.md ]] && echo CLAUDE.md; } | LC_ALL=C sort)
}

t_claude_items_contrato() {
    load_all
    local items profile dir expected got
    items="$(collect_items claude_items)"
    [[ -n "$(expected_claude_names)" ]] || fail "repositório sem itens do claude"
    for profile in .claude .claude-terminal; do
        dir="${HOME}/${profile}"
        expected="$(expected_claude_names | sed "s|.*|${REPO_ROOT}/claude/& -> ${dir}/&|")"
        got="$(grep -F -- "-> ${dir}/" <<<"${items}" | grep -v '/settings.json$' | LC_ALL=C sort)"
        assert_eq "${got}" "${expected}" "pares do perfil ${profile}"
    done
    # + 1 settings.json por perfil (t_claude_settings_por_perfil)
    assert_eq "$(wc -l <<<"${items}")" "$(( 2 * $(expected_claude_names | wc -l) + 2 ))" "total de pares"
    if grep -qE '~ ->|/synced|/\.trash' <<<"${items}"; then fail "item gerenciado ou backup na lista: ${items}"; fi
}

# Repo falso com conteúdo que NÃO pode ser linkado: synced/, .trash/,
# backup de editor, arquivo que não é .md, e sem CLAUDE.md.
t_claude_ignora_conteudo_gerenciado() {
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
    claude_items >/dev/null
    # A instalação cria <perfil>/agents/, que fica vazio após a remoção dos
    # links. Remove só esse diretório, com rmdir (falha se não estiver vazio),
    # para que qualquer outro diretório criado por engano apareça na
    # comparação (REV-014).
    for p in .claude .claude-terminal; do
        rmdir -- "${HOME}/${p}/agents" || fail "${p}/agents ausente ou não vazio após a remoção"
    done
    after="$(snapshot "${HOME}")"
    assert_eq "${after}" "${before}" "HOME após instalar e remover"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# Estado real desta máquina: skills/agents como diretórios/arquivos reais
# em ambos os perfis. Vão para backup com conteúdo intacto e viram links.
t_claude_migracao_de_copias_reais() {
    load_all
    local name p n
    n="$(expected_claude_names | grep -vc '^CLAUDE.md$')"
    for p in .claude .claude-terminal; do
        while IFS= read -r name; do
            [[ "${name}" == CLAUDE.md ]] && continue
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

# Cada perfil recebe o SEU settings.json (não compartilhado, ADR-003).
t_claude_settings_por_perfil() {
    load_all
    local items
    items="$(collect_items claude_items | grep '/settings.json$' | LC_ALL=C sort)"
    assert_eq "${items}" "${REPO_ROOT}/claude/profiles/default/settings.json -> ${HOME}/.claude/settings.json
${REPO_ROOT}/claude/profiles/terminal/settings.json -> ${HOME}/.claude-terminal/settings.json" "pares de settings"
    install_module claude_items
    assert_link_to "${HOME}/.claude/settings.json" "${REPO_ROOT}/claude/profiles/default/settings.json"
    assert_link_to "${HOME}/.claude-terminal/settings.json" "${REPO_ROOT}/claude/profiles/terminal/settings.json"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# Perfil sem settings.json no repo: nenhum item (o perfil continua com o
# settings local, se existir).
t_claude_settings_ausente() {
    local repo="${SANDBOX}/repo"
    mkdir -p "${repo}/claude/profiles/terminal" "${repo}/claude/profiles/outro"
    printf '{}\n' > "${repo}/claude/profiles/terminal/settings.json"
    printf '{}\n' > "${repo}/claude/profiles/outro/settings.json"   # perfil não declarado
    REPO_DIR="${repo}"
    # shellcheck source=SCRIPTDIR/../modules/claude.sh
    source "${REPO_ROOT}/modules/claude.sh"
    assert_eq "$(collect_items claude_items | sed "s|${repo}/claude/||; s|${HOME}/||")" \
        "profiles/terminal/settings.json -> .claude-terminal/settings.json" "itens"
}

# TEST-011 — settings válidos.
t011_settings_json_validos() {
    require_python3
    local f n=0
    for f in "${REPO_ROOT}"/claude/profiles/*/settings.json; do
        json_object "${f}" || fail "JSON inválido ou não é um objeto: ${f}"
        n=$((n + 1))
    done
    assert_eq "${n}" 2 "arquivos de settings"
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
run_test "claude: settings por perfil"                  t_claude_settings_por_perfil
run_test "claude: settings ausente no repo"             t_claude_settings_ausente
run_test "TEST-011 settings.json válidos"               t011_settings_json_validos
run_test "TEST-011b validador JSON sensível"           t011b_validador_json_sensivel
run_test "TEST-016 claude grava através do link"        t016_claude_grava_atraves_do_link

finish_tests
