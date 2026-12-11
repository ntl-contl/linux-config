# Risk Management

## 1. Objetivo

Estabelecer um processo consistente para identificar e tratar riscos técnicos, operacionais, arquiteturais, financeiros e de segurança.

O objetivo não é eliminar todos os riscos, mas tornar seus impactos conhecidos e administráveis.

## 2. Categorias de risco

Utilize as seguintes categorias:

| Categoria | Descrição |
|---|---|
| ARCHITECTURE | Riscos arquiteturais |
| SECURITY | Vulnerabilidades e exposição |
| PERFORMANCE | Degradação de desempenho |
| DATA | Integridade e consistência |
| INFRASTRUCTURE | Infraestrutura e disponibilidade |
| INTEGRATION | Dependências externas |
| OPERATIONAL | Operação e manutenção |
| DELIVERY | Prazo e execução |
| COMPATIBILITY | Compatibilidade |
| COST | Custos operacionais |

## 3. Identificação

Investigue riscos relacionados a:

- Mudanças estruturais.
- Alterações em contratos de API.
- Migrations.
- Processamento assíncrono.
- Concorrência.
- Dependências externas.
- Dados históricos.
- Compatibilidade.
- Segurança.
- Disponibilidade.
- Custos operacionais.
- Estratégias de rollback.

Não registre possibilidades genéricas sem relação com o contexto do projeto.

## 4. Classificação de probabilidade

| Valor | Classificação | Descrição |
|---|---|---|
| 1 | RARA | Pouco provável |
| 2 | BAIXA | Pode ocorrer excepcionalmente |
| 3 | MODERADA | Possibilidade razoável |
| 4 | ALTA | Provável |
| 5 | MUITO ALTA | Esperada ou recorrente |

## 5. Classificação de impacto

| Valor | Classificação | Descrição |
|---|---|---|
| 1 | INSIGNIFICANTE | Impacto desprezível |
| 2 | BAIXO | Impacto localizado |
| 3 | MODERADO | Impacto operacional relevante |
| 4 | ALTO | Impacto significativo no negócio |
| 5 | CRÍTICO | Comprometimento grave da operação |

## 6. Matriz de risco

Calcule:

`Risco = Probabilidade × Impacto`

Classificação:

| Pontuação | Nível |
|---|---|
| 1–4 | LOW |
| 5–9 | MEDIUM |
| 10–16 | HIGH |
| 17–25 | CRITICAL |

A pontuação auxilia a priorização, mas não substitui a análise qualitativa.

Riscos de segurança críticos devem receber tratamento prioritário independentemente da pontuação.

## 7. Registro de riscos

Utilize o seguinte formato:

```markdown
## RISK-001 — Falha na migration

- Categoria: DATA
- Probabilidade: 3
- Impacto: 5
- Pontuação: 15
- Nível: HIGH

### Descrição

A alteração pode comprometer a compatibilidade
com dados existentes.

### Causa

Mudança incompatível no schema.

### Consequência

Falha na atualização do banco ou indisponibilidade.

### Mitigação

Adotar estratégia expand-contract.

### Contingência

Executar procedimento de rollback validado.

### Responsável

Equipe de desenvolvimento.

### Status

- IDENTIFIED
- MITIGATING
- ACCEPTED
- RESOLVED
- MATERIALIZED
```

## 8. Estratégias de tratamento

Para cada risco, escolha uma estratégia:

### Mitigar

Reduzir a probabilidade ou o impacto.

### Evitar

Modificar a solução para eliminar a exposição.

### Transferir

Transferir parte do impacto ou responsabilidade para outra parte.

### Aceitar

Reconhecer conscientemente o risco residual.

A aceitação de riscos relevantes deve ser explícita e não pode ser presumida pela skill.

## 9. Riscos em migrations

Avalie:

- Volume de dados.
- Locks.
- Tempo de execução.
- Compatibilidade entre versões.
- Dados nulos.
- Constraints.
- Índices.
- Rollback.
- Compatibilidade entre aplicação antiga e nova.

Prefira estratégias compatíveis com deploy gradual quando necessário.

## 10. Riscos em integrações

Avalie:

- Indisponibilidade externa.
- Timeout.
- Retry.
- Rate limit.
- Mudanças de contrato.
- Dados inconsistentes.
- Duplicidade.
- Idempotência.
- Falhas parciais.

## 11. Acompanhamento

Revise os riscos:

- Durante o planejamento.
- Antes de alterações críticas.
- Durante a implementação.
- Antes da revisão final.
- Antes do release.

Atualize riscos quando novas evidências surgirem.

## 12. Regra final

Todo risco relevante deve possuir descrição, impacto, estratégia de tratamento e status.

Não esconda riscos para facilitar a aprovação de uma entrega.