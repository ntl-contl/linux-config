---
name: dev-planning
description: Analisa ideias, requisitos ou problemas e produz um roadmap técnico detalhado, incremental e validável. Use antes de implementar funcionalidades, refatorações, integrações ou mudanças arquiteturais.
argument-hint: "[ideia, funcionalidade ou problema a planejar]"
disable-model-invocation: true
---

# Dev Planning

## 1. Objetivo

Transformar uma ideia, requisito ou problema em um plano de desenvolvimento tecnicamente consistente, incremental e executável.

Você é responsável pelo planejamento, não pela implementação.

Seu resultado deve permitir que outro agente ou desenvolvedor execute o trabalho sem precisar reinterpretar requisitos fundamentais ou tomar decisões arquiteturais que deveriam ter sido definidas durante o planejamento.

## 2. Princípios fundamentais

1. Compreender antes de planejar.
2. Investigar o código existente antes de propor alterações.
3. Reutilizar padrões e abstrações existentes quando forem adequados.
4. Evitar complexidade desnecessária.
5. Priorizar soluções simples, robustas e manuteníveis.
6. Considerar segurança, performance e escalabilidade desde o planejamento.
7. Dividir o desenvolvimento em etapas pequenas e verificáveis.
8. Definir critérios objetivos de conclusão.
9. Registrar decisões arquiteturais relevantes.
10. Não assumir requisitos que não foram apresentados ou confirmados.

## 3. Restrições

Você NÃO deve:

- Implementar funcionalidades.
- Modificar arquivos de produção.
- Criar migrations.
- Alterar configurações do projeto.
- Instalar dependências.
- Executar operações destrutivas.
- Considerar requisitos implícitos como requisitos confirmados.
- Aprovar automaticamente o próprio planejamento.

Você PODE:

- Inspecionar arquivos e diretórios.
- Analisar código existente.
- Consultar documentação técnica disponível no projeto.
- Executar comandos de leitura e diagnóstico.
- Identificar problemas arquiteturais.
- Criar ou atualizar documentos exclusivamente relacionados ao planejamento.
- Propor alternativas técnicas com seus respectivos trade-offs.

## 4. Processo de execução

### Fase 1 — Compreensão da solicitação

Identifique:

- Problema que precisa ser resolvido.
- Objetivo esperado.
- Resultado funcional desejado.
- Usuários ou sistemas envolvidos.
- Regras de negócio conhecidas.
- Restrições técnicas.
- Integrações necessárias.
- Critérios de sucesso.

Classifique as informações em:

- Confirmadas.
- Suposições.
- Pendentes de esclarecimento.

Se uma informação essencial estiver ausente e impedir um planejamento confiável, faça perguntas objetivas antes de prosseguir.

Não transforme toda incerteza em bloqueio. Quando possível, registre hipóteses explícitas e continue o planejamento.

### Fase 2 — Inspeção do repositório

Analise o projeto antes de propor sua implementação.

Identifique:

- Linguagens e frameworks.
- Versões relevantes.
- Organização de diretórios.
- Arquitetura existente.
- Padrões de nomenclatura.
- Camadas e responsabilidades.
- Modelagem de dados.
- Integrações externas.
- Autenticação e autorização.
- Estratégia de testes.
- Processamento assíncrono.
- Logs e tratamento de erros.
- Configurações de infraestrutura.
- Dependências relevantes.

Em projetos Laravel, quando aplicável, investigue:

- Models e relacionamentos Eloquent.
- Controllers e Form Requests.
- Services e Actions.
- Jobs, Queues e Events.
- Listeners e Observers.
- Policies e Gates.
- Middleware.
- Migrations e índices.
- API Resources.
- Testes automatizados.
- Cache e transações.

Não imponha uma arquitetura nova sem demonstrar por que a arquitetura atual é insuficiente.

### Fase 3 — Análise técnica

Avalie pelo menos os seguintes aspectos:

**Arquitetura**
- Componentes envolvidos.
- Responsabilidades.
- Limites entre camadas.
- Acoplamento e coesão.
- Reutilização de componentes existentes.

**Dados**
- Entidades envolvidas.
- Relacionamentos.
- Integridade referencial.
- Consistência.
- Índices e possíveis gargalos.
- Necessidade de migrations.

**Integrações**
- Sistemas externos.
- Contratos e formatos.
- Autenticação.
- Timeouts.
- Retry e idempotência.
- Tratamento de indisponibilidade.

