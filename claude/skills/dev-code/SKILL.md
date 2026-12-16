---
name: dev-code
description: Implementa etapas de um roadmap aprovado, ou correções de achados de revisão e debug, com testes e rastreabilidade.
argument-hint: "[STEP-xxx, REV-xxx ou instrução]"
disable-model-invocation: true
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py code)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py code`

# dev-code — implementa o que foi aprovado

## Entrada
Roadmap `APPROVED` com critérios de aceitação. Sem roadmap ou sem aprovação: não implemente; diga o estado e indique `/dev-planning`. Exceção: correção de `REV`/`BUG` pedida pelo usuário, ou mudança de porte P que ele pedir para fazer direto (registre em `steps/`).

## Processo
1. Escolha a etapa: a pedida; senão a primeira `CHANGES_REQUESTED`; senão a `IN_PROGRESS`; senão a próxima `PENDING` com dependências concluídas. Uma etapa por vez. A etapa-alvo injetada já traz roadmap, registro e revisão: não releia o que veio inteiro; se o pedido for outra, ignore-a. Diga em poucas linhas o que vai fazer e os critérios.
2. Em `CHANGES_REQUESTED`, leia a revisão correspondente em `reviews/` e corrija só os `REV` abertos, com teste de regressão.
3. Antes de editar: localize componentes, contratos e convenções; confirme versões das bibliotecas usadas (lockfile, documentação oficial se houver dúvida).
4. Implemente o necessário: nomes claros, reaproveitamento, erros tratados, entrada validada, autorização no servidor, sem N+1 nem dependência nova sem justificativa.
5. Teste com os comandos do projeto (testes, lint, análise estática, build). Falhou: ache a causa e corrija; nunca desabilite ou afrouxe teste. Registre falha preexistente.
6. Valide cada critério: PASS, FAIL, BLOCKED ou N/A justificado. Revise o `git diff` atrás de alterações acidentais.

## Mudanças de escopo
Correção ligada à etapa: faça. Dependência imprevista ou mudança de arquitetura: pare essa parte e peça decisão. Funcionalidade nova: só sugira.

## Saída
`STATUS.md`: só o estado `IMPLEMENTED` (nunca `APPROVED`) e pendências abertas. `steps/STEP-nnn.md` (acrescente): arquivos, comandos com resultado, riscos e pontos de atenção para a revisão. FAIL ou BLOCKED em critério obrigatório impede `IMPLEMENTED`. Próximo passo: `/dev-review STEP-xxx`.
