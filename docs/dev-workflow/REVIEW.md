# REVIEW — linux-config

## STEP-001 — Estrutura base e `.gitignore`

- **Status da etapa:** APPROVED
- **Revisão:** RVW-001 — CHANGES_REQUESTED; RVW-002 — APPROVED
- **Requisitos:** REQ-001 (parcial — estrutura nasce nos próximos steps), REQ-014

### Alterações

- `.gitignore` (novo): ignora `*~`, `*.local`, `.credentials.json`, `.claude.json*`, `history.jsonl`, `**/synced/`, `**/.trash/`, `.dotfiles-backup/`.
- `docs/dev-workflow/ROADMAP.md`: status `PENDING_APPROVAL` → `APPROVED` após aprovação explícita do usuário.

### Testes executados (ambiente: local, git 2.43.0)

**Critério de aceitação — `git check-ignore`**

- Comando: `git check-ignore -q <caminho>` para cada caminho abaixo.
- Devem ser ignorados — todos PASS: `claude/.credentials.json`, `.credentials.json`, `claude/.claude.json`, `claude/.claude.json.backup`, `history.jsonl`, `x~`, `bash/devenv~`, `claude/skills/synced/a`, `claude/skills/.trash/a`, `.dotfiles-backup/a`, `devenv.local`.
- Não devem ser ignorados — todos PASS: `tmux/tmux.conf`, `bash/bashrc`, `bash/devenv`, `claude/skills/dev-code/SKILL.md`, `claude/agents/security-auditor.md`, `claude/profiles/default/settings.json`, `claude/CLAUDE.md`, `install.sh`.

**TEST-012 (parcial — conteúdo atual)**

- `git add -n .` → somente `.gitignore` e `docs/dev-workflow/*.md`.
- Varredura com padrões genéricos (`sk-ant-|"accessToken"|PRIVATE KEY`) → 1 ocorrência em `ROADMAP.md:328`, que é a descrição do próprio teste (falso positivo).
- Varredura com padrões de valor real (`sk-ant-[A-Za-z0-9_-]{20,}`, `"accessToken" *: *"[^"]+"`, `-----BEGIN [A-Z ]*PRIVATE KEY-----`) → nenhuma ocorrência. PASS.

### Critérios de aceitação

| Critério | Resultado |
|---|---|
| `git check-ignore` confirma que `claude/.credentials.json`, `x~` e `claude/skills/synced/a` são ignorados | PASS |

### Pontos de atenção para o revisor

- Diretórios da estrutura não foram criados (git não versiona diretório vazio; protocolo proíbe documentos vazios). Eles surgem nos STEP-002+.
- O padrão `*.local` ignora qualquer arquivo com essa extensão em todo o repo — intencional para overrides por máquina, mas impede versionar um arquivo legítimo `*.local` no futuro.
- Os padrões do `.gitignore` são defesa em profundidade: a proteção principal (ADR-002) é só copiar para o repo os itens autorais.
- N-1: ajustar a varredura de segredos do STEP-008 para padrões de valor real.

### Riscos

- RISK-003 (segredo commitado): mitigado parcialmente; a cobertura completa depende do TEST-012 automatizado no STEP-008.

---

### RVW-001 — Parecer da revisão (2026-12-11)

**Escopo:** `.gitignore` (novo) e mudança de status no `ROADMAP.md`. Requisitos REQ-001 (parcial) e REQ-014. Sem código executável, sem dependências.

**Limitação de independência:** a revisão foi feita na mesma sessão de agente que implementou a etapa. Os testes foram refeitos do zero, com arquivos reais numa cópia descartável do repositório, e não reaproveitam as evidências da implementação. Nenhum agente especializado foi acionado (`security-auditor` disponível, mas o escopo é um único arquivo de configuração).

#### Testes executados pelo revisor

1. `git check-ignore -v` nos 7 caminhos do critério → todos ignorados pela regra esperada (linhas 2, 5, 8, 9, 13, 14, 17). PASS.
2. Cópia do repo em diretório temporário + criação de **arquivos reais** simulando o pior caso (cópia ingênua de um perfil inteiro do Claude para `claude/` e `claude/profiles/default/`), depois `git add -n .`:
   - Ignorados corretamente: `.credentials.json`, `.claude.json`, `history.jsonl`, `skills/synced/**`, `skills/.trash/**`, `*~`, `*.local`, `.dotfiles-backup/**`, `backups/.claude.json.backup.*`. PASS.
   - **Entrariam no commit:** `sessions/*.key`, `sessions/*.json`, `settings.local.json`, `projects/*/memory/*.md`, `stats-cache.json`, `policy-limits.json`, `remote-settings.json`, `.env`. → ver REV-001.
   - Cópia temporária removida após o teste.
3. `.gitignore` termina com quebra de linha; sem regras duplicadas ou conflitantes.

#### Verificação de requisitos

| Requisito | Evidência | Resultado |
|---|---|---|
| Critério de aceitação do STEP-001 | Teste 1 | PASS |
| REQ-014 — nenhum segredo **ou estado de sessão** entra no repo (`.gitignore` + teste) | Teste 2: chaves de sessão e `settings.local.json` não seriam bloqueados | FAIL parcial |
| REQ-001 | Estrutura será criada nos próximos steps (justificado: git não versiona diretório vazio) | NOT_APPLICABLE nesta etapa |

#### Apontamentos

**REV-001 — `.gitignore` não cobre estado de sessão e configuração local do Claude**

- Categoria: SECURITY
- Severidade: MEDIUM
- Local: `.gitignore` (bloco "Credenciais e estado do Claude Code")
- Descrição: o arquivo cobre só os padrões listados na descrição do STEP-001, mas o REQ-014 exige que estado de sessão nunca entre no repo, e a seção 4 do ROADMAP lista como fora de escopo `sessions/`, `session-env/`, `projects/`, `file-history/`, `stats-cache.json`, `policy-limits*`, `remote-settings*`. Nenhum desses está no `.gitignore`. `settings.local.json` (onde o Claude Code guarda permissões e `env` locais, que podem conter tokens) também não.
- Evidência: teste 2. `git add -n .` incluiria `claude/sessions/1.abc.key` e `claude/settings.local.json`.
- Impacto: a proteção passa a depender só da cópia seletiva (ADR-002). Um `cp -r` mais amplo nos STEP-004/005 — que copiam a partir desses perfis — colocaria chaves de sessão no histórico git. Como o histórico é permanente, a correção depois exige reescrita e rotação (RISK-003).
- Recomendação: adicionar regras restritas à pasta `claude/` para não afetar outros módulos, por exemplo:
  ```gitignore
  claude/**/sessions/
  claude/**/session-env/
  claude/**/projects/
  claude/**/file-history/
  claude/**/backups/
  claude/**/cache/
  claude/**/telemetry/
  claude/**/plugins/marketplaces/
  claude/**/settings.local.json
  claude/**/stats-cache.json
  claude/**/policy-limits*
  claude/**/remote-settings*
  *.key
  .env
  ```
  Depois, repetir o teste 2: `git add -n .` deve listar apenas `settings.json`, `skills/dev-code/SKILL.md`, `bash/devenv` e docs.

**REV-002 — Critério de aceitação mais fraco que o requisito**

- Categoria: TEST
- Severidade: LOW
- Local: `ROADMAP.md`, STEP-001, critérios de aceitação
- Descrição: o critério só verifica 3 caminhos ignorados e não confere se arquivos legítimos continuam rastreáveis nem se o estado de sessão é bloqueado. A implementação passou no critério mesmo com a lacuna do REV-001.
- Recomendação: na correção, registrar o teste 2 (cópia com arquivos reais + `git add -n`) como evidência; no STEP-008, automatizar esse cenário dentro do TEST-012.

**REV-003 — Validação com caminhos inexistentes**

- Categoria: TEST
- Severidade: INFO
- Descrição: a evidência da implementação usou `git check-ignore` em caminhos inexistentes. Funcionou aqui, mas regras de diretório (`dir/`) só casam caminhos inexistentes quando há um filho no caminho. O revisor confirmou com arquivos reais; preferir isso nos testes automatizados.

#### Segurança e performance

- Segurança: único achado é o REV-001. Nenhum segredo está rastreado hoje (`git add -n .` no repositório real mostra só `.gitignore` e docs; varredura com padrões de valor real sem ocorrências).
- Performance: não aplicável (arquivo de configuração do git).

#### Riscos residuais

- RISK-003 continua MEDIUM até o REV-001 ser corrigido e o TEST-012 ser automatizado (STEP-008).

#### Parecer final

**CHANGES_REQUESTED.** O critério de aceitação foi atendido, mas o REQ-014, ligado a esta etapa, não está coberto para estado de sessão e `settings.local.json`. A correção é pequena e deve ser feita antes do STEP-004, que copia arquivos dos perfis do Claude. Depois dela, é preciso uma nova revisão (RVW-002).

---

### Correção do RVW-001 (2026-12-11)

**Apontamentos tratados:** REV-001 (MEDIUM), REV-002 (LOW), REV-003 (INFO).

#### Alterações

- `.gitignore` reescrito com **lista de permissão** em `claude/` (ADR-005), em vez de só ampliar a lista de bloqueio: na raiz de `claude/` só entram `agents/`, `skills/`, `CLAUDE.md` e `profiles/`; em cada `claude/profiles/*/`, só `settings.json`.
- Bloqueios globais adicionados: `settings.local.json`, `*.key`, `.env`.
- `DECISIONS.md`: ADR-005.
- Diferença em relação à recomendação do REV-001: a lista de bloqueio sugerida não cobria itens que existem nos perfis reais (`ide/`, `state/`, `spares/`, `downloads/`, `shell-snapshots/`, `plugins/` inteiro, `*.signature.json`, `*.stamp.json`, `.last-*`). A lista de permissão cobre esses e os futuros.

#### Testes (ambiente local, git 2.43.0; tratam REV-002 e REV-003)

1. **Espelho dos perfis reais com arquivos reais:** cópia do repo em diretório temporário; a árvore completa de `~/.claude-terminal` foi recriada em `claude/` e a de `~/.claude` em `claude/profiles/default/`, **só com nomes** (arquivos vazios, nenhum conteúdo copiado): 3476 arquivos. `git add -n .` listou como rastreáveis só:
   - `claude/agents/*.md` (3), `claude/skills/dev-*/SKILL.md` (7), `claude/skills/shared/references/*.md` (5)
   - `claude/profiles/default/settings.json`, `claude/CLAUDE.md`
   - casos legítimos de borda: `claude/skills/demo/{cache,state,sessions,projects}/*.md`, `bash/devenv`, `tmux/tmux.conf`, `install.sh`

   Nenhum arquivo de estado, sessão, credencial, `synced/` ou `.trash/`. PASS.
2. **`git check-ignore -v` com arquivos reais:** `claude/.credentials.json`, `claude/sessions`, `claude/projects`, `claude/history.jsonl`, `claude/plugins`, `claude/policy-limits.json.signature.json`, `claude/stats-cache.json` (regra `/claude/*`); `claude/profiles/default/{settings.local.json,sessions,CLAUDE.md}` (regra `/claude/profiles/*/*`); `claude/skills/synced`; `settings.local.json` e `x.key` dentro de skill; `.env`; `bash/devenv.local`; `bash/devenv~`; `.dotfiles-backup/1/x`: todos ignorados. PASS.
3. **Critério de aceitação original** (`claude/.credentials.json`, `x~`, `claude/skills/synced/a`): coberto pelos testes 1 e 2. PASS.
4. **Varredura de segredos** no repo real, com padrões de valor real: nenhuma ocorrência. `git add -n .` no repo real: só `.gitignore` e `docs/dev-workflow/*.md`. PASS.
5. Cópias temporárias removidas.

#### Pontos de atenção para o RVW-002

- `claude/profiles/default/CLAUDE.md` é ignorado de propósito: o `CLAUDE.md` é compartilhado (`claude/CLAUDE.md`, ADR-003).
- Arquivo autoral novo na raiz de `claude/` precisa de exceção `!` (consequência da ADR-005).

---

### RVW-002 — Parecer da nova revisão (2026-12-11)

**Escopo:** `.gitignore` corrigido, ADR-005, e o tratamento de REV-001, REV-002 e REV-003.

**Limitação de independência:** mesma sessão de agente da implementação (igual ao RVW-001). Para reduzir o viés, os testes abaixo **não repetem** os da correção: cobrem o perfil `terminal`, os caminhos futuros do ROADMAP e efeitos colaterais da lista de permissão. Agentes especializados não foram acionados.

#### Testes executados pelo revisor (cópia descartável do repo, arquivos reais; removida ao final)

1. **Compatibilidade com o ROADMAP (seção 9):** criados os 19 caminhos previstos para os STEP-002 a STEP-009 (`install.sh`, `lib/common.sh`, `modules/*.sh`, `scripts/install-packages.sh`, `packages/apt.txt`, `tmux/tmux.conf`, `bash/{bashrc,devenv}`, `claude/CLAUDE.md`, `claude/agents/*.md`, `claude/skills/**`, `claude/profiles/{default,terminal}/settings.json`, `tests/*.sh`, `README.md`). `git check-ignore`: nenhum ignorado. PASS. (`git add -n` listou 18 porque `README.md` já está commitado.)
2. **Efeitos colaterais:**
   - `claude/README.md`, `claude/.hidden` → ignorados (`/claude/*`). Esperado pela ADR-005; ver REV-004.
   - `claude/profiles/terminal/skills/x/SKILL.md` → ignorado (`/claude/profiles/*/*`). Correto: skills são compartilhadas (ADR-003).
   - `claude/profiles/terminal/settings.local.json` → ignorado. PASS.
   - `claude/agents/security-auditor.md~` → ignorado (`*~`). PASS.
   - `claude/skills/dev-code/references/notes.md` → rastreável. PASS.
   - `docs/notes.local` → ignorado (`*.local`, regra original do STEP-001, já apontada antes).
3. **Regras originais do STEP-001 preservadas:** as 8 regras planejadas estão presentes. PASS.
4. **Repo real:** `git status` mostra só `.gitignore` e `docs/` não rastreados; nenhum arquivo fora do escopo foi alterado.

#### Situação dos apontamentos anteriores

| Apontamento | Situação | Evidência |
|---|---|---|
| REV-001 (MEDIUM) | RESOLVED | Correção, teste 1 (espelho de 3476 arquivos reais) e RVW-002, teste 2 |
| REV-002 (LOW) | RESOLVED | Evidência com arquivos reais registrada; automação fica no TEST-012 (STEP-008) |
| REV-003 (INFO) | RESOLVED | Testes passaram a usar arquivos reais |

#### Novos apontamentos

**REV-004 — Arquivo autoral novo na raiz de `claude/` é ignorado sem aviso**

- Categoria: OPERATIONAL
- Severidade: INFO
- Evidência: teste 2 (`claude/README.md` ignorado por `/claude/*`).
- Impacto: baixo. É a consequência aceita da ADR-005, mas pode confundir no futuro.
- Recomendação: documentar no README (STEP-009) como adicionar uma exceção `!`. Avaliar no STEP-008 um teste que falhe se existir arquivo não-estado ignorado em `claude/`.

#### Verificação de requisitos

| Requisito | Resultado |
|---|---|
| Critério de aceitação do STEP-001 | PASS |
| REQ-014 (parte do `.gitignore`) | PASS. A parte do teste automatizado fica no STEP-008 (TEST-012) |
| REQ-001 | NOT_APPLICABLE nesta etapa (estrutura criada nos próximos steps) |

#### Segurança e performance

- Segurança: a lista de permissão falha de forma segura; nenhum segredo rastreável; credenciais bloqueadas no repo inteiro.
- Performance: não aplicável.

#### Riscos residuais

- RISK-003 cai de MEDIUM para LOW na parte de `.gitignore`. Continua aberto até o TEST-012 automatizado (STEP-008), porque `git add -f` ainda pode forçar a entrada de um arquivo.

#### Parecer final

**APPROVED.** REV-001 a REV-003 foram resolvidos com evidência; REV-004 é informativo e está encaminhado para os STEP-008 e STEP-009.

---

## STEP-002 — Biblioteca `lib/common.sh`

- **Status da etapa:** APPROVED
- **Revisão:** RVW-003 — CHANGES_REQUESTED; RVW-004 — APPROVED (com recomendação REV-009); RVW-005 — APPROVED
- **Requisitos:** REQ-002, REQ-003, REQ-004, REQ-005, REQ-012, REQ-016, REQ-017

### Alterações

**`lib/common.sh` (novo, 214 linhas)**, carregado com `source`:

- Configuração: `REPO_DIR` (padrão: pai de `lib/`, normalizado com `cd -P`, mesmo quando informado por quem carrega), `DRY_RUN` (0/1), `BACKUP_DIR` (padrão `~/.dotfiles-backup/<AAAAMMDD-HHMMSS>-<pid>`; o pid evita colisão entre duas execuções no mesmo segundo). Recusa `HOME` vazio, relativo ou inexistente.
- `link_item <origem> <destino>`:
  - já é link para a origem → `ok`, nada muda (REQ-004);
  - qualquer outra coisa no destino (arquivo, diretório, link alheio, link quebrado ou link do repo para outra origem) → **movido** para `BACKUP_DIR/<caminho relativo ao HOME>`; se esse caminho já existir no backup, recebe sufixo `.1`, `.2`… em vez de sobrescrever (REQ-003, REQ-016);
  - valida a entrada antes de alterar qualquer coisa: origem absoluta, existente e dentro do repo; destino absoluto, dentro do HOME e diferente dele; **diretório pai do destino não pode resolver para dentro do repo** (impede gravar links no próprio repositório se algum diretório inteiro já estiver linkado).
- `unlink_item <destino>`: remove só symlinks com alvo absoluto dentro de `REPO_DIR` (REQ-012); preserva links alheios e arquivos comuns com aviso.
- `_run`: em dry-run imprime `[dry-run] <comando>` em vez de executar (REQ-005).
- `print_summary`: contadores (criados, já corretos, backups, removidos, preservados, erros) e local dos backups.
- Logs só com caminhos, nunca com conteúdo de arquivos. Avisos e erros vão para stderr.

**`tests/test_common.sh` (novo, 284 linhas)**: 13 testes. Cada um roda em subshell próprio com `HOME` temporário (`mktemp -d`, respeita `TMPDIR`) e um repositório falso num caminho com espaço; o sandbox é apagado ao final. Há uma trava que aborta se o `HOME` real estiver em uso.

### Testes executados (local, bash 5.2.21, shellcheck 0.9.0)

| Comando | Resultado |
|---|---|
| `TMPDIR=<scratch> ./tests/test_common.sh` | 13 PASS, 0 FAIL, exit 0 |
| `shellcheck -x lib/common.sh tests/test_common.sh` | sem avisos |
| `ls -A ~` antes/depois (md5) e `~/.dotfiles-backup` | HOME real inalterado; nenhum backup real criado |

Cobertura por teste do ROADMAP:

| Teste | Caso | Resultado |
|---|---|---|
| TEST-001 | Arquivo e diretório em HOME vazio, destino aninhado (`~/.claude/skills/demo`) | PASS |
| TEST-002 | Conflito com arquivo, diretório com conteúdo e link alheio → backup com conteúdo intacto e caminho relativo preservado; repo inalterado | PASS |
| TEST-003 | Segunda execução em novo processo: 0 links, 0 backups, árvore idêntica (snapshot com tipo, alvo e sha256) | PASS |
| TEST-004 | Dry-run: árvore idêntica; saída lista `mv` e `ln -s`; resumo indica dry-run | PASS |
| TEST-005 | `--only` | NOT_APPLICABLE: depende do `install.sh` (STEP-006) |
| TEST-006 | Unlink remove o link do repo; preserva link alheio, arquivo comum e destino inexistente; origem no repo intacta. Variante em dry-run não remove | PASS |
| TEST-013 | Repo em caminho com espaço, acessado via symlink; `REPO_DIR` detectado e físico; também quando informado relativo ou via symlink | PASS |
| extra | Validação de entrada (7 casos), pai dentro do repo, backup sem sobrescrita, link do repo com alvo diferente, HOME inválido | PASS |

**Testes de mutação** (cópia descartável, 11 sabotagens na biblioteca): todas detectadas, entre elas idempotência removida, backup trocado por `rm -rf`, dry-run ignorado, unlink de qualquer link, backup sobrescrevendo, guarda do pai removida, `REPO_DIR` sem normalizar, origem e destino sem validação, backup sem caminho relativo e HOME inválido aceito.

### Problema encontrado e corrigido durante a etapa

A primeira versão do `run_test` executava o teste dentro de `if out="$(...)"`. Nesse contexto o bash ignora o `set -e`, então asserções que falhavam no meio do teste não o interrompiam, e 2 mutações passaram despercebidas. Correção: `fail` passou a usar `exit 1` (cada teste roda em subshell próprio) e o `run_test` captura o código de saída fora de `if`. Depois disso, as 11 mutações foram detectadas.

### Pontos de atenção para o revisor

- `unlink_item` só reconhece links com alvo **absoluto** dentro do repo. Links relativos criados à mão para o repo são preservados (escolha conservadora).
- Em dry-run, `mkdir -p` aparece na saída mesmo quando o diretório já existe (é só ruído; nada é alterado).
- `link_item` retorna 1 em entrada inválida e conta o erro. Abortar ou continuar fica a cargo do `install.sh` (STEP-006), que roda com `set -e`.
- Restrição nova e implícita: todo destino precisa estar dentro de `$HOME`. Os módulos previstos no ROADMAP respeitam isso.
- `tests/test_common.sh` adianta parte do STEP-008. O `tests/run.sh` virá naquela etapa.