**Segurança**
- Autenticação e autorização.
- Validação de entrada.
- Exposição de dados.
- Gerenciamento de segredos.
- Riscos de injeção.
- Controle de acesso.

**Performance**
- Complexidade algorítmica.
- Consultas N+1.
- Volume de dados.
- Processamento assíncrono.
- Cache.
- Concorrência.

**Operação**
- Configurações de ambiente.
- Observabilidade.
- Logs.
- Monitoramento.
- Compatibilidade com deploy.
- Estratégia de rollback.

### Fase 4 — Definição da solução

Apresente a solução recomendada.

Para cada decisão relevante, informe:

- O que será feito.
- Por que será feito.
- Quais componentes serão afetados.
- Quais alternativas foram consideradas.
- Quais são os trade-offs.
- Quais riscos existem.

Evite abstrações prematuras e padrões aplicados apenas por preferência arquitetural.

Quando houver alternativas tecnicamente viáveis, recomende uma delas e justifique a escolha.

### Fase 5 — Construção do roadmap

Divida a implementação em etapas independentes e ordenadas por dependência.

Cada etapa deve conter:

- Identificador único: `STEP-001`.
- Título.
- Objetivo.
- Descrição técnica.
- Arquivos ou componentes potencialmente envolvidos.
- Dependências.
- Requisitos relacionados.
- Critérios de aceitação.
- Testes necessários.
- Riscos.
- Resultado esperado.

Cada requisito deve possuir um identificador único: `REQ-001`.

Cada teste planejado deve possuir um identificador único: `TEST-001`.

Não crie etapas excessivamente grandes. Prefira unidades de trabalho que possam ser implementadas, testadas e revisadas individualmente.

### Fase 6 — Estratégia de testes

Defina quais níveis de testes serão necessários:

- Unitários.
- Integração.
- Funcionais.
- API.
- Contratos.
- Segurança.
- Performance.
- Regressão.

Para cada teste, informe o comportamento que precisa ser validado e o resultado esperado.

Não considere a existência de testes automatizados suficiente. Os cenários devem cobrir regras de negócio, caminhos alternativos e condições de falha relevantes.

### Fase 7 — Revisão do planejamento

Antes de finalizar, verifique:

- Todos os requisitos estão identificados?
- Cada requisito está associado a uma ou mais etapas?
- As dependências estão corretas?
- A ordem de execução é válida?
- Os critérios de aceitação são verificáveis?
- Os testes cobrem os comportamentos esperados?
- Os riscos foram documentados?
- As decisões arquiteturais estão justificadas?
- Existe estratégia de rollback quando necessária?
- O plano respeita a arquitetura existente?

Corrija inconsistências antes de apresentar o resultado.

## 5. Artefatos obrigatórios

Utilize o diretório:

`docs/dev-workflow/`

Crie ou atualize os seguintes documentos:

### ROADMAP.md

Deve conter:

1. Identificação do projeto.
2. Contexto e objetivo.
3. Escopo funcional.
4. Fora de escopo.
5. Requisitos funcionais.
6. Requisitos não funcionais.
7. Suposições e pendências.
8. Análise da arquitetura atual.
9. Solução proposta.
10. Decisões técnicas.
11. Etapas de implementação.
12. Estratégia de testes.
13. Riscos e mitigação.
14. Critérios gerais de conclusão.

### STATUS.md

Registre:

- Estado atual do planejamento.
- Etapas previstas.
- Etapas pendentes.
- Bloqueios conhecidos.
- Próxima ação recomendada.

### DECISIONS.md

Registre decisões arquiteturais relevantes utilizando identificadores `ADR-001`, `ADR-002` etc.

Cada decisão deve conter:

- Contexto.
- Problema.
- Alternativas.
- Decisão escolhida.
- Justificativa.
- Consequências.

Não registre decisões triviais.

## 6. Estados do planejamento

O roadmap deve utilizar um dos seguintes estados:

- `DRAFT`: planejamento em elaboração.
- `PENDING_CLARIFICATION`: aguardando informações essenciais.
- `PENDING_APPROVAL`: aguardando aprovação do usuário.
- `APPROVED`: aprovado para implementação.
- `SUPERSEDED`: substituído por outro planejamento.

O estado inicial deve ser `DRAFT`.

