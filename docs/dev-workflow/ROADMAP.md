# ROADMAP — linux-config

- **Status:** `APPROVED` (aprovado pelo usuário em 2026-12-11) para STEP-001 a STEP-009. **STEP-010 e REQ-018 (Emenda 2): `APPROVED` pelo usuário em 2026-12-11**. **Emenda 3 (RISK-001b): confirmada pelo usuário em 2026-12-11**. **Emenda 4 (STEP-011, REQ-019, TEST-023 a 025, RISK-008): `APPROVED` pelo usuário em 2026-12-11**.
- **Data:** 2026-12-11
- **Repositório:** `git@github.com:ntl-contl/linux-config.git` (privado)
- **Branch base:** `master`

---

## 1. Identificação do projeto

`linux-config` é um repositório de dotfiles pessoais. Hoje contém apenas `README.md` (commit `5e710b4`). O objetivo é versionar as configurações usadas nesta máquina (Linux Mint 22.3, bash 5.2) e reproduzi-las em outras máquinas com um único comando.

## 2. Contexto e objetivo

**Problema:** as configurações estão espalhadas pelo `$HOME`, sem versionamento, e parte delas já está duplicada manualmente (skills e agents do Claude existem em cópias idênticas em `~/.claude` e `~/.claude-terminal`). Configurar uma máquina nova exige refazer tudo à mão.

**Objetivo:** em uma máquina nova, `git clone` + `./install.sh` deve:

1. Instalar os pacotes necessários (opcional, via flag).
2. Criar symlinks do `$HOME` para os arquivos do repositório, com backup do que existir.
3. Deixar tmux, bash e os dois perfis do Claude Code funcionando como nesta máquina.

Editar um arquivo no `$HOME` passa a ser editar o repositório (symlink), bastando `git commit`.

## 3. Escopo funcional

| Módulo | Origem atual | Destino no repo |
|---|---|---|
| tmux | `~/.tmux.conf` | `tmux/tmux.conf` |
| bash | `~/.bashrc`, `~/.devenv` | `bash/bashrc`, `bash/devenv` |
| Claude — skills | `~/.claude{,-terminal}/skills/{dev-code,dev-debug,dev-docs,dev-planning,dev-release,dev-review,dev-security,shared}` | `claude/skills/<nome>/` |
| Claude — agents | `~/.claude{,-terminal}/agents/*.md` | `claude/agents/*.md` |
| Claude — CLAUDE.md | `~/.claude/CLAUDE.md` (vazio hoje) | `claude/CLAUDE.md` |
| Claude — settings | `~/.claude/settings.json`, `~/.claude-terminal/settings.json` (diferentes) | `claude/profiles/default/settings.json`, `claude/profiles/terminal/settings.json` |
| Pacotes | instalados manualmente | `packages/apt.txt` + `scripts/install-packages.sh` |
| Plugins tmux | `~/.tmux/plugins/{tpm,tmux-wifi}` | não versionados; TPM clonado pelo bootstrap, plugins instalados pelo TPM |

## 4. Fora de escopo

- `.gitconfig`, Doom Emacs (`~/.config/doom`), VS Code, btop, `.profile` (decisão do usuário).
- Arquivos gerenciados pelo próprio Claude Code: `.credentials.json`, `.claude.json`, `history.jsonl`, `projects/`, `sessions/`, `session-env/`, `file-history/`, `backups/`, `cache/`, `telemetry/`, `stats-cache.json`, `policy-limits*`, `remote-settings*`.
- `skills/synced/` e `plugins/synced/` (sincronizados da conta claude.ai, incluindo o plugin `dev-workflow`), `skills/.trash/`, `plugins/marketplaces/`.
- Memória por projeto do Claude (`projects/*/memory`).
- Instalação de Node/NVM e do Claude Code (documentadas no README como passo manual — ver REQ-011).
- Arquivos de backup do editor (`*~`).
- Suporte a outras distros além de Debian/Ubuntu/Mint, macOS e zsh.

## 5. Requisitos funcionais

| ID | Requisito |
|---|---|
| REQ-001 | O repositório contém tmux, bash e Claude organizados por módulo (seção 3). |
| REQ-002 | `install.sh` cria symlinks do `$HOME` para os arquivos do repositório. |
| REQ-003 | Antes de substituir um arquivo/diretório existente que não seja o link correto, o instalador move-o para `~/.dotfiles-backup/<timestamp>/` preservando o caminho relativo. |
| REQ-004 | O instalador é idempotente: rodar duas vezes não gera backups nem alterações novas. |
| REQ-005 | `install.sh --dry-run` mostra o que seria feito sem alterar nada. |
| REQ-006 | `install.sh --only <módulo>` (tmux, bash, claude) limita a execução a um módulo. |
| REQ-007 | Skills e agents têm uma única fonte no repo, linkada em `~/.claude` **e** `~/.claude-terminal`, um link por skill/agent (não o diretório `skills/` inteiro). |
| REQ-008 | Cada perfil do Claude tem seu próprio `settings.json` versionado. |
| REQ-009 | `install.sh --packages` instala via apt os pacotes de `packages/apt.txt` e clona o TPM se ausente. |
| REQ-010 | Após instalar, o usuário consegue instalar os plugins tmux com `prefix + I` (TPM) — ou o script os instala via `~/.tmux/plugins/tpm/bin/install_plugins`. |
| REQ-011 | `README.md` documenta: pré-requisitos, instalação, flags, como adicionar um novo arquivo, passos manuais (NVM/Node, Claude Code, login), e como desfazer. |
| REQ-012 | `uninstall.sh` (ou `install.sh --uninstall`) remove apenas os symlinks que apontam para o repo e informa onde estão os backups. |

## 6. Requisitos não funcionais

| ID | Requisito |
|---|---|
| REQ-013 | Somente bash + coreutils; sem dependências extras (stow, chezmoi, bats) para instalar. |
| REQ-014 | Nenhum segredo ou estado de sessão entra no repositório (`.gitignore` + teste de varredura). |
| REQ-015 | Scripts passam em `shellcheck` sem avisos e usam `set -euo pipefail`. |
| REQ-016 | O instalador nunca apaga dados: só move para backup. |
| REQ-017 | O repositório funciona clonado em qualquer caminho (links resolvidos a partir do diretório do script). |
| REQ-018 | *(Emenda 2, aprovada)* `install.sh --check` diagnostica, **sem alterar nada**, quais destinos não estão no estado esperado (ausente, link para outro lugar, arquivo comum igual ou diferente do repo, link quebrado, item novo do repo sem link) e sai com código ≠ 0 se houver algum. |
| REQ-019 | *(Emenda 4, aprovada)* O `--check` não classifica como "difere do repo" um destino que não consegue ler (reporta `ERRO` de leitura) e não indica `./install.sh` quando o instalador falharia por falta de permissão de escrita no diretório onde o link seria criado ou trocado (reporta `ERRO`). Trata REV-030 e REV-032. |

## 7. Suposições e pendências

**Confirmadas pelo usuário**

- Escopo: Claude, tmux, bash (`.bashrc` + `.devenv`), instalação de pacotes via apt.
- Repositório privado: `IPAG_DB_USER` pode permanecer no `.devenv`.
- Dois perfis do Claude com fonte única via symlink e `settings.json` separados.
- Aplicação via symlinks com script próprio.

**Suposições (registradas, não bloqueantes)**

- S-1: máquinas-alvo são Debian/Ubuntu/Mint com apt e bash.
- S-2: lista inicial de pacotes apt: `tmux git fzf zoxide curl shellcheck` (shellcheck usado pelos testes). Ajustável em `packages/apt.txt`.
- S-3: Go (`/usr/local/go`), NVM e emacs referenciados no `.devenv`/`.bashrc` são opcionais; os trechos já são condicionais ou só alteram PATH, então não quebram em máquina sem eles.
- S-4: `.bashrc` é versionado inteiro (é o skel do Mint + bloco "MANUAL IMPORT").

**Pendências (não bloqueiam a aprovação)**

- P-1: `~/.profile` contém `export LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN=1`, fora do escopo escolhido. Mover para `.devenv`? (sugestão: sim, no STEP-003, se o usuário concordar).
- P-2: As skills `dev-*` locais coincidem com o plugin `dev-workflow` enviado à conta. Confirmar que a cópia local é a fonte de verdade (assumido: sim).
- P-3: Comportamento do Claude Code ao gravar `settings.json` sobre symlink (ver RISK-001 / STEP-005).

## 8. Análise da arquitetura atual

- **Repositório:** vazio (só `README.md`), sem convenções a preservar.
- **Claude Code:** instalado pelo instalador nativo (`~/.local/share/claude/versions/2.1.345`). Dois diretórios de configuração:
  - `~/.claude` — padrão; `settings.json` com `model`, `theme`, `extraKnownMarketplaces` (claude-plugins-official).
  - `~/.claude-terminal` — usado via `alias claude-alt='CLAUDE_CONFIG_DIR="$HOME/.claude-terminal" claude'` (`.devenv:111`); `settings.json` com `model`, `language`, `theme`, `autoCompactEnabled`, `workflowKeywordTriggerEnabled`.
  - `skills/` e `agents/` são idênticos entre os dois (verificado com `diff -rq`; só diferem arquivos de `synced/`).
  - `skills/` mistura conteúdo do usuário (`dev-*`, `shared`) com conteúdo gerenciado (`synced/`, `.trash/`) → linkar o diretório inteiro faria o Claude escrever estado de sincronização no repo. Daí links por item (REQ-007).
  - Plugins: só o marketplace oficial é declarado; o plugin `dev-workflow` vem sincronizado da conta (não precisa de versionamento).
- **tmux 3.4:** `~/.tmux.conf` (137 linhas), prefixo `C-a`, TPM + `gmoe/tmux-wifi`; `bind r` recarrega `~/.tmux.conf` (continua válido com symlink).
- **bash:** `.bashrc` = skel do Mint + bloco que carrega NVM, PATH (npm-global, emacs) e `source ~/.devenv`. `.devenv` concentra aliases, prompt, histórico, fzf, zoxide, Go.
- **Ferramentas disponíveis:** git 2.43, fzf 0.44, zoxide, shellcheck; sem stow, bats, chezmoi.

