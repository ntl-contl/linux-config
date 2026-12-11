#!/usr/bin/env bash
#
# tests/test_install.sh — testes do entrypoint install.sh (STEP-006).
#
# Executa o install.sh como o usuário faria, com HOME temporário. O
# repositório real é usado só para leitura; testes que precisam alterar o
# repositório trabalham numa cópia dentro do sandbox.
#
# Uso: tests/test_install.sh        (respeita TMPDIR)

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}"
}

# install <args...>: roda o install.sh do repositório real a partir de um
# diretório neutro; grava stdout/stderr em ${SANDBOX}/{out,err} e o código
# de saída em RC (nunca aborta o teste).
INSTALL="${REPO_ROOT}/install.sh"
install() {
    RC=0
    (cd "${SANDBOX}" && "${INSTALL}" "$@") >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
}
out() { cat "${SANDBOX}/out"; }
err() { cat "${SANDBOX}/err"; }
summary_value() { # <rótulo do resumo>
    sed -n "s/^  $1: *\([0-9]*\).*/\1/p" "${SANDBOX}/out"
}

# Cópia do repositório (só o necessário para instalar) em <destino>.
copy_repo() {
    mkdir -p "$1"
    cp -r "${REPO_ROOT}"/{install.sh,lib,modules,tmux,bash,claude} "$1/"
}

