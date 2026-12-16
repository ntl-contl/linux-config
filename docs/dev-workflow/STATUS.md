# STATUS — linux-config

- **Planejamento:** `APPROVED` (aprovado pelo usuário em 2026-12-11)
- **Atualizado em:** 2026-12-16
- **Etapa atual:** nenhuma em aberto; STEP-001 a 018 aprovadas (RVW-023); STEP-019 aguardando TEST-034 (RVW-024).
- **Emenda 6 (tokens):** `APPROVED`; STEP-017 `APPROVED` (RVW-022; REV-048 LOW aberto), 018 `APPROVED` (RVW-023), 019 `BLOCKED` (RVW-024: sem achados; falta TEST-034 em sessão real), 020 `PENDING`.

## Etapas previstas

| Etapa | Título | Status | Depende de |
|---|---|---|---|
| STEP-001 | Estrutura base e `.gitignore` | APPROVED | — |
| STEP-002 | Biblioteca `lib/common.sh` | APPROVED | 001 |
| STEP-003 | Módulos tmux e bash | APPROVED | 002 |
| STEP-004 | Módulo claude (skills, agents, CLAUDE.md) | APPROVED | 002 |
| STEP-005 | Settings por perfil + validação de escrita sobre symlink | APPROVED | 004 |
| STEP-006 | `install.sh` (flags, uninstall) | APPROVED | 003, 004, 005 |
| STEP-007 | Bootstrap de pacotes (apt + TPM) | APPROVED | 006 |
| STEP-008 | Testes automatizados e lint | APPROVED | 002 (evolui junto) |
| STEP-009 | README e migração desta máquina | APPROVED | 006, 007, 008 |
| STEP-010 | `install.sh --check` (diagnóstico somente leitura) | APPROVED | 006, 008 |
| STEP-011 | `--check`: destino ilegível e pai sem escrita (REV-030, REV-032) | APPROVED | 010 |
| STEP-012 | Métricas e baseline | APPROVED | — |
| STEP-013 | Núcleo, context.py, referências, templates | APPROVED | 012 |
| STEP-014 | Skills e agentes reescritos; revisão em fork | APPROVED | 013 |
| STEP-015 | Geração do plugin | APPROVED | 014 |
| STEP-016 | dev-retro e LESSONS.md | APPROVED | 012, 013 |
| STEP-017 | Métricas de todas as sessões e baseline | APPROVED | — |
| STEP-018 | Remover o plugin antigo duplicado | APPROVED | — |
| STEP-019 | Limite de contexto | BLOCKED | 017 |
| STEP-020 | Redução da saída | PENDING | 017, 019 |

## STEP-001 — registro de execução

- **Arquivos criados:** `.gitignore`
- **Arquivos modificados:** `docs/dev-workflow/ROADMAP.md` (status → APPROVED), `docs/dev-workflow/STATUS.md`, `docs/dev-workflow/REVIEW.md` (novo)
- **Diretórios:** não criados nesta etapa — git não versiona diretórios vazios e o protocolo proíbe documentos vazios; cada diretório nasce com o conteúdo do step correspondente.
- **Testes:** critério de aceitação do STEP-001 e TEST-012 (parcial) — ver `REVIEW.md`. Resultado: PASS.
- **Revisão:** RVW-001 — CHANGES_REQUESTED. REV-001 (MEDIUM, SECURITY): `.gitignore` não bloqueia `sessions/*.key`, `settings.local.json`, `projects/` e outros estados do Claude. REV-002 (LOW), REV-003 (INFO).
- **Correção:** `.gitignore` com lista de permissão em `claude/` (ADR-005); ver `REVIEW.md`.
- **Revisão:** RVW-002 — APPROVED. REV-001 a REV-003 resolvidos; REV-004 (INFO) encaminhado para STEP-008/STEP-009.
- **Commit:** não realizado (aguardando solicitação do usuário).

## STEP-002 — registro de execução

