# STEP-027 — registro

## Execução (2026-12-18)
- **Arquivos:** `tests/audit/mutate.sh` (cópia, hash antes/depois, limites), `tests/audit/mutate.py` (operadores, execução, relatório) (novos); `tests/test_audit.sh` (TEST-040 a 040d).
- **Mecanismo:** lê `AUDIT_OUT/coverage.json`; copia o projeto (sem `.git` e sem a saída) para `mktemp -d` em `TMPDIR`, recusado se `TMPDIR` estiver dentro do projeto (RISK-019); gera mutantes só nas linhas cobertas (operadores `==`/`!=`, `-eq`/`-ne`, `&&`/`||`, `return|exit N` -> `:`, `if`/`elif` invertido, fora de aspas); `bash -n` descarta sintaxe quebrada; cada mutante roda só os testes que cobrem a linha (`AUDIT_ONLY` na cópia, HOME/TMPDIR novos); teste que já falha sem mutação não conta como matador; estouro de tempo do teste conta como morto. Seleção determinística espaçada quando excede `AUDIT_MAX_MUTANTS`; `AUDIT_TIME_LIMIT` total (resto vira `NAO_EXECUTADO`). Saídas: `mutants.tsv`, `mutation.json`, `mutation-report.txt`.
- **Parâmetros:** `AUDIT_ROOT`, `AUDIT_OUT`, `AUDIT_CMD`, `AUDIT_MAX_MUTANTS` (50), `AUDIT_TIME_LIMIT` (600), `AUDIT_TEST_TIMEOUT` (60). Códigos: 2 uso, 3 sem `coverage.json`, 4 hash do projeto mudou.
- **Comandos:** `tests/test_audit.sh` -> 14 PASS; `shellcheck -x` nos arquivos novos limpo; `tests/run.sh` -> "OK: 7 suítes + shellcheck"; `AUDIT_MAX_MUTANTS=6 tests/audit/mutate.sh` no repo real: 320 mutantes gerados, 6 executados (5 mortos, 1 sobrevivente) em ~38 s, repo intacto (hash conferido pelo script).
- **Critérios:** PASS fixture com teste fraco (mutante `==`->`!=` e `return 1` removido sobrevivem a ele) e forte (mata); PASS hash do projeto idêntico antes/depois (TEST-040 e o próprio script); PASS mutante que quebra `bash -n` descartado e não contado (TEST-040c, operador sintético injetado, pois nenhum operador real quebra a sintaxe do repo); PASS limites de mutantes/tempo.
- **Regressão provada:** na primeira versão o baseline era medido com o mutante já aplicado (todos os testes "falhavam"); TEST-040 FALHOU (mutantes sem matador); corrigido medir o baseline antes de aplicar, 14 PASS.
- **Para a revisão:**
  - Custo: ~6 s por mutante no repo real (um processo por teste coberto); os 320 gerados levariam ~30 min; a STEP-028 decide limite/execução em lote.
  - Mutantes equivalentes/ruído (ex.: `if` invertido em ramo sem efeito observável) só se triam na STEP-028; sobrevivente não é prova de teste inútil.
  - Teste identificado por nome (`AUDIT_ONLY`): nomes repetidos numa suíte rodam juntos.
  - Python não é mutado (S-7); só shell.
  - Linha cuja cobertura veio de teste que depende de caminho absoluto do repo real roda na cópia com `AUDIT_ROOT` da cópia; suíte que use outro mecanismo para achar o repo pode escapar da cópia (conferido pelo hash).
