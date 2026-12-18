#!/usr/bin/env bash
# PreToolUse(Bash): bloqueia operações git que reescrevem histórico publicado
# ou descartam trabalho. Sai com 2 (bloqueio) e explica no stderr.
cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null)"
[[ "$cmd" == *git* ]] || exit 0

block() { printf 'Bloqueado: %s\n' "$1" >&2; exit 2; }

# Segmentos separados por ; && || | para avaliar cada git isoladamente.
while IFS= read -r seg; do
    [[ "$seg" =~ (^|[[:space:]])git[[:space:]] ]] || continue
    if [[ "$seg" =~ push ]] && [[ "$seg" =~ (--force([[:space:]]|$)|[[:space:]]-f([[:space:]]|$)|--force-with-lease|[[:space:]]\+[^[:space:]]) ]]; then
        block "git push forçado. Use commit novo; force push só com pedido explícito do usuário."
    fi
    [[ "$seg" =~ reset[[:space:]].*--hard ]] && block "git reset --hard descarta alterações não commitadas."
    [[ "$seg" =~ git[[:space:]]+clean[[:space:]].*-[a-z]*f ]] && block "git clean -f apaga arquivos não rastreados."
    [[ "$seg" =~ checkout[[:space:]]+(--[[:space:]]+)?\.($|[[:space:]]) || "$seg" =~ restore[[:space:]]+(--[[:space:]]+)?\.($|[[:space:]]) ]] && block "descartaria todas as alterações do diretório."
    if [[ "$seg" =~ (commit[[:space:]].*--amend|[[:space:]]rebase[[:space:]]|filter-branch|reset[[:space:]]) ]]; then
        branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)"
        if upstream="$(git rev-parse --abbrev-ref '@{u}' 2>/dev/null)"; then
            ahead="$(git rev-list --count "$upstream..HEAD" 2>/dev/null || echo 0)"
            behind="$(git rev-list --count "HEAD..$upstream" 2>/dev/null || echo 0)"
            # Reescrever é seguro só se tudo que seria reescrito ainda é local.
            if [[ "$seg" =~ --amend ]] && [[ "$ahead" -eq 0 ]]; then
                block "o commit HEAD já está em $upstream; amend reescreveria histórico publicado. Faça um commit novo."
            fi
            if [[ ! "$seg" =~ --amend ]] && [[ "$behind" -eq 0 && "$ahead" -eq 0 ]]; then
                block "$branch está sincronizada com $upstream; rebase/reset reescreveria histórico publicado."
            fi
        fi
    fi
done < <(sed -E 's/(&&|\|\||;|\|)/\n/g' <<<"$cmd")
exit 0
