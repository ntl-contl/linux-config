# RELEASE — linux-config v0.1.0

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
