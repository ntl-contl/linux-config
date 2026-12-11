# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versionamento semântico (0.x).

## [0.1.0] - 2026-12-11 (proposta; ainda sem tag)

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
