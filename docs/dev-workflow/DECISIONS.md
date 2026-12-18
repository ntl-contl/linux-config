# DECISIONS — linux-config

## ADR-001 — Symlinks gerenciados por script bash próprio

### Contexto

As configurações precisam ser reproduzidas em outras máquinas e continuar sincronizadas com o repositório após edições locais.

### Problema

Escolher o mecanismo de aplicação dos arquivos no `$HOME`.

### Alternativas

1. **Script bash próprio com symlinks** — sem dependências; controle total de backup e dry-run.
2. **GNU Stow** — padrão conhecido, mas exige instalar `stow`, impõe espelhar a árvore do `$HOME` por pacote e não resolve bem "uma fonte → dois destinos" (perfis do Claude).
3. **chezmoi/yadm** — recursos avançados (templates, segredos), mas adicionam ferramenta e curva de aprendizado desproporcionais a ~20 arquivos.
4. **Cópia** — simples, mas edições locais não voltam ao repo sem passo manual.

### Decisão

Alternativa 1.

### Justificativa

Escolha confirmada pelo usuário; atende REQ-013 (zero dependências) e permite mapear uma origem para dois perfis do Claude, o que o stow não faz naturalmente.

### Consequências

- (+) Edição no `$HOME` = edição no repo.
- (+) Backup e dry-run sob controle.
- (−) Código próprio a manter e testar (mitigado pelo STEP-008).
- (−) Ferramentas que gravam por rename podem quebrar links (RISK-001).

### Status

PROPOSED

---

## ADR-002 — Links granulares por skill/agent, não do diretório inteiro

### Contexto

`~/.claude*/skills/` contém skills do usuário (`dev-*`, `shared`) e conteúdo gerenciado pelo Claude Code (`synced/`, `.trash/`). O mesmo vale para `plugins/`.

### Problema

Linkar `skills/` inteiro faria o Claude Code gravar estado de sincronização dentro do repositório.

### Alternativas

1. Link do diretório `skills/` inteiro + `.gitignore` para `synced/` e `.trash/`.
2. Um link por skill e por agent.

### Decisão

Alternativa 2. O módulo descobre os itens dinamicamente em `claude/skills/*/` e `claude/agents/*.md`.

### Justificativa

Isola o repo de escritas do Claude Code e evita conflito entre os dois perfis gravando estado diferente no mesmo diretório.

### Consequências

- (+) Repo contém só conteúdo autoral.
- (−) Skill nova criada diretamente em `~/.claude/skills/` não entra no repo automaticamente: precisa ser movida para `claude/skills/` e reinstalar (documentar no README).

### Status

PROPOSED

---

## ADR-003 — Fonte única de skills/agents/CLAUDE.md; `settings.json` por perfil

- **Status:** SUPERSEDED pela ADR-018 (apenas a parte do `settings.json` por perfil)

### Contexto

O usuário usa `~/.claude` (padrão) e `~/.claude-terminal` (`claude-alt`, outra conta). Skills e agents são idênticos entre eles; os `settings.json` diferem (`language`, `autoCompactEnabled`, `extraKnownMarketplaces`).

### Problema

Evitar a duplicação manual atual sem perder as diferenças legítimas entre perfis.

### Alternativas

1. Fonte única para tudo, inclusive settings.
2. Fonte única para skills/agents/CLAUDE.md; settings separados por perfil.
3. Versionar só `~/.claude`.

### Decisão

Alternativa 2 (escolha do usuário).

### Justificativa

Elimina a duplicação onde o conteúdo é igual e preserva as preferências específicas de cada conta.

### Consequências

- (+) Uma edição de skill vale para as duas contas.
- (−) Não é possível ter uma skill diferente por perfil sem mudar o modelo (RISK-006, aceito).

### Status

PROPOSED

---

## ADR-004 — Backup por movimentação, nunca remoção

### Contexto

Na primeira instalação os arquivos originais já existem (nesta máquina e possivelmente nas próximas).

### Problema

Garantir que nenhuma configuração seja perdida pelo instalador.

### Alternativas

1. Sobrescrever (`ln -sf`).
2. Abortar se o destino existir.
3. Mover para `~/.dotfiles-backup/<timestamp>/<caminho-relativo>` e então linkar.

### Decisão

Alternativa 3.

### Justificativa

Atende REQ-003/REQ-016 sem exigir intervenção manual a cada arquivo, e permite rollback completo.

### Consequências

- (+) Rollback = `install.sh --uninstall` + copiar o backup de volta.
- (−) Backups acumulam com o tempo (apenas quando há conflito; a idempotência evita backups desnecessários).

### Status

PROPOSED

---

## ADR-005 — `.gitignore` com lista de permissão dentro de `claude/`

### Contexto

A revisão RVW-001 (REV-001) mostrou que uma lista de bloqueio deixava passar estado do Claude Code (`sessions/*.key`, `settings.local.json`, `projects/`, `stats-cache.json` etc.). Os perfis reais têm ~30 itens de primeiro nível, mas só 4 deles são autorais: `agents/`, `skills/`, `CLAUDE.md` e `settings.json`.

### Problema

Garantir o REQ-014 também para arquivos de estado que versões futuras do Claude Code venham a criar.

### Alternativas

1. Ampliar a lista de bloqueio com cada item conhecido (recomendação do REV-001).
2. Lista de permissão na raiz de `claude/` e de cada `claude/profiles/*/`, mantendo bloqueios globais para credenciais (`.credentials.json`, `.claude.json*`, `settings.local.json`, `*.key`, `.env`).

### Decisão

Alternativa 2.

### Justificativa

Uma lista de bloqueio só cobre o que já se conhece. A lista de permissão falha de forma segura: um item novo e desconhecido fica ignorado, não rastreado. As regras são ancoradas na raiz do módulo (`/claude/*`), então subpastas de skills com nomes como `cache/` ou `state/` continuam versionadas.

### Consequências

- (+) Estado novo do Claude Code nunca entra no repo por padrão.
- (−) Um arquivo autoral novo na raiz de `claude/` (ex.: `claude/README.md`) ou em um perfil precisa de uma exceção `!` no `.gitignore`. Documentar no README (STEP-009).
- (−) `settings.local.json` e `*.key` são ignorados no repo inteiro, inclusive dentro de skills.

### Status

ACCEPTED (correção do REV-001, dentro do escopo do STEP-001)

---

## ADR-006 — Contrato de módulo: função `<módulo>_items` com callback `item`

### Contexto

O ROADMAP prevê `modules/<mod>.sh` com o "mapa origem→destino" de cada módulo, consumido pelo `install.sh` (STEP-006) em três modos: instalar, desinstalar e testar. O formato desse mapa não foi definido no planejamento.

### Problema

Definir um formato que declare cada par uma única vez e sirva aos três modos, sem acoplar os módulos ao modo de execução.

### Alternativas

1. Cada módulo implementa `install`/`uninstall` próprios: duplica o mapa e a lógica em todo módulo.
2. Módulo imprime pares em texto (`origem<TAB>destino`) para quem chama interpretar: frágil com caracteres especiais e exige parsing.
3. Módulo define `<mod>_items`, que chama `item <origem> <destino>` para cada par. A função `item` é fornecida por quem chama: `link_item` na instalação, `unlink_item` na desinstalação, coleta dos pares nos testes.

### Decisão

Alternativa 3.

### Justificativa

O mapa é declarado uma vez, sem parsing (argumentos do bash preservam espaços e caracteres especiais), e o módulo não conhece o modo de execução. Módulos com descoberta dinâmica (STEP-004: skills e agents) usam o mesmo contrato com um laço dentro de `<mod>_items`.

### Consequências

- (+) Módulos triviais (2 a 5 linhas) e testáveis isoladamente.
- (+) `--dry-run`, `--only` e `--uninstall` ficam no `install.sh`, não nos módulos.
- (−) Nome da função depende do nome do módulo (`tmux_items`, `bash_items`, `claude_items`). O `install.sh` deve validar que a função existe antes de chamá-la.

### Status

ACCEPTED (STEP-003)

---

## ADR-007 — `settings.json` por perfil como link comum (contingência do RISK-001 não aplicada)

- **Status:** ACCEPTED
- **Data:** 2026-12-11
- **Etapa:** STEP-005

### Contexto

A ADR-003 definiu um `settings.json` por perfil. O RISK-001 previa que o Claude Code poderia gravar com escrita atômica (arquivo temporário + rename), substituindo o link por um arquivo comum. Nesse caso, a contingência seria um modo cópia com `install.sh --pull-settings`.

### Problema

Decidir entre link e cópia com base em evidência do comportamento real do Claude Code 2.1.345.

### Evidência (TEST-016, automatizado)

Ambiente isolado (HOME e `CLAUDE_CONFIG_DIR` temporários, sem credenciais, marketplace local), com `settings.json` como symlink para um arquivo fora do diretório:

| Comando | Link | Alvo |
|---|---|---|
| `claude plugin marketplace add <dir>` | preservado | recebeu `extraKnownMarketplaces` |
| `claude plugin install p1@probe-mkt --scope user` | preservado | recebeu `enabledPlugins` |
| `claude plugin disable p1@probe-mkt --scope user` | preservado | `enabledPlugins` atualizado |

As outras chaves foram mantidas e as permissões do alvo (664) também. Um `claude` falso com rename atômico faz o teste falhar, o que prova que ele detecta a quebra.

### Alternativas

1. Link comum (escolhida).
2. Modo cópia + `--pull-settings`: mais código e sincronização manual, sem necessidade comprovada.

### Decisão

`settings.json` de cada perfil é linkado como os demais itens: `claude/profiles/<nome>/settings.json` → `<perfil>/settings.json`, com `<nome>` vindo de `CLAUDE_PROFILES`. Perfil sem arquivo no repo não recebe item.

### Consequências

- Alterações feitas pelo Claude Code (plugins, marketplaces, `/config`) chegam direto ao repo e aparecem no `git diff`. Isso pode incluir **caminhos absolutos da máquina** (ex.: marketplace de diretório local). Revise o diff antes de commitar.
- O TEST-016 roda a cada execução da suíte quando o `claude` está instalado (fica como `SKIP` quando não está), então uma mudança de comportamento numa versão futura do Claude Code é detectada.
- Limitação: o `/config` interativo não foi exercitado, porque exige sessão autenticada. A evidência cobre a gravação de settings pelo CLI. A confirmação pelo `/config` fica como verificação recomendada na migração (STEP-009), junto com a P-4.
- Probabilidade do RISK-001 para `settings.json`: proposta de redução de 3 para 1 (para o `/dev-planning`). O REV-011 (ferramentas externas como `sed -i`) continua valendo.

---

## ADR-008 — Comportamento do `install.sh`: erros por item, códigos de saída e manutenção dos links

- **Status:** ACCEPTED
- **Data:** 2026-12-11
- **Etapa:** STEP-006

### Contexto

O STEP-006 orquestra os módulos (ADR-006) e recebeu recomendações das revisões anteriores: REV-010 (dry-run e permissões), REV-011 (destino que deixou de ser link), REV-013 (links órfãos) e o aviso do `settings.json` no uninstall (RVW-008).

### Decisões

1. **Erro em um item não interrompe os demais.** Cada `link_item`/`unlink_item` com erro é contado; o resumo mostra o total e o script termina com código 1. Alternativa descartada: abortar no primeiro erro, o que deixaria a instalação pela metade sem mostrar os outros problemas.
2. **Códigos de saída:** 0 sucesso; 1 houve erros (inclusive módulo que não cumpre a ADR-006 e falha do `--packages`); 2 uso inválido, com a mensagem de uso no stderr e nada alterado.
3. **Ordem:** validação de argumentos → carga dos módulos e checagem do contrato → pacotes (`--packages`) → links → limpeza de órfãos → resumo. Uma falha antes dos links não altera o HOME.
4. **Links órfãos (REV-013):** `prune_orphans` age **só** nos diretórios que recebem itens dos módulos selecionados, só no primeiro nível, e só em symlinks com alvo absoluto, dentro do repo e **inexistente**. Roda na instalação e no uninstall. Por isso `--only claude` não varre o HOME raiz.
5. **Destino divergente (REV-011):** aviso apenas quando o destino não é link **e** o conteúdo difere do repo, ignorando `*~` como o `.gitignore`. Na migração inicial com conteúdo igual não há aviso. O original vai para o backup como sempre.
6. **Dry-run e permissões (REV-010):** no `--dry-run`, falta de permissão de escrita no diretório do destino (ou no primeiro ancestral existente) é avisada e contada como erro, porque a execução real falharia.
7. **`SCRIPT_DIR` via `readlink -f`:** o script funciona chamado por um symlink (ex.: `~/bin/dotfiles`), e os links continuam apontando para o repo real (REQ-017).

### Consequências

- `lib/common.sh`, aprovada no STEP-002, ganhou três funções novas e duas linhas no resumo, sem mudar `link_item`/`unlink_item`.
- O resumo passa a ter "órfãos removidos" e, quando houver, "divergentes".

---

## ADR-009 — Bootstrap de pacotes em duas fases (pacotes/TPM antes dos links; plugins depois)

- **Status:** ACCEPTED
- **Data:** 2026-12-11
- **Etapa:** STEP-007

### Contexto

O ROADMAP previa um único `scripts/install-packages.sh` que instala os pacotes apt, clona o TPM e executa `~/.tmux/plugins/tpm/bin/install_plugins`. A ADR-008 fixou que o `install.sh` roda os pacotes **antes** dos links, para que uma falha não altere o HOME.

### Problema

O `install_plugins` do TPM descobre os plugins lendo `~/.tmux.conf` (ou `$XDG_CONFIG_HOME/tmux/tmux.conf`). Numa máquina nova, esse arquivo só existe depois dos links. Rodando antes, o TPM não instalaria nenhum plugin.

### Alternativas

1. Rodar todo o bootstrap depois dos links: contraria a ADR-008, porque uma falha do apt deixaria o HOME alterado sem as ferramentas.
2. Apontar o TPM para o `tmux.conf` do repo: o TPM não aceita caminho customizado.
3. **Duas fases no mesmo script (escolhida):** sem argumentos, apt e clone do TPM (antes dos links); `--plugins`, `install_plugins` (depois dos links).

### Decisão

`install.sh --packages` chama `scripts/install-packages.sh` antes dos links e `scripts/install-packages.sh --plugins` depois. A segunda fase só roda se o módulo tmux foi selecionado e se não houve erro nos links. Falha nos plugins: código 1, links mantidos, mensagem com o comando para repetir. No dry-run, a fase de plugins só descreve o que faria.

### Consequências

- `install.sh` (aprovado no STEP-006) ganhou a chamada da segunda fase e o código de saída passa a considerar a falha dos plugins.
- Nomes de pacote são validados (`^[a-z0-9][a-z0-9+.-]+$`), o que impede que uma linha de `packages/apt.txt` vire opção do `apt-get`.
- `python3` entrou em `packages/apt.txt` (usado pelos testes de JSON, RVW-009). O `jq` continua fora.
- O-1 (TPM ausente → erro 127 ao iniciar o tmux) fica resolvido para quem usa `--packages`. Sem `--packages`, o comportamento é o da config original.

---

## ADR-010 — Verificação consolidada: isolamento por HOME de controle e varredura de segredos por valor

- **Status:** ACCEPTED
- **Data:** 2026-12-11
- **Etapa:** STEP-008

### Contexto

O STEP-008 pede um `tests/run.sh` que prove que "nenhum teste escreve fora do HOME temporário", e uma varredura de segredos (TEST-012). Ainda não há commits: todo o repo está não rastreado.

### Decisões

1. **Isolamento.** O `run.sh` executa cada suíte com `HOME` e `TMPDIR` novos e vazios. As suítes já criam um HOME por teste (`_guard_sandbox`); se o HOME de controle ou o TMPDIR não estiverem vazios ao final, a suíte falha. Comparar snapshots do HOME real foi descartado: a sessão do Claude Code escreve em `~/.claude*` durante os testes, o que dava falsos positivos.
2. **O que é "versionado".** A varredura usa `git ls-files -co --exclude-standard`, ou seja, rastreados mais o que entraria num `git add -A`. Assim vale antes do primeiro commit e protege contra um `git add` descuidado. Só `git ls-files` não veria nada hoje.
3. **Padrões por valor (N-1).** Os padrões exigem o valor do segredo (`sk-ant-` seguido de 20 ou mais caracteres, `"accessToken": "<16+>"`, cabeçalho de chave privada, tokens GitHub e AWS). Mencionar os nomes na documentação não dispara o teste. Os testes do próprio scanner montam os valores em tempo de execução.
4. **Script de pacotes com ambiente limpo (REV-021).** O `install.sh` chama `scripts/install-packages.sh` com `env -u PACKAGES_FILE -u TPM_REPO`. As variáveis continuam como pontos de teste do script isolado. Prefixar os nomes foi descartado: mudaria a interface sem eliminar a herança.

### Consequências

- Os testes de integração do `install.sh --packages` passam a usar o `packages/apt.txt` real, com o `dpkg-query` falso considerando todos os pacotes ausentes. Não dependem do conteúdo da lista.
- O TEST-017 (container) passou a chamar o `tests/run.sh`.
- Shellcheck ausente gera SKIP no `run.sh`, não falha. Ele está em `packages/apt.txt`.

---

## ADR-011 — `--check` como modo do `install.sh` que reutiliza o contrato de módulo

- **Status:** ACCEPTED (aprovada pelo usuário em 2026-12-11, com a Emenda 2 do roadmap)
- **Data:** 2026-12-11
- **Etapa:** STEP-010 (planejada)

### Contexto

O RISK-001b (ferramentas que substituem arquivos linkados por arquivos comuns) só é detectado quando o usuário roda o `install.sh`, que já avisa sobre o destino divergente (REV-011). O usuário quer verificar o estado sem arriscar alterações.

### Problema

Como diagnosticar o estado dos 29 destinos sem alterar o HOME, sem duplicar a lista de itens dos módulos e sem criar uma segunda fonte de verdade.

### Alternativas

1. **Modo `--check` no `install.sh`, trocando o `item()` por um `check_item` (escolhida).** Os módulos continuam declarando `item <origem> <destino>` (ADR-006); nada muda neles. Uma única enumeração para instalar, desinstalar e verificar.
2. Script separado (`scripts/check.sh`) com lista própria: duplica os módulos e diverge deles.
3. Usar `--dry-run`: já existe, mas imprime ações de instalação (ruído), conta backups e não dá código de saída diferente de 0 quando há divergência; não substitui um diagnóstico.
4. Hook automático (shell, cron ou git hook) rodando o check: fora do pedido, adiciona comportamento implícito; pode ser acrescentado depois, em cima do `--check`.

### Decisão

Implementar `install.sh --check` como a alternativa 1: somente leitura, com estados nomeados, resumo e código de saída `0`/`1`/`2`. A comparação de conteúdo hoje em `warn_if_diverged` vira um helper comum usado pelos dois. Sem execução automática.

### Consequências

- (+) Uma única fonte de itens; itens novos dos módulos são verificados sem trabalho extra.
- (+) Útil em CI local (`./install.sh --check && echo ok`) e antes de commitar.
- (−) Refatoração pequena em `lib/common.sh` (helper de comparação), coberta pelos testes do `warn_if_diverged`.
- (−) Continua sendo detecção sob demanda, não contínua (hook automático fica como evolução).

---

## ADR-012 — `linux-config` é a fonte única; o plugin `dev-workflow` é artefato gerado

- **Status:** ACCEPTED (Emenda 5, autorizada pelo usuário em 2026-12-14)
- **Contexto:** Skills em três lugares, já divergentes (D3).
- **Alternativas:** Manter cópias manuais; fazer do plugin a fonte.
- **Decisão:** `scripts/build-plugin.sh` monta `dist/dev-workflow` a partir de `claude/` e `plugin/`, sem transformar conteúdo (`${CLAUDE_SKILL_DIR}/../shared` vale nos dois canais).
- **Consequências:** Uma edição só. A pasta `~/claude-dev-workflow-plugin` passa a ser obsoleta (não removida). Publicar o plugin continua manual.

---

## ADR-013 — Núcleo comum injetado por script, com resumo do estado

- **Status:** ACCEPTED (Emenda 5, autorizada pelo usuário em 2026-12-14)
- **Contexto:** Cinco referências por caminho relativo nunca lidas (D1) e artefatos grandes relidos (D5).
- **Alternativas:** Instrução "leia o arquivo"; copiar o núcleo em cada skill.
- **Decisão:** `` !`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py` `` imprime `core.md` + estado; `allowed-tools` libera só esse comando.
- **Consequências:** Carregamento garantido sem chamada extra. Depende de python3 e de execução de shell em skills (se desabilitada, a skill não carrega).

---

## ADR-014 — `dev-review` em `context: fork`

- **Status:** ACCEPTED (Emenda 5, autorizada pelo usuário em 2026-12-14)
- **Contexto:** Revisor herdava o raciocínio do implementador e o contexto acumulado (D2).
- **Alternativas:** Pedir `/clear` manual; delegar a um agente.
- **Decisão:** Frontmatter `context: fork` e `background: false`; a revisão parte do diff, do roadmap e do STATUS.
- **Consequências:** Independência real e contexto menor. O fork relê arquivos e não pergunta ao usuário: dúvida vira `BLOCKED`.

---

## ADR-015 — Aprendizado em duas camadas, com métricas vindas dos transcripts

- **Status:** ACCEPTED (Emenda 5, autorizada pelo usuário em 2026-12-14)
- **Contexto:** Não havia evolução medida (D8).
- **Alternativas:** Autoedição das skills; telemetria escrita pelo modelo.
- **Decisão:** Lição de projeto em `LESSONS.md` (≤ 40 linhas); mudança de skill só via `/dev-retro`, com aprovação, testes e ADR. Números vêm de `metrics.py`, que só conta.
- **Consequências:** Custo de tokens quase nulo. Os transcripts expiram, então snapshots precisam ser salvos. O formato do transcript não é contrato público e pode mudar.

## ADR-016 — Reduzir o contexto antes de reduzir texto

- **Status:** ACCEPTED (Emenda 6, aprovada em 2026-12-16)
- **Contexto:** A leitura de cache domina o volume de tokens e 90% dela vem de contextos acima de 100 mil. A Emenda 5 encurtou instruções, o que pouco afeta sessões longas.
- **Alternativas:** Encurtar mais as skills (ganho pequeno); mais subagentes (contexto frio, sem evidência de ganho); trocar de modelo (muda custo, não volume).
- **Decisão:** Medir tudo, eliminar a duplicata do plugin, limitar o contexto e só então tratar a saída pela origem medida.
- **Consequências:** Compactação mais frequente (RISK-012).

## ADR-017 — Auditar testes por cobertura por teste e mutação, sem ferramenta nova

- **Status:** ACCEPTED (Emenda 9, aprovada em 2026-12-18)
- **Contexto:** 126 `run_test` sem como saber quais são inúteis ou duplicados. Nome, TEST-ID e leitura não bastam; cobertura de linhas sozinha também não (mesma linha, comportamento diferente).
- **Alternativas:** Instalar `kcov` e `mutmut` (dependência nova; `mutmut` nem serve para bash); revisão manual teste a teste (cara, sem prova); só cobertura (falsos duplicados).
- **Decisão:** Inventário estático + cobertura por teste via `xtrace` + mutação por `sed` em cópia + revisão humana. Remoção só com os três sinais e aprovação do usuário; testes de segurança protegidos.
- **Consequências:** Sem dependência nova e reutilizável em outro repo bash. Mutantes equivalentes exigem triagem; Python tem cobertura parcial (S-7). Um gancho opcional em `tests/helpers.sh` (`AUDIT_TRACE_DIR`, `AUDIT_ONLY`).

## ADR-018 — `settings.json` e hooks únicos; perfil escolhido por nome

- **Status:** ACCEPTED (Emenda 8, pedido do usuário em 2026-12-18); supersede a parte de settings da ADR-003
- **Contexto:** Os `settings.json` por perfil divergiam pouco e não havia como impor regras de processo (git destrutivo, segredos, registro da etapa) fora do texto das skills.
- **Alternativas:** Manter settings por perfil e copiar os hooks; só instruções em texto (não bloqueiam nada).
- **Decisão:** Um `claude/settings.json` e `claude/hooks/*.sh` compartilhados, com `permissions` allow/deny; `--only claude` sem nome instala em `~/.claude`, e perfis extras só com nome explícito.
- **Consequências:** Hooks bloqueiam ferramentas e dependem de `jq` (falham abertos sem ele); falso positivo trava o fluxo (RISK-021); HOME sem os links dos hooks gera erro de hook (RISK-022). Auditoria do `security-auditor`: executada na RVW-032 (SEC-001/002 reclassificadas MEDIUM; ver REV-070/071).
- **Limite do `guard-git` (REV-070):** barreira parcial por tokenização; não vê `bash -c`, `$(...)` dentro de aspas duplas nem alias do gitconfig. A segunda camada é `permissions.deny` (REV-074): `git push*--force*`, `git push* -f*`, `git reset --hard*`, `git clean*-f*`, `git branch -D*`; casa só o texto literal do comando e não foi exercitada no Claude Code real. `allow` de `git branch` restrito a `--list`, `--show-current` e `-v`.
- **Permissões (REV-071):** `ask` para Edit/Write de `settings*.json`, `hooks/` (HOME e repo) e `.git/hooks`; `grep:*` removido do `allow` (usar a ferramenta Grep); `deny` de `git diff|log|show` com `--output` e `git diff --no-index`. O `allow` de PHP (`phpunit`, `phpstan`, `artisan test`, `composer validate`, `pint` do hook) executa código do repositório aberto: vale só para repositório confiável. Não executado no Claude Code real.
- **Perfil `terminal` e override (REV-073):** `settings.json` e hooks são únicos; `~/.claude-terminal` (alias `claude-alt`) só os recebe com `./install.sh --only claude terminal` (`--check` e `--uninstall` também pedem o nome). As diferenças antigas entre perfis (`language`, `autoCompactEnabled`, marketplaces) passaram a valer para todos; ajuste por perfil vai em `settings.local.json` do próprio diretório (não versionado; precedência não verificada no Claude Code real). `metrics.py` lê `.claude` e `.claude-terminal` fixos.
- **Hooks (REV-072/067):** `timeout` 5 s nos guards e 30 s no `post-edit-check` (pint); `guard-secrets` resolve symlink, cobre `.npmrc`/`.netrc`/`*.env`, NotebookEdit e avisa quando falta `jq`; `stop-check` cobra o registro uma vez por sessão.

## ADR-020 — Auditoria em escala por funil e skill como casca da ferramenta

- **Status:** PROPOSED (Emenda 11, aguarda aprovação do usuário)
- **Contexto:** Projeto com 4000+ testes; mutação por teste é inviável e tabela de 4000 linhas não é revisável. A skill sem ferramenta confiável seria só instrução.
- **Alternativas:** Mutar todos os testes (tempo inviável); amostragem aleatória (perde duplicatas); skill primeiro (auditoria ad hoc, sem evidência).
- **Decisão:** Funil inventário → cobertura (uma rodada) → candidatos → mutação só neles; relatório individual só para candidatos; skill `dev-test-audit` depois da ferramenta, sem poder de remover.
- **Consequências:** Teste não candidato não é mutado (declarado no relatório, RISK-026); a skill depende de `tests/audit/` e do gerador do plugin.
