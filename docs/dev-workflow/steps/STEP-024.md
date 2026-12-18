# STEP-024 — registro

## Execução (2026-12-18)
- **Arquivos:** `claude/agents/*.md` (3), `claude/skills/{dev-code,dev-debug,dev-docs,dev-planning,dev-review,dev-security}/SKILL.md`, `ROADMAP.md`, `STATUS.md`, `CHANGELOG.md`.
- **Comandos:** `./tests/run.sh` → 6 suítes e shellcheck OK, rc 0.
- **Mudanças:** bloco "Regras"/"Resposta" dos agentes condensado (cerca de 1,8 KB para 1,4 KB cada, lente própria intacta); `dev-review` chama os três agentes em paralelo em porte G e exige comando e resultado no relatório; `dev-security` delega ao `security-auditor` e perde checklist repetido; `dev-planning` exige comando ou observação por critério; `dev-code` roda primeiro os testes do que mudou; `effort` por skill.
- **Critérios:** PASS agentes menores sem perder o formato; PASS skills ≤ 4500 bytes; PASS suíte.
- **Para a revisão:** o campo `effort` em skills não foi confirmado na documentação do Claude Code (só aparece em agentes nos exemplos locais); se ignorado, é inócuo. A chamada paralela dos agentes no `dev-review` roda em `context: fork`, e o efeito em tokens não foi medido.
