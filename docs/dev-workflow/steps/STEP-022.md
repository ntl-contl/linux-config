## STEP-022 — Etapa-alvo em `context.py` (2026-12-16)

**Arquivos:** `claude/skills/shared/scripts/context.py`, `claude/skills/dev-code/SKILL.md`, `claude/skills/dev-review/SKILL.md`, `tests/test_workflow.sh` (TEST-037).

**Comandos:** `./tests/run.sh` → rc 0 (test_workflow: 17/17); `shellcheck tests/test_workflow.sh` → só SC1091 (info); `context.py code` neste repo → escolheu STEP-022 com a seção da Emenda 7.

**Critérios:**
- PASS etapa certa (dependência BLOCKED pulada; CHANGES_REQUESTED antes de PENDING; review pega IMPLEMENTED).
- PASS sem etapa, seção duplicada, roadmap grande: bloco ≤ 6.000 caracteres, rc 0 (TEST-037).
- PASS `review` inclui `git diff --stat HEAD`.

**Pontos para a revisão:**
- Sem título `### STEP-xxx`, vale a última seção que lista a etapa em tabela (RISK-016).
- `IN_PROGRESS` entra em `code` entre `CHANGES_REQUESTED` e `PENDING` (não estava no roadmap).
- Última RVW: só arquivos em `reviews/` com a etapa no título; RVWs antigas em `REVIEW.md` não aparecem.
- `git diff --stat` não lista arquivos novos.
- O efeito nas metas de tokens não foi medido.

### Correção do RVW-026 (2026-12-16)
- REV-051: célula sem `*`/crases; anotação após `(`, `:`, travessão ou ` - ` é ignorada; título que só começa por um estado não conta.
- REV-052: a nota lista as linhas de tabela fora das seções com título (até 8).
- REV-053: `IN_PROGRESS` citado em `dev-code`; coberto no teste.
- REV-054: `review` sem tabela de etapas mantém o diff.
- Regressão no TEST-037. `./tests/run.sh` → rc 0 (121/121); `shellcheck tests/test_workflow.sh` → só SC1091.
- `test_modules` falhou uma vez por `scripts/__pycache__` (gerado 13:52, provavelmente pelo `py_compile` da revisão); removido.
