---
name: dev-release
description: "Valida e prepara uma release: revisões, testes, migrations, dependências, configuração, changelog, deploy e rollback."
argument-hint: "[versão, branch ou ambiente]"
disable-model-invocation: true
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py release)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py release`

# dev-release — prepara, não publica

`READY` não é autorização. Tag, push, merge, deploy e migration em ambiente compartilhado exigem pedido explícito; nunca marque `AUTHORIZED` ou `DEPLOYED` sem confirmação.

## Processo
1. Versão (no padrão do projeto), commit de referência, ambiente e o que entra (`git log` desde a última tag).
2. Bloqueie (`BLOCKED`) se: etapa sem revisão aprovada, teste falhando, SEC crítico/alto aberto, ou árvore diferente do que foi revisado.
3. Rode testes, lint e build no commit que será liberado.
4. Migrations: locks, volume, compatibilidade com a versão anterior (expand-contract), reversão sem perda. Rollback de código não desfaz dados.
5. Dependências e lockfiles; variáveis novas (nome e finalidade, nunca o valor); workers, cron, filas, cache.
6. Deploy com os scripts que o projeto já tem (não invente infraestrutura): pré-checagens, backup, passos, health check, sinais de interrupção e rollback.

## Saída
`RELEASE.md` (itens 1–6, riscos residuais, parecer), changelog no local que o projeto usa (só mudanças confirmadas no histórico) e `STATUS.md`. Em porte P, registro de poucas linhas.