### Riscos

- RISK-002 (perda de configuração): mitigado pelo backup obrigatório, pela recusa de sobrescrever backup, pelas validações e pelos testes de mutação. Resta validar a migração real no STEP-009.

---

### RVW-003 — Parecer da revisão do STEP-002 (2026-12-11)

**Escopo:** `lib/common.sh` e `tests/test_common.sh` (novos). REQ-002, 003, 004, 005, 012, 016, 017; TEST-001 a 006 e TEST-013.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão não se apoiou na suíte existente: rodou 8 sondagens novas, cada uma em `bash` limpo, com HOME e repositório descartáveis, focadas em caminhos de erro e entradas não cobertas. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Comando / sondagem | Resultado |
|---|---|
| `./tests/test_common.sh` | 13 PASS, 0 FAIL |
| `shellcheck -x lib/common.sh tests/test_common.sh`; `bash -n` | sem avisos |
| P1: destino `$HOME/../fora/arq` | **aceito**: arquivo fora do HOME movido para backup e trocado por link → REV-006 |
| P2: origem `$REPO_DIR/../fora.txt` | **aceito**: link para fora do repo → REV-006 |
| P3: `HOME` com barra final | todos os destinos recusados (falha segura) → REV-008 |
| P4: `mv` do backup falha (pai sem escrita) e `link_item` é chamado com `\|\|` | **link criado dentro do diretório do usuário**; log `[ok] link`; `linked=1 backups=1 erros=0` → REV-005 |
| P5: origem com barra final (`claude/skills/*/`) e depois sem barra | 2ª execução: `ok=0`, `backups=1`, `linked=2`; `$REPO_DIR/` aceito como origem → REV-007 |
| P6: destino é link quebrado para o repo | backup do link quebrado e novo link. Correto |
| P7: nome com espaço e hífen inicial (`-n x`) | link e unlink corretos (`--` respeitado) |
| P8: `source` duplo | guarda de carga preserva contadores e `BACKUP_DIR`. Correto |

#### Apontamentos

**REV-005 — Falha de comando ignorada: link criado dentro do diretório do usuário e sucesso falso no resumo**

- Categoria: CORRECTNESS / DATA
- Severidade: MEDIUM
- Local: `lib/common.sh`, `link_item`, linhas 159–167
- Descrição: `link_item` não verifica o resultado de `mkdir`, `mv` e `ln`; depende do `set -e` de quem chama. Mas o bash desliga o `set -e` dentro de qualquer função chamada em `if`, `&&` ou `||`, e `link_item … || …` é justamente o padrão esperado para o `install.sh` continuar após erros (o próprio REVIEW do STEP-002 delega essa decisão ao STEP-006). Se o `mv` falha, o destino continua sendo um diretório real, e `ln -s origem destino` cria o link **dentro** dele.
- Evidência: sondagem P4. `~/.cfg/dir-alvo/` ficou com o arquivo original e um link `demo -> repo/claude/skills/demo`; a saída mostrou `[ok] link` e o resumo registraria 1 link criado, 1 backup e 0 erros.
- Impacto: estado inconsistente no HOME (lixo dentro de diretórios do usuário, e o destino nunca vira link) e relatório que declara um sucesso que não aconteceu. Ocorre com permissões restritas (ex.: `~/.composer` pertence ao root nesta máquina), disco cheio ou backup em outro sistema de arquivos.
- Recomendação:
  1. Verificar cada `_run` crítico: `_run mv -- … || { log_error "…"; COUNT_ERRORS=$((COUNT_ERRORS + 1)); return 1; }` (o mesmo vale para `mkdir` e `ln`). Só incrementar `COUNT_BACKED_UP`/`COUNT_LINKED` após sucesso.
  2. Usar `ln -s -T` (GNU, sem diretório-alvo) para que o `ln` nunca grave dentro de um diretório existente.
  3. Teste de regressão: pai sem permissão de escrita, chamada via `link_item … || true`; esperado `COUNT_ERRORS=1`, `COUNT_LINKED=0`, diretório do usuário intacto e sem link dentro dele. Mesma verificação para `unlink_item` (`rm` falhando).

**REV-006 — `..` contorna as validações de "dentro do HOME" e "dentro do repo"**

- Categoria: SECURITY / VALIDATION
- Severidade: LOW
- Local: `lib/common.sh`, `_validate_dest` (linhas 102–109) e `link_item` (linha 132)
- Descrição: as checagens comparam prefixos de texto sem normalizar o caminho, então `$HOME/../x` e `$REPO_DIR/../x` passam.
- Evidência: P1 (arquivo fora do HOME foi movido e substituído) e P2.
- Impacto: baixo, porque as entradas vêm de módulos do próprio repositório. Mas a garantia anunciada ("destino dentro do HOME") não vale, e um erro em um módulo futuro alteraria arquivos fora do HOME.
- Recomendação: normalizar origem e destino lexicamente antes das checagens (`realpath -m -s --`, que resolve `.`/`..` e barras finais sem seguir symlinks) e usar o valor normalizado no restante da função. Testes: P1 e P2 devem ser recusados com `COUNT_ERRORS` incrementado.

**REV-007 — Barra final na origem quebra a idempotência entre execuções**

- Categoria: CORRECTNESS
- Severidade: LOW
- Local: `lib/common.sh`, `link_item` (comparação da linha 149)
- Descrição: `readlink` devolve o alvo exatamente como foi gravado. `…/demo/` e `…/demo` são o mesmo diretório, mas a comparação textual os trata como diferentes. O STEP-004 planeja descobrir skills com o glob `claude/skills/*/`, que produz barra final. `$REPO_DIR/` também passa na checagem `src != REPO_DIR`.
- Evidência: P5. Execução com barra e depois sem barra gerou 1 backup desnecessário e 2 links; `$REPO_DIR/` foi aceito.
- Recomendação: resolvida pela mesma normalização do REV-006 (remove a barra final). Teste: com e sem barra, a 2ª execução deve dar `ok=1`, `backups=0`; `$REPO_DIR/` deve ser recusado.

**REV-008 — `HOME` com barra final recusa todos os destinos**

- Categoria: ROBUSTNESS
- Severidade: INFO
- Evidência: P3. Falha de forma segura (nada é alterado), mas a mensagem confunde.
- Recomendação: normalizar `HOME` na carga (remover a barra final, exceto se for `/`).

#### Verificação de requisitos

| Requisito | Evidência | Resultado |
|---|---|---|
| REQ-002 links do HOME para o repo | TEST-001; P6; P7 | PASS |
| REQ-003 backup preservando caminho | TEST-002 | PASS, mas a contagem de backup fica errada quando o `mv` falha (REV-005) |
| REQ-004 idempotência | TEST-003 | PASS para entradas iguais; FAIL parcial para origem com/sem barra (REV-007) |
| REQ-005 dry-run | TEST-004, TEST-006b | PASS |
| REQ-012 unlink seletivo | TEST-006; P7 | PASS |
| REQ-016 nunca apagar dados | TEST-002; P4 (nada apagado) | PASS, mas a falha deixa o HOME inconsistente (REV-005) |
| REQ-017 repo em qualquer caminho | TEST-013, TEST-013b | PASS |
| TEST-005 | depende do STEP-006 | NOT_APPLICABLE, justificado |

#### Arquitetura

Coesa e com baixo acoplamento: primitivas pequenas, sem dependências além de coreutils (REQ-013), API clara e documentada no cabeçalho. Nada de abstração prematura. A guarda "pai dentro do repo" é uma boa decisão defensiva. Ponto fraco: tratamento de erro implícito, coberto pelo REV-005.

#### Qualidade dos testes

Bom isolamento (HOME e repo descartáveis, trava contra o HOME real, limpeza via trap) e asserções significativas (snapshot com tipo, alvo e sha256). Os testes de mutação dão evidência real de sensibilidade. Lacuna: nenhum teste exercita falha de comando do sistema nem chamada com `set -e` desligado. Por isso o REV-005 escapou.

#### Segurança e performance

- Segurança: logs só com caminhos; `--` em todos os comandos; sem `eval`. Achado: REV-006 (LOW).
- Performance: não aplicável (operações O(n) sobre poucas dezenas de itens).

#### Riscos residuais

- RISK-002 (perda/corrupção de configuração) continua MEDIUM até a correção do REV-005.

#### Parecer final

**CHANGES_REQUESTED.** A base é sólida e os critérios de aceitação passam. Mas o REV-005 (MEDIUM) faz a biblioteca relatar sucesso e deixar o HOME inconsistente justamente no padrão de chamada previsto para o STEP-006, então precisa ser corrigido antes de construir o `install.sh` em cima dela. REV-006 e REV-007 (LOW) devem ser corrigidos na mesma rodada, porque compartilham a mesma correção (normalizar caminhos). O REV-008 é opcional. Depois disso, é preciso uma nova revisão (RVW-004).

---

### Correção do RVW-003 (2026-12-11)

**Apontamentos tratados:** REV-005 (MEDIUM), REV-006 (LOW), REV-007 (LOW), REV-008 (INFO).

#### Alterações em `lib/common.sh` (236 linhas)

- **REV-005:**
  - cada comando que altera o disco (`mkdir`, `mv`, `ln`, `rm`) é verificado com `|| { _fail …; return 1; }`, sem depender do `set -e` de quem chama;
  - os contadores `COUNT_BACKED_UP`, `COUNT_LINKED` e `COUNT_UNLINKED` só sobem depois do sucesso;
  - `ln -s -T`, que nunca grava dentro de um diretório existente;
  - se o `ln` falhar depois de um backup, a mensagem de erro informa onde está o original;
  - novo auxiliar `_fail` (registra, conta e retorna 1), usado em todos os erros.
- **REV-006 / REV-007:** origem e destino são normalizados lexicamente com `realpath -m -s` (resolve `.`, `..` e barras finais sem seguir symlinks) antes de qualquer checagem; a comparação de idempotência usa o valor normalizado. `_is_within` virou `_is_inside` (estritamente dentro), o que recusa `$REPO_DIR`, `$REPO_DIR/` e `$REPO_DIR/.` como origem e o próprio `HOME` como destino. `unlink_item` também normaliza o destino (com barra final, `-L` seguiria o link) e valida que ele está dentro do HOME.
- **REV-008:** `HOME` é normalizado na carga, em `_HOME`, usado em todas as checagens e no backup; `HOME=/` é recusado. A variável `HOME` de quem chama não é alterada.
- `_DOTFILES_COMMON_LOADED` só é marcado depois que a validação de carga passa, permitindo nova tentativa após um erro.
- Requisito de ambiente explicitado no cabeçalho: GNU coreutils (`realpath -m -s`, `ln -T`), compatível com a suposição S-1 do ROADMAP.

#### Alterações em `tests/test_common.sh` (405 linhas, 19 testes)

- 6 testes de regressão novos:
  - `REV-005 mv falha, chamada com ||`: pai sem escrita; o teste é ignorado se rodar como root;
  - `REV-005 ln nunca grava dentro de diretório`: `mv` falso que "finge" sucesso;
  - `REV-005 rm falha no unlink`;
  - `REV-006 .. não contorna as checagens`: inclui `..` que continua dentro dos limites, aceito e normalizado;
  - `REV-007 barra final na origem`: com e sem barra, `$REPO_DIR/` e `$REPO_DIR/.` recusados, unlink com barra final;
  - `REV-008 HOME com barra final`.
- `HOME inválido` ganhou o caso `HOME=/` e passou a usar `env … bash -c` (processo próprio), em vez de subshell que altera `HOME`.
- TEST-004: padrão do dry-run atualizado de `ln -s --` para `ln -s -T --`, refletindo o novo comando. A asserção continua exigindo que o link seja listado.
- Limpeza do sandbox restaura permissões (`chmod -R u+w`) antes do `rm -rf`, para não deixar lixo se um teste falhar com um diretório sem escrita.

#### Testes executados (local, bash 5.2.21, shellcheck 0.9.0, usuário não-root)

| Comando | Resultado |
|---|---|
| `TMPDIR=<scratch> ./tests/test_common.sh` | 19 PASS, 0 FAIL, exit 0 |
| `shellcheck -x lib/common.sh tests/test_common.sh` | sem avisos (3 supressões pontuais e justificadas: SC2317 no `mv` falso, SC2016 no `bash -c`, nenhuma na biblioteca) |
| `$HOME` real antes/depois e `~/.dotfiles-backup` | inalterado; nenhum backup real |
| Mutações | 20 de 20 detectadas: as 11 anteriores, adaptadas ao novo código, e 9 novas (ignorar falha de `mv`/`ln`/`rm`, `ln` sem `-T`, contar backup antes do `mv`, não normalizar `src`/`dest`/`HOME`, aceitar `HOME=/`) |

#### Pontos de atenção para o RVW-004

- `link_item` passa a recusar origem acessada por um caminho com symlink diferente de `REPO_DIR` (a origem é comparada com o `REPO_DIR` físico). Os módulos devem montar a origem sempre a partir de `${REPO_DIR}`.
- Os testes de falha de permissão são ignorados quando rodam como root (o root ignora permissões de diretório).
- Não há rollback automático se o `ln` falhar depois do `mv` do backup (situação não reproduzível sem mock, porque ambos exigem escrita no mesmo diretório). O erro informa o caminho do original.

---

### RVW-004 — Parecer da nova revisão do STEP-002 (2026-12-11)

**Escopo:** correção do RVW-003 em `lib/common.sh` e `tests/test_common.sh`.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão repetiu as 8 sondagens da RVW-003 contra o código novo e rodou 6 sondagens novas (Q1 a Q6) sobre situações que nenhum teste cobre, todas em `bash` limpo com HOME e repositório descartáveis. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Comando / sondagem | Resultado |
|---|---|
| `./tests/test_common.sh` | 19 PASS, 0 FAIL |
| `shellcheck -x lib/common.sh tests/test_common.sh` | sem avisos |
| P1/P2: `..` no destino e na origem | recusados; arquivo fora do HOME intacto. REV-006 resolvido |
| P3: `HOME` com barra final | aceito e correto. REV-008 resolvido |
| P4: `mv` falha, chamada com `\|\|` | `rc=1`, `linked=0`, `backups=0`, `erros=1`, diretório do usuário intacto; mensagem "nada foi alterado". REV-005 resolvido |
| P5: origem com e sem barra final | `ok=1`, `backups=0`, alvo sem barra; `$REPO_DIR/` recusado. REV-007 resolvido |
| P6, P7, P8 | sem regressão |
| Q1: `HOME` acessado por symlink | link e backup corretos; backup dentro do HOME real |
| Q2: origem pelo caminho de um symlink do repo | recusada (origem comparada com o `REPO_DIR` físico). Comportamento documentado; os módulos usam `${REPO_DIR}` |
| Q3: `ln` falha depois do backup | `linked=0`, `backups=1`, `erros=1`; destino fica ausente e o erro informa onde está o original. Estado conhecido e recuperável, conforme documentado |
| Q4: repositório dentro do HOME (caso real desta máquina) | destino dentro do repo recusado. **Destino igual à raiz do repo ou a um diretório acima dela (ex.: `~/projects`) é aceito**: o diretório inteiro vai para o backup e é trocado por um link quebrado → REV-009 |
| Q5: dry-run com pai sem permissão de escrita | `rc=0`, `erros=0`: a simulação não detecta problemas de permissão → REV-010 |
| Q6: unlink de link relativo para o repo | preservado (comportamento conservador documentado) |

#### Situação dos apontamentos anteriores

| Apontamento | Situação |
|---|---|
| REV-005 (MEDIUM) | RESOLVED: P4, Q3 e 3 testes de regressão; 5 mutações específicas detectadas |
| REV-006 (LOW) | RESOLVED: P1, P2 e teste de regressão |
| REV-007 (LOW) | RESOLVED: P5 e teste de regressão |
| REV-008 (INFO) | RESOLVED: P3 e teste de regressão |

#### Novos apontamentos

**REV-009 — Destino que contém o repositório não é recusado**

- Categoria: DATA / VALIDATION
- Severidade: LOW
- Local: `lib/common.sh`, `link_item` (checagem do pai do destino)
- Descrição: a guarda atual só recusa destino cujo **pai** está dentro do repo. Se o destino for a própria raiz do repo ou um diretório **acima** dela, o diretório inteiro é movido para o backup e substituído por um link, que fica quebrado porque a origem foi movida junto.
- Evidência: Q4 com `~/projects/linux-config` (o layout real desta máquina). `link_item … "$HOME/projects"` moveu todo `~/projects` para `~/.dotfiles-backup/<ts>/projects`.
- Impacto: nenhum dado é apagado (o conteúdo fica no backup), mas o efeito é drástico. Só acontece com um destino errado vindo de um módulo; nenhum destino previsto no ROADMAP chega perto disso. Probabilidade 1, impacto 4 → pontuação 4 (LOW).
- Recomendação: em `link_item`, recusar quando `realpath -m "${dest}"` for igual a `REPO_DIR` ou o `REPO_DIR` estiver dentro dele (`[[ "${REPO_DIR}" == "${dest_real}" || "${REPO_DIR}" == "${dest_real}"/* ]]`). Adicionar teste de regressão (destino = raiz do repo e destino = diretório acima dela). Corrigir antes do STEP-006, onde nasce o `install.sh`.

**REV-010 — Dry-run não antecipa falhas de permissão**

- Categoria: USABILITY
- Severidade: INFO
- Evidência: Q5.
- Recomendação: opcional. Em dry-run, avisar quando o pai do destino (ou do backup) não tiver permissão de escrita. Pode entrar no STEP-006, junto com a saída do `--dry-run` do `install.sh`.

#### Verificação de requisitos

| Requisito | Resultado |
|---|---|
| REQ-002 | PASS |
| REQ-003 | PASS: contagem correta inclusive em falha (P4, Q3) |
| REQ-004 | PASS: inclusive com e sem barra final (P5) |
| REQ-005 | PASS (com a limitação do REV-010) |
| REQ-012 | PASS |
| REQ-016 | PASS: nenhuma sondagem apagou dados; REV-009 move, não apaga |
| REQ-017 | PASS |
| TEST-005 | NOT_APPLICABLE (depende do STEP-006) |

#### Qualidade dos testes

As lacunas da RVW-003 foram preenchidas: falhas de comando com `set -e` desligado, o mock de `mv` para exercitar o `ln -T`, e a limpeza robusta do sandbox. A mudança no padrão do TEST-004 acompanha o novo comando sem enfraquecer a asserção. As 20 mutações detectadas dão boa evidência de sensibilidade.

#### Segurança e performance

- Segurança: a validação de caminhos agora é feita sobre valores normalizados; nada de `eval`; `--` em todos os comandos; logs só com caminhos.
- Performance: 2 a 3 processos `realpath` por item; para poucas dezenas de itens o custo é desprezível.

#### Riscos residuais

- RISK-002 cai para LOW. Resta o REV-009 (recuperável via backup) e a validação da migração real no STEP-009.

#### Parecer final

**APPROVED.** REV-005 a REV-008 foram resolvidos com evidência e não há regressões. O REV-009 (LOW) não bloqueia os STEP-003 e STEP-004, cujos destinos são fixos e conhecidos, mas recomendo corrigi-lo antes do STEP-006. O REV-010 é opcional.

---

### Correção do REV-009 (2026-12-11)

**Escopo:** só o REV-009 (LOW). O REV-010 (INFO) continua encaminhado para o STEP-006, como registrado no RVW-004.

#### Alterações

- `lib/common.sh` (244 linhas), em `link_item`: depois da guarda "pai dentro do repo", calcula `dest_real` = pai resolvido + nome do destino (**sem seguir o destino**) e recusa quando `dest_real` é igual ao `REPO_DIR` ou o contém. Resolver só o pai mantém o comportamento correto quando o destino é um symlink para o repo: quem vai para o backup é o link, e o repositório fica intacto.
- `tests/test_common.sh` (436 linhas, 20 testes): novo `REV-009 destino que contém o repositório`, com o repo copiado para `~/projects/linux-config` (layout desta máquina). Cobre destino = raiz do repo, diretório acima dela, com barra final e via `..` (todos recusados, HOME idêntico pelo snapshot); symlink para o repo substituído com o repo intacto; e um link comum funcionando com o repo dentro do HOME.

#### Testes executados (local, bash 5.2.21, shellcheck 0.9.0)

| Comando | Resultado |
|---|---|
| `TMPDIR=<scratch> ./tests/test_common.sh` | 20 PASS, 0 FAIL |
| `shellcheck -x lib/common.sh tests/test_common.sh` | sem avisos |
| `$HOME` real antes/depois | inalterado |
| Mutações da nova guarda | 4 de 4 detectadas: guarda removida, só igualdade, só ancestral, resolver o destino seguindo o link |

#### Pontos de atenção para o RVW-005

- A guarda compara caminhos físicos (`REPO_DIR` via `cd -P`, pai via `realpath -m`). Um destino escrito através de um `HOME` acessado por symlink também é comparado corretamente.

---

### RVW-005 — Parecer da revisão da correção do REV-009 (2026-12-11)

**Escopo:** guarda "destino contém o repositório" em `link_item` e o teste `REV-009`.

**Limitação de independência:** mesma sessão de agente da implementação. A revisão usou sondagens diferentes das do teste (R1 a R5) e repetiu as 19 mutações anteriores para detectar regressões. Agentes especializados não foram acionados.

