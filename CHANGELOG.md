# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versionamento semântico (0.x).

## [0.2.0] - 2026-12-11

### Added
- `install.sh --check`: diagnóstico somente leitura. Mostra, sem alterar nada, cada destino que não é o link esperado: `AUSENTE`, `LINK_OUTRO`, `QUEBRADO`, `ARQUIVO_IGUAL`, `ARQUIVO_DIFERENTE`, `ORFAO` e `ERRO` (inclui ancestral do destino que é arquivo). Sai com 0 se tudo estiver certo e com 1 se algo divergir. Aceita `--only` e `--dry-run`; com `--uninstall` ou `--packages` é erro de uso (código 2). Os estados saem no stdout, então `./install.sh --check | grep -v '\[ok\]'` mostra só os problemas.
- README: seção "Verificar o estado" com a tabela de estados e o que fazer em cada um.
- Testes TEST-019 a TEST-022 (e casos de apoio): 98 testes no total, contra 86 da 0.1.0.

### Changed
- `lib/common.sh`: a comparação de conteúdo (`content_matches`) e o critério de link órfão (`_is_repo_orphan`) passam a ser compartilhados entre o instalador e o `--check`. Sem mudança de comportamento do `install.sh`.
- Documentação: RISK-001 dividido em 001a (`settings.json`, LOW) e 001b (demais arquivos linkados, reclassificado de MEDIUM para LOW); ADR-011.

### Compatibilidade
- Nenhuma mudança nos destinos, nos backups ou nos módulos. Quem está na 0.1.0 só precisa de `git pull`; os links já apontam para o clone.
- O histórico do repositório foi reescrito depois da 0.1.0 (remoção da linha de coautoria das mensagens); as árvores de arquivos são idênticas. Clones antigos precisam de `git fetch` e `git reset --hard origin/master` (ou novo clone), e a tag `v0.1.0` mudou de hash.

## [0.1.0] - 2026-12-11

### Added
- `install.sh`: instala as configurações como symlinks no HOME, com backup em `~/.dotfiles-backup/`, `--dry-run`, `--only <módulo>`, `--uninstall` e limpeza de links órfãos.
- Módulos `tmux` (`~/.tmux.conf`), `bash` (`~/.bashrc`, `~/.devenv`) e `claude` (dois perfis: skills `dev-*`, agents e `CLAUDE.md` compartilhados; `settings.json` por perfil).
- `--packages`: pacotes apt (`packages/apt.txt`), clone do TPM e instalação dos plugins do tmux depois dos links.
- `.gitignore` em lista de permissão para `claude/`: credenciais e estado de sessão nunca entram no repo.
- `tests/run.sh` (shellcheck e 5 suítes isoladas em HOME temporário, com varredura de segredos) e `tests/container/test017_ubuntu.sh` (instalação real num Ubuntu limpo).
- `README.md` e `docs/dev-workflow/` (roadmap, decisões ADR-001 a 010, status, revisões, release).

### Changed
- `LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` movida do `~/.profile` para `bash/devenv`: passa a valer só em shells interativos do bash.
- `README.md` substituiu o título provisório do commit inicial.

### Security
- Varredura de nomes e valores de segredo (tokens da Anthropic, GitHub e AWS, chaves privadas) em tudo o que seria versionado.