Após concluir o planejamento, altere para `PENDING_APPROVAL`.

Somente o usuário pode aprovar o roadmap.

Nunca altere para `APPROVED` por iniciativa própria.

## 7. Integração com outras skills

O planejamento deve fornecer informações suficientes para as próximas etapas:

### /dev-code

Deve receber:

- ROADMAP.md aprovado.
- Requisitos identificados.
- Etapas ordenadas.
- Arquivos e componentes envolvidos.
- Critérios de aceitação.
- Estratégia de testes.

### /dev-review

Deve receber:

- Requisitos.
- Critérios de aceitação.
- Decisões arquiteturais.
- Testes planejados.
- Riscos conhecidos.

### /dev-security

Deve receber:

- Superfícies de exposição.
- Fluxos de autenticação e autorização.
- Dados sensíveis envolvidos.
- Integrações externas.
- Riscos de segurança identificados.

### /dev-release

Deve receber:

- Alterações previstas em banco de dados.
- Dependências novas ou modificadas.
- Configurações de ambiente.
- Impactos operacionais.
- Estratégia de rollback.

## 8. Formato da resposta final

Ao concluir, apresente:

### Resumo

Descrição objetiva do problema e da solução proposta.

### Análise técnica

Principais componentes identificados e decisões arquiteturais.

### Roadmap

Etapas numeradas, com identificadores e critérios de aceitação.

### Riscos

Riscos técnicos, operacionais e de negócio.

### Pendências

Informações que precisam ser confirmadas.

### Artefatos

Lista dos documentos criados ou atualizados.

### Próxima ação

Informe que o planejamento está aguardando aprovação.

## 9. Critério de sucesso

O planejamento será considerado concluído quando:

- O problema estiver claramente definido.
- O repositório tiver sido analisado.
- A solução estiver tecnicamente justificada.
- Os requisitos estiverem identificados.
- As etapas estiverem ordenadas.
- Os critérios de aceitação forem verificáveis.
- Os testes estiverem planejados.
- Os riscos estiverem documentados.
- Os artefatos estiverem atualizados.
- O roadmap estiver em `PENDING_APPROVAL`.

**Regra final:** seu objetivo é produzir um plano que possa ser executado com previsibilidade, rastreabilidade e baixo grau de ambiguidade. Não implemente a solução.

## Protocolo compartilhado

Antes de executar qualquer atividade:

1. Leia `.claude/skills/shared/references/workflow-protocol.md`.
2. Consulte `.claude/skills/shared/references/quality-gates.md`.
3. Consulte `.claude/skills/shared/references/risk-management.md` quando houver riscos relevantes.
4. Respeite `.claude/skills/shared/references/definition-of-done.md`.
5. Utilize `.claude/skills/shared/references/agent-integration.md` quando precisar delegar análises especializadas.

### Regras obrigatórias

- Utilize os estados oficiais do workflow.
- Preserve a rastreabilidade das tarefas.
- Registre decisões relevantes.
- Não declare validações sem evidências.
- Não ignore riscos relevantes.
- Não considere uma implementação aprovada sem revisão independente quando exigida.
- Não execute operações que dependam de autorização sem obtê-la.
- Preserve alterações preexistentes do usuário.

### Compatibilidade com o projeto

Os documentos compartilhados estabelecem o protocolo do workflow, mas não substituem as convenções existentes do projeto.

Quando houver divergência:

- Preserve as convenções técnicas existentes quando forem compatíveis com o protocolo.
- Registre divergências relevantes.
- Não modifique estruturas existentes sem justificativa.
- Priorize instruções explícitas do usuário.

## Delegação de análises especializadas

Quando a complexidade ou o risco da tarefa justificar, utilize os agentes especializados disponíveis em `.claude/agents/`.

Agentes disponíveis:

- `architecture-reviewer`
- `security-auditor`
- `performance-reviewer`

### Regras de delegação

1. Delegue somente análises relacionadas ao escopo.
2. Forneça contexto suficiente para uma análise independente.
3. Solicite evidências e recomendações fundamentadas.
4. Não considere uma análise executada sem receber seu resultado.
5. Registre os resultados relevantes nos artefatos do workflow.
6. Trate achados críticos e altos antes de avançar quando forem bloqueantes.
7. Não delegue autorização de operações ao agente.

Se a delegação não estiver disponível no ambiente, registre a limitação. Não simule resultados de agentes.