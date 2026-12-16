# STEP-002 — registro

## STEP-002 — registro de execução

- **Arquivos criados:** `lib/common.sh` (biblioteca), `tests/test_common.sh` (testes da biblioteca; adiantado do STEP-008, conforme "evolui junto")
- **Testes:** `TMPDIR=<scratch> ./tests/test_common.sh` → 13 PASS / 0 FAIL; `shellcheck -x lib/common.sh tests/test_common.sh` → sem avisos; testes de mutação: 11 de 11 mutações detectadas. Detalhes em `REVIEW.md`.
- **TEST-005 (`--only`):** NOT_APPLICABLE nesta etapa, porque depende das opções do `install.sh` (STEP-006).
- **Revisão:** RVW-003 — CHANGES_REQUESTED. REV-005 (MEDIUM): falha de `mv`/`ln` ignorada quando chamado com `||`, o que cria o link dentro do diretório do usuário e informa sucesso falso. REV-006 (LOW): `..` contorna as validações. REV-007 (LOW): barra final quebra a idempotência. REV-008 (INFO): `HOME` com barra final.
- **Correção:** verificação de cada comando, `ln -T`, normalização de caminhos e `HOME`; 6 testes de regressão; 19/19 PASS; 20/20 mutações detectadas. Ver `REVIEW.md`.
- **Revisão:** RVW-004 — APPROVED. REV-005 a REV-008 resolvidos. Novos: REV-009 (LOW, destino que contém o repo é aceito; corrigir antes do STEP-006) e REV-010 (INFO, dry-run não antecipa falhas de permissão).
- **Correção REV-009:** guarda para destino que contém o repo; 20/20 PASS; 4/4 mutações detectadas.
- **Revisão:** RVW-005 — APPROVED. REV-009 resolvido; sem regressões (19/19 mutações anteriores detectadas).
- **Commit:** não realizado.