**Limitação de ambiente:** o primeiro lote de sondagens foi bloqueado por uma verificação de segurança do Claude Code (scripts com `rm -rf` sobre variáveis) e **não rodou**. As sondagens foram refeitas sem remoções, cada uma em um diretório próprio do scratchpad da sessão. Esses diretórios (`rvw005-*`) não foram apagados.

#### Testes executados pelo revisor

| Sondagem / comando | Resultado |
|---|---|
| Q4 (da RVW-004): destino `~/projects` e `~/projects/linux-config` com o repo dentro do HOME | ambos recusados com mensagem clara; `~/projects` continua diretório real; `backups=0`. REV-009 resolvido |
| R1: `HOME` acessado por symlink e repo dentro dele | destino `~/projects` recusado; link comum funciona |
| R2: pai é symlink para o diretório acima do repo (`~/proj-link/linux-config`) | recusado; repo intacto |
| R4: nomes com prefixo parecido (`linux-config-old`, `linux`) | aceitos normalmente (`erros=0`, `backups=2`); sem falso positivo |
| R5: destino é symlink para o repo (`~/dotfiles`) | aceito; o backup é o link; o repo continua diretório real |
| `./tests/test_common.sh` | 20 PASS, 0 FAIL |
| `shellcheck -x lib/common.sh tests/test_common.sh` | sem avisos |
| Regressão: 19 mutações das revisões anteriores | 19 de 19 detectadas |

#### Apontamentos

| Apontamento | Situação |
|---|---|
| REV-009 (LOW) | RESOLVED: Q4, R1, R2, teste de regressão e 4 mutações específicas |
| REV-010 (INFO) | OPEN, encaminhado para o STEP-006 (sem mudança) |

Nenhum apontamento novo.

#### Verificação de requisitos

REQ-002, 003, 004, 005, 012, 016 e 017: PASS, sem regressão (suíte e mutações). TEST-005: NOT_APPLICABLE (STEP-006).

#### Segurança e performance

- Segurança: a guarda fecha o último caminho conhecido em que a biblioteca moveria o próprio repositório ou um diretório que o contém.
- Performance: nenhuma chamada nova de processo (reaproveita `parent_real`).

#### Riscos residuais

- RISK-002: LOW. Resta a validação da migração real (STEP-009).

#### Parecer final

**APPROVED.** O REV-009 foi resolvido com evidência, sem falsos positivos e sem regressões. O STEP-002 está liberado; os STEP-003 e STEP-004 podem começar.

---

## STEP-003 — Módulos tmux e bash

- **Status da etapa:** APPROVED
- **Revisão:** RVW-006 — APPROVED (com recomendações REV-011 e REV-012)
- **Requisitos:** REQ-001, REQ-002, REQ-006 (o filtro `--only` em si fica no STEP-006; aqui cada módulo é instalável isoladamente)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `tmux/tmux.conf` | cópia idêntica de `~/.tmux.conf` (sha256 `ca03de8155f8…`, 137 linhas) |
| `bash/bashrc` | cópia idêntica de `~/.bashrc` (sha256 `8dd58e4e3669…`, 133 linhas) |
| `bash/devenv` | cópia idêntica de `~/.devenv` (sha256 `075725b34fd5…`, 110 linhas) |
| `modules/tmux.sh` | `tmux_items`: `tmux/tmux.conf` → `~/.tmux.conf` |
| `modules/bash.sh` | `bash_items`: `bash/bashrc` → `~/.bashrc`, `bash/devenv` → `~/.devenv` |
| `tests/helpers.sh` (novo) | infraestrutura comum extraída de `test_common.sh` (`fail`, asserts, `snapshot`, `run_test`, `finish_tests`) e trava genérica: o HOME do teste precisa estar dentro do sandbox |
| `tests/test_common.sh` | passa a usar `helpers.sh`; nenhum teste alterado (20/20) |
| `tests/test_modules.sh` (novo) | 10 testes: contrato dos módulos, TEST-007, TEST-008 e idempotência |
| `docs/dev-workflow/DECISIONS.md` | ADR-006 (contrato de módulo) |

Antes da cópia, os originais foram verificados por padrões de segredo (`token|secret|passw|api_key|sk-ant-|PRIVATE KEY|bearer|aws_`): nenhuma ocorrência. O único dado pessoal é `IPAG_DB_USER` (nome de usuário de banco), mantido porque o repositório é privado (decisão do usuário no planejamento).

### Decisão sobre a P-1

O usuário não respondeu. O escopo aprovado foi mantido: `~/.profile` continua fora e `LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` **não** foi movido. Pendência continua aberta; pode ser aplicada depois sem impacto nos módulos.

### Testes executados (local, bash 5.2.21, tmux 3.4, shellcheck 0.9.0)

| Comando | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos (supressões pontuais e comentadas: SC2317 para `item`, chamada indiretamente; SC2016 para expansões feitas pelo `bash -c`/`bash -ic`; SC2034 para `REPO_ROOT` em `helpers.sh`) |
| `./tests/test_common.sh` | 20 PASS (sem regressão após a extração de `helpers.sh`) |
| `./tests/test_modules.sh` | 10 PASS |
| `cmp` repo × originais | idênticos (3 arquivos) |
| `$HOME` real, `git status` e `/tmp/tmux-<uid>/` antes/depois | inalterados |
| Mutações (cópia do repo, `TMPDIR` fora da cópia, com controle sem mutação 10/10) | 8 de 8 detectadas, cada uma derrubando apenas os testes relacionados |

Cobertura dos critérios de aceitação:

| Critério (ROADMAP) | Teste | Resultado |
|---|---|---|
| tmux carrega a config sem erros | TEST-007: instala o link e faz `source-file ~/.tmux.conf` num servidor isolado (`-S` no sandbox, `-f /dev/null`) → rc 0, sem saída. TEST-007b garante que uma opção inválida é detectada | PASS |
| `bash -n bash/bashrc bash/devenv` ok | TEST-008 | PASS |
| `bash -ic exit` com HOME de teste sem erros | TEST-008b: aliases, função e PS1 do devenv carregados via links, stderr vazio. TEST-008c: o mesmo sem fzf/zoxide/go/node no PATH. TEST-008d garante que o filtro do stderr não esconde erros reais | PASS |
| diff zero entre repo e originais | `cmp` (evidência única, não automatizável: os originais mudam com o tempo) | PASS |

### Problemas encontrados e corrigidos durante a etapa

1. **Sockets órfãos do tmux:** `tmux -L <nome>` deixa o arquivo de socket em `/tmp/tmux-<uid>/` mesmo após `kill-server`. Os testes passaram a usar `-S` com o socket dentro do sandbox. Os 7 sockets órfãos criados durante a etapa (2 dos testes, 5 das sondagens manuais) foram removidos por nome exato; o socket `default` do usuário não foi tocado.
2. **Primeira rodada de mutações inválida:** o `TMPDIR` estava dentro da cópia do repo, então a guarda do REV-009 recusava todos os destinos e todas as mutações "passavam" por motivo errado. Refeita com `TMPDIR` separado e controle sem mutação.

### Pontos de atenção para o revisor

- **TPM em máquina nova:** o `tmux.conf` termina com `run '~/.tmux/plugins/tpm/tpm'`. Sem o TPM (antes do STEP-007), esse `run` retorna 127 e o tmux exibe uma mensagem de erro ao iniciar. Comportamento preexistente da config do usuário, não alterado (o critério exige cópia idêntica). Os testes usam um TPM falso. Possível melhoria futura: `if-shell "test -x ~/.tmux/plugins/tpm/tpm" "run ~/.tmux/plugins/tpm/tpm"`.
- O critério do ROADMAP cita `tmux -L t -f tmux/tmux.conf start-server \; kill-server`. Foi usado o equivalente `tmux -S <sandbox> -f /dev/null start-server \; source-file <conf>`, porque `start-server` sozinho não reporta erros de config pelo código de saída e `-L` deixa sockets órfãos.
- O `bash -ic` roda com `LC_ALL=C` para filtrar os 2 avisos de "sem terminal" com texto estável.
- `/etc/bash.bashrc` do sistema imprime a dica do `sudo` no stdout quando o HOME não tem `.sudo_as_admin_successful`. É do sistema, não da config, e não afeta os testes.
- `tests/helpers.sh` antecipa parte do STEP-008. O `tests/run.sh` ainda não existe.
- Socket em `${SANDBOX}`: com `TMPDIR` muito longo (mais de ~100 caracteres), o tmux recusaria o socket e o teste falharia de forma visível.

### Riscos

- RISK-004 (bash/tmux em máquina sem NVM/Go/fzf/zoxide): mitigado pelo TEST-008c. Resta a mensagem do TPM descrita acima, até o STEP-007.

---

### RVW-006 — Parecer da revisão do STEP-003 (2026-12-11)

**Escopo:** `tmux/tmux.conf`, `bash/bashrc`, `bash/devenv`, `modules/tmux.sh`, `modules/bash.sh`, `tests/helpers.sh`, `tests/test_modules.sh`, a alteração em `tests/test_common.sh` e a ADR-006. Requisitos REQ-001, REQ-002, REQ-006; TEST-007 e TEST-008.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão refez as verificações por conta própria e rodou sondagens não cobertas pelos testes: comportamento de ferramentas que **escrevem** nos dotfiles linkados, execução a partir de outro diretório e uma mutação diferente das usadas na implementação. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `cmp` repo × `~/.tmux.conf`, `~/.bashrc`, `~/.devenv` | idênticos |
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos; 6 supressões, todas comentadas e justificadas |
| `test_common.sh` / `test_modules.sh` executados a partir de `/` | 20/20 (1,1 s) e 10/10 (8,8 s); `REPO_ROOT` resolvido corretamente |
| `/tmp/tmux-<uid>/` antes e depois | nenhum socket novo |
| Mutação independente: `bind \| split-windowx` no meio do `tmux.conf` | TEST-007 falha com `unknown command: split-windowx`, só ele |
| E1: append `>>` no `~/.bashrc` linkado (padrão de instaladores como nvm) | link preservado; repo atualizado |
| E2: `sed -i` no `~/.devenv` linkado | **link substituído por arquivo comum; repo não atualizado** → REV-011 |
| E3: Emacs (`emacs -Q --batch`) salvando pelo link | link preservado; repo atualizado. A config do usuário (`~/.config/doom/config.el`, `~/.emacs`) não altera esse comportamento |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-001: tmux e bash versionados por módulo | arquivos e módulos presentes; `.gitignore` não os ignora (teste "origens rastreáveis") | PASS |
| REQ-002: links do HOME para o repo | TEST-007, TEST-008b, teste de idempotência | PASS |
| REQ-006: módulo instalável isoladamente | cada módulo instalado sozinho nos testes; o flag `--only` é do STEP-006 | PASS (escopo desta etapa) |
| tmux carrega a config sem erros | TEST-007 + TEST-007b + mutação independente | PASS |
| `bash -n` | TEST-008 | PASS |
| `bash -ic` sem erros com HOME de teste | TEST-008b/c/d | PASS |
| repo idêntico aos originais | `cmp` | PASS |
| ADR-006 respeitada | módulos só declaram pares via `item`; nenhuma lógica de modo | PASS |

#### Apontamentos

**REV-011 — Ferramentas que reescrevem o arquivo substituem o link sem aviso**

- Categoria: OPERATIONAL / DATA
- Severidade: LOW
- Local: consequência da ADR-001 para `~/.bashrc`, `~/.devenv` e `~/.tmux.conf` (não é defeito dos arquivos do STEP-003)
- Evidência: E2. `sed -i` cria um arquivo novo e renomeia por cima, então o link vira arquivo comum e a alteração não chega ao repo. Append e Emacs preservam o link (E1, E3).
- Impacto: divergência silenciosa entre HOME e repo. Na próxima execução do `install.sh`, o arquivo editado iria para o backup e seria substituído pela versão do repo. A edição não se perde (fica no backup), mas o efeito é surpreendente. É o mesmo mecanismo do RISK-001 (`settings.json`), estendido a bash e tmux.
- Recomendação:
  1. STEP-006: quando um destino gerenciado for arquivo comum (não link), o `--dry-run` e o resumo devem destacar isso ("destino deixou de ser link") e sugerir `diff` com o repo antes de prosseguir.
  2. STEP-009: documentar no README ("edite pelo link ou no repo; evite `sed -i`/ferramentas que substituem o arquivo").
  3. `/dev-planning`: ampliar o RISK-001 (ou criar um RISK novo) para cobrir todos os arquivos linkados, não só o `settings.json`.

**REV-012 — Testes acoplados ao conteúdo pessoal do `devenv`**

- Categoria: TEST / MAINTAINABILITY
- Severidade: LOW
- Local: `tests/test_modules.sh`, linhas 140 (`alias gs='git status -sb'`) e 160 (`alias ll='ls -lah'`)
- Descrição: TEST-008b/c verificam que o `devenv` foi carregado comparando o texto exato de aliases pessoais. Se o usuário mudar ou remover esses aliases, que é o uso normal de um repo de dotfiles, os testes quebram sem que nada esteja errado.
- Recomendação: derivar a expectativa do próprio arquivo. Por exemplo, extrair o primeiro `alias nome=` de `bash/devenv` e verificar com `alias nome`, ou comparar a lista de aliases de `bash -c 'source bash/devenv; alias'` com a do shell interativo. Pode ser feito no STEP-008 (consolidação dos testes).

#### Arquitetura

- Módulos mínimos e declarativos, coerentes com a ADR-006; nenhuma lógica duplicada.
- A extração de `tests/helpers.sh` removeu duplicação real e ganhou uma trava genérica (HOME do teste precisa estar dentro do sandbox), sem regressão (20/20).
- A decisão de não mover a P-1 está documentada e respeita o escopo aprovado.

#### Qualidade dos testes

Isolamento correto (HOME e socket do tmux no sandbox; repo usado só para leitura), meta-testes que garantem a sensibilidade (TEST-007b, TEST-008d) e um cenário de máquina nova sem ferramentas opcionais (TEST-008c). Lacuna: REV-012. Os 8,8 s do `test_modules.sh` são aceitáveis; a revisão não investigou a distribuição do tempo entre os testes.

#### Segurança e performance

- Segurança: os 3 arquivos não contêm segredos (verificado na implementação e conferido pela identidade com os originais); `IPAG_DB_USER` permanece, conforme a decisão do usuário (repo privado). Os testes executam o `bashrc` do usuário só num HOME isolado.
- Performance: não aplicável aos módulos; tempo da suíte registrado acima.

#### Riscos residuais

- RISK-004: LOW, mitigado pelo TEST-008c. Resta a mensagem do TPM em máquina nova (O-1) até o STEP-007.
- Novo risco operacional (REV-011): divergência silenciosa quando uma ferramenta substitui o link. Encaminhado para STEP-006, STEP-009 e `/dev-planning`.

#### Parecer final

**APPROVED.** Todos os critérios foram verificados por conta própria e a mutação independente foi detectada. REV-011 e REV-012 (LOW) não bloqueiam o avanço e foram encaminhados para os STEP-006, STEP-008 e STEP-009. O STEP-004 está liberado.

---

## STEP-004 — Módulo claude (skills, agents, CLAUDE.md)

- **Status da etapa:** APPROVED
- **Revisão:** RVW-007 — APPROVED (com recomendações REV-013 e REV-014; P-4 obrigatória antes do STEP-009)
- **Requisitos:** REQ-001, REQ-007 (REQ-014 protege `claude/` desde o STEP-001)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `claude/skills/{dev-code,dev-debug,dev-docs,dev-planning,dev-release,dev-review,dev-security,shared}/` | cópia de `~/.claude-terminal/skills/<s>/` sem `*~` (`rsync -a --exclude='*~'`); 12 arquivos |
| `claude/agents/{architecture-reviewer,performance-reviewer,security-auditor}.md` | cópia de `~/.claude-terminal/agents/` sem `*~` |
| `claude/CLAUDE.md` | cópia de `~/.claude/CLAUDE.md`. **O original está vazio (0 bytes)**; versionado mesmo assim, conforme o ROADMAP, para ser compartilhado pelos dois perfis |
| `modules/claude.sh` | `claude_items`: para cada perfil de `CLAUDE_PROFILES` (`default:.claude`, `terminal:.claude-terminal`), um link por skill (`claude/skills/*/`), por agent (`claude/agents/*.md`) e para o `CLAUDE.md`. Descoberta dinâmica; ignora `synced` e nomes ocultos mesmo com `dotglob` |
| `tests/test_modules.sh` | +5 testes do módulo claude; teste de origens passa a cobrir diretórios (cada arquivo de cada skill) |
| `tests/helpers.sh`, `tests/test_modules.sh` | `LC_ALL=C` em todos os `sort` (ver "Problemas encontrados") |

Verificações antes da cópia:

- Os dois perfis têm skills e agents idênticos (`diff -rq -x '*~'`); a fonte usada foi `~/.claude-terminal`.
- Segredos (`sk-ant-…`, `accessToken`, chave privada, `ghp_…`, `AKIA…`): nenhum. Dados pessoais (`/home/dev`, nome, e-mail): nenhum.
- Depois da cópia: `diff -r` idêntico aos originais; 0 arquivos `*~`; `git add -n claude` lista exatamente os 16 arquivos autorais.

### Testes executados (local, bash 5.2.21, shellcheck 0.9.0)

| Comando | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `./tests/test_common.sh` | 20 PASS |
| `./tests/test_modules.sh` | 15 PASS (10 anteriores + 5 novos) |
| `$HOME` real e perfis reais do Claude (estrutura de `skills/` e `agents/`) | inalterados |
| Mutações do módulo (controle 15/15) | 8 de 8 detectadas: linkar `synced`, linkar ocultos, sem agents, agents com `*` (inclui backups), só um perfil, linkar o diretório `skills/` inteiro, sem `CLAUDE.md`, destino de skill errado |

Critérios de aceitação:

| Critério (ROADMAP) | Teste | Resultado |
|---|---|---|
| `~/.claude/skills/dev-planning` e `~/.claude-terminal/skills/dev-planning` resolvem para o mesmo caminho no repo | TEST-009: para **todos** os itens, link nos dois perfis com o mesmo `readlink -f`; `skills/` e `agents/` continuam diretórios reais | PASS |
| `skills/synced` pré-existente intacto | TEST-010: `synced/`, `.trash/`, `.credentials.json` e `plugins/` nos dois perfis; instala e remove → HOME idêntico ao estado inicial (snapshot com hash), 0 backups | PASS |

Testes adicionais: contrato derivado do conteúdo do repo (sem nomes fixos); repo falso com `synced/`, `.trash/`, `a.md~`, `notas.txt` e sem `CLAUDE.md`, com `dotglob` ligado; migração do estado real desta máquina (cópias reais nos dois perfis → 22 backups, conteúdo idêntico, links criados; 2ª execução sem ações).

### Problemas encontrados e corrigidos durante a etapa

- **Ordenação dependente do idioma:** com `LANG=pt_BR`, o `sort` coloca `.claude/` antes de `.claude-terminal/`, e um valor esperado escrito em ordem byte a byte falhou. Todos os `sort` dos testes passaram a usar `LC_ALL=C`, inclusive o `snapshot` do `helpers.sh`, para os resultados não dependerem da máquina.

### Pontos de atenção para o revisor

- **Premissa não verificada (P-4): o Claude Code segue symlinks ao descobrir skills (diretório linkado) e agents (arquivo linkado)?** Toda a ADR-002 depende disso, e não foi possível validar sem alterar os perfis reais (fora do escopo). Proposta de validação segura, antes da migração (STEP-009): criar **uma** skill de teste linkada (ex.: `~/.claude-terminal/skills/zz-linktest -> <repo>/…`), abrir uma sessão nova do `claude-alt` e verificar se ela aparece; depois removê-la. Se não funcionar, a ADR-002 precisa ser revista (ex.: cópia em vez de link para skills).
- Na instalação em máquina nova, `~/.claude-terminal/` é criado mesmo que o usuário não use o `claude-alt` (fica só com skills/agents/CLAUDE.md linkados). Inofensivo, mas é uma criação de diretório que o usuário pode não esperar.
- `CLAUDE.md` vazio linkado em `~/.claude-terminal`, que hoje não tem esse arquivo: sem efeito prático.
- As skills `dev-*` também existem como plugin `dev-workflow` sincronizado da conta (P-2). Com os links, o conteúdo local continua sendo o mesmo de hoje; a duplicidade skill local × plugin é preexistente e não foi alterada.

### Riscos

- Novo risco (proposto para `/dev-planning`): o Claude Code não seguir symlinks de skills/agents → falha do REQ-007 na migração. Probabilidade desconhecida até a validação P-4; impacto alto (skills somem dos perfis), mas reversível com `--uninstall` + backup.
- RISK-006 (edição num perfil afeta o outro): materializado por design (ADR-003), aceito.

---

### RVW-007 — Parecer da revisão do STEP-004 (2026-12-11)

**Escopo:** `claude/skills/**`, `claude/agents/*.md`, `claude/CLAUDE.md`, `modules/claude.sh`, as alterações em `tests/test_modules.sh` e `tests/helpers.sh`. REQ-001, REQ-007 e REQ-014; TEST-009 e TEST-010; ADR-002, ADR-003 e ADR-006.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão refez as verificações e rodou sondagens próprias: instalação real (sem simulação de `item`) sobre uma **cópia dos perfis reais** num HOME isolado, e o ciclo de vida de uma skill renomeada no repo. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `test_common.sh` / `test_modules.sh` executados a partir de `/` | 20/20 e 15/15 |
| Conteúdo do repo × **os dois** perfis reais (`diff -r -x '*~'`) | idêntico a `~/.claude` e a `~/.claude-terminal` |
| `git add -n claude` / arquivos ignorados em `claude/` | 16 rastreáveis / 0 ignorados |
| Cópia dos perfis reais (`skills/` com `synced/` de 9,5 MB e `.trash/`, `agents/` com `*~`, `CLAUDE.md`): dry-run | nenhuma alteração (snapshot com hash) |
| Mesma cópia: instalação real | 24 links (11 itens × 2 perfis + `CLAUDE.md` × 2); `synced/`, `.trash/` e `*.md~` intactos; backup idêntico ao original; 0 erros |
| Mesma cópia: 2ª execução | `linked=0 ok=24 backup=0 err=0` |
| Skill renomeada no repo (`dev-docs` → `dev-documentation`) + reinstalação + uninstall | **o link antigo fica órfão e o uninstall não o remove** → REV-013 |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-001: skills, agents e `CLAUDE.md` versionados | 16 arquivos rastreáveis, idênticos aos originais, sem `*~` | PASS |
| REQ-007: fonte única nos dois perfis | TEST-009 + sondagem com perfis reais | PASS (no sistema de arquivos; uso efetivo pelo Claude Code depende da P-4) |
| REQ-014: nada de estado/credencial versionado | `.gitignore` em allowlist; 0 ignorados e nenhum arquivo fora da lista autoral | PASS |
| Critério: `dev-planning` dos dois perfis resolve para o mesmo caminho | TEST-009; `readlink` na sondagem | PASS |
| Critério: `skills/synced` pré-existente intacto | TEST-010; sondagem com o `synced/` real | PASS |
| ADR-002 (links granulares) | `skills/` e `agents/` continuam diretórios reais | PASS |
| ADR-006 (contrato de módulo) | `claude_items` só declara pares | PASS |

#### Apontamentos

**REV-013 — Skill ou agent removido/renomeado no repo deixa link órfão nos perfis**

- Categoria: FUNCTIONAL / OPERATIONAL
- Severidade: LOW
- Local: `modules/claude.sh` (descoberta dinâmica) + `unlink_item`, que só percorre os itens atuais
- Evidência: sondagem acima. Depois de renomear `dev-docs`, `~/.claude/skills/dev-docs` continua apontando para um caminho inexistente no repo, e o `--uninstall` também não o remove, porque o item não é mais declarado.
- Impacto: links quebrados se acumulam em `skills/` e `agents/` dos dois perfis à medida que o repo evolui. Não há perda de dados. O comportamento do Claude Code diante de uma skill com link quebrado não foi verificado (provavelmente ignorada ou com aviso).
- Recomendação (STEP-006): limpeza de órfãos. Nos diretórios gerenciados (`<perfil>/skills/`, `<perfil>/agents/`), remover apenas os symlinks cujo alvo está dentro do `REPO_DIR` **e** não existe; executar na instalação (com relato no resumo/dry-run) e no `--uninstall`. Nunca tocar em links que apontam para fora do repo.

**REV-014 — TEST-010 apaga diretórios vazios antes de comparar**

- Categoria: TEST
- Severidade: INFO
- Local: `tests/test_modules.sh`, `t010_conteudo_gerenciado_intacto` (`find "${HOME}" -mindepth 1 -type d -empty -delete`)
- Descrição: necessário para descartar o `agents/` criado pela instalação, mas também esconderia qualquer outro diretório vazio criado por engano. O risco é pequeno, porque os demais testes verificam os destinos exatos.
- Recomendação (opcional, STEP-008): apagar só os diretórios esperados (`<perfil>/agents`) com `rmdir`, que falha se não estiverem vazios.

#### Arquitetura

- O módulo é declarativo, sem lógica de instalação, coerente com a ADR-006. `CLAUDE_PROFILES` concentra os perfis num único lugar, já preparado para o STEP-005.
- Testes do contrato derivados do conteúdo do repo, mais um repo falso independente para os casos negativos: evita tanto nomes fixos quanto a tautologia.
- A correção de `LC_ALL=C` nos `sort` é uma melhoria real de determinismo, sem efeito em asserções anteriores (20/20 e 10/10 preservados).

#### Segurança e performance

- Segurança: conteúdo sem segredos nem dados pessoais (conferido na implementação; a identidade com os originais foi reconfirmada aqui). A `.gitignore` em allowlist impede que `synced/`, `.trash/`, credenciais e estado entrem no repo. Os links só apontam para dentro do repo, com as guardas do `link_item` (STEP-002).
- Performance: 24 itens; instalação instantânea na sondagem. O `synced/` de 9,5 MB não é percorrido pelo módulo.

#### Riscos residuais

- **P-4 (premissa crítica não verificada):** o Claude Code precisa seguir symlinks ao descobrir skills (diretório) e agents (arquivo). Os critérios do STEP-004 tratam só do sistema de arquivos e estão atendidos, mas o REQ-007 só se cumpre na prática se a P-4 se confirmar. **Condição: a P-4 precisa ser validada antes do STEP-009 (migração real).** Se falhar, a ADR-002 deve voltar ao `/dev-planning`.
- REV-013: links órfãos até a limpeza do STEP-006.
- RISK-006 (edição num perfil reflete no outro): aceito por design (ADR-003).

#### Parecer final

**APPROVED.** Critérios verificados por conta própria, inclusive com uma cópia dos perfis reais. REV-013 (LOW) foi encaminhado ao STEP-006 e REV-014 (INFO) ao STEP-008. A P-4 fica como condição obrigatória para o STEP-009. O STEP-005 está liberado.

---

## STEP-005 — Settings por perfil e validação de escrita sobre symlink

- **Status da etapa:** APPROVED
- **Revisão:** RVW-008 — CHANGES_REQUESTED (REV-015) → correção → RVW-009 — APPROVED
- **Requisitos:** REQ-008 (RISK-001; ADR-003 e nova ADR-007)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `claude/profiles/default/settings.json` | cópia de `~/.claude/settings.json` (248 bytes: `model`, `theme`, `extraKnownMarketplaces` oficial) |
| `claude/profiles/terminal/settings.json` | cópia de `~/.claude-terminal/settings.json` (156 bytes: `model`, `theme`, `language`, `autoCompactEnabled`, `workflowKeywordTriggerEnabled`) |
| `modules/claude.sh` | um item por perfil: `claude/profiles/<nome>/settings.json` → `<perfil>/settings.json`, se o arquivo existir |
| `tests/helpers.sh` | suporte a teste pulado: `skip "<motivo>"` (código 77) → `SKIP`, contado à parte, sem falhar a suíte |
| `tests/test_modules.sh` | contrato separa os settings (+2 no total); +4 testes (settings por perfil, settings ausente, TEST-011, TEST-016) |
| `docs/dev-workflow/DECISIONS.md` | ADR-007 |

Verificações antes da cópia: nenhum segredo, token ou caminho pessoal nos dois arquivos; `cmp` idêntico depois da cópia; `git add -n` aceita os dois (exceção `!/claude/profiles/*/settings.json` da ADR-005). `remote-settings.json*` (gerenciado pela conta) não foi copiado e continua ignorado.

### Testes executados (local)

| Comando | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `./tests/test_common.sh` | 20 PASS |
| `./tests/test_modules.sh` (com `claude` 2.1.345 no PATH) | 19 PASS (15 anteriores + 4 novos), ~7,4 s |
| `./tests/test_modules.sh` com `PATH=/usr/bin:/bin` (sem `claude`) | 18 PASS, 1 SKIP (TEST-016), rc 0 |
| `$HOME` e perfis reais (listagem com mtime) | inalterados |
| Mutações (controle 19/19) | 5 de 5 detectadas: perfis trocados, settings compartilhado, sem settings, JSON inválido, `claude` falso com rename atômico |

Critérios de aceitação:

| Critério (ROADMAP) | Evidência | Resultado |
|---|---|---|
| `jq .` válido nos dois arquivos | TEST-011 (`jq empty` + tipo objeto, exatamente 2 arquivos) | PASS |
| Evidência registrada do teste de escrita (link preservado ou contingência aplicada) | TEST-016 automatizado em ambiente isolado com o Claude Code real: 3 comandos de escrita, link preservado, conteúdo e permissões corretos; registrado na ADR-007 | PASS, com a limitação abaixo |

### Pontos de atenção para o revisor

- **Desvio do roadmap:** o roadmap pedia um teste **manual** pelo `/config`. Foi feito um teste **automatizado** pelos comandos `claude plugin`, que gravam no mesmo `settings.json` do usuário. O `/config` interativo exige sessão autenticada e não foi exercitado. Não verifiquei se ele usa a mesma rotina de gravação. Proposta: confirmar pelo `/config` na migração (STEP-009), junto com a P-4.
- O TEST-016 executa o binário do Claude Code com `env -i` (sem credenciais), `HOME` e `CLAUDE_CONFIG_DIR` no sandbox, `DISABLE_AUTOUPDATER=1` e `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`. O marketplace é um diretório local. Não houve alteração nos perfis reais.
- O Claude Code grava caminhos absolutos da máquina no `settings.json` (ex.: marketplace de diretório local). Com o link, isso vai para o repo. É o comportamento desejado (sincronizar), mas exige revisar o diff antes do commit (registrado na ADR-007; documentar no README, STEP-009).
- A contingência do RISK-001 (modo cópia + `--pull-settings`) **não** foi implementada, por falta de necessidade comprovada. O STEP-006 não precisa do `--pull-settings`.
- O mecanismo de `SKIP` é novo nos helpers; o `skip_if_root` do `test_common.sh` continua passando como PASS (comportamento anterior, não alterado).

### Riscos

- RISK-001 (settings): mitigado e monitorado pelo TEST-016; proposta de reclassificação ao `/dev-planning`.
- Dependência do TEST-016 de uma interface do CLI (`claude plugin ...`): se os comandos mudarem, o teste falha com a mensagem do `claude`, sinalizando a necessidade de atualizá-lo.

---

### RVW-008 — Parecer da revisão do STEP-005 (2026-12-11)

**Escopo:** `claude/profiles/{default,terminal}/settings.json`, `modules/claude.sh` (item de settings), `tests/helpers.sh` (`skip`), `tests/test_modules.sh` (+4 testes) e a ADR-007. REQ-008; TEST-011 e TEST-016; RISK-001.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão fez sondagens próprias: execução **sem rede**, máquina **sem `jq`**, resíduos fora do sandbox e regras do `.gitignore` para arquivos vizinhos. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `test_common.sh` / `test_modules.sh` executados a partir de `/` | 20/20 e 19/19 |
| `cmp` repo × `~/.claude/settings.json` e `~/.claude-terminal/settings.json` | idênticos |
| `git check-ignore`: `settings.local.json`, `remote-settings.json` e `.credentials.json` em `claude/profiles/*/` | os três ignorados |
| Resíduos da suíte (com TEST-016) em `/tmp`, `~/.claude.json`, `~/.cache`, `~/.local/share/claude`, `~/.local/state`, sockets do tmux | nenhum |
| N1: suíte sem rede (`unshare -rn`) | TEST-016 PASS, 19/19: o teste não depende de rede |
| J1: máquina **sem `jq`**, com `claude` | **TEST-011 SKIP e TEST-016 FAIL** (`jq: comando não encontrado` → "conteúdo gravado no alvo: obtido ''") → REV-015 |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-008: settings por perfil versionados | 2 arquivos idênticos, rastreáveis; pares corretos por perfil (teste + mutação "perfis trocados") | PASS |
| Critério: `jq .` válido nos dois arquivos | TEST-011 nesta máquina | PASS **nesta máquina**; numa máquina sem `jq` o critério deixa de ser verificado (REV-015) |
| Critério: evidência do teste de escrita | TEST-016 com o Claude Code real em ambiente isolado; ADR-007 | PASS, com o desvio aceito em REV-016 |
| ADR-003 (settings separados) / ADR-006 | item por perfil, nome vindo de `CLAUDE_PROFILES` | PASS |

#### Apontamentos

**REV-015 — Testes do STEP-005 dependem de `jq`, que não está garantido numa máquina nova**

- Categoria: TEST / COMPATIBILITY
- Severidade: MEDIUM
- Local: `tests/test_modules.sh`, `t011_settings_json_validos` (`skip` sem `jq`) e `t016_claude_grava_atraves_do_link` (usa `jq` sem verificar)
- Evidência: sondagem J1. Sem `jq` no PATH: `SKIP TEST-011` e `FAIL TEST-016`, com a mensagem enganosa "conteúdo gravado no alvo: obtido ''", que sugere uma falha do Claude Code em vez da ferramenta ausente. O `jq` não está na lista de pacotes planejada (ROADMAP S-2: `tmux git fzf zoxide curl shellcheck`). O ROADMAP (tabela de testes, TEST-011) já previa `python3 -m json.tool` como alternativa.
- Impacto: o objetivo do projeto é replicar a configuração em outras máquinas. Numa máquina nova, a suíte falha sem motivo real, e o critério de aceitação do STEP-005 (JSON válido) deixa de ser verificado.
- Recomendação (`/dev-code STEP-005`), uma das opções:
  1. Usar `python3 -m json.tool` como alternativa ao `jq` no TEST-011 e nas leituras do TEST-016. O `python3` está presente por padrão no Mint e no Ubuntu.
  2. Ou adicionar `jq` ao `packages/apt.txt` (STEP-007) **e** fazer o TEST-016 pular com motivo explícito ("jq não instalado") quando faltar, em vez de falhar.
  
  Em ambos os casos, incluir um teste ou sondagem que rode a suíte sem `jq` e confirme que não há falso FAIL.

**REV-016 — Desvio do roadmap: teste manual via `/config` substituído por teste automatizado via `claude plugin`**

- Categoria: PROCESS
- Severidade: INFO
- Descrição: o desvio está registrado na ADR-007 e é tecnicamente melhor (repetível e detecta regressão em versões futuras), mas não exercita o `/config` interativo. Não há evidência de que o `/config` use a mesma rotina de gravação.
- Recomendação: aceitar o desvio, com a condição já registrada de confirmar o `/config` na migração (STEP-009), junto com a P-4. Pedir ao `/dev-planning` que registre o desvio no TEST-016 e a reclassificação do RISK-001.

#### Arquitetura

- Mudança mínima no módulo, coerente com ADR-003 e ADR-006: o nome do perfil é a única chave entre `CLAUDE_PROFILES` e `claude/profiles/<nome>/`.
- O `skip` com código 77 é simples e claro. O `skip_if_root` antigo ainda conta como PASS (registrado na implementação); unificar com `skip` é opcional (STEP-008).
- Testes do settings cobrem o par exato, a ausência de arquivo e um perfil não declarado. As 5 mutações foram detectadas, inclusive o `claude` falso com rename atômico, que é o modo de falha do RISK-001.

#### Segurança e performance

- Segurança: os settings não têm segredos; arquivos de credenciais, `settings.local.json` e `remote-settings.json` vizinhos são ignorados pelo git. O TEST-016 roda o binário com `env -i` (sem credenciais nem variáveis do usuário), HOME isolado, sem rede (comprovado) e sem deixar resíduos. O Claude Code grava caminhos absolutos no `settings.json` linkado; isso está documentado na ADR-007 (revisar o diff antes do commit).
- Performance: o TEST-016 acrescenta poucos segundos à suíte (total de cerca de 7,4 s); aceitável.

#### Riscos residuais

- `/config` interativo não verificado (REV-016), condição para o STEP-009.
- `--uninstall` remove o link do `settings.json`, e o perfil fica sem settings até a restauração do backup. Isso está conforme o REQ-012 (remove links e informa os backups), mas o efeito é mais visível que nos outros itens (tema, idioma, modelo voltam ao padrão). Sugestão para o STEP-006/STEP-009: destacar isso na mensagem do uninstall e no README.

#### Parecer final

**CHANGES_REQUESTED.** A implementação está correta e bem testada nesta máquina. Porém o REV-015 (MEDIUM) faz a suíte falhar e o critério do STEP-005 deixar de ser verificado justamente no cenário-alvo do projeto, uma máquina nova sem `jq`. A correção é pequena (alternativa com `python3` ou `jq` como dependência, com skip explícito). Após a correção, nova revisão.

---

### Correção do RVW-008 (2026-12-11) — aguardando nova revisão

**REV-015 → corrigido (opção 1 da recomendação: `python3` no lugar de `jq`).**

| Arquivo | Alteração |
|---|---|
| `tests/helpers.sh` | novos `json_object <arquivo>` (JSON válido **e** objeto), `json_eval <arquivo> <expr>` (JSON compacto, ordem da expressão) e `require_python3` (`skip "python3 não instalado"`). `python3 -I` (modo isolado) |
| `tests/test_modules.sh` | TEST-011 usa `json_object`; TEST-016 usa `json_eval` e `require_python3`, e falha com mensagem própria se o alvo ficar ilegível; novo **TEST-011b** (meta-teste do validador: aceita objeto; rejeita JSON inválido, array, arquivo vazio e inexistente) |

Nenhum uso de `jq` resta em `tests/`, `lib/` e `modules/` (só o comentário explicativo em `helpers.sh`). O `jq` **não** foi adicionado como dependência.

Testes (local):

| Cenário | `test_modules.sh` |
|---|---|
| Normal (`jq`, `python3`, `claude`) | 20 PASS |
| **Sem `jq`** (sondagem J1 do RVW-008) | 20 PASS: nenhum SKIP, nenhum falso FAIL |
| Sem `jq` e sem `python3` | 17 PASS, 3 SKIP com motivo "python3 não instalado" (TEST-011, 011b, 016), rc 0 |
| `test_common.sh` | 20 PASS |
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `$HOME` e perfis reais | inalterados |

Mutações (controle 19/19 e depois 20/20): JSON inválido; array no lugar de objeto; `claude` falso com rename atômico; `claude` falso que corrompe o JSON; `json_object` que sempre aceita; `json_object` que aceita array. As 6 foram detectadas. As duas últimas sobreviviam antes do TEST-011b e motivaram o meta-teste.

Ponto de atenção para o revisor: num sistema sem `python3`, os testes de JSON são **pulados** (SKIP visível no resumo), não aprovados. Isso é aceitável porque `python3` é parte da instalação padrão do Mint e do Ubuntu. A alternativa seria declará-lo em `packages/apt.txt` (STEP-007).

---

### RVW-009 — Revisão da correção do RVW-008 (2026-12-11)

**Escopo:** correção do REV-015 (`tests/helpers.sh`: `json_object`, `json_eval`, `require_python3`; `tests/test_modules.sh`: TEST-011, TEST-011b e TEST-016), além de regressão do restante do STEP-005.

**Limitação de independência:** mesma sessão de agente. Para compensar, a revisão montou os próprios ambientes (PATHs sem `jq` e sem `python3`, distintos dos usados na correção) e rodou uma mutação nova.

| Verificação | Resultado |
|---|---|
| `shellcheck -x tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| Usos de `jq` em `tests/`, `lib/`, `modules/` | nenhum (só o comentário) |
| `test_common.sh` / `test_modules.sh` executados a partir de `/` | 20/20 e 20/20 |
| **J1 repetida** (PATH próprio sem `jq`, com `claude`) | 20/20: sem SKIP nem falso FAIL → REV-015 resolvido |
| Sem `jq` e sem `python3` | 17 PASS, 3 SKIP com motivo explícito, rc 0 |
| Helpers com conteúdo não ASCII (`"Português (Brasil)"`, `ç→✓`) sob `LC_ALL=C`, `LANG=POSIX` e `env -i` | leitura e saída corretas (coerção de locale UTF-8 do Python 3); o TEST-016 roda com `env -i`, então o caso é relevante |
| Mutação nova: `claude` falso que grava **pelo link** mas descarta as chaves existentes | TEST-016 falha ("theme":null…): o teste verifica a preservação das outras chaves, não só o link |

**Avaliação:**

- A correção segue a opção recomendada e o roadmap (TEST-011 previa `python3 -m json.tool`). Não introduz dependência nova.
- `json_eval` usa `eval` de Python, mas só com expressões literais escritas nos próprios testes, nunca com dados externos. Aceitável em código de teste.
- `python3 -I` evita carregar módulos do diretório corrente. É um bom cuidado, já que os testes rodam a partir de diretórios arbitrários.
- TEST-011b fecha a lacuna que deixava o validador sem verificação negativa.

**Apontamentos novos:** nenhum.

**Critérios de aceitação do STEP-005:**

| Critério | Resultado |
|---|---|
| JSON válido nos dois `settings.json` | PASS (TEST-011 + TEST-011b), também sem `jq` |
| Evidência do teste de escrita sobre o link | PASS (TEST-016, ADR-007), com o desvio REV-016 aceito |
| REQ-008 | PASS |

**Riscos residuais:**

- REV-016: `/config` interativo não verificado → confirmar no STEP-009, junto com a P-4.
- Sem `python3`, os testes de JSON ficam como SKIP (visível no resumo). Aceito porque o `python3` é padrão no Mint/Ubuntu; opcional declará-lo em `packages/apt.txt` (STEP-007).
- `--uninstall` deixa o perfil sem `settings.json` até a restauração do backup (STEP-006/STEP-009).
- O RISK-001 continua monitorado pelo TEST-016 a cada execução da suíte.

**Parecer final: APPROVED.** O REV-015 foi resolvido e verificado em ambientes próprios, sem regressões. O STEP-006 está liberado.

---

## STEP-006 — `install.sh` (entrypoint, flags, uninstall)

- **Status da etapa:** APPROVED
- **Revisão:** RVW-010 — CHANGES_REQUESTED (REV-017) → correção → RVW-011 — APPROVED
- **Requisitos:** REQ-002, REQ-004, REQ-005, REQ-006, REQ-012, REQ-017. Inclui as recomendações REV-010, REV-011, REV-013 e o aviso do `settings.json` (RVW-008).

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `install.sh` (novo, executável) | flags `--dry-run`, `--only <m>`/`--only=<m>` (repetível, deduplicado, validado), `--packages`, `--uninstall`, `-h/--help`; uso inválido → 2; `--packages` + `--uninstall` → 2; checagem do contrato `<m>_items` (ADR-006); `--packages` chama `scripts/install-packages.sh` antes dos links (ou falha com 1 sem alterar nada, se o script não existir; ele é do STEP-007); erro por item não interrompe; limpeza de órfãos; aviso do `settings.json` no uninstall; saída 1 se houve erros |
| `lib/common.sh` | `prune_orphans`, `warn_if_diverged` (ignora `*~`), `warn_if_not_writable`; contadores `COUNT_PRUNED`/`COUNT_DIVERGED`; linhas novas no resumo |
| `tests/test_install.sh` (novo) | 16 testes executando o `install.sh` como o usuário |
| `docs/dev-workflow/DECISIONS.md` | ADR-008 |

### Testes executados (local)

| Comando | Resultado |
|---|---|
| `shellcheck -x install.sh tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `./tests/test_install.sh` | 16 PASS |
| `./tests/test_common.sh` / `./tests/test_modules.sh` | 20 / 20 PASS (sem regressão) |
| Mutações no `install.sh` e na lib (controle 16/16) | 17 de 18 detectadas; a sobrevivente (`export DRY_RUN` removido) revelou código morto, removido; +1 mutação ("sem `-x '*~'`") detectada |
| `./install.sh --dry-run` no **HOME real** | rc 0; HOME e perfis inalterados (listagem com mtime); 29 links, 28 backups, 0 divergentes, 0 erros |

Critérios de aceitação:

| Critério (ROADMAP) | Teste | Resultado |
|---|---|---|
| TEST-001 HOME vazio | todos os pares declarados viram links; contagem e resumo batem | PASS |
| TEST-002 destino existente | arquivo e diretório com subárvore no backup, intactos; 1 diretório de backup; caminho no resumo | PASS |
| TEST-003 idempotência | 2ª execução: 0 links, 0 backups, `já corretos` = total; snapshot do HOME idêntico | PASS |
| TEST-004 `--dry-run` | snapshot idêntico; lista `ln` e `mv`; resumo "nada foi alterado" | PASS |
| TEST-005 `--only tmux` | HOME só com `.tmux.conf`; `~/.claude` inexistente; `--only` repetido e `--only=` | PASS |
| TEST-006 `--uninstall` | nenhum link para o repo; link alheio, arquivo alheio e skill alheia preservados; aviso do `settings.json`; `--uninstall --only tmux` remove só o tmux | PASS |
| TEST-013 qualquer caminho | clone em caminho com espaços, chamado por caminho relativo de outro diretório e por symlink | PASS |
| `--uninstall` deixa o HOME de teste sem links para o repo | TEST-006 | PASS |

Testes adicionais: `--help`; 6 formas de uso inválido (código 2, uso no stderr, stdout vazio, HOME intacto); `--packages` sem script e com script (chamado antes dos links e com `DRY_RUN`); módulo sem `<m>_items`; REV-013 (renomeação de skill e de agent; link quebrado para fora do repo preservado; `--only claude` não varre o HOME raiz; uninstall também limpa); REV-011 (arquivo editado, skill alterada, skill idêntica com `*~`); REV-010 (dry-run com diretório só-leitura → aviso, código 1, nada alterado; SKIP como root); erro parcial (`~/.claude-terminal` é arquivo → os outros itens são instalados, código 1).

### Problemas encontrados e corrigidos durante a etapa

- **`install.sh` chamado por symlink** procurava `lib/` no diretório do link (detectado pelo TEST-013) → `SCRIPT_DIR` com `readlink -f`.
- **Falso positivo de divergência:** o dry-run no HOME real marcou as 16 skills como divergentes por causa de `SKILL.md~` (backup do Emacs, não versionado) → comparação com `-x '*~'` e caso coberto no teste.
- **Código morto:** `export DRY_RUN` sem efeito (mutação sobreviveu) → removido.

### Pontos de atenção para o revisor

- A `lib/common.sh` (aprovada no STEP-002) foi alterada: três funções novas e o resumo. `link_item`/`unlink_item` não mudaram, e as suítes antigas passam.
- `--packages` só funciona a partir do STEP-007; até lá falha com código 1 e mensagem clara, sem alterar nada.
- `prune_orphans` age só nos diretórios de destino dos módulos selecionados (ver ADR-008). Um órfão num diretório que nenhum item atual usa (ex.: todas as skills removidas e o diretório nunca mais visitado) não é encontrado; caso improvável.
- O dry-run conta falta de permissão como erro (código 1). É uma decisão (ADR-008), não uma falha.
- O aviso de divergência não diferencia "editado depois da instalação" de "versão local mais nova antes da primeira instalação". Nos dois casos o original vai para o backup e a mensagem orienta o `diff`.

### Riscos

- RISK-002 (perda de configuração): mitigado. Só há movimentação para backup, o dry-run real está validado e há aviso de divergência.
- A migração real do HOME (29 links, 28 backups) acontece só no STEP-009, depois da P-4 e da confirmação do `/config`.

---

### RVW-010 — Parecer da revisão do STEP-006 (2026-12-11)

**Escopo:** `install.sh`, as funções novas de `lib/common.sh` (`prune_orphans`, `warn_if_diverged`, `warn_if_not_writable`, resumo), `tests/test_install.sh` e a ADR-008. REQ-002, 004, 005, 006, 012, 017; TEST-001 a 006 e TEST-013; REV-010, REV-011, REV-013.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão leu o script inteiro e fez sondagens próprias sobre **o ambiente do usuário** (variáveis herdadas), `--uninstall --dry-run`, a ordem pacotes→links e a execução com `sh`. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x install.sh tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `test_install.sh` / `test_common.sh` / `test_modules.sh` executados a partir de `/` | 16/16, 20/20, 20/20 |
| P1: `BACKUP_DIR=<fora do HOME> ./install.sh --only tmux` com `~/.tmux.conf` existente | **o backup foi gravado fora do HOME** (rc 0) → REV-017 |
| P2: `_DOTFILES_COMMON_LOADED=1 ./install.sh` | rc 127 (`log_info: comando não encontrado`), antes de alterar o HOME → REV-018 |
| P3: `--uninstall --dry-run` depois de instalar | HOME inalterado, 29 `rm` listados; **o aviso diz "settings.json … foi removido"** → REV-019 |
| P4: mutação que move o bloco de pacotes para depois dos links | detectada pelo teste "--packages sem script" |
| P5: `sh install.sh` | falha em `set -o pipefail` (rc 2) antes de qualquer alteração → REV-020 |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-002 links | TEST-001 | PASS |
| REQ-003 backup em `~/.dotfiles-backup/<ts>/` (comportamento herdado do STEP-002, exercido pelo `install.sh`) | TEST-002; **P1 mostra o desvio com `BACKUP_DIR` no ambiente** | FAIL condicional (REV-017) |
| REQ-004 idempotência | TEST-003 (snapshot idêntico) | PASS |
| REQ-005 dry-run | TEST-004, P3 | PASS |
| REQ-006 `--only` | TEST-005 | PASS |
| REQ-012 uninstall | TEST-006 | PASS |
| REQ-017 qualquer caminho | TEST-013 (espaços, caminho relativo, symlink) | PASS |
| Critério: TEST-001 a 006 via `install.sh` | `test_install.sh` | PASS |
| Critério: `--only tmux` não toca `~/.claude` | TEST-005 | PASS |
| Critério: uninstall sem links para o repo | TEST-006 | PASS |
| ADR-006 (contrato) / ADR-008 | checagem de `<m>_items`; erros por item; códigos 0/1/2 | PASS |

#### Apontamentos

**REV-017 — `BACKUP_DIR` herdado do ambiente desvia os backups para fora do HOME**

- Categoria: DATA / CONFIGURATION
- Severidade: MEDIUM
- Local: `install.sh` (não redefine `BACKUP_DIR`) + `lib/common.sh:58` (`BACKUP_DIR="${BACKUP_DIR:-…}"`)
- Evidência: P1. Com `BACKUP_DIR` exportado no shell do usuário, `~/.tmux.conf` foi movido para `$BACKUP_DIR/.tmux.conf`, fora do HOME, sem aviso. A mensagem do uninstall continua apontando para `~/.dotfiles-backup/`.
- Impacto: viola o REQ-003. `BACKUP_DIR` é um nome genérico, comum em scripts de backup. Os arquivos do usuário (inclusive `.bashrc`/`.devenv` com `IPAG_DB_USER` e os `settings.json`) poderiam ir parar num disco externo, numa pasta sincronizada ou compartilhada. Com um valor relativo, iriam para um caminho relativo ao diretório corrente. Não há perda de dados, mas o local é imprevisível e o usuário recebe a informação errada de onde procurar.
- Recomendação: o `install.sh` deve ignorar o ambiente para as variáveis internas da lib (`unset BACKUP_DIR` antes do `source`, ou a lib usar um nome próprio como `DOTFILES_BACKUP_DIR` e o padrão fixo). Os testes da lib que definem `BACKUP_DIR` deliberadamente continuam funcionando se a sobrescrita for feita só no `install.sh`. Adicionar um teste com `BACKUP_DIR` no ambiente.

**REV-018 — `_DOTFILES_COMMON_LOADED` herdado do ambiente quebra o instalador**

- Categoria: ROBUSTNESS
- Severidade: LOW
- Local: `install.sh` + guarda de `lib/common.sh:29`
- Evidência: P2, rc 127 sem alterar nada.
- Recomendação: `unset _DOTFILES_COMMON_LOADED` no `install.sh` antes do `source`, junto com a correção do REV-017. Pode entrar no mesmo teste.

**REV-019 — Aviso do `settings.json` no `--uninstall --dry-run` afirma que o arquivo "foi removido"**

- Categoria: UX
- Severidade: LOW
- Local: `install.sh`, aviso final do uninstall
- Evidência: P3. No dry-run nada é removido, mas a mensagem diz "foi removido".
- Recomendação: no dry-run, usar "seria removido". Cobrir com uma asserção no TEST-006 ou num teste de `--uninstall --dry-run`, que hoje não existe (P3 mostrou que funciona).

**REV-020 — Observações sem correção obrigatória**

- Categoria: INFO
- `sh install.sh` falha com código 2 (o mesmo de "uso inválido") e uma mensagem críptica do `dash`. Nada é alterado. O README (STEP-009) deve instruir `./install.sh` ou `bash install.sh`. Opcional: uma guarda no início (`[ -n "$BASH_VERSION" ] || { echo "use bash" >&2; exit 2; }`).
- Em `t_packages_chama_script`, a verificação "pacotes antes dos links" roda com `--dry-run`, em que nenhum link é criado, então não tem efeito. A ordem está coberta de fato pelo teste "--packages sem script" (P4). Opcional: remover a verificação sem efeito ou rodá-la sem `--dry-run`.

#### Arquitetura

- O `install.sh` só orquestra (parse → contrato → pacotes → itens → órfãos → resumo); a lógica de link continua na lib (ADR-006). As decisões estão justificadas na ADR-008.
- `prune_orphans` é conservador: diretórios dos itens selecionados, primeiro nível, alvo dentro do repo e inexistente. As mutações confirmaram cada guarda.
- O aviso de divergência ignora `*~`, coerente com o `.gitignore`. O falso positivo foi encontrado e corrigido pelo dry-run real.

#### Segurança e performance

- Segurança: as entradas (`--only`) são validadas contra uma lista fixa antes de virarem caminho de `source`; não há `eval`; os destinos continuam restritos ao HOME pela lib. O REV-017 é o único desvio, e pode levar arquivos com dados pessoais para um local inesperado.
- Performance: 29 itens, execução instantânea; o `diff -rq` por item só roda quando o destino não é link.

#### Riscos residuais

- RISK-002: mitigado, mas depende do REV-017 para o local do backup ser sempre o documentado.
- A migração real (29 links e 28 backups no dry-run real) continua condicionada à P-4 e à confirmação do `/config` (STEP-009).

#### Parecer final

**CHANGES_REQUESTED.** A implementação é sólida e os critérios de aceitação passam, mas o REV-017 (MEDIUM) faz o REQ-003 falhar silenciosamente num ambiente plausível do usuário. A correção é pequena (ignorar `BACKUP_DIR` e `_DOTFILES_COMMON_LOADED` herdados, com teste) e pode incluir o REV-019. Após a correção, nova revisão.

---

### Correção do RVW-010 (2026-12-11) — aguardando nova revisão

| Apontamento | Correção | Teste |
|---|---|---|
| REV-017 (MEDIUM) `BACKUP_DIR` herdado | `install.sh`: `unset BACKUP_DIR _DOTFILES_COMMON_LOADED` antes do `source` da lib. A lib não mudou: os testes da lib continuam podendo definir `BACKUP_DIR` | `t_rev017_ambiente_ignorado`: `BACKUP_DIR` absoluto fora do HOME e relativo → nada gravado fora; backup em `~/.dotfiles-backup/*/` com o conteúdo original |
| REV-018 (LOW) `_DOTFILES_COMMON_LOADED` herdado | mesmo `unset` | mesmo teste (as duas variáveis no ambiente ao mesmo tempo; rc 0) |
| REV-019 (LOW) aviso no dry-run | "seria removido / voltaria" no dry-run; "foi removido" só na execução real | `t_rev019_uninstall_dry_run`: snapshot idêntico, uma remoção listada por item, aviso no condicional, sem "foi removido" |
| REV-020 (INFO) `sh install.sh` | guarda POSIX antes do `set -o pipefail`: "execute com bash", código 2 | `t_rev020_sh`: código 2, mensagem, HOME intacto |
| REV-020 (INFO) verificação sem efeito | `t_packages_chama_script` agora também roda **sem** `--dry-run`: o script de pacotes recebe `DRY_RUN=0` e roda antes de o link existir; o link é criado depois | mutação "pacotes depois dos links" agora derruba também este teste |

Testes (local):

| Comando | Resultado |
|---|---|
| `shellcheck -x install.sh tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `./tests/test_install.sh` | 19 PASS (16 + 3 novos) |
| `./tests/test_common.sh` / `./tests/test_modules.sh` | 20 / 20 PASS |
| Mutações (controle 19/19) | 5 de 5 detectadas: sem `unset BACKUP_DIR`, sem `unset _DOTFILES_COMMON_LOADED`, aviso "foi removido" no dry-run, sem guarda contra `sh`, pacotes depois dos links |
| `bash install.sh --dry-run` no HOME real | rc 0; HOME e perfis inalterados; 29 links, 28 backups, 0 erros, stderr vazio |
| `$HOME` real após as suítes | inalterado |

---

### RVW-011 — Revisão da correção do RVW-010 (2026-12-11)

**Escopo:** correção de REV-017, 018, 019 e 020 no `install.sh` e em `tests/test_install.sh`, mais regressão do STEP-006.

**Limitação de independência:** mesma sessão de agente. Para compensar, a revisão repetiu as sondagens P1, P2, P3 e P5 com comandos próprios e acrescentou variações não cobertas pela correção: `DRY_RUN`/`REPO_DIR` herdados, `dash`, HOME ausente e execução a partir de outro diretório com `BACKUP_DIR` relativo.

| Verificação | Resultado |
|---|---|
| `shellcheck -x install.sh tests/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `test_install.sh` / `test_common.sh` / `test_modules.sh` executados a partir de `/` | 19/19, 20/20, 20/20 |
| P1': `BACKUP_DIR` absoluto fora do HOME **e** `_DOTFILES_COMMON_LOADED=1`; depois `BACKUP_DIR=rel` com cwd fora do HOME | rc 0 nas duas; 0 arquivos fora do HOME; 2 backups em `~/.dotfiles-backup/` → **REV-017 e REV-018 resolvidos** |
| P2': `DRY_RUN=1` e `REPO_DIR=/tmp` no ambiente | ignorados: instalação real, link para o repo verdadeiro |
| P3': `--uninstall --dry-run` | HOME inalterado; aviso "seria removido / voltaria" → **REV-019 resolvido** |
| P5': `sh` e `dash` | rc 2, "execute com bash", HOME intacto → **REV-020 resolvido** (`zsh` não está instalado; a guarda usa `BASH_VERSION`, que o zsh não define) |
| P6: `HOME` ausente | rc 1, "HOME inválido", nada alterado |
| Mutações da correção (relatadas na implementação) | 5/5; a mutação de ordem dos pacotes foi reproduzida nesta revisão no RVW-010 |

**Avaliação:**

- A correção é mínima e localizada no `install.sh`; a lib continua parametrizável pelos testes. O `unset` fica antes do `source`, exatamente onde precisa.
- O condicional do aviso no dry-run usa o mesmo `DRY_RUN` do script, sem estado novo.
- A guarda POSIX vem antes do `set -o pipefail` e usa só sintaxe `sh`. Correto.
- Os testes novos verificam o comportamento (local do backup, conteúdo, snapshot, código de saída) e não apenas mensagens.

**Apontamentos novos:** nenhum.

**Critérios de aceitação do STEP-006:**

| Critério | Resultado |
|---|---|
| TEST-001 a TEST-006 via `install.sh` | PASS |
| `--only tmux` não toca `~/.claude` | PASS |
| `--uninstall` sem links para o repo | PASS |
| REQ-002, 003 (agora também com `BACKUP_DIR` no ambiente), 004, 005, 006, 012, 017 | PASS |

**Riscos residuais:**

- REV-020 (INFO): o README deve instruir `./install.sh`/`bash install.sh` (STEP-009).
- Variáveis de ambiente genéricas do bash (`BASH_ENV`, funções exportadas que sobrescrevem `mv`/`ln`/`rm`) podem alterar qualquer script bash. Isso está fora do escopo e não é específico deste projeto.
- A migração real (29 links, 28 backups) continua condicionada à P-4 e à confirmação do `/config` (STEP-009).

**Parecer final: APPROVED.** Os apontamentos do RVW-010 foram resolvidos e verificados de forma independente, sem regressões. O STEP-007 está liberado.

---

## STEP-007 — Bootstrap de pacotes (apt + TPM)

- **Status da etapa:** APPROVED
- **Revisão:** RVW-012 — APPROVED (com recomendações REV-021 e REV-022)
- **Requisitos:** REQ-009, REQ-010 (RISK-005)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `packages/apt.txt` (novo) | `tmux git fzf zoxide curl shellcheck python3`, com comentários |
| `scripts/install-packages.sh` (novo) | fase 1: valida nomes, instala só os ausentes (`dpkg-query`), `sudo` só se não for root (erro claro sem `sudo`), clona o TPM se ausente; fase 2 (`--plugins`): exige `~/.tmux.conf`, roda o `install_plugins` do TPM. `DRY_RUN`, `PACKAGES_FILE` e `TPM_REPO` configuráveis; sem `apt-get`, mensagem com a lista para instalação manual; argumento inválido → 2 |
| `install.sh` | segunda fase (`--plugins`) depois dos links (ADR-009); texto do `--help`; o código de saída considera falha dos plugins |
| `tests/test_packages.sh` (novo) | 20 testes com stubs de `apt-get`, `dpkg-query`, `sudo`, `git` e `install_plugins` (nada é instalado de verdade) |
| `tests/test_install.sh` | o script falso do `t_packages_chama_script` distingue a fase 1 da fase 2 (o contrato mudou com a ADR-009) |
| `tests/container/test017_ubuntu.sh` (novo) | TEST-017 reproduzível em container (`ubuntu:24.04` por padrão), com o repo montado somente leitura |
| `docs/dev-workflow/DECISIONS.md` | ADR-009 |

### Testes executados

| Comando | Resultado |
|---|---|
| `shellcheck -x install.sh scripts/*.sh tests/*.sh tests/container/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `./tests/test_packages.sh` (host, usuário comum) | 20 PASS |
| `./tests/test_install.sh` / `test_common.sh` / `test_modules.sh` | 19 / 20 / 20 PASS |
| Cada suíte rodada isoladamente com snapshot de `~`, `~/.claude*`, `~/.tmux*` | nada mudou no HOME real |
| Mutações do script de pacotes e da fase 2 (controle 20/20) | 12 de 12 detectadas, depois de corrigir uma mutação inválida ("plugins antes dos links" movia só o `print_summary`; refeita movendo o bloco) |
| **TEST-017** `tests/container/test017_ubuntu.sh` (docker, `ubuntu:24.04` limpo, root) | **22/22 PASS**: dry-run não instala e lista os ausentes; instalação rc 0; os 7 pacotes instalados; TPM clonado; `tmux-wifi` instalado; `~/.tmux.conf` linkado; tmux carrega a config; bash interativo carrega o devenv; 2ª execução sem ações; as 4 suítes passam dentro do container (`test_packages` 20/20 como root). Repo do host intacto (`git status` e arquivos idênticos) |

Critérios de aceitação:

| Critério (ROADMAP) | Evidência | Resultado |
|---|---|---|
| `--dry-run --packages` lista os faltantes sem instalar | TEST-014 (stubs) + TEST-017 (container: "pacotes ausentes: tmux git fzf zoxide curl shellcheck python3" e nenhum pacote instalado depois) | PASS |
| Execução real em VM/container Ubuntu instala tudo e o TPM traz `tmux-wifi` | TEST-017 | PASS |

### Problemas encontrados e corrigidos durante a etapa

- Nome com espaço interno (`a b`) virava `ab` e era aceito → aparo só nas pontas; espaço interno é inválido.
- `--packages --dry-run` falhava na fase 2 (não há `~/.tmux.conf` no dry-run) → a fase 2 só descreve o que faria.
- TEST-014 esperava `sudo` mesmo como root (falhou no container) → teste ajustado; o script estava correto.
- O verificador do TEST-017 expandia `${Status}` dentro do `eval`. Isso dava falso FAIL nos pacotes e falso PASS no "dry-run não instala" → função `installed` + duas verificações de sanidade (pacote existente e inexistente).

### Pontos de atenção para o revisor

- TEST-017 roda como **root** no container (sem `sudo`). O caminho com `sudo` é coberto só pelos stubs (TEST-014, `t_instala_so_ausentes`).
- `install_plugins` do TPM consulta o servidor tmux (`tmux start-server; show-environment`). Na máquina do usuário isso fala com o servidor `default` existente, só para leitura de opções. Não foi executado no host (só com stub).
- O TEST-017 depende de rede (Docker Hub, mirrors apt, GitHub) e leva alguns minutos; não faz parte das suítes rápidas.
- A ADR-009 altera o `install.sh` aprovado no STEP-006 (fase 2 e código de saída).

### Riscos

- RISK-005 (rede/apt indisponível): falha antes dos links, sem alterar o HOME (`t_install_packages_falha_apt_nao_cria_links`); falha dos plugins depois dos links é reportada com o comando para repetir.

---

### RVW-012 — Parecer da revisão do STEP-007 (2026-12-11)

**Escopo:** `packages/apt.txt`, `scripts/install-packages.sh`, a fase `--plugins` do `install.sh`, `tests/test_packages.sh`, `tests/container/test017_ubuntu.sh`, o ajuste em `tests/test_install.sh` e a ADR-009. REQ-009, REQ-010; TEST-014, TEST-017; RISK-005.

**Limitação de independência:** mesma sessão de agente da implementação. Para compensar, a revisão cobriu a lacuna declarada pela implementação, o caminho com **`sudo` real**, num container próprio. Também testou o usuário sem `sudo`, variáveis herdadas do ambiente e o `--packages --dry-run` no HOME real, inspecionou o TPM e rodou uma mutação nova. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x install.sh scripts/*.sh tests/*.sh tests/container/*.sh lib/common.sh modules/*.sh` | sem avisos |
| `test_packages.sh` / `test_install.sh` / `test_common.sh` / `test_modules.sh` executados a partir de `/` | 20/20, 19/19, 20/20, 20/20 |
| `./install.sh --packages --dry-run` no **HOME real** | rc 0; HOME, `~/.tmux` e sockets do tmux inalterados; "todos os pacotes já estão instalados", "TPM já presente", `[dry-run] …/install_plugins` |
| Container `ubuntu:24.04`, **usuário comum com `sudo` NOPASSWD** (`su - dev -c '/repo/install.sh --packages'`) | rc 0; 7 pacotes instalados via `sudo`; TPM e `tmux-wifi` em `/home/dev/.tmux/plugins` com dono `dev`; 29 links, 1 backup (`.bashrc` do skel); **0 arquivos do root no HOME do usuário** |
| Mesmo container, usuário **sem** permissão de `sudo` | rc 1; `sudo` pede senha sem terminal → "apt-get update falhou"; HOME sem nenhum item novo |
| Repo do host após os containers | `git status` idêntico (montado somente leitura) |
| Inspeção do TPM: `install_plugins.sh` não chama `reload`/`source-file`; só `start-server; show-option/show-environment` (leitura) | sem efeito colateral no servidor tmux do usuário |
| P9: `PACKAGES_FILE` e `TPM_REPO` no ambiente + `./install.sh --packages --dry-run` | **ambos usados**: lista de outra ferramenta e clone de URL arbitrária → REV-021 |
| Mutação nova: plugins rodam mesmo com erro nos links (`elif false`) | **sobreviveu** em `test_packages` e `test_install` → REV-022 |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-009: `--packages` instala os pacotes da lista e clona o TPM se ausente | TEST-017 (root) + container com `sudo` (usuário comum) + stubs | PASS |
| REQ-010: plugins instalados pelo script | `tmux-wifi` instalado nos dois containers | PASS |
| Critério: `--dry-run --packages` lista os faltantes sem instalar | TEST-014, TEST-017, dry-run no HOME real | PASS |
| Critério: execução real em container Ubuntu instala tudo e o TPM traz o `tmux-wifi` | TEST-017 22/22 + execução com `sudo` | PASS |
| ADR-008 (falha antes dos links não altera o HOME) | `t_install_packages_falha_apt_nao_cria_links`; usuário sem `sudo` no container | PASS |
| ADR-009 (duas fases) | ordem apt → git → install_plugins verificada; mutação de ordem detectada | PASS |

#### Apontamentos

**REV-021 — `PACKAGES_FILE` e `TPM_REPO` herdados do ambiente passam pelo `install.sh`**

- Categoria: CONFIGURATION / SECURITY
- Severidade: LOW
- Local: `scripts/install-packages.sh` (`PACKAGES_FILE="${PACKAGES_FILE:-…}"`, `TPM_REPO="${TPM_REPO:-…}"`) chamado pelo `install.sh` sem limpar o ambiente
- Evidência: P9. Com as variáveis no ambiente, o `install.sh --packages` usaria a lista de outra ferramenta (instalada com `sudo`) e clonaria um repositório arbitrário, cujo `bin/install_plugins` seria executado em seguida.
- Impacto: é a mesma classe do REV-017, mas com nomes muito menos comuns. Um atacante com controle do ambiente já executa código, então o risco é de acidente, não de exploração. O dry-run mostra a lista e a URL, o que reduz a chance de passar despercebido.
- Recomendação: o `install.sh` chamar o script de pacotes sem essas variáveis (`env -u PACKAGES_FILE -u TPM_REPO …`), mantendo-as configuráveis só para quem chama o script diretamente (testes). Ou prefixar os nomes (`DOTFILES_PACKAGES_FILE`, `DOTFILES_TPM_REPO`). Teste: variáveis no ambiente + `install.sh --packages --dry-run` não usam os valores herdados. Pode entrar no STEP-008.

**REV-022 — Ramo "plugins não instalados: houve erros nos links" sem teste**

- Categoria: TEST
- Severidade: LOW
- Local: `install.sh`, `elif [[ "${COUNT_ERRORS}" -ne 0 ]]`
- Evidência: a mutação que remove o ramo sobrevive às duas suítes.
- Impacto: baixo. Se o ramo quebrar, os plugins rodam mesmo com erros nos links, o que tende a ser inofensivo quando o `~/.tmux.conf` foi linkado.
- Recomendação (STEP-008): teste com um erro de link forçado (ex.: `~/.claude-terminal` como arquivo) + `--packages` → `install_plugins` não chamado, aviso presente, código 1.

#### Arquitetura

- As duas fases (ADR-009) resolvem um problema real (o TPM lê `~/.tmux.conf`) sem violar a ADR-008. A alternativa foi justificada.
- O script de pacotes é coeso e independente da lib (pode ser chamado sozinho), com `DRY_RUN` próprio e códigos de saída consistentes (0/1/2).
- Os stubs no PATH tornam os testes rápidos, determinísticos e seguros (nada real é instalado). O TEST-017 em container fornece a evidência ponta a ponta. Os dois níveis se complementam.

#### Segurança e performance

- Segurança: a validação de nomes impede injeção de opções no `apt-get`. O `sudo` só é usado quando necessário e só para o `apt-get`. Os arquivos do usuário ficam com o dono certo (verificado). O TPM é clonado por HTTPS do repositório oficial. Único ponto: REV-021.
- Performance: só os pacotes ausentes são instalados (`dpkg-query`); a 2ª execução não chama o `apt`. O TEST-017 leva alguns minutos por depender de rede e fica fora das suítes rápidas, o que é adequado.

#### Riscos residuais

- RISK-005 (rede/apt): coberto. Falha antes dos links não altera o HOME; falha dos plugins é reportada com o comando para repetir.
- REV-021, REV-022 (LOW): encaminhados ao STEP-008.
- A migração real do HOME continua condicionada à P-4 e à confirmação do `/config` (STEP-009).

#### Parecer final

**APPROVED.** Os critérios foram verificados de forma independente, inclusive o caminho com `sudo` real e o usuário sem permissão, que a implementação não havia exercitado. REV-021 e REV-022 (LOW) não bloqueiam e foram encaminhados ao STEP-008. O STEP-008 está liberado.

---

## STEP-008 — Testes automatizados e lint

- **Status da etapa:** APPROVED
- **Revisão:** RVW-013 — APPROVED (com recomendações REV-023 a REV-025)
- **Requisitos:** REQ-014, REQ-015 (RISK-002)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `tests/run.sh` (novo) | shellcheck em todos os `.sh` + cada `tests/test_*.sh` com HOME/TMPDIR de controle vazios. Falha se sobrar algo neles. Aceita nomes de suíte; códigos 0/1/2 |
| `tests/test_security.sh` (novo) | TEST-012 (nomes proibidos e valores de segredo nos arquivos versionáveis), TEST-012b/c (o scanner detecta segredos e nomes plantados, e menções sem valor não disparam), exceções do `.gitignore` em `claude/` (REV-004, 21 caminhos ignorados e 11 permitidos) |
| `install.sh` | `run_pkg_script` chama o script de pacotes sem `PACKAGES_FILE`/`TPM_REPO` herdados (REV-021) |
| `tests/test_packages.sh` | integração do `install.sh` independente do conteúdo de `apt.txt`. Novos: variáveis herdadas ignoradas (REV-021) e erro nos links pula os plugins (REV-022). 22 testes |
| `tests/test_modules.sh` | TEST-008b/c derivam o alias esperado de `bash/devenv` (REV-012). TEST-010 usa `rmdir` só em `<perfil>/agents` (REV-014). TEST-007 explica quando o caminho do socket é longo demais |
| `tests/container/test017_ubuntu.sh` | passa a rodar o `tests/run.sh` |
| `docs/dev-workflow/DECISIONS.md` | ADR-010 |

### Testes executados

| Comando | Resultado |
|---|---|
| `tests/run.sh` (TMPDIR no scratchpad e `/tmp` padrão) | **rc 0**: shellcheck 14 arquivos; common 20, install 19, modules 20, packages 22, security 5 (86 testes, 0 falhas, 0 pulados) |
| HOME real (fora de `~/.claude*`) antes e depois do `run.sh` | inalterado |
| Comportamento do `run.sh` numa cópia do repo | suíte que escreve no HOME → rc 1 "arquivos fora do sandbox"; suíte que deixa lixo no TMPDIR → rc 1; suíte com falha → rc 1; `.sh` com aviso do shellcheck → rc 1; suíte desconhecida → rc 2 |
| Mutações (cópias do repo) | 10/10 detectadas: sem `env -u`; plugins com erro nos links; bashrc sem devenv; diretório extra vazio no módulo claude; scanner sem padrão `sk-ant`; scanner de nomes sem `history.jsonl`; `.gitignore` sem `/claude/*`; `.gitignore` sem a exceção do `settings.json`. Robustez: trocar o 1º alias do `devenv` mantém 20/20 |
| TEST-017 (`ubuntu:24.04` limpo, root) com o `run.sh` | 0 falhas. Repo do host intacto |

Critérios de aceitação:

| Critério (ROADMAP) | Evidência | Resultado |
|---|---|---|
| `./tests/run.sh` retorna 0 | execução final, rc 0 | PASS |
| Nenhum teste escreve fora do HOME temporário | HOME/TMPDIR de controle vazios após cada suíte (verificação comprovada pelo mutante que escreve no HOME); HOME real inalterado | PASS |
| REQ-014 (sem segredos; `.gitignore` + varredura) | TEST-012/012b/012c + teste das exceções | PASS |
| REQ-015 (shellcheck sem avisos; `set -euo pipefail`) | shellcheck nos 14 `.sh`; os executáveis usam `set -euo pipefail` (lib/módulos/helpers são carregados com `source` e herdam) | PASS |

### Problemas encontrados e corrigidos durante a etapa

- TEST-007 falhou no `run.sh` com "File name too long": o socket do tmux no TMPDIR aninhado passava de ~107 bytes. O `run.sh` usa nomes curtos e o teste agora dá uma mensagem clara.

### Pontos de atenção para o revisor

- A varredura usa `ls-files -co --exclude-standard`, que inclui arquivos não rastreados. Um arquivo local fora do `.gitignore` faz o teste falhar mesmo sem `git add`, o que é intencional.
- Os padrões de segredo cobrem Anthropic, GitHub, AWS e chaves privadas. Outros provedores não são detectados (a lista de nomes proibidos é a primeira barreira).
- `bash/bashrc` e `bash/devenv` não passam pelo shellcheck (não são `.sh`), como no ROADMAP. A sintaxe deles é coberta pelo TEST-008.
- O REV-004 tem duas partes: o teste das exceções foi feito aqui; a documentação fica no README (STEP-009).

---

### RVW-013 — Parecer da revisão do STEP-008 (2026-12-11)

**Escopo:** `tests/run.sh`, `tests/test_security.sh`, as correções REV-012/014/021/022 em `install.sh`, `tests/test_packages.sh` e `tests/test_modules.sh`, o ajuste do TEST-017 e a ADR-010. REQ-014, REQ-015; TEST-012, TEST-015; RISK-002.

**Limitação de independência:** mesma sessão de agente da implementação. A revisão compensou exercitando cenários que a implementação não testou: repositório sem `.git`, arquivo ilegível, falso positivo de nome, `set -euo pipefail` em cada executável e `.sh` ignorados no lint. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `tests/run.sh` a partir de `/` | rc 0, "OK: 5 suítes + shellcheck" |
| `set -euo pipefail` em todos os `.sh` executáveis | 9/9 |
| `.sh` ignorados pelo git entrando no lint | nenhum |
| Cópia do repo **sem `.git`** (ex.: download em zip) + `run.sh` | rc 0 e "OK", mas os 5 testes de segurança foram **pulados** → REV-023 |
| Segredo plantado em arquivo legível | detectado (`notas.txt:1`) |
| Segredo plantado em arquivo **ilegível** (`chmod 000`) | não detectado. Porém `git add` desse arquivo falha ("Permission denied"), então ele não pode ser versionado → REV-024 (INFO) |
| Skill com pasta `projects/` | TEST-012 falha (falso positivo, mas do lado seguro) → REV-025 |
| Reprodução das evidências da implementação (comportamento do run.sh em 5 cenários, 10 mutações, TEST-017) | conferidas no registro; o run.sh completo foi reexecutado aqui |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| `./tests/run.sh` retorna 0 | execução do revisor | PASS |
| Nenhum teste escreve fora do HOME temporário | HOME/TMPDIR de controle verificados após cada suíte (mutante "suíte escreve no HOME" detectado); `_guard_sandbox` por teste | PASS (limite: um caminho absoluto fixo no código de um teste não seria visto pelo controle; não há nenhum hoje) |
| REQ-014 | TEST-012/012b/012c + exceções do `.gitignore`; padrões por valor (N-1) | PASS |
| REQ-015 | shellcheck sem avisos nos 14 `.sh`; `set -euo pipefail` em 9/9 executáveis | PASS |
| Pendências encaminhadas (REV-012, 014, 021, 022, N-1, REV-004-teste) | código e mutações correspondentes | resolvidas |

#### Apontamentos

**REV-023 — Resumo do `run.sh` diz "OK" mesmo com testes pulados**

- Categoria: TEST / UX
- Severidade: LOW
- Local: `tests/run.sh`, bloco de resumo
- Evidência: numa cópia sem `.git`, as 5 verificações de segurança foram SKIP e o resumo final foi "OK: 5 suítes + shellcheck", rc 0.
- Impacto: quem olha só a última linha conclui que a varredura de segredos passou. O cenário mais provável é um diretório que não é clone do git, onde não há o que versionar; por isso o risco real é baixo.
- Recomendação: contar os SKIP das suítes (ex.: pela linha "N pulados") e mostrar "OK (N pulados)" no resumo. Opcional: `--strict` para tratar SKIP como falha. Pode entrar no STEP-009 ou depois.

**REV-024 — Erros de leitura são silenciados na varredura**

- Categoria: SECURITY / TEST
- Severidade: INFO
- Local: `tests/test_security.sh`, `scan_secrets` (`2>/dev/null` … `|| true`)
- Evidência: um arquivo ilegível com segredo não é detectado. Mas `git add` de arquivo ilegível falha, então ele não chega ao repo.
- Recomendação (opcional): tratar como falha um erro de leitura do grep (status 2), em vez de descartá-lo.

**REV-025 — Pastas `sessions/`, `projects/`, `todos/`… são proibidas em qualquer nível**

- Categoria: TEST
- Severidade: LOW
- Local: `tests/test_security.sh`, `FORBIDDEN_NAMES`
- Evidência: uma skill com a subpasta `projects/` faz o TEST-012 falhar.
- Impacto: falso positivo que falha do lado seguro, e a mensagem mostra o caminho. Pode confundir quando uma skill legítima usar esses nomes.
- Recomendação: restringir esses nomes de pasta à raiz de `claude/` e dos perfis (`^claude/(profiles/[^/]+/)?(sessions|projects|…)/`), que é onde o Claude Code os cria.

#### Arquitetura

- O `run.sh` é simples e ortogonal: não altera as suítes e acrescenta só o controle de isolamento e o lint. Os nomes curtos estão justificados (limite do socket Unix).
- `test_security.sh` segue o padrão das outras suítes (helpers, `run_test`, SKIP 77) e testa o próprio scanner (012b/c), o que evita a classe de falso-verde do TEST-011b.
- `run_pkg_script` concentra as duas chamadas ao script de pacotes, sem duplicação.

#### Segurança e performance

- Segurança: a varredura cobre a categoria de risco do projeto (credenciais do Claude Code e tokens comuns), com duas barreiras (nomes e valores). REV-024 e REV-025 são de baixo impacto.
- Performance: `run.sh` completo em cerca de 38 s no host, dominado pelos testes do bash interativo e do Claude Code real (TEST-016). Adequado para uso local.

#### Riscos residuais

- REV-023 e REV-025 (LOW) e REV-024 (INFO), não bloqueantes.
- Segredos de provedores fora da lista não são detectados pelo valor.
- O STEP-009 continua dependendo da P-4 e da confirmação do `/config`, que exigem autorização do usuário.

#### Parecer final

**APPROVED.** Os critérios do STEP-008 foram verificados por execução própria. As pendências encaminhadas pelas revisões anteriores foram resolvidas e cobertas por mutações. Os apontamentos novos são de baixo impacto. O STEP-009 está liberado.

---

## STEP-009 — README e migração desta máquina

- **Status da etapa:** APPROVED
- **Revisão:** RVW-014 — APPROVED (com REV-026 e a confirmação manual do `/config` pendente)
- **Requisitos:** REQ-011 (RISK-002, RISK-004); também REV-023, REV-025 e P-4

### Alterações

| Arquivo / ação | Conteúdo |
|---|---|
| `README.md` (novo) | máquina nova; módulos e destinos; opções e códigos de saída; backups e uninstall (incluindo o perfil sem `settings.json`); edição e o risco de `sed -i` (REV-011); escrita do Claude através do link; lista de permissão do `.gitignore` (REV-004); testes; estrutura; módulo novo; `./install.sh`/`bash install.sh` (REV-020) |
| `tests/run.sh` | resumo mostra testes pulados (REV-023) |
| `tests/test_security.sh` | pastas de estado proibidas só na raiz de `claude/` e dos perfis; TEST-012c cobre os dois lados (REV-025) |
| HOME real | `./install.sh` aplicado: 29 links, 28 backups em `~/.dotfiles-backup/20261211-110706-982743` |

### Evidências

| Verificação | Resultado |
|---|---|
| `tests/run.sh` | rc 0. Numa cópia sem `.git`: "OK: …, 5 teste(s) pulado(s)". Skill com subpasta `projects/` não falha; `claude/sessions/` e `claude/profiles/p/projects/` são detectados |
| **P-4** (autorizada): skill (diretório) e agent (arquivo) de teste linkados em `~/.claude-terminal`, sessão nova do `claude -p` | os dois códigos aleatórios devolvidos; atalhos de teste removidos em seguida |
| Dry-run da migração | rc 0, 0 divergentes, 0 erros; comparação própria de cada destino com o repo: 28 idênticos (diferença só em `*~`) e 1 ausente (`~/.claude-terminal/CLAUDE.md`) |
| Migração real | rc 0, 29 links, 28 backups; 2ª execução: 29 já corretos |
| Backup x repo (critério) | 28/28 idênticos, ignorando `*~`; 18 arquivos `*~` preservados no backup |
| Terminal novo (`env -i … bash -i`) | `alias claude-alt` definido, `parse_git_branch` função, PS1 definido |
| tmux | `source-file ~/.tmux.conf` rc 0 num servidor isolado (`-L mig-test`, encerrado). O servidor `default` (sessão `local`) não foi tocado |
| `claude` (default) e `claude-alt` (terminal) | os 7 `/dev-*` executam nos dois perfis. Verificação forte: primeira frase literal da seção "1. Objetivo" (3 no terminal, `/dev-release` no default); `/dev-inexistente` é recusado; os 3 agents aparecem nos dois perfis |

Critérios de aceitação:

| Critério | Resultado |
|---|---|
| TEST-018 registrado com evidência | PASS |
| TEST-016 | PASS via ADR-007/REV-016 (CLI). Confirmação pelo `/config` interativo deixada ao usuário (manual) |
| `diff` backup x repo vazio | PASS (exceto `*~`, fora do repo por decisão) |
| REQ-011 (README) | a revisar |

### Pontos de atenção para o revisor

- As skills `dev-*` têm `disable-model-invocation: true`: não aparecem na lista de skills do modelo (nem antes da migração). A verificação foi feita invocando os comandos. Os títulos ("Dev Code") seriam adivinháveis, por isso foi usado um trecho literal; dos 14 casos, 10 foram verificados só pelo título (4 do terminal no momento do limite de uso, 6 do default).
- A sessão tmux `local` continua com a config antiga carregada até o usuário recarregar; o conteúdo é idêntico.
- P-1 (`LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` no `.profile`) continua sem resposta e fora do escopo.

---

### RVW-014 — Parecer da revisão do STEP-009 (2026-12-11)

**Escopo:** `README.md`, REV-023/REV-025 (`tests/run.sh`, `tests/test_security.sh`), a execução da P-4 e a migração do HOME real. REQ-011; TEST-016, TEST-018; RISK-002, RISK-004.

**Limitação de independência:** mesma sessão de agente da implementação. Compensado com verificações próprias do estado real da máquina e do repo. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| Os 29 destinos do HOME real | todos links para o repo, nenhum quebrado |
| `settings.json` dos dois perfis depois de sessões do Claude | continuam links; conteúdo do repo idêntico ao do backup (nenhuma deriva) |
| Dados pessoais/caminhos da máquina (`/home/dev`, e-mail) nos arquivos versionáveis fora de `docs/` | nenhum |
| `git status` | só o `README.md` modificado, mais os diretórios novos não rastreados → REV-026 |
| `./install.sh --uninstall --dry-run` no HOME real | 29 links seriam removidos, 0 erros, backups intactos; confere com o README ("não restaura", perfil sem `settings.json`) |
| `tests/run.sh` | rc 0: shellcheck + 20, 19, 20, 22 e 5 testes |
| Caminhos e testes citados no README (`run.sh`, `test017_ubuntu.sh`, `t_gitignore_excecoes_claude`…) | todos existem |

#### Verificação de requisitos e critérios

| Item | Evidência | Resultado |
|---|---|---|
| REQ-011 (README) | cobre instalação, módulos, opções, backup/uninstall, edição (REV-011), `.gitignore` (REV-004), testes e `sh` vs `bash` (REV-020); afirmações conferidas com o comportamento real | PASS |
| TEST-018: terminal, tmux, `claude`, `claude-alt` | `bash -i`, `source-file` em servidor isolado, 7 `/dev-*` nos dois perfis, agents nos dois | PASS (ver REV-027) |
| `diff` backup x repo vazio | 28/28 idênticos, exceto os `*~` (fora do repo por decisão) | PASS |
| TEST-016 | aceito via CLI (ADR-007/REV-016); o `/config` interativo não foi executado | PASS com ressalva (manual do usuário) |
| P-4 | skill e agent com códigos aleatórios lidos via symlink por sessão nova; remoção dos atalhos de teste confirmada | PASS |
| REV-023 / REV-025 | testes e mutações da etapa anterior; `run.sh` rc 0 | resolvidos |

#### Apontamentos

**REV-026 — `README.md` do commit inicial foi sobrescrito sem leitura prévia**

- Categoria: PROCESS
- Severidade: INFO
- Evidência: `git status` mostra ` M README.md`; o original (`HEAD`) tinha só `# linux-config` (15 bytes), mantido como título.
- Impacto: nenhum conteúdo perdido, e o commit inicial guarda a versão antiga. A implementação só relatou "arquivo atualizado". O ROADMAP previa criar o README, mas o arquivo já existia.
- Recomendação: antes de gravar num caminho, verificar com `git ls-files` se ele já é rastreado. Nenhuma ação sobre o conteúdo.

**REV-027 — Parte da evidência do TEST-018 é fraca**

- Categoria: TEST
- Severidade: INFO
- Evidência: 10 dos 14 `/dev-*` foram verificados só pelo título H1, que dá para deduzir do nome do comando; 4 pelo trecho literal da seção "1. Objetivo". O mecanismo em si (skills por symlink) é provado pela P-4 com código aleatório, e o `/dev-inexistente` é rejeitado.
- Impacto: baixo. As skills são links para o mesmo diretório, e a P-4 prova que o Claude os segue.
- Recomendação: nenhuma obrigatória. O uso normal das skills a partir de agora é a confirmação contínua.

#### Arquitetura, segurança e performance

- O README descreve a arquitetura real e ensina a estender (módulo novo, skill nova, exceção do `.gitignore`).
- Segurança: nenhum arquivo de credencial foi linkado, e os backups ficam no HOME, fora do repo. A varredura de segredos passa.
- Performance: não aplicável.

#### Riscos residuais

- **Confirmação manual pendente (usuário):** mudar uma opção pelo `/config` num `claude-alt` e conferir que `~/.claude-terminal/settings.json` continua link e que a mudança aparece no `git diff`. Se o link for substituído, a ADR-007 volta ao `/dev-planning`. O CLI já foi verificado nessa versão (2.1.345).
- A sessão `local` do tmux segue com a config antiga carregada até ser recarregada.
- Ferramentas que substituem o arquivo (`sed -i`) quebram o link; o `install.sh` avisa e o README documenta (REV-011).
- P-1 (`LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` no `.profile`) segue fora do escopo.
- Proposta ao `/dev-planning`: reclassificar o RISK-001 (settings.json: probabilidade 3 → 1) e ampliá-lo para os demais arquivos linkados.

#### Parecer final

**APPROVED.** Os critérios do STEP-009 estão verificados por evidência própria. A máquina está migrada e consistente, e o README bate com o comportamento real. Restam a confirmação manual do `/config` e os pontos informativos acima, todos não bloqueantes.

---

## STEP-010 — `install.sh --check` (diagnóstico somente leitura)

- **Status da etapa:** APPROVED
- **Revisão:** RVW-015 — CHANGES_REQUESTED (REV-028 a REV-031); RVW-016 — APPROVED (REV-032 INFO)
- **Requisitos:** REQ-018 (Emenda 2; reforça REQ-002 e REQ-016; trata o RISK-001b; RISK-007; ADR-011)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `lib/common.sh` | `content_matches` (extraído do `warn_if_diverged`, que o reutiliza); `_is_repo_orphan` (critério único de órfão, usado pelo `prune_orphans` e pelo `check_orphans`); `check_item` (7 estados, sem `mkdir/mv/ln/rm`), `check_orphans`, `check_problem_count`, `print_check_summary`; contadores `CHECK_COUNT` |
| `install.sh` | flag `--check`, ajuda, incompatibilidade com `--uninstall`/`--packages` (rc 2), ramo do diagnóstico (itens → órfãos → resumo → rc 0/1) antes do prune |
| `tests/test_common.sh` | +6 testes (estados de arquivo e diretório, erros, órfãos e prune com o mesmo critério, não escreve, `content_matches`) |
| `tests/test_install.sh` | +5 testes (TEST-019 a TEST-022: instalação íntegra, cenários reais com `sed -i`, HOME vazio e skill nova, somente leitura com stubs, argumentos) |
| `README.md` | seção "Verificar o estado" com a tabela de estados e o que fazer |

### Testes executados

| Comando | Resultado |
|---|---|
| `tests/run.sh` (shellcheck 14 arquivos + 5 suítes) | rc 0: common 26, install 24, modules 20, packages 22, security 5 (97 testes, 0 falhas) |
| `./install.sh --check` no HOME real | rc 0; 29 OK, demais estados 0 |
| Somente leitura no HOME real | snapshot de `~/.dotfiles-backup`, `~`, skills e agents idêntico antes/depois |
| Mutações (cópia do repo, controle 26/24) | **12/12 detectadas**: `content_matches` sempre casa; sem `-x '*~'`; qualquer link é OK; QUEBRADO vira LINK_OUTRO; `--check` cria diretório; rc sempre 0; `--check --uninstall` aceito; `check_orphans` remove o link; AUSENTE não contado; tipos diferentes casam; órfão sem a checagem do repo; `--check` ignora órfãos. A mutação 1 também derrubou os testes do aviso de divergência (REV-011), o que cobre a refatoração |
| Container (TEST-017) | **não reexecutado** nesta etapa (rede e minutos); a suíte nova roda no `run.sh` que ele chama |

Critérios de aceitação (ROADMAP):

| # | Critério | Evidência | Resultado |
|---|---|---|---|
| 1 | HOME recém-instalado: rc 0 e tudo OK | TEST-019 | PASS |
| 2 | Cada estado reportado com rc 1 | TEST-020 (lib e integração) | PASS |
| 3 | Não altera nada; não cria `~/.dotfiles-backup/` | TEST-021: snapshot, stubs de `mv/ln/rm/mkdir/cp/…` que falham e registram, ausência do diretório | PASS |
| 4 | `--only`; `--check --uninstall/--packages` → 2 | TEST-022 | PASS |
| 5 | Esta máquina: rc 0 com 29 OK; `sed -i` apontado | HOME real: 29 OK; o `sed -i` foi simulado em HOME de teste (TEST-020), nunca no real | PASS |
| 6 | `tests/run.sh` rc 0 | acima | PASS |

### Pontos de atenção para o revisor

- A saída dos problemas vai para o **stderr** (`log_warn`, convenção da lib); os `OK` e o resumo vão para o stdout. Quem canaliza só o stdout não vê os problemas, mas vê o resumo e o código de saída.
- O estado `ERRO` incrementa `COUNT_ERRORS` e conta no total de problemas; origem de módulo inexistente vira `ERRO`, não `AUSENTE`.
- `ARQUIVO_IGUAL` usa o mesmo critério do `warn_if_diverged` (ignora `*~`); um arquivo que difere só em permissões (por exemplo `chmod`) é considerado igual.
- Links com alvo **relativo** igual à origem não são reconhecidos como `OK` (o instalador sempre cria links absolutos); aparecem como `LINK_OUTRO`.
- Efeito colateral aceito: refatoração de `warn_if_diverged` e `prune_orphans` (comportamento preservado; cobertos por REV-011/REV-013 e pelas mutações).
- A reclassificação formal do RISK-001b deve esperar a revisão.

---

### RVW-015 — Parecer da revisão do STEP-010 (2026-12-11)

**Escopo:** `lib/common.sh` (`content_matches`, `_is_repo_orphan`, `check_item`, `check_orphans`, `check_problem_count`, `print_check_summary`), `install.sh` (`--check`), `tests/test_common.sh`, `tests/test_install.sh`, README. REQ-018; TEST-019 a TEST-022; RISK-007; ADR-011.

**Limitação de independência:** mesma sessão de agente da implementação. Compensado com sondas de borda que a implementação não exercitou. Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x` em todos os `.sh` | sem avisos |
| `tests/run.sh` | rc 0 (common 26, install 24, modules 20, packages 22, security 5) |
| `./install.sh --check` no HOME real | rc 0; `~/.dotfiles-backup` intacto |
| P1: pai do destino é arquivo (`~/.claude-terminal` arquivo) | `--check` rc 1 com 26 `AUSENTE` e 0 erros; o `./install.sh` que ele recomenda termina com **13 erros** → REV-029 |
| P2: edição **não commitada** em `bash/devenv` (cópia do repo) + `test_install.sh` | **falha**: "TEST-020 cenários reais: o repo foi alterado" (23 passaram, 1 falhou) → REV-028 |
| P3: cópia sem `.git` | o mesmo teste passa por vácuo (`git status` falha e é silenciado) → REV-028 |
| P4: diretório de destino sem permissão de leitura | classificado `ARQUIVO_DIFERENTE` com instrução de `diff`/copiar → REV-030 |

#### Verificação de requisitos e critérios

| Critério | Evidência | Resultado |
|---|---|---|
| 1. HOME instalado: rc 0, tudo OK | TEST-019; HOME real: 29 OK | PASS |
| 2. Cada estado, rc 1 | TEST-020 (lib e integração); estados conferidos nas sondas | PASS |
| 3. Não altera nada; sem `~/.dotfiles-backup/` | TEST-021 (snapshot, stubs falhando) + sonda no HOME real; mutações `mkdir` e `rm` detectadas | PASS |
| 4. `--only`; `--check --uninstall/--packages` → 2 | TEST-022 | PASS |
| 5. Esta máquina rc 0 com 29 OK | confirmado | PASS |
| 6. `tests/run.sh` rc 0 | confirmado, **mas** depende de a árvore estar limpa em `tmux/` e `bash/` (REV-028) | PASS com defeito de teste |

#### Apontamentos

**REV-028 — TEST-020 depende do estado do repositório (git) e é vácuo sem `.git`**

- Categoria: TEST
- Severidade: **MEDIUM**
- Local: `tests/test_install.sh`, `t020_check_cenarios_reais` (última asserção: `git -C "${REPO_ROOT}" status --porcelain tmux bash`)
- Evidência: P2 e P3. Com qualquer edição não commitada em `tmux/` ou `bash/`, o teste falha mesmo com o código correto. Sem `.git`, `git status` falha e o `2>/dev/null` faz a asserção passar sem verificar nada.
- Impacto: editar o `tmux.conf`, o `bashrc` ou o `devenv` e rodar `tests/run.sh` antes de commitar é exatamente o fluxo normal deste repositório (o README o recomenda). Nesse fluxo a suíte fica vermelha sem defeito real; e fora do git a asserção deixa de proteger. Fere o critério "testes sem dependência de estado externo" e repete a classe do REV-015.
- Recomendação: não usar o git. Calcular um hash dos arquivos de origem que o teste poderia atingir (`tmux/`, `bash/`, `claude/`) antes e depois e comparar (por exemplo `snapshot "${REPO_ROOT}/tmux"`), ou, melhor, rodar o cenário numa cópia do repo (`copy_repo`). Teste de regressão: o mesmo teste com uma edição não commitada deve continuar passando.

**REV-029 — `--check` indica `./install.sh` para destinos que a instalação não conseguiria criar**

- Categoria: FUNCTIONAL
- Severidade: LOW
- Local: `lib/common.sh`, `check_item` (ramo `AUSENTE`)
- Evidência: P1. Quando algum ancestral do destino existe e não é diretório (arquivo comum), o `--check` mostra `AUSENTE … rode ./install.sh` e o instalador falha com 13 erros.
- Impacto: baixo (situação rara), mas a dica leva a uma execução que falha. É o tipo de "falso OK de tratamento" que o RISK-007 antecipa.
- Recomendação: em `AUSENTE`, subir pelos ancestrais até o primeiro existente e, se ele não for diretório, reportar `ERRO` ("ancestral não é diretório"). Teste: `~/.claude-terminal` como arquivo → `ERRO`, rc 1.

**REV-030 — Destino ilegível é classificado como `ARQUIVO_DIFERENTE`**

- Categoria: FUNCTIONAL
- Severidade: INFO
- Local: `lib/common.sh`, `content_matches`
- Evidência: P4. `diff`/`cmp` retornam 2 (erro de leitura) e o código os trata como "difere".
- Impacto: dica enganosa (copiar mudanças do repo), em caso raro.
- Recomendação (opcional): distinguir o status 2 e reportar `ERRO` de leitura.

**REV-031 — Problemas do `--check` saem pelo stderr**

- Categoria: UX
- Severidade: LOW
- Local: `lib/common.sh`, `_check_report` (usa `log_warn`)
- Evidência: apontado pela implementação. `./install.sh --check | grep -v OK` ou `| less` não mostram nenhum problema, só os `OK` e o resumo.
- Impacto: num comando de diagnóstico, os problemas são a saída principal; o uso em pipeline engana (o código de saída segue correto).
- Recomendação: em `--check`, imprimir os estados no stdout (por exemplo, uma variante de `log_warn` para stdout), mantendo erros reais (`ERRO`) no stderr. Ajustar os testes que leem `err`.

#### Arquitetura, segurança e performance

- Arquitetura: a decisão da ADR-011 se sustenta. Uma única enumeração de itens, contrato dos módulos intacto, helpers de comparação e de órfão compartilhados com o instalador (a refatoração está coberta: a mutação do `content_matches` derruba também os testes REV-011).
- Segurança: o `--check` só imprime caminhos, não lê conteúdo além do `diff`/`cmp`, e as mutações de escrita (`mkdir`, `rm`) foram detectadas pelos testes e verificadas no HOME real. Sem achados.
- Performance: 29 destinos e poucos diretórios, tempo desprezível.

#### Riscos residuais

- RISK-007: mitigado (12 mutações detectadas, somente leitura provado). Os pontos REV-029/030 são os falsos-OK que restam.
- RISK-001b: a reclassificação fica para depois da aprovação do STEP-010.
- TEST-017 em container não foi reexecutado após esta etapa (a suíte nova roda via `run.sh`).

#### Incidente durante a revisão

A sonda P4 aplicou `chmod 000` num caminho de um HOME de teste que era um **link** para `claude/skills/dev-code` do repositório real; o `chmod` seguiu o link e o diretório real ficou sem permissões por alguns minutos (as skills dos dois perfis apontam para ele). Detectado pelo aviso do `git status`, restaurado para `775` (igual aos diretórios vizinhos) e revalidado (`tests/run.sh` rc 0; conteúdo idêntico em `~/.claude-terminal`). Nenhum conteúdo foi alterado. Lição: sondas de permissão devem usar cópias, nunca links para o repositório.

#### Parecer final

**CHANGES_REQUESTED.** A funcionalidade está correta e bem testada, e os 6 critérios de aceitação foram verificados. Porém o REV-028 (MEDIUM) torna `tests/run.sh` vermelho sempre que há edição não commitada em `tmux/` ou `bash/`, o fluxo normal de uso do repositório. Corrija o REV-028 e, de preferência, REV-029 e REV-031; REV-030 é opcional. Depois, nova revisão.

---

### Correção da RVW-015 (STEP-010, 2026-12-11)

| Apontamento | Correção | Evidência |
|---|---|---|
| **REV-028** (MEDIUM) | `t020_check_cenarios_reais` deixa de usar `git status`; compara o snapshot (caminho, tipo, alvo e hash) de `tmux/`, `bash/` e `claude/` antes e depois (`repo_sources_snapshot`) | Sondas que reprovaram repetidas: cópia com edições não commitadas em `bash/devenv` e `tmux/tmux.conf` → 25/25; cópia sem `.git` → 25/25 (e agora a asserção não é vácua). Mutação: `sed -i --follow-symlinks` no cenário (escreve no repo) → o teste **falha** |
| **REV-029** (LOW) | `check_item`: no ramo `AUSENTE`, sobe até o primeiro ancestral existente; se não for diretório (arquivo comum ou link quebrado), reporta `ERRO` ("não pode ser criado: … não é um diretório"), rc 1 | `t020c_check_erros` (+2 casos e o caso de ancestral criável, que continua `AUSENTE`) e `t020c_check_ancestral_arquivo` (integração; também confirma que o `install.sh` falha no mesmo estado). Mutações: sem a checagem e `-d`→`-e` detectadas |
| **REV-031** (LOW) | `_check_report` imprime os estados no stdout; só `ERRO` (via `_fail`) vai ao stderr. README atualizado | Teste de integração: stdout com os estados e stderr vazio (sem `ERRO`). Mutação (estados de volta ao stderr) detectada. No HOME real: 29 `[ok]` no stdout, stderr vazio |
| REV-030 (INFO) | não tratado (opcional) | — |

Verificações: `shellcheck` sem avisos; `tests/run.sh` rc 0 (common 26, install 25, modules 20, packages 22, security 5 = 98 testes); `./install.sh --check` no HOME real rc 0 com 29 `OK`, backups intactos; `claude/skills/dev-code` com `775`.

Pontos de atenção para a nova revisão:
- O estado `ERRO` por ancestral conta em `COUNT_ERRORS` e no total de problemas, como os outros `ERRO`.
- A mensagem de `ERRO` sai no stderr (via `_fail`) e o estado é contado em `CHECK_COUNT[ERRO]`; o resumo (stdout) mostra a contagem.
- O ROADMAP/ADR-011 não mencionam fluxos de saída nem o ancestral; a descrição do estado `ERRO` no STEP-010 ("origem inexistente, destino fora do HOME etc.") continua válida e o caso novo é um "etc.".

---

### RVW-016 — Reavaliação do STEP-010 após as correções (2026-12-11)

**Escopo:** correções de REV-028, REV-029 e REV-031 (`tests/test_install.sh`, `tests/test_common.sh`, `lib/common.sh`, README) e regressão do que já estava aprovado. REQ-018; TEST-019 a TEST-022; RISK-007; ADR-011.

**Limitação de independência:** mesma sessão de agente da implementação. Compensado com sondas novas, todas em **cópias** do repositório e em HOME de teste (consequência do incidente da RVW-015). Agentes especializados não foram acionados.

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x` em todos os `.sh` | sem avisos |
| `tests/run.sh` | rc 0: common 26, install 25, modules 20, packages 22, security 5 (98 testes) |
| REV-028: cópia com edição **não commitada** em `bash/devenv`; cópia **sem `.git`** | `test_install.sh` 25/25 nas duas |
| REV-029: HOME vazio; `~/.claude` como link para diretório válido; `~/.claude` em loop de links | ancestrais criáveis e links para diretório continuam `AUSENTE` (ERRO=0); o loop vira `ERRO` (13), como esperado |
| REV-031: `./install.sh --check --only tmux \| grep AUSENTE` e bytes no stderr | os estados aparecem no pipeline; stderr com 0 bytes |
| Regressão do `install.sh` (refatoração de `warn_if_diverged`/`prune_orphans`) | 2ª execução: 0 criados, 29 corretos; as suítes REV-011/REV-013 passam |
| Repo antes e depois das sondas e dos testes (arquivos, tamanhos, permissões, datas) | idêntico; `claude/skills/dev-code` com `775` |
| TEST-017 (container `ubuntu:24.04` limpo, root) com a suíte nova | 0 falhas; repo do host intacto |

#### Verificação dos apontamentos da RVW-015

| Apontamento | Resultado |
|---|---|
| REV-028 (MEDIUM) | **Resolvido.** O teste não depende mais do git, passa com edição não commitada e sem `.git`, e a asserção deixou de ser vácua (a mutação que escreve no repo é detectada, conforme a implementação; a verificação independente foi feita com as duas sondas de cópia acima) |
| REV-029 (LOW) | **Resolvido.** Ancestral que é arquivo ou link quebrado/em loop → `ERRO`; ancestral criável → `AUSENTE`; o teste de integração confirma que o `install.sh` falha no mesmo estado |
| REV-031 (LOW) | **Resolvido.** Estados no stdout, `ERRO` no stderr; README coerente |
| REV-030 (INFO) | Não tratado (opcional); permanece como observação |

#### Apontamentos novos

**REV-032 — `--check` não detecta ancestral sem permissão de escrita**

- Categoria: FUNCTIONAL
- Severidade: INFO
- Local: `lib/common.sh`, `check_item` (ramo `AUSENTE`)
- Evidência: com `~/.claude` em `chmod 500`, o `--check` reporta 26 `AUSENTE` e 0 `ERRO`, mas o instalador não conseguiria criar os links.
- Impacto: baixo. O `install.sh --dry-run` já avisa falta de permissão (REV-010), e o caso é raro num HOME próprio.
- Recomendação (opcional): reaproveitar `warn_if_not_writable`-style (`-w` no ancestral) e reportar `ERRO`. O mesmo vale para REV-030 (destino ilegível).

#### Arquitetura, segurança e performance

- Sem mudança desde a RVW-015: uma única enumeração de itens (ADR-011), helpers compartilhados, `--check` somente leitura (provado por snapshot, stubs e pelo HOME real), saída só com caminhos. Sem achados de segurança ou performance.

#### Riscos residuais

- RISK-007: mitigado. Restam como falsos-OK raros os REV-030 e REV-032 (INFO).
- RISK-001b: com o STEP-010 aprovado, a detecção passa a ser sob demanda e de baixo custo. A reclassificação formal fica para o `/dev-planning` (sugestão: P=3 → 2, resultando em 4, LOW, se o usuário passar a usar `--check` antes de commitar; a decisão é do usuário).
- Pendências manuais do usuário: confirmar o `/config` (RISK-001a) e recarregar o tmux.
- A versão `v0.1.0` não inclui o `--check`: ele entra na próxima versão (CHANGELOG ainda sem a seção `Unreleased`).

#### Parecer final

**APPROVED.** As três correções foram verificadas de forma independente, a funcionalidade atende aos 6 critérios e não há regressões. REV-030 e REV-032 são INFO e não bloqueiam.


---

## STEP-011 — `--check`: destino ilegível e diretório sem permissão de escrita

- **Status da etapa:** APPROVED
- **Revisão:** RVW-017 — APPROVED (REV-033 LOW; REV-034 INFO)
- **Requisitos:** REQ-019 (Emenda 4; trata REV-030 e REV-032; RISK-008)

### Alterações

| Arquivo | Conteúdo |
|---|---|
| `lib/common.sh` | `content_compare` (0 igual, 1 diferente, 2 ilegível); `content_matches` passa a usá-lo (contrato igual); `_nearest_existing_dir` e `_dir_is_writable` (`-d`, `-w`, `-x`), usados por `warn_if_not_writable` (dry-run) e `check_item`; `check_item` reestruturado (calcula o estado e, para todo estado diferente de `OK`, valida o ancestral: não é diretório → `ERRO`; sem `w`/`x` → `ERRO`); ilegível → `ERRO` sem a dica de `diff`; `_check_erro` |
| `tests/helpers.sh` | `chmod_safe` (RISK-008: só arquivo/diretório real, não link, com caminho resolvido dentro do HOME de teste); a limpeza do `run_test` passa a `chmod -R u+rwx` (restaura até diretórios `000` antes do `rm`) |
| `tests/test_common.sh` | +4 testes: TEST-023 (`content_compare` e ilegível), TEST-024 (pai sem escrita nos 5 estados, `500` e `600`, e o controle com `OK`) e `warn_if_not_writable` (inclui sem `x` e ancestral ausente criável) |
| `tests/test_install.sh` | +2 testes: TEST-024 de integração (`--check` e `install.sh` real falham no mesmo estado; permissão corrigida volta aos estados originais; permissões e hashes do repo idênticos) e TEST-025 (`chmod_safe` recusa link para o repo, link dentro de diretório real, pai link e caminho fora do HOME) |
| `README.md` | linha do estado `ERRO` |

Nenhum teste existente foi alterado (0 linhas removidas em `tests/test_*.sh`).

### Decisões tomadas na implementação

- `warn_if_not_writable` agora trata como existente um link quebrado e passa a avisar quando o ancestral não é diretório gravável; antes, um arquivo no caminho passava sem aviso no dry-run. Mudança pequena e coerente com o `--check`.
- `ERRO` de leitura vale para origem ilegível também (a mensagem fala em "não foi possível ler <destino>").
- Limitações (do planejamento): sistema de arquivos somente leitura, `chattr +i` e ACLs não são detectados; os `ERRO` de permissão não cobrem os **órfãos** (a poda precisaria de escrita no diretório).

### Testes executados

| Comando | Resultado |
|---|---|
| `shellcheck -x` em todos os `.sh` | sem avisos |
| `tests/run.sh` | rc 0: common 30, install 27, modules 20, packages 22, security 5 (104 testes) |
| Vermelho antes do código | 4 falhas em `test_common` e 1 em `test_install` (os testes novos), 0 nos antigos |
| `./install.sh --check` no HOME real | rc 0, 29 `OK`, stderr vazio, `~/.dotfiles-backup` intacto |
| Permissões e hashes de `claude/`, `tmux/`, `bash/` do repo | idênticos antes e depois (incluindo `claude/skills/dev-code` em `775`) |
| Mutações (cópia do repo, sem `.git`) | **10/11 detectadas**: ilegível volta a "diferente"; rc 2 tratado como igual; sem a checagem de escrita; checagem só no `AUSENTE`; checagem também no `OK`; sem `-x`; dry-run só com `-w`; link quebrado como ancestral ignorado; `chmod_safe` sem guarda do HOME; `check_item` escrevendo (touch). A não detectada (tirar só a guarda `! -L` do `chmod_safe`) é **mutante equivalente**: o `realpath` resolve o link para fora do HOME e a guarda seguinte barra do mesmo jeito |
| Container (TEST-017, `ubuntu:24.04`, root) | 0 falhas; os testes de permissão não verificam nada como root (root ignora permissões). *Correção da RVW-017:* em `test_common` eles saem com 0 e contam como **PASS**, não como SKIP (REV-033); em `test_install` são SKIP de verdade |

### Critérios de aceitação (ROADMAP, STEP-011)

| # | Critério | Evidência | Resultado |
|---|---|---|---|
| 1 | `content_compare` 0/1/2; `content_matches` igual ao anterior | `t023_content_compare` | PASS |
| 2 | Ilegível → `ERRO` sem dica de cópia; legível e diferente segue `ARQUIVO_DIFERENTE` | `t023b_check_destino_ilegivel` (diretório `000`, subdiretório `000`, arquivo `000` e o controle) | PASS |
| 3 | Pai sem escrita/`x` → `ERRO` em todo estado que manda rodar o `install.sh`; o instalador real também falha | `t024_check_pai_sem_escrita`, `t024c_check_pai_sem_escrita_integracao` | PASS |
| 4 | `--dry-run` avisa e cobre o caso sem `x` | `t024b_warn_if_not_writable` | PASS |
| 5 | Não-regressão: TEST-021 e testes REV-011/013/029 sem edição | `run.sh` rc 0 com os testes antigos inalterados | PASS |
| 6 | `tests/run.sh` rc 0 e `--check` real 29 `OK` | acima | PASS |

### Riscos conhecidos e pontos de atenção para a revisão

- **RISK-008:** os testes de permissão só rodam fora de root, e todos os `chmod` passam por `chmod_safe`. Conferir se algum `chmod` direto restou nos testes novos (não há) e que a limpeza do `run_test` não deixa diretórios sem permissão.
- A reestruturação do `check_item` mexeu em todos os ramos; os testes do STEP-010 (TEST-019 a 022 e REV-028/029/031) passam sem edição.
- `ERRO` esconde o estado original enquanto a permissão estiver errada (decisão confirmada na Emenda 4).
- O container não exercita as permissões (root); rodar a suíte como usuário comum, o que o `run.sh` local já faz.


---

### RVW-017 — Parecer da revisão do STEP-011 (2026-12-11)

**Escopo:** `lib/common.sh` (`content_compare`, `content_matches`, `_nearest_existing_dir`, `_dir_is_writable`, `warn_if_not_writable`, `check_item`, `_check_erro`), `tests/helpers.sh` (`chmod_safe`, limpeza do `run_test`), `tests/test_common.sh`, `tests/test_install.sh`, README. REQ-019; TEST-023 a TEST-025; RISK-008; Emenda 4.

**Limitação de independência:** mesma sessão de agente da implementação; agentes especializados não foram acionados. Compensado com sondas novas, todas em **cópias** do repositório e em HOMEs de teste, comparando o `--check` com o que o instalador real faz (lição da RVW-015).

#### Testes executados pelo revisor

| Verificação | Resultado |
|---|---|
| `shellcheck -x` em todos os `.sh` | sem avisos |
| `tests/run.sh` (uid 1000) | rc 0: common 30, install 27, modules 20, packages 22, security 5 (104 testes) |
| Diff | `lib/common.sh`, `tests/helpers.sh`, `tests/test_*.sh` e README; nenhum teste existente editado (0 linhas removidas) |
| `test_common.sh` e `test_install.sh` **como root** (container `ubuntu:24.04`, repo montado somente leitura) | `test_common`: 30 passaram, 0 SKIP → os 4 testes novos de permissão contam como PASS sem verificar nada (REV-033). `test_install`: 25 passaram, 2 pulados (correto) |
| P3: `chmod -R u+rwx` da limpeza com um link para diretório fora do sandbox (modo 500) | alvo continua 500: a limpeza **não segue links** |
| P4: diretório de destino `555` (pai gravável): `--check` x `install.sh` | `--check`: `ARQUIVO_IGUAL` ("rode ./install.sh (sem perda)"); `install.sh`: falha (1 erro) → REV-034 |
| P5: `~/.dotfiles-backup` com `500`, `.bashrc` divergente | `--check`: `ARQUIVO_DIFERENTE`; `install.sh`: falha (1 erro) → REV-034 |
| P6: `--dry-run` com `~/.claude-terminal` arquivo | agora avisa e sai com 1 (antes passava em silêncio); a mensagem diz "sem permissão de escrita em <arquivo>" → REV-034 |
| P7: origem do repo ilegível | `ERRO` de leitura, mas a mensagem culpa o destino → REV-034 |
| P8: pai `--x` (sem leitura) com links corretos | `--check` rc 0, 26 `OK` (nenhum falso `ERRO`) |
| `./install.sh --check` no HOME real | rc 0, 29 `OK`, stderr vazio, `~/.dotfiles-backup` intacto |
| Repositório antes/depois das sondas (arquivos, tamanhos, permissões, datas) | idêntico; `claude/skills/dev-code` em `775` |

#### Verificação dos critérios (ROADMAP, STEP-011)

| # | Critério | Resultado |
|---|---|---|
| 1 | `content_compare` 0/1/2; `content_matches` inalterado | PASS (`t023_content_compare`; os testes antigos de `warn_if_diverged` e REV-011/013 passam sem edição) |
| 2 | Ilegível → `ERRO` sem dica de cópia; legível e diferente segue `ARQUIVO_DIFERENTE` | PASS (`t023b`, só fora de root) |
| 3 | Pai sem escrita/`x` → `ERRO` nos 5 estados; o instalador real também falha | PASS (`t024`, `t024c`; confirmado de forma independente em P4 a P8 para os casos vizinhos) |
| 4 | `--dry-run` avisa e cobre o caso sem `x` | PASS (`t024b`; P6) |
| 5 | Não-regressão (TEST-021, REV-011/013/029) | PASS |
| 6 | `tests/run.sh` rc 0; `--check` real 29 `OK` | PASS |

#### Apontamentos

**REV-033 — Testes de permissão de `test_common.sh` passam como PASS quando rodam como root**

- Categoria: TEST
- Severidade: LOW
- Local: `tests/test_common.sh`, `skip_if_root` (usado por `t023b`, `t024`, `t024b`)
- Evidência: P2. Como root, `skip_if_root` imprime "(ignorado)" e sai com 0; o `run_test` conta PASS (`30 passaram, 0 falharam`). Em `test_install.sh` o mesmo caso usa `skip` e aparece como `SKIP` (`25 passaram, 2 pulados`).
- Impacto: um falso verde em ambiente root (CI, container) sem cobertura do REQ-019. O `REVIEW.md` da implementação dizia "pulados", o que só vale para `test_install`.
- Recomendação: trocar `skip_if_root` por `skip "root ignora permissões"` nos testes novos (ou fazer o helper usar `skip`; os dois testes antigos que o usam ganham o mesmo comportamento). Não bloqueia: o `run.sh` roda como usuário comum nesta máquina.

**REV-034 — Falsos-OK vizinhos que o STEP-011 não cobre**

- Categoria: FUNCTIONAL
- Severidade: INFO
- Local: `lib/common.sh`, `check_item` / `warn_if_not_writable`
- Evidência: P4 a P7.
  1. **Destino-diretório sem escrita nele mesmo (`555`)** com pai gravável: `--check` diz `ARQUIVO_IGUAL` ("sem perda") e o `install.sh` falha ao movê-lo para o backup (renomear diretório para outro pai exige escrita nele).
  2. **`~/.dotfiles-backup` sem escrita** (ou no caminho de backup): `--check` não vê; o `install.sh` falha.
  3. **Mensagem do dry-run** para ancestral que é arquivo diz "sem permissão de escrita em <arquivo>" (o `--check` já diz "não é um diretório").
  4. **Origem do repo ilegível** vira `ERRO` de leitura, mas a mensagem cita o destino.
- Impacto: baixo; casos raros, e o código de saída do `--check` continua 1 nos casos 1 e 2 (só a dica está errada). Já cabem na limitação documentada na Emenda 4 ("permissões clássicas").
- Recomendação (opcional): registrar 1 e 2 como limitação no README/RELEASE; ajustar as mensagens 3 e 4 se alguém esbarrar.

#### Arquitetura, segurança e performance

- Arquitetura: a reestruturação do `check_item` (calcula o estado e, só para estados diferentes de `OK`, valida o ancestral) é mais simples que a versão anterior e reaproveita os helpers no dry-run, sem duplicação. Contrato dos módulos e ADR-011 intactos.
- Segurança: o `--check` continua somente leitura (TEST-021 sem edição, mutação `touch` detectada). `chmod_safe` fecha o RISK-008: recusa link, pai-link para o repo e caminho fora do HOME; a limpeza com `chmod -R u+rwx` não segue links (P3). Sem achados.
- Performance: dois testes de permissão por item, desprezível.

#### Riscos residuais

- RISK-008: mitigado (guardas testadas por mutação; mutante equivalente documentado).
- REV-033 (LOW) e REV-034 (INFO) em aberto; nenhum bloqueia.
- Os testes de permissão não exercitam nada como root (o container TEST-017 não os cobre).
- Sistema de arquivos somente leitura, `chattr +i` e ACLs continuam fora (Emenda 4).

#### Parecer final

**APPROVED.** O REQ-019 está atendido e verificado de forma independente, sem regressões e sem mudança nos testes existentes. REV-033 (LOW) é melhoria de teste recomendada; REV-034 (INFO) é observação.


### Correção do REV-033 (STEP-011, pós-RVW-017, 2026-12-11)

| Apontamento | Correção | Evidência |
|---|---|---|
| **REV-033** (LOW) | `skip_if_root` em `tests/test_common.sh` passa a chamar `skip` (SKIP, rc 77) em vez de `exit 0`; os dois testes antigos que também o usam ganham o mesmo comportamento | Como root (container): `test_common` 25 passaram, **5 pulados** (`REV-005` x2, `TEST-023`, `TEST-024` x2); `test_install` 25 passaram, 2 pulados; antes, 30 PASS vazios. Como usuário comum: 30 passaram, 0 pulados. Mutação (helper volta a `exit 0`) → como root volta a mostrar `30 passaram` e é detectada pela diferença |
| REV-034 (INFO) | não tratado; registrado como limitação no CHANGELOG e no RELEASE | — |

Observação: esta correção **não passou por revisão independente** (mudança de um helper de teste). Os 104 testes passam (uid 1000), `shellcheck` sem avisos, `--check` no HOME real 29 `OK`.

## Índice (revisões em `reviews/`)

| RVW | Etapa | Parecer | REVs abertos |
|---|---|---|---|
| [RVW-018](reviews/RVW-018.md) | STEP-012 a 016 | CHANGES_REQUESTED | REV-035 a REV-042 |
| [RVW-019](reviews/RVW-019.md) | STEP-012, 013, 015, 016 | CHANGES_REQUESTED | REV-039 a REV-044 |
| [RVW-020](reviews/RVW-020.md) | STEP-016 | APPROVED_WITH_RECOMMENDATIONS | REV-039 a REV-042, REV-045 |
| [RVW-021](reviews/RVW-021.md) | STEP-017 | CHANGES_REQUESTED | REV-046, REV-047 |
| [RVW-022](reviews/RVW-022.md) | STEP-017 | APPROVED_WITH_RECOMMENDATIONS | REV-048 |
| [RVW-023](reviews/RVW-023.md) | STEP-018 | APPROVED | — |
| [RVW-024](reviews/RVW-024.md) | STEP-019 | BLOCKED (falta TEST-034) | — |
| [RVW-025](reviews/RVW-025.md) | STEP-021 | APPROVED_WITH_RECOMMENDATIONS | REV-049, REV-050 |
| [RVW-026](reviews/RVW-026.md) | STEP-022 | CHANGES_REQUESTED | REV-051 a REV-054 |
| [RVW-027](reviews/RVW-027.md) | STEP-022 | APPROVED | REV-055 (INFO) |
| [RVW-028](reviews/RVW-028.md) | STEP-025 | CHANGES_REQUESTED | REV-056 (MEDIUM), REV-057, REV-058 (LOW) |
| [RVW-029](reviews/RVW-029.md) | STEP-025 | APPROVED_WITH_RECOMMENDATIONS | REV-059 (LOW) |
| [RVW-030](reviews/RVW-030.md) | STEP-023 | CHANGES_REQUESTED | REV-060 (MEDIUM), REV-063 (MEDIUM), REV-061, REV-062, REV-064, REV-067 (LOW), REV-068 (INFO) |
| [RVW-031](reviews/RVW-031.md) | STEP-024 | APPROVED_WITH_RECOMMENDATIONS | REV-065, REV-066 (LOW) |
| [RVW-032](reviews/RVW-032.md) | STEP-023 | CHANGES_REQUESTED | REV-069, REV-070, REV-071 (MEDIUM), REV-072, REV-073, REV-061, REV-062, REV-064, REV-067 (LOW), REV-068 (INFO) |
| [RVW-033](reviews/RVW-033.md) | STEP-023 | CHANGES_REQUESTED | REV-074 (MEDIUM), REV-075, REV-076, REV-072, REV-073, REV-061, REV-062, REV-064, REV-067 (LOW), REV-068 (INFO) |
| [RVW-034](reviews/RVW-034.md) | STEP-023 | APPROVED_WITH_RECOMMENDATIONS | REV-075, REV-076, REV-077 (LOW) |
| [RVW-035](reviews/RVW-035.md) | STEP-023 | APPROVED | — |
| [RVW-036](reviews/RVW-036.md) | STEP-026 | APPROVED_WITH_RECOMMENDATIONS | REV-078 (MEDIUM), REV-079 (LOW), REV-080 (INFO) |
| [RVW-037](reviews/RVW-037.md) | STEP-026 | APPROVED | REV-079 (LOW), REV-081 (INFO) |
| [RVW-038](reviews/RVW-038.md) | STEP-027 | CHANGES_REQUESTED | REV-082 (MEDIUM), REV-083, REV-084 (LOW), REV-085 (INFO) |
