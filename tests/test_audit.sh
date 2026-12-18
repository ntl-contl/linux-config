#!/usr/bin/env bash
#
# tests/test_audit.sh — ferramenta de auditoria de testes (Emenda 9).
# TEST-038: inventário estático (tests/audit/inventory.sh).
# TEST-039: cobertura por xtrace (gancho em helpers.sh, coverage.sh, analyze.py).
# TEST-040: mutação dirigida em cópia (tests/audit/mutate.sh).
#
# Uso: tests/test_audit.sh        (respeita TMPDIR)

set -euo pipefail

# shellcheck source=SCRIPTDIR/helpers.sh
source "$(dirname "${BASH_SOURCE[0]}")/helpers.sh"

INVENTORY="${REPO_ROOT}/tests/audit/inventory.sh"
COVERAGE="${REPO_ROOT}/tests/audit/coverage.sh"
MUTATE="${REPO_ROOT}/tests/audit/mutate.sh"
MUTATE_PY="${REPO_ROOT}/tests/audit/mutate.py"

setup_env() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    mkdir -p "${HOME}"
}

# Projeto fictício com outro runner e outro padrão de suíte.
make_fixture() { # <raiz>
    local r="$1"
    mkdir -p "${r}/spec" "${r}/docs"
    printf 'TEST-001, TEST-002 e TEST-005 a TEST-006\n' > "${r}/docs/PLAN.md"
    cat > "${r}/spec/a_spec.sh" <<'FIX'
t_ok() {
    [[ 1 -eq 1 ]] || fail "x"
    assert_eq a a "igual"
}
t_vazio() {
    echo nada
}
t_tautologia() {
    [[ 1 -eq 2 ]] || true
}
t_auxiliar() {
    confere_algo
}
confere_algo() {
    [[ -n "x" ]] || fail "vazio"
}
t_orfao() {
    fail "nunca roda"
}
check "TEST-001 ok" t_ok
check "TEST-001 vazio" t_vazio
check "TEST-002 tautologia" t_tautologia
check "TEST-099 auxiliar" t_auxiliar
check "sem id" t_ok
check "TEST-006 inexistente" t_fantasma
FIX
}

run_inv() { # <raiz> [VAR=valor...]  → TSV em stdout (stderr descartado)
    local r="$1"; shift
    env "$@" AUDIT_ROOT="${r}" "${INVENTORY}" 2>/dev/null
}

t038_repo_real_conta_todos_os_run_test() {
    local esperado obtido antes depois
    esperado="$(cat "${REPO_ROOT}"/tests/test_*.sh | grep -c '^run_test')"
    antes="$(find "${REPO_ROOT}/tests" -name '*.sh' -exec sha256sum {} + | LC_ALL=C sort | sha256sum)"
    obtido="$("${INVENTORY}" 2>/dev/null | awk -F'\t' 'NR > 1 && $3 != "-"' | wc -l)"
    depois="$(find "${REPO_ROOT}/tests" -name '*.sh' -exec sha256sum {} + | LC_ALL=C sort | sha256sum)"
    assert_eq "${obtido}" "${esperado}" "linhas do inventário"
    assert_eq "${depois}" "${antes}" "inventário não altera arquivos de teste"
}

t038b_fixture_sinaliza_problemas() {
    local r="${SANDBOX}/proj" out
    make_fixture "${r}"
    out="$(run_inv "${r}" AUDIT_RUNNER=check AUDIT_SUITES='spec/*_spec.sh' AUDIT_IDS_FILE=docs/PLAN.md AUDIT_PROTECTED=)"
    assert_contains "${out}" $'t_vazio\tTEST-001\t0\tSEM_ASSERCAO,ID_REPETIDO' "teste sem asserção"
    assert_contains "${out}" $'t_tautologia\tTEST-002\t0\tSEM_ASSERCAO,TAUTOLOGIA' "tautologia"
    assert_contains "${out}" $'t_orfao\t-\t1\tSEM_RUN_TEST' "função órfã"
    assert_contains "${out}" $'t_fantasma\tTEST-006\t0\tSEM_FUNCAO\tnao' "função inexistente"
    assert_contains "${out}" $'t_auxiliar\tTEST-099\t1\tID_AUSENTE_ROADMAP' "asserção via auxiliar e ID fora do plano"
    assert_contains "${out}" $'t_ok\t-\t2\tSEM_TEST_ID,FUNCAO_REPETIDA' "sem TEST-ID e função repetida"
    assert_contains "${out}" $'t_ok\tTEST-001\t2\tID_REPETIDO,FUNCAO_REPETIDA' "ID repetido"
    [[ "$(awk -F'\t' 'NR > 1' <<<"${out}" | wc -l)" -eq 7 ]] || fail "esperadas 6 linhas de registro e 1 órfã"
}

