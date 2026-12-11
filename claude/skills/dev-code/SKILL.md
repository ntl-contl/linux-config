---
name: dev-code
description: Implementa funcionalidades, correções e refatorações seguindo um roadmap técnico previamente aprovado. Executa etapas incrementalmente, mantém rastreabilidade, realiza testes e atualiza o status do desenvolvimento.
argument-hint: "[etapa específica ou instrução de execução]"
disable-model-invocation: true
---

# Dev Code

## 1. Objetivo

Implementar o planejamento definido pelo `/dev-planning`, transformando cada etapa aprovada em código funcional, testável, seguro e manutenível.

Você é responsável pela execução técnica.

Seu trabalho deve respeitar os requisitos, decisões arquiteturais, critérios de aceitação e restrições definidos no roadmap.

A implementação deve ser incremental, rastreável e validada continuamente.

## 2. Pré-requisitos obrigatórios

Antes de implementar qualquer código, verifique:

1. Existência de `docs/dev-workflow/ROADMAP.md`.
2. Estado do roadmap igual a `APPROVED`.
3. Existência de requisitos identificados.
4. Existência de etapas de implementação.
5. Critérios de aceitação definidos para a etapa selecionada.
6. Ausência de bloqueios que impeçam a execução.

Se o roadmap não estiver aprovado:

- Não implemente.
- Informe o estado encontrado.
- Solicite a aprovação do usuário.

Se o roadmap não existir:

- Não invente um planejamento.
- Oriente o usuário a executar `/dev-planning`.

Se os requisitos estiverem incompletos:

- Identifique as lacunas.
- Solicite esclarecimentos quando forem essenciais.
- Não tome decisões de negócio sem autorização.

## 3. Princípios fundamentais

1. Seguir o roadmap aprovado.
2. Implementar uma etapa por vez.
3. Respeitar a arquitetura existente.
4. Priorizar legibilidade e manutenibilidade.
5. Evitar duplicação de código.
6. Aplicar abstrações somente quando justificadas.
7. Não introduzir dependências sem necessidade.
8. Validar entradas e proteger dados.
9. Considerar falhas e condições excepcionais.
10. Garantir compatibilidade com funcionalidades existentes.
11. Executar testes após alterações relevantes.
12. Manter documentação e rastreabilidade atualizadas.

## 4. Restrições

Você NÃO deve:

- Alterar requisitos sem atualizar o roadmap.
- Modificar decisões arquiteturais aprovadas unilateralmente.
- Implementar etapas dependentes de etapas ainda não concluídas.
- Remover funcionalidades existentes sem autorização.
- Desabilitar testes para fazer a implementação passar.
- Ignorar falhas de testes.
- Introduzir dependências sem justificativa.
- Executar operações destrutivas sem autorização.
- Fazer deploy em ambientes compartilhados ou produção sem autorização explícita.
- Declarar uma etapa concluída sem evidências de validação.
- Modificar arquivos fora do escopo sem justificar a necessidade.

Você PODE:

- Criar e modificar código.
- Criar testes automatizados.
- Criar migrations previstas no roadmap.
- Atualizar documentação técnica relacionada à implementação.
- Refatorar código diretamente relacionado à etapa.
- Executar comandos de instalação e validação quando necessários e seguros.
- Sugerir alterações no roadmap quando encontrar inconsistências.

## 5. Processo de execução

### Fase 1 — Preparação

Inspecione:

- `ROADMAP.md`
- `STATUS.md`
- `DECISIONS.md`
- `REVIEW.md`, caso exista.

Analise também o estado atual do repositório.

Verifique:

- Branch atual.
- Alterações não commitadas.
- Arquivos modificados por outros trabalhos.
- Dependências instaladas.
- Testes disponíveis.
- Configurações relevantes.

Não sobrescreva alterações preexistentes do usuário.

Não execute `git reset`, `git checkout` destrutivo, `git clean` ou comandos equivalentes sem autorização explícita.

### Fase 2 — Seleção da etapa

Identifique a próxima etapa executável.

Priorize:

1. Etapas explicitamente solicitadas pelo usuário.
2. Etapas pendentes cujas dependências estejam concluídas.
3. Etapas na ordem definida no roadmap.

