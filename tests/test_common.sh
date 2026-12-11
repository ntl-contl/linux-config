#!/usr/bin/env bash
#
# tests/test_common.sh — testes de lib/common.sh (STEP-002).
#
# Cada teste roda em um subshell isolado, com:
#   - HOME temporário (o HOME real nunca é tocado);
#   - um "repositório falso" em caminho arbitrário, contendo uma cópia de
#     lib/common.sh, para validar a detecção de REPO_DIR (REQ-017).
#
# Uso: tests/test_common.sh        (respeita TMPDIR)
# Saída: PASS/FAIL por teste; código 0 se todos passarem.

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"
LIB_SRC="${REPO_ROOT}/lib/common.sh"

# Cria um ambiente novo e define: SANDBOX, HOME, FAKE_REPO.
setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    FAKE_REPO="${SANDBOX}/caminho qualquer/linux-config"   # com espaço de propósito
    mkdir -p "${HOME}" "${FAKE_REPO}/lib" "${FAKE_REPO}/tmux" "${FAKE_REPO}/claude/skills/demo"
    cp "${LIB_SRC}" "${FAKE_REPO}/lib/common.sh"
    printf 'set -g mouse on\n' > "${FAKE_REPO}/tmux/tmux.conf"
    printf '# demo\n' > "${FAKE_REPO}/claude/skills/demo/SKILL.md"
}

load_lib() {
    unset _DOTFILES_COMMON_LOADED REPO_DIR BACKUP_DIR
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${FAKE_REPO}/lib/common.sh"
}

# ----------------------------------------------------------------------
# Testes
# ----------------------------------------------------------------------

# TEST-001 — instalação em HOME vazio: arquivo e diretório, destino aninhado.
t001_link_em_home_vazio() {
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.claude/skills/demo" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
    assert_link_to "${HOME}/.claude/skills/demo" "${REPO_DIR}/claude/skills/demo"
    assert_eq "${COUNT_LINKED}" 2 "links criados"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups"
    [[ ! -e "${HOME}/.dotfiles-backup" ]] || fail "backup criado sem conflito"
}

# TEST-002 — conflito com arquivo, diretório e link alheio: tudo vai para
# backup com conteúdo intacto e caminho relativo preservado (REQ-003/016).
t002_backup_de_conflitos() {
    mkdir -p "${HOME}/.claude/skills/demo/sub"
    printf 'conteudo original\n' > "${HOME}/.tmux.conf"
    printf 'skill local\n' > "${HOME}/.claude/skills/demo/sub/f.md"
    printf 'x\n' > "${SANDBOX}/alheio"
    mkdir -p "${HOME}/.config"
    ln -s "${SANDBOX}/alheio" "${HOME}/.config/outro"
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.claude/skills/demo" >/dev/null
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.config/outro" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
    assert_link_to "${HOME}/.claude/skills/demo" "${REPO_DIR}/claude/skills/demo"
    assert_eq "$(cat "${BACKUP_DIR}/.tmux.conf")" "conteudo original" "backup do arquivo"
    assert_eq "$(cat "${BACKUP_DIR}/.claude/skills/demo/sub/f.md")" "skill local" "backup do diretório"
    assert_link_to "${BACKUP_DIR}/.config/outro" "${SANDBOX}/alheio"
    assert_eq "${COUNT_BACKED_UP}" 3 "backups"
    [[ "${BACKUP_DIR}" == "${HOME}/.dotfiles-backup/"* ]] || fail "backup fora de ~/.dotfiles-backup: ${BACKUP_DIR}"
    # o repositório não foi alterado
    assert_eq "$(cat "${REPO_DIR}/tmux/tmux.conf")" "set -g mouse on" "conteúdo do repo"
}

# TEST-003 — idempotência: segunda execução (novo processo) não cria links
# nem backups (REQ-004).
t003_idempotencia() {
    (load_lib; link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null)
    rm -rf "${HOME}/.dotfiles-backup"
    local before; before="$(snapshot "${HOME}")"
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    assert_eq "${COUNT_LINKED}" 0 "links criados na 2ª execução"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups na 2ª execução"
    assert_eq "${COUNT_OK}" 1 "já corretos"
    assert_eq "$(snapshot "${HOME}")" "${before}" "árvore do HOME"
}

# TEST-004 — dry-run: lista ações e não altera nada (REQ-005).
t004_dry_run() {
    printf 'original\n' > "${HOME}/.tmux.conf"
    local before out; before="$(snapshot "${HOME}")"
    export DRY_RUN=1
    load_lib
    out="$(link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf"
           link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.claude/skills/demo"
           print_summary)"
    assert_eq "$(snapshot "${HOME}")" "${before}" "árvore do HOME após dry-run"
    grep -q '^\[dry-run\] mv -- ' <<<"${out}" || fail "dry-run não listou o backup"
    grep -q '^\[dry-run\] ln -s -T -- ' <<<"${out}" || fail "dry-run não listou o link"
    grep -q 'nada foi alterado' <<<"${out}" || fail "resumo não indica dry-run"
}