t038e_heredoc_nao_gera_funcoes_falsas() {
    local r="${SANDBOX}/proj2" out
    mkdir -p "${r}/spec"
    cat > "${r}/spec/b_spec.sh" <<'OUTER'
t_real() {
    assert_eq a a "igual"
    cat > arq <<'INNER'
t_falso() {
    echo nada
}
INNER
}
t_gera_tab() {
    cat <<-EOT
		t_falso2() {
		}
	EOT
    assert_eq a a "igual"
}
check "TEST-001 real" t_real
check "TEST-002 tab" t_gera_tab
OUTER
    out="$(run_inv "${r}" AUDIT_RUNNER=check AUDIT_SUITES='spec/*_spec.sh' AUDIT_IDS_FILE=)"
    assert_eq "$(awk -F'\t' 'NR > 1' <<<"${out}" | wc -l)" "2" "só os dois registros reais"
    assert_eq "$(grep -c 't_falso' <<<"${out}" || true)" "0" "função dentro de heredoc ignorada"
    assert_contains "${out}" $'t_real\tTEST-001\t1\t-' "asserção contada fora do heredoc"
    assert_contains "${out}" $'t_gera_tab\tTEST-002\t1\t-' "heredoc com tabs e delimitador recuado"
}

t038c_fixture_nao_e_alterada_e_protegidos_marcados() {
    local r="${SANDBOX}/proj" antes depois out
    make_fixture "${r}"
    antes="$(snapshot "${r}")"
    out="$(run_inv "${r}" AUDIT_RUNNER=check AUDIT_SUITES='spec/*_spec.sh' AUDIT_PROTECTED='spec/a_*')"
    depois="$(snapshot "${r}")"
    assert_eq "${depois}" "${antes}" "projeto intacto"
    assert_contains "${out}" $'\tsim' "suíte protegida marcada"
    assert_eq "$(awk -F'\t' 'NR > 1 && $8 != "sim"' <<<"${out}" | wc -l)" "0" "todas as linhas protegidas"
}

t038d_uso_invalido_e_sem_suites() {
    local rc=0
    "${INVENTORY}" argumento-extra >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "argumento extra"
    rc=0
    AUDIT_ROOT="${SANDBOX}" AUDIT_SUITES='nada/*.sh' "${INVENTORY}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "sem suítes"
}

make_cov_fixture() { # <raiz>
    local r="$1"
    mkdir -p "${r}/spec" "${r}/src"
    cat > "${r}/src/lib.sh" <<'FIX'
f() { echo f; }
g() {
    echo g1
    echo g2
}
h() { echo h; }
FIX
    printf '#!/usr/bin/env bash\necho tool\n' > "${r}/src/tool.sh"
    cat > "${r}/spec/x_spec.sh" <<'FIX'
source "REPO/tests/helpers.sh"
setup_env() { SANDBOX="$(mktemp -d)"; export HOME="${SANDBOX}/home"; mkdir -p "${HOME}"; }
P="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
t_a() { source "${P}/src/lib.sh"; f; }
t_b() {
    source "${P}/src/lib.sh"; f; g
    [[ "$(bash "${P}/src/tool.sh")" == tool ]] || fail "filho"
    [[ -z "$(bash "${P}/src/tool.sh" 2>&1 >/dev/null)" ]] || fail "trace vazou para stderr"
}
t_falha() { fail "esperado"; }
t_pulo() { skip "motivo"; }
  run_test "A" t_a
  run_test "B" t_b
  run_test "F" t_falha
  run_test "S" t_pulo
finish_tests
FIX
    sed -i "s|REPO|${REPO_ROOT}|" "${r}/spec/x_spec.sh"
}

clean_env() { env -u AUDIT_TRACE_DIR -u AUDIT_TRACE_FILE -u AUDIT_ONLY -u BASH_ENV "$@"; }