## 9. Solução proposta

### Estrutura final do repositório

```text
linux-config/
├── install.sh                 # entrypoint: [--dry-run] [--packages] [--only <mod>] [--uninstall]
├── lib/
│   └── common.sh              # log, link_item (com backup), unlink_item, flags
├── modules/
│   ├── tmux.sh                # mapa origem→destino do módulo tmux
│   ├── bash.sh
│   └── claude.sh              # itera perfis × skills/agents
├── scripts/
│   └── install-packages.sh    # apt + TPM
├── packages/
│   └── apt.txt
├── tmux/tmux.conf
├── bash/
│   ├── bashrc
│   └── devenv
├── claude/
│   ├── CLAUDE.md
│   ├── agents/{architecture-reviewer,performance-reviewer,security-auditor}.md
│   ├── skills/{dev-code,dev-debug,dev-docs,dev-planning,dev-release,dev-review,dev-security,shared}/
│   └── profiles/
│       ├── default/settings.json    → ~/.claude/settings.json
│       └── terminal/settings.json   → ~/.claude-terminal/settings.json
├── tests/
│   ├── run.sh                 # executa todos os testes com HOME temporário
│   └── test_*.sh
├── docs/dev-workflow/…
├── .gitignore
└── README.md
```

### Fluxo do `install.sh`

1. Resolve `REPO_DIR` a partir de `BASH_SOURCE` (REQ-017).
2. Interpreta flags; `--packages` chama `scripts/install-packages.sh` (pede sudo apenas ali).
3. Para cada módulo selecionado, carrega `modules/<mod>.sh`, que chama `link_item <origem-no-repo> <destino-no-home>`.
4. `link_item`:
   - destino já é symlink para a origem → `ok`, nada a fazer (REQ-004);
   - destino existe (arquivo, dir ou link diferente) → move para `~/.dotfiles-backup/<ts>/<caminho>` (REQ-003/016);
   - cria diretório pai se preciso e `ln -s`;
   - em `--dry-run`, apenas imprime a ação (REQ-005).
5. Ao final, imprime resumo (criados, já ok, backups) e passos manuais pendentes.

### Mapa do módulo claude

Para cada perfil `P ∈ {default:~/.claude, terminal:~/.claude-terminal}`:

- `claude/skills/<s>` → `P/skills/<s>` para cada skill versionada
- `claude/agents/<a>.md` → `P/agents/<a>.md`
- `claude/CLAUDE.md` → `P/CLAUDE.md`
- `claude/profiles/<perfil>/settings.json` → `P/settings.json`

## 10. Decisões técnicas

Detalhadas em `DECISIONS.md`:

- ADR-001 — Symlinks com script bash próprio (vs. stow/chezmoi/cópia).
- ADR-002 — Links granulares por skill/agent, não do diretório `skills/` inteiro.
- ADR-003 — Fonte única de skills/agents/CLAUDE.md, `settings.json` por perfil.
- ADR-004 — Backup por movimentação, nunca remoção.

## 11. Etapas de implementação

Estados de implementação iniciais: todas `PENDING`.

### STEP-001 — Estrutura base e `.gitignore`

- **Objetivo:** criar o esqueleto do repo e as proteções contra vazamento.
- **Descrição:** criar diretórios da seção 9; `.gitignore` com `*~`, `*.local`, `.credentials.json`, `.claude.json*`, `history.jsonl`, `**/synced/`, `**/.trash/`, `.dotfiles-backup/`.
- **Arquivos:** `.gitignore`, diretórios vazios via conteúdo dos steps seguintes.
- **Dependências:** nenhuma.
- **Requisitos:** REQ-001, REQ-014.
- **Critérios de aceitação:** `git check-ignore` confirma que `claude/.credentials.json`, `x~` e `claude/skills/synced/a` são ignorados.
- **Testes:** TEST-012.
- **Riscos:** RISK-003.
- **Resultado:** repositório estruturado sem conteúdo sensível rastreável.

### STEP-002 — Biblioteca `lib/common.sh`

- **Objetivo:** implementar `link_item`, `unlink_item`, logging e modo dry-run.
- **Descrição:** funções descritas na seção 9; `set -euo pipefail`; timestamp de backup único por execução; `unlink_item` remove só links cujo `readlink` aponta para `REPO_DIR`.
- **Arquivos:** `lib/common.sh`.
- **Dependências:** STEP-001.
- **Requisitos:** REQ-002, REQ-003, REQ-004, REQ-005, REQ-012, REQ-016, REQ-017.
- **Critérios de aceitação:** testes TEST-001 a TEST-006 passam com `HOME` temporário.
- **Testes:** TEST-001 a TEST-006, TEST-013.
- **Riscos:** RISK-002.
- **Resultado:** primitiva de link segura e reutilizável.

### STEP-003 — Módulos tmux e bash

- **Objetivo:** versionar e linkar tmux e bash.
- **Descrição:** copiar `~/.tmux.conf` → `tmux/tmux.conf`, `~/.bashrc` → `bash/bashrc`, `~/.devenv` → `bash/devenv` (conteúdo idêntico ao atual; sem os `*~`). Criar `modules/tmux.sh` e `modules/bash.sh`. Se P-1 for aceita, mover o export do `.profile` para o `devenv`.
- **Arquivos:** `tmux/tmux.conf`, `bash/bashrc`, `bash/devenv`, `modules/tmux.sh`, `modules/bash.sh`.
- **Dependências:** STEP-002.
- **Requisitos:** REQ-001, REQ-002, REQ-006.
- **Critérios de aceitação:** `tmux -L t -f tmux/tmux.conf start-server \; kill-server` sem erros; `bash -n bash/bashrc bash/devenv` ok; `bash -ic exit` com `HOME` de teste sem erros; diff zero entre repo e arquivos originais.
- **Testes:** TEST-007, TEST-008.
- **Riscos:** RISK-004.
- **Resultado:** módulos tmux e bash instaláveis isoladamente.

### STEP-004 — Módulo claude (skills, agents, CLAUDE.md)

- **Objetivo:** fonte única para os dois perfis.
- **Descrição:** copiar `~/.claude-terminal/skills/{dev-*,shared}` e `agents/*.md` (excluindo `*~`, `synced/`, `.trash/`) e `~/.claude/CLAUDE.md` para `claude/`. `modules/claude.sh` itera perfis × itens descobertos dinamicamente (`claude/skills/*/`, `claude/agents/*.md`), sem lista fixa.
- **Arquivos:** `claude/skills/**`, `claude/agents/*.md`, `claude/CLAUDE.md`, `modules/claude.sh`.
- **Dependências:** STEP-002.
- **Requisitos:** REQ-001, REQ-007.
- **Critérios de aceitação:** após instalar em `HOME` temporário, `~/.claude/skills/dev-planning` e `~/.claude-terminal/skills/dev-planning` resolvem para o mesmo caminho no repo; `skills/synced` pré-existente permanece intocado.
- **Testes:** TEST-009, TEST-010.
- **Riscos:** RISK-001, RISK-003.
- **Resultado:** skills e agents iguais nos dois perfis a partir do repo.

### STEP-005 — Settings por perfil e validação de escrita sobre symlink

- **Objetivo:** versionar os `settings.json` e garantir que o Claude Code não quebre o link.
- **Descrição:** copiar os dois `settings.json` para `claude/profiles/{default,terminal}/`. Validar manualmente: com o link aplicado, alterar uma opção via `/config` (ex.: tema) e verificar se `~/.claude-terminal/settings.json` continua symlink. Se o Claude substituir o link por arquivo, aplicar a contingência de RISK-001 (modo cópia para `settings.json` + comando `install.sh --pull-settings` que copia de volta ao repo) e registrar em DECISIONS.md.
- **Arquivos:** `claude/profiles/*/settings.json`, `modules/claude.sh`.
- **Dependências:** STEP-004.
- **Requisitos:** REQ-008.
- **Critérios de aceitação:** `jq . ` válido nos dois arquivos; evidência registrada do teste manual (link preservado ou contingência aplicada).
- **Testes:** TEST-011, TEST-016 (manual).
- **Riscos:** RISK-001.
- **Resultado:** perfis com settings próprios e comportamento comprovado.

### STEP-006 — `install.sh` (entrypoint, flags, uninstall)

- **Objetivo:** orquestrar módulos.
- **Descrição:** parse de `--dry-run`, `--packages`, `--only <mod>` (repetível), `--uninstall`, `--help`; flag inválida → código 2 com mensagem de uso; resumo final.
- **Arquivos:** `install.sh`.
- **Dependências:** STEP-003, STEP-004, STEP-005.
- **Requisitos:** REQ-002, REQ-004, REQ-005, REQ-006, REQ-012, REQ-017.
- **Critérios de aceitação:** TEST-001…TEST-006 executados via `install.sh`; `--only tmux` não toca `~/.claude`; `--uninstall` deixa `HOME` de teste sem links para o repo.
- **Testes:** TEST-004, TEST-005, TEST-006, TEST-013.
- **Riscos:** RISK-002.
- **Resultado:** instalador completo.

### STEP-007 — Bootstrap de pacotes

- **Objetivo:** preparar máquina nova.
- **Descrição:** `packages/apt.txt` (um pacote por linha, `#` comentário); `scripts/install-packages.sh` faz `sudo apt-get update` + `apt-get install -y` dos pacotes ausentes (checagem com `dpkg -s`), clona TPM em `~/.tmux/plugins/tpm` se ausente e executa `~/.tmux/plugins/tpm/bin/install_plugins`. Aborta com mensagem clara se `apt-get` não existir.
- **Arquivos:** `packages/apt.txt`, `scripts/install-packages.sh`.
- **Dependências:** STEP-006.
- **Requisitos:** REQ-009, REQ-010.
- **Critérios de aceitação:** `--dry-run --packages` lista pacotes faltantes sem instalar; execução real em VM/container Ubuntu instala tudo e TPM traz `tmux-wifi`.
- **Testes:** TEST-014, TEST-017 (manual/container).
- **Riscos:** RISK-005.
- **Resultado:** máquina nova pronta com um comando.

### STEP-008 — Testes automatizados e lint

