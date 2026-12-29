# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/). Versionamento semântico (0.x).

## [Unreleased]

### Changed
- `~/.claude/CLAUDE.md` e `~/.claude/settings.json` deixam de ser links e passam a ser arquivos locais de cada máquina: o primeiro importa `claude/common.md` (antes `claude/CLAUDE.md`); o segundo é a junção em três vias de `claude/settings.json` com o que a máquina mudou.
- `--check` ganha o estado `DESATUALIZADO`; `--uninstall` preserva o `settings.json` local.

### Migração
- Depois do `git pull`, rode `./install.sh --only claude` em cada máquina. Até lá o link antigo do `CLAUDE.md` fica quebrado. O que estiver só no `settings.json` que você quer manter deve continuar nele antes de instalar.

## [0.4.0] - 2026-12-18

### Added
- Hooks em `claude/hooks/`: `guard-git.sh` (git destrutivo e histórico publicado), `guard-secrets.sh` (segredos e credenciais), `post-edit-check.sh` (sintaxe/estilo do arquivo editado), `session-context.sh` (comandos de teste/lint detectados) e `stop-check.sh` (registro da etapa).
- `permissions.allow` (leitura de git, testes e lint) e `permissions.deny` (`.env`, chaves, `~/.ssh`, `~/.aws`).
- `install.sh --only claude <perfil>...`: perfis nomeados em `~/.claude-<perfil>`; sem nome, `default` em `~/.claude`.
- Regressão provada, limpeza de comentários, histórico publicado e convenção de commit nas skills e no `core.md`; testes sem TTY e autoload em `laravel.md`.
- `jq` em `packages/apt.txt`.

### Changed
- Agentes com bloco comum condensado (cerca de 20% menores); `dev-review` e `dev-security` delegam aos agentes em porte G; `dev-code` testa primeiro o que mudou; `dev-planning` exige verificação por critério; `effort` por skill (`high` em planning, review, security e debug; `low` em docs).
- Um único `claude/settings.json` e um único conjunto de config para todos os perfis (antes: `profiles/default` e `profiles/terminal`).

### Migração
- Rode `./install.sh --only claude` (e `./install.sh --only claude terminal` para quem usa `claude-alt`): os links antigos para `claude/profiles/` ficam quebrados.

## [0.3.0] - 2026-12-14

### Added
- Skill `/dev-retro` e registro de lições por projeto (`LESSONS.md`).
- `shared/scripts/metrics.py` (métricas por execução a partir dos transcripts) e `context.py` (núcleo e estado do projeto injetados em cada skill).
- `scripts/build-plugin.sh` e `plugin/`: o plugin `dev-workflow` 2.0.0 passa a ser gerado deste repositório.
- `tests/test_workflow.sh`.

### Changed
- Skills `dev-*` e agentes reescritos, muito mais curtos; cinco referências viraram `shared/core.md`; Laravel sob demanda; templates entregues só a quem usa.
- `/dev-review` roda em `context: fork`, sem o histórico da implementação, e grava um arquivo por revisão em `reviews/`.
- Decisões usam sempre `ADR-nnn` (antes havia também `DEC-nnn`).

### Fixed
- As skills apontavam para `.claude/skills/shared/...`, relativo ao projeto: o protocolo compartilhado não era encontrado.

### Limitações conhecidas (LOW)
- Cinco arquivos (três agentes, `dev-release` e `dev-retro`) têm frontmatter que um leitor YAML estrito rejeita; o Claude Code aceita (REV-039).
- O `git status` do `context.py` ainda executa filtro definido num `.git/config` hostil, que não vem em `git clone` (REV-040).
- O resumo de próximos IDs omite `ARC`, `SEC`, `PERF`, `BUG` e `HYP` (REV-041); o teste do pacote do plugin não compara todas as skills (REV-042).
- `/dev-retro` ainda não foi executado de ponta a ponta e, com poucas execuções, pode perder a comparação com o "antes" (REV-045).

### Compatibilidade
- Quem está na 0.2.x: `git pull` e `./install.sh`, que cria o link da skill nova `dev-retro`.
- As skills passam a exigir `python3` e execução de shell em skills.

## [0.2.1] - 2026-12-11

### Fixed
- `install.sh --check`: um destino que não pode ser lido deixa de aparecer como `ARQUIVO_DIFERENTE` (com a dica de copiar para o repo) e passa a ser `ERRO` ("não foi possível ler…") (REV-030).
- `install.sh --check`: quando o diretório onde o link seria criado ou trocado não aceita escrita (sem `w` ou sem `x`), os estados que mandavam rodar `./install.sh` (`AUSENTE`, `LINK_OUTRO`, `QUEBRADO`, `ARQUIVO_IGUAL`, `ARQUIVO_DIFERENTE`) passam a ser `ERRO`, como o instalador de fato falharia (REV-032).
- `install.sh --dry-run`: o aviso de falta de permissão passa a cobrir também o diretório sem `x` e o ancestral que é arquivo (antes passava em silêncio).

### Changed
- Testes: `chmod_safe` (só em arquivo ou diretório real dentro do HOME de teste, nunca em link) e limpeza que restaura permissões antes de apagar; `skip_if_root` passa a produzir `SKIP` em vez de um PASS vazio (REV-033). Como root, 5 testes aparecem como pulados (antes, 2 deles contavam como PASS).
- Documentação: Emendas 3 e 4 do roadmap (RISK-001b reclassificado para LOW; STEP-011, REQ-019, RISK-008).
- Total: 104 testes, contra 98 da 0.2.0.

### Limitações conhecidas (INFO, REV-034)
- O `--check` ainda não vê: destino-diretório sem escrita nele mesmo (`555`), `~/.dotfiles-backup` sem escrita, sistema de arquivos somente leitura, `chattr +i` e ACLs. O código de saída continua 1 nos casos em que o estado é divergente; só a dica pode estar errada.

### Compatibilidade
- Nenhuma mudança nos destinos, nos backups ou nos módulos: quem está na 0.2.0 só precisa de `git pull`. Nenhuma mudança de histórico (a reescrita foi antes da 0.2.0).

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