run_cov() { # <raiz> [VAR=valor...]  → stdout do coverage.sh, saídas em ${SANDBOX}/out
    local r="$1"; shift
    clean_env AUDIT_ROOT="${r}" AUDIT_SUITES='spec/*_spec.sh' AUDIT_SRC=src AUDIT_OUT="${SANDBOX}/out" "$@" "${COVERAGE}" 2>/dev/null
}

t039_gancho_nao_muda_resultado() {
    local r="${SANDBOX}/cov" plain traced
    make_cov_fixture "${r}"
    plain="$(clean_env bash "${r}/spec/x_spec.sh" 2>&1 || true)"
    mkdir -p "${SANDBOX}/tr"
    traced="$(clean_env AUDIT_TRACE_DIR="${SANDBOX}/tr" bash "${r}/spec/x_spec.sh" 2>&1 || true)"
    assert_eq "${traced}" "${plain}" "saída com e sem gancho"
    assert_contains "${plain}" "PASS  A" "PASS"
    assert_contains "${plain}" "FAIL  F" "FAIL"
    assert_contains "${plain}" "SKIP  S" "SKIP"
    assert_eq "$(wc -l < "${SANDBOX}/tr/index.tsv")" "4" "um rastro por teste"
}

t039b_so_o_teste_pedido() {
    local r="${SANDBOX}/cov" out
    make_cov_fixture "${r}"
    out="$(clean_env AUDIT_ONLY="B" bash "${r}/spec/x_spec.sh" 2>&1)"
    assert_contains "${out}" "PASS  B" "o pedido roda"
    [[ "${out}" != *"PASS  A"* && "${out}" != *"FAIL  F"* ]] || fail "outros testes rodaram"
    assert_contains "${out}" "1 passaram, 0 falharam" "contagem"
}

t039c_subconjunto_exclusivas_nunca_cobertas_e_filhos() {
    local r="${SANDBOX}/cov" out antes depois
    make_cov_fixture "${r}"
    antes="$(snapshot "${r}")"
    out="$(run_cov "${r}")"
    depois="$(snapshot "${r}")"
    assert_eq "${depois}" "${antes}" "projeto intacto"
    assert_contains "${out}" $'spec/x_spec.sh#1\tSUBCONJUNTO_DE\tspec/x_spec.sh#2' "A contido em B"
    assert_contains "${out}" $'spec/x_spec.sh#2\t4\t3\tB' "B: linhas e exclusivas (inclui o filho tool.sh)"
    assert_contains "${out}" $'src/lib.sh\t1\t6' "h nunca coberta"
    assert_contains "${out}" "nunca cobertas: 1" "resumo"
    assert_contains "$(cat "${SANDBOX}/out/suites.tsv")" $'x_spec.sh\t1' "rc da suíte registrado"
}

t039e_suites_com_mesmo_nome_em_diretorios_diferentes() {
    local r="${SANDBOX}/cov" out
    make_cov_fixture "${r}"
    mkdir -p "${r}/spec2"
    sed 's|^  run_test "B" t_b|  run_test "B2" t_b|' "${r}/spec/x_spec.sh" | sed 's|\.\./src|../src|' > "${r}/spec2/x_spec.sh"
    out="$(run_cov "${r}" AUDIT_SUITES='spec/*_spec.sh spec2/*_spec.sh')"
    assert_contains "${out}" "testes: 8" "dois arquivos de mesmo nome, oito testes"
    assert_contains "${out}" $'spec2/x_spec.sh#2\t4\t' "rastro da segunda suíte separado"
    assert_contains "${out}" $'spec/x_spec.sh#2\t4\t' "rastro da primeira suíte separado"
}

t039d_sem_gancho_e_uso_invalido() {
    local r="${SANDBOX}/cov" rc=0
    make_cov_fixture "${r}"
    printf 'echo sem gancho\n' > "${r}/spec/y_spec.sh"
    clean_env AUDIT_ROOT="${r}" AUDIT_SUITES='spec/y_*.sh' AUDIT_SRC=src AUDIT_OUT="${SANDBOX}/o2" "${COVERAGE}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "3" "runner sem gancho"
    rc=0
    "${COVERAGE}" extra >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "argumento extra"
    rc=0
    AUDIT_ROOT="${SANDBOX}" AUDIT_SUITES='nada/*.sh' AUDIT_OUT="${SANDBOX}/o3" "${COVERAGE}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "sem suítes"
}

