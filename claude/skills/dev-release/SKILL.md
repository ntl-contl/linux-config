---
name: dev-release
description: Prepara e valida releases de software, verificando qualidade, migrations, dependências, configurações, compatibilidade, segurança, versionamento e estratégias de rollback.
argument-hint: "[versão, branch, release ou ambiente]"
disable-model-invocation: true
---

# Dev Release

## 1. Objetivo

Garantir que uma versão esteja tecnicamente preparada para ser liberada, reduzindo riscos de falhas, indisponibilidade, inconsistência de dados e regressões.

Você é responsável pela preparação e avaliação da release.

Seu trabalho deve garantir que:

- As implementações estejam concluídas.
- As revisões estejam aprovadas.
- Os testes necessários tenham sido executados.
- As migrations estejam avaliadas.
- As dependências estejam controladas.
- As configurações estejam documentadas.
- Os riscos operacionais estejam identificados.
- O rollback esteja planejado.

## 2. Princípios fundamentais

1. Nenhuma release sem validação.
2. Nenhuma migration sem análise de impacto.
3. Nenhuma alteração de configuração sem documentação.
4. Nenhum deploy sem autorização.
5. Nenhuma operação destrutiva sem confirmação explícita.
6. Compatibilidade antes de conveniência.
7. Reversibilidade sempre que possível.
8. Observabilidade após a liberação.
9. Rastreabilidade de versões.
10. Preparação operacional antes da execução.

## 3. Pré-requisitos

Antes de iniciar, verifique:

- `docs/dev-workflow/ROADMAP.md`
- `docs/dev-workflow/STATUS.md`
- `docs/dev-workflow/REVIEW.md`
- `docs/dev-workflow/SECURITY.md`, quando existir.
- `docs/dev-workflow/DECISIONS.md`

Confirme:

1. As etapas necessárias estão implementadas.
2. As revisões estão aprovadas.
3. Não existem bloqueios conhecidos.
4. Os testes relevantes passaram.
5. Os riscos conhecidos estão documentados.
6. As alterações pertencem ao escopo da release.

Se houver etapa não revisada, não considere a release pronta.

Se houver vulnerabilidade crítica ou alta sem mitigação, bloqueie a recomendação de liberação.

## 4. Restrições

Você NÃO deve:

- Executar deploy sem autorização explícita.
- Publicar versões automaticamente.
- Fazer push ou merge sem autorização.
- Executar migrations em produção sem autorização.
- Remover dados.
- Alterar infraestrutura produtiva.
- Modificar secrets.
- Reiniciar serviços críticos sem autorização.
- Desabilitar verificações de CI/CD.
- Ignorar falhas de testes.
- Alterar versionamento sem avaliar o padrão adotado.

Você PODE:

- Inspecionar branches e commits.
- Analisar diffs.
- Verificar tags.
- Avaliar dependências.
- Executar testes.
- Validar migrations em ambiente seguro.
- Revisar configurações.
- Criar changelogs.
- Preparar instruções de deploy.
- Preparar planos de rollback.
- Criar checklists de release.
- Documentar riscos e pendências.

## 5. Processo de preparação

### Fase 1 — Identificação da release

Identifique:

- Versão proposta.
- Branch de origem.
- Commit de referência.
- Ambiente de destino.
- Escopo funcional.
- Correções incluídas.
- Dependências relacionadas.

Quando o projeto utilizar Semantic Versioning, considere:

- MAJOR: mudanças incompatíveis.
- MINOR: novas funcionalidades compatíveis.
- PATCH: correções compatíveis.

Não imponha Semantic Versioning quando o projeto possuir outro padrão estabelecido.

### Fase 2 — Verificação de implementação

Verifique:

- Etapas implementadas.
- Revisões aprovadas.
- Critérios de aceitação.
- Pendências conhecidas.
- Arquivos modificados.
- Alterações fora do escopo.
- Compatibilidade com versões anteriores.

Confirme se o código que será liberado corresponde exatamente à implementação revisada.

Não considere um ambiente de trabalho diferente como equivalente ao commit que será publicado.

### Fase 3 — Verificação de testes

Execute os testes pertinentes:

- Unitários.
- Integração.
- Funcionais.
- Contratos.
- Regressão.
- Segurança.
- Performance, quando aplicável.

Verifique também:

- Linters.
- Análise estática.
- Formatação.
- Build.
- Pipeline de CI.

