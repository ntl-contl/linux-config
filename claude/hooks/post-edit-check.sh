#!/usr/bin/env bash
# PostToolUse(Edit|Write|MultiEdit): checagem rápida do arquivo editado.
# Erro de sintaxe volta ao Claude (exit 2); formatação é aplicada em silêncio.
f="$(jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[[ -n "$f" && -f "$f" ]] || exit 0
fail() { printf '%s\n' "$1" >&2; exit 2; }

case "$f" in
    *.php)
        command -v php >/dev/null || exit 0
        out="$(php -l "$f" 2>&1)" || fail "$out"
        root="$(git -C "$(dirname "$f")" rev-parse --show-toplevel 2>/dev/null)"
        if [[ -n "$root" && -x "$root/vendor/bin/pint" ]]; then
            (cd "$root" && timeout 20 vendor/bin/pint "$f" >/dev/null 2>&1) || true
        fi ;;
    *.sh|*.bash)
        out="$(bash -n "$f" 2>&1)" || fail "$out" ;;
    *.py)
        out="$(python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$f" 2>&1)" || fail "$out" ;;
    *.json)
        case "$f" in */.vscode/*|*/tsconfig*.json|*/jsconfig*.json|*/.eslintrc*) exit 0 ;; esac
        out="$(jq empty "$f" 2>&1)" || fail "JSON inválido em $f: $out" ;;
esac
exit 0
