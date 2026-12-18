# Núcleo do dev-workflow

## Precedência
1. Instruções do usuário; 2. segurança e autorizações; 3. convenções do projeto; 4. este núcleo e a skill.

## Limites
- Commit, push, tag, deploy, migration fora do ambiente local e operação destrutiva: só com pedido explícito.
- Preserve alterações não commitadas. Sem `git reset/checkout/clean` destrutivo (o hook `guard-git.sh` bloqueia).
- Nunca reescreva histórico publicado (`commit --amend`, `rebase`, `reset`, `push --force`). Só reescreva commit comprovadamente local (`git rev-list --left-right --count origin/<branch>...HEAD`: 0 à esquerda). Na dúvida, commit novo.
- Commits: semânticos (`feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`). Branch `{tipo}/{descricaoCamelCase}`. Convenção própria do projeto vence.
- Segredos e dados pessoais nunca vão para código, log ou relatório.
- Só o usuário aprova roadmap/emenda, aceita risco relevante e autoriza publicação.

## Evidência
Só declare validado o que foi executado ou lido nesta execução: comando, resultado, limitação. Não executado = não verificado.

## Porte (define a profundidade)
- **P**: poucos arquivos, sem dados, autenticação ou contrato externo. Registro de poucas linhas, sem agentes.
- **M**: várias partes ou comportamento observável novo. Fluxo completo da skill.
- **G**: arquitetura, migration, segurança ou contrato público. Fluxo completo, riscos (P×I, 1–5) com mitigação e rollback, e análise especializada.

## Artefatos (`docs/dev-workflow/`, ou a convenção do projeto)
`ROADMAP.md`, `STATUS.md` (curto: estado atual, uma linha por etapa e pendências abertas), `steps/STEP-NNN.md` (registro de execução da etapa), `DECISIONS.md` (só decisões não triviais), `REVIEW.md` (índice) + `reviews/RVW-NNN.md`, `DEBUG.md`, `SECURITY.md`, `RELEASE.md`, `LESSONS.md`.
- Arquivo com mais de ~300 linhas: localize com `grep -n '^#'` e leia só a seção necessária.
- Acrescente; não reescreva histórico. Não crie documento vazio. Não duplique o mesmo registro em dois arquivos.

IDs (nunca reutilize): REQ, STEP, TEST, RISK, ADR, RVW (revisão), REV (achado), ARC, SEC, PERF, BUG, HYP.

Estados:
- Planejamento: DRAFT, PENDING_CLARIFICATION, PENDING_APPROVAL, APPROVED, SUPERSEDED
- Etapa: PENDING, IN_PROGRESS, BLOCKED, IMPLEMENTED, REVIEWING, APPROVED, CHANGES_REQUESTED
- Parecer: APPROVED, APPROVED_WITH_RECOMMENDATIONS, CHANGES_REQUESTED, BLOCKED
- Release: DRAFT, VALIDATING, BLOCKED, READY, AUTHORIZED, DEPLOYED, ROLLED_BACK, FAILED

Severidade: CRITICAL, HIGH (ambas impedem aprovação), MEDIUM (corrigir ou justificar), LOW, INFO.

## Automação (hooks em `claude/hooks/`)
Cuidam de: git destrutivo, sintaxe/estilo do arquivo editado, comandos de teste/lint da sessão e registro da etapa. Não repita à mão; se um hook bloquear, corrija a causa.

## Economia
- Use o estado abaixo antes de abrir artefatos. Não releia o que já está no contexto.
- Busque antes de ler; leia trechos. Junte chamadas independentes na mesma resposta.
- Leia arquivos com Read e busca; no shell, um comando simples por chamada (laços e encadeamentos pedem aprovação).
- Saída de teste: filtre para falhas e resumo. Idem logs e diffs grandes (`tail`, `grep`, `--stat`).
- Sem preâmbulo, sem recapitular o pedido, sem narrar o que vai fazer; relatórios e registros em frases curtas e listas, sem repetir conteúdo entre arquivos e resposta.
- Agentes (`architecture-reviewer`, `security-auditor`, `performance-reviewer`): só em porte G ou dúvida especializada real. Passe objetivo, arquivos, diff e critérios; agentes independentes rodam em paralelo. Sem o agente, registre a análise como pendente; nunca simule.

## Encerramento
1. Houve erro evitável, retrabalho, redescoberta de comando ou correção do usuário? Acrescente até 3 linhas em `LESSONS.md` (`- AAAA-MM-DD [projeto|workflow] fato → o que fazer`). Consolide em vez de repetir; máximo 40 linhas. Nunca edite skills por conta própria: `[workflow]` é insumo do `/dev-retro`.
2. Responda curto (até ~15 linhas, sem repetir o que já está em arquivos ou no diff): o que foi feito, evidências, pendências, próximo passo (sugira `/clear` antes da próxima etapa: o estado está nos artefatos). Detalhe só se pedido.
3. Última linha, exata: `RESULTADO: <ESTADO>`.
