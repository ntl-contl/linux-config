# STEP-007 — registro

## STEP-007 — registro de execução

- **Arquivos criados:** `packages/apt.txt`, `scripts/install-packages.sh`, `tests/test_packages.sh`, `tests/container/test017_ubuntu.sh`
- **Arquivos modificados:** `install.sh` (fase `--plugins` depois dos links), `tests/test_install.sh` (script falso distingue as fases), `DECISIONS.md` (ADR-009)
- **Testes:** `test_packages.sh` 20/20; `test_install.sh` 19/19; `test_common.sh` 20/20; `test_modules.sh` 20/20; shellcheck sem avisos; 12/12 mutações; **TEST-017 em container Ubuntu 24.04: 22/22** (pacotes, TPM, `tmux-wifi`, links, tmux e bash funcionando, idempotência, suítes dentro do container).
- **O-1:** resolvido para quem usa `--packages` (TPM instalado).
- **Commit:** não realizado.
- **Revisão:** RVW-012 — APPROVED. Caminho com `sudo` real validado em container. REV-021 (LOW): `PACKAGES_FILE`/`TPM_REPO` do ambiente passam pelo `install.sh`. REV-022 (LOW): ramo "plugins não instalados por erro nos links" sem teste. Ambos → STEP-008.