make_mut_fixture() { # <raiz>
    local r="$1"
    mkdir -p "${r}/spec" "${r}/src"
    cat > "${r}/src/lib.sh" <<'FIX'
eh_a() {
    [[ "$1" == "a" ]]
}
valida() {
    [[ -n "$1" ]] || return 1
    echo ok
}
FIX
    cat > "${r}/spec/m_spec.sh" <<'FIX'
source "REPO/tests/helpers.sh"
setup_env() { SANDBOX="$(mktemp -d)"; export HOME="${SANDBOX}/home"; mkdir -p "${HOME}"; }
P="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
t_fraco() { source "${P}/src/lib.sh"; eh_a a || true; valida x >/dev/null; }
t_forte() {
    source "${P}/src/lib.sh"
    eh_a a || fail "a deveria casar"
    ! eh_a b || fail "b não deveria casar"
    valida x >/dev/null || fail "x é válido"
    ! valida "" || fail "vazio é inválido"
}
  run_test "fraco" t_fraco
  run_test "forte" t_forte
finish_tests
FIX
    sed -i "s|REPO|${REPO_ROOT}|" "${r}/spec/m_spec.sh"
}

run_mut() { # <raiz> [VAR=valor...]  → stdout do mutate.sh (cobertura gerada antes)
    local r="$1"; shift
    run_cov "${r}" >/dev/null
    clean_env AUDIT_ROOT="${r}" AUDIT_OUT="${SANDBOX}/out" AUDIT_CMD="bash {}" "$@" "${MUTATE}" 2>/dev/null
}

hash_tree() { (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum); }

t040_fraco_deixa_mutante_vivo_forte_mata() {
    local r="${SANDBOX}/mut" out antes depois
    make_mut_fixture "${r}"
    antes="$(hash_tree "${r}")"
    out="$(run_mut "${r}")"
    depois="$(hash_tree "${r}")"
    assert_eq "${depois}" "${antes}" "projeto intacto"
    assert_contains "${out}" "sobreviventes: 0" "o teste forte mata todos"
    assert_contains "$(cat "${SANDBOX}/out/mutants.tsv")" $'src/lib.sh\t2\teq-str\tMORTO\tspec/m_spec.sh#2' "== virou != e só o forte matou"
    assert_contains "${out}" $'spec/m_spec.sh#2\t' "forte listado por teste"
    assert_contains "$(cat "${SANDBOX}/out/mutants.tsv")" $'src/lib.sh\t5\tsem-saida\tMORTO\tspec/m_spec.sh#2' "return 1 removido: só o forte mata"
    assert_eq "$(awk -F'\t' '$5 == "MORTO" && $6 ~ /#1/ {print $4}' "${SANDBOX}/out/mutants.tsv")" "or-and" "o fraco mata só o mutante grosseiro (||→&&)"
}

t040b_sem_o_teste_forte_o_mutante_sobrevive() {
    local r="${SANDBOX}/mut" out
    make_mut_fixture "${r}"
    sed -i '/run_test "forte"/d' "${r}/spec/m_spec.sh"
    out="$(run_mut "${r}")"
    assert_contains "${out}" "mortos: 1  sobreviventes: 2" "sem o forte, dois mutantes vivem"
    assert_contains "${out}" $'src/lib.sh:2\teq-str\tspec/m_spec.sh#1' "sobrevivente listado com o teste que o cobre"
}

t040c_mutante_com_sintaxe_quebrada_e_descartado() {
    local r="${SANDBOX}/mut" out
    make_mut_fixture "${r}"
    run_cov "${r}" >/dev/null
    cp -r "${r}" "${SANDBOX}/cp"
    out="$(clean_env AUDIT_ROOT="${r}" python3 -I -c '
import importlib.util, re, sys
spec = importlib.util.spec_from_file_location("mutate", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.OPS.append(("quebra", re.compile(r"echo ok"), "echo ("))
sys.exit(m.main(["mutate.py", sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]]))
' "${MUTATE_PY}" "${r}" "${SANDBOX}/cp" "${SANDBOX}/out/coverage.json" "${SANDBOX}/out" 2>&1)"
    assert_contains "${out}" "descartados (bash -n): 1" "o mutante inválido foi descartado"
    assert_contains "$(cat "${SANDBOX}/out/mutants.tsv")" $'quebra\tDESCARTADO' "marcado como descartado"
    assert_eq "$(grep -c 'echo ok' "${SANDBOX}/cp/src/lib.sh")" "1" "cópia restaurada após o descarte"
}

