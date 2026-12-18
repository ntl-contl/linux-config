#!/usr/bin/env bash
#
# tests/test_packages.sh — testes do bootstrap de pacotes (STEP-007).
#
# NUNCA instala nada de verdade: apt-get, dpkg-query, sudo, git e o
# install_plugins do TPM são substituídos por stubs no início do PATH, que
# só registram as chamadas em ${SANDBOX}/calls. A execução real fica para
# o teste em container (TEST-017, tests/container/).
#
# Uso: tests/test_packages.sh        (respeita TMPDIR)

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

PKG_SCRIPT="${REPO_ROOT}/scripts/install-packages.sh"

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}"
    STUBS="${SANDBOX}/stubs"
    mkdir -p "${STUBS}"
    CALLS="${SANDBOX}/calls"
    : > "${CALLS}"
    export CALLS
    # Pacotes "instalados" segundo o dpkg-query falso (um por linha).
    INSTALLED="${SANDBOX}/installed"
    printf 'tmux\ngit\n' > "${INSTALLED}"
    export INSTALLED
    make_stubs
    export PATH="${STUBS}:${PATH}"
}

stub() { # <nome> <corpo>
    printf '#!/usr/bin/env bash\n%s\n' "$2" > "${STUBS}/$1"
    chmod +x "${STUBS}/$1"
}

make_stubs() {
    # shellcheck disable=SC2016  # corpos expandidos quando os stubs rodam
    {
        stub apt-get    'echo "apt-get $*" >> "${CALLS}"; [[ -z "${APT_FAIL:-}" ]]'
        stub dpkg-query 'p="${*: -1}"; grep -qx -- "${p}" "${INSTALLED}" && printf "install ok installed" || exit 1'
        stub sudo       'echo "sudo $*" >> "${CALLS}"; exec "$@"'
        stub git        'echo "git $*" >> "${CALLS}"; [[ -z "${GIT_FAIL:-}" ]] || exit 1
d="${*: -1}"; mkdir -p "${d}/bin"
printf "#!/usr/bin/env bash\necho install_plugins >> \"\${CALLS}\"\n[[ -L \"\${HOME}/.tmux.conf\" ]] || echo \"install_plugins SEM_LINK\" >> \"\${CALLS}\"\n[[ -z \"\${PLUGINS_FAIL:-}\" ]]\n" > "${d}/bin/install_plugins"
chmod +x "${d}/bin/install_plugins"'
    }
}

# Lista de pacotes própria do teste.
packages_file() {
    PACKAGES_FILE="${SANDBOX}/apt.txt"
    export PACKAGES_FILE
    printf '%b' "$1" > "${PACKAGES_FILE}"
}

pkg() { # <args...>: roda o script; saída em out/err, código em RC
    RC=0
    "${PKG_SCRIPT}" "$@" >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
}
calls() { cat "${CALLS}"; }

# PATH sem apt-get/dpkg-query: links para o resto de /usr/bin e /bin.
path_without_apt() {
    local d="${SANDBOX}/noapt" f
    mkdir -p "${d}"
    for f in /usr/bin/* /bin/*; do
        case "${f##*/}" in apt-get|dpkg-query|sudo) continue ;; esac
        [[ -e "${d}/${f##*/}" ]] || ln -s "${f}" "${d}/${f##*/}"
    done
    printf '%s\n' "${d}"
}

# ----------------------------------------------------------------------
# Lista de pacotes
# ----------------------------------------------------------------------

t_lista_real_valida() {
    local names
    names="$(PACKAGES_FILE="${REPO_ROOT}/packages/apt.txt" bash -c 'source <(sed -n "/^read_packages()/,/^}/p;/^err()/p" "$1"); read_packages' _ "${PKG_SCRIPT}")"
    [[ -n "${names}" ]] || fail "lista vazia"
    local p
    for p in tmux git fzf zoxide curl shellcheck python3; do
        grep -qx "${p}" <<<"${names}" || fail "pacote ausente da lista: ${p}"
    done
}

