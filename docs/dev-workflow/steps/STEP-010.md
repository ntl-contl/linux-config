# STEP-010 — registro

## STEP-010 — registro de execução

- **Arquivos modificados:** `lib/common.sh`, `install.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`. Nenhum arquivo novo.
- **Testes:** `tests/run.sh` rc 0 (97 testes + shellcheck); `--check` no HOME real: 29 OK, rc 0, sem alterar nada; 12/12 mutações detectadas.
- **Fora desta execução:** TEST-017 em container não reexecutado.
- **Revisão:** RVW-015 — CHANGES_REQUESTED. REV-028 (MEDIUM): TEST-020 depende do `git status` do repo (falha com edição não commitada em `tmux/`/`bash/`; vácuo sem `.git`). REV-029 (LOW): `AUSENTE` indica `./install.sh` quando um ancestral do destino é arquivo (instalação falharia). REV-030 (INFO): destino ilegível vira `ARQUIVO_DIFERENTE`. REV-031 (LOW): problemas do `--check` saem pelo stderr.
- **Correção da RVW-015:** REV-028 (teste sem `git`; vale com edição não commitada e sem `.git`), REV-029 (ancestral que é arquivo → `ERRO`) e REV-031 (estados no stdout) corrigidos, com testes e mutações detectadas; REV-030 (INFO) não tratado. `tests/run.sh` rc 0 (98 testes + shellcheck).
- **Incidente:** a sonda P4 da revisão alterou por alguns minutos a permissão de `claude/skills/dev-code` (restaurada para 775; ver REVIEW.md).
- **Revisão final:** RVW-016 — APPROVED. REV-028, REV-029 e REV-031 resolvidos. Novo: REV-032 (INFO, `--check` não vê ancestral sem permissão de escrita); REV-030 (INFO) permanece. TEST-017 reexecutado no container: 0 falhas.
- **Commit:** não realizado.