# TEST-006 — unlink remove só links do repo; preserva o resto (REQ-012).
t006_unlink_seletivo() {
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    printf 'x\n' > "${SANDBOX}/alheio"
    ln -s "${SANDBOX}/alheio" "${HOME}/.link-alheio"
    printf 'meu\n' > "${HOME}/.arquivo-comum"
    unlink_item "${HOME}/.tmux.conf" >/dev/null
    unlink_item "${HOME}/.link-alheio" 2>/dev/null
    unlink_item "${HOME}/.arquivo-comum" 2>/dev/null
    unlink_item "${HOME}/.nao-existe"
    [[ ! -e "${HOME}/.tmux.conf" && ! -L "${HOME}/.tmux.conf" ]] || fail "link do repo não removido"
    assert_link_to "${HOME}/.link-alheio" "${SANDBOX}/alheio"
    assert_eq "$(cat "${HOME}/.arquivo-comum")" "meu" "arquivo comum"
    assert_eq "${COUNT_UNLINKED}" 1 "links removidos"
    assert_eq "${COUNT_SKIPPED}" 2 "preservados"
    [[ -f "${REPO_DIR}/tmux/tmux.conf" ]] || fail "origem no repo foi removida"
}

# TEST-006b — unlink em dry-run não remove nada.
t006b_unlink_dry_run() {
    (load_lib; link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null)
    export DRY_RUN=1
    load_lib
    unlink_item "${HOME}/.tmux.conf" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
}

# TEST-013 — repo em caminho arbitrário (com espaço) e acessado via symlink:
# REPO_DIR é detectado e normalizado; links usam caminho absoluto físico.
t013_caminho_arbitrario() {
    ln -s "${FAKE_REPO}" "${SANDBOX}/atalho-repo"
    unset _DOTFILES_COMMON_LOADED REPO_DIR BACKUP_DIR
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${SANDBOX}/atalho-repo/lib/common.sh"
    assert_eq "${REPO_DIR}" "$(cd -P "${FAKE_REPO}" && pwd)" "REPO_DIR detectado"
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "$(cd -P "${FAKE_REPO}" && pwd)/tmux/tmux.conf"
    [[ "$(cat "${HOME}/.tmux.conf")" == "set -g mouse on" ]] || fail "link não resolve"
}

# TEST-013b — REPO_DIR informado por quem carrega (relativo ou via symlink)
# é normalizado para caminho absoluto físico; senão, a comparação de
# idempotência e o unlink falhariam com links equivalentes.
t013b_repo_dir_informado_normalizado() {
    local fisico; fisico="$(cd -P "${FAKE_REPO}" && pwd)"
    ln -s "${FAKE_REPO}" "${SANDBOX}/atalho-repo"
    unset _DOTFILES_COMMON_LOADED BACKUP_DIR
    REPO_DIR="${SANDBOX}/atalho-repo"
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${FAKE_REPO}/lib/common.sh"
    assert_eq "${REPO_DIR}" "${fisico}" "REPO_DIR via symlink"
    unset _DOTFILES_COMMON_LOADED
    cd "${SANDBOX}"          # o teste já roda em subshell próprio
    REPO_DIR='atalho-repo'   # relativo ao diretório atual
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${FAKE_REPO}/lib/common.sh"
    assert_eq "${REPO_DIR}" "${fisico}" "REPO_DIR relativo"
}

# Validação de entrada: nada é alterado e o erro é contado.
t_validacao_entrada() {
    load_lib
    printf 'fora\n' > "${SANDBOX}/fora-do-repo"
    if link_item "${SANDBOX}/fora-do-repo" "${HOME}/.x" 2>/dev/null; then fail "aceitou origem fora do repo"; fi
    if link_item "tmux/tmux.conf" "${HOME}/.x" 2>/dev/null; then fail "aceitou origem relativa"; fi
    if link_item "${REPO_DIR}/nao-existe" "${HOME}/.x" 2>/dev/null; then fail "aceitou origem inexistente"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${SANDBOX}/fora-do-home" 2>/dev/null; then fail "aceitou destino fora do HOME"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}" 2>/dev/null; then fail "aceitou o próprio HOME como destino"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" ".x" 2>/dev/null; then fail "aceitou destino relativo"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" 2>/dev/null; then fail "aceitou 1 argumento"; fi
    assert_eq "${COUNT_ERRORS}" 7 "erros contados"
    [[ ! -e "${HOME}/.x" && ! -e "${SANDBOX}/fora-do-home" ]] || fail "algo foi criado"
}