- **Objetivo:** consolidar a suíte.
- **Descrição:** `tests/run.sh` cria `HOME=$(mktemp -d)` por teste, executa `tests/test_*.sh`, reporta PASS/FAIL e sai ≠ 0 em falha. Inclui `shellcheck` em todos os `.sh` e varredura de segredos.
- **Arquivos:** `tests/run.sh`, `tests/test_*.sh`.
- **Dependências:** STEP-002 (pode evoluir junto com STEP-003…007).
- **Requisitos:** REQ-014, REQ-015.
- **Critérios de aceitação:** `./tests/run.sh` retorna 0; nenhum teste escreve fora do `HOME` temporário.
- **Testes:** TEST-001…TEST-015.
- **Riscos:** RISK-002.
- **Resultado:** regressões detectáveis.

### STEP-009 — README e migração desta máquina

- **Objetivo:** documentar e aplicar na máquina atual.
- **Descrição:** README (REQ-011). Na máquina atual, rodar `./install.sh --dry-run`, conferir, e então `./install.sh`: os originais vão para `~/.dotfiles-backup/<ts>/` e são substituídos por links. Abrir novo terminal, `tmux` e `claude`/`claude-alt` para validar.
- **Arquivos:** `README.md`.
- **Dependências:** STEP-006, STEP-007, STEP-008.
- **Requisitos:** REQ-011.
- **Critérios de aceitação:** checklist manual TEST-016/TEST-018 registrado com evidência; `diff` entre backup e repo vazio (exceto P-1 se aplicada).
- **Testes:** TEST-018.
- **Riscos:** RISK-002, RISK-004.
- **Resultado:** esta máquina usando o repo como fonte de verdade.

### STEP-010 — `install.sh --check` (diagnóstico somente leitura) *(Emenda 2, aprovada)*

- **Objetivo:** detectar, sem rodar o instalador, destinos que deixaram de ser o link esperado (RISK-001b), principalmente depois de `sed -i` ou de editores que salvam por rename.
- **Descrição técnica:**
  - `install.sh --check [--only <módulo>]...`: percorre os mesmos itens que a instalação, chamando `<módulo>_items` com `item()` apontando para um novo `check_item` (contrato de módulo inalterado, ADR-006; ver ADR-011).
  - `check_item <origem> <destino>` em `lib/common.sh` classifica cada destino sem tocar no disco (sem `mkdir`, `mv`, `ln`, `rm`; não cria `~/.dotfiles-backup/`):
    | Estado | Condição | Mensagem sugere |
    |---|---|---|
    | `OK` | symlink para a origem | (nada) |
    | `AUSENTE` | destino não existe | `./install.sh` |
    | `LINK_OUTRO` | symlink para outro alvo (inclui outro clone) | `./install.sh` (o link vai para o backup) |
    | `QUEBRADO` | symlink cujo alvo não existe | `./install.sh` |
    | `ARQUIVO_IGUAL` | arquivo/diretório comum com o mesmo conteúdo da origem (mesmo critério do `warn_if_diverged`, ignorando `*~`) | `./install.sh` (sem perda) |
    | `ARQUIVO_DIFERENTE` | arquivo/diretório comum que difere da origem | copie as mudanças para o repo (`diff -r <origem> <destino>`) e depois `./install.sh` |
    | `ERRO` | origem inexistente, destino fora do HOME etc. (mesmas validações do `link_item`) | corrigir o módulo |
  - Também reporta **órfãos**: links nos diretórios de destino que apontam para dentro do repo e cujo alvo não existe (mesmo critério do `prune_orphans`, sem remover). Itens novos no repo (skill/agent nova sem link) aparecem como `AUSENTE`, porque os módulos já enumeram o repo.
  - Resumo no fim (contagem por estado) e códigos de saída: `0` tudo `OK`; `1` há divergência ou erro; `2` uso inválido. `--check` com `--uninstall` ou `--packages` → `2`; `--dry-run` junto é aceito e não muda nada (já é somente leitura).
  - Reutiliza `_normalize`, `_is_inside`, e a função de comparação hoje embutida em `warn_if_diverged`, extraída para um helper comum (refatoração mínima, coberta pelos testes existentes).
- **Arquivos:** `install.sh` (flag, ajuda, ramo do `--check`), `lib/common.sh` (`check_item`, contadores, resumo, helper de comparação), `tests/test_common.sh`, `tests/test_install.sh`, `README.md` (seção "Verificar o estado").
- **Dependências:** STEP-006 (aprovado), STEP-008 (aprovado).
- **Requisitos:** REQ-018 (reforça REQ-002, REQ-016; trata RISK-001b).
- **Critérios de aceitação:**
  1. Em HOME temporário recém-instalado, `--check` retorna 0 e reporta todos como `OK`.
  2. Para cada estado (`AUSENTE`, `LINK_OUTRO`, `QUEBRADO`, `ARQUIVO_IGUAL`, `ARQUIVO_DIFERENTE`, órfão, `ERRO`), `--check` retorna 1 com o estado e o arquivo corretos na saída.
  3. `--check` não altera nada: o snapshot do HOME (caminho, tipo, alvo e hash) é idêntico antes e depois, e `~/.dotfiles-backup/` não é criado.
  4. `--only` restringe os módulos; `--check --uninstall` e `--check --packages` retornam 2.
  5. Nesta máquina, após a migração: `./install.sh --check` retorna 0 com 29 `OK`; depois de simular um `sed -i` num arquivo de **cópia** do HOME de teste (nunca no HOME real), retorna 1 apontando o arquivo.
  6. `tests/run.sh` retorna 0 (shellcheck e todas as suítes).
- **Testes:** TEST-019 a TEST-022.
- **Riscos:** RISK-007 (novo); reduz a exposição ao RISK-001b.
- **Resultado:** o usuário descobre divergência de links em segundos, sem arriscar o HOME.

### STEP-011 — `--check`: destino ilegível e diretório sem permissão de escrita *(Emenda 4, aprovada)*

- **Objetivo:** eliminar os dois falsos-OK conhecidos do `--check` (REV-030 e REV-032, INFO da RVW-016): hoje ele pode dizer `ARQUIVO_DIFERENTE` para um destino que apenas não consegue ler, e `AUSENTE`/`LINK_OUTRO`/`ARQUIVO_*` ("rode `./install.sh`") onde o instalador falharia por falta de permissão de escrita.
- **Descrição técnica:**
  - **REV-030, comparação em três resultados.** Novo helper `content_compare <origem> <destino>` em `lib/common.sh`, com o mesmo critério do `content_matches` (diretório: `diff -rq -x '*~'`; arquivo: `cmp -s`), devolvendo `0` igual, `1` diferente (inclui tipos diferentes) e `2` erro de leitura (status 2 de `diff`/`cmp`). `content_matches` passa a ser `content_compare` com `rc == 0`, então `warn_if_diverged` e `prune_orphans` não mudam de comportamento. Em `check_item`, `rc 2` → `ERRO` ("não foi possível ler <destino>: permissão negada ou erro de E/S"), sem a dica de `diff`/cópia.
  - **REV-032, diretório de escrita.** Novo helper `_nearest_existing_dir <caminho>` (primeiro ancestral existente, hoje duplicado em `warn_if_not_writable` e no ramo `AUSENTE` do `check_item`) e `_dir_is_writable <dir>` (`-d`, `-w` e `-x`: sem `x` não se cria nem se renomeia nada no diretório). `warn_if_not_writable` (dry-run) e `check_item` passam a usá-los. Em `check_item`, **todo estado que recomenda `./install.sh`** (`AUSENTE`, `LINK_OUTRO`, `QUEBRADO`, `ARQUIVO_IGUAL`, `ARQUIVO_DIFERENTE`) verifica o diretório pai efetivo do destino; se não for gravável → `ERRO` ("sem permissão de escrita em <dir>: o `./install.sh` falharia para <destino>"). `OK` não é afetado (nada a fazer).
  - Somente leitura mantida: as verificações são testes (`-w`, `-x`, `-r`) e a leitura que o `diff`/`cmp` já faziam; nenhuma escrita nova.
  - README: a linha do estado `ERRO` passa a citar "destino ilegível ou diretório sem permissão de escrita".
- **Arquivos:** `lib/common.sh` (`content_compare`, `_nearest_existing_dir`, `_dir_is_writable`, `check_item`, `warn_if_not_writable`), `tests/test_common.sh`, `tests/test_install.sh`, `README.md`.
- **Dependências:** STEP-010 (aprovado).
- **Requisitos:** REQ-019 (reforça REQ-018 e REQ-017; trata REV-030 e REV-032).
- **Critérios de aceitação:**
  1. `content_compare` devolve 0, 1 e 2 conforme o caso (iguais, diferentes, tipos diferentes, diretório ou arquivo ilegível); `content_matches` mantém o contrato anterior (0 só se igual).
  2. Destino ilegível (diretório com `chmod 000` ou arquivo sem leitura) → `ERRO` de leitura, rc 1, **sem** sugerir copiar para o repo; um destino legível e diferente continua `ARQUIVO_DIFERENTE`.
  3. Diretório pai sem permissão de escrita (ou sem `x`) → `ERRO` para cada estado que recomendaria `./install.sh`; o `./install.sh` real, no mesmo estado, também falha (consistência verificada no teste). Com o pai gravável, os estados continuam como antes.
  4. `--dry-run` continua avisando falta de permissão e agora cobre também o caso sem `x`.
  5. Não-regressão: `--check` continua somente leitura (TEST-021 inalterado e passando); `install.sh` e `warn_if_diverged` com o mesmo comportamento (testes REV-011, REV-013 e REV-029 passam sem edição).
  6. `tests/run.sh` retorna 0 e `./install.sh --check` no HOME real continua rc 0 com 29 `OK`.
- **Testes:** TEST-023 a TEST-025.
- **Riscos:** RISK-008 (novo): testes que usam `chmod` num HOME de teste. Ver a tabela de riscos.
- **Resultado:** o `--check` deixa de apontar `./install.sh` quando ele falharia e deixa de chamar de "diferente" o que não leu.

### Matriz de rastreabilidade

