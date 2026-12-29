# linux-config

Minhas configurações do Linux (Mint/Ubuntu) versionadas para replicar em
outras máquinas: **tmux**, **bash** e **Claude Code** (skills, agents, hooks e
a parte comum do `CLAUDE.md` e do `settings.json`).

O `install.sh` cria **symlinks** do HOME para este repositório. Editar
`~/.tmux.conf` é editar `tmux/tmux.conf` aqui: basta commitar. A exceção são o
`CLAUDE.md` e o `settings.json` do Claude Code, que são
[arquivos locais de cada máquina](#claude-code-o-que-é-comum-e-o-que-é-da-máquina).

## Máquina nova

```bash
git clone git@github.com:ntl-contl/linux-config.git ~/projects/linux-config
cd ~/projects/linux-config
./install.sh --dry-run --packages   # mostra tudo o que faria, sem alterar nada
./install.sh --packages             # pacotes apt + TPM, links, plugins do tmux
```

Depois, abra um terminal novo (ou `source ~/.bashrc`) e, dentro do tmux,
`tmux source-file ~/.tmux.conf`.

- Rode com `./install.sh` ou `bash install.sh`. Com `sh install.sh` ele
  para com uma mensagem, porque precisa do bash.
- O repositório pode ficar em qualquer caminho, mas os links apontam
  para ele: **não mova nem apague o clone depois de instalar** (se mover,
  rode o `install.sh` de novo a partir do novo caminho).
- `--packages` usa `sudo apt-get` e só funciona em Debian/Ubuntu/Mint. Em
  outras distros, instale à mão os pacotes de `packages/apt.txt` e rode
  sem `--packages`.

## O que é instalado

| Módulo | Origem no repo | Destino |
|---|---|---|
| `tmux` | `tmux/tmux.conf` | `~/.tmux.conf` |
| `bash` | `bash/bashrc`, `bash/devenv` | `~/.bashrc`, `~/.devenv` |
| `claude` | `claude/skills/<skill>/` | `~/.claude/skills/<skill>` |
| | `claude/agents/<agent>.md` | `~/.claude/agents/` |
| | `claude/hooks/*.sh` | `~/.claude/hooks/` |
| | `claude/common.md` (importado) | `~/.claude/CLAUDE.md` (arquivo local) |
| | `claude/settings.json` (base) | `~/.claude/settings.json` (arquivo local) |

Um único conjunto comum de config do Claude Code para todos os perfis. Sem nome, instala no perfil `default` (`~/.claude`). Para
instalar outros perfis com a mesma config:

```
./install.sh --only claude trabalho        # ~/.claude-trabalho
./install.sh --only claude default lab     # ~/.claude e ~/.claude-lab
CLAUDE_CONFIG_DIR=~/.claude-trabalho claude
```

Hooks ativos: bloqueio de git destrutivo (`guard-git.sh`), de segredos e arquivos de credencial gravados (`guard-secrets.sh`; `permissions.deny` também bloqueia a leitura de `.env`, chaves e `~/.ssh`), checagem do arquivo
editado (`post-edit-check.sh`), comandos de teste/lint detectados na sessão
(`session-context.sh`) e lembrete de registro da etapa (`stop-check.sh`).
Dependem de `jq`.

Pacotes (`--packages`): `packages/apt.txt` (tmux, git, fzf, zoxide, curl,
shellcheck, python3). Também clona o [TPM](https://github.com/tmux-plugins/tpm)
e, depois dos links, instala os plugins declarados no `tmux.conf`.

## Claude Code: o que é comum e o que é da máquina

`~/.claude/CLAUDE.md` e `~/.claude/settings.json` são arquivos de cada máquina.
O repositório guarda só o que vale em todas.

- **`CLAUDE.md`**: o local começa com `@<repo>/claude/common.md` e o resto é
  livre. O instalador só acrescenta ou corrige essa linha.
- **`settings.json`**: o instalador junta a base `claude/settings.json` com o
  seu arquivo, comparando com a base aplicada da última vez
  (`~/.claude/.settings.base.json`). O que a máquina mudou ou apagou prevalece;
  o que só a base mudou é atualizado; nas listas (permissões) os itens se somam,
  e sai o que saiu da base. Precisa de `jq`.

Depois de um `git pull` que mude o `settings.json`, rode
`./install.sh --only claude`. O `common.md` vale na hora. O que for feito pelo
`/config` fica só nesta máquina: para levar às outras, copie para a base.

## Opções do install.sh

```
--dry-run         mostra o que seria feito, sem alterar nada
--only <módulo>   limita a um módulo; pode repetir (tmux bash claude)
--packages        pacotes apt, TPM e plugins do tmux
--uninstall       remove os links que apontam para este repositório
--check           diagnóstico somente leitura (veja "Verificar o estado")
```

Códigos de saída: `0` sucesso, `1` houve erros (os outros itens seguem
sendo processados; com `--check`, itens fora do esperado), `2` uso inválido.

## Backups e como desfazer

- Arquivos que já existiam no destino nunca são apagados: vão para
  `~/.dotfiles-backup/<data-hora>-<pid>/`, com o mesmo caminho relativo
  ao HOME.
- `./install.sh --uninstall` remove os links que apontam para este
  repositório e a linha de import do `CLAUDE.md`. Ele **não restaura** os
  backups. O `settings.json` local é preservado e ainda cita os hooks
  removidos: ajuste-o se não for reinstalar.
- Rodar o `install.sh` de novo é seguro: o que já está certo é mantido,
  e links para skills/agents removidos do repo são limpos.

## dev-workflow (skills `dev-*`)

| Comando | Função |
|---|---|
| `/dev-planning` → `/dev-code` → `/dev-review` | planejar, implementar, revisar (a revisão roda em contexto isolado) |
| `/dev-debug`, `/dev-security`, `/dev-docs`, `/dev-release` | diagnóstico, auditoria, documentação, release |
| `/dev-retro` | mede as execuções e propõe melhorias; só aplica com aprovação |

- Regras comuns: `claude/skills/shared/core.md`, injetado junto com o estado do projeto por `shared/scripts/context.py` (precisa de `python3`).
- Métricas: `python3 claude/skills/shared/scripts/metrics.py [--since AAAA-MM-DD] [--compare docs/dev-workflow/metrics/<snapshot>.json]`. Lê os transcripts locais e só conta. Com `--all`, soma todas as sessões (modelo, faixa de contexto e origem estimada da saída).
- Plugin: `scripts/build-plugin.sh` gera `dist/dev-workflow/` a partir de `claude/` e `plugin/`. Publicar é manual. Use skills de usuário **ou** o plugin, não os dois.
- Plugin antigo: se uma sessão listar `dev-workflow:*`, remova o `dev-workflow` enviado em "My Uploads" na conta do claude.ai usada por aquele perfil; a sincronização o retira na sessão seguinte.
- Orçamento: cada `SKILL.md` e o `core.md` têm no máximo 4500 bytes (`tests/test_workflow.sh`).

## Verificar o estado

```bash
./install.sh --check               # todos os módulos
./install.sh --check --only claude # só um módulo
```

Somente leitura: não cria links, não move nada e não cria
`~/.dotfiles-backup/`. Mostra cada destino e sai com `0` se todos
estiverem certos ou `1` se algum não estiver. Os estados saem pelo stdout
(`./install.sh --check | grep -v '\[ok\]'` mostra só os problemas); só os `ERRO`
vão para o stderr. Use depois de editar
arquivos com `sed -i` ou antes de commitar.

| Estado | Significado | O que fazer |
|---|---|---|
| `OK` | link para o repo, ou arquivo local em dia | nada |
| `AUSENTE` | não existe (inclui skill/agent novo no repo) | `./install.sh` |
| `LINK_OUTRO` | link para outro lugar (por exemplo, outro clone) | `./install.sh` (o link vai para o backup) |
| `QUEBRADO` | link cujo alvo não existe | `./install.sh` |
| `ARQUIVO_IGUAL` | virou arquivo comum, mas é igual ao repo | `./install.sh` (sem perda) |
| `ARQUIVO_DIFERENTE` | virou arquivo comum e **difere** do repo | copie as mudanças para o repo (`diff -r <repo> <HOME>`) e depois `./install.sh` |
| `DESATUALIZADO` | arquivo local sem o import ou sem as mudanças da base | `./install.sh` (o local é mantido) |
| `ORFAO` | link para algo que não existe mais no repo | `./install.sh` remove |
| `ERRO` | origem ou destino inválido; um ancestral do destino é um arquivo; o destino não pode ser lido; ou o diretório onde o link seria criado não aceita escrita (sem `w` ou `x`), de modo que o `./install.sh` falharia | corrigir o módulo, mover o arquivo do caminho ou ajustar a permissão (`chmod u+rwx <dir>`) e rodar o `--check` de novo |

## Editando as configurações

- Edite pelo caminho de sempre (`~/.tmux.conf`, `~/.devenv`…) ou direto
  no repo: é o mesmo arquivo. Depois, `git diff` e commit.
- **Cuidado com ferramentas que substituem o arquivo** em vez de
  editá-lo (`sed -i`, alguns editores com "salvar atômico"): elas trocam
  o link por um arquivo comum e o repo deixa de receber as mudanças. O
  `install.sh` avisa quando um destino virou arquivo e diverge do repo, e
  o `--check` mostra isso sem alterar nada;
  nesse caso, copie as mudanças para o repo e rode o `install.sh` (o
  arquivo vai para o backup e o link volta).
- Instruções e settings do Claude Code para todas as máquinas: `claude/common.md`
  e `claude/settings.json`. Só desta: `~/.claude/CLAUDE.md` e
  `~/.claude/settings.json`.
- Nova skill: crie `claude/skills/<nome>/SKILL.md` e rode `./install.sh
  --only claude`. Novo agent: `claude/agents/<nome>.md`, idem.
- Skills baixadas/gerenciadas pelo Claude Code (`skills/synced/`,
  `skills/.trash/`) não são versionadas nem tocadas pelo instalador.

## O que nunca entra no repositório

O `.gitignore` de `claude/` funciona como **lista de permissão**: na raiz
de `claude/` só entram `agents/`, `hooks/`, `skills/`, `common.md` e
`settings.json` (a parte comum a todos os perfis). Tudo o mais (sessões, projetos,
histórico, plugins, caches, telemetria e qualquer arquivo novo que o
Claude Code venha a criar) fica de fora. Credenciais
(`.credentials.json`, `.claude.json*`, `history.jsonl`,
`settings.local.json`, `*.key`, `.env`) são ignoradas em qualquer pasta.

Para versionar algo novo dentro de `claude/`, acrescente uma exceção
`!/claude/<caminho>` no `.gitignore` e um caso em
`tests/test_security.sh` (`t_gitignore_excecoes_claude`).

O `tests/run.sh` também procura segredos (tokens da Anthropic, GitHub e
AWS, chaves privadas) em tudo o que entraria num `git add -A`. Rode-o
antes de commitar.

## Testes

```bash
tests/run.sh                       # shellcheck + todas as suítes (~40 s)
tests/run.sh test_packages         # uma suíte
tests/container/test017_ubuntu.sh  # instalação real num Ubuntu limpo (docker, rede)
```

Os testes nunca tocam o HOME real: cada um roda num HOME temporário, e o
`run.sh` falha se alguma suíte escrever fora dele. `apt-get`, `sudo` e
`git` são simulados; a instalação de verdade fica para o teste em
container. O resumo final informa quantos testes foram pulados (por
exemplo, a varredura de segredos fora de um clone do git).

## Estrutura

```
install.sh                 ponto de entrada
lib/common.sh              link/backup/unlink, dry-run, contadores
lib/claude-local.sh        CLAUDE.md e settings.json locais da máquina
modules/{tmux,bash,claude}.sh   origem -> destino de cada módulo
scripts/install-packages.sh     apt, TPM e plugins do tmux
scripts/build-plugin.sh         gera o plugin dev-workflow
plugin/                         manifesto e README do plugin
packages/apt.txt           lista de pacotes
tmux/ bash/ claude/        as configurações
tests/                     suítes, run.sh e teste em container
docs/dev-workflow/         roadmap, decisões (ADR), status e revisões
```

Para um módulo novo: crie `modules/<nome>.sh` com uma função
`<nome>_items` que chama `item <origem-no-repo> <destino-no-home>` para
cada arquivo a linkar (ver ADR-006 em `docs/dev-workflow/DECISIONS.md`).