# Pares "<origem> -> <destino>" que os módulos declaram para este HOME.
expected_pairs() { # [repo] [módulos...]
    local repo="${1:-${REPO_ROOT}}"; shift || true
    local mods=("$@"); [[ ${#mods[@]} -gt 0 ]] || mods=(tmux bash claude)
    (
        set -euo pipefail
        unset _DOTFILES_COMMON_LOADED
        REPO_DIR="${repo}"
        # shellcheck source=SCRIPTDIR/../lib/common.sh
        source "${repo}/lib/common.sh"
        # shellcheck disable=SC2317  # chamada indiretamente pelos módulos
        item() { printf '%s -> %s\n' "$1" "$2"; }
        for m in "${mods[@]}"; do
            # shellcheck source=/dev/null
            source "${repo}/modules/${m}.sh"
            "${m}_items"
        done
    )
}

# Todos os links do HOME que apontam para dentro de <repo>.
links_into() { # <repo>
    find "${HOME}" -type l -printf '%p -> %l\n' | grep -F -- "-> $1/" | LC_ALL=C sort || true
}

# ----------------------------------------------------------------------
# Argumentos
# ----------------------------------------------------------------------

t_help() {
    install --help
    assert_eq "${RC}" 0 "código de saída"
    grep -q -- '--only <módulo>' "${SANDBOX}/out" || fail "ajuda sem --only: $(out)"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "--help alterou o HOME"
}

t_uso_invalido() {
    local args
    for args in "--foo" "--only" "--only nada" "--only=" "--packages --uninstall" "-x --dry-run"; do
        # shellcheck disable=SC2086  # args dividido de propósito
        install ${args}
        assert_eq "${RC}" 2 "código de saída de '${args}'"
        grep -q '^Uso:' "${SANDBOX}/err" || fail "'${args}': uso não mostrado no stderr: $(err)"
        [[ -z "$(out)" ]] || fail "'${args}': stdout deveria estar vazio: $(out)"
    done
    [[ -z "$(ls -A "${HOME}")" ]] || fail "uso inválido alterou o HOME"
}

# --packages sem o script do STEP-007: falha clara, sem criar links.
t_packages_sem_script() {
    local repo="${SANDBOX}/repo"
    copy_repo "${repo}"
    RC=0; (cd "${SANDBOX}" && "${repo}/install.sh" --packages) >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'install-packages.sh não encontrado' "${SANDBOX}/err" || fail "mensagem: $(err)"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "links criados apesar da falha"
}

# --packages com script presente: é chamado antes dos links, com DRY_RUN.
t_packages_chama_script() {
    local repo="${SANDBOX}/repo"
    copy_repo "${repo}"
    mkdir -p "${repo}/scripts"
    # shellcheck disable=SC2016  # variáveis expandidas pelo script gerado
    printf '#!/usr/bin/env bash\necho "pacotes DRY_RUN=${DRY_RUN}"; [[ -z "${1:-}" && -e "${HOME}/.tmux.conf" ]] && echo "ERRO: links antes" || true\n' \
        > "${repo}/scripts/install-packages.sh"
    RC=0; (cd "${SANDBOX}" && "${repo}/install.sh" --packages --dry-run --only tmux) >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 0 "código de saída (dry-run)"
    grep -q '^pacotes DRY_RUN=1$' "${SANDBOX}/out" || fail "script não chamado com DRY_RUN=1: $(out)"
    # Execução real: o script de pacotes roda antes de o link existir.
    RC=0; (cd "${SANDBOX}" && "${repo}/install.sh" --packages --only tmux) >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 0 "código de saída"
    grep -q '^pacotes DRY_RUN=0$' "${SANDBOX}/out" || fail "script não chamado com DRY_RUN=0: $(out)"
    if grep -q 'ERRO' "${SANDBOX}/out"; then fail "pacotes chamados depois dos links"; fi
    assert_link_to "${HOME}/.tmux.conf" "${repo}/tmux/tmux.conf"
}

# Módulo que não cumpre o contrato (ADR-006): erro antes de qualquer link.
t_modulo_sem_funcao() {
    local repo="${SANDBOX}/repo"
    copy_repo "${repo}"
    printf '# vazio\n' > "${repo}/modules/bash.sh"
    RC=0; (cd "${SANDBOX}" && "${repo}/install.sh") >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'não define a função bash_items' "${SANDBOX}/err" || fail "mensagem: $(err)"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "links criados apesar do módulo inválido"
}

# ----------------------------------------------------------------------
# TEST-001 a TEST-006 via install.sh
# ----------------------------------------------------------------------

t001_home_vazio() {
    install
    assert_eq "${RC}" 0 "código de saída ($(err))"
    local src dest n=0
    while IFS= read -r line; do
        src="${line% -> *}"; dest="${line#* -> }"
        assert_link_to "${dest}" "${src}"
        n=$((n + 1))
    done < <(expected_pairs)
    [[ "${n}" -gt 20 ]] || fail "poucos itens: ${n}"
    assert_eq "$(links_into "${REPO_ROOT}" | wc -l)" "${n}" "links para o repo"
    assert_eq "$(summary_value 'links criados')" "${n}" "resumo: links criados"
    assert_eq "$(summary_value 'erros')" 0 "resumo: erros"
}

t002_destinos_existentes_vao_para_backup() {
    printf 'meu bashrc\n' > "${HOME}/.bashrc"
    mkdir -p "${HOME}/.claude/skills/dev-code/sub"
    printf 'local\n' > "${HOME}/.claude/skills/dev-code/sub/x"
    install
    assert_eq "${RC}" 0 "código de saída ($(err))"
    assert_link_to "${HOME}/.bashrc" "${REPO_ROOT}/bash/bashrc"
    assert_link_to "${HOME}/.claude/skills/dev-code" "${REPO_ROOT}/claude/skills/dev-code"
    local b
    b="$(find "${HOME}/.dotfiles-backup" -mindepth 1 -maxdepth 1 -type d)"
    assert_eq "$(wc -l <<<"${b}")" 1 "diretórios de backup"
    assert_eq "$(cat "${b}/.bashrc")" "meu bashrc" "backup do arquivo"
    assert_eq "$(cat "${b}/.claude/skills/dev-code/sub/x")" "local" "backup do diretório"
    assert_eq "$(summary_value 'backups')" 2 "resumo: backups"
    grep -q "backups em: *${b}" "${SANDBOX}/out" || fail "resumo sem o caminho do backup"
}

t003_idempotente() {
    install
    assert_eq "${RC}" 0 "1ª execução"
    local before
    before="$(snapshot "${HOME}")"
    install
    assert_eq "${RC}" 0 "2ª execução"
    assert_eq "$(summary_value 'links criados')" 0 "2ª: links criados"
    assert_eq "$(summary_value 'backups')" 0 "2ª: backups"
    assert_eq "$(summary_value 'já corretos')" "$(expected_pairs | wc -l)" "2ª: já corretos"
    assert_eq "$(snapshot "${HOME}")" "${before}" "HOME após a 2ª execução"
}

t004_dry_run() {
    printf 'meu tmux\n' > "${HOME}/.tmux.conf"
    local before
    before="$(snapshot "${HOME}")"
    install --dry-run
    assert_eq "${RC}" 0 "código de saída ($(err))"
    assert_eq "$(snapshot "${HOME}")" "${before}" "HOME após --dry-run"
    grep -q "^\[dry-run\] ln -s -T -- ${REPO_ROOT}/tmux/tmux.conf ${HOME}/.tmux.conf$" "${SANDBOX}/out" \
        || fail "dry-run não lista o link do tmux"
    grep -q "^\[dry-run\] mv -- ${HOME}/.tmux.conf " "${SANDBOX}/out" || fail "dry-run não lista o backup"
    grep -q 'dry-run: nada foi alterado' "${SANDBOX}/out" || fail "resumo sem aviso de dry-run"
}

t005_only() {
    install --only tmux
    assert_eq "${RC}" 0 "código de saída"
    assert_eq "$(find "${HOME}" -mindepth 1 -maxdepth 1 -printf '%f\n')" ".tmux.conf" "conteúdo do HOME"
    [[ ! -e "${HOME}/.claude" ]] || fail "--only tmux tocou ~/.claude"
    install --only tmux --only=bash --only tmux
    assert_eq "${RC}" 0 "código de saída (repetido)"
    assert_eq "$(find "${HOME}" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort | paste -sd' ')" ".bashrc .devenv .tmux.conf" "tmux + bash"
    assert_eq "$(summary_value 'já corretos')" 1 "tmux já linkado (deduplicado)"
}

t006_uninstall() {
    install
    ln -s /etc/hostname "${HOME}/.link-alheio"
    printf 'meu\n' > "${HOME}/.arquivo-alheio"
    ln -s /etc/hostname "${HOME}/.claude/skills/minha-skill"
    install --uninstall
    assert_eq "${RC}" 0 "código de saída ($(err))"
    assert_eq "$(links_into "${REPO_ROOT}")" "" "links para o repo após uninstall"
    assert_link_to "${HOME}/.link-alheio" /etc/hostname
    assert_link_to "${HOME}/.claude/skills/minha-skill" /etc/hostname
    assert_eq "$(cat "${HOME}/.arquivo-alheio")" "meu" "arquivo alheio"
    assert_eq "$(summary_value 'links removidos')" "$(expected_pairs | wc -l)" "resumo: links removidos"
    grep -q 'settings.json do Claude Code foi removido' "${SANDBOX}/err" || fail "sem aviso do settings.json"
    # --only no uninstall
    install
    install --uninstall --only tmux
    [[ ! -e "${HOME}/.tmux.conf" ]] || fail "tmux não removido"
    assert_link_to "${HOME}/.bashrc" "${REPO_ROOT}/bash/bashrc"
    if grep -q 'settings.json' "${SANDBOX}/err"; then fail "aviso de settings sem remover settings"; fi
}

# ----------------------------------------------------------------------
# TEST-013 — clone em qualquer caminho, chamado de qualquer diretório
# ----------------------------------------------------------------------

t013_qualquer_caminho() {
    local repo="${SANDBOX}/meus projetos/linux config"
    copy_repo "${repo}"
    mkdir -p "${SANDBOX}/outro"
    RC=0; (cd "${SANDBOX}/outro" && "../meus projetos/linux config/install.sh" --only bash) >"${SANDBOX}/out" 2>&1 || RC=$?
    assert_eq "${RC}" 0 "código de saída ($(out))"
    assert_link_to "${HOME}/.bashrc" "${repo}/bash/bashrc"
    # Chamado por um symlink para o script: links continuam apontando para o repo.
    ln -s "${repo}/install.sh" "${SANDBOX}/inst"
    RC=0; "${SANDBOX}/inst" --only tmux >"${SANDBOX}/out" 2>&1 || RC=$?
    assert_eq "${RC}" 0 "via symlink ($(out))"
    assert_link_to "${HOME}/.tmux.conf" "${repo}/tmux/tmux.conf"
}

# ----------------------------------------------------------------------
# Pendências encaminhadas ao STEP-006
# ----------------------------------------------------------------------

# REV-013 — item removido/renomeado no repo: o link antigo é removido na
# reinstalação e no uninstall; links quebrados para fora do repo ficam.
t_rev013_orfaos() {
    local repo="${SANDBOX}/repo"
    copy_repo "${repo}"
    "${repo}/install.sh" --only claude >/dev/null 2>&1
    mv "${repo}/claude/skills/dev-docs" "${repo}/claude/skills/dev-documentation"
    ln -s /nao/existe "${HOME}/.claude/skills/quebrado-alheio"
    ln -s "${repo}/tmux/inexistente" "${HOME}/.orfao-na-raiz"   # dir não gerenciado pelo claude
    RC=0; "${repo}/install.sh" --only claude >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 0 "código de saída ($(err))"
    [[ ! -L "${HOME}/.claude/skills/dev-docs" ]] || fail "órfão não removido em .claude"
    [[ ! -L "${HOME}/.claude-terminal/skills/dev-docs" ]] || fail "órfão não removido em .claude-terminal"
    assert_link_to "${HOME}/.claude/skills/dev-documentation" "${repo}/claude/skills/dev-documentation"
    assert_link_to "${HOME}/.claude/skills/quebrado-alheio" /nao/existe
    assert_link_to "${HOME}/.orfao-na-raiz" "${repo}/tmux/inexistente"   # --only claude não varre o HOME
    assert_eq "$(summary_value 'órfãos removidos')" 2 "resumo: órfãos"
    # uninstall também limpa órfãos
    mv "${repo}/claude/agents/security-auditor.md" "${SANDBOX}/sa.md"
    "${repo}/install.sh" --uninstall >/dev/null 2>&1
    [[ ! -L "${HOME}/.claude/agents/security-auditor.md" ]] || fail "uninstall não removeu órfão"
    [[ ! -L "${HOME}/.orfao-na-raiz" ]] || fail "uninstall completo não removeu órfão do HOME"
    assert_link_to "${HOME}/.claude/skills/quebrado-alheio" /nao/existe
}

# REV-011 — destino que deixou de ser link e foi editado: aviso; conteúdo
# idêntico ao repo (migração normal): sem aviso.
t_rev011_divergente() {
    cp "${REPO_ROOT}/bash/bashrc" "${HOME}/.bashrc"                    # idêntico
    { cat "${REPO_ROOT}/bash/devenv"; printf '\nalias novo=1\n'; } > "${HOME}/.devenv"   # editado
    # Diretórios: só backups de editor (*~) a mais = idêntico; arquivo alterado = divergente.
    mkdir -p "${HOME}/.claude/skills" "${HOME}/.claude-terminal/skills"
    cp -r "${REPO_ROOT}/claude/skills/dev-code" "${HOME}/.claude/skills/dev-code"
    printf 'backup do emacs\n' > "${HOME}/.claude/skills/dev-code/SKILL.md~"
    cp -r "${REPO_ROOT}/claude/skills/dev-code" "${HOME}/.claude-terminal/skills/dev-code"
    printf '\nmudança local\n' >> "${HOME}/.claude-terminal/skills/dev-code/SKILL.md"
    install --only bash --only claude
    assert_eq "${RC}" 0 "código de saída"
    grep -q "${HOME}/.devenv não é link e difere do repositório" "${SANDBOX}/err" || fail "sem aviso do .devenv: $(err)"
    grep -q "${HOME}/.claude-terminal/skills/dev-code não é link e difere" "${SANDBOX}/err" || fail "sem aviso da skill alterada: $(err)"
    if grep -q "${HOME}/.claude/skills/dev-code não é link" "${SANDBOX}/err"; then fail "aviso indevido: skill idêntica com *~"; fi
    if grep -q "${HOME}/.bashrc não é link" "${SANDBOX}/err"; then fail "aviso indevido para arquivo idêntico"; fi
    assert_eq "$(summary_value 'divergentes')" 2 "resumo: divergentes"
    grep -q '^alias novo=1$' "$(find "${HOME}/.dotfiles-backup" -name .devenv)" || fail "edição não preservada no backup"
}

# REV-010 — dry-run avisa quando a execução real falharia por permissão.
t_rev010_dry_run_sem_permissao() {
    [[ "${EUID}" -ne 0 ]] || skip "root ignora permissões"
    mkdir -p "${HOME}/.claude"
    chmod 555 "${HOME}/.claude"
    local before
    before="$(snapshot "${HOME}")"
    install --dry-run --only claude
    chmod 755 "${HOME}/.claude"
    assert_eq "${RC}" 1 "código de saída"
    grep -q "sem permissão de escrita em ${HOME}/.claude" "${SANDBOX}/err" || fail "sem aviso: $(err)"
    assert_eq "$(snapshot "${HOME}")" "${before}" "HOME após dry-run"
}

# Um item com erro não interrompe os demais; saída 1 e erro no resumo.
t_erro_parcial_continua() {
    printf 'arquivo\n' > "${HOME}/.claude-terminal"     # pai dos destinos é um arquivo
    install
    assert_eq "${RC}" 1 "código de saída"
    assert_link_to "${HOME}/.tmux.conf" "${REPO_ROOT}/tmux/tmux.conf"
    assert_link_to "${HOME}/.claude/skills/dev-code" "${REPO_ROOT}/claude/skills/dev-code"
    [[ "$(summary_value 'erros')" -gt 0 ]] || fail "erros não contados"
    assert_eq "$(cat "${HOME}/.claude-terminal")" "arquivo" "arquivo preservado"
}

# REV-017/REV-018 — variáveis internas da lib herdadas do ambiente são
# ignoradas: backup sempre em ~/.dotfiles-backup/ e a lib sempre inicializa.
t_rev017_ambiente_ignorado() {
    local fora="${SANDBOX}/fora"
    printf 'meu tmux\n' > "${HOME}/.tmux.conf"
    RC=0; (cd "${SANDBOX}" && BACKUP_DIR="${fora}" _DOTFILES_COMMON_LOADED=1 "${INSTALL}" --only tmux) \
        >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 0 "código de saída ($(err))"
    [[ ! -e "${fora}" ]] || fail "backup gravado fora do HOME: $(find "${fora}")"
    assert_eq "$(cat "${HOME}"/.dotfiles-backup/*/.tmux.conf)" "meu tmux" "backup em ~/.dotfiles-backup"
    assert_link_to "${HOME}/.tmux.conf" "${REPO_ROOT}/tmux/tmux.conf"
    # BACKUP_DIR relativo também não é usado
    rm "${HOME}/.tmux.conf"; printf 'outro\n' > "${HOME}/.tmux.conf"
    RC=0; (cd "${SANDBOX}" && BACKUP_DIR=relativo "${INSTALL}" --only tmux) >/dev/null 2>&1 || RC=$?
    assert_eq "${RC}" 0 "código de saída (relativo)"
    [[ ! -e "${SANDBOX}/relativo" ]] || fail "backup gravado em caminho relativo"
}

# REV-019 — --uninstall --dry-run: nada muda e o aviso fala no condicional.
t_rev019_uninstall_dry_run() {
    install
    local before
    before="$(snapshot "${HOME}")"
    install --uninstall --dry-run
    assert_eq "${RC}" 0 "código de saída"
    assert_eq "$(snapshot "${HOME}")" "${before}" "HOME após --uninstall --dry-run"
    assert_eq "$(grep -c '^\[dry-run\] rm -- ' "${SANDBOX}/out")" "$(expected_pairs | wc -l)" "remoções listadas"
    grep -q 'settings.json do Claude Code seria removido' "${SANDBOX}/err" || fail "aviso no condicional ausente: $(err)"
    if grep -q 'foi removido' "${SANDBOX}/err"; then fail "aviso afirma remoção no dry-run"; fi
}

# REV-020 — `sh install.sh`: mensagem clara, código 2, nada alterado.
t_rev020_sh() {
    command -v sh >/dev/null || skip "sh não disponível"
    RC=0; (cd "${SANDBOX}" && sh "${INSTALL}" --only tmux) >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 2 "código de saída"
    grep -q 'execute com bash' "${SANDBOX}/err" || fail "mensagem: $(err)"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "sh alterou o HOME"
}

# ----------------------------------------------------------------------

run_test "--help"                                         t_help
run_test "uso inválido → código 2"                        t_uso_invalido
run_test "--packages sem script"                          t_packages_sem_script
run_test "--packages chama o script antes dos links"      t_packages_chama_script
run_test "módulo sem <mod>_items"                         t_modulo_sem_funcao
run_test "TEST-001 HOME vazio"                            t001_home_vazio
run_test "TEST-002 destinos existentes → backup"          t002_destinos_existentes_vao_para_backup
run_test "TEST-003 idempotente"                           t003_idempotente
run_test "TEST-004 --dry-run"                             t004_dry_run
run_test "TEST-005 --only"                                t005_only
run_test "TEST-006 --uninstall"                           t006_uninstall
run_test "TEST-013 qualquer caminho"                      t013_qualquer_caminho
run_test "REV-013 links órfãos"                           t_rev013_orfaos
run_test "REV-011 destino divergente"                     t_rev011_divergente
run_test "REV-010 dry-run sem permissão"                  t_rev010_dry_run_sem_permissao
run_test "erro parcial não interrompe"                    t_erro_parcial_continua
run_test "REV-017/018 ambiente ignorado"                 t_rev017_ambiente_ignorado
run_test "REV-019 --uninstall --dry-run"                 t_rev019_uninstall_dry_run
run_test "REV-020 sh install.sh"                         t_rev020_sh

finish_tests
