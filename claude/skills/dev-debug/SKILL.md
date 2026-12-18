---
name: dev-debug
description: Investiga bugs, falhas e comportamentos inesperados até a causa raiz, com evidência, e propõe a correção.
argument-hint: "[erro, log ou comportamento]"
disable-model-invocation: true
effort: high
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py debug)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py debug`

# dev-debug — diagnostica antes de mudar

Não altere código nem estado (dados, cache, filas, serviços) sem autorização. Sanitize logs.

## Processo
1. Caracterize: esperado × observado, ambiente, frequência, desde quando, mudanças recentes (`git log`). Peça só o dado que falta.
2. Leia o erro original e o primeiro evento relevante; a última exceção costuma ser consequência.
3. Hipóteses (`HYP-nnn`) com o teste que as separa; comece pelas baratas e discriminantes. Histórico longo: `git bisect`.
4. Reproduza em ambiente seguro, de preferência com um teste que falhe (esse teste é a regressão: o `/dev-code` deve prová-lo revertendo a correção). Sem reprodução, diga o que tentou.
5. Declare a causa como **confirmada**, **provável** ou **não identificada**. Não invente conclusão.
6. Impacto: P0 (indisponibilidade/segurança), P1 (essencial), P2 (há contorno), P3 (menor). Indício de invasão: indique `/dev-security`.

## Saída
`DEBUG.md` (`BUG-nnn`: sintoma, evidências, hipóteses descartadas, causa, correção proposta, teste de regressão, rollback). Em porte P, basta a resposta. A correção é do `/dev-code`, salvo se o usuário pedir aqui.
