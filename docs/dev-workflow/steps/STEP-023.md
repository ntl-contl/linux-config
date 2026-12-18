# STEP-023 — registro

## Execução (2026-12-18)
- **Arquivos:** `claude/hooks/*.sh` (5 novos), `claude/settings.json` (substitui `profiles/*/settings.json`), `modules/claude.sh`, `install.sh`, `.gitignore`, `claude/skills/{dev-code,dev-debug}/SKILL.md`, `shared/core.md`, `shared/references/laravel.md`, `packages/apt.txt`, `README.md`, `CHANGELOG.md`, testes (`test_modules`, `test_install`, `test_packages`, `test_security`, `helpers`).
- **Comandos:** `./tests/run.sh` → 6 suítes e shellcheck OK, rc 0; `install.sh --only claude` e `--only claude terminal` no HOME real → 0 erros.
- **Critérios:** PASS hooks bloqueiam e liberam (guard-git, guard-secrets, post-edit, stop-check, session-context); PASS todo hook do `settings.json` existe e é executável; PASS perfil sem nome vai para `~/.claude`, nome inválido rc 2; PASS `core.md` ≤ 4500 bytes.
- **Para a revisão:** `guard-git.sh` separa comandos por `;`, `&&`, `||`, `|` com regex (aspas com esses símbolos podem dar falso positivo; testado só o caso permitido); `post-edit-check.sh` roda pint com timeout de 20 s; `permissions.deny` de leitura não cobre `cat .env` via Bash; hooks exigem `jq`; testes que usam dois perfis passam `default terminal` explicitamente.
- **Não medido:** efeito dos hooks em latência e em tokens.
