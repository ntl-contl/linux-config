# STEP-011 — registro

## STEP-011 — registro de execução

- **Arquivos modificados:** `lib/common.sh`, `tests/helpers.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`, `docs/dev-workflow/REVIEW.md`, `docs/dev-workflow/STATUS.md`. Nenhum arquivo novo; nenhum teste existente editado.
- **Testes:** `tests/run.sh` rc 0 (104 testes + shellcheck); `--check` no HOME real: 29 OK, rc 0, sem escrita; 10/11 mutações detectadas (a restante é mutante equivalente); container sem falhas (os testes de permissão são pulados como root).
- **Critérios 1..6:** PASS (evidências no `REVIEW.md`).
- **Revisão:** RVW-017 — APPROVED. REV-033 (LOW): `skip_if_root` faz os testes de permissão de `test_common` contarem como PASS como root; REV-034 (INFO): falsos-OK vizinhos (destino-diretório `555`, backup sem escrita, duas mensagens).
- **Correção do REV-033:** `skip_if_root` passa a usar `skip`; como root, 5 testes viram `SKIP` (antes PASS vazio). Sem revisão independente (helper de teste).
- **Commit:** não realizado.

## Emenda 4 — STEP-011 (planejamento, 2026-12-11)

- **Estado:** Emenda `APPROVED` pelo usuário em 2026-12-11; STEP-011 `APPROVED` na RVW-017.
- **Escopo:** REQ-019, STEP-011, TEST-023 a TEST-025, RISK-008; trata REV-030 e REV-032. Entrega sugerida: `v0.2.1`.
- **Decisão confirmada:** estender o REV-032 a todos os estados que recomendam `./install.sh` (não só `AUSENTE`).
