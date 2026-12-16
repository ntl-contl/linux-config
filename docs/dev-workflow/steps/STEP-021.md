# STEP-021 — registro

## Execução (2026-12-16)
- **Arquivos:** `core.md`, `dev-code` e `dev-review` (`SKILL.md`), `templates/STATUS.md`, `tests/test_workflow.sh` (TEST-036), `STATUS.md`, `ROADMAP.md`; novos `steps/` e `metrics/baseline-skills-2026-12-16.json` ("antes", desde 2026-12-14).
- **Testes:** TEST-036 falhou antes e passa; `./tests/run.sh` → 6 suítes e shellcheck OK, rc 0.
- **Migração:** `STATUS.md` de 297 para 39 linhas. Comparação por contagem de linhas (script temporário, sem as vazias): só faltam as linhas das etapas 021 e 022, que mudaram de status.
- **Critérios:** ≤ 100 linhas PASS; histórico em `steps/` PASS; mesmas etapas pendentes no `context.py` (019 a 022) PASS; `core.md` 3681 ≤ 4500 PASS.
- **Para a revisão:** conferir a migração com `git show HEAD:docs/dev-workflow/STATUS.md` (o HEAD não tem as linhas da Emenda 7); "Pendências abertas" é um resumo novo, a conferir com o `REVIEW.md`.
- **Não verificado:** execução real de `dev-code`/`dev-review` com a convenção nova; as metas dependem de ≥ 5 execuções depois do STEP-022.
- **Commit:** não realizado.
