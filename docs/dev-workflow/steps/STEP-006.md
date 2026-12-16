# STEP-006 — registro

## STEP-006 — registro de execução

- **Arquivos criados:** `install.sh`, `tests/test_install.sh`
- **Arquivos modificados:** `lib/common.sh` (`prune_orphans`, `warn_if_diverged`, `warn_if_not_writable`, resumo), `DECISIONS.md` (ADR-008)
- **Pendências encaminhadas e tratadas:** REV-010 (dry-run sem permissão), REV-011 (aviso de destino divergente), REV-013 (links órfãos), aviso do `settings.json` no uninstall
- **Testes:** `test_install.sh` 16/16; `test_common.sh` 20/20; `test_modules.sh` 20/20; shellcheck sem avisos; 18/19 mutações detectadas (a sobrevivente era código morto, removido); dry-run no HOME real sem alterações (29 links, 28 backups, 0 divergentes, 0 erros).
- **Commit:** não realizado.
- **Revisão:** RVW-010 — CHANGES_REQUESTED. REV-017 (MEDIUM): `BACKUP_DIR` do ambiente desvia os backups para fora do HOME. REV-018 (LOW): `_DOTFILES_COMMON_LOADED` do ambiente quebra o script. REV-019 (LOW): aviso do settings no `--uninstall --dry-run` diz "foi removido". REV-020 (INFO): `sh install.sh` e verificação sem efeito no teste de `--packages`.
- **Correção do RVW-010:** REV-017/018 (`unset BACKUP_DIR _DOTFILES_COMMON_LOADED` no `install.sh`), REV-019 (aviso no condicional no dry-run), REV-020 (guarda contra `sh`; teste de ordem dos pacotes sem dry-run). `test_install.sh` 19/19; 5/5 mutações detectadas; dry-run real sem alterações.
- **Revisão da correção:** RVW-011 — APPROVED. Sem apontamentos novos.