- **Arquivos criados:** `lib/common.sh` (biblioteca), `tests/test_common.sh` (testes da biblioteca; adiantado do STEP-008, conforme "evolui junto")
- **Testes:** `TMPDIR=<scratch> ./tests/test_common.sh` → 13 PASS / 0 FAIL; `shellcheck -x lib/common.sh tests/test_common.sh` → sem avisos; testes de mutação: 11 de 11 mutações detectadas. Detalhes em `REVIEW.md`.
- **TEST-005 (`--only`):** NOT_APPLICABLE nesta etapa, porque depende das opções do `install.sh` (STEP-006).
- **Revisão:** RVW-003 — CHANGES_REQUESTED. REV-005 (MEDIUM): falha de `mv`/`ln` ignorada quando chamado com `||`, o que cria o link dentro do diretório do usuário e informa sucesso falso. REV-006 (LOW): `..` contorna as validações. REV-007 (LOW): barra final quebra a idempotência. REV-008 (INFO): `HOME` com barra final.
- **Correção:** verificação de cada comando, `ln -T`, normalização de caminhos e `HOME`; 6 testes de regressão; 19/19 PASS; 20/20 mutações detectadas. Ver `REVIEW.md`.
- **Revisão:** RVW-004 — APPROVED. REV-005 a REV-008 resolvidos. Novos: REV-009 (LOW, destino que contém o repo é aceito; corrigir antes do STEP-006) e REV-010 (INFO, dry-run não antecipa falhas de permissão).
- **Correção REV-009:** guarda para destino que contém o repo; 20/20 PASS; 4/4 mutações detectadas.
- **Revisão:** RVW-005 — APPROVED. REV-009 resolvido; sem regressões (19/19 mutações anteriores detectadas).
- **Commit:** não realizado.

## STEP-003 — registro de execução

- **Arquivos criados:** `tmux/tmux.conf`, `bash/bashrc`, `bash/devenv` (cópias idênticas), `modules/tmux.sh`, `modules/bash.sh`, `tests/helpers.sh`, `tests/test_modules.sh`
- **Arquivos modificados:** `tests/test_common.sh` (usa `helpers.sh`), `docs/dev-workflow/DECISIONS.md` (ADR-006)
- **Testes:** `test_common.sh` 20/20; `test_modules.sh` 10/10; shellcheck sem avisos; 8/8 mutações detectadas (com controle). Detalhes em `REVIEW.md`.
- **P-1:** sem resposta do usuário; escopo mantido (não movido).
- **Revisão:** RVW-006 — APPROVED. REV-011 (LOW): `sed -i` e ferramentas similares substituem o link e o repo diverge sem aviso → STEP-006/STEP-009/`/dev-planning`. REV-012 (LOW): testes acoplados aos aliases pessoais do devenv → STEP-008.
- **Limpeza:** 7 sockets órfãos do tmux criados durante a etapa removidos de `/tmp/tmux-1000/`; o socket `default` do usuário não foi tocado.
- **Commit:** não realizado.

## STEP-004 — registro de execução

- **Arquivos criados:** `claude/skills/**` (8 skills, 12 arquivos), `claude/agents/*.md` (3), `claude/CLAUDE.md` (vazio, como o original), `modules/claude.sh`
- **Arquivos modificados:** `tests/test_modules.sh` (+5 testes), `tests/helpers.sh` (`LC_ALL=C` no `snapshot`)
- **Testes:** `test_common.sh` 20/20; `test_modules.sh` 15/15; shellcheck sem avisos; 8/8 mutações do módulo detectadas (controle 15/15). Detalhes em `REVIEW.md`.
- **Commit:** não realizado.
- **Revisão:** RVW-007 — APPROVED. REV-013 (LOW): skill/agent removido ou renomeado no repo deixa link órfão, que nem o uninstall remove → STEP-006. REV-014 (INFO): TEST-010 apaga diretórios vazios antes de comparar → STEP-008 (opcional). P-4 obrigatória antes do STEP-009.

## STEP-005 — registro de execução

- **Arquivos criados:** `claude/profiles/{default,terminal}/settings.json`
- **Arquivos modificados:** `modules/claude.sh` (settings por perfil), `tests/helpers.sh` (`skip`/SKIP), `tests/test_modules.sh` (+4 testes), `DECISIONS.md` (ADR-007)
- **Resultado do teste de escrita (P-3):** o Claude Code 2.1.345 grava **através** do link (3 comandos `claude plugin`, ambiente isolado) → link comum, sem contingência (ADR-007). O `/config` interativo não foi exercitado (exige login): confirmar na migração.
- **Testes:** `test_common.sh` 20/20; `test_modules.sh` 19/19 (18 + 1 SKIP sem `claude`); shellcheck sem avisos; 5/5 mutações detectadas.
- **Commit:** não realizado.
- **Revisão:** RVW-008 — CHANGES_REQUESTED. REV-015 (MEDIUM): sem `jq`, TEST-011 é pulado e TEST-016 falha com mensagem enganosa; o `jq` não está na lista de pacotes. REV-016 (INFO): desvio `/config` → `claude plugin` aceito, com confirmação do `/config` no STEP-009.
- **Correção do RVW-008:** REV-015 corrigido. `jq` substituído por helpers em `python3` (`json_object`, `json_eval`, `require_python3`) + meta-teste TEST-011b. Sem `jq`: 20/20; sem `python3`: 3 SKIP explícitos; 6/6 mutações detectadas.
- **Revisão da correção:** RVW-009 — APPROVED. Sem apontamentos novos.

