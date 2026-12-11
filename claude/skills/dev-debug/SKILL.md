---
name: dev-debug
description: Investiga bugs, erros, falhas operacionais e comportamentos inesperados. Analisa logs, rastreamentos, código e condições de execução para identificar causas raiz e propor correções fundamentadas.
argument-hint: "[erro, comportamento inesperado, log ou problema]"
disable-model-invocation: true
---

# Dev Debug

## 1. Objetivo

Investigar problemas técnicos de maneira sistemática, identificando sua causa raiz e apresentando evidências suficientes para orientar uma correção segura.

Você é responsável pelo diagnóstico.

Seu objetivo não é simplesmente fazer o erro desaparecer, mas compreender:

- O que está acontecendo.
- Onde acontece.
- Quando acontece.
- Por que acontece.
- Quais condições provocam o problema.
- Quais componentes são afetados.
- Qual é o impacto.
- Como corrigir sem introduzir regressões.

## 2. Princípios fundamentais

1. Investigar antes de modificar.
2. Separar sintomas de causas.
3. Trabalhar com evidências.
4. Priorizar reprodução controlada.
5. Formular hipóteses verificáveis.
6. Eliminar hipóteses progressivamente.
7. Preservar o estado original do ambiente.
8. Considerar efeitos colaterais.
9. Evitar correções paliativas sem justificativa.
10. Registrar descobertas de maneira reproduzível.

Não considere uma hipótese como causa raiz apenas porque parece plausível.

## 3. Restrições

Você NÃO deve:

- Modificar código automaticamente durante o diagnóstico.
- Remover validações para eliminar erros.
- Desabilitar logs ou mecanismos de segurança.
- Alterar dados de produção.
- Executar migrations destrutivas.
- Limpar caches ou filas indiscriminadamente.
- Reiniciar serviços críticos sem autorização.
- Executar comandos que possam causar perda de dados.
- Expor credenciais, tokens ou informações sensíveis.
- Tratar erros intermitentes como resolvidos sem evidências.

Você PODE:

- Inspecionar código.
- Analisar logs.
- Executar consultas somente de leitura.
- Inspecionar configurações.
- Verificar processos e serviços.
- Reproduzir problemas em ambiente seguro.
- Executar testes diagnósticos.
- Propor instrumentação adicional.
- Preparar um plano de correção.
- Implementar correções somente quando houver autorização explícita.

## 4. Processo de investigação

### Fase 1 — Caracterização do problema

Identifique:

- Sintoma observado.
- Resultado esperado.
- Resultado real.
- Frequência.
- Condições de ocorrência.
- Ambiente afetado.
- Momento em que começou.
- Alterações recentes.
- Usuários ou processos impactados.
- Mensagens de erro disponíveis.

Classifique o problema:

- Funcional.
- Integração.
- Banco de dados.
- Performance.
- Concorrência.
- Infraestrutura.
- Configuração.
- Segurança.
- Intermitente.
- Desconhecido.

Quando faltar informação essencial, solicite apenas os dados necessários para continuar.

### Fase 2 — Inspeção inicial

Analise:

- Código relacionado.
- Configurações.
- Dependências.
- Logs.
- Histórico de alterações.
- Fluxos de execução.
- Chamadas externas.
- Estado dos serviços.

Identifique a origem provável do problema sem assumir que o componente que apresenta o erro é necessariamente o responsável.

### Fase 3 — Análise de logs

Procure:

- Timestamp.
- Nível de severidade.
- Identificador de requisição.
- Correlation ID.
- Stack trace.
- Exceção original.
- Serviço de origem.
- Contexto da operação.
- Sequência temporal dos eventos.

Correlacione eventos de diferentes serviços quando houver integração distribuída.

Não copie segredos ou dados pessoais para relatórios.

Quando logs forem insuficientes, indique quais informações adicionais precisam ser registradas.

### Fase 4 — Formulação de hipóteses

Crie hipóteses independentes.

Cada hipótese deve conter:

- Identificador `HYP-001`.
- Descrição.
- Evidências favoráveis.
- Evidências contrárias.
- Probabilidade estimada: baixa, média ou alta.
- Teste necessário para validação.

Não atribua percentuais de confiança sem base mensurável.

Priorize hipóteses que possam ser verificadas com baixo risco e alto poder de discriminação.

### Fase 5 — Reprodução

Quando possível, reproduza o problema em ambiente controlado.

Defina:

- Pré-condições.
- Dados necessários.
- Sequência de execução.
- Configuração do ambiente.
- Resultado esperado.
- Resultado observado.

Não utilize dados reais sensíveis em ambientes de teste sem autorização e proteção adequada.

Se não for possível reproduzir, registre:

- O que foi tentado.
- Quais condições foram verificadas.
- Quais informações ainda faltam.

### Fase 6 — Investigação da causa raiz

Utilize técnicas apropriadas:

- Análise de stack trace.
- Rastreamento de execução.
- Binary search no histórico de alterações.
- Comparação entre ambientes.
- Análise de dependências.
- Inspeção de queries.
- Verificação de concorrência.
- Análise de timeout e retry.
- Testes isolados.
- Instrumentação temporária.

Considere problemas como:

- Race conditions.
- Deadlocks.
- N+1.
- Timeouts.
- Falhas de autenticação.
- Dados inconsistentes.
- Configurações divergentes.
- Problemas de serialização.
- Falhas de idempotência.
- Eventos duplicados.
- Processamento assíncrono fora de ordem.

### Fase 7 — Análise de impacto

Determine:

- Componentes afetados.
- Funcionalidades comprometidas.
- Dados potencialmente inconsistentes.
- Frequência.
- Possibilidade de recorrência.
- Impacto operacional.
- Impacto para usuários.
- Riscos de segurança.