t_parse_comentarios_e_espacos() {
    packages_file '# comentário\n\n  tmux  \ncurl # inline\n\tfzf\nlib++-dev\nultimo-sem-quebra'
    printf '' > "${INSTALLED}"
    DRY_RUN=1 pkg
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    grep -q '^\[pacotes\] pacotes ausentes: tmux curl fzf lib++-dev ultimo-sem-quebra$' "${SANDBOX}/out" \
        || fail "lista interpretada errada: $(cat "${SANDBOX}/out")"
}

t_nome_invalido_recusado() {
    local bad
    for bad in '-o=APT::Get::Assume-Yes' 'pkg;rm' 'Maiusculo' 'a b'; do
        packages_file "tmux\n${bad}\n"
        printf '' > "${INSTALLED}"
        pkg
        assert_eq "${RC}" 1 "código de saída para '${bad}'"
        grep -q 'nome de pacote inválido' "${SANDBOX}/err" || fail "'${bad}': mensagem: $(cat "${SANDBOX}/err")"
        assert_eq "$(calls)" "" "'${bad}': nenhuma chamada ao apt/sudo/git"
    done
}

t_lista_inexistente() {
    PACKAGES_FILE="${SANDBOX}/nao-existe" pkg
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'lista de pacotes não encontrada' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
}

# ----------------------------------------------------------------------
# apt
# ----------------------------------------------------------------------

# TEST-014 — dry-run lista os ausentes e não instala.
t014_dry_run_lista_ausentes() {
    packages_file 'tmux\ngit\nfzf\nzoxide\n'
    DRY_RUN=1 pkg
    assert_eq "${RC}" 0 "código de saída"
    grep -q '^\[pacotes\] pacotes ausentes: fzf zoxide$' "${SANDBOX}/out" || fail "ausentes: $(cat "${SANDBOX}/out")"
    local prefix="sudo "
    [[ "${EUID}" -ne 0 ]] || prefix=""    # como root, sem sudo
    grep -qx "\[dry-run\] ${prefix}apt-get install -y fzf zoxide" "${SANDBOX}/out" || fail "comando previsto: $(cat "${SANDBOX}/out")"
    assert_eq "$(calls)" "" "nenhuma chamada real no dry-run"
    [[ ! -e "${HOME}/.tmux" ]] || fail "dry-run criou ~/.tmux"
}

t_instala_so_ausentes() {
    packages_file 'tmux\ngit\nfzf\nzoxide\n'
    pkg
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    local expected="sudo apt-get update
apt-get update
sudo apt-get install -y fzf zoxide
apt-get install -y fzf zoxide"
    [[ "${EUID}" -eq 0 ]] && expected="apt-get update
apt-get install -y fzf zoxide"
    assert_eq "$(grep -v '^git ' "${CALLS}")" "${expected}" "chamadas ao apt"
}

t_tudo_instalado_nao_chama_apt() {
    packages_file 'tmux\ngit\n'
    pkg
    assert_eq "${RC}" 0 "código de saída"
    if grep -q 'apt-get' "${CALLS}"; then fail "apt chamado sem necessidade: $(calls)"; fi
    grep -q 'todos os pacotes já estão instalados' "${SANDBOX}/out" || fail "mensagem"
}

t_falha_do_apt() {
    packages_file 'fzf\n'
    APT_FAIL=1 pkg
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'apt-get update falhou' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
    if grep -q '^git ' "${CALLS}"; then fail "TPM clonado apesar da falha do apt"; fi
}

t_sem_apt_get() {
    local noapt
    noapt="$(path_without_apt)"
    RC=0; PATH="${noapt}" "${PKG_SCRIPT}" >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'só Debian/Ubuntu/Mint' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
    grep -q 'Instale manualmente: tmux git' "${SANDBOX}/err" || fail "lista manual: $(cat "${SANDBOX}/err")"
}

# ----------------------------------------------------------------------
# TPM
# ----------------------------------------------------------------------

t_clona_tpm_ausente() {
    packages_file 'tmux\n'
    TPM_REPO="https://exemplo.invalido/tpm" pkg
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    assert_eq "$(grep '^git ' "${CALLS}")" "git clone --depth 1 -- https://exemplo.invalido/tpm ${HOME}/.tmux/plugins/tpm" "clone do TPM"
    [[ -x "${HOME}/.tmux/plugins/tpm/bin/install_plugins" ]] || fail "TPM não criado"
}

