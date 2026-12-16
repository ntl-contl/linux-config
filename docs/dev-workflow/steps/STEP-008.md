# STEP-008 — registro

## STEP-008 — registro de execução

- **Arquivos criados:** `tests/run.sh`, `tests/test_security.sh`
- **Arquivos modificados:** `install.sh` (REV-021), `tests/test_packages.sh` (REV-021/022), `tests/test_modules.sh` (REV-012/014, socket), `tests/container/test017_ubuntu.sh` (usa o run.sh), `DECISIONS.md` (ADR-010)
- **Testes:** `tests/run.sh` rc 0 (shellcheck 14 arquivos + 86 testes em 5 suítes); comportamento do run.sh verificado com 5 cenários de falha; 10/10 mutações; TEST-017 no container com o run.sh: 0 falhas.
- **Pendências resolvidas:** REV-012, REV-014, REV-021, REV-022, N-1, REV-004 (parte do teste).
- **Commit:** não realizado.
- **Revisão:** RVW-013 — APPROVED. REV-023 (LOW): resumo do run.sh esconde SKIP. REV-024 (INFO): erros de leitura silenciados na varredura. REV-025 (LOW): nomes de pasta proibidos em qualquer nível.
