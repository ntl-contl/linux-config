# STEP-026 — registro

## Execução (2026-12-18)
- **Arquivos:** `tests/helpers.sh` (gancho opcional em `run_test`: `AUDIT_TRACE_DIR`, `AUDIT_ONLY`), `tests/audit/trace_env.sh`, `tests/audit/coverage.sh`, `tests/audit/analyze.py` (novos), `tests/test_audit.sh` (TEST-039 a 039d), `.gitignore` (`/tests/audit/out/`).
- **Mecanismo:** com `AUDIT_TRACE_DIR`, cada teste abre um fd num arquivo próprio (`BASH_XTRACEFD`, `PS4='+${BASH_SOURCE}:${LINENO}:'`, `set -x`) e exporta `BASH_ENV=trace_env.sh` só dentro do subshell do teste; os `bash` filhos gravam no mesmo arquivo. Sem as variáveis o gancho é inerte. `AUDIT_ONLY=<nome>` pula (sem contar) os outros testes.
- **analyze.py:** matriz teste x linha (`coverage.json`: testes, linha->testes, nunca cobertas), relatório com resumo, por teste (linhas/exclusivas), SEM_COBERTURA, IGUAL_A/SUBCONJUNTO_DE e nunca cobertas por arquivo. Cópias do repo no sandbox (ex.: `test_common`) casam pelo sufixo relativo (`lib/common.sh`).
- **Comandos:** `./tests/audit/coverage.sh` (~30 s) → 7 suítes rc 0, 136 testes, 576 linhas candidatas, 530 cobertas, 46 nunca cobertas; `./tests/run.sh` → "OK: 7 suítes + shellcheck".
- **Critérios:** PASS PASS/FAIL/SKIP idênticos com e sem gancho (7 suítes reais comparadas linha a linha, mais fixture com PASS/FAIL/SKIP); PASS fixture A contido em B reportada (`SUBCONJUNTO_DE`), exclusivas e nunca cobertas conferidas, filho `bash` contado; PASS trace não vaza (teste da fixture exige stderr vazio do filho sob trace); PASS fixture com hash idêntico antes/depois, HOME e TMPDIR novos, `git status` só com arquivos da etapa.
- **Regressão provada:** com a chamada `_audit_trace_on` removida de `helpers.sh`, 2 testes de `test_audit` FALHAM; restaurada, 9 PASS.
- **Para a revisão:**
  - Linhas executáveis são heurística de texto (ignora comentário, palavra-chave solta, `f() {`, padrão de `case`, continuação e heredoc); "nunca cobertas" tem ruído e vira lacuna só após triagem (STEP-028).
  - Python (`context.py`, `metrics.py`) não tem cobertura: S-7 não adotada; ficam só para a mutação.
  - Testes sem cobertura no repo são estáticos (JSON, docs, varredura) ou rodam Python; `SEM_COBERTURA` não é "inútil" sem a mutação.
  - Filho iniciado com `env -i` ou `sh` perde o rastro; cópia do repo alterada depois de copiada pode deslocar linhas.
  - Outro projeto precisa de runner que honre `AUDIT_TRACE_DIR`/`AUDIT_ONLY`; sem isso `coverage.sh` sai com 3.
  - `tests/audit/out/` guarda a saída de cada suíte (`saida/`) para comparar com execução normal.

## Correção da RVW-036 (2026-12-18)
- **REV-078:** a chave e o arquivo de rastro usam o caminho da suíte relativo a `AUDIT_ROOT` (padrão `REPO_ROOT`), com `/` trocado por `__` no nome do arquivo; `coverage.sh` exporta `AUDIT_ROOT` para a suíte; `analyze.py` monta o mesmo nome. Chaves agora são `tests/test_x.sh#N` (antes `test_x#N`). TEST-039e: `spec/x_spec.sh` e `spec2/x_spec.sh` → 8 testes, rastros separados.
- **Regressão provada:** com a chave voltando ao basename, TEST-039c e 039e FALHAM; restaurado, 10 PASS em `test_audit`.
- **REV-080:** o número certo é: sem `_audit_trace_on`, falha o TEST-039c (a contagem "2" do registro anterior estava errada).
- **REV-079 (LOW):** não tratada aqui; triagem no STEP-028 (itens de array `PATTERNS`, início de string multilinha).
- **Comandos:** `./tests/run.sh` → "OK: 7 suítes + shellcheck"; `coverage.sh` no repo → 137 testes, 530/576 cobertas, 46 nunca cobertas (iguais ao anterior); 7 suítes com PASS/FAIL/SKIP idênticos com e sem gancho.