## STEP-006 — registro de execução

- **Arquivos criados:** `install.sh`, `tests/test_install.sh`
- **Arquivos modificados:** `lib/common.sh` (`prune_orphans`, `warn_if_diverged`, `warn_if_not_writable`, resumo), `DECISIONS.md` (ADR-008)
- **Pendências encaminhadas e tratadas:** REV-010 (dry-run sem permissão), REV-011 (aviso de destino divergente), REV-013 (links órfãos), aviso do `settings.json` no uninstall
- **Testes:** `test_install.sh` 16/16; `test_common.sh` 20/20; `test_modules.sh` 20/20; shellcheck sem avisos; 18/19 mutações detectadas (a sobrevivente era código morto, removido); dry-run no HOME real sem alterações (29 links, 28 backups, 0 divergentes, 0 erros).
- **Commit:** não realizado.
- **Revisão:** RVW-010 — CHANGES_REQUESTED. REV-017 (MEDIUM): `BACKUP_DIR` do ambiente desvia os backups para fora do HOME. REV-018 (LOW): `_DOTFILES_COMMON_LOADED` do ambiente quebra o script. REV-019 (LOW): aviso do settings no `--uninstall --dry-run` diz "foi removido". REV-020 (INFO): `sh install.sh` e verificação sem efeito no teste de `--packages`.
- **Correção do RVW-010:** REV-017/018 (`unset BACKUP_DIR _DOTFILES_COMMON_LOADED` no `install.sh`), REV-019 (aviso no condicional no dry-run), REV-020 (guarda contra `sh`; teste de ordem dos pacotes sem dry-run). `test_install.sh` 19/19; 5/5 mutações detectadas; dry-run real sem alterações.
- **Revisão da correção:** RVW-011 — APPROVED. Sem apontamentos novos.

## STEP-007 — registro de execução

- **Arquivos criados:** `packages/apt.txt`, `scripts/install-packages.sh`, `tests/test_packages.sh`, `tests/container/test017_ubuntu.sh`
- **Arquivos modificados:** `install.sh` (fase `--plugins` depois dos links), `tests/test_install.sh` (script falso distingue as fases), `DECISIONS.md` (ADR-009)
- **Testes:** `test_packages.sh` 20/20; `test_install.sh` 19/19; `test_common.sh` 20/20; `test_modules.sh` 20/20; shellcheck sem avisos; 12/12 mutações; **TEST-017 em container Ubuntu 24.04: 22/22** (pacotes, TPM, `tmux-wifi`, links, tmux e bash funcionando, idempotência, suítes dentro do container).
- **O-1:** resolvido para quem usa `--packages` (TPM instalado).
- **Commit:** não realizado.
- **Revisão:** RVW-012 — APPROVED. Caminho com `sudo` real validado em container. REV-021 (LOW): `PACKAGES_FILE`/`TPM_REPO` do ambiente passam pelo `install.sh`. REV-022 (LOW): ramo "plugins não instalados por erro nos links" sem teste. Ambos → STEP-008.

## STEP-008 — registro de execução

- **Arquivos criados:** `tests/run.sh`, `tests/test_security.sh`
- **Arquivos modificados:** `install.sh` (REV-021), `tests/test_packages.sh` (REV-021/022), `tests/test_modules.sh` (REV-012/014, socket), `tests/container/test017_ubuntu.sh` (usa o run.sh), `DECISIONS.md` (ADR-010)
- **Testes:** `tests/run.sh` rc 0 (shellcheck 14 arquivos + 86 testes em 5 suítes); comportamento do run.sh verificado com 5 cenários de falha; 10/10 mutações; TEST-017 no container com o run.sh: 0 falhas.
- **Pendências resolvidas:** REV-012, REV-014, REV-021, REV-022, N-1, REV-004 (parte do teste).
- **Commit:** não realizado.
- **Revisão:** RVW-013 — APPROVED. REV-023 (LOW): resumo do run.sh esconde SKIP. REV-024 (INFO): erros de leitura silenciados na varredura. REV-025 (LOW): nomes de pasta proibidos em qualquer nível.

