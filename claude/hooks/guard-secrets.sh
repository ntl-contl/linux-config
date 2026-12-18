#!/usr/bin/env bash
# PreToolUse(Edit|Write|MultiEdit): impede gravar valor de segredo ou arquivo
# de credencial. Sai com 2 e explica no stderr. Nunca imprime o valor achado.
input="$(cat)"
command -v jq >/dev/null || { echo "Aviso: jq ausente; guard-secrets não está protegendo esta edição." >&2; exit 0; }
f="$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input" 2>/dev/null)"
body="$(jq -r '[.tool_input.content, .tool_input.new_string, .tool_input.new_source, (.tool_input.edits[]?.new_string)] | map(select(. != null)) | join("\n")' <<<"$input" 2>/dev/null)"

block() { printf 'Bloqueado: %s\n' "$1" >&2; exit 2; }

for target in "$f" "$(readlink -f -- "$f" 2>/dev/null)"; do
    base="${target##*/}"
    case "$base" in
        .env.example|.env.sample|.env.dist|.env.template) ;;
        .env|.env.*|*.env|.credentials.json|.npmrc|.netrc|.pgpass|id_rsa|id_ed25519|*.pem|*.key|*.p12|*.pfx)
            block "$base é arquivo de credencial; não grave por aqui. Edite à mão ou use um exemplo (.env.example)." ;;
    esac
done

PATTERNS=(
    'sk-ant-[A-Za-z0-9_-]{20,}'
    '"(accessToken|refreshToken)"[[:space:]]*:[[:space:]]*"[^"]{16,}"'
    '-----BEGIN [A-Z ]*PRIVATE KEY-----'
    'gh[pousr]_[A-Za-z0-9]{36,}'
    'github_pat_[A-Za-z0-9_]{40,}'
    'AKIA[0-9A-Z]{16}'
    'xox[baprs]-[A-Za-z0-9-]{20,}'
)
for p in "${PATTERNS[@]}"; do
    if grep -qE -- "$p" <<<"$body"; then
        block "o conteúdo parece conter um segredo (padrão ${p%%[*}...). Use variável de ambiente ou arquivo ignorado pelo git."
    fi
done
exit 0
