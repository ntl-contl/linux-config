# STEP-025 — registro

## Execução (2026-12-18)
- **Arquivos:** `tests/audit/inventory.sh` (novo), `tests/test_audit.sh` (novo, TEST-038 a 038d). Nenhum teste existente alterado.
- **Comandos:** `tests/audit/inventory.sh` → 126 linhas na primeira versão; `tests/test_audit.sh` → 4 PASS; `./tests/run.sh` → 7 suítes e shellcheck OK, rc 0.
- **Resultado no repo:** (corrigido após RVW-028) 131 linhas (= `cat tests/test_*.sh | grep -c '^run_test'`), 23 `ID_REPETIDO`, 62 `SEM_TEST_ID`, 0 `SEM_ASSERCAO`, 0 `TAUTOLOGIA`, 0 `SEM_RUN_TEST`, 0 `ID_AUSENTE_ROADMAP`.
- **Portabilidade:** `AUDIT_ROOT`, `AUDIT_SUITES`, `AUDIT_RUNNER`, `AUDIT_FN_RE`, `AUDIT_ASSERT_RE`, `AUDIT_IDS_FILE`, `AUDIT_PROTECTED`; fixture com runner `check` e suíte `spec/*_spec.sh` valida o uso fora do repo.
- **Critérios:** PASS contagem 126; PASS fixture sinaliza sem asserção, tautologia, órfã, função inexistente, ID repetido/ausente; PASS repo e fixture com hash idêntico antes/depois; N/A `git status` limpo literal (aparecem só os arquivos novos).
- **Para a revisão:** asserção é heurística por regex (`assert_*`, `fail`, `grep -q`, `[[`… e chamadas a funções auxiliares da suíte); `SEM_ASSERCAO` pode errar em suítes com asserções fora desse vocabulário (ajuste por `AUDIT_ASSERT_RE`). Prova de regressão N/A: ferramenta nova, sem correção a reverter. Coluna extra `protegida` além das do roadmap.

## Correção da RVW-028 (2026-12-18)
- **REV-056:** `inventory.sh` ignora corpos de heredoc (`<<X`, `<<'X'`, `<<-X` com tabs). TEST-038e cobre. Regressão provada: com a detecção desligada, 038e FALHA; restaurada, 5 PASS. Limitação documentada no cabeçalho: texto entre aspas com `<< palavra` é tomado por heredoc.
- **REV-057:** regexes vão por `ENVIRON` (sem tratamento de escapes). Saída idêntica (md5) com mawk e `busybox awk`; gawk não verificado.
- **REV-058:** escopo de `ID_REPETIDO` (dentro da suíte) documentado no cabeçalho; sem sinalizador global.
- **Comandos:** `bash tests/test_audit.sh` → 5 PASS; `inventory.sh` → 131 linhas, 0 SEM_ASSERCAO/SEM_RUN_TEST; `./tests/run.sh` → "OK: 7 suítes + shellcheck", rc 0.
