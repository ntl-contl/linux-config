#!/usr/bin/env bash
# PreToolUse(Bash): bloqueia operações git que reescrevem histórico publicado
# ou descartam trabalho. Sai com 2 (bloqueio) e explica no stderr.
# Barreira parcial, não de segurança: não vê git dentro de `bash -c`, `$(...)` entre aspas
# duplas nem alias; a segunda camada é `permissions.deny` no settings.json (push --force/-f,
# reset --hard, clean -f, branch -D), que também só casa o texto literal do comando.
cmd="$(jq -r '.tool_input.command // empty' 2>/dev/null)"
[[ "$cmd" == *git* ]] || exit 0
cmd="${cmd//\\$'\n'/ }"

block() { printf 'Bloqueado: %s\n' "$1" >&2; exit 2; }

# Alvo de histórico publicado: só bloqueia se tudo que seria reescrito já está no upstream.
published() {
    local amend="$1" upstream ahead behind
    upstream="$(git rev-parse --abbrev-ref '@{u}' 2>/dev/null)" || return 1
    ahead="$(git rev-list --count "$upstream..HEAD" 2>/dev/null || echo 0)"
    behind="$(git rev-list --count "HEAD..$upstream" 2>/dev/null || echo 0)"
    if [[ "$amend" == 1 ]]; then
        [[ "$ahead" -eq 0 ]] && block "o commit HEAD já está em $upstream; amend reescreveria histórico publicado. Faça um commit novo."
    elif [[ "$behind" -eq 0 && "$ahead" -eq 0 ]]; then
        block "a branch está sincronizada com $upstream; rebase/reset reescreveria histórico publicado."
    fi
    return 0
}

# Segmenta o comando inteiro (multilinha) em subcomandos: aspas fechadas viram "" (mensagens
# de commit), exceto token único iniciado por - + : (ex.: "--force"); corpo de heredoc é
# descartado; ; & | ( ) crase e quebra de linha separam. Aspa sem par: refaz sem esvaziar.
AWK_SEGMENTS="$(cat <<'AWK'
BEGIN { RS = "\001" }
{
    s = $0; n = length(s); cur = ""; i = 1; pend = ""
    while (i <= n) {
        c = substr(s, i, 1)
        if (c == "\\") { cur = cur substr(s, i, 2); i += 2; continue }
        if (c == "'" || c == "\"") {
            j = i + 1
            while (j <= n) {
                d = substr(s, j, 1)
                if (c == "\"" && d == "\\") { j += 2; continue }
                if (d == c) break
                j++
            }
            if (j > n) { bad = 1; cur = cur c; i++; continue }
            body = substr(s, i + 1, j - i - 1)
            if (cons || body ~ /^[-+:][^ \t\n]*$/) cur = cur body; else cur = cur c c
            i = j + 1; continue
        }
        if (c == "<" && substr(s, i, 3) != "<<<" && match(substr(s, i), /^<<-?[ \t]*["']?[A-Za-z0-9_]+/)) {
            w = substr(s, i, RLENGTH); gsub(/^<<-?[ \t]*["']?/, "", w); pend = w
            cur = cur "<<"; i += 2; continue
        }
        if (c == "\n" && pend != "") {
            print cur; cur = ""; i++
            while (i <= n) {
                e = index(substr(s, i), "\n"); line = (e ? substr(s, i, e - 1) : substr(s, i))
                i += (e ? e : n - i + 1); sub(/^\t+/, "", line)
                if (line == pend) break
            }
            pend = ""; continue
        }
        if (c ~ /[;&|()`\n]/) { print cur; cur = ""; i++; continue }
        cur = cur c; i++
    }
    print cur
}
END { exit bad ? 3 : 0 }
AWK
)"
segments="$(awk -v cons=0 "$AWK_SEGMENTS" <<<"$cmd")" || segments="$(awk -v cons=1 "$AWK_SEGMENTS" <<<"$cmd")"
while IFS= read -r seg; do
    read -ra words <<<"$seg"
    i=0
    while [[ $i -lt ${#words[@]} && "${words[$i]##*/}" != git ]]; do i=$((i + 1)); done
    [[ $i -lt ${#words[@]} ]] || continue
    i=$((i + 1))
    while [[ $i -lt ${#words[@]} && "${words[$i]}" == -* ]]; do
        case "${words[$i]}" in
            -c) [[ "${words[$((i + 1))]:-}" == alias.* ]] && block "git -c alias.* pode mascarar um comando bloqueado." ;;&
            -c|-C|--git-dir|--work-tree|--namespace) i=$((i + 1)) ;;
        esac
        i=$((i + 1))
    done
    sub="${words[$i]:-}"
    args=" ${words[*]:$((i + 1))} "
    case "$sub" in
        push)
            [[ "$args" =~ [[:space:]](--force|--force-with-lease(=[^[:space:]]*)?|-[a-zA-Z]*f[a-zA-Z]*)[[:space:]] || "$args" =~ [[:space:]]\+[^[:space:]] ]] \
                && block "git push forçado. Use commit novo; force push só com pedido explícito do usuário."
            [[ "$args" =~ [[:space:]](--delete|--mirror|-[a-zA-Z]*d[a-zA-Z]*|:[^[:space:]]+)[[:space:]] ]] \
                && block "git push que apaga ref remota."
            ;;
        reset)
            [[ "$args" == *" --hard "* ]] && block "git reset --hard descarta alterações não commitadas."
            [[ "$args" == *" --keep "* || "$args" == *" --merge "* ]] && published 0
            ;;
        stash)
            [[ "${words[$((i + 1))]:-}" == drop || "${words[$((i + 1))]:-}" == clear ]] && block "git stash drop/clear descarta alterações guardadas."
            ;;
        reflog)
            [[ "$args" == *" expire "* || "$args" == *" delete "* ]] && block "git reflog expire/delete apaga a rede de segurança do histórico."
            ;;
        gc)
            [[ "$args" == *" --prune=now "* || "$args" == *" --prune=all "* ]] && block "git gc --prune=now descarta objetos recuperáveis."
            ;;
        branch)
            [[ "$args" =~ [[:space:]](-[a-zA-Z]*D[a-zA-Z]*|--delete[[:space:]]+(-f|--force)|-[a-z]*d[a-z]*[[:space:]]+(-f|--force))[[:space:]] ]] && block "git branch -D descarta branch não mesclada."
            ;;
        clean)
            [[ "$args" =~ [[:space:]](--dry-run|-[a-zA-Z]*n[a-zA-Z]*)[[:space:]] ]] && continue
            [[ "$args" =~ [[:space:]](--force|-[a-zA-Z]*f[a-zA-Z]*)[[:space:]] ]] && block "git clean -f apaga arquivos não rastreados."
            ;;
        checkout|restore)
            [[ "$sub" == checkout && "$args" =~ [[:space:]](-f|--force)[[:space:]] ]] && block "git checkout -f descarta alterações locais."
            [[ "$sub" == restore && "$args" =~ [[:space:]](--staged|-[a-zA-Z]*S[a-zA-Z]*)[[:space:]] && ! "$args" =~ [[:space:]](--worktree|-[a-zA-Z]*W[a-zA-Z]*)[[:space:]] ]] && continue
            [[ "$args" =~ [[:space:]](--[[:space:]]+)?\.[[:space:]] ]] && block "descartaria todas as alterações do diretório."
            ;;
        rebase|filter-branch) published 0 ;;
        commit) [[ "${args%% -- *}" == *" --amend "* ]] && published 1 ;;
    esac
done <<<"$segments"
exit 0
