#!/usr/bin/env bash
#
# tests/audit/inventory.sh — inventário estático das suítes (REQ-033).
#
# Só leitura: não executa nem altera teste algum. Corpos de heredoc são ignorados
# (um texto com "<< palavra" dentro de aspas é tomado por abertura de heredoc). Emite TSV em stdout:
#   suite  linha  nome  funcao  test_id  asserções  sinalizadores
# e um resumo em stderr. Sinalizadores (separados por vírgula, "-" se nenhum):
#   SEM_ASSERCAO      função sem asserção (direta ou via função auxiliar da suíte)
#   TAUTOLOGIA        asserção terminada em `|| true` / `|| :`
#   SEM_RUN_TEST      função de teste definida e nunca registrada no runner
#   SEM_FUNCAO        runner aponta para função inexistente na suíte
#   SEM_TEST_ID       nome sem TEST-nnn
#   ID_AUSENTE_ROADMAP  TEST-nnn não citado em AUDIT_IDS_FILE
#   ID_REPETIDO       mesmo TEST-ID em mais de um registro da mesma suíte (não compara entre suítes)
#   FUNCAO_REPETIDA   mesma função registrada mais de uma vez
#
# Parâmetros (variáveis de ambiente; padrões reproduzem o uso em linux-config):
#   AUDIT_ROOT       raiz do projeto            (padrão: dois níveis acima deste script)
#   AUDIT_SUITES     globs das suítes, relativos a AUDIT_ROOT   (tests/test_*.sh)
#   AUDIT_RUNNER     função que registra um teste: runner "<nome>" <função>   (run_test)
#   AUDIT_FN_RE      regex ERE de funções que são testes        (^t([0-9_]|$))
#   AUDIT_ASSERT_RE  regex ERE do início de linha que é asserção
#   AUDIT_IDS_FILE   arquivo com os TEST-IDs válidos, relativo a AUDIT_ROOT
#                    (docs/dev-workflow/ROADMAP.md); ausente = sem essa checagem
#   AUDIT_PROTECTED  globs (relativos à raiz) de suítes protegidas; só marca a coluna extra
#
# Uso: tests/audit/inventory.sh        Saída: 0; 2 em uso inválido ou sem suítes.

set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "uso: $(basename -- "$0")   (configuração por variáveis AUDIT_*; ver cabeçalho)" >&2
    exit 2
fi

SELF_DIR="$(cd -P "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${AUDIT_ROOT:-$(cd -P "${SELF_DIR}/../.." && pwd)}"
SUITES_GLOB="${AUDIT_SUITES:-tests/test_*.sh}"
RUNNER="${AUDIT_RUNNER:-run_test}"
FN_RE="${AUDIT_FN_RE:-^t([0-9_]|\$)}"
IDS_FILE="${AUDIT_IDS_FILE-docs/dev-workflow/ROADMAP.md}"
ASSERT_RE="${AUDIT_ASSERT_RE:-(assert_[A-Za-z_]+|fail|grep -[A-Za-z]*q|cmp|diff|test|\\[\\[|\\[)([[:space:]]|\$)}"
PROTECTED="${AUDIT_PROTECTED:-tests/test_security.sh}"

[[ -d "${ROOT}" ]] || { echo "AUDIT_ROOT inexistente: ${ROOT}" >&2; exit 2; }

suites=()
cd -- "${ROOT}"
for g in ${SUITES_GLOB}; do
    # shellcheck disable=SC2231  # o glob é intencional
    for f in ${g}; do [[ -f "${f}" ]] && suites+=("${f}"); done
