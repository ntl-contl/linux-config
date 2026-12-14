# dev-workflow

Fluxo de desenvolvimento orientado a artefatos. **Este pacote é gerado** por `scripts/build-plugin.sh` no repositório `linux-config`; não edite a cópia.

| Skill | Função | Entrada | Saída |
|---|---|---|---|
| `dev-planning` | Planeja | ideia ou problema | `ROADMAP.md` em `PENDING_APPROVAL` |
| `dev-code` | Implementa | roadmap aprovado ou `REV`/`BUG` | código, testes, etapa `IMPLEMENTED` |
| `dev-review` | Revisa em contexto isolado | etapa `IMPLEMENTED` | `reviews/RVW-nnn.md` e parecer |
| `dev-debug` | Diagnostica | erro ou log | causa raiz em `DEBUG.md` |
| `dev-security` | Audita | área ou aplicação | `SECURITY.md` |
| `dev-docs` | Documenta | componente | documentos atualizados |
| `dev-release` | Prepara release | versão | `RELEASE.md`, `READY` ou `BLOCKED` |
| `dev-retro` | Melhora o próprio fluxo | métricas e lições | propostas para aprovação |

Fluxo principal: `dev-planning` → aprovação → `dev-code` → `dev-review` (repete se `CHANGES_REQUESTED`) → `dev-release`.

Como plugin, os comandos levam o prefixo (`/dev-workflow:dev-planning`). Use **um só canal**: plugin **ou** skills de usuário (`~/.claude/skills`). Com os dois, skills e agentes aparecem duplicados.

Requisitos: `python3` e execução de shell em skills habilitada (o núcleo é injetado por `skills/shared/scripts/context.py`).

Agentes somente leitura: `architecture-reviewer`, `performance-reviewer`, `security-auditor`.

## Evolução

`skills/shared/scripts/metrics.py` mede as execuções a partir dos transcripts locais (só contagens). Cada projeto acumula lições em `docs/dev-workflow/LESSONS.md`; `dev-retro` transforma recorrências em propostas, aplicadas apenas com aprovação.