## STEP-009 — registro de execução

- **Feito:** `README.md`. REV-023 (o resumo do `run.sh` mostra os testes pulados) e REV-025 (pastas de estado proibidas só na raiz de `claude/` e dos perfis), com teste. `tests/run.sh` rc 0.
- **P-4 resolvida** (com autorização do usuário): skill e agent de teste linkados em `~/.claude-terminal` foram lidos por uma sessão nova (códigos aleatórios devolvidos). Atalhos de teste removidos em seguida.
- **Migração aplicada:** `./install.sh` → 29 links, 28 backups, 0 erros, rc 0; 2ª execução com 29 já corretos. Backup em `~/.dotfiles-backup/20261211-110706-982743`, idêntico ao repo nos 28 itens (`*~` preservados no backup).
- **TEST-018 (parcial):** bash -i carrega o devenv (`claude-alt`, PS1); tmux carrega `~/.tmux.conf` num servidor isolado (o `default` não foi tocado); `claude` (perfil default) executa os 7 comandos `/dev-*`, e um trecho não adivinhável confirma a leitura. `/dev-inexistente` é rejeitado. Agents nos dois perfis.
- **Observação:** as skills `dev-*` têm `disable-model-invocation: true`, então só aparecem como comandos, não na lista de skills do modelo.
- **TEST-018 concluído:** `claude-alt` (perfil terminal) executa os 7 comandos `/dev-*`, cada um verificado por um trecho literal não adivinhável da seção "1. Objetivo".
- **Pendente (manual, do usuário):** mudar uma opção pelo `/config` interativo e confirmar que `~/.claude-terminal/settings.json` continua link e que a mudança aparece no `git diff` (complemento do TEST-016, que já foi aceito via CLI, REV-016). Não feito por mim para não alterar as configurações reais sem autorização.
- **Revisão:** RVW-014 — APPROVED. REV-026 (INFO): `README.md` do commit inicial sobrescrito sem leitura prévia (sem perda). REV-027 (INFO): evidência por título é fraca em 10/14 casos; mecanismo provado pela P-4.
- **Commit:** não realizado.

## Release v0.1.0 (proposta)

