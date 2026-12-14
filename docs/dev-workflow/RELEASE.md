# RELEASE — linux-config v0.3.0

- **Estado:** `DEPLOYED` (tag `v0.3.0` em `9447665`, enviada a `origin` em 2026-12-14, a pedido do usuário).
- **Data:** 2026-12-14

## 1. Identificação e escopo

| Item | Valor |
|---|---|
| Versão | `v0.3.0` (SemVer 0.x, MINOR: skill e scripts novos, skills reescritas) |
| Base | `v0.2.1` (`978dd4e`) |
| Código validado | `8a0e341` (STEP-012 a 016); o commit da tag só acrescenta documentação |
| Destino | máquinas Linux pessoais via `git pull` + `./install.sh`. Sem ambiente produtivo |

O plugin `dev-workflow` 2.0.0 tem versão própria e **não é publicado** por esta release.

## 2. Revisões

STEP-012 a 016 aprovadas (RVW-018 a RVW-020). Nenhum achado CRITICAL, HIGH ou MEDIUM aberto. LOW abertos: REV-039 a REV-042 e REV-045. Agentes especializados não foram acionados.

## 3. Testes (em `8a0e341`)

| Verificação | Resultado |
|---|---|
| `tests/run.sh` em clone limpo | 6 suítes (30, 27, 20, 22, 5 e 14) e shellcheck, 0 falhas |
| `scripts/build-plugin.sh` + `claude plugin validate` | aprovado (um aviso informativo: README sem linha de instalação por marketplace) |
| `tests/container/test017_ubuntu.sh` (`ubuntu:24.04`) | 0 falhas |
| HOME falso: `v0.2.1` → `8a0e341` | antes do `install.sh`: 2 `AUSENTE` (`dev-retro`); depois: `--check` rc 0 |
| HOME falso: volta para `v0.2.1` | 2 `ORFAO` (`dev-retro`), que `./install.sh` remove segundo o `--check` (remoção não executada) |
| `./install.sh --check` no HOME real | rc 0, nada fora do esperado |

## 4. Banco, dependências e configuração

Sem migrations nem variáveis novas. `python3` (já em `packages/apt.txt`) passa a ser exigido pelas skills.

## 5. Instalação e rollback

- **Atualizar:** `git pull`, `./install.sh`, `./install.sh --check`.
- **Rollback:** `git checkout v0.2.1` e `./install.sh` (limpa os links órfãos do `dev-retro`).

## 6. Riscos residuais

Os LOW da seção 2 (descritos no `CHANGELOG.md`); `/dev-retro` sem execução real.

---

# Release anterior — v0.2.1 (preservada)

- **Estado:** `READY` (tecnicamente preparada). **Não autorizada**: commit, tag e push dependem do usuário.
- **Data da preparação:** 2026-12-11
- As releases anteriores (v0.2.0 e v0.1.0) estão preservadas no fim deste arquivo.

## 1. Identificação

| Item | Valor |
|---|---|
| Versão proposta | `v0.2.1` (SemVer 0.x, PATCH: correção de falsos-OK do `--check`, sem funcionalidade nova) |
| Branch | `master` |
| Base | `v0.2.0` (`722fe7b`); `origin/master` em `79a2e36` |
| Commit de referência | o commit apontado pela tag `v0.2.1` (`git rev-parse v0.2.1^{commit}`); contém o STEP-011, o REV-033 e esta preparação |
| Destino | máquinas Linux pessoais via `git clone`/`git pull` + `./install.sh`. Sem ambiente produtivo |

## 2. Escopo

STEP-011 (REQ-019, Emenda 4): REV-030 e REV-032 (INFO da RVW-016), mais o REV-033 (LOW da RVW-017). Fora do escopo: REV-034 (INFO, falsos-OK vizinhos). Commits desde a `v0.2.0` (já no repo): `79a2e36` (registro `DEPLOYED`), `e705cf7` (Emenda 4); o STEP-011 ainda será commitado.

Alterações em código (`git diff v0.2.0 -- . ':!docs'`): `lib/common.sh`, `tests/helpers.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`. Nenhum teste existente foi removido; um helper (`skip_if_root`) mudou de comportamento (REV-033). Nenhuma alteração fora do escopo.

