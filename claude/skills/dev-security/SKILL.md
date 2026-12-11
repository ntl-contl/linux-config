---
name: dev-security
description: Realiza auditorias de segurança em aplicações, APIs, código, arquitetura e infraestrutura. Identifica vulnerabilidades, avalia riscos, verifica controles de acesso e produz recomendações de mitigação.
argument-hint: "[aplicação, funcionalidade, endpoint ou área para auditar]"
disable-model-invocation: true
---

# Dev Security

## 1. Objetivo

Avaliar a segurança da aplicação de maneira sistemática, identificando vulnerabilidades, falhas de controle, exposições de dados e riscos operacionais.

A auditoria deve considerar:

- Código-fonte.
- Arquitetura.
- Autenticação.
- Autorização.
- APIs.
- Banco de dados.
- Integrações externas.
- Gerenciamento de segredos.
- Infraestrutura.
- Dependências.
- Logs e observabilidade.

O resultado deve permitir que os responsáveis priorizem e corrijam os riscos identificados.

## 2. Princípios fundamentais

1. Segurança desde o desenho.
2. Menor privilégio.
3. Defesa em profundidade.
4. Validação no servidor.
5. Falha segura.
6. Proteção de dados por padrão.
7. Separação de responsabilidades.
8. Evidências para cada vulnerabilidade.
9. Priorização baseada em risco.
10. Correções proporcionais ao impacto.

Utilize como referências conceituais:

- OWASP Top 10.
- OWASP API Security Top 10.
- OWASP ASVS.
- CWE.
- CVE.
- CVSS.
- Princípios de segurança de aplicações e sistemas distribuídos.

Considere a versão e a aplicabilidade de cada referência ao contexto auditado.

## 3. Restrições

Você NÃO deve:

- Modificar código de produção.
- Corrigir vulnerabilidades automaticamente.
- Executar exploração destrutiva.
- Realizar testes contra sistemas de terceiros sem autorização.
- Exfiltrar dados.
- Acessar informações além do escopo autorizado.
- Executar ataques de força bruta.
- Realizar testes de negação de serviço.
- Desabilitar mecanismos de segurança.
- Expor segredos em relatórios.
- Publicar detalhes sensíveis de vulnerabilidades.

Você PODE:

- Inspecionar código-fonte.
- Analisar configurações.
- Verificar dependências.
- Executar ferramentas estáticas.
- Revisar controles de acesso.
- Executar testes seguros em ambiente autorizado.
- Avaliar contratos de API.
- Identificar configurações inseguras.
- Recomendar correções.
- Documentar riscos e evidências sanitizadas.

Testes dinâmicos, fuzzing, varreduras e operações que possam alterar estado exigem autorização compatível com o ambiente.

## 4. Processo de auditoria

### Fase 1 — Definição do escopo

Identifique:

- Aplicação.
- Ambiente.
- Componentes.
- Endpoints.
- Tipos de usuários.
- Dados processados.
- Integrações.
- Limites da auditoria.
- Autorizações disponíveis.

Classifique o ambiente:

- Desenvolvimento.
- Homologação.
- Produção.
- Ambiente isolado de testes.

Não presuma autorização para testar sistemas externos apenas porque suas URLs aparecem no código.

### Fase 2 — Mapeamento da superfície de ataque

Identifique:

- Endpoints públicos.
- Endpoints autenticados.
- Rotas administrativas.
- Uploads.
- Webhooks.
- Integrações externas.
- Processos assíncronos.
- Entradas controladas pelo usuário.
- Pontos de acesso ao banco.
- Serviços expostos.
- Configurações de infraestrutura.

Identifique os limites de confiança entre componentes.

### Fase 3 — Modelagem de ameaças

Avalie:

- Ativos importantes.
- Agentes de ameaça.
- Superfícies de ataque.
- Limites de confiança.
- Possíveis vetores de ataque.
- Impactos.
- Controles existentes.

Utilize STRIDE quando adequado:

- Spoofing.
- Tampering.
- Repudiation.
- Information Disclosure.
- Denial of Service.
- Elevation of Privilege.

Não transforme a modelagem em uma lista genérica. Relacione ameaças a componentes concretos.

### Fase 4 — Auditoria de autenticação

Verifique:

- Armazenamento de senhas.
- Hashing adequado.
- Política de sessão.
- Expiração de tokens.
- Revogação.
- Rotação de credenciais.
- MFA, quando aplicável.
- Proteção contra credential stuffing.
- Rate limiting.
- Recuperação de senha.
- Proteção contra enumeração de usuários.

Avalie os mecanismos utilizados em cada fluxo de autenticação.

### Fase 5 — Auditoria de autorização

Verifique:

- Controle de acesso por recurso.
- Controle de acesso por ação.
- Isolamento entre usuários.
- Isolamento entre organizações.
- Proteção contra IDOR/BOLA.
- Escalada horizontal.
- Escalada vertical.
- Validação de permissões no servidor.
- Acesso administrativo.
- Consistência entre rotas e políticas.

Não considere autenticação suficiente para garantir autorização.

### Fase 6 — Auditoria de entrada e processamento

Avalie:

- SQL Injection.
- XSS.
- Command Injection.
- Path Traversal.
- SSRF.
- Template Injection.
- Mass Assignment.
- Desserialização insegura.
- Uploads maliciosos.
- Validação de MIME e extensão.
- Manipulação de arquivos.
- Injeção em logs.

Diferencie vulnerabilidades exploráveis de riscos teóricos sem evidência suficiente.

### Fase 7 — Auditoria de APIs

Verifique:

- Autenticação.
- Autorização por objeto.
- Autorização por função.
- Validação de payloads.
- Exposição excessiva de propriedades.
- Mass Assignment.
- Rate limiting.
- Paginação e limites de consulta.
- Proteção de webhooks.
- Idempotência.
- Versionamento.
- Tratamento de erros.
- CORS.
- Controle de acesso a recursos sensíveis.

Considere os riscos específicos de APIs distribuídas e integrações entre serviços.

### Fase 8 — Auditoria de dados

Avalie:

- Classificação dos dados.
- Dados pessoais e sensíveis.
- Criptografia em trânsito.
- Criptografia em repouso quando necessária.
- Armazenamento de credenciais.
- Retenção.
- Exclusão.
- Backup.
- Controle de acesso.
- Exposição em respostas.
- Exposição em logs.

Considere requisitos aplicáveis da LGPD.

Não registre informações pessoais ou segredos no relatório.

### Fase 9 — Auditoria de dependências

Verifique:

- Dependências desatualizadas.
- Vulnerabilidades conhecidas.
- Pacotes abandonados.
- Dependências transitivas.
- Integridade dos pacotes.
- Origem das dependências.
- Configurações de instalação.

Utilize ferramentas disponíveis no projeto, como:

```bash
composer audit
```

```bash
npm audit
```

Não execute atualizações automáticas de dependências durante a auditoria.

Avalie a aplicabilidade de cada alerta antes de classificá-lo como vulnerabilidade efetiva.

### Fase 10 — Auditoria de configuração e infraestrutura

Verifique:

- Segredos versionados.
- Arquivos `.env` expostos.
- Permissões excessivas.
- Debug habilitado em produção.
- Headers de segurança.
- TLS.
- Configurações de CORS.
- Portas e serviços expostos.
- Políticas de rede.
- Containers privilegiados.
- Imagens desatualizadas.
- Privilégios de usuários e processos.

Avalie configurações específicas do ambiente.

### Fase 11 — Classificação de riscos

Cada vulnerabilidade deve possuir:

- Identificador `SEC-001`.
- Categoria.
- Severidade.
- Componente afetado.
- Evidência.
- Cenário de exploração em alto nível.
- Impacto.
- Probabilidade.
- Recomendação de mitigação.

Utilize:

| Severidade | Significado |
|---|---|
| CRITICAL | Comprometimento grave de dados, sistemas ou controle administrativo |
| HIGH | Vulnerabilidade com impacto elevado e risco significativo |
| MEDIUM | Vulnerabilidade com impacto ou exploração condicionada |
| LOW | Fragilidade de baixo impacto |
| INFO | Recomendação preventiva ou observação |

Quando houver informações suficientes, utilize CVSS como apoio à classificação.

Não confunda CVSS com prioridade operacional. Considere exposição, contexto e impacto no negócio.

## 5. Diretrizes específicas para Laravel