# Diretório pai que já é link para dentro do repo: recusa, para não gravar
# links dentro do próprio repositório.
t_pai_dentro_do_repo() {
    load_lib
    mkdir -p "${HOME}/.claude"
    ln -s "${REPO_DIR}/claude/skills" "${HOME}/.claude/skills"
    if link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.claude/skills/demo" 2>/dev/null; then
        fail "aceitou destino cujo pai resolve para dentro do repo"
    fi
    [[ ! -L "${REPO_DIR}/claude/skills/demo" ]] || fail "link criado dentro do repo"
}

# Dois conflitos no mesmo caminho na mesma execução: o 2º backup ganha sufixo
# e nenhum é sobrescrito.
t_backup_sem_sobrescrita() {
    load_lib
    printf 'v1\n' > "${HOME}/.tmux.conf"
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    rm "${HOME}/.tmux.conf"
    printf 'v2\n' > "${HOME}/.tmux.conf"
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    assert_eq "$(cat "${BACKUP_DIR}/.tmux.conf")" "v1" "1º backup"
    assert_eq "$(cat "${BACKUP_DIR}/.tmux.conf.1")" "v2" "2º backup"
}

# Link existente para o repo, mas para outra origem: vai para backup e é
# substituído.
t_link_do_repo_com_alvo_diferente() {
    load_lib
    ln -s "${REPO_DIR}/claude/skills/demo/SKILL.md" "${HOME}/.tmux.conf"
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
    assert_link_to "${BACKUP_DIR}/.tmux.conf" "${REPO_DIR}/claude/skills/demo/SKILL.md"
}

# HOME inválido: carregar a biblioteca falha.
t_home_invalido() {
    local lib="${FAKE_REPO}/lib/common.sh" h
    for h in "relativo" "${SANDBOX}/nao-existe" "/"; do
        # processo novo com HOME próprio (não altera o HOME deste teste)
        # shellcheck disable=SC2016  # $1 é expandido pelo bash -c, de propósito
        if env -u _DOTFILES_COMMON_LOADED HOME="${h}" bash -c 'source "$1"' _ "${lib}" 2>/dev/null; then
            fail "aceitou HOME='${h}'"
        fi
    done
}

# ----------------------------------------------------------------------
# Regressões do RVW-003
# ----------------------------------------------------------------------

# Sem permissão de escrita, o teste de falha real não funciona como root.
# Usa `skip` (SKIP, rc 77), e não `exit 0`: como PASS, o teste daria um falso
# verde sem verificar nada (REV-033).
skip_if_root() {
    [[ "${EUID}" -ne 0 ]] || skip "root ignora permissões de diretório"
}

# REV-005 — `mv` do backup falha e link_item é chamado com `||` (set -e
# desligado dentro da função): deve retornar erro, não contar sucesso e
# não gravar nada dentro do diretório do usuário.
t_rev005_falha_mv_com_ou() {
    skip_if_root
    mkdir -p "${HOME}/.cfg/dir-alvo"
    printf 'dado\n' > "${HOME}/.cfg/dir-alvo/f"
    chmod a-w "${HOME}/.cfg"
    load_lib
    local rc=0
    link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.cfg/dir-alvo" 2>/dev/null || rc=$?
    chmod u+w "${HOME}/.cfg"
    assert_eq "${rc}" 1 "código de retorno"
    assert_eq "${COUNT_ERRORS}" 1 "erros"
    assert_eq "${COUNT_LINKED}" 0 "links criados"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups"
    [[ -d "${HOME}/.cfg/dir-alvo" && ! -L "${HOME}/.cfg/dir-alvo" ]] || fail "diretório do usuário alterado"
    assert_eq "$(ls -A "${HOME}/.cfg/dir-alvo")" "f" "conteúdo do diretório do usuário"
}

# REV-005 — `mv` "finge" sucesso sem mover (simula falha silenciosa): o
# `ln -T` não pode gravar dentro do diretório; erro é contado.
t_rev005_ln_nunca_grava_dentro_de_diretorio() {
    mkdir -p "${HOME}/.cfg/dir-alvo"
    printf 'dado\n' > "${HOME}/.cfg/dir-alvo/f"
    load_lib
    # shellcheck disable=SC2317  # chamada indiretamente por _run
    mv() { return 0; }   # sobrescreve o comando usado por _run
    local rc=0
    link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.cfg/dir-alvo" 2>/dev/null || rc=$?
    unset -f mv
    assert_eq "${rc}" 1 "código de retorno"
    assert_eq "${COUNT_LINKED}" 0 "links criados"
    assert_eq "${COUNT_ERRORS}" 1 "erros"
    assert_eq "$(ls -A "${HOME}/.cfg/dir-alvo")" "f" "nada gravado dentro do diretório"
}