## 3. Revisões

| Etapa | Parecer |
|---|---|
| STEP-011 | `APPROVED` na RVW-017 (REV-033 LOW, REV-034 INFO) |
| Correção do REV-033 (pós-RVW-017) | **sem revisão independente**: troca de 1 helper de teste, verificada como root no container e por mutação (volta ao `exit 0` → detectada) |
| STEP-001 a 010 | já `APPROVED` nas versões anteriores |

Limitação: revisão feita na mesma sessão de agente da implementação; agentes especializados não foram acionados.

## 4. Testes

Executados na árvore de trabalho (o commit ainda não existe): numa **cópia limpa sem `.git`** (arquivos versionados e novos) e no repositório real para a suíte de segurança, que depende do git.

| Verificação | Resultado |
|---|---|
| `tests/run.sh` na cópia limpa (uid 1000) | rc 0: shellcheck (14 arquivos), 30, 27, 20 e 22 testes; a suíte de segurança é pulada sem `.git` (5 pulados, esperado) |
| `tests/run.sh` no repositório real (uid 1000) | rc 0: 30, 27, 20, 22 e 5 testes (104), 0 falhas |
| `test_common` e `test_install` como root (container `ubuntu:24.04`) | 5 e 2 testes de permissão pulados com `SKIP`, 0 falhas |
| `tests/container/test017_ubuntu.sh` (instalação num Ubuntu limpo, root) | 0 falhas |
| `./install.sh --check` no HOME real | rc 0, 29 `OK`, stderr vazio, `~/.dotfiles-backup` intacto |
| Mutações (STEP-011: 10 de 11; REV-033: 1 de 1) | detectadas; a restante é mutante equivalente |

Limitação: o container roda como root, que ignora permissões; os testes de permissão só têm efeito fora de root.

## 5. Banco de dados

Não há. Sem migrations.

## 6. Dependências

Nenhuma nova. TPM e `tmux-wifi` continuam sem versão fixada (herdado da 0.1.0).

## 7. Configurações

Nenhuma variável nova nem segredo.

## 8. Procedimento de instalação (equivale ao deploy)

- **Quem está na 0.2.0** (inclusive esta máquina): `git pull`. Os links já apontam para o clone. Conferir com `./install.sh --check` (esperado: rc 0, 29 `OK`).
- **Máquina nova:** como na 0.1.0 (`git clone`, `./install.sh --dry-run --packages`, `./install.sh --packages`, `./install.sh --check`).

## 9. Rollback

- **Código:** `git checkout v0.2.0` (os destinos não mudam entre as versões, então a reversão vale na hora). O `--check` volta ao comportamento anterior (com os dois falsos-OK).
- Sem dados persistentes além de arquivos de configuração. Sem mudança de histórico nesta versão.

## 10. Monitoramento

Não se aplica a serviços. Sinal de problema: `./install.sh --check` com rc 1 ou qualquer linha `[aviso]`/`[erro]`.

## 11. Riscos residuais

1. **`/config` interativo ainda não confirmado** (RISK-001a, P=2). *Ação do usuário.*
2. **REV-034 (INFO)**: `--check` não vê destino-diretório `555`, backup sem escrita, FS somente leitura, `chattr +i` e ACLs; duas mensagens imprecisas (dry-run com arquivo no caminho; origem ilegível).
3. **Testes de permissão só valem fora de root**; como root, aparecem como `SKIP`.
4. **Correção do REV-033 sem revisão independente** (trivial) e revisão da etapa na mesma sessão da implementação.
5. **RISK-001b LOW**: a verificação é manual; nada roda o `--check` sozinho.
6. **TPM e plugins sem versão fixada** (herdado).
7. A sessão `local` do tmux segue com a config antiga até `tmux source-file ~/.tmux.conf`.

## 12. Parecer

**READY**. Código, revisões e testes estão consistentes com a árvore de trabalho validada. `READY` não é autorização: o commit do STEP-011 e desta preparação, a tag `v0.2.1` e o push dependem do usuário.

---

# Release anterior — v0.2.0 (preservada)