| Requisito | Etapas | Testes |
|---|---|---|
| REQ-001 | 001, 003, 004 | TEST-007, 009 |
| REQ-002 | 002, 003, 006 | TEST-001 |
| REQ-003 | 002 | TEST-002 |
| REQ-004 | 002, 006 | TEST-003 |
| REQ-005 | 002, 006 | TEST-004 |
| REQ-006 | 003, 006 | TEST-005 |
| REQ-007 | 004 | TEST-009, 010 |
| REQ-008 | 005 | TEST-011, 016 |
| REQ-009 | 007 | TEST-014, 017 |
| REQ-010 | 007 | TEST-017 |
| REQ-011 | 009 | revisão |
| REQ-012 | 002, 006 | TEST-006 |
| REQ-013 | todas | TEST-015 |
| REQ-014 | 001, 008 | TEST-012 |
| REQ-015 | 008 | TEST-015 |
| REQ-016 | 002 | TEST-002 |
| REQ-017 | 002, 006 | TEST-013 |
| REQ-018 | 010 | TEST-019, 020, 021, 022 |
| REQ-019 | 011 | TEST-023, 024, 025 |

## 12. Estratégia de testes

Testes automatizados em bash puro (`tests/run.sh`), sempre com `HOME` temporário — nunca tocam o `$HOME` real.

| ID | Nível | Comportamento | Resultado esperado |
|---|---|---|---|
| TEST-001 | Integração | Instalação em HOME vazio | Todos os destinos são symlinks para o repo |
| TEST-002 | Integração | Destino existente (arquivo comum e diretório) | Original movido para `~/.dotfiles-backup/<ts>/` com conteúdo intacto; link criado |
| TEST-003 | Regressão | Executar install duas vezes | 2ª execução: 0 links criados, 0 backups |
| TEST-004 | Funcional | `--dry-run` | Saída lista ações; árvore do HOME idêntica antes/depois |
| TEST-005 | Funcional | `--only tmux` | Só `~/.tmux.conf` criado; `~/.claude` inexistente |
| TEST-006 | Funcional | `--uninstall` | Links para o repo removidos; links/arquivos não relacionados preservados |
| TEST-007 | Integração | Config tmux carrega | `tmux -L test -f tmux/tmux.conf` inicia e encerra sem erro |
| TEST-008 | Integração | bash carrega | `bash -n` ok; `HOME=tmp bash -ic exit` sem stderr |
| TEST-009 | Integração | Fonte única nos dois perfis | `readlink -f` das skills nos dois perfis é idêntico |
| TEST-010 | Regressão | Conteúdo gerenciado preservado | `skills/synced/x` pré-existente continua lá após install e uninstall |
| TEST-011 | Unitário | settings válidos | `jq .` (ou `python3 -m json.tool`) aceita ambos |
| TEST-012 | Segurança | Nada sensível rastreado | `git ls-files` sem `.credentials`, `.claude.json`, `history.jsonl`, `*~`; grep por padrões de token (`sk-ant-`, `"accessToken"`, `PRIVATE KEY`) sem ocorrências |
| TEST-013 | Funcional | Repo em caminho arbitrário | Clone em `/tmp/x/y` instala links com caminho absoluto correto |
| TEST-014 | Funcional | Pacotes em dry-run | Lista apenas pacotes ausentes, sem chamar `apt-get install` |
| TEST-015 | Qualidade | Lint | `shellcheck` sem avisos em todos os `.sh` |
| TEST-016 | Manual | Claude grava settings via `/config` | Link preservado ou contingência aplicada (evidência registrada) |
| TEST-017 | Manual | Máquina/container Ubuntu limpo | `--packages` instala pacotes, TPM e `tmux-wifi` |
| TEST-018 | Manual | Migração desta máquina | Novo terminal, tmux, `claude` e `claude-alt` funcionam; skills `dev-*` listadas nos dois perfis |
| TEST-019 | Integração | `--check` em instalação íntegra | rc 0; todos os itens `OK`; contagem igual ao número de links criados |
| TEST-020 | Integração | `--check` por estado (`AUSENTE`, `LINK_OUTRO`, `QUEBRADO`, `ARQUIVO_IGUAL`, `ARQUIVO_DIFERENTE`, órfão, `ERRO`) | rc 1; cada caso aparece com o estado e o caminho corretos; `*~` ignorados na comparação; arquivo editado com `sed -i` é `ARQUIVO_DIFERENTE` |
| TEST-021 | Segurança | `--check` somente leitura | Snapshot do HOME idêntico antes/depois; `~/.dotfiles-backup/` inexistente; nenhuma chamada a `mv`, `ln`, `rm`, `mkdir` (verificável com stubs no PATH) |
| TEST-022 | Funcional | Argumentos do `--check` | `--only` restringe; `--check --uninstall` e `--check --packages` → rc 2; `--dry-run` aceito; `sh install.sh --check` mostra a guarda do bash |
| TEST-023 | Unitário | `content_compare` e `check_item` com destino ilegível | rc 0/1/2 conforme o caso; ilegível → `ERRO` de leitura (sem dica de `diff`), contado em `ERRO`/`COUNT_ERRORS`; legível e diferente segue `ARQUIVO_DIFERENTE`; `content_matches` inalterado. Em root (que ignora permissões) o teste é pulado (rc 77) com a razão |
| TEST-024 | Unitário e integração | Diretório pai sem escrita/`x` (`chmod 500` e `chmod 600`) | Para cada estado que recomenda `./install.sh`: `ERRO`, rc 1, mensagem com o diretório; com o pai gravável, o estado original; o `./install.sh` real falha no mesmo estado (consistência); `--dry-run` avisa. Pulado em root |
| TEST-025 | Segurança e regressão | Isolamento dos `chmod` e somente leitura | Os testes só aplicam `chmod` em diretórios **reais** (não links) dentro do HOME temporário, com checagem `! -L` e `realpath` dentro do `${HOME}`, e restauram a permissão por `trap` (a limpeza não falha); `claude/` e `tmux/` do repo com permissões e hashes idênticos antes/depois; TEST-021 e as suítes existentes passam sem edição |

## 13. Riscos e mitigação

| ID | Risco | Cat. | P | I | Pont. | Nível | Tratamento |
|---|---|---|---|---|---|---|---|
| RISK-001a | Claude Code substitui o `settings.json` linkado por arquivo comum ao gravar (escrita atômica via rename), desfazendo o link e divergindo do repo *(parte do RISK-001 original; ver Emenda 1)* | COMPATIBILITY | 2 | 2 | 4 | LOW | Mitigar: link por item; TEST-016 roda a cada `tests/run.sh` e detecta a quebra (ADR-007). Contingência (não aplicada): modo cópia + `--pull-settings`. Passa a P=1 (2, LOW) quando o `/config` interativo for confirmado. |
| RISK-001b | Ferramentas externas (`sed -i`, editores com salvamento atômico) substituem **outros arquivos linkados** (`tmux.conf`, `bashrc`, `devenv`, `CLAUDE.md`, skills e agents) por arquivos comuns; o HOME diverge do repo sem aviso até a próxima execução do `install.sh` *(ampliação do RISK-001; REV-011)* | OPERATIONAL | 2 *(Emenda 3; era 3)* | 2 | 4 *(era 6)* | LOW *(era MEDIUM)* | Mitigar: aviso de destino que deixou de ser link no `install.sh` (STEP-006), README (STEP-009) e `install.sh --check` (STEP-010, aprovado na RVW-016), que detecta sem alterar nada. A edição não se perde (vai para `~/.dotfiles-backup/`). Risco residual: a detecção continua dependendo de alguém rodar `--check` ou o `install.sh`. |
| RISK-002 | Instalador sobrescreve/perde configuração existente | DATA | 2 | 4 | 8 | MEDIUM | Mitigar: só move para backup (REQ-016), `--dry-run`, testes em HOME temporário. Contingência: restaurar de `~/.dotfiles-backup/`. |
| RISK-003 | Segredo ou estado de sessão commitado (repo é privado, mas o histórico é permanente) | SECURITY | 2 | 4 | 8 | MEDIUM | Evitar: lista explícita do que é versionado, `.gitignore`, TEST-012. Contingência: rotacionar credencial e reescrever histórico. |
| RISK-004 | `.bashrc`/`.devenv` falham em máquina sem NVM/Go/emacs, ou com skel diferente | COMPATIBILITY | 2 | 2 | 4 | LOW | Aceitar/mitigar: trechos já condicionais; TEST-008 em HOME limpo. |
| RISK-005 | Pacote ausente no repositório apt da distro-alvo (ex.: `zoxide` em versões antigas) | INFRASTRUCTURE | 2 | 2 | 4 | LOW | Mitigar: instalar pacote a pacote e reportar falhas sem abortar o resto. |
| RISK-006 | Edição feita num perfil afeta o outro (fonte única) | OPERATIONAL | 2 | 1 | 2 | LOW | Aceito por decisão (ADR-003); `settings.json` continua separado. |
| RISK-007 | *(Emenda 2)* `--check` classifica errado (falso OK esconde divergência; falso alarme gera ruído) ou, por defeito, altera o HOME | OPERATIONAL | 2 | 3 | 6 | MEDIUM | Reutilizar o critério de comparação já testado (`warn_if_diverged`); TEST-020 cobre cada estado e TEST-021 prova a ausência de escrita; mutações no critério de comparação na revisão. |
| RISK-008 | *(Emenda 4)* Testes com `chmod` atingem o repositório real (um `chmod` segue links; ocorreu na revisão do STEP-010, RVW-015) ou deixam diretórios sem permissão que quebram a limpeza do TMPDIR | OPERATIONAL | 2 | 3 | 6 | MEDIUM | TEST-025: `chmod` só em diretório real do HOME de teste, com guarda `! -L` e `realpath` dentro de `${HOME}`; `trap` restaura a permissão; mutação que troca o alvo por link para o repo deve falhar; conferência de permissões e hashes de `claude/` e `tmux/` ao fim. |

### Emenda 1 — Reclassificação do RISK-001 (2026-12-11, a pedido do usuário)

Estado do roadmap: continua `APPROVED`; somente esta tabela de riscos mudou. **Confirmada pelo usuário em 2026-12-11.**

