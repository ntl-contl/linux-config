# shellcheck shell=bash
#
# tests/audit/trace_env.sh — carregado via BASH_ENV pelos bash filhos de um teste
# em auditoria (tests/helpers.sh, _audit_trace_on). Grava o xtrace no mesmo arquivo
# do teste, nunca em stderr.
if [[ -n "${AUDIT_TRACE_FILE:-}" ]]; then
    exec {AUDIT_CHILD_FD}>>"${AUDIT_TRACE_FILE}"
    BASH_XTRACEFD="${AUDIT_CHILD_FD}"
    PS4='+${BASH_SOURCE:-}:${LINENO}:'
    set -x
fi