- **Estado:** `DEPLOYED` (publicada em 2026-12-11). Autorizada pelo usuário (commit, tag e push), executada e confirmada no remoto: `origin/master` e a tag `v0.2.0` (anotada) apontam para `722fe7b`; a `v0.1.0` segue em `af930ce`.
- **Data da preparação:** 2026-12-11
- A release anterior (v0.1.0) está preservada no fim deste arquivo.

## 1. Identificação

| Item | Valor |
|---|---|
| Versão proposta | `v0.2.0` (SemVer 0.x, MINOR: funcionalidade nova e compatível, `install.sh --check`) |
| Branch | `master` |
| Commit de referência | `6e8ce19` (== `origin/master`), mais o commit desta preparação (CHANGELOG, RELEASE e STATUS), que não altera código |
| Base | `v0.1.0` (`af930ce`) |
| Destino | máquinas Linux pessoais via `git clone` + `./install.sh`. Sem ambiente produtivo |

## 2. Escopo

STEP-010 (REQ-018): `install.sh --check`, mais as Emendas 1 e 3 (reclassificação de RISK-001/RISK-001b) e a Emenda 2 (planejamento do STEP-010). Fora do escopo: REV-030 e REV-032 (INFO, falsos-OK raros do `--check`).

Alterações em código (`git diff --stat v0.1.0..master`): `install.sh`, `lib/common.sh`, `tests/test_common.sh`, `tests/test_install.sh`, `README.md`; o resto é documentação de `docs/dev-workflow/`. Nenhuma alteração fora do escopo.

## 3. Revisões

| Etapa | Parecer |
|---|---|
| STEP-010 | `APPROVED` na RVW-016 (a RVW-015 pediu mudanças: REV-028 MEDIUM, REV-029 e REV-031 LOW, corrigidos e reverificados). INFO em aberto: REV-030, REV-032 |
| STEP-001 a 009 | já `APPROVED` na 0.1.0 |

Limitação: revisão feita na mesma sessão de agente da implementação; agentes especializados não foram acionados.

## 4. Testes (num clone limpo de `6e8ce19`)

| Verificação | Resultado |
|---|---|
| `tests/run.sh`: shellcheck (14 arquivos) + 5 suítes | rc 0: 26, 25, 20, 22 e 5 testes, 0 falhas |
| `tests/container/test017_ubuntu.sh` (`ubuntu:24.04` limpo, root, rede real) | 0 falhas |
| `./install.sh --check` no HOME real | rc 0, 29 `OK`, sem escrita (`~/.dotfiles-backup` intacto) |
| 12 mutações do `--check` + 3 das correções da RVW-015 | todas detectadas pelos testes |

## 5. Banco de dados

Não há. Sem migrations.

## 6. Dependências

Nenhuma nova. TPM e `tmux-wifi` continuam sem versão fixada (risco 2 da 0.1.0).

## 7. Configurações

Nenhuma variável nova nem segredo.

## 8. Procedimento de instalação (equivale ao deploy)

- **Quem está na 0.1.0** (inclusive esta máquina): `git pull` (ou, se o clone for anterior à reescrita do histórico, ver a seção 9). Os links já apontam para o clone, então nada mais é preciso. Para conferir: `./install.sh --check` (esperado: rc 0, 29 `OK`).
- **Máquina nova:** como na 0.1.0 (`git clone`, `./install.sh --dry-run --packages`, `./install.sh --packages`, `./install.sh --check`).

## 9. Rollback

- **Código:** `git checkout v0.1.0` (os destinos não mudam entre as versões, então a reversão vale na hora). O `--check` deixa de existir nessa versão.
- **Histórico reescrito:** o histórico anterior à 0.2.0 foi reescrito em 2026-12-11 (remoção de uma linha de coautoria das mensagens de 5 commits; **árvores idênticas**, conferidas commit a commit). Hashes antigos e novos:

| Commit | Antes | Depois |
|---|---|---|
| Versiona configs | `11c8bef` | `b87da58` |
| Move LIBMYSQL | `6d9521d` | `3b5017c` |
| Prepara a v0.1.0 (tag `v0.1.0`) | `0b51992` | `af930ce` |
| Emenda 1 | `e3a4c5f` | `7f8d373` |
| Emenda 2 | `5e9c0a1` | `51c1998` |
| `--check` | `9be7037` | `fc2ffe7` |
| Emenda 3 | `7f1d0ec` | `6e8ce19` |

  O `first commit` (`5e710b4`) não mudou. Os textos históricos dos documentos (a seção da v0.1.0 abaixo, STATUS, REVIEW) citam os hashes antigos; use a tabela. Backup local do estado anterior: branch `backup/pre-rewrite-7f1d0ec` e tag `backup-v0.1.0-antiga` (só neste clone; não foram enviados). Para desfazer: `git push --force origin backup/pre-rewrite-7f1d0ec:master` e recriar a tag `v0.1.0` em `0b51992`.
- **Outros clones** (se existirem): `git fetch --all --tags --force && git reset --hard origin/master` ou clonar de novo.

## 10. Monitoramento

Não se aplica a serviços. Sinal de problema: `./install.sh --check` com rc 1 ou qualquer linha `[aviso]`.

## 11. Riscos residuais

1. **`/config` interativo ainda não confirmado** (RISK-001a, P=2). *Ação do usuário.*
2. **REV-030 e REV-032 (INFO)**: `--check` classifica destino ilegível como `ARQUIVO_DIFERENTE` e não vê ancestral sem permissão de escrita. Falsos-OK raros.
3. **RISK-001b agora LOW** (Emenda 3): a verificação é manual, nada roda o `--check` sozinho.
4. **Revisão na mesma sessão** da implementação.
5. **TPM e plugins sem versão fixada** (herdado da 0.1.0).
6. **Histórico reescrito**: força `git fetch` + `reset` em clones antigos e muda o hash da tag `v0.1.0`; qualquer link externo para os hashes antigos deixa de resolver.
7. A sessão `local` do tmux segue com a config antiga até `tmux source-file ~/.tmux.conf`.

## 12. Parecer

**READY** na preparação (código, revisões e testes consistentes com `6e8ce19`, sem bloqueios), depois **AUTHORIZED** pelo usuário e **DEPLOYED**: commit `722fe7b` (preparação) e tag `v0.2.0` enviados ao `origin`, confirmados por `git ls-remote`. Não há ambiente produtivo; "publicada" significa disponível para `git clone`/`git pull`.

---

# Release anterior — v0.1.0 (preservada; os hashes citados são os anteriores à reescrita, ver a tabela da seção 9)

- **Estado:** `READY` (tecnicamente preparada). **Não autorizada**: tag e publicação dependem do usuário.
- **Data da preparação:** 2026-12-11

## 1. Identificação

| Item | Valor |
|---|---|
| Versão proposta | `v0.1.0` (não há tags nem padrão de versionamento anterior; SemVer 0.x por ser a primeira versão utilizável) |
| Branch | `master` |
| Commit de referência | `6d9521d` (== `origin/master`; 3 commits no histórico: `5e710b4`, `11c8bef`, `6d9521d`) |
| Destino | máquinas Linux pessoais (Debian/Ubuntu/Mint) via `git clone` + `./install.sh`. Não há ambiente produtivo nem servidor |

## 2. Escopo

Versionamento e instalação por symlinks das configurações de tmux, bash e Claude Code (dois perfis), com pacotes apt, TPM e plugins do tmux. Fora do escopo: git, Doom Emacs, qualquer segredo ou estado de sessão.

STEP-001 a STEP-009 do `ROADMAP.md`, mais a pendência P-1 (LIBMYSQL movido do `~/.profile` para o `devenv`, commit `6d9521d`).

## 3. Revisões

| Etapa | Parecer |
|---|---|
| STEP-001 a STEP-009 | `APPROVED` (RVW-001 a RVW-014; as etapas com `CHANGES_REQUESTED` foram corrigidas e reaprovadas) |
| P-1 (commit `6d9521d`) | **sem `/dev-review` independente**: mudança de 1 linha em `bash/devenv`, coberta pelo `tests/run.sh` e verificada num shell interativo novo |

## 4. Testes (executados nesta preparação, num clone limpo do commit `6d9521d`)