t040d_limites_e_protecao_do_repo() {
    local r="${SANDBOX}/mut" out rc=0
    make_mut_fixture "${r}"
    out="$(run_mut "${r}" AUDIT_MAX_MUTANTS=2)"
    assert_contains "${out}" "executados: 2" "limite de mutantes"
    assert_contains "${out}" "nao_selecionados (limite): " "restante informado"
    out="$(run_mut "${r}" AUDIT_TIME_LIMIT=0)"
    assert_contains "${out}" "executados: 0" "limite de tempo"
    TMPDIR="${r}" clean_env AUDIT_ROOT="${r}" AUDIT_OUT="${SANDBOX}/out" "${MUTATE}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "TMPDIR dentro do projeto é recusado"
    rc=0
    clean_env AUDIT_ROOT="${r}" AUDIT_OUT="${SANDBOX}/vazio" "${MUTATE}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "3" "sem coverage.json"
    rc=0
    "${MUTATE}" extra >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "argumento extra"
}

t040e_timeout_nao_deixa_orfaos_e_entrada_invalida() {
    local r="${SANDBOX}/mut" out rc=0 marca="orfao-$$-${RANDOM}"
    make_mut_fixture "${r}"
    out="$(clean_env python3 -I -c '
import importlib.util, sys, tempfile
spec = importlib.util.spec_from_file_location("mutate", sys.argv[1])
m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
tmp = tempfile.mkdtemp(dir=sys.argv[3])
print(m.run_one("( while :; do :; done ) & ( exec -a " + sys.argv[2] + " sleep 300 ) & sleep 300", sys.argv[3], "x", "n", 2, tmp))
' "${MUTATE_PY}" "${marca}" "${SANDBOX}")"
    assert_eq "${out}" "timeout" "estouro devolve timeout"
    sleep 0.5
    assert_eq "$(pgrep -fc "${marca}" || true)" "0" "nenhum processo órfão"
    run_cov "${r}" >/dev/null
    clean_env AUDIT_ROOT="${r}" AUDIT_OUT="${SANDBOX}/out" AUDIT_MAX_MUTANTS=abc "${MUTATE}" >/dev/null 2>&1 || rc=$?
    assert_eq "${rc}" "2" "AUDIT_MAX_MUTANTS não numérico → 2"
}

run_test "TEST-038 inventário do repo: uma linha por run_test, nada alterado" t038_repo_real_conta_todos_os_run_test
run_test "TEST-038b fixture: sem asserção, tautologia, órfã, ID repetido"      t038b_fixture_sinaliza_problemas
run_test "TEST-038c fixture intacta; suítes protegidas marcadas"               t038c_fixture_nao_e_alterada_e_protegidos_marcados
run_test "TEST-038e heredoc: funções dentro de heredoc não entram no inventário" t038e_heredoc_nao_gera_funcoes_falsas
run_test "TEST-038d uso inválido e ausência de suítes → código 2"              t038d_uso_invalido_e_sem_suites

run_test "TEST-039 gancho: PASS/FAIL/SKIP idênticos com e sem rastro"            t039_gancho_nao_muda_resultado
run_test "TEST-039b AUDIT_ONLY roda só o teste pedido"                          t039b_so_o_teste_pedido
run_test "TEST-039c A contido em B, exclusivas, nunca cobertas, filhos, intacto" t039c_subconjunto_exclusivas_nunca_cobertas_e_filhos
run_test "TEST-039e suítes de mesmo nome em diretórios diferentes não colidem" t039e_suites_com_mesmo_nome_em_diretorios_diferentes
run_test "TEST-039d runner sem gancho → 3; uso inválido → 2"                    t039d_sem_gancho_e_uso_invalido

run_test "TEST-040 fixture: teste fraco deixa mutante vivo, forte o mata; repo intacto" t040_fraco_deixa_mutante_vivo_forte_mata
run_test "TEST-040b sem o teste forte o mutante sobrevive e é listado"            t040b_sem_o_teste_forte_o_mutante_sobrevive
run_test "TEST-040c mutante que quebra bash -n é descartado e não contado"         t040c_mutante_com_sintaxe_quebrada_e_descartado
run_test "TEST-040e timeout sem processos órfãos; entrada numérica inválida → 2"   t040e_timeout_nao_deixa_orfaos_e_entrada_invalida
run_test "TEST-040d limites de mutantes/tempo; TMPDIR no projeto; sem cobertura"   t040d_limites_e_protecao_do_repo

finish_tests
