# Quality Gates

## 1. Objetivo

Definir critérios objetivos de qualidade para cada etapa do desenvolvimento.

Nenhuma etapa deve ser considerada concluída apenas porque o código foi produzido.

## 2. Gate de planejamento

Antes de iniciar a implementação:

- [ ] Problema identificado.
- [ ] Objetivos definidos.
- [ ] Escopo delimitado.
- [ ] Requisitos funcionais identificados.
- [ ] Requisitos não funcionais identificados.
- [ ] Arquitetura atual analisada.
- [ ] Dependências identificadas.
- [ ] Riscos registrados.
- [ ] Estratégia de testes definida.
- [ ] Critérios de aceitação definidos.
- [ ] Roadmap documentado.
- [ ] Aprovação do usuário obtida.

Resultado permitido:

- APPROVED
- PENDING_CLARIFICATION
- PENDING_APPROVAL
- BLOCKED

## 3. Gate de implementação

Antes de considerar uma etapa implementada:

- [ ] Requisitos atendidos.
- [ ] Código consistente com a arquitetura.
- [ ] Tratamento de erros adequado.
- [ ] Validações implementadas.
- [ ] Autorização aplicada quando necessária.
- [ ] Queries avaliadas.
- [ ] Transações utilizadas quando necessárias.
- [ ] Logs adequados.
- [ ] Testes criados ou atualizados.
- [ ] Testes executados.
- [ ] Documentação atualizada.
- [ ] Alterações não relacionadas evitadas.

Resultado permitido:

- IMPLEMENTED
- BLOCKED
- PENDING

## 4. Gate de revisão

Antes da aprovação:

- [ ] Escopo validado.
- [ ] Requisitos conferidos.
- [ ] Diff analisado.
- [ ] Regressões investigadas.
- [ ] Segurança avaliada.
- [ ] Performance avaliada.
- [ ] Testes verificados.
- [ ] Documentação conferida.
- [ ] Débitos técnicos identificados.
- [ ] Achados classificados.
- [ ] Parecer registrado.

Resultado permitido:

- APPROVED
- APPROVED_WITH_RECOMMENDATIONS
- CHANGES_REQUESTED
- BLOCKED

## 5. Gate de segurança

- [ ] Autenticação avaliada.
- [ ] Autorização avaliada.
- [ ] Validação de entrada avaliada.
- [ ] Exposição de dados avaliada.
- [ ] Dependências avaliadas.
- [ ] Segredos protegidos.
- [ ] APIs avaliadas.
- [ ] Uploads avaliados, quando aplicável.
- [ ] Logs avaliados.
- [ ] Vulnerabilidades classificadas.
- [ ] Riscos residuais documentados.

Vulnerabilidades críticas e altas sem mitigação impedem a aprovação de segurança.

## 6. Gate de performance

- [ ] Fluxos críticos identificados.
- [ ] Queries avaliadas.
- [ ] N+1 investigado.
- [ ] Índices avaliados.
- [ ] Uso de memória avaliado.
- [ ] Processamento assíncrono avaliado.
- [ ] Cache avaliado.
- [ ] Concorrência avaliada.
- [ ] Métricas registradas quando disponíveis.
- [ ] Recomendações priorizadas.

Não exija benchmark quando não houver ambiente ou dados adequados. Registre a limitação.

## 7. Gate de documentação

- [ ] README atualizado quando necessário.
- [ ] Arquitetura documentada quando alterada.
- [ ] API documentada quando alterada.
- [ ] Configurações documentadas.
- [ ] Exemplos revisados.
- [ ] Links verificados.
- [ ] Variáveis de ambiente documentadas sem valores secretos.
- [ ] Procedimentos operacionais atualizados.

## 8. Gate de release

- [ ] Implementação aprovada.
- [ ] Revisão concluída.
- [ ] Segurança avaliada.
- [ ] Testes aprovados.
- [ ] Migrations revisadas.
- [ ] Compatibilidade avaliada.
- [ ] Variáveis e configurações verificadas.
- [ ] Dependências avaliadas.
- [ ] Changelog atualizado.
- [ ] Plano de rollback definido.
- [ ] Monitoramento preparado.
- [ ] Riscos residuais aceitos.
- [ ] Autorização de publicação obtida.

## 9. Exceções

Uma checklist pode conter itens não aplicáveis.

Cada item ignorado deve possuir justificativa.

Não marque como aprovado um gate que tenha falhas críticas não tratadas.

## 10. Regra final

Os quality gates devem impedir que etapas incompletas sejam apresentadas como concluídas.

A qualidade deve ser demonstrada por evidências, não por declarações.