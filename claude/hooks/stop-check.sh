#!/usr/bin/env bash
# Stop: se há etapa IN_PROGRESS e nenhum registro em steps/ foi alterado,
# pede o registro uma vez por sessão (marca em $TMPDIR; stop_hook_active evita laço).
input="$(cat)"
[[ "$(jq -r '.stop_hook_active // false' <<<"$input")" == "true" ]] && exit 0
sid="$(jq -r '.session_id // empty' <<<"$input")"
mark="${TMPDIR:-/tmp}/claude-stop-check-${sid//[^A-Za-z0-9_-]/}"
[[ -n "$sid" && -e "$mark" ]] && exit 0
root="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
status="$root/docs/dev-workflow/STATUS.md"
[[ -f "$status" ]] && grep -q 'IN_PROGRESS' "$status" || exit 0
[[ -z "$(git -C "$root" status --porcelain -- . ':!docs/dev-workflow' 2>/dev/null)" ]] && exit 0
[[ -n "$(git -C "$root" status --porcelain -- docs/dev-workflow/steps 2>/dev/null)" ]] && exit 0
[[ -n "$sid" ]] && : >"$mark"
echo "Há etapa IN_PROGRESS com código alterado e sem registro em docs/dev-workflow/steps/. Registre arquivos, comandos e riscos antes de encerrar." >&2
exit 2