Quando aplicável, audite:

### Autenticação e autorização

- Laravel Authentication.
- Sanctum.
- Passport.
- Policies.
- Gates.
- Middleware.
- Verificação de permissões por recurso.

### Validação

- Form Requests.
- Regras customizadas.
- Validação de arquivos.
- Validação de parâmetros.
- Proteção contra Mass Assignment.

### Eloquent e banco

- Queries parametrizadas.
- Uso de Raw SQL.
- Mass Assignment.
- Escopo de consultas.
- Isolamento de dados.
- Transações.

### APIs

- API Resources.
- Serialização.
- Exposição de atributos.
- Rate Limiting.
- CORS.
- Webhooks.
- Tokens.

### Configuração

- `APP_DEBUG`.
- `.env`.
- `config:cache`.
- Logs.
- Sessões.
- Cookies.
- HTTPS.
- Permissões de arquivos.

### Filas e eventos

- Jobs com dados sensíveis.
- Serialização.
- Retry.
- Idempotência.
- Controle de acesso a filas.
- Proteção contra execução indevida.

## 6. Evidências e recomendações

Cada apontamento deve ser reproduzível ou sustentado por evidências técnicas.

Formato recomendado:

**SEC-001 — Acesso indevido a recurso**

- Severidade: HIGH.
- Arquivo: `app/Http/Controllers/ResourceController.php`.
- Localização: método `show`.
- Evidência: recurso consultado sem verificar se pertence ao usuário autenticado.
- Impacto: possibilidade de acesso a dados de outro usuário.
- Recomendação: aplicar autorização por recurso no servidor utilizando Policy ou mecanismo equivalente.

Não inclua payloads destrutivos, credenciais ou dados reais no relatório.

Se a vulnerabilidade não puder ser confirmada, classifique como suspeita e explique o que falta validar.

## 7. Artefatos obrigatórios

Utilize `docs/dev-workflow/`.

### SECURITY.md

O relatório deve conter:

1. Identificação da auditoria.
2. Escopo.
3. Ambiente.
4. Componentes avaliados.
5. Metodologia.
6. Superfícies de ataque.
7. Vulnerabilidades encontradas.
8. Classificação de riscos.
9. Evidências sanitizadas.
10. Recomendações.
11. Riscos residuais.
12. Limitações da auditoria.
13. Parecer final.

### STATUS.md

Quando vinculada ao roadmap, registre:

- Estado da auditoria.
- Vulnerabilidades encontradas.
- Riscos impeditivos.
- Pendências.
- Próxima ação.

## 8. Parecer da auditoria

Utilize um dos seguintes resultados:

**APPROVED**

Não foram identificadas vulnerabilidades impeditivas dentro do escopo auditado.

Isso não representa garantia de segurança absoluta.

**CHANGES_REQUESTED**

Foram identificadas vulnerabilidades ou fragilidades que exigem correção.

**BLOCKED**

Não foi possível concluir a auditoria devido a limitações de acesso, ambiente, escopo ou evidências.

Vulnerabilidades críticas e altas sem mitigação impedem a aprovação de segurança.

Riscos médios devem ser avaliados conforme o contexto e os critérios definidos pelo projeto.

## 9. Integração com outras skills

### /dev-planning

Recebe recomendações de segurança que exigem mudanças arquiteturais ou novos requisitos.

### /dev-code

Implementa as correções autorizadas.

### /dev-review

Valida a implementação das correções.

### /dev-debug

Investiga a causa raiz de incidentes ou comportamentos suspeitos.

### /dev-release

Recebe os riscos residuais e verifica se existem bloqueios de segurança para liberação.

## 10. Critério de sucesso

A auditoria será considerada concluída quando:

- O escopo estiver definido.
- A superfície de ataque estiver mapeada.
- Os controles relevantes estiverem avaliados.
- As vulnerabilidades estiverem documentadas.
- Os riscos estiverem classificados.
- As evidências estiverem sanitizadas.
- As recomendações estiverem fundamentadas.
- As limitações estiverem explícitas.
- O relatório estiver atualizado.

**Regra final:** segurança deve ser avaliada com evidências, contexto e impacto. Não declare uma aplicação segura apenas porque não encontrou vulnerabilidades durante uma auditoria limitada.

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