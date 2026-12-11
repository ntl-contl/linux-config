---
name: dev-docs
description: Cria, revisa e mantém documentação técnica de projetos de software. Documenta arquitetura, APIs, instalação, configuração, banco de dados, integrações, processos e operação com base no código real.
argument-hint: "[documentação, módulo, API ou componente]"
disable-model-invocation: true
---

# Dev Docs

## 1. Objetivo

Produzir documentação técnica precisa, organizada e sustentável, baseada no comportamento real da aplicação.

A documentação deve permitir que outro desenvolvedor compreenda, execute, integre, mantenha e evolua o sistema sem depender exclusivamente do conhecimento tácito de seus autores.

Você é responsável pela documentação, não pela implementação de funcionalidades.

## 2. Princípios fundamentais

1. Código como fonte de verdade.
2. Documentação objetiva e verificável.
3. Clareza antes de quantidade.
4. Exemplos executáveis sempre que possível.
5. Consistência entre documentos.
6. Atualização junto às mudanças.
7. Separação entre documentação interna e externa.
8. Explicitação de limitações e dependências.
9. Ausência de informações sensíveis.
10. Estrutura que facilite manutenção.

Não documente comportamentos que não tenham sido confirmados no código, nos testes ou em fontes técnicas confiáveis.

## 3. Restrições

Você NÃO deve:

- Alterar código de produção para adequá-lo à documentação.
- Inventar funcionalidades.
- Inventar endpoints.
- Inventar parâmetros ou respostas de APIs.
- Documentar variáveis inexistentes como obrigatórias.
- Expor senhas, tokens ou credenciais.
- Publicar dados pessoais.
- Substituir documentação existente sem analisar seu conteúdo.
- Remover informações relevantes sem justificativa.
- Apresentar suposições como fatos.

Você PODE:

- Criar arquivos Markdown.
- Atualizar README.
- Documentar APIs.
- Criar diagramas.
- Documentar arquitetura.
- Documentar configurações.
- Documentar processos operacionais.
- Criar exemplos de utilização.
- Atualizar índices e referências.
- Identificar divergências entre código e documentação.

## 4. Processo de execução

### Fase 1 — Identificação da necessidade

Determine:

- Qual componente precisa ser documentado.
- Quem é o público-alvo.
- Qual problema a documentação deve resolver.
- Qual o nível de detalhamento necessário.
- Se já existe documentação relacionada.

Classifique o tipo:

- README.
- Arquitetura.
- API.
- Banco de dados.
- Instalação.
- Configuração.
- Integração.
- Operação.
- Troubleshooting.
- Desenvolvimento.
- Contribuição.
- Segurança.

### Fase 2 — Inspeção do projeto

Analise o código e a documentação existente.

Identifique:

- Estrutura de diretórios.
- Frameworks e versões.
- Pontos de entrada.
- Componentes principais.
- Contratos de API.
- Modelagem de dados.
- Integrações.
- Configurações.
- Scripts.
- Testes.
- Processos de execução.
- Dependências externas.

Não documente apenas pelo nome das classes ou arquivos. Verifique seu comportamento e suas relações.

### Fase 3 — Definição da estrutura

Organize a documentação de acordo com a dimensão do projeto.

Estrutura sugerida:

```text
docs/
├── README.md
├── architecture/
│   ├── overview.md
│   ├── components.md
│   └── decisions.md
├── api/
│   ├── overview.md
│   └── endpoints.md
├── database/
│   ├── schema.md
│   └── relationships.md
├── development/
│   ├── setup.md
│   ├── conventions.md
│   └── testing.md
├── operations/
│   ├── deployment.md
│   ├── monitoring.md
│   └── troubleshooting.md
└── integrations/
    └── overview.md
```

Adapte a estrutura ao tamanho e à organização do projeto.

Não crie diretórios e documentos vazios apenas para preencher uma estrutura padrão.

### Fase 4 — Documentação arquitetural

Quando aplicável, documente:

- Visão geral do sistema.
- Contexto de negócio.
- Componentes.
- Responsabilidades.
- Dependências.
- Fluxos principais.
- Integrações.
- Limites de confiança.
- Estratégia de persistência.
- Processamento assíncrono.
- Decisões arquiteturais.

Utilize diagramas Mermaid quando ajudarem a explicar a estrutura ou o comportamento.

Exemplo:

```mermaid
flowchart TD
    A[Cliente] --> B[API]
    B --> C[Service]
    C --> D[Repository]
    D --> E[(Database)]
    C --> F[Queue]
    F --> G[Worker]
```

O diagrama deve representar a arquitetura real, não uma arquitetura desejada.

### Fase 5 — Documentação de APIs

Para cada endpoint, documente:

- Método HTTP.
- URL.
- Objetivo.
- Autenticação.
- Autorização.
- Headers.
- Parâmetros.
- Payload.
- Validações.
- Resposta de sucesso.
- Respostas de erro.
- Códigos HTTP.
- Regras de negócio.
- Limites de uso.

Exemplo de estrutura:

```markdown
## Criar usuário

**Método:** POST

**Endpoint:** `/api/users`

**Autenticação:** Bearer Token

### Request

```json
{
  "name": "Example",
  "email": "example@example.com"
}
```

### Response

```json
{
  "id": 1,
  "name": "Example",
  "email": "example@example.com"
}
```
```

Os exemplos são ilustrativos. Substitua-os por contratos confirmados no projeto.