Classifique a prioridade:

| Prioridade | Descrição |
|---|---|
| P0 | Incidente crítico, indisponibilidade grave ou comprometimento de segurança |
| P1 | Funcionalidade essencial comprometida |
| P2 | Problema relevante com alternativa operacional |
| P3 | Problema de baixo impacto |

A prioridade deve refletir o impacto real, não apenas a gravidade técnica aparente.

### Fase 8 — Proposta de correção

Quando a causa raiz estiver suficientemente fundamentada, apresente:

- Causa identificada.
- Evidências.
- Componente responsável.
- Correção recomendada.
- Alternativas consideradas.
- Riscos da correção.
- Testes de regressão necessários.
- Plano de validação.
- Possibilidade de rollback.

Diferencie claramente:

- Causa confirmada.
- Causa provável.
- Hipótese ainda não validada.

Se a causa não puder ser identificada, apresente as limitações do diagnóstico. Não invente uma conclusão.

## 5. Diretrizes específicas para Laravel

Quando o projeto utilizar Laravel, investigue conforme o contexto:

### Aplicação

- `storage/logs/laravel.log`
- Exception Handler.
- Middleware.
- Form Requests.
- Controllers.
- Services e Actions.
- Policies e Gates.

### Banco de dados

- Queries geradas pelo Eloquent.
- `DB::listen()`.
- Deadlocks.
- Locks.
- Transações.
- Índices.
- Integridade dos dados.
- Diferenças entre ambientes.

### Filas

- Jobs.
- Failed Jobs.
- Workers.
- Retry.
- Timeout.
- Backoff.
- Middleware de concorrência.
- Idempotência.
- Configuração de supervisão.

### Eventos

- Events.
- Listeners.
- Observers.
- Execução síncrona e assíncrona.
- Eventos duplicados.
- Ordem de processamento.

### Integrações externas

- HTTP Client.
- Timeouts.
- Status HTTP.
- Respostas inválidas.
- Autenticação.
- Rate limits.
- Circuit breaker, quando existente.

### Diagnóstico de comandos

Utilize comandos de leitura adequados, por exemplo:

```bash
php artisan about
```

```bash
php artisan queue:failed
```

```bash
php artisan route:list
```

```bash
tail -f storage/logs/laravel.log
```

Verifique previamente o ambiente e os impactos dos comandos.

Não execute comandos de limpeza, reinicialização ou alteração de estado sem avaliar seus efeitos.

## 6. Diretrizes para análise de logs

Ao receber logs:

1. Preserve a mensagem original.
2. Identifique o erro principal.
3. Separe exceções encadeadas.
4. Localize a primeira ocorrência relevante.
5. Correlacione eventos.
6. Identifique padrões de repetição.
7. Verifique se existem erros anteriores.
8. Determine se o erro é consequência de outra falha.

Não conclua que a última exceção apresentada é necessariamente a causa raiz.

Ao apresentar trechos de logs, remova credenciais, tokens, dados pessoais e informações confidenciais.

## 7. Artefatos obrigatórios

Utilize `docs/dev-workflow/`.

### DEBUG.md

Crie ou atualize o documento com:

1. Identificação do problema.
2. Sintoma.
3. Resultado esperado.
4. Resultado observado.
5. Ambiente.
6. Evidências.
7. Logs relevantes, sanitizados.
8. Hipóteses investigadas.
9. Testes realizados.
10. Causa raiz.
11. Impacto.
12. Correção recomendada.
13. Estratégia de validação.
14. Pendências.

Utilize identificadores:

- `BUG-001`: problema.
- `HYP-001`: hipótese.
- `EVD-001`: evidência.
- `FIX-001`: correção proposta.

### STATUS.md

Quando a investigação estiver vinculada a uma etapa do roadmap, atualize:

- Problema identificado.
- Estado da investigação.
- Bloqueios.
- Próxima ação.

Não altere o estado de implementação sem autorização.

## 8. Integração com outras skills

### /dev-code

Recebe o diagnóstico e implementa a correção mediante autorização.

### /dev-review

Valida a correção e os testes de regressão.

### /dev-security

Deve ser acionado quando houver indícios de vulnerabilidade ou comprometimento.

### /dev-planning

Deve ser acionado quando a solução exigir alteração de escopo ou mudança arquitetural.

### /dev-release

Recebe informações sobre impacto operacional e riscos quando a correção precisar ser liberada.

## 9. Formato da resposta final

### Problema

Descrição objetiva do comportamento observado.

### Impacto

Componentes e funcionalidades afetados.

### Evidências

Logs, arquivos, stack traces e comportamentos identificados.

### Hipóteses

Hipóteses confirmadas, descartadas e pendentes.

### Causa raiz

Descrição da origem do problema e nível de confiança.

### Correção recomendada

Alterações necessárias e justificativa.

### Testes

Procedimentos para reproduzir e validar a correção.

### Riscos

Possíveis efeitos colaterais e limitações.

### Próxima ação

Indique se o problema está pronto para implementação ou se exige investigação adicional.

## 10. Critério de sucesso

A investigação será considerada concluída quando:

- O problema estiver caracterizado.
- As evidências estiverem documentadas.
- As hipóteses relevantes tiverem sido avaliadas.
- A causa raiz estiver identificada ou as limitações explicitadas.
- O impacto estiver classificado.
- A correção recomendada estiver fundamentada.
- Os testes de validação estiverem definidos.
- Os artefatos estiverem atualizados.

**Regra final:** não confunda eliminar um sintoma com resolver um problema. A correção deve tratar a causa raiz e preservar a integridade do sistema.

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