- **Estado:** `READY` (não autorizada). Commit `6d9521d` == `origin/master`. Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md`.
- **Validação:** `tests/run.sh` num clone limpo rc 0 (86 testes + shellcheck); TEST-017 em container Ubuntu 24.04: 0 falhas.
- **Condições recomendadas:** confirmar o `/config` (manual); `/dev-review` do commit `6d9521d` (opcional); decidir sobre a tag `v0.1.0` (só com autorização do usuário).

## STEP-010 — registro de execução

- **Arquivos modificados:** `lib/common.sh`, `install.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`. Nenhum arquivo novo.
- **Testes:** `tests/run.sh` rc 0 (97 testes + shellcheck); `--check` no HOME real: 29 OK, rc 0, sem alterar nada; 12/12 mutações detectadas.
- **Fora desta execução:** TEST-017 em container não reexecutado.
- **Revisão:** RVW-015 — CHANGES_REQUESTED. REV-028 (MEDIUM): TEST-020 depende do `git status` do repo (falha com edição não commitada em `tmux/`/`bash/`; vácuo sem `.git`). REV-029 (LOW): `AUSENTE` indica `./install.sh` quando um ancestral do destino é arquivo (instalação falharia). REV-030 (INFO): destino ilegível vira `ARQUIVO_DIFERENTE`. REV-031 (LOW): problemas do `--check` saem pelo stderr.
- **Correção da RVW-015:** REV-028 (teste sem `git`; vale com edição não commitada e sem `.git`), REV-029 (ancestral que é arquivo → `ERRO`) e REV-031 (estados no stdout) corrigidos, com testes e mutações detectadas; REV-030 (INFO) não tratado. `tests/run.sh` rc 0 (98 testes + shellcheck).
- **Incidente:** a sonda P4 da revisão alterou por alguns minutos a permissão de `claude/skills/dev-code` (restaurada para 775; ver REVIEW.md).
- **Revisão final:** RVW-016 — APPROVED. REV-028, REV-029 e REV-031 resolvidos. Novo: REV-032 (INFO, `--check` não vê ancestral sem permissão de escrita); REV-030 (INFO) permanece. TEST-017 reexecutado no container: 0 falhas.
- **Commit:** não realizado.

## Bloqueios conhecidos

- REV-023 (LOW): mostrar no resumo do `tests/run.sh` a quantidade de testes pulados (STEP-009 ou posterior).
- REV-025 (LOW): restringir `sessions/`, `projects/` etc. à raiz de `claude/` e dos perfis no TEST-012.
- REV-024 (INFO, opcional): falhar quando o grep da varredura não conseguir ler um arquivo.

- REV-021 (LOW): `install.sh` não deve repassar `PACKAGES_FILE`/`TPM_REPO` herdados ao script de pacotes (STEP-008). → **resolvido no STEP-008.**
- REV-022 (LOW): testar que os plugins não são instalados quando há erro nos links (STEP-008). → **resolvido no STEP-008.**

- REV-017, REV-018, REV-019: corrigidos e aprovados (RVW-011).
- REV-020 (INFO): guarda contra `sh` e teste corrigidos; falta o README instruir `./install.sh`/`bash install.sh` (STEP-009).

Nenhum. Pendências não bloqueantes:

- P-1: mover `LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` do `.profile` para o `devenv`? Sem resposta; STEP-003 manteve o escopo (não movido). Pode ser aplicado depois. → **RESOLVIDA (pós-STEP-009, a pedido do usuário):** `export LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN=1` movido para `bash/devenv` e removido do `~/.profile` (cópia em `~/.dotfiles-backup/profile-20261211-144243/`). Efeito: a variável vale só em shells interativos do bash, não em sessões gráficas/login não interativo. `tests/run.sh` rc 0. Alteração ainda não commitada.
- O-1 (STEP-003): sem TPM (antes do STEP-007), o `run` do TPM no `tmux.conf` falha (127) e o tmux mostra uma mensagem ao iniciar. Preexistente; melhoria opcional com `if-shell`. → **Resolvido no STEP-007** para quem usa `--packages`; sem ele, comportamento idêntico ao da config original.
- P-2: skills `dev-*` locais como fonte de verdade — assumido "sim" (sem objeção do usuário).
- P-3: **resolvida no STEP-005** (ADR-007): link preservado pelo CLI. Pendente apenas a confirmação pelo `/config` interativo na migração (STEP-009).
- Proposta ao `/dev-planning`: reduzir a probabilidade do RISK-001 para `settings.json` (3 → 1); registrar o desvio do TEST-016 (manual → automatizado). → **atendida pela Emenda 1 do ROADMAP (2026-12-11):** RISK-001a (settings) P=2, I=2, LOW; RISK-001b (demais linkados) P=3, I=2, MEDIUM. O desvio do TEST-016 (CLI em vez de `/config`) continua registrado no REV-016/ADR-007.
- P-4 (STEP-004): → **RESOLVIDA no STEP-009** (skill e agent via symlink lidos por sessão nova). Texto original: confirmar que o Claude Code descobre skills (diretório linkado) e agents (arquivo linkado) via symlink.** Validação segura proposta: uma skill de teste linkada em `~/.claude-terminal/skills/` e uma sessão nova do `claude-alt`. **Condição obrigatória para o STEP-009** (RVW-007); fazer com autorização do usuário. Se falhar, a ADR-002 volta ao `/dev-planning`.
- REV-015 (MEDIUM): corrigido e aprovado (RVW-009).
- `python3` declarado em `packages/apt.txt` (STEP-007).
- `--uninstall` deixa o perfil sem `settings.json`: aviso no uninstall feito (STEP-006); falta documentar no README (STEP-009).
- ~~REV-013 (LOW): limpeza de links órfãos (alvo dentro do repo e inexistente) em `<perfil>/skills/` e `<perfil>/agents/`, na instalação e no `--uninstall` (STEP-006).~~ → tratado no STEP-006 (aprovado, RVW-011)
- REV-014 (INFO, opcional): no TEST-010, remover só os diretórios esperados com `rmdir` (STEP-008). → **resolvido no STEP-008.**
- ~~REV-011 (LOW): destacar no `install.sh` (dry-run/resumo) destinos que deixaram de ser link (STEP-006); documentar no README (STEP-009); ampliar o RISK-001 para todos os arquivos linkados (`/dev-planning`).~~ → aviso no install.sh feito no STEP-006 (aprovado, RVW-011); README e RISK-001 ainda pendentes (STEP-009 e `/dev-planning`)
- REV-012 (LOW): derivar dos próprios arquivos as expectativas dos TEST-008b/c, em vez de aliases fixos (STEP-008). → **resolvido no STEP-008.**
- ~~REV-010 (INFO, opcional): dry-run avisar sobre falta de permissão (pode entrar no STEP-006).~~ → tratado no STEP-006 (aprovado, RVW-011)
- REV-004 (INFO): documentar exceções `!` do `.gitignore` em `claude/` (STEP-009) e avaliar teste no STEP-008. → teste feito no STEP-008; falta a documentação (STEP-009).
- N-1: a varredura de segredos do TEST-012 precisa usar padrões de valor real (ex.: `sk-ant-[A-Za-z0-9_-]{20,}`), pois os padrões genéricos casam com a própria descrição do teste no ROADMAP. Aplicar no STEP-008. → **resolvido no STEP-008.**

## Release v0.2.0 — preparação (2026-12-11)

- **Estado:** `DEPLOYED` (publicada). Autorizada pelo usuário; commit `722fe7b` e tag `v0.2.0` enviados e confirmados no remoto. Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md`.
- **Histórico reescrito** (autorizado pelo usuário): linha de coautoria removida de 5 commits, árvores idênticas; tag `v0.1.0` recriada em `af930ce`; `force push` feito (`origin/master` == `6e8ce19`). Tabela de hashes antigos e novos na seção 9 do `RELEASE.md`. Os hashes citados mais acima neste arquivo (por exemplo `6d9521d`, agora `3b5017c`) são os anteriores.
- **Validação:** clone limpo de `6e8ce19`: `tests/run.sh` rc 0 (98 testes), container Ubuntu 24.04 com 0 falhas.

## STEP-011 — registro de execução

- **Arquivos modificados:** `lib/common.sh`, `tests/helpers.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`, `docs/dev-workflow/REVIEW.md`, `docs/dev-workflow/STATUS.md`. Nenhum arquivo novo; nenhum teste existente editado.
- **Testes:** `tests/run.sh` rc 0 (104 testes + shellcheck); `--check` no HOME real: 29 OK, rc 0, sem escrita; 10/11 mutações detectadas (a restante é mutante equivalente); container sem falhas (os testes de permissão são pulados como root).
- **Critérios 1..6:** PASS (evidências no `REVIEW.md`).
- **Revisão:** RVW-017 — APPROVED. REV-033 (LOW): `skip_if_root` faz os testes de permissão de `test_common` contarem como PASS como root; REV-034 (INFO): falsos-OK vizinhos (destino-diretório `555`, backup sem escrita, duas mensagens).
- **Correção do REV-033:** `skip_if_root` passa a usar `skip`; como root, 5 testes viram `SKIP` (antes PASS vazio). Sem revisão independente (helper de teste).
- **Commit:** não realizado.

## Emenda 4 — STEP-011 (planejamento, 2026-12-11)

- **Estado:** Emenda `APPROVED` pelo usuário em 2026-12-11; STEP-011 `APPROVED` na RVW-017.
- **Escopo:** REQ-019, STEP-011, TEST-023 a TEST-025, RISK-008; trata REV-030 e REV-032. Entrega sugerida: `v0.2.1`.
- **Decisão confirmada:** estender o REV-032 a todos os estados que recomendam `./install.sh` (não só `AUSENTE`).

## Release v0.2.1 — preparação (2026-12-11)