| Antes | Depois | Evidência |
|---|---|---|
| RISK-001: P=3, I=3, 9, MEDIUM (settings.json **e** outros arquivos) | **RISK-001a** (settings.json): P=2, I=2, 4, LOW. **RISK-001b** (demais linkados): P=3, I=2, 6, MEDIUM | ADR-007: o CLI do Claude Code 2.1.345 grava **através** do link (3 comandos, ambiente isolado) e um `claude` falso com rename atômico faz o TEST-016 falhar, então a quebra seria detectada. RVW-014: depois da migração real e de várias sessões do Claude, os dois `settings.json` seguem links e iguais ao backup. REV-011/RVW-006: o `install.sh` avisa destinos que deixaram de ser link, e o README documenta. A edição divergente nunca se perde (backup) |

Justificativa dos valores:

- **Impacto 3 → 2** (ambos): o pior caso é divergência de configuração, sem perda de dados (backup e git preservam tudo) e com detecção por aviso; antes da migração havia dúvida sobre a perda de configuração.
- **001a: probabilidade 3 → 2, e não 1** como propunha o STEP-005: o `/config` interativo ainda não foi exercitado (só o CLI). Ao confirmá-lo, cai para 1.
- **001b: probabilidade 3**: `sed -i` e editores atômicos são de uso comum; é o risco que ainda merece atenção. Vale para todos os arquivos, não só o `settings.json`.
- Referências a "RISK-001" em STEP-005 e P-3 passam a significar RISK-001a.

### Emenda 2 — STEP-010 `install.sh --check` (2026-12-11, **aprovada pelo usuário**)

Proposta a pedido do usuário e aprovada por ele em 2026-12-11. Acrescenta REQ-018, STEP-010, TEST-019 a TEST-022 e RISK-007. Não altera STEP-001 a STEP-009 nem o que já foi aprovado e liberado (`v0.1.0`). Liberada para `/dev-code STEP-010`.

Efeito esperado no RISK-001b: a detecção deixa de depender de rodar o instalador (a probabilidade de a divergência passar despercebida cai), mas a reclassificação formal só deve ser feita depois da revisão do STEP-010.

### Emenda 3 — Reclassificação do RISK-001b (2026-12-11, **confirmada pelo usuário**)

Estado do roadmap: continua `APPROVED`; só a tabela de riscos mudou. Não altera etapas, requisitos nem testes.

| Antes | Depois | Evidência |
|---|---|---|
| RISK-001b: P=3, I=2, 6, MEDIUM | RISK-001b: **P=2**, I=2, **4, LOW** (vigente) | STEP-010 `APPROVED` (RVW-016). `--check` detecta cada estado divergente (TEST-020: arquivo igual, arquivo diferente, link para outro lugar, quebrado, órfão, ausente, ancestral inválido) sem escrever nada (TEST-021) e roda no HOME real (29 `OK`). TEST-017 em container limpo: 0 falhas. Somado ao aviso do `install.sh` (REV-011) e ao README, a divergência passa a ter 3 pontos de detecção |

Justificativa dos valores:

- **Probabilidade 3 → 2:** `sed -i` e editores atômicos continuam comuns (a causa não mudou), mas a chance de a divergência **passar despercebida** caiu, pois há um comando barato e seguro para checar. Não vai a 1: a verificação é manual (nada a roda sozinho) e há falsos-OK conhecidos e raros (REV-030, REV-032, INFO).
- **Impacto 2 (mantido):** divergência de configuração sem perda de dados; o backup e o git preservam tudo.
- **Resultado 4 = LOW**, igual ao RISK-001a. Pela política de riscos, LOW fica só monitorado, sem mitigação adicional.
- **Efeito colateral do que não muda:** o RISK-001a só cai para P=1 depois do `/config` interativo (pendência manual do usuário).

Não proposto: automatizar a verificação (hook, cron ou alerta no shell). Seria expansão de escopo e só se justifica se o risco se materializar.

### Emenda 4 — STEP-011: REV-030 e REV-032 (2026-12-11, **aprovada pelo usuário**)

Estado do roadmap: continua `APPROVED` para STEP-001 a 010. Aprovada pelo usuário em 2026-12-11, com as decisões abaixo confirmadas (inclusive o REV-032 estendido a todos os estados). Liberada para `/dev-code STEP-011`. Acrescenta REQ-019, STEP-011, TEST-023 a TEST-025 e RISK-008. Não altera nada já aprovado e publicado (`v0.2.0`). Versão sugerida para a entrega: `v0.2.1` (PATCH: correção de falsos-OK, sem funcionalidade nova).

Decisões deste planejamento (confirmadas na aprovação):

- **REV-032 estendido a todos os estados que recomendam `./install.sh`**, não só ao `AUSENTE` relatado: a causa é a mesma (instalador falharia) e tratar só um estado deixaria `LINK_OUTRO` e `ARQUIVO_*` com o mesmo falso-OK. Custo: poucas linhas, mesmo helper.
- **Resultado `ERRO`, não um novo estado**, como no REV-029: mantém a tabela de estados e o resumo; perde-se a informação do estado original (por exemplo `ARQUIVO_DIFERENTE`), que volta a aparecer ao corrigir a permissão.
- **Não coberto (limitação documentada):** sistema de arquivos somente leitura, atributo imutável (`chattr +i`) e ACLs; `-w` e `-x` refletem as permissões clássicas. Em root, as permissões não se aplicam e os testes de `chmod` são pulados.
- **Sem ADR nova:** ajustes dentro da ADR-011, sem mudança arquitetural; o contrato dos módulos não muda.
- **Alternativa descartada:** manter REV-030 e REV-032 como INFO. É a opção de custo zero; o ganho é pequeno (casos raros) e já está documentado no `RELEASE.md`. A escolha de tratar é do usuário.

Esforço estimado: uma etapa pequena (um helper de comparação, dois de permissão, ajuste do `check_item` e três grupos de testes).

### Emenda 5 — Evolução do dev-workflow (2026-12-14)

Origem da autorização: pedido do usuário em 2026-12-14 (`/dev-workflow:dev-planning`), que manda apresentar o diagnóstico e **prosseguir com a implementação** sem parar. Não altera nada de STEP-001 a STEP-011. O parecer final de cada etapa continua sujeito a `/dev-review`.

**Diagnóstico** (baseline em `metrics/baseline-2026-12-13.json`): D1 protocolo compartilhado com caminho relativo quebrado; D2 revisão na mesma conversa da implementação; D3 três cópias divergentes; D4 instruções de ~13 KB por skill, repetidas; D5 artefatos sem limite; D6 regras conflitantes (ADR/DEC, REV, status, precedência); D7 agentes nunca acionados e duplicados; D8 sem métricas/aprendizado; D9 cerimônia sem proporção ao porte.

| Requisito | Descrição |
|---|---|
| REQ-020 | Toda skill carrega o núcleo comum em qualquer projeto, sem procurar caminhos (D1, D6) |
| REQ-021 | `dev-review` não recebe o histórico da implementação (D2) |
| REQ-022 | Fonte única; o plugin é gerado dela (D3) |
| REQ-023 | Cada `SKILL.md` ≤ 4500 bytes; núcleo ≤ 4500 bytes; detalhe de stack sob demanda (D4, D9) |
| REQ-024 | Estado do projeto resumido em ≤ 8 KB, independentemente do tamanho dos artefatos (D5) |
| REQ-025 | Métricas por execução sem custo de tokens, com comparação antes/depois (D8) |
| REQ-026 | Lições registradas por projeto; mudança em skill só com aprovação e testes (D8) |

| Etapa (prioridade: impacto/esforço) | Conteúdo | Requisitos | Testes |
|---|---|---|---|
| STEP-012 (alto/baixo) | `shared/scripts/metrics.py` e baseline | REQ-025 | TEST-026 |
| STEP-013 (alto/médio) | `shared/core.md`, `context.py`, referências e templates | REQ-020, REQ-024 | TEST-027, TEST-028 |
| STEP-014 (alto/médio) | 7 skills e 3 agentes reescritos; revisão em fork | REQ-021, REQ-023 | TEST-029, TEST-030 |
| STEP-015 (alto/baixo) | `plugin/` e `scripts/build-plugin.sh` | REQ-022 | TEST-031 |
| STEP-016 (médio/baixo) | Skill `dev-retro` e `LESSONS.md` | REQ-026 | TEST-029 |

Testes: TEST-026 métricas sobre transcript sintético; TEST-027 `context.py` em diretório vazio e com artefatos grandes; TEST-028 caminhos referenciados existem; TEST-029 frontmatter e orçamento de tamanho; TEST-030 execução real headless (manual); TEST-031 pacote gerado idêntico à fonte.

| ID | Risco | P×I | Mitigação |
|---|---|---|---|
| RISK-009 | As skills são symlinks: a edição vale na hora para os dois perfis | 3×3 = 9 MEDIUM | `tests/run.sh` + execução headless; rollback por `git restore claude/` |
| RISK-010 | Condensar instruções remove uma regra útil | 3×3 = 9 MEDIUM | Regras de autorização, evidência e estados preservadas; comparar métricas e rodar `/dev-retro` após 10 execuções |
| RISK-011 | Falha no comando injetado aborta a skill | 2×4 = 8 MEDIUM | `context.py` sempre sai com 0; teste; sem dependências além de python3 |

### Emenda 6 — Redução de gasto de tokens (2026-12-16, **APPROVED pelo usuário em 2026-12-16**)

**Diagnóstico** (transcripts dos dois perfis desde 2026-12-01, sem `/tmp`: 99 transcripts, 4.881 chamadas; contagem pontual, ainda não reproduzível pelo repositório):

| Item | Medido |
|---|---|
| Tokens | leitura de cache 752,6 M; escrita de cache 17,5 M; saída 4,7 M |
| D10 contexto grande | 90% da leitura de cache vem de chamadas com contexto > 100 mil; 46% de chamadas com 200 mil ou mais (27% das chamadas) |
| D11 plugin antigo | `dev-workflow` 1.0.0 sincronizado no perfil terminal convive com as skills do repositório: skills e agentes duplicados; `dev-planning` carrega ~13 KB (2 KB no repositório) e manda ler mais ~21 KB de referências |
| D12 sem visão geral | `metrics.py` só mede execuções `dev-*`; não separa a origem da saída |
| Descartado | subagentes: < 5% da saída e < 1% da leitura de cache; contexto fixo da 1ª chamada: ~42 a 44 mil (mediana), parcela menor |

