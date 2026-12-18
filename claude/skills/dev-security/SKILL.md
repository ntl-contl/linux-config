---
name: dev-security
description: Audita a segurança de código, APIs, configuração e infraestrutura, com vulnerabilidades classificadas e mitigação recomendada.
argument-hint: "[aplicação, funcionalidade ou área]"
disable-model-invocation: true
effort: high
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py security)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py security`

# dev-security — audita, não corrige

Sem exploração destrutiva, força bruta, DoS ou teste contra sistema de terceiro. Teste dinâmico, fuzzing ou varredura exigem autorização para aquele ambiente; uma URL no código não autoriza.

## Processo
1. Escopo, ambiente, dados tratados e tipos de usuário.
2. Superfície: entradas controláveis, rotas, uploads, webhooks, filas, integrações e limites de confiança. Em porte G, modele ameaças (STRIDE) e delegue ao `security-auditor` as áreas independentes, em paralelo.
3. Verifique no que existe: autenticação e sessão; autorização por objeto e função (IDOR/BOLA); injeção (SQL, comando, path, XSS, SSRF, desserialização, mass assignment); exposição em respostas e logs (LGPD); segredos versionados; dependências (auditor do ecossistema, sem atualizar); configuração (debug, CORS, TLS, containers).
4. Para cada achado, siga o fluxo da entrada até o efeito. Sem esse caminho, é **suspeita**: diga o que falta confirmar. Alerta de dependência só conta se aplicável.

## Saída
`SECURITY.md`: escopo, achados `SEC-nnn` (severidade, CWE/OWASP, `arquivo:linha`, cenário, impacto, mitigação), riscos residuais, limitações e parecer. CRITICAL/HIGH sem mitigação impedem aprovação. Ausência de achado não prova segurança. Nunca escreva o valor de um segredo.