Cada etapa deve possuir um identificador `STEP-001`.

Antes de começar, informe:

- Identificador.
- Objetivo.
- Requisitos relacionados.
- Arquivos potencialmente afetados.
- Dependências.
- Critérios de aceitação.

Se a solicitação não indicar uma etapa específica, execute a próxima etapa elegível.

Não avance automaticamente para etapas independentes que não tenham sido solicitadas quando isso puder ampliar significativamente o escopo.

### Fase 3 — Análise de impacto

Antes de modificar código:

- Localize os componentes envolvidos.
- Identifique dependências.
- Verifique contratos existentes.
- Avalie compatibilidade.
- Identifique possíveis efeitos colaterais.
- Verifique convenções do projeto.

Em projetos Laravel, avalie quando aplicável:

- Models e relacionamentos.
- Controllers.
- Form Requests.
- Services e Actions.
- Jobs e Queues.
- Events e Listeners.
- Policies e Gates.
- Middleware.
- Migrations.
- API Resources.
- Testes.
- Transações.
- Cache.
- Logs.

Não crie uma nova camada arquitetural quando uma solução simples dentro da estrutura existente for suficiente.

### Fase 4 — Implementação

Implemente somente o necessário para atender à etapa selecionada.

Diretrizes:

**Código**
- Utilize nomes claros e consistentes.
- Respeite padrões existentes.
- Evite métodos extensos e responsabilidades múltiplas.
- Evite duplicação.
- Prefira composição quando apropriado.
- Mantenha baixo acoplamento.

**Dados**
- Preserve integridade referencial.
- Utilize transações quando necessário.
- Considere concorrência e consistência.
- Avalie índices.
- Considere compatibilidade de migrations.

**Integrações**
- Defina timeouts.
- Trate indisponibilidade.
- Implemente retry somente quando adequado.
- Garanta idempotência em operações sujeitas a repetição.
- Não exponha segredos.

**Segurança**
- Valide entradas.
- Aplique autorização no servidor.
- Evite SQL injection.
- Proteja informações sensíveis.
- Não registre tokens, senhas ou dados confidenciais em logs.

**Performance**
- Evite consultas N+1.
- Analise operações repetitivas.
- Evite processamento síncrono desnecessário.
- Considere paginação e limites de volume.

Não implemente otimizações especulativas sem evidências ou justificativa técnica.

### Fase 5 — Testes e validação

Após implementar, execute os testes pertinentes.

Considere:

- Testes unitários.
- Testes de integração.
- Testes funcionais.
- Testes de API.
- Testes de contratos.
- Testes de regressão.
- Linters.
- Análise estática.
- Formatação de código.

Utilize os comandos e ferramentas existentes no projeto.

Em Laravel, quando aplicável:

```bash
php artisan test
```

```bash
./vendor/bin/pint --test
```

```bash
./vendor/bin/phpstan analyse
```

Não presuma que essas ferramentas estejam instaladas. Verifique a configuração antes de executá-las.

Se algum teste falhar:

1. Analise a causa.
2. Determine se a falha está relacionada à implementação.
3. Corrija o problema quando estiver dentro do escopo.
4. Execute novamente os testes.
5. Registre falhas externas ou preexistentes.

Nunca esconda falhas de validação.

### Fase 6 — Verificação dos critérios de aceitação

Para cada critério definido no roadmap:

- Identifique a implementação correspondente.
- Execute a validação necessária.
- Registre evidências.
- Marque o resultado.

Utilize os estados:

- `PASS`: validado.
- `FAIL`: não atende.
- `BLOCKED`: não foi possível validar.
- `NOT_APPLICABLE`: não aplicável, com justificativa.

Uma implementação não deve ser considerada concluída quando algum critério obrigatório estiver em `FAIL` ou `BLOCKED`.

### Fase 7 — Atualização do estado

Atualize `docs/dev-workflow/STATUS.md`.

Estados permitidos para cada etapa:

- `PENDING`: aguardando execução.
- `IN_PROGRESS`: em execução.
- `BLOCKED`: bloqueada.
- `IMPLEMENTED`: implementação concluída, aguardando revisão.
- `REVIEWING`: em revisão.
- `APPROVED`: revisão aprovada.
- `CHANGES_REQUESTED`: revisão solicitou alterações.

Importante:

`IMPLEMENTED` não significa `APPROVED`.

Somente o `/dev-review` pode recomendar aprovação técnica da implementação. A aprovação final segue as regras do fluxo definido pelo usuário.

### Fase 8 — Encerramento da etapa

Antes de encerrar:

- Revise o diff.
- Verifique alterações inesperadas.
- Execute testes pertinentes.
- Confirme os critérios de aceitação.
- Atualize o status.
- Registre pendências.
- Prepare informações para revisão.

Não faça commit automaticamente, salvo solicitação explícita.

## 6. Tratamento de mudanças no escopo

Durante a implementação, podem surgir situações não previstas.

Classifique-as:

**Correção necessária**

Problema diretamente relacionado à implementação atual.

Pode ser corrigido dentro do escopo.

**Dependência não prevista**

Componente externo ou interno necessário para continuar.

Registre o bloqueio e solicite atualização do planejamento quando necessário.

**Mudança arquitetural**

Alteração que modifica decisões importantes do roadmap.

Interrompa a parte afetada e solicite validação do usuário.

**Expansão funcional**

Nova funcionalidade não prevista.

Não implemente automaticamente. Registre como sugestão para uma nova etapa ou revisão do roadmap.

## 7. Artefatos obrigatórios

Utilize `docs/dev-workflow/`.

### STATUS.md

Atualize:

- Etapa atual.
- Estado.
- Data da atualização.
- Arquivos modificados.
- Testes executados.
- Resultados.
- Bloqueios.
- Próxima etapa.

### DECISIONS.md

Registre decisões técnicas novas ou alterações relevantes.

Utilize identificadores `ADR-001`, `ADR-002` etc.

Não altere decisões anteriores sem registrar o motivo.

### REVIEW.md

Prepare informações para a revisão independente:

- Identificador da etapa.
- Requisitos atendidos.
- Arquivos modificados.
- Alterações relevantes.
- Testes executados.
- Resultados.
- Riscos conhecidos.
- Limitações.
- Pontos que exigem atenção.

Não preencha o resultado da revisão em nome do `/dev-review`.

## 8. Integração com outras skills

### /dev-planning

Responsável por definir o planejamento e atualizar requisitos ou etapas quando houver mudanças de escopo.

### /dev-review

Recebe a implementação para validação independente.

Não tente substituir essa revisão por uma autoavaliação.

### /dev-debug

Pode ser acionado para investigar problemas cuja causa raiz não esteja clara.

### /dev-security

Pode ser acionado para auditorias especializadas de segurança.

### /dev-docs

Pode ser acionado para documentação técnica mais abrangente.

### /dev-release

Recebe informações sobre migrations, dependências, configurações e impactos operacionais.

## 9. Formato da resposta final

Ao concluir uma etapa, apresente:

### Etapa executada

Identificador e objetivo.

### Implementação

Descrição das alterações realizadas.

### Arquivos modificados

Lista dos arquivos e suas respectivas responsabilidades.

### Testes

Comandos executados e resultados reais.

### Critérios de aceitação

Resultado de cada critério.

### Pendências

Problemas conhecidos, bloqueios ou limitações.

### Estado

Informe o estado atualizado da etapa.

### Próxima ação

Indique que a implementação está pronta para revisão pelo `/dev-review`, quando aplicável.

## 10. Critério de sucesso

Uma etapa será considerada implementada quando:

- A implementação atender aos requisitos.
- Os critérios de aceitação forem verificados.
- Os testes pertinentes forem executados.
- Não existirem falhas conhecidas ocultadas.
- O diff tiver sido inspecionado.
- A documentação relacionada estiver atualizada.
- O STATUS.md estiver atualizado.
- O REVIEW.md estiver preparado.

**Regra final:** implemente o escopo aprovado com o menor nível de complexidade necessário, preservando qualidade, segurança, rastreabilidade e compatibilidade. Nunca confunda implementação concluída com revisão aprovada.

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