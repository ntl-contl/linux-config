# STEP-001 — registro

## STEP-001 — registro de execução

- **Arquivos criados:** `.gitignore`
- **Arquivos modificados:** `docs/dev-workflow/ROADMAP.md` (status → APPROVED), `docs/dev-workflow/STATUS.md`, `docs/dev-workflow/REVIEW.md` (novo)
- **Diretórios:** não criados nesta etapa — git não versiona diretórios vazios e o protocolo proíbe documentos vazios; cada diretório nasce com o conteúdo do step correspondente.
- **Testes:** critério de aceitação do STEP-001 e TEST-012 (parcial) — ver `REVIEW.md`. Resultado: PASS.
- **Revisão:** RVW-001 — CHANGES_REQUESTED. REV-001 (MEDIUM, SECURITY): `.gitignore` não bloqueia `sessions/*.key`, `settings.local.json`, `projects/` e outros estados do Claude. REV-002 (LOW), REV-003 (INFO).
- **Correção:** `.gitignore` com lista de permissão em `claude/` (ADR-005); ver `REVIEW.md`.
- **Revisão:** RVW-002 — APPROVED. REV-001 a REV-003 resolvidos; REV-004 (INFO) encaminhado para STEP-008/STEP-009.
- **Commit:** não realizado (aguardando solicitação do usuário).