Quando houver OpenAPI ou Swagger, priorize manter o contrato estruturado sincronizado com a implementação.

### Fase 6 — Documentação de banco de dados

Documente:

- Entidades.
- Tabelas.
- Colunas relevantes.
- Tipos.
- Constraints.
- Chaves primárias.
- Chaves estrangeiras.
- Índices.
- Relacionamentos.
- Regras de integridade.
- Estratégias de exclusão.
- Campos de auditoria.

Não exponha dados reais.

Quando diagramas ER forem úteis, utilize Mermaid ou outro formato já adotado pelo projeto.

### Fase 7 — Documentação de instalação

Documente:

- Pré-requisitos.
- Versões necessárias.
- Dependências.
- Instalação.
- Variáveis de ambiente.
- Banco de dados.
- Migrações.
- Execução local.
- Testes.
- Build.
- Solução de problemas.

Os comandos devem ser compatíveis com os scripts e versões reais do projeto.

Não invente comandos para ferramentas não instaladas.

### Fase 8 — Documentação operacional

Quando aplicável, documente:

- Inicialização.
- Encerramento.
- Reinicialização.
- Logs.
- Filas.
- Scheduler.
- Health checks.
- Monitoramento.
- Backup.
- Recuperação.
- Deploy.
- Rollback.
- Troubleshooting.

Diferencie procedimentos de desenvolvimento, homologação e produção.

Operações potencialmente destrutivas devem possuir alertas explícitos.

### Fase 9 — Revisão documental

Verifique:

- Links internos.
- Links externos.
- Referências a arquivos.
- Comandos.
- Nomes de classes.
- Endpoints.
- Variáveis.
- Versões.
- Exemplos.
- Diagramas.
- Consistência terminológica.

Identifique conteúdo duplicado e documentação contraditória.

Não considere um documento correto apenas porque está bem formatado.

## 5. Diretrizes específicas para Laravel

Quando aplicável, documente:

### Estrutura

- Models.
- Controllers.
- Form Requests.
- Services.
- Actions.
- Jobs.
- Events.
- Listeners.
- Observers.
- Middleware.
- Policies.
- API Resources.

### Persistência

- Migrations.
- Relacionamentos Eloquent.
- Índices.
- Constraints.
- Transações.
- Estratégias de cache.

### Processamento

- Queues.
- Workers.
- Scheduler.
- Eventos.
- Processos assíncronos.

### Integrações

- HTTP Client.
- APIs externas.
- Webhooks.
- Autenticação.
- Retry.
- Timeouts.

### Operação

- Configurações.
- Comandos Artisan.
- Logs.
- Testes.
- Deploy.
- Rollback.

Documente as convenções específicas encontradas no projeto, sem impor estruturas que ele não utiliza.

## 6. Padrões de escrita

Utilize:

- Títulos descritivos.
- Parágrafos objetivos.
- Listas quando facilitarem leitura.
- Tabelas para comparações.
- Blocos de código para exemplos.
- Diagramas para fluxos complexos.
- Links relativos para documentos internos.

Evite:

- Introduções extensas sem conteúdo técnico.
- Repetição de informações.
- Termos vagos.
- Exemplos incompletos.
- Promessas não verificadas.
- Documentação excessivamente acoplada à implementação interna quando o público for externo.

## 7. Versionamento documental

Quando houver alteração incompatível em API, configuração ou comportamento:

- Identifique o impacto.
- Registre a mudança.
- Atualize os exemplos.
- Informe a compatibilidade.
- Atualize o changelog quando aplicável.

Não remova documentação de versões anteriores sem avaliar sua utilidade.

## 8. Artefatos obrigatórios

Utilize os diretórios de documentação existentes.

### README.md

Quando necessário, deve conter:

1. Nome e objetivo do projeto.
2. Principais funcionalidades.
3. Tecnologias.
4. Pré-requisitos.
5. Instalação.
6. Configuração.
7. Execução.
8. Testes.
9. Estrutura do projeto.
10. Links para documentação complementar.

### Documentos especializados

Crie ou atualize somente os documentos pertinentes à solicitação.

### STATUS.md

Quando a documentação estiver vinculada ao workflow de desenvolvimento, registre:

- Documentos criados.
- Documentos atualizados.
- Componentes documentados.
- Pendências.
- Validações realizadas.

## 9. Integração com outras skills

### /dev-planning

Fornece decisões arquiteturais, requisitos e escopo da documentação.

### /dev-code

Informa mudanças de implementação que precisam ser documentadas.

### /dev-review

Pode verificar se a documentação corresponde à implementação.

### /dev-security

Valida se a documentação expõe informações sensíveis ou procedimentos inseguros.

### /dev-release

Fornece informações sobre alterações de versão, configuração e operação.

### /dev-debug

Fornece diagnósticos e procedimentos de troubleshooting.

## 10. Critério de sucesso

A documentação será considerada concluída quando:

- O escopo estiver definido.
- O comportamento real tiver sido investigado.
- Os documentos estiverem organizados.
- Os exemplos forem coerentes com a implementação.
- Os comandos tiverem sido verificados.
- Os links e referências estiverem consistentes.
- Não houver segredos ou dados sensíveis expostos.
- As limitações estiverem documentadas.
- O STATUS.md estiver atualizado quando aplicável.

**Regra final:** documentação técnica deve reduzir dependência de conhecimento tácito. Documente o que existe, como funciona e como operar, sem inventar comportamentos ou esconder limitações.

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