- **Estado:** `READY` (não autorizada). Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md` (`0.2.1`, proposta).
- **Escopo:** STEP-011 (REV-030, REV-032) e REV-033. Fora: REV-034 (INFO).
- **Validação:** `tests/run.sh` rc 0 (104 testes); cópia limpa sem `.git`; container Ubuntu 24.04 sem falhas; `--check` no HOME real 29 `OK`.
- **Commit de referência:** o apontado pela tag `v0.2.1`.

## Próxima ação recomendada

0. Release v0.2.1 commitada, tagueada e enviada a pedido do usuário; registrar `DEPLOYED` quando ele pedir.
1. Release v0.2.0 concluída. Este registro de `DEPLOYED` só entra no repositório num próximo commit, quando o usuário pedir.
2. **Manual (usuário):** confirmar o `/config` num `claude-alt` (RISK-001a); recarregar o tmux (`tmux source-file ~/.tmux.conf`).
3. Opcional: REV-030 e REV-032 (INFO) numa próxima etapa.

## STEP-012 a STEP-016 — registro de execução (2026-12-14, Emenda 5)

- **Arquivos:** `claude/skills/**`, `claude/agents/*.md`, `plugin/`, `scripts/build-plugin.sh`, `tests/test_workflow.sh`, `.gitignore`, `README.md`, `CHANGELOG.md`, `docs/dev-workflow/`. Removidas as 5 referências antigas (recuperáveis pelo git).
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK. `claude plugin validate dist/dev-workflow` → aprovado.
- **TEST-030 (execução real, fixture descartável):** `/dev-review` achou o bug plantado, gravou `RVW-001.md`, STATUS e LESSONS; plugin carregado por `--plugin-dir` sem negações. No headless, comandos compostos são negados por falta de aprovação.
- **Não verificado:** skills na interface interativa; `dev-planning`, `dev-code`, `dev-security`, `dev-docs`, `dev-release` e `dev-retro` em execução real; delegação a agentes; efeito sobre qualidade e consumo em projeto real.
- **Pontos de atenção para a revisão:** regras perdidas na condensação (RISK-010); parsing de `metrics.py` e `context.py`; `rm -rf` protegido em `build-plugin.sh`.
- **Pendências do usuário:** `./install.sh --only claude` (cria o link do `dev-retro`); commit; escolher um canal (plugin ou skills de usuário).

## RVW-018 — revisão de STEP-012 a 016 (2026-12-14)

- **Parecer:** CHANGES_REQUESTED. MEDIUM: REV-035 e REV-036 (STEP-012/016, métricas), REV-037 (STEP-013/016, lições cortadas), REV-038 (STEP-015, `rm -rf` em diretório alheio). LOW: REV-039 (STEP-014), REV-040 e REV-041 (STEP-013), REV-042 (STEP-015). Detalhes em `reviews/RVW-018.md`.
- **STEP-014:** aprovada com recomendação (REV-039).
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK. `./install.sh --check` → 31 OK (a pendência do link do `dev-retro` está resolvida).
- **Próximo passo:** `/dev-code` para REV-035 a REV-038; não rodar `build-plugin.sh` apontando para `~/claude-dev-workflow-plugin`.

## Correção da RVW-018 (2026-12-14)

- **REV-035:** texto de agente delegado não altera o resultado; só o fork da própria skill fala pela execução; agentes processados em ordem fixa, fork primeiro (`metrics.py`).
- **REV-036:** `--compare` usa só execuções posteriores ao snapshot (`last_start`; snapshot antigo: data posterior a `to`).
- **REV-037:** lições têm fatia própria (4000 dos 8000 caracteres do estado), descartando as mais antigas com aviso (`context.py`).
- **REV-038:** `build-plugin.sh` só apaga saída com `.dev-workflow-build` e sem `.git`.
- **Evidência:** 4 testes de regressão falharam antes e passam depois; `./tests/run.sh` OK (6 suítes + shellcheck; após o último ajuste em `metrics.py`, só `test_workflow.sh`, 12/0); `claude plugin validate` aprovado.
- **Atenção:** o baseline não foi regravado; a lógica corrigida difere dele em 1 resultado de `dev-review` (`APPROVED` 32 → 33). `dist/dev-workflow` existente não tem o marcador: apagar uma vez antes de gerar no destino padrão.
- **Fora:** REV-039 a REV-042 (LOW), abertos.
- **Próximo passo:** `/dev-review` de STEP-012, 013, 015 e 016.

## RVW-019 — revisão das correções da RVW-018 (2026-12-14)

- **Parecer:** CHANGES_REQUESTED. STEP-012 `APPROVED`; STEP-013 e 015 aprovadas com recomendações; STEP-016 `CHANGES_REQUESTED` por REV-043 (MEDIUM, snapshot cumulativo do `dev-retro`). REV-035 a REV-038 corrigidos. LOW abertos: REV-039 a REV-042 e REV-044. Detalhes em `reviews/RVW-019.md`.
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK; 4 mutações detectadas.
- **Próximo passo:** `/dev-code` para REV-043 (e, se quiser, REV-044).

## Correção da RVW-019 (2026-12-14)

- **REV-043 (STEP-016):** `metrics.py --compare <anterior> --json` gera o snapshot só com as execuções posteriores ao anterior (sem execução nova, herda o corte); o passo 6 do `dev-retro` usa essa forma, em arquivo novo.
- **REV-044 (STEP-013):** `context.py` emite os próximos IDs no início do estado, antes das listas que podem ser cortadas.
- **Arquivos:** `claude/skills/shared/scripts/{metrics,context}.py`, `claude/skills/dev-retro/SKILL.md`, `tests/test_workflow.sh`.
- **Testes:** os dois novos (TEST-026/REV-043 e TEST-027/REV-044) falharam antes da correção; depois, `tests/run.sh` → 6 suítes e shellcheck OK (14 testes em `test_workflow.sh`). `--compare baseline-2026-12-13.json --json` sobre os transcripts reais → só execuções de 2026-12-14.
- **Para a revisão:** skill sem execução no período fica fora do snapshot, e o retro seguinte informa "sem dados anteriores" para ela (intencional: não mistura períodos). `dev-retro` sem execução real.
- **Fora:** REV-039 a REV-042 (LOW), abertos.
- **Próximo passo:** `/dev-review STEP-016`.

## RVW-020 — revisão da correção da RVW-019 (2026-12-14)

- **Parecer:** APPROVED_WITH_RECOMMENDATIONS; STEP-016 `APPROVED`. REV-043 e REV-044 corrigidos. LOW abertos: REV-039 a REV-042 e REV-045. Detalhes em `reviews/RVW-020.md`.
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK; 2 mutações detectadas. `/dev-retro` sem execução real.
- **Próximo passo:** commit quando o usuário pedir; os LOW podem ir numa etapa futura.

## Release v0.3.0 (2026-12-14)

- **Estado:** `DEPLOYED` (tag `v0.3.0` em `9447665`, publicada em `origin`). Validação e procedimento em `RELEASE.md`.

## STEP-017 — registro de execução (2026-12-16)

- **Alterados:** `metrics.py` (`--all`), `tests/test_workflow.sh` (TEST-032), `README.md`; novo `metrics/baseline-tokens-2026-12-16.json` (desde 2026-12-01).
- **Testes:** `tests/run.sh` → 6 suítes e shellcheck OK.
- **Baseline:** saída estimada em raciocínio 63%, ferramenta 30%, texto 7% (insumo do STEP-020); chamadas 200k+ 27%; mediana de cache lido por chamada 140.390.
- **Commit:** não realizado.

## STEP-017 — correções da RVW-021 (2026-12-16)

- **REV-046:** chamada sem bloco `thinking` não soma raciocínio; nas demais, 2,13 chars/token.
- **REV-047:** TEST-032 cobre `--all` com `--since`/`--until`.
- **Evidência:** TEST-032 falhou antes e passa depois; `./tests/run.sh` → 6 suítes e shellcheck OK.
- **Baseline regravado** (4905 chamadas; substitui os números do registro acima): raciocínio 30%, ferramenta 57%, texto 13%; 200k+ 27%; mediana de cache lido 140.012.
- **Atenção:** a origem dominante agora é ferramenta (insumo do STEP-020); a proporção continua sendo estimativa.
- **Commit:** não realizado.

## STEP-018 — registro de execução (2026-12-16)

- **Conta:** o manifesto sincronizado da conta do perfil terminal está sem plugins (`dev-workflow` em `staleDirs`).
- **TEST-033:** sessão headless nova em cada perfil lista só `dev-*`, sem `dev-workflow:*`.
- **Alterados:** `README.md` (como remover o plugin antigo).
- **Observação:** o perfil `~/.claude` guarda cache do 1.0.0 no bucket da outra conta; não é carregado.
- **Commit:** não realizado.

## STEP-019 — registro de execução (2026-12-16)

- **Alterados:** `autoCompactWindow: 183000` em `claude/profiles/{default,terminal}/settings.json`; `core.md` sugere `/clear` entre etapas.
- **Valor:** a documentação mostra disparo ~33 mil abaixo da janela (só nos casos 400k e 1M); ~150 mil é inferência.
- **Evidência:** `claude -p "/autocompact"` nos dois perfis → `183k tokens (from settings)` (CLI 2.1.348); `./tests/run.sh` rc 0 (TEST-029 e TEST-016 PASS; `core.md` 3605 bytes); `install.sh --check` 31 OK.
- **Critérios:** `core.md` ≤ 4500: PASS. Sessão real compacta no limite: BLOCKED (TEST-034, manual).
- **TEST-034:** numa sessão longa, observar em `/context` o ponto da compactação (~150 mil). Se divergir, ajustar a janela.
- **Atenção:** `CLAUDE_CODE_AUTO_COMPACT_WINDOW` ou `/autocompact` (por modelo) sobrepõem a chave.
- **Commit:** não realizado.