| Requisito | Descrição |
|---|---|
| REQ-027 | `metrics.py --all` agrega todas as sessões (modelo, faixa de contexto, origem estimada da saída: texto, ferramenta, raciocínio) e salva baseline, só com contagens |
| REQ-028 | Cada skill `dev-*` existe uma única vez em cada perfil |
| REQ-029 | O contexto de uma sessão longa é limitado por configuração versionada ou por orientação explícita de `/clear` no encerramento das skills |
| REQ-030 | Redução da saída aplicada só à origem dominante medida no REQ-027 |

| Etapa | Conteúdo | Requisitos | Testes | Aceitação |
|---|---|---|---|---|
| STEP-017 | `metrics.py --all` e `metrics/baseline-tokens-<data>.json` | REQ-027 | TEST-032 | totais conferem com transcript sintético; nenhum conteúdo de conversa na saída |
| STEP-018 | Remover o plugin 1.0.0 (ação do usuário na conta; o repo documenta no README) | REQ-028 | TEST-033 | sessão nova lista só `/dev-*`, sem `dev-workflow:*` |
| STEP-019 | Limite de contexto: confirmar na documentação o ajuste de auto-compact e aplicá-lo em `claude/profiles/`; no encerramento do `core.md`, sugerir `/clear` entre etapas | REQ-029 | TEST-034, TEST-029 | sessão real compacta no limite escolhido; `core.md` ≤ 4500 bytes |
| STEP-020 | Saída: ajuste conforme o baseline (esforço por skill ou perfil, regras de resposta) | REQ-030 | TEST-035 | hipótese e antes/depois registrados; sem piora nos pareceres |

Ordem: 017 → 018 → 019 → 020 (018 não depende de 017). Testes: TEST-032 transcript sintético; TEST-033 manual; TEST-034 manual em sessão real; TEST-035 `metrics.py --compare` com ≥ 5 execuções.

**Metas** (conferir 7 dias após o STEP-019): chamadas com contexto ≥ 200 mil de 27% para < 10%; mediana de leitura de cache por chamada 30% menor. Meta de saída: definir após o STEP-017.

| ID | Risco | P×I | Mitigação / rollback |
|---|---|---|---|
| RISK-012 | Compactar cedo perde contexto e gera releitura e retrabalho | 3×3 = 9 | começar conservador (~150 mil); medir; reverter o settings |
| RISK-013 | Menos esforço piora código e revisão | 3×4 = 12 | não reduzir em `dev-review` e `dev-security`; comparar pareceres |
| RISK-014 | O ajuste de auto-compact não existir como esperado | 2×2 = 4 | STEP-019 fica só com a orientação de `/clear` |

**Suposições e pendências:** o plugin 1.0.0 não é necessário em outro dispositivo (confirmar); o ajuste de auto-compact não foi verificado. Fora de escopo: publicar o plugin 2.0.0 e trocar o modelo padrão (Opus teve 35% das chamadas no período, apesar do padrão `sonnet`; é escolha de uso).

### Emenda 7 — Leitura de artefatos pelas skills (2026-12-16, **APPROVED pelo usuário em 2026-12-16**)

Objetivo: menos tokens novos e menos tempo por execução `dev-*`, sem perder qualidade dos pareceres. Porte M. Suposição: "desempenho" é tempo e tokens, não qualidade.

**Diagnóstico** (`metrics.py --since 2026-12-14`, medianas; n = 4 a 6, indicativo):

| Skill | tok_novos | chars_artef | seg |
|---|---|---|---|
| dev-code | 70.795 | 13.180 | 179 |
| dev-planning | 39.817 | 13.647 | 62 |
| dev-review | 101.688 | 32.728 | 169 |

- D13: `STATUS.md` tem 294 linhas / 30 KB, quase tudo registro por etapa; o núcleo pede "curto".
- D14: `context.py` não entrega a etapa-alvo; `dev-code` e `dev-review` a procuram em `ROADMAP.md` (47 KB) e `STATUS.md`.
- Contexto: chamadas 200k+ caíram de 27% para 11% desde 2026-12-14, mas o período é quase todo anterior ao STEP-019; não atribuir.
- Saída (desde 2026-12-16): ferramenta 58%, raciocínio 26%, texto 15% (estimativa).

| Requisito | Descrição |
|---|---|
| REQ-031 | `STATUS.md` guarda só estado atual e uma linha por etapa; o registro de execução vai para `steps/STEP-nnn.md`; o histórico é movido, não reescrito |
| REQ-032 | `context.py code` e `review` injetam a etapa-alvo (seção do roadmap, caminho do registro e da última RVW), com saída limitada a 6.000 caracteres; `review` inclui `git diff --stat` |

| Etapa | Conteúdo | Requisitos | Testes | Aceitação |
|---|---|---|---|---|
| STEP-021 | Salvar snapshot "antes"; ajustar `core.md`, `dev-code`, `dev-review` e templates; migrar o `STATUS.md` deste repo | REQ-031 | TEST-036, TEST-029 | `STATUS.md` ≤ 100 linhas; toda linha removida está em `steps/`; `context.py` lista as mesmas etapas pendentes; `core.md` ≤ 4500 bytes |
| STEP-022 | Etapa-alvo em `context.py` | REQ-032 | TEST-037, TEST-027 | escolhe a etapa certa; sem etapa, seção duplicada ou arquivo gigante: saída limitada e rc 0 |

- A etapa-alvo sai do `STATUS.md`, nunca de `$ARGUMENTS` no comando injetado (evita injeção de shell). Se o usuário pedir outra etapa, a skill lê como hoje.
- Ordem: 021 → 022 → STEP-020. O STEP-020 (saída e `effort` por skill; confirmar o frontmatter na documentação) mede depois, para não misturar efeitos.
- Metas, com ≥ 5 execuções por skill (`metrics.py --compare`): `chars_artef` de `dev-review` −50%; `tok_novos` de `dev-code` e `dev-review` −30%.
- TEST-036: migração sem perda (comparação de linhas, manual) e `context.py` sobre o formato novo. TEST-037: fixtures sintéticas em `tests/`.

| ID | Risco | P×I | Mitigação / rollback |
|---|---|---|---|
| RISK-015 | Perder histórico na migração | 2×3 = 6 | mover por etapa e comparar linhas; `git restore docs/` e remover `steps/` |
| RISK-016 | Etapa-alvo errada leva a revisar ou implementar outra coisa | 2×4 = 8 | saída diz qual etapa e por quê; o pedido do usuário prevalece |

Superfícies: texto de artefatos injetado na skill continua limitado e não segue link para fora do projeto. Sem migration, dependência ou configuração nova. Fora de escopo: dividir `ROADMAP.md` e `REVIEW.md` antigos.

### Emenda 8 — Hooks, perfil único e permissões (2026-12-18, **pedido do usuário**)

| Etapa | Título | Requisitos | Testes | Critério |
|---|---|---|---|---|
| STEP-023 | Hooks, `permissions`, perfil único e `--only claude <perfil>` | — | `test_modules`, `test_install` | hooks bloqueiam o que devem e liberam o resto; todo hook do `settings.json` existe; perfil sem nome vai para `~/.claude`; `./tests/run.sh` rc 0 |
| STEP-024 | Agentes enxutos e ajustes de qualidade nas skills | — | `test_workflow` | agentes sem bloco duplicado; skills ≤ 4500 bytes; `./tests/run.sh` rc 0 |

Porte G (configuração e segurança). ADR-018 (supersede a parte de settings da ADR-003). Análise do `security-auditor`: pendente.

| Risco | Descrição | P×I | Mitigação e rollback |
|---|---|---|---|
| RISK-021 | Falso positivo de um hook trava o fluxo e o agente contorna | 3×3 = 9 | `guard-git` avalia só o subcomando git, fora das aspas; casos permitidos em `t_claude_hooks`; rollback: remover o hook do `settings.json` |
| RISK-022 | HOME instalado sem os links de `hooks/` | 2×2 = 4 | `./install.sh --only claude` (e `--only claude <perfil>`); `--check` aponta o link ausente; rollback: `--uninstall` |

### Emenda 9 — Auditoria de testes: inúteis e duplicados (2026-12-18, **APPROVED pelo usuário em 2026-12-18**)

Objetivo: dizer, com evidência, quais dos 126 `run_test` (6 suítes) são inúteis ou duplicados, e alinhar a suíte (manter, fundir, remover, reforçar). Porte M (ferramental novo de teste; sem dados, autenticação ou contrato externo).

**Confirmado:** suítes em bash puro (`tests/test_*.sh`, `run_test` em subshell com HOME temporário); `shellcheck` e `python3` disponíveis; `kcov`, `coverage` e `mutmut` **não** instalados; código sob teste ~1.100 linhas de shell (`install.sh`, `lib/`, `modules/`, `scripts/`) e ~770 de Python (`context.py`, `metrics.py`). Vários `run_test` repetem o mesmo TEST-ID (ex.: TEST-027 ×5), o que não indica duplicata por si só.
**Suposições:** (S-5) **confirmado pelo usuário (2026-12-18):** o escopo não é só este repositório; a ferramenta deve servir a outros projetos. Por isso `tests/audit/` recebe por parâmetro/variável: padrão das suítes, diretórios de código-fonte, comando de teste e protegidos; nada fica fixo em `linux-config`. Validada aqui, com fixture que simula um segundo projeto (TEST-038 a TEST-040). (S-6) sem instalar nada novo: cobertura por `xtrace` do bash e mutação por `sed` em cópia do repo. (S-7) Python entra só se a cobertura por `sys.settrace` couber em ~40 linhas; senão fica coberto apenas pela mutação.
**Confirmado (usuário, 2026-12-18):** testes de segurança (`test_security.sh`, TEST-012/021/025) ficam protegidos, **exceto** se atenderem aos critérios de inútil ou duplicado desta emenda (as três evidências); nesse caso entram na lista como REMOVER/FUNDIR, marcados como "protegido com evidência", e só saem com aprovação explícita do usuário. Emenda aprovada.

**Definições (critério de evidência)**

