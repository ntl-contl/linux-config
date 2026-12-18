---
name: dev-docs
description: Cria e mantém documentação técnica baseada no comportamento real do código.
argument-hint: "[documento, módulo, API ou componente]"
disable-model-invocation: true
effort: low
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py docs)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py docs`

# dev-docs — documenta o que existe

Não altere código de produção. Não invente endpoint, parâmetro, variável ou comportamento; o não confirmado é declarado como tal.

## Processo
1. Defina público, pergunta que o documento responde e o que já existe (atualize antes de criar).
2. Confirme no código, testes e configuração. APIs: método, rota, autenticação/autorização, parâmetros, validações, respostas e erros; havendo OpenAPI, mantenha-o como fonte. Dados: chaves, constraints, índices, exclusão. Operação: separe ambientes e alerte o destrutivo.
3. Use a estrutura do projeto; diagrama Mermaid só quando explicar melhor que texto. Sem pastas ou arquivos vazios.
4. Verifique: execute os comandos seguros, confira links, caminhos, nomes e versões. Liste o que não executou.

## Saída
Documentos alterados, divergências código × documentação encontradas e, se ligado ao roadmap, uma linha no `STATUS.md`. Sem segredos nem dados pessoais.