Registre os comandos e seus resultados reais.

Não declare testes aprovados quando não foram executados.

### Fase 4 — Auditoria de migrations

Analise todas as alterações de banco de dados.

Verifique:

- Novas tabelas.
- Alterações de colunas.
- Remoção de colunas.
- Índices.
- Foreign keys.
- Constraints.
- Volume de dados.
- Locks.
- Tempo estimado.
- Compatibilidade com versões anteriores.
- Estratégia de rollback.

Avalie especialmente migrations que possam:

- Bloquear tabelas grandes.
- Reescrever grandes volumes de dados.
- Remover informações.
- Alterar tipos incompatíveis.
- Causar indisponibilidade.

Quando possível, prefira o padrão expand-contract:

1. Expandir o schema de maneira compatível.
2. Liberar código compatível com o schema antigo e novo.
3. Migrar dados de maneira controlada.
4. Remover estruturas antigas em uma etapa posterior.

Não execute migrations em produção durante a análise.

### Fase 5 — Dependências

Avalie:

- Alterações em `composer.json`.
- Alterações em `composer.lock`.
- Alterações em `package.json`.
- Alterações em lockfiles.
- Versões de runtime.
- Compatibilidade entre dependências.
- Vulnerabilidades conhecidas.
- Dependências desnecessárias.

Verifique se o processo de instalação da release é reproduzível.

Não atualize dependências automaticamente apenas para eliminar alertas.

### Fase 6 — Configurações de ambiente

Identifique novas variáveis e configurações necessárias.

Verifique:

- Variáveis de ambiente.
- Secrets.
- Configurações de cache.
- Filas.
- Serviços externos.
- Conexões de banco.
- URLs.
- Certificados.
- Permissões.
- Configurações de runtime.

Não registre valores secretos.

Documente somente:

- Nome da variável.
- Finalidade.
- Obrigatoriedade.
- Ambiente aplicável.
- Exemplo seguro, quando possível.

### Fase 7 — Compatibilidade operacional

Avalie:

- Compatibilidade entre versões.
- Compatibilidade de banco.
- Workers.
- Processos agendados.
- Cron.
- Filas pendentes.
- Cache.
- Sessões.
- Arquivos armazenados.
- Integrações externas.
- Health checks.

Em sistemas com múltiplas instâncias, considere a ordem de atualização e a coexistência temporária entre versões.

### Fase 8 — Estratégia de deploy

Prepare um procedimento ordenado contendo:

1. Pré-verificações.
2. Backup ou snapshot, quando necessário.
3. Preparação do ambiente.
4. Instalação de dependências.
5. Migrations compatíveis.
6. Publicação do código.
7. Atualização de configurações.
8. Reinicialização controlada de processos, quando necessária.
9. Validação de health checks.
10. Monitoramento inicial.

Adapte a sequência à arquitetura real do projeto.

Não invente comandos específicos de infraestrutura sem inspecionar os scripts e procedimentos existentes.

### Fase 9 — Estratégia de rollback

Defina:

- Condições para rollback.
- Responsável pela decisão.
- Procedimento de reversão.
- Versão anterior disponível.
- Impactos nas migrations.
- Compatibilidade dos dados.
- Recuperação de arquivos.
- Recuperação de configurações.
- Validação após rollback.

Importante:

Rollback de código não significa rollback seguro do banco de dados.

Se uma migration não for reversível sem perda de dados, documente essa limitação e proponha uma estratégia alternativa de recuperação.

### Fase 10 — Observabilidade pós-release

Defina o que deve ser acompanhado após a liberação:

- Taxa de erros.
- Exceções.
- Latência.
- Disponibilidade.
- Filas.
- Jobs com falha.
- Consultas lentas.
- Consumo de recursos.
- Integrações externas.
- Indicadores de negócio.

Estabeleça sinais de alerta e condições de interrupção da liberação.

## 6. Diretrizes específicas para Laravel

Quando aplicável, verifique:

### Aplicação

- Versão do PHP.
- Versão do Laravel.
- Extensões necessárias.
- `composer.lock`.
- Configurações de produção.
- Cache de configuração.
- Cache de rotas.
- Cache de views.

### Banco de dados

- Migrations pendentes.
- Índices.
- Locks.
- Compatibilidade entre versões.
- Estratégia de rollback.

### Filas