# REV-005 — `rm` do unlink falha: erro contado, link preservado.
t_rev005_falha_rm_no_unlink() {
    skip_if_root
    mkdir -p "${HOME}/.cfg"
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.cfg/tmux.conf" >/dev/null
    chmod a-w "${HOME}/.cfg"
    local rc=0
    unlink_item "${HOME}/.cfg/tmux.conf" 2>/dev/null || rc=$?
    chmod u+w "${HOME}/.cfg"
    assert_eq "${rc}" 1 "código de retorno"
    assert_eq "${COUNT_UNLINKED}" 0 "links removidos"
    assert_eq "${COUNT_ERRORS}" 1 "erros"
    assert_link_to "${HOME}/.cfg/tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
}

# REV-006 — `..` não contorna as checagens de HOME e repositório.
t_rev006_dotdot_recusado() {
    mkdir -p "${SANDBOX}/fora"
    printf 'importante\n' > "${SANDBOX}/fora/arq"
    printf 'segredo\n' > "${SANDBOX}/fora.txt"
    load_lib
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/../fora/arq" 2>/dev/null; then fail "aceitou destino com .. fora do HOME"; fi
    if link_item "${REPO_DIR}/../fora.txt" "${HOME}/.x" 2>/dev/null; then fail "aceitou origem com .. fora do repo"; fi
    if unlink_item "${HOME}/../fora/arq" 2>/dev/null; then fail "unlink aceitou destino com .. fora do HOME"; fi
    assert_eq "${COUNT_ERRORS}" 3 "erros"
    assert_eq "$(cat "${SANDBOX}/fora/arq")" "importante" "arquivo fora do HOME intacto"
    [[ ! -e "${HOME}/.x" && ! -e "${HOME}/.dotfiles-backup" ]] || fail "algo foi criado"
    # `..` que continua dentro dos limites é aceito e normalizado.
    link_item "${REPO_DIR}/claude/../tmux/tmux.conf" "${HOME}/.config/../.tmux.conf" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
}

