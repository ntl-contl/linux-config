# STEP-017 — registro

## STEP-017 — registro de execução (2026-12-16)

- **Alterados:** `metrics.py` (`--all`), `tests/test_workflow.sh` (TEST-032), `README.md`; novo `metrics/baseline-tokens-2026-12-16.json` (desde 2026-12-01).
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK.
- **Baseline:** saída estimada em raciocínio 63%, ferramenta 30%, texto 7% (insumo do STEP-020); chamadas 200k+ 27%; mediana de cache lido por chamada 140.390.
- **Commit:** não realizado.

## STEP-017 — correções da RVW-021 (2026-12-16)

- **REV-046:** chamada sem bloco `thinking` não soma raciocínio; nas demais, 2,13 chars/token.
- **REV-047:** TEST-032 cobre `--all` com `--since`/`--until`.
- **Evidência:** TEST-032 falhou antes e passa depois; `./tests/run.sh` → 6 suítes e shellcheck OK.
- **Baseline regravado** (4905 chamadas; substitui os números do registro acima): raciocínio 30%, ferramenta 57%, texto 13%; 200k+ 27%; mediana de cache lido 140.012.
- **Atenção:** a origem dominante agora é ferramenta (insumo do STEP-020); a proporção continua sendo estimativa.
- **Commit:** não realizado.