done
[[ ${#suites[@]} -gt 0 ]] || { echo "nenhuma suíte casa com: ${SUITES_GLOB}" >&2; exit 2; }

ids_list=""
if [[ -n "${IDS_FILE}" && -f "${IDS_FILE}" ]]; then
    ids_list="$(grep -oE 'TEST-[0-9]+' -- "${IDS_FILE}" | LC_ALL=C sort -u | tr '\n' ' ')"
    # Intervalos "TEST-001 a TEST-006" / "TEST-001…TEST-006" cobrem os IDs do meio.
    ranges="$(grep -oE 'TEST-[0-9]+ ?(a|…|\.\.\.|-) ?TEST-[0-9]+' -- "${IDS_FILE}" || true)"
    while IFS= read -r r; do
        [[ -n "${r}" ]] || continue
        a="$(grep -oE '[0-9]+' <<<"${r}" | sed -n 1p)"; b="$(grep -oE '[0-9]+' <<<"${r}" | sed -n 2p)"
        for ((n = 10#${a}; n <= 10#${b} && n - 10#${a} < 500; n++)); do
            ids_list+="$(printf 'TEST-%03d ' "${n}")"
        done
    done <<<"${ranges}"
fi

is_protected() { # <suíte>
    local p
    for p in ${PROTECTED}; do
        # shellcheck disable=SC2053  # glob intencional
        [[ "$1" == ${p} ]] && return 0
    done
    return 1
}

tmp="$(mktemp)"
trap 'rm -f "${tmp}"' EXIT

printf 'suite\tlinha\tnome\tfuncao\ttest_id\tassercoes\tsinalizadores\tprotegida\n' >"${tmp}"

for suite in "${suites[@]}"; do
    prot="nao"; is_protected "${suite}" && prot="sim"
    INV_FN_RE="${FN_RE}" INV_ASSERT_RE="${ASSERT_RE}" \
    awk -v suite="${suite}" -v runner="${RUNNER}" -v ids="${ids_list}" \
        -v haveids="$([[ -n "${ids_list}" ]] && echo 1 || echo 0)" \
        -v prot="${prot}" '
    function trim(s) { sub(/^[ \t]+/, "", s); return s }
    BEGIN {
        fnre = ENVIRON["INV_FN_RE"]
        assertre = "^[[:space:]]*(" ENVIRON["INV_ASSERT_RE"] ")"
        anyre = "(^|[^A-Za-z_0-9])(assert_[A-Za-z_]+|fail)([[:space:]]|$)"
        n_ids = split(ids, idarr, " ")
        for (i = 1; i <= n_ids; i++) validid[idarr[i]] = 1
    }
    {
        line = $0
        if (hd != "") {
            t = line
            if (hdtab) sub(/^\t+/, "", t)
            if (t == hd) hd = ""
            next
        }
        if (match(line, /(^|[^<])<<-?[ \t]*[\047"]?[A-Za-z_][A-Za-z_0-9]*/)) {
            h = substr(line, RSTART, RLENGTH)
            hdtab = (h ~ /<<-/)
            sub(/^[^<]*<<-?[ \t]*[\047"]?/, "", h)
            hd = h
        }
        if (match(line, /^(function[ \t]+)?[A-Za-z_][A-Za-z_0-9]*[ \t]*\(\)[ \t]*\{/)) {
            head = substr(line, RSTART, RLENGTH)
            sub(/^function[ \t]+/, "", head); sub(/[ \t]*\(\).*$/, "", head)
            cur = head; defined[cur] = NR; order[++nfn] = cur; body[cur] = ""
            next
        }
        if (cur != "" && line ~ /^\}/) { cur = ""; next }
        if (cur != "") {
            body[cur] = body[cur] "\n" line
            next
        }
        rn = "^" runner "[ \t]+\""
        if (line ~ rn) {
            rest = line; sub("^" runner "[ \t]+\"", "", rest)
            q = index(rest, "\"")
            name = substr(rest, 1, q - 1)
            fnpart = trim(substr(rest, q + 1)); sub(/[ \t].*$/, "", fnpart)
            nrun++; rname[nrun] = name; rfn[nrun] = fnpart; rline[nrun] = NR
            used[fnpart] = 1
        }
    }
    function direct(fn,    k, m, ls, c, l) {
        c = 0; taut[fn] = 0
        m = split(body[fn], ls, "\n")
        for (k = 1; k <= m; k++) {
            l = ls[k]
            if (l ~ /^[ \t]*#/) continue
            if (l ~ assertre || l ~ anyre) {
                if (l ~ /\|\|[ \t]*(true|:)[ \t]*(;|$)/ && l !~ /\|\|[ \t]*(fail|assert_)/) { taut[fn] = 1; continue }
                if (l ~ /&&/ && l !~ /\|\|[ \t]*fail/ && l ~ /^[ \t]*\[/) continue
                c++
            }
        }
        return c
    }
    END {
        for (i = 1; i <= nfn; i++) { f = order[i]; cnt[f] = direct(f) }
        for (pass = 0; pass < 5; pass++) {
            changed = 0
            for (i = 1; i <= nfn; i++) {
                f = order[i]; extra = 0
                m = split(body[f], ls, "\n")
                for (k = 1; k <= m; k++) {
                    l = ls[k]
                    if (l ~ /^[ \t]*#/) continue
                    for (j = 1; j <= nfn; j++) {
                        h = order[j]
                        if (h == f || cnt[h] == 0) continue
                        if (index(l, h) && match(l, "(^|[^A-Za-z_0-9])" h "([^A-Za-z_0-9]|$)")) { extra++; break }
                    }
                }
                total = direct(f) + extra
                if (total != cnt[f]) { cnt[f] = total; changed = 1 }
            }
            if (!changed) break
        }
        for (i = 1; i <= nrun; i++) {
            id = ""
            if (match(rname[i], /TEST-[0-9]+[a-z]?/)) id = substr(rname[i], RSTART, RLENGTH)
            idcount[id]++; fncount[rfn[i]]++
        }
        for (i = 1; i <= nrun; i++) {
            fl = ""; f = rfn[i]; nm = rname[i]
            id = ""
            if (match(nm, /TEST-[0-9]+[a-z]?/)) id = substr(nm, RSTART, RLENGTH)
            if (!(f in defined)) { fl = fl ",SEM_FUNCAO"; a = 0 }
            else {
                a = cnt[f]
                if (a == 0) fl = fl ",SEM_ASSERCAO"
                if (taut[f]) fl = fl ",TAUTOLOGIA"
            }
            if (id == "") fl = fl ",SEM_TEST_ID"
            else {
                base = id; sub(/[a-z]$/, "", base)
                if (haveids == 1 && !(base in validid)) fl = fl ",ID_AUSENTE_ROADMAP"
                if (idcount[id] > 1) fl = fl ",ID_REPETIDO"
            }
            if (fncount[f] > 1) fl = fl ",FUNCAO_REPETIDA"
            if (fl == "") fl = "-"; else sub(/^,/, "", fl)
            gsub(/\t/, " ", nm)
            printf "%s\t%d\t%s\t%s\t%s\t%d\t%s\t%s\n", suite, rline[i], nm, f, (id == "" ? "-" : id), a, fl, prot
        }
        for (i = 1; i <= nfn; i++) {
            f = order[i]
            if (f ~ fnre && !(f in used)) {
                fl = "SEM_RUN_TEST"
                if (cnt[f] == 0) fl = fl ",SEM_ASSERCAO"
                printf "%s\t%d\t-\t%s\t-\t%d\t%s\t%s\n", suite, defined[f], f, cnt[f], fl, prot
            }
        }
    }' "${suite}"
done >>"${tmp}"

{ IFS= read -r header; printf '%s\n' "${header}"; LC_ALL=C sort -t$'\t' -k1,1 -k2,2n; } <"${tmp}"
awk -F'\t' 'NR > 1 { n++; if ($7 != "-") { m = split($7, a, ","); for (i = 1; i <= m; i++) c[a[i]]++ } }
    END { printf "inventario: %d linhas\n", n > "/dev/stderr"; for (k in c) printf "  %s: %d\n", k, c[k] > "/dev/stderr" }' "${tmp}"