- *Inútil*: não tem asserção real (inventário), ou não cobre nenhuma linha do código-fonte, ou cobre mas não mata nenhum mutante e nenhum outro comportamento depende dele.
- *Duplicado*: cobertura de linhas ⊆ à de outro teste **e** mortes de mutantes ⊆ às desse outro teste **e** mesmas asserções observáveis (revisão humana). Só cobertura igual não basta.
- *Insubstituível*: cobre linha ou mata mutante que nenhum outro teste cobre/mata.
- *Lacuna*: linha nunca coberta; mutante sobrevivente (vira REFORÇAR, não remoção).

| Requisito | Descrição |
|---|---|
| REQ-033 | Inventário estático por teste: suíte, função, TEST-ID, nº de asserções e sinalizadores (sem asserção, tautologia `\|\| true`, função sem `run_test`, `run_test` sem função, TEST-ID ausente do ROADMAP) |
| REQ-034 | Cobertura de linhas por teste (shell via `xtrace`, incl. processos filhos) e matriz teste × linha, com subconjuntos, linhas exclusivas e linhas nunca cobertas |
| REQ-035 | Mutação dirigida em **cópia** do repo, só nas linhas cobertas, rodando apenas os testes que as cobrem; relatório de mutantes mortos/sobreviventes por teste |
| REQ-036 | Relatório `TEST-AUDIT.md` classifica cada teste (MANTER, FUNDIR, REMOVER, REFORÇAR) com a evidência; nada é removido sem aprovação do usuário |
| REQ-037 | Aplicação das decisões aprovadas sem perda: cobertura e mutantes mortos não caem; `tests/run.sh` rc 0; TEST-IDs nunca reutilizados |

| Etapa | Conteúdo | Requisitos | Testes | Aceitação |
|---|---|---|---|---|
| STEP-025 | `tests/audit/inventory.sh`: lê as suítes (só leitura) e emite TSV + sinalizadores. Sem mudar teste nenhum | REQ-033 | TEST-038 | nº de linhas = `grep -c '^run_test' tests/test_*.sh` (126); fixture com teste sem asserção, função órfã e TEST-ID repetido é sinalizada; `git status` limpo |
| STEP-026 | Gancho opcional em `run_test` (`AUDIT_TRACE_DIR`, `AUDIT_ONLY=<nome>`) + `tests/audit/coverage.sh` + `analyze.py` (matriz, subconjuntos, exclusivas, nunca cobertas) | REQ-034 | TEST-039 | PASS/FAIL/SKIP de todas as suítes idênticos com e sem o gancho; fixture com A ⊆ B reporta A; trace não vaza para o stdout/stderr capturado pelos testes; HOME real e repo intactos |
| STEP-027 | `tests/audit/mutate.sh`: operadores (`==`↔`!=`, `-eq`↔`-ne`, `&&`↔`\|\|`, remove `return`/`exit` de erro, inverte `if`) em cópia no scratchpad; limite de tempo e de mutantes por execução | REQ-035 | TEST-040 | fixture: teste fraco deixa mutante vivo, teste forte o mata; hash do repo real idêntico antes/depois; mutante que quebra a sintaxe (`bash -n`) é descartado, não contado |
| STEP-028 | Rodar o pipeline no repo; gerar `docs/dev-workflow/TEST-AUDIT.md` (tabela por teste + lacunas + sobreviventes + triagem de mutantes equivalentes). **Pausa: usuário aprova a lista** | REQ-036 | revisão manual | todo teste classificado; toda classificação REMOVER/FUNDIR cita a evidência (linhas, mutantes, teste que o substitui); testes protegidos marcados |
| STEP-029 | Aplicar a lista aprovada (remover, fundir, reforçar); atualizar §12 e `steps/`; repetir cobertura e mutação | REQ-037 | TEST-041 | cobertura de linhas e mutantes mortos ≥ antes; `./tests/run.sh` rc 0; todo TEST-ID removido consta no relatório aprovado |

Dependências: 025 → 026 → 027 → 028 → 029 (027 usa o mapa linha→teste da 026). Cada etapa é revisável sozinha; a 028 é o ponto de decisão do usuário.

- TEST-038 a TEST-041 ficam numa suíte nova `tests/test_audit.sh` com fixtures sintéticas em `${SANDBOX}`; nenhuma mexe no repo real.
- Cobertura de shell: `BASH_ENV` aponta para um arquivo que abre `BASH_XTRACEFD` num arquivo por teste e liga `set -x` com `PS4='+${BASH_SOURCE}:${LINENO}:'`; assim os `bash` filhos (`install.sh` chamado pelos testes) também entram. `analyze.py` filtra para os arquivos fora de `tests/`.
- Saídas brutas (matriz, mutantes) em diretório ignorado pelo git (`tests/audit/out/`, acrescentar a `.gitignore`); só `TEST-AUDIT.md` é versionado.

| ID | Risco | P×I | Mitigação / rollback |
|---|---|---|---|
| RISK-017 | Remover teste que parece redundante mas protege regressão ou segurança que a cobertura de linhas não distingue (mesma linha, comportamento diferente) | 3×4 = 12 | critério exige cobertura **e** mutação **e** revisão humana; testes de segurança protegidos (só entram na lista com as três evidências, sinalizados); aprovação do usuário por lista; `git revert` do commit da STEP-029 |
| RISK-018 | `xtrace` altera a saída capturada, o tempo ou o isolamento (testes comparam stderr; fd herdado por filhos) | 2×3 = 6 | `BASH_XTRACEFD` em arquivo, nunca stderr; TEST-039 compara resultado com/sem gancho; gancho inativo sem a variável; remover o gancho de `helpers.sh` |
| RISK-019 | Mutação toca o repo real ou o HOME real | 2×4 = 8 | só em cópia (`mktemp -d` no scratchpad), HOME/TMPDIR novos como o `run.sh`; TEST-040 compara hashes do repo; abortar se o caminho da cópia estiver dentro do repo |
| RISK-020 | Mutantes equivalentes ou tempo excessivo geram conclusões falsas ou execução inviável | 3×2 = 6 | só linhas cobertas; só testes que as cobrem; limite de tempo/mutantes; "sobrevivente" vira lacuna só após triagem manual; sem conclusão de remoção baseada apenas em sobrevivente |

Portabilidade: `inventory.sh`, `coverage.sh` e `mutate.sh` aceitam `AUDIT_SUITES`, `AUDIT_SRC`, `AUDIT_CMD` e `AUDIT_PROTECTED`, com padrões que reproduzem o uso neste repo; o gancho de `run_test` é opcional e, em outro projeto, a ferramenta usa o runner dele via `AUDIT_CMD`.

Superfícies de segurança: ferramenta de leitura e cópia local; sem rede, segredos ou dependência nova; `BASH_ENV` só é exportado dentro do runner de auditoria (não vai para `install.sh` nem para o perfil do usuário). Mudança de configuração: um gancho de ~6 linhas em `tests/helpers.sh` e uma linha no `.gitignore`. Sem migration. Rollback geral: `git revert` por etapa; remover `tests/audit/` e `tests/test_audit.sh`.

Refatorações oportunas (fora desta emenda, não embutidas): extrair asserções repetidas dos `test_*.sh` para `helpers.sh`; renomear `run_test` com TEST-ID repetido para IDs distintos; `STEP-019/020` seguem como estão.

### Emenda 10 — Auditoria de testes em projetos PHP/Laravel (2026-12-18, **APPROVED pelo usuário em 2026-12-18**)

Objetivo: a auditoria da Emenda 9 hoje só serve a suítes em bash (cobertura por `xtrace`, mutação por `sed`). Esta emenda a estende a projetos PHP/Laravel (PHPUnit ou Pest) **reaproveitando** a cobertura e a mutação nativas do ecossistema, sem reimplementá-las. Porte M (ferramental de teste; sem dados, autenticação ou contrato externo, desde que rode só em cópia).

**Confirmado (nesta repo):** `analyze.py` já consome um formato neutro (`coverage.json`: testes, linha→testes, nunca cobertas); `inventory.sh` e `coverage.sh` são específicos de shell; PHP, PHPUnit, PCOV/Xdebug e Infection **não** estão instalados aqui.
**Não verificado (a fechar na STEP-030, antes de qualquer código):** (a) que o `--coverage-xml` do PHPUnit lista os testes que cobrem cada linha (cobertura por teste exige driver PCOV ou Xdebug); (b) o que o Infection informa por mutante (morto/escapado) e se informa **qual teste matou**, ou só se algum matou; (c) comportamento no Pest; (d) versões do PHPUnit/Pest/Infection do projeto-alvo.
**Suposições:** (S-8) o projeto-alvo é Laravel com PHPUnit ou Pest e `composer`; (S-9) a auditoria roda em **cópia** do projeto com banco isolado (sqlite em memória ou base descartável), nunca no banco, `.env` ou HOME reais; (S-10) se o Infection não disser qual teste matou o mutante, a mutação por teste é feita rodando `--filter` por teste sobre a lista de mutantes (mais lento, limitado por tempo/quantidade, como na STEP-027).

| Requisito | Descrição |
|---|---|
| REQ-038 | Inventário PHP por teste (arquivo, classe, método ou `it()`, nº de asserções, sem asserção, `markTestSkipped`/`markTestIncomplete`, método `test*` sem `#[Test]`/prefixo) no mesmo TSV do `inventory.sh` |
| REQ-039 | Adaptador de cobertura: converte a saída do PHPUnit/Pest (XML/Clover com PCOV ou Xdebug) em `coverage.json`, para o `analyze.py` reportar subconjuntos, exclusivas e nunca cobertas |
| REQ-040 | Adaptador de mutação: converte o resultado do Infection (ou o laço `--filter`) no mesmo formato de mutantes mortos/sobreviventes por teste da STEP-027, para a mesma classificação MANTER/FUNDIR/REMOVER/REFORÇAR |

| Etapa | Conteúdo | Requisitos | Testes | Aceitação |
|---|---|---|---|---|
| STEP-030 | Spike só leitura em **cópia** de um projeto Laravel indicado pelo usuário: rodar PHPUnit com cobertura e Infection, guardar amostras da saída e responder (a) a (d). Registrar ADR-019 com o formato escolhido e o que muda de plano | prepara REQ-039/040 | revisão manual | cada item (a)-(d) respondido com amostra real; repo-alvo e `.env`/banco reais intactos (hash antes/depois); nenhuma dependência instalada no projeto original |
| STEP-031 | Inventário PHP + adaptador de cobertura (`tests/audit/` com `AUDIT_*` por variável, sem caminhos fixos) | REQ-038, REQ-039 | TEST-042 | fixture com XML sintético no formato real (da amostra da 030): A ⊆ B reportado, exclusivas e nunca cobertas corretas; teste sem asserção e `markTestSkipped` sinalizados; saída idêntica no formato de `coverage.json` do shell |
| STEP-032 | Adaptador de mutação (Infection, ou `--filter` por teste conforme S-10), só em cópia, com limite de tempo e de mutantes | REQ-040 | TEST-043 | fixture: teste fraco deixa mutante vivo, forte o mata; hash do projeto real igual antes/depois; mutante que não compila/dá erro fatal descartado, não contado |
| STEP-033 | Rodar no projeto-alvo, gerar `TEST-AUDIT.md` desse projeto com a mesma tabela e triagem. **Pausa: usuário aprova a lista**; nada é removido pela ferramenta | REQ-036 (reuso) | revisão manual | todo teste classificado; REMOVER/FUNDIR cita linhas, mutantes e o teste que o substitui |

Dependências: 030 → 031 → 032 → 033; recomendo executar **depois** das STEP-027 a 029 (o formato de mutantes e a classificação ficam fixados lá). TEST-042 e TEST-043 entram em `tests/test_audit.sh` com fixtures sintéticas; sem PHP instalado a suíte pula esses testes com motivo (`skip`), nunca os desliga.

| ID | Risco | P×I | Mitigação / rollback |
|---|---|---|---|
| RISK-023 | Testes Laravel tocam banco, fila, e-mail, rede ou `.env` reais durante a cobertura/mutação (`RefreshDatabase` apaga dados) | 3×5 = 15 | só em cópia com `APP_ENV=testing`, banco sqlite em memória ou descartável, sem copiar `.env` real (usa `.env.testing` ou variáveis explícitas); abortar se `DB_*` apontar para host não local; usuário indica e aprova o projeto-alvo; STEP-030 verifica isso primeiro |
| RISK-024 | Cobertura por teste em PHPUnit é lenta ou imprecisa (driver ausente, cobertura de linha ≠ comportamento) | 3×3 = 9 | mesma regra da Emenda 9: cobertura **e** mutação **e** revisão humana; limite de tempo; sem remoção baseada só em cobertura |
| RISK-025 | Formato real do PHPUnit/Infection difere do suposto e o adaptador classifica errado | 3×3 = 9 | STEP-030 colhe amostras reais antes; fixtures das etapas seguintes derivam delas |

Dependência nova: PCOV (ou Xdebug) e Infection teriam de ser instalados **no projeto-alvo** (`require-dev` e extensão PHP). Isso muda o projeto do usuário, não este repo; só com aprovação explícita e, de preferência, na cópia. Nada é instalado por esta repo.
Superfícies de segurança: execução de código do projeto-alvo (testes) em cópia local; sem rede, segredos ou credenciais lidos; `.env` nunca é aberto pela ferramenta. Rollback: `git revert` por etapa; remover os adaptadores PHP de `tests/audit/`.

**Aprovação (2026-12-18):** emenda aprovada; decisão 4: executar **depois da STEP-029**. Decisões 1 a 3 (projeto Laravel, PHPUnit/Pest, instalar PCOV/Infection na cópia) ficam **pendentes** e são pré-requisito da STEP-030; sem elas a STEP-030 não começa.

**Decisões do usuário (1 a 3 abertas):**
1. Qual projeto Laravel servirá de validação (caminho) e se pode ser copiado para o scratchpad.
2. PHPUnit, Pest ou ambos.
3. Aceita instalar PCOV/Xdebug e Infection na **cópia** do projeto (dependência nova).
4. Executar depois da STEP-029 (recomendado) ou antes.

### Emenda 11 — Escala (4000+ testes) e skill `dev-test-audit` (2026-12-18, **PENDING_APPROVAL**)

Objetivo: garantir que a auditoria das Emendas 9 e 10 funcione num projeto com mais de 4000 testes (hoje validada só em 126) e empacotá-la como skill. Porte M. Não cria ferramenta paralela: **reaproveita** `tests/audit/` e os adaptadores PHP da Emenda 10.

**Confirmado:** o pedido do usuário (projeto com 4000+ testes; "pode virar skill se for mais fácil"); `tests/audit/` já tem `inventory.sh`, `coverage.sh`, `analyze.py`, `mutate.sh`/`mutate.py`; skills `dev-*` vivem em `claude/skills/<nome>/SKILL.md`.
**Suposições:** (S-11) o projeto de 4000+ testes é o Laravel da Emenda 10 (PHPUnit ou Pest); se for outra stack, vale só a parte de escala e o adaptador novo vira outra emenda. (S-12) a cobertura por teste sai de **uma** rodada da suíte com PCOV (não 4000 rodadas); a mutação é o gargalo, não a cobertura. (S-13) a skill é uma casca fina sobre os scripts: sem a ferramenta, ela seria só texto.
**Pendente (usuário; não bloqueia a aprovação, bloqueia STEP-030/034):** duração da suíte completa e nº de CPUs; usa `paratest`?; stack do projeto (confirma S-11); decisões 1 a 3 da Emenda 10.

**Recomendação skill × ferramenta:** primeiro a ferramenta (STEP-025 a 034), depois a skill (STEP-035). A skill não é mais fácil: o trabalho está nos scripts; a skill só orquestra as fases e a pausa de aprovação. Alternativa descartada: criar a skill agora com instruções e sem script confiável (executaria a auditoria de forma ad hoc e sem evidência).

**Funil (o que muda com 4000 testes).** Mutação em todos os testes é inviável; cada fase só alimenta a seguinte com o que sobrou:

1. Inventário estático (todos): sem asserção, `markTestSkipped`/`Incomplete`, `test*` órfão.
2. Cobertura por teste, uma rodada (todos): sem cobertura, cobertura idêntica ou subconjunto de outro.
3. **Candidatos** = saída das fases 1 e 2. Mutação roda só nas linhas cobertas pelos candidatos e pelo(s) teste(s) que os dominam, e só com esses testes.
4. Relatório em lotes: candidatos listados um a um (REMOVER/FUNDIR/REFORÇAR); o resto é agregado por arquivo/classe como MANTER, sem tabela de 4000 linhas.

Cada método com `dataProvider`/dataset do Pest é **uma** unidade (os casos não são auditados separadamente).

| Requisito | Descrição |
|---|---|
| REQ-041 | Modo escala: `analyze.py` emite a lista de candidatos e o resumo agregado; adaptadores PHP leem o XML em streaming; `mutate` aceita `AUDIT_MAX_MUTANTS`, `AUDIT_TIMEOUT`, `AUDIT_JOBS` e restringe-se aos candidatos; o relatório separa candidatos (individual) de MANTER (agregado) |
| REQ-042 | Skill `dev-test-audit`: roda as fases na ordem, com parâmetros `AUDIT_*`, só em cópia, para na aprovação do usuário e **nunca** remove teste; a aplicação (STEP-029) continua etapa à parte |

| Etapa | Conteúdo | Requisitos | Testes | Aceitação |
|---|---|---|---|---|
| STEP-034 | Modo escala: candidatos, resumo agregado, leitura em streaming, limites e paralelismo (`AUDIT_JOBS`) | REQ-041 | TEST-044 | fixture sintética com 4000 testes (gerada pelo teste; só inventário + `analyze.py`, sem PHP) conclui em tempo e memória limitados (valores fixados na etapa, medidos antes) e lista exatamente os candidatos plantados; saída idêntica à do modo completo nos 126 testes de bash (sem perda de candidato); limites respeitados e registrados no relatório |
| STEP-035 | Skill `dev-test-audit` (`claude/skills/dev-test-audit/SKILL.md`), integrada ao gerador do plugin e ao `test_workflow.sh` | REQ-042 | TEST-045 | skill instalada pelo módulo claude e presente no plugin gerado; texto proíbe remoção e executa só em cópia; `./tests/run.sh` rc 0; dry-run no fixture produz o relatório sem tocar o repo (hash antes/depois) |

Dependências: 031 → **034** → 032 → 033 → 035. A STEP-032 passa a depender também da 034 (o adaptador de mutação já nasce restrito a candidatos). Antes de escrever a 035, ler o gerador do plugin (STEP-015) para seguir a convenção; não lido nesta emenda.

| ID | Risco | P×I | Mitigação / rollback |
|---|---|---|---|
| RISK-026 | Escala: XML de cobertura com 4000 testes é grande e a mutação não termina; o resultado parcial é lido como completo | 4×3 = 12 | funil; streaming; limites de tempo/mutantes; relatório declara cobertura da amostra ("N de M candidatos mutados"); sem remoção baseada em candidato não mutado; `AUDIT_JOBS` baixo por padrão |
| RISK-027 | Skill dá falsa sensação de segurança ou é tratada como autorização para apagar testes | 2×4 = 8 | skill só gera relatório; aplicação exige a STEP-029 e aprovação do usuário por lista; `git revert` e remoção do diretório da skill |

Superfícies de segurança: nenhuma nova além da Emenda 10 (execução de testes do projeto-alvo em cópia; RISK-023 vale aqui). Sem migration, configuração ou dependência nova. Rollback: remover `claude/skills/dev-test-audit/` e reverter o modo escala.

Refatoração oportuna (fora do plano): paralelizar `coverage.sh` do shell caso suítes bash grandes apareçam.

**Decisões do usuário (aprovação):** (1) aprovar a Emenda 11; (2) responder as pendências acima (duração da suíte, CPUs, `paratest`, stack).

## 14. Critérios gerais de conclusão

- Todos os STEPs em `APPROVED` após revisão.
- `./tests/run.sh` retorna 0 (evidência registrada).
- TEST-016, TEST-017 e TEST-018 executados com evidência, ou limitação justificada.
- `git ls-files` sem conteúdo sensível (TEST-012).
- README cobre instalação, passos manuais e desinstalação.
- Esta máquina operando a partir do repo, com backups preservados.