t_tpm_presente_nao_clona() {
    packages_file 'tmux\n'
    mkdir -p "${HOME}/.tmux/plugins/tpm"
    pkg
    assert_eq "${RC}" 0 "código de saída"
    if grep -q '^git ' "${CALLS}"; then fail "TPM clonado de novo"; fi
}

t_falha_do_clone() {
    packages_file 'tmux\n'
    GIT_FAIL=1 pkg
    assert_eq "${RC}" 1 "código de saída"
    grep -q 'falha ao clonar o TPM' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
}

# ----------------------------------------------------------------------
# --plugins
# ----------------------------------------------------------------------

t_plugins_sem_tmux_conf() {
    pkg --plugins
    assert_eq "${RC}" 1 "código de saída"
    grep -q '.tmux.conf não encontrado' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
}

t_plugins_executa_tpm() {
    packages_file 'tmux\n'
    pkg                                     # clona o TPM falso
    ln -s "${REPO_ROOT}/tmux/tmux.conf" "${HOME}/.tmux.conf"
    : > "${CALLS}"
    DRY_RUN=1 pkg --plugins
    assert_eq "$(calls)" "" "dry-run não executa o TPM"
    grep -q "^\[dry-run\] ${HOME}/.tmux/plugins/tpm/bin/install_plugins$" "${SANDBOX}/out" || fail "dry-run: $(cat "${SANDBOX}/out")"
    pkg --plugins
    assert_eq "${RC}" 0 "código de saída"
    assert_eq "$(calls)" "install_plugins" "TPM executado"
}

t_argumento_invalido() {
    pkg --x
    assert_eq "${RC}" 2 "código de saída"
}

# ----------------------------------------------------------------------
# install.sh --packages (integração, com os mesmos stubs)
# ----------------------------------------------------------------------

# O install.sh usa sempre packages/apt.txt (REV-021). Para não depender do
# conteúdo da lista, o dpkg-query falso considera todos ausentes.
inst() {
    : > "${INSTALLED}"
    RC=0; (cd "${SANDBOX}" && "${REPO_ROOT}/install.sh" "$@") >"${SANDBOX}/out" 2>"${SANDBOX}/err" || RC=$?
}

t_install_packages_fluxo_completo() {
    inst --packages --only tmux
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    assert_link_to "${HOME}/.tmux.conf" "${REPO_ROOT}/tmux/tmux.conf"
    grep -q '^apt-get install -y [a-z]' "${CALLS}" || fail "apt não chamado: $(calls)"
    grep -q '^git clone' "${CALLS}" || fail "TPM não clonado: $(calls)"
    assert_eq "$(grep -c '^install_plugins' "${CALLS}")" 1 "plugins instalados uma vez"
    if grep -q 'SEM_LINK' "${CALLS}"; then fail "plugins instalados antes do link do tmux.conf"; fi
    # ordem: apt → git → install_plugins
    assert_eq "$(grep -oE '^(apt-get install|git clone|install_plugins)' "${CALLS}" | paste -sd' ')" \
        "apt-get install git clone install_plugins" "ordem das fases"
}

t_install_packages_dry_run() {
    inst --packages --dry-run
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    assert_eq "$(calls)" "" "nenhuma chamada real"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "dry-run alterou o HOME: $(ls -A "${HOME}")"
    grep -q 'pacotes ausentes: [a-z]' "${SANDBOX}/out" || fail "ausentes não listados"
    grep -q 'os plugins seriam instalados' "${SANDBOX}/out" || fail "fase de plugins não descrita: $(cat "${SANDBOX}/out")"
}

t_install_packages_sem_tmux_pula_plugins() {
    inst --packages --only bash
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    if grep -q '^install_plugins' "${CALLS}"; then fail "plugins instalados sem o módulo tmux"; fi
    grep -q 'módulo tmux não selecionado' "${SANDBOX}/out" || fail "mensagem"
}

t_install_packages_falha_plugins() {
    PLUGINS_FAIL=1 inst --packages --only tmux
    assert_eq "${RC}" 1 "código de saída"
    assert_link_to "${HOME}/.tmux.conf" "${REPO_ROOT}/tmux/tmux.conf"
    grep -q 'falha na instalação dos plugins do tmux (os links foram criados)' "${SANDBOX}/err" || fail "mensagem: $(cat "${SANDBOX}/err")"
}

t_install_packages_falha_apt_nao_cria_links() {
    APT_FAIL=1 inst --packages
    assert_eq "${RC}" 1 "código de saída"
    [[ -z "$(ls -A "${HOME}")" ]] || fail "links criados apesar da falha: $(ls -A "${HOME}")"
}

t_install_packages_ignora_variaveis_herdadas() {
    # REV-021: PACKAGES_FILE/TPM_REPO do shell não chegam ao script.
    printf 'pacote-de-outra-ferramenta\n' > "${SANDBOX}/outra.txt"
    PACKAGES_FILE="${SANDBOX}/outra.txt" TPM_REPO="https://exemplo.invalido/x" inst --packages --dry-run
    assert_eq "${RC}" 0 "código de saída ($(cat "${SANDBOX}/err"))"
    if grep -q 'pacote-de-outra-ferramenta' "${SANDBOX}/out"; then fail "usou PACKAGES_FILE herdado"; fi
    if grep -q 'exemplo.invalido' "${SANDBOX}/out"; then fail "usou TPM_REPO herdado"; fi
    grep -q 'git clone --depth 1 -- https://github.com/tmux-plugins/tpm ' "${SANDBOX}/out" || fail "URL padrão do TPM: $(cat "${SANDBOX}/out")"
}

t_install_packages_erro_nos_links_pula_plugins() {
    # REV-022: com erro nos links, os plugins não são instalados.
    printf 'arquivo, não diretório\n' > "${HOME}/.claude-terminal"
    inst --packages --only tmux --only bash --only claude default terminal
    assert_eq "${RC}" 1 "código de saída"
    grep -q '^git clone' "${CALLS}" || fail "fase 1 não rodou: $(calls)"
    if grep -q '^install_plugins' "${CALLS}"; then fail "plugins instalados apesar dos erros nos links"; fi
    grep -q 'plugins do tmux não instalados: houve erros nos links' "${SANDBOX}/out" "${SANDBOX}/err" || fail "aviso ausente"
}

# ----------------------------------------------------------------------

run_test "lista real contém os pacotes planejados"       t_lista_real_valida
run_test "parse: comentários, espaços, última linha"     t_parse_comentarios_e_espacos
run_test "nome de pacote inválido recusado"              t_nome_invalido_recusado
run_test "lista inexistente"                             t_lista_inexistente
run_test "TEST-014 dry-run lista ausentes"               t014_dry_run_lista_ausentes
run_test "instala só os ausentes"                        t_instala_so_ausentes
run_test "tudo instalado: apt não é chamado"             t_tudo_instalado_nao_chama_apt
run_test "falha do apt"                                  t_falha_do_apt
run_test "sem apt-get (não Debian)"                      t_sem_apt_get
run_test "TPM ausente é clonado"                         t_clona_tpm_ausente
run_test "TPM presente não é clonado"                    t_tpm_presente_nao_clona
run_test "falha do clone do TPM"                         t_falha_do_clone
run_test "--plugins sem ~/.tmux.conf"                    t_plugins_sem_tmux_conf
run_test "--plugins executa o TPM"                       t_plugins_executa_tpm
run_test "argumento inválido"                            t_argumento_invalido
run_test "install.sh --packages: fluxo completo"         t_install_packages_fluxo_completo
run_test "install.sh --packages --dry-run"               t_install_packages_dry_run
run_test "install.sh ignora PACKAGES_FILE/TPM_REPO"      t_install_packages_ignora_variaveis_herdadas
run_test "install.sh: erro nos links pula plugins"     t_install_packages_erro_nos_links_pula_plugins
run_test "install.sh --packages sem tmux"                t_install_packages_sem_tmux_pula_plugins
run_test "install.sh --packages: falha dos plugins"      t_install_packages_falha_plugins
run_test "install.sh --packages: falha do apt"           t_install_packages_falha_apt_nao_cria_links

finish_tests