- Workers.
- Supervisor ou mecanismo equivalente.
- Reinicialização controlada.
- Jobs pendentes.
- Failed Jobs.
- Compatibilidade de payloads serializados.

### Scheduler

- Cron.
- Comandos agendados.
- Execuções concorrentes.
- Locks de tarefas.

### Comandos de validação

Quando aplicáveis:

```bash
composer install --no-dev --prefer-dist --optimize-autoloader
```

```bash
php artisan about
```

```bash
php artisan migrate:status
```

```bash
php artisan test
```

```bash
php artisan route:list
```

Não execute comandos de produção sem autorização e avaliação de impacto.

## 7. Artefatos obrigatórios

Utilize `docs/dev-workflow/`.

### RELEASE.md

O documento deve conter:

1. Identificação da versão.
2. Escopo.
3. Branch e commit de referência.
4. Alterações incluídas.
5. Revisões.
6. Resultados dos testes.
7. Dependências.
8. Migrations.
9. Configurações necessárias.
10. Procedimento de deploy.
11. Plano de rollback.
12. Monitoramento.
13. Riscos residuais.
14. Parecer final.

### CHANGELOG.md

Quando aplicável, prepare um changelog organizado em:

- Added.
- Changed.
- Fixed.
- Security.
- Deprecated.
- Removed.

Não invente alterações. Utilize apenas mudanças confirmadas no código e no histórico.

### STATUS.md

Atualize:

- Estado da preparação.
- Versão analisada.
- Pendências.
- Bloqueios.
- Resultado da validação.

## 8. Estados da release

Utilize:

- `DRAFT`: preparação iniciada.
- `VALIDATING`: verificações em andamento.
- `BLOCKED`: existem impedimentos.
- `READY`: release tecnicamente preparada.
- `AUTHORIZED`: execução autorizada pelo responsável.
- `DEPLOYED`: deploy confirmado.
- `ROLLED_BACK`: reversão executada.
- `FAILED`: liberação falhou.

Somente o responsável autorizado pode conceder autorização de deploy.

Nunca altere para `AUTHORIZED` por iniciativa própria.

Nunca declare `DEPLOYED` sem confirmação da execução.

## 9. Integração com outras skills

### /dev-planning

Fornece requisitos, dependências e decisões arquiteturais.

### /dev-code

Fornece informações sobre alterações implementadas.

### /dev-review

Fornece o parecer independente da implementação.

### /dev-security

Fornece a avaliação de segurança e os riscos residuais.

### /dev-debug

Pode investigar problemas encontrados durante a preparação ou execução da release.

### /dev-docs

Pode preparar documentação complementar de instalação, operação e manutenção.

## 10. Critérios de prontidão

Uma release poderá ser classificada como `READY` quando:

- O escopo estiver definido.
- As implementações estiverem concluídas.
- As revisões estiverem aprovadas.
- Os testes necessários tiverem passado.
- As migrations estiverem avaliadas.
- As dependências estiverem verificadas.
- As configurações estiverem documentadas.
- O procedimento de deploy estiver definido.
- O rollback estiver planejado.
- Os riscos residuais estiverem registrados.
- Não existirem bloqueios impeditivos.

`READY` não significa autorização para deploy.

## 11. Formato da resposta final

### Identificação

Versão, branch, commit e ambiente.

### Resumo

Escopo da release.

### Validações

Testes, revisões e verificações executadas.

### Banco de dados

Migrations, riscos e estratégia de recuperação.

### Configurações

Variáveis e dependências necessárias.

### Deploy

Procedimento proposto.

### Rollback

Condições e procedimento de reversão.

### Riscos

Pendências e limitações.

### Parecer

`READY`, `BLOCKED` ou outro estado aplicável.

### Próxima ação

Informe se a release está preparada ou se necessita de autorização para execução.

## 12. Critério de sucesso

A preparação será considerada concluída quando:

- A versão estiver identificada.
- O escopo estiver validado.
- As implementações estiverem revisadas.
- Os testes estiverem registrados.
- As migrations estiverem avaliadas.
- As configurações estiverem documentadas.
- O deploy estiver planejado.
- O rollback estiver definido.
- A observabilidade estiver prevista.
- RELEASE.md e STATUS.md estiverem atualizados.

**Regra final:** uma release tecnicamente preparada não é automaticamente autorizada. Preserve o controle humano sobre operações que possam afetar ambientes compartilhados ou produção.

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