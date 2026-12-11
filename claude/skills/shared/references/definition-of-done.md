# Definition of Done

## 1. Objetivo

Estabelecer critérios objetivos para considerar uma tarefa, funcionalidade ou etapa de desenvolvimento concluída.

Uma implementação tecnicamente funcional não é necessariamente uma entrega concluída.

## 2. Critérios gerais

Uma entrega somente pode ser considerada concluída quando:

- O escopo foi atendido.
- Os critérios de aceitação foram satisfeitos.
- O código está consistente com as convenções do projeto.
- Não existem alterações acidentais.
- Os testes pertinentes foram executados.
- As falhas conhecidas foram registradas.
- A documentação necessária foi atualizada.
- Os riscos relevantes foram identificados.
- A revisão exigida foi concluída.

## 3. Código

- [ ] Responsabilidades bem definidas.
- [ ] Baixo acoplamento desnecessário.
- [ ] Tratamento de erros adequado.
- [ ] Validação de dados.
- [ ] Ausência de código temporário desnecessário.
- [ ] Ausência de credenciais no código.
- [ ] Consistência com os padrões existentes.
- [ ] Sem alterações fora do escopo sem justificativa.

## 4. Testes

- [ ] Testes existentes preservados.
- [ ] Testes novos criados quando necessários.
- [ ] Testes relevantes executados.
- [ ] Casos de sucesso cobertos.
- [ ] Casos de falha cobertos.
- [ ] Casos de borda considerados.
- [ ] Regressões investigadas.

Não exija cobertura percentual arbitrária sem um requisito específico.

## 5. Segurança

- [ ] Autenticação avaliada.
- [ ] Autorização avaliada.
- [ ] Validação de entrada.
- [ ] Proteção de dados.
- [ ] Tratamento de segredos.
- [ ] Erros sem exposição indevida de informações.

## 6. Performance

- [ ] Queries avaliadas.
- [ ] Processamento desnecessário evitado.
- [ ] Consumo de memória considerado.
- [ ] Concorrência avaliada quando aplicável.
- [ ] Gargalos conhecidos documentados.

## 7. Banco de dados

- [ ] Migrations revisadas.
- [ ] Integridade referencial preservada.
- [ ] Índices avaliados.
- [ ] Compatibilidade considerada.
- [ ] Rollback avaliado.
- [ ] Dados existentes considerados.

## 8. Documentação

- [ ] README atualizado quando necessário.
- [ ] APIs documentadas quando alteradas.
- [ ] Configurações documentadas.
- [ ] Exemplos atualizados.
- [ ] Procedimentos operacionais revisados.

## 9. Revisão

- [ ] Diff analisado.
- [ ] Requisitos conferidos.
- [ ] Achados críticos resolvidos.
- [ ] Achados altos resolvidos ou formalmente tratados.
- [ ] Parecer registrado.

## 10. Release

Quando a entrega fizer parte de uma publicação:

- [ ] Versão definida.
- [ ] Changelog atualizado.
- [ ] Dependências verificadas.
- [ ] Configurações verificadas.
- [ ] Plano de rollback disponível.
- [ ] Monitoramento considerado.
- [ ] Autorização obtida.

## 11. Estados de conclusão

### NOT_DONE

Existem atividades pendentes.

### IMPLEMENTED

O código foi implementado e as validações da etapa foram realizadas.

### REVIEWED

A revisão independente foi concluída.

### DONE

Todos os critérios aplicáveis foram atendidos e a entrega está aprovada.

### BLOCKED

A conclusão depende de uma condição externa ou de uma decisão pendente.

### DONE_WITH_EXCEPTIONS

A entrega foi concluída com exceções explicitamente documentadas e aceitas por quem possui autoridade para fazê-lo.

## 12. Regra de integridade

Não marque itens como concluídos sem evidências.

Não omita limitações de ambiente, testes não executados ou riscos conhecidos.

A skill não pode aceitar riscos relevantes em nome do usuário.

**Regra final:** DONE representa uma entrega validada, não apenas código escrito.