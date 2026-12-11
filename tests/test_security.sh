#!/usr/bin/env bash
#
# tests/test_security.sh — TEST-012 (nada sensível versionado) e
# exceções do .gitignore em claude/ (REV-004).
#
# Considera "versionável" tudo o que o git rastreia ou rastrearia num
# `git add -A` (git ls-files -co --exclude-standard): o teste vale antes
# e depois do primeiro commit. Os padrões de segredo casam com VALORES
# reais, não com a menção ao nome (N-1): a documentação pode citar
# `sk-ant-` ou `accessToken` sem disparar o teste.
#
# Uso: tests/test_security.sh        (respeita TMPDIR)

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}"
}

require_git_repo() { # <dir>
    command -v git >/dev/null || skip "git não instalado"
    git -C "$1" rev-parse --is-inside-work-tree >/dev/null 2>&1 || skip "$1 não é um repositório git"
}

# Arquivos versionáveis de <dir>, um por linha (caminhos relativos).
versionable_files() {
    git -C "$1" ls-files -co --exclude-standard
}

# Nomes que nunca podem ser versionados (credenciais e estado do Claude Code).
# Arquivos: em qualquer nível. Pastas de estado do Claude Code: só onde ele
# as cria, na raiz de claude/ ou de um perfil (REV-025); uma skill pode ter
# uma subpasta legítima chamada projects/.
FORBIDDEN_NAMES='(^|/)(\.credentials\.json|\.claude\.json[^/]*|history\.jsonl|settings\.local\.json|remote-settings\.json|[^/]*\.key|\.env|[^/]*~)$|^claude/(profiles/[^/]+/)?(sessions|projects|shell-snapshots|todos|statsig|telemetry)/'

# Padrões de valor de segredo (ERE). Exigem o valor, não só o nome.
SECRET_PATTERNS=(
    'sk-ant-[A-Za-z0-9_-]{20,}'                         # chave/token da Anthropic
    '"(accessToken|refreshToken)"[[:space:]]*:[[:space:]]*"[^"]{16,}"'
    '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    'gh[pousr]_[A-Za-z0-9]{36,}'                        # token do GitHub
    'github_pat_[A-Za-z0-9_]{40,}'
    'AKIA[0-9A-Z]{16}'                                  # chave de acesso AWS
)

# scan_names <dir>: imprime os arquivos versionáveis com nome proibido.
scan_names() {
    versionable_files "$1" | grep -E -- "${FORBIDDEN_NAMES}" || true
}

# scan_secrets <dir>: imprime "arquivo:linha" de cada valor de segredo.
scan_secrets() {
    local dir="$1" args=() p
    for p in "${SECRET_PATTERNS[@]}"; do args+=(-e "${p}"); done
    (cd "${dir}" && versionable_files . | tr '\n' '\0' \
        | xargs -0 -r grep -I -n -o -E "${args[@]}" -- 2>/dev/null \
        | cut -d: -f1,2) || true
}

# Repositório de teste com um arquivo "limpo".
fixture_repo() {
    FIX="${SANDBOX}/repo"
    mkdir -p "${FIX}"
    git -C "${FIX}" init -q
    cp "${REPO_ROOT}/.gitignore" "${FIX}/.gitignore"
    printf 'nada aqui\n' > "${FIX}/limpo.txt"
}

# ----------------------------------------------------------------------

t012_nomes_proibidos_fora() {
    require_git_repo "${REPO_ROOT}"
    local found
    found="$(scan_names "${REPO_ROOT}")"
    assert_eq "${found}" "" "arquivos sensíveis versionáveis"
}

t012_sem_valores_de_segredo() {
    require_git_repo "${REPO_ROOT}"
    local found
    found="$(scan_secrets "${REPO_ROOT}")"
    assert_eq "${found}" "" "valores de segredo nos arquivos versionáveis"
}

t012b_varredura_detecta_segredos() {
    # O scanner precisa encontrar segredos plantados; os valores são
    # montados em tempo de execução para não existirem neste arquivo.
    require_git_repo "${REPO_ROOT}"
    fixture_repo
    local a k
    a="$(printf 'a%.0s' {1..30})"
    k="$(printf 'K%.0s' {1..16})"
    printf 'export TOKEN=sk-ant-%s\n' "${a}" > "${FIX}/env.sh"
    printf '{"accessToken": "%s"}\n' "${a}" > "${FIX}/cfg.json"
    printf -- '-----BEGIN OPENSSH %s KEY-----\n' PRIVATE > "${FIX}/id"
    printf 'ghp_%s%s\n' "${a}" "${a}" > "${FIX}/gh.txt"
    printf 'AKIA%s\n' "${k}" > "${FIX}/aws.txt"
    assert_eq "$(scan_secrets "${FIX}" | cut -d: -f1 | LC_ALL=C sort | paste -sd' ')" \
        "aws.txt cfg.json env.sh gh.txt id" "arquivos detectados"
    # menções sem valor não disparam (N-1)
    printf 'Procure por sk-ant- e "accessToken" nos arquivos.\n' > "${FIX}/env.sh"
    printf '{"accessToken": ""}\n' > "${FIX}/cfg.json"
    rm -- "${FIX}/id" "${FIX}/gh.txt" "${FIX}/aws.txt"
    assert_eq "$(scan_secrets "${FIX}")" "" "menções sem valor"
}

t012c_varredura_detecta_nomes() {
    require_git_repo "${REPO_ROOT}"
    fixture_repo
    # O scanner é a segunda barreira, caso o .gitignore falhe.
    : > "${FIX}/history.jsonl.txt"   # nome parecido, mas permitido
    mkdir -p "${FIX}/x"
    : > "${FIX}/x/history.jsonl"
    : > "${FIX}/x/notas.md~"
    # o .gitignore já os ignora; para testar o scanner, desligue-o
    mkdir -p "${FIX}/claude/sessions" "${FIX}/claude/profiles/p/projects" "${FIX}/claude/skills/s/projects"
    : > "${FIX}/claude/sessions/a.jsonl"
    : > "${FIX}/claude/profiles/p/projects/b.jsonl"
    : > "${FIX}/claude/skills/s/projects/exemplo.md"   # subpasta legítima de skill
    rm -- "${FIX}/.gitignore"
    assert_eq "$(scan_names "${FIX}" | LC_ALL=C sort | paste -sd' ')" \
        "claude/profiles/p/projects/b.jsonl claude/sessions/a.jsonl x/history.jsonl x/notas.md~" "nomes proibidos detectados"
}

# REV-004: a lista de permissão de claude/ (ADR-005) e as regras globais.
t_gitignore_excecoes_claude() {
    require_git_repo "${REPO_ROOT}"
    local path ignored=() allowed=()
    ignored=(
        claude/sessions/s.jsonl claude/projects/p/x.jsonl claude/plugins/known_marketplaces.json
        claude/settings.json claude/statsig/x claude/novo-estado-futuro.json
        claude/.credentials.json claude/.claude.json claude/history.jsonl
        claude/profiles/default/.credentials.json claude/profiles/default/settings.local.json
        claude/profiles/terminal/history.jsonl claude/profiles/terminal/projects/x
        claude/skills/synced/sk/SKILL.md claude/skills/.trash/old/f
        claude/skills/dev-code/SKILL.md~ bash/devenv.local .env x/.credentials.json
        .dotfiles-backup/20260101-000000-1/.bashrc chave.key
    )
    allowed=(
        claude/CLAUDE.md claude/agents/novo.md claude/skills/nova/SKILL.md
        claude/skills/nova/references/ref.md
        claude/profiles/default/settings.json claude/profiles/terminal/settings.json
        claude/profiles/novo/settings.json
        tmux/tmux.conf bash/bashrc bash/devenv install.sh
    )
    for path in "${ignored[@]}"; do
        git -C "${REPO_ROOT}" check-ignore --no-index -q -- "${path}" || fail "deveria ser ignorado: ${path}"
    done
    for path in "${allowed[@]}"; do
        if git -C "${REPO_ROOT}" check-ignore --no-index -q -- "${path}"; then
            fail "não deveria ser ignorado: ${path}"
        fi
    done
}

# ----------------------------------------------------------------------

run_test "TEST-012 nenhum nome sensível versionável"     t012_nomes_proibidos_fora
run_test "TEST-012 nenhum valor de segredo"              t012_sem_valores_de_segredo
run_test "TEST-012b varredura detecta segredos"          t012b_varredura_detecta_segredos
run_test "TEST-012c varredura detecta nomes"             t012c_varredura_detecta_nomes
run_test ".gitignore: exceções de claude/ (REV-004)"     t_gitignore_excecoes_claude

finish_tests
