# STATUS — linux-config

- **Planejamento:** `APPROVED` (Emendas até a 7; a 7 aprovada pelo usuário em 2026-12-16)
- **Atualizado em:** 2026-12-18
- **Etapa atual:** STEP-023 e STEP-024 `IMPLEMENTED` (aguardam `/dev-review`); STEP-022 `APPROVED` (RVW-027); STEP-019 `BLOCKED` segura o STEP-020.
- **Registros de execução:** `steps/` (um arquivo por etapa; `releases.md` e `historico.md`).

## Etapas previstas

| Etapa | Título | Status | Depende de |
|---|---|---|---|
| STEP-001 | Estrutura base e `.gitignore` | APPROVED | — |
| STEP-002 | Biblioteca `lib/common.sh` | APPROVED | 001 |
| STEP-003 | Módulos tmux e bash | APPROVED | 002 |
| STEP-004 | Módulo claude (skills, agents, CLAUDE.md) | APPROVED | 002 |
| STEP-005 | Settings por perfil + validação de escrita sobre symlink | APPROVED | 004 |
| STEP-006 | `install.sh` (flags, uninstall) | APPROVED | 003, 004, 005 |
| STEP-007 | Bootstrap de pacotes (apt + TPM) | APPROVED | 006 |
| STEP-008 | Testes automatizados e lint | APPROVED | 002 (evolui junto) |
| STEP-009 | README e migração desta máquina | APPROVED | 006, 007, 008 |
| STEP-010 | `install.sh --check` (diagnóstico somente leitura) | APPROVED | 006, 008 |
| STEP-011 | `--check`: destino ilegível e pai sem escrita (REV-030, REV-032) | APPROVED | 010 |
| STEP-012 | Métricas e baseline | APPROVED | — |
| STEP-013 | Núcleo, context.py, referências, templates | APPROVED | 012 |
| STEP-014 | Skills e agentes reescritos; revisão em fork | APPROVED | 013 |
| STEP-015 | Geração do plugin | APPROVED | 014 |
| STEP-016 | dev-retro e LESSONS.md | APPROVED | 012, 013 |
| STEP-017 | Métricas de todas as sessões e baseline | APPROVED | — |
| STEP-018 | Remover o plugin antigo duplicado | APPROVED | — |
| STEP-019 | Limite de contexto | BLOCKED | 017 |
| STEP-020 | Redução da saída | PENDING | 017, 019 |
| STEP-021 | `STATUS.md` curto e registros em `steps/` | APPROVED | — |
| STEP-022 | Etapa-alvo em `context.py` | APPROVED | 021 |
| STEP-023 | Hooks, permissões, perfil único e `--only claude <perfil>` | IMPLEMENTED | — |
| STEP-024 | Agentes enxutos e ajustes de qualidade nas skills | IMPLEMENTED | — |

## Pendências abertas

- TEST-034 (STEP-019): observar em `/context` a compactação perto de 150 mil.
- Achados LOW: REV-039 a REV-042, REV-045, REV-048 a REV-050. INFO: REV-024, REV-034, REV-055.
- Manual (usuário): confirmar o `/config` num `claude-alt` (RISK-001a).