# REV-007 — origem com e sem barra final é a mesma: a 2ª execução não gera
# backup; o repositório inteiro (`$REPO_DIR/`) é recusado.
t_rev007_barra_final() {
    (load_lib; for s in "${REPO_DIR}"/claude/skills/*/; do link_item "${s}" "${HOME}/.claude/skills/$(basename "${s}")" >/dev/null; done)
    assert_link_to "${HOME}/.claude/skills/demo" "$(cd -P "${FAKE_REPO}" && pwd)/claude/skills/demo"
    load_lib
    link_item "${REPO_DIR}/claude/skills/demo" "${HOME}/.claude/skills/demo/" >/dev/null
    assert_eq "${COUNT_OK}" 1 "já corretos"
    assert_eq "${COUNT_BACKED_UP}" 0 "backups"
    if link_item "${REPO_DIR}/" "${HOME}/.repo-inteiro" 2>/dev/null; then fail "aceitou o repositório inteiro como origem"; fi
    if link_item "${REPO_DIR}/." "${HOME}/.repo-inteiro" 2>/dev/null; then fail "aceitou REPO_DIR/. como origem"; fi
    # unlink com barra final remove o link, não o conteúdo do repo
    unlink_item "${HOME}/.claude/skills/demo/" >/dev/null
    [[ ! -L "${HOME}/.claude/skills/demo" ]] || fail "unlink com barra final não removeu o link"
    [[ -f "${REPO_DIR}/claude/skills/demo/SKILL.md" ]] || fail "conteúdo do repo afetado"
}

# REV-008 — HOME com barra final funciona; backup preserva o caminho relativo.
t_rev008_home_barra_final() {
    printf 'original\n' > "${HOME}/.tmux.conf"
    export HOME="${HOME}/"
    load_lib
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}.tmux.conf" >/dev/null
    assert_link_to "${HOME%/}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
    assert_eq "$(cat "${BACKUP_DIR}/.tmux.conf")" "original" "backup no caminho relativo"
    assert_eq "${COUNT_ERRORS}" 0 "erros"
}

# REV-009 — repositório dentro do HOME (layout desta máquina): destino igual
# à raiz do repo ou a um diretório acima dela é recusado; nada é movido.
# Um symlink que aponta para o repo pode ser substituído (só o link vai
# para o backup).
t_rev009_destino_contem_repo() {
    mkdir -p "${HOME}/projects/outro"
    printf 'meu\n' > "${HOME}/projects/outro/f"
    cp -r "${FAKE_REPO}" "${HOME}/projects/linux-config"
    local repo_no_home="${HOME}/projects/linux-config"
    unset _DOTFILES_COMMON_LOADED REPO_DIR BACKUP_DIR
    # shellcheck source=SCRIPTDIR/../lib/common.sh
    source "${repo_no_home}/lib/common.sh"
    local before; before="$(snapshot "${HOME}")"
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/projects/linux-config" 2>/dev/null; then fail "aceitou destino = raiz do repo"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/projects" 2>/dev/null; then fail "aceitou destino acima do repo"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/projects/" 2>/dev/null; then fail "aceitou destino acima do repo (barra final)"; fi
    if link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/projects/outro/../linux-config" 2>/dev/null; then fail "aceitou raiz do repo via .."; fi
    assert_eq "${COUNT_ERRORS}" 4 "erros"
    assert_eq "$(snapshot "${HOME}")" "${before}" "HOME inalterado"
    # caminho para o repo via symlink no HOME: o destino é o link
    ln -s "${repo_no_home}" "${HOME}/atalho-repo"
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/atalho-repo" >/dev/null
    assert_link_to "${HOME}/atalho-repo" "${REPO_DIR}/tmux/tmux.conf"
    assert_link_to "${BACKUP_DIR}/atalho-repo" "${repo_no_home}"
    [[ -d "${repo_no_home}" && ! -L "${repo_no_home}" ]] || fail "repositório alterado"
    # um link comum continua funcionando com o repo dentro do HOME
    link_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf" >/dev/null
    assert_link_to "${HOME}/.tmux.conf" "${REPO_DIR}/tmux/tmux.conf"
}

# ----------------------------------------------------------------------
# --check (STEP-010): check_item / check_orphans / content_matches
# ----------------------------------------------------------------------

# check_state <origem> <destino> <estado esperado>: executa o check_item
# (no shell atual, para preservar os contadores) e confirma que só o estado
# esperado foi contado e que ele aparece na saída com o caminho do destino.
check_state() {
    local st
    for st in "${!CHECK_COUNT[@]}"; do CHECK_COUNT[$st]=0; done
    check_item "$1" "$2" >"${SANDBOX}/ck" 2>&1 || true
    assert_eq "${CHECK_COUNT[$3]}" 1 "estado $3 para $2"
    assert_eq "$(check_problem_count)" "$([[ "$3" == OK ]] && echo 0 || echo 1)" "total de problemas para $2"
    grep -qF -- "$3" "${SANDBOX}/ck" || fail "estado $3 ausente da saída: $(cat "${SANDBOX}/ck")"
}

t020_check_estados_de_arquivo() {
    load_lib
    local src="${REPO_DIR}/tmux/tmux.conf" d="${HOME}/d"
    mkdir -p "${d}"
    ln -s "${src}" "${d}/ok"
    check_state "${src}" "${d}/ok" OK
    check_state "${src}" "${d}/nao-existe" AUSENTE
    printf 'outro\n' > "${SANDBOX}/outro"; ln -s "${SANDBOX}/outro" "${d}/outro"
    check_state "${src}" "${d}/outro" LINK_OUTRO
    ln -s "${SANDBOX}/some" "${d}/quebrado"
    check_state "${src}" "${d}/quebrado" QUEBRADO
    cp "${src}" "${d}/igual"
    check_state "${src}" "${d}/igual" ARQUIVO_IGUAL
    { cat "${src}"; printf '# local\n'; } > "${d}/diferente"
    check_state "${src}" "${d}/diferente" ARQUIVO_DIFERENTE
}

t020b_check_estados_de_diretorio() {
    load_lib
    local src="${REPO_DIR}/claude/skills/demo" d="${HOME}/sk"
    mkdir -p "${d}"
    cp -r "${src}" "${d}/igual"
    printf 'backup do editor\n' > "${d}/igual/SKILL.md~"      # *~ é ignorado
    check_state "${src}" "${d}/igual" ARQUIVO_IGUAL
    cp -r "${src}" "${d}/diferente"
    printf 'mudança\n' >> "${d}/diferente/SKILL.md"
    check_state "${src}" "${d}/diferente" ARQUIVO_DIFERENTE
    cp -r "${src}" "${d}/extra"
    printf 'novo\n' > "${d}/extra/outro.md"                    # arquivo a mais (sem ~)
    check_state "${src}" "${d}/extra" ARQUIVO_DIFERENTE
    printf 'x\n' > "${d}/arquivo"                              # tipo diferente (arquivo x diretório)
    check_state "${src}" "${d}/arquivo" ARQUIVO_DIFERENTE
}

t020c_check_erros() {
    load_lib
    local st
    for st in "${!CHECK_COUNT[@]}"; do CHECK_COUNT[$st]=0; done
    COUNT_ERRORS=0
    check_item "${REPO_DIR}/tmux/nao-existe" "${HOME}/x" >/dev/null 2>&1 && fail "origem inexistente aceita"
    check_item "${SANDBOX}/fora" "${HOME}/x" >/dev/null 2>&1 && fail "origem fora do repo aceita"
    check_item "${REPO_DIR}/tmux/tmux.conf" "${SANDBOX}/fora-do-home" >/dev/null 2>&1 && fail "destino fora do HOME aceito"
    check_item relativo "${HOME}/x" >/dev/null 2>&1 && fail "caminho relativo aceito"
    ln -s "${REPO_DIR}/tmux" "${HOME}/dirlink"                  # diretório pai aponta para dentro do repo
    check_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/dirlink/x" >/dev/null 2>&1 && fail "pai dentro do repo aceito"
    # REV-029: ancestral que é arquivo comum, ou link quebrado, impede a criação do destino
    printf 'x\n' > "${HOME}/arquivo-no-caminho"
    check_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/arquivo-no-caminho/sub/x" >/dev/null 2>&1 && fail "ancestral arquivo aceito"
    ln -s "${SANDBOX}/inexistente" "${HOME}/link-quebrado"
    check_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/link-quebrado/x" >/dev/null 2>&1 && fail "ancestral link quebrado aceito"
    # ancestral ausente mas criável continua AUSENTE (não é erro)
    check_item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/a/b/c/x" >/dev/null 2>&1 || fail "ancestral criável virou erro"
    assert_eq "${CHECK_COUNT[AUSENTE]}" 1 "ancestral criável é AUSENTE"
    assert_eq "${CHECK_COUNT[ERRO]}" 7 "erros contados"
    assert_eq "${COUNT_ERRORS}" 7 "COUNT_ERRORS"
}

t020d_check_orfaos() {
    load_lib
    local d="${HOME}/skills" st
    mkdir -p "${d}"
    ln -s "${REPO_DIR}/claude/skills/removida" "${d}/orfao"      # alvo no repo, inexistente
    ln -s "${SANDBOX}/inexistente" "${d}/quebrado-de-outro"       # fora do repo: não é nosso
    ln -s "relativo/inexistente" "${d}/relativo"                  # alvo relativo: ignorado
    ln -s "${REPO_DIR}/claude/skills/demo" "${d}/valido"          # link bom
    for st in "${!CHECK_COUNT[@]}"; do CHECK_COUNT[$st]=0; done
    check_orphans "${d}" >"${SANDBOX}/ck" 2>&1
    assert_eq "${CHECK_COUNT[ORFAO]}" 1 "órfãos"
    grep -qF "${d}/orfao" "${SANDBOX}/ck" || fail "órfão não reportado: $(cat "${SANDBOX}/ck")"
    [[ -L "${d}/orfao" ]] || fail "check_orphans removeu o link (deve ser somente leitura)"
    # o prune continua usando o mesmo critério
    prune_orphans "${d}" >/dev/null
    [[ ! -L "${d}/orfao" && -L "${d}/quebrado-de-outro" && -L "${d}/relativo" && -L "${d}/valido" ]] || fail "prune_orphans mudou de critério"
}

t020e_check_nao_escreve_nada() {
    load_lib
    local d="${HOME}/d"
    mkdir -p "${d}"
    ln -s "${REPO_DIR}/tmux/tmux.conf" "${d}/ok"
    cp "${REPO_DIR}/tmux/tmux.conf" "${d}/igual"
    ln -s "${SANDBOX}/some" "${d}/quebrado"
    ln -s "${REPO_DIR}/claude/skills/removida" "${d}/orfao"
    local before after
    before="$(snapshot "${HOME}")"
    check_item "${REPO_DIR}/tmux/tmux.conf" "${d}/ok" >/dev/null 2>&1 || true
    check_item "${REPO_DIR}/tmux/tmux.conf" "${d}/igual" >/dev/null 2>&1 || true
    check_item "${REPO_DIR}/tmux/tmux.conf" "${d}/quebrado" >/dev/null 2>&1 || true
    check_item "${REPO_DIR}/tmux/tmux.conf" "${d}/novo" >/dev/null 2>&1 || true
    check_orphans "${d}" >/dev/null 2>&1 || true
    after="$(snapshot "${HOME}")"
    assert_eq "${after}" "${before}" "HOME após check_item/check_orphans"
    [[ ! -e "${HOME}/.dotfiles-backup" ]] || fail "check criou o diretório de backup"
}

# ----------------------------------------------------------------------
# STEP-011: REV-030 (destino ilegível) e REV-032 (pai sem permissão)
# ----------------------------------------------------------------------

rc_of() { local rc=0; "$@" || rc=$?; echo "${rc}"; }

# check_erro <origem> <destino> <trecho da mensagem>: o check_item deve
# falhar (rc 1), contar um ERRO e nenhum outro estado, e dizer o motivo.
check_erro() {
    local st rc=0
    for st in "${!CHECK_COUNT[@]}"; do CHECK_COUNT[$st]=0; done
    check_item "$1" "$2" >"${SANDBOX}/ck" 2>&1 || rc=$?
    assert_eq "${rc}" 1 "rc do check_item para $2"
    assert_eq "${CHECK_COUNT[ERRO]}" 1 "ERRO para $2"
    assert_eq "$(check_problem_count)" 1 "só o ERRO é contado para $2"
    grep -qF -- "$3" "${SANDBOX}/ck" || fail "mensagem sem '$3': $(cat "${SANDBOX}/ck")"
}

t023_content_compare() {
    load_lib
    local src="${REPO_DIR}/tmux/tmux.conf" d="${HOME}/d"
    mkdir -p "${d}"
    cp "${src}" "${d}/igual"
    { cat "${src}"; printf '# local\n'; } > "${d}/diferente"
    assert_eq "$(rc_of content_compare "${src}" "${d}/igual")" 0 "arquivo igual"
    assert_eq "$(rc_of content_compare "${src}" "${d}/diferente")" 1 "arquivo diferente"
    assert_eq "$(rc_of content_compare "${REPO_DIR}/claude/skills/demo" "${d}/igual")" 1 "tipos diferentes"
    assert_eq "$(rc_of content_compare "${src}" "${d}/nao-existe")" 1 "destino inexistente"
    cp -r "${REPO_DIR}/claude/skills/demo" "${d}/dir-igual"
    assert_eq "$(rc_of content_compare "${REPO_DIR}/claude/skills/demo" "${d}/dir-igual")" 0 "diretório igual"
    printf 'x\n' >> "${d}/dir-igual/SKILL.md"
    assert_eq "$(rc_of content_compare "${REPO_DIR}/claude/skills/demo" "${d}/dir-igual")" 1 "diretório diferente"
    # content_matches mantém o contrato: 0 só se igual
    content_matches "${src}" "${d}/igual" || fail "content_matches: igual"
    if content_matches "${src}" "${d}/diferente"; then fail "content_matches: diferente"; fi
}

t023b_check_destino_ilegivel() {
    skip_if_root
    load_lib
    local src="${REPO_DIR}/claude/skills/demo" d="${HOME}/sk" f="${REPO_DIR}/tmux/tmux.conf"
    mkdir -p "${d}"
    # diretório de destino sem leitura (o caso do REV-030)
    cp -r "${src}" "${d}/semleitura"; chmod_safe 000 "${d}/semleitura"
    assert_eq "$(rc_of content_compare "${src}" "${d}/semleitura")" 2 "diretório ilegível"
    if content_matches "${src}" "${d}/semleitura"; then fail "content_matches aceitou ilegível"; fi
    check_erro "${src}" "${d}/semleitura" "não foi possível ler"
    if grep -q 'diff -r' "${SANDBOX}/ck"; then fail "ilegível não deve sugerir copiar para o repo"; fi
    # subdiretório ilegível dentro de um destino legível
    cp -r "${src}" "${d}/subilegivel"; mkdir "${d}/subilegivel/x"; chmod_safe 000 "${d}/subilegivel/x"
    mkdir "${src}/x"                                             # (origem de teste, no FAKE_REPO)
    check_erro "${src}" "${d}/subilegivel" "não foi possível ler"
    rmdir "${src}/x"
    # arquivo de destino sem leitura
    cp "${f}" "${d}/arq"; chmod_safe 000 "${d}/arq"
    assert_eq "$(rc_of content_compare "${f}" "${d}/arq")" 2 "arquivo ilegível"
    check_erro "${f}" "${d}/arq" "não foi possível ler"
    # controle: legível e diferente continua ARQUIVO_DIFERENTE
    { cat "${f}"; printf '# local\n'; } > "${d}/dif"
    check_state "${f}" "${d}/dif" ARQUIVO_DIFERENTE
}

t024_check_pai_sem_escrita() {
    skip_if_root
    load_lib
    local src="${REPO_DIR}/tmux/tmux.conf" p="${HOME}/p" st
    mkdir -p "${p}"
    printf 'outro\n' > "${SANDBOX}/outro"
    ln -s "${SANDBOX}/outro" "${p}/outro"
    ln -s "${SANDBOX}/some" "${p}/quebrado"
    cp "${src}" "${p}/igual"
    { cat "${src}"; printf '# local\n'; } > "${p}/diferente"
    ln -s "${src}" "${p}/ok"
    # controle: pai gravável → os estados de sempre
    check_state "${src}" "${p}/outro" LINK_OUTRO
    check_state "${src}" "${p}/quebrado" QUEBRADO
    check_state "${src}" "${p}/igual" ARQUIVO_IGUAL
    check_state "${src}" "${p}/diferente" ARQUIVO_DIFERENTE
    check_state "${src}" "${p}/novo" AUSENTE
    check_state "${src}" "${p}/a/b/novo" AUSENTE
    chmod_safe 500 "${p}"                                         # sem escrita
    for st in outro quebrado igual diferente novo a/b/novo; do
        check_erro "${src}" "${p}/${st}" "sem permissão de escrita em ${p}"
    done
    check_state "${src}" "${p}/ok" OK                              # nada a fazer: continua OK
    chmod_safe 600 "${p}"                                         # sem x (não entra no diretório)
    check_erro "${src}" "${p}/novo" "sem permissão de escrita em ${p}"
    chmod_safe 700 "${p}"
    check_state "${src}" "${p}/novo" AUSENTE
}

t024b_warn_if_not_writable() {
    skip_if_root
    load_lib
    local p="${HOME}/p"
    mkdir -p "${p}"
    COUNT_ERRORS=0; warn_if_not_writable "${p}/x" 2>/dev/null
    assert_eq "${COUNT_ERRORS}" 0 "pai gravável não avisa"
    chmod_safe 500 "${p}"
    COUNT_ERRORS=0; warn_if_not_writable "${p}/x" 2>"${SANDBOX}/w"
    assert_eq "${COUNT_ERRORS}" 1 "sem escrita avisa"
    grep -q "sem permissão de escrita em ${p}" "${SANDBOX}/w" || fail "mensagem: $(cat "${SANDBOX}/w")"
    chmod_safe 600 "${p}"                                         # com escrita e sem x: também falha
    COUNT_ERRORS=0; warn_if_not_writable "${p}/x" 2>/dev/null
    assert_eq "${COUNT_ERRORS}" 1 "sem x avisa"
    chmod_safe 700 "${p}"
    COUNT_ERRORS=0; warn_if_not_writable "${p}/sub/x" 2>/dev/null
    assert_eq "${COUNT_ERRORS}" 0 "ancestral ausente mas criável não avisa"
}

t_content_matches() {
    load_lib
    local a="${SANDBOX}/a" b="${SANDBOX}/b"
    printf 'x\n' > "${a}"; printf 'x\n' > "${b}"
    content_matches "${a}" "${b}" || fail "arquivos iguais não casam"
    printf 'y\n' > "${b}"
    if content_matches "${a}" "${b}"; then fail "arquivos diferentes casam"; fi
    mkdir -p "${a}.d" "${b}.d"; printf 'x\n' > "${a}.d/f"; printf 'x\n' > "${b}.d/f"; printf 'm\n' > "${b}.d/f~"
    content_matches "${a}.d" "${b}.d" || fail "diretórios iguais (com *~) não casam"
    if content_matches "${a}" "${b}.d"; then fail "arquivo x diretório casam"; fi
}

# ----------------------------------------------------------------------

run_test "TEST-001 link em HOME vazio"                    t001_link_em_home_vazio
run_test "TEST-002 backup de arquivo, diretório e link"   t002_backup_de_conflitos
run_test "TEST-003 idempotência"                          t003_idempotencia
run_test "TEST-004 dry-run não altera o HOME"             t004_dry_run
run_test "TEST-006 unlink seletivo"                       t006_unlink_seletivo
run_test "TEST-006b unlink em dry-run"                    t006b_unlink_dry_run
run_test "TEST-013 repo em caminho arbitrário/symlink"    t013_caminho_arbitrario
run_test "TEST-013b REPO_DIR informado é normalizado"     t013b_repo_dir_informado_normalizado
run_test "validação de entrada"                           t_validacao_entrada
run_test "pai do destino dentro do repo"                  t_pai_dentro_do_repo
run_test "backup sem sobrescrita"                         t_backup_sem_sobrescrita
run_test "link do repo com alvo diferente"                t_link_do_repo_com_alvo_diferente
run_test "HOME inválido"                                  t_home_invalido
run_test "REV-005 mv falha, chamada com ||"               t_rev005_falha_mv_com_ou
run_test "REV-005 ln nunca grava dentro de diretório"     t_rev005_ln_nunca_grava_dentro_de_diretorio
run_test "REV-005 rm falha no unlink"                     t_rev005_falha_rm_no_unlink
run_test "REV-006 .. não contorna as checagens"           t_rev006_dotdot_recusado
run_test "REV-007 barra final na origem"                  t_rev007_barra_final
run_test "REV-008 HOME com barra final"                   t_rev008_home_barra_final
run_test "REV-009 destino que contém o repositório"       t_rev009_destino_contem_repo
run_test "TEST-020 check: estados de arquivo"             t020_check_estados_de_arquivo
run_test "TEST-020 check: estados de diretório"           t020b_check_estados_de_diretorio
run_test "TEST-020 check: erros"                          t020c_check_erros
run_test "TEST-020 check: órfãos (e prune igual)"         t020d_check_orfaos
run_test "TEST-021 check não escreve nada (lib)"          t020e_check_nao_escreve_nada
run_test "content_matches"                                t_content_matches
run_test "TEST-023 content_compare (0/1/2)"               t023_content_compare
run_test "TEST-023 check: destino ilegível → ERRO"        t023b_check_destino_ilegivel
run_test "TEST-024 check: pai sem escrita → ERRO"         t024_check_pai_sem_escrita
run_test "TEST-024 dry-run: pai sem escrita/x"            t024b_warn_if_not_writable

finish_tests