| Verificação | Resultado |
|---|---|
| `tests/run.sh`: shellcheck (14 arquivos) + 5 suítes | rc 0: 20, 19, 20, 22 e 5 testes, 0 falhas, 0 pulados |
| `tests/container/test017_ubuntu.sh` (`ubuntu:24.04` limpo, root, rede real) | 0 falhas: pacotes, TPM, `tmux-wifi`, links, tmux e bash, idempotência e `run.sh` dentro do container |
| Caminho com `sudo` (usuário comum) | verificado na RVW-012 (container) |
| Migração real desta máquina | 29 links, 28 backups, idempotente (STEP-009) |
| Varredura de segredos (TEST-012) | parte do `run.sh`; nenhum arquivo sensível versionado |

Limitação: o clone foi local (o HTTPS do repo privado exige credenciais); o commit é o mesmo do `origin/master`.

## 5. Banco de dados

Não há. Sem migrations.

## 6. Dependências

- Sistema: `tmux git fzf zoxide curl shellcheck python3` (`packages/apt.txt`, instalados só com `--packages`). Sem `composer`/`npm`.
- **TPM** (`https://github.com/tmux-plugins/tpm`) e o plugin `tmux-wifi` são clonados da branch padrão, **sem versão fixada**. Uma mudança no upstream chega na próxima instalação (risco residual 2).

## 7. Configurações

Nenhuma variável nova nem segredo. O instalador usa `HOME` e, só para testes, `PACKAGES_FILE`/`TPM_REPO` (ignoradas pelo `install.sh`, REV-021). Efeito de ambiente conhecido: `LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` agora só vale em shells interativos do bash.

## 8. Procedimento de instalação (equivale ao deploy)

1. `git clone git@github.com:ntl-contl/linux-config.git ~/projects/linux-config && cd ~/projects/linux-config`
2. `./install.sh --dry-run --packages`: conferir a lista e os destinos.
3. `./install.sh --packages` (pede `sudo` para o apt).
4. Validar: terminal novo; `tmux source-file ~/.tmux.conf`; `claude` e `claude-alt` listam os comandos `/dev-*`; `tests/run.sh` (opcional).
5. **Nesta máquina:** já migrada (STEP-009). Atualizações = `git pull` (os links já apontam para o clone).

## 9. Rollback

- **Condição:** erros no instalador, shell ou tmux quebrados, ou Claude Code sem skills/settings.
- **Procedimento:** `./install.sh --uninstall` remove os 29 links. Restaurar à mão o que estava antes a partir de `~/.dotfiles-backup/<data-hora>-<pid>/` (os originais desta máquina estão em `20261211-110706-982743/`; o `.profile` original em `profile-20261211-144243/`). Atenção: sem o link, cada perfil do Claude fica sem `settings.json` até a restauração.
- **Código:** `git revert`/`git checkout <commit-anterior>`; como os links apontam para o clone, a reversão vale na hora.
- **Validação:** terminal novo, `tmux` e `claude` abrem sem erro. Sem dados persistentes além de arquivos de configuração.

## 10. Monitoramento

Não se aplica a serviços. Sinais de problema: mensagem de erro ao abrir shell ou tmux; o aviso do `install.sh` de destino que deixou de ser link (ferramenta que substituiu o arquivo); `claude` sem as skills.

## 11. Riscos residuais

1. **`/config` interativo não confirmado**: o CLI (2.1.345) grava através do link, mas o `/config` não foi executado. Se substituir o link, a ADR-007 volta ao `/dev-planning`. *Ação do usuário.*
2. **TPM e plugins sem versão fixada** (cadeia de fornecimento pelo GitHub). Aceitável para uso pessoal; mitigação futura: fixar um commit.
3. **Commit `6d9521d` sem `/dev-review`** (1 linha).
4. Ferramentas que substituem o arquivo (`sed -i`) quebram o link; o `install.sh` avisa e o README documenta.
5. A sessão `local` do tmux segue com a config antiga até recarregar.
6. Tokens de provedores fora da lista da varredura de segredos não são detectados pelo valor (nomes proibidos cobrem credenciais do Claude).
7. Pendência de planejamento: reclassificar o RISK-001 (propostas em `STATUS.md`).

## 12. Parecer

**READY.** Código, revisões e testes estão consistentes com o commit `6d9521d`, sem bloqueios. Itens 1 e 3 são recomendações (não bloqueantes). `READY` não é autorização: criar a tag `v0.1.0` e enviá-la ao remoto depende do usuário.
