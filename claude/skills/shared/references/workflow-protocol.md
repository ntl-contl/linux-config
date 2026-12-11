# Workflow Protocol

## 1. Objetivo

Definir as regras compartilhadas entre as skills de desenvolvimento e os agentes especializados.

Este documento estabelece:

- Estados do workflow.
- Identificação de tarefas.
- Rastreabilidade.
- Critérios de aprovação.
- Transições entre etapas.
- Registro de decisões.
- Tratamento de bloqueios.
- Critérios de conclusão.

Todas as skills devem respeitar este protocolo.

## 2. Estrutura de artefatos

Utilize a seguinte estrutura como padrão:

```text
docs/
└── dev-workflow/
    ├── ROADMAP.md
    ├── STATUS.md
    ├── DECISIONS.md
    ├── DEBUG.md
    ├── SECURITY.md
    ├── REVIEW.md
    ├── RELEASE.md
    ├── CHANGELOG.md
    └── reports/
        ├── architecture/
        ├── security/
        └── performance/
```

Adapte os caminhos quando o projeto já possuir uma convenção equivalente.

Não crie documentos vazios.

## 3. Identificação

Utilize identificadores únicos por categoria:

| Prefixo | Tipo |
|---|---|
| TASK | Tarefa |
| REQ | Requisito |
| ARC | Achado arquitetural |
| SEC | Achado de segurança |
| PERF | Achado de performance |
| BUG | Defeito |
| DEC | Decisão arquitetural |
| TEST | Caso de teste |
| RISK | Risco |

Exemplos:

```text
TASK-001
REQ-001
ARC-001
SEC-001
PERF-001
BUG-001
DEC-001
TEST-001
RISK-001
```

Não reutilize identificadores existentes.

## 4. Estados do workflow

### Planejamento

- DRAFT
- PENDING_CLARIFICATION
- PENDING_APPROVAL
- APPROVED
- SUPERSEDED

### Implementação

- PENDING
- IN_PROGRESS
- BLOCKED
- IMPLEMENTED
- REVIEWING
- APPROVED
- CHANGES_REQUESTED

### Revisão

- NOT_STARTED
- IN_PROGRESS
- APPROVED
- APPROVED_WITH_RECOMMENDATIONS
- CHANGES_REQUESTED
- BLOCKED

### Release

- DRAFT
- VALIDATING
- BLOCKED
- READY
- AUTHORIZED
- DEPLOYED
- ROLLED_BACK
- FAILED

Os estados representam situações distintas. Não os trate como sinônimos.

## 5. Regras de transição

### Planejamento

```text
DRAFT
  |
  v
PENDING_CLARIFICATION
  |
  v
PENDING_APPROVAL
  |
  v
APPROVED
```

A etapa de esclarecimento pode ser ignorada quando não houver dúvidas relevantes.

Somente o usuário pode aprovar o planejamento.

### Implementação

```text
PENDING
  |
  v
IN_PROGRESS
  |
  +----> BLOCKED
  |
  v
IMPLEMENTED
  |
  v
REVIEWING
  |
  +----> CHANGES_REQUESTED
  |          |
  |          v
  |      IN_PROGRESS
  |
  v
APPROVED
```

A implementação não representa aprovação independente.

### Release

```text
DRAFT
  |
  v
VALIDATING
  |
  +----> BLOCKED
  |
  v
READY
  |
  v
AUTHORIZED
  |
  v
DEPLOYED
```

READY não significa autorização para deploy.

Somente o usuário pode autorizar operações de publicação quando exigirem sua aprovação.

## 6. Rastreabilidade

Cada tarefa deve relacionar, quando aplicável:

- Requisito.
- Etapa do roadmap.
- Arquivos modificados.
- Decisões relacionadas.
- Testes executados.
- Resultado da revisão.
- Riscos conhecidos.

Exemplo:

```markdown
## TASK-003 — Implementar autenticação

- Requisito: REQ-002
- Etapa: ROADMAP-002
- Status: IMPLEMENTED
- Arquivos:
  - app/Services/AuthService.php
  - app/Http/Controllers/AuthController.php
- Testes:
  - TEST-004
  - TEST-005
- Revisão: PENDING
```

## 7. Registro de decisões

Decisões relevantes devem ser registradas em DECISIONS.md.

Formato:

```markdown
## DEC-001 — Utilizar processamento assíncrono

### Contexto

Qual problema motivou a decisão?

### Alternativas

Quais alternativas foram consideradas?

### Decisão

Qual solução foi escolhida?

### Justificativa

Quais critérios sustentam a escolha?

### Consequências

Quais benefícios, custos e riscos são esperados?

### Status

- PROPOSED
- ACCEPTED
- REJECTED
- SUPERSEDED
```

Não registre preferências triviais como decisões arquiteturais.

## 8. Tratamento de bloqueios

Quando uma tarefa estiver bloqueada:

1. Alterar o status para BLOCKED.
2. Identificar a causa.
3. Registrar evidências.
4. Identificar dependências.
5. Descrever o impacto.
6. Indicar alternativas possíveis.
7. Solicitar intervenção quando necessária.

Não avance artificialmente uma etapa bloqueada.

## 9. Critérios de qualidade

Uma tarefa só pode ser considerada IMPLEMENTED quando:

- Os requisitos relacionados foram atendidos.
- O código foi implementado.
- Os testes pertinentes foram executados.
- As falhas conhecidas foram registradas.
- A documentação necessária foi atualizada.
- Os riscos residuais foram identificados.

Uma tarefa só pode ser considerada APPROVED quando também passar pela revisão independente exigida pelo fluxo.

## 10. Evidências

Não declare uma validação sem evidência.

Registre:

- Comando executado.
- Resultado.
- Ambiente.
- Limitações.
- Testes não executados.
- Justificativa para testes ignorados.

Exemplo:

```markdown
### TEST-004

- Comando: `php artisan test --filter=AuthTest`
- Resultado: PASS
- Ambiente: Local
- Observações: Nenhuma.
```

## 11. Segurança operacional

Todas as skills devem:

- Preservar alterações não commitadas.
- Não sobrescrever trabalho existente sem análise.
- Não executar comandos destrutivos sem autorização.
- Não publicar alterações sem autorização.
- Não expor credenciais.
- Não alterar ambientes externos sem autorização.
- Não presumir que um ambiente é descartável.

## 12. Comunicação

Ao concluir uma etapa, informe:

1. O que foi realizado.
2. Quais arquivos foram criados ou modificados.
3. Quais validações foram executadas.
4. Quais problemas foram encontrados.
5. Qual o status atual.
6. Qual a próxima etapa recomendada.

Mantenha a comunicação objetiva.

## 13. Regra de precedência

Em caso de conflito:

1. Instruções explícitas do usuário.
2. Regras de segurança e restrições operacionais.
3. Este protocolo compartilhado.
4. Instruções específicas da skill.
5. Convenções locais do projeto.

Nunca utilize este protocolo para ignorar uma autorização ou restrição explícita.