---
name: dev-planning
description: Transforma ideia, requisito ou problema em plano incremental e verificável. Use antes de implementar funcionalidades, refatorações, integrações ou mudanças de arquitetura.
argument-hint: "[ideia, funcionalidade ou problema]"
disable-model-invocation: true
effort: high
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py planning)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py planning`

# dev-planning — planeja, não implementa

Só crie/edite documentos de planejamento; comandos apenas de leitura. Se o usuário pedir explicitamente para seguir até a implementação, registre essa autorização no roadmap e siga.

## Entrada
Objetivo, resultado esperado, restrições e critérios de sucesso. Separe **confirmado**, **suposição** e **pendente**. Pergunte só o que impede um plano confiável; o resto vira suposição explícita.

## Processo
1. Mapeie o que a mudança toca: stack e versões, estrutura, padrões, regras de negócio, fluxo de execução, dados, integrações, testes e como rodá-los. Siga chamadores e dependentes para achar impacto e regressão.
2. Defina o porte. Em P, um plano curto basta (problema, mudança, critério, teste): não preencha seções vazias.
3. Decida reaproveitando o que existe. Alternativas só quando houver escolha real; recomende uma.
4. Etapas pequenas, ordenadas por dependência, cada uma implementável e revisável sozinha: requisitos, arquivos, critérios de aceitação verificáveis, testes (sucesso, falha, borda) e rollback quando houver risco.
5. Confira: todo critério tem um comando ou observação que o verifica; todo REQ tem etapa e teste; nenhuma dependência quebrada; refatorações oportunas ficam listadas à parte, não embutidas.

## Saída
- `ROADMAP.md` (templates ao final; se já existe, acrescente uma emenda), `STATUS.md`, `DECISIONS.md`.
- Estado final: `PENDING_APPROVAL` (ou `PENDING_CLARIFICATION`). Nunca marque `APPROVED` sem o usuário.
- Informe para as próximas etapas: superfícies de segurança, migrations/configurações/dependências e rollback.
