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
   Regressão provada: escreva o teste, reverta a correção temporariamente, confirme que o teste FALHA, restaure a correção e confirme que passa. Se não der para reverter, registre por quê.
3. Antes de editar: localize componentes, contratos e convenções; confirme versões das bibliotecas usadas (lockfile, documentação oficial se houver dúvida).
4. Implemente o necessário: nomes claros, reaproveitamento, erros tratados, entrada validada, autorização no servidor, sem N+1 nem dependência nova sem justificativa.
5. Teste com os comandos do projeto (o `session-context` lista os detectados): primeiro só os testes do que mudou, a suíte completa no fim. Falhou: ache a causa e corrija; nunca desabilite ou afrouxe teste. Registre falha preexistente.
6. Valide cada critério: PASS, FAIL, BLOCKED ou N/A justificado. Releia o `git diff`: alterações acidentais, e apague todo comentário que não seja docblock de tipagem (inclusive em testes). Sem emoji em código, docs e commits.

## Mudanças de escopo
Correção ligada à etapa: faça. Dependência imprevista ou mudança de arquitetura: pare essa parte e peça decisão. Funcionalidade nova: só sugira.

## Saída
`STATUS.md`: só o estado `IMPLEMENTED` (nunca `APPROVED`) e pendências abertas. `steps/STEP-nnn.md` (acrescente): arquivos, comandos com resultado, riscos e pontos de atenção para a revisão. FAIL ou BLOCKED em critério obrigatório impede `IMPLEMENTED`. Próximo passo: `/dev-review STEP-xxx`.
