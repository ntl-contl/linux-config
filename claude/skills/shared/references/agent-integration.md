# Agent Integration

## 1. Objetivo

Definir a integração entre skills e agentes especializados do workflow.

As skills coordenam as etapas de desenvolvimento.

Os agentes realizam análises especializadas e independentes.

## 2. Responsabilidades

| Componente | Responsabilidade |
|---|---|
| dev-planning | Planejamento técnico |
| dev-code | Implementação |
| dev-review | Revisão geral |
| dev-debug | Diagnóstico |
| dev-security | Auditoria de segurança |
| dev-release | Preparação de release |
| dev-docs | Documentação |
| architecture-reviewer | Revisão arquitetural |
| security-auditor | Auditoria especializada |
| performance-reviewer | Revisão de performance |

## 3. Quando utilizar agentes

### architecture-reviewer

Acione quando houver:

- Alterações arquiteturais.
- Novos módulos.
- Refatorações estruturais.
- Alterações de dependências entre camadas.
- Novos limites de domínio.
- Mudanças relevantes de persistência.

### security-auditor

Acione quando houver:

- Autenticação.
- Autorização.
- Dados sensíveis.
- APIs públicas.
- Uploads.
- Webhooks.
- Integrações externas.
- Alterações em permissões.
- Mudanças de infraestrutura relacionadas à segurança.

### performance-reviewer

Acione quando houver:

- Queries complexas.
- Processamento de grandes volumes.
- Filas.
- Concorrência.
- Cache.
- Endpoints críticos.
- Problemas de latência.
- Mudanças com impacto potencial em consumo de recursos.

## 4. Fluxo de execução

```mermaid
flowchart TD
    A[Skill principal] --> B{Análise especializada necessária?}
    B -->|Não| C[Continuar workflow]
    B -->|Sim| D[Selecionar agente]
    D --> E[Executar análise]
    E --> F[Receber relatório]
    F --> G{Existem bloqueios?}
    G -->|Sim| H[Registrar achados]
    H --> I[Solicitar correção ou decisão]
    G -->|Não| J[Incorporar recomendações]
    I --> K[Atualizar STATUS]
    J --> K
    C --> K
```

## 5. Independência

Os agentes devem avaliar o estado real do projeto.

Não devem aprovar automaticamente uma implementação apenas porque a skill principal declarou que ela está correta.

A revisão deve ser baseada em evidências independentes.

## 6. Contrato de saída

Cada agente deve retornar:

- Objetivo da análise.
- Escopo.
- Arquivos inspecionados.
- Evidências.
- Achados.
- Severidades.
- Recomendações.
- Limitações.
- Parecer.

## 7. Tratamento dos resultados

A skill responsável deve:

1. Receber o relatório.
2. Verificar se o escopo foi atendido.
3. Identificar achados bloqueantes.
4. Registrar os resultados.
5. Atualizar o status.
6. Definir a próxima etapa.

Não descarte recomendações sem justificativa.

## 8. Limites de autoridade

Agentes especializados não podem:

- Aprovar o planejamento em nome do usuário.
- Autorizar publicação.
- Executar alterações destrutivas.
- Modificar código durante uma auditoria.
- Aceitar riscos relevantes em nome do usuário.
- Alterar permissões ou infraestrutura sem autorização.

## 9. Falha de execução

Se um agente não estiver disponível:

- Não simule sua execução.
- Registre a indisponibilidade.
- Identifique a análise que ficou pendente.
- Continue apenas se a etapa puder prosseguir com segurança.
- Marque o workflow como BLOCKED quando a análise for obrigatória.

## 10. Regra final

Skills coordenam o trabalho. Agentes fornecem avaliações especializadas.

A delegação não elimina a responsabilidade da skill principal de consolidar e comunicar os resultados.