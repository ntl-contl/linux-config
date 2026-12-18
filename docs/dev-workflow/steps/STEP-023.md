# STEP-023 — registro

## Execução (2026-12-18)
- **Arquivos:** `claude/hooks/*.sh` (5 novos), `claude/settings.json` (substitui `profiles/*/settings.json`), `modules/claude.sh`, `install.sh`, `.gitignore`, `claude/skills/{dev-code,dev-debug}/SKILL.md`, `shared/core.md`, `shared/references/laravel.md`, `packages/apt.txt`, `README.md`, `CHANGELOG.md`, testes (`test_modules`, `test_install`, `test_packages`, `test_security`, `helpers`).
- **Comandos:** `./tests/run.sh` → 6 suítes e shellcheck OK, rc 0; `install.sh --only claude` e `--only claude terminal` no HOME real → 0 erros.
- **Critérios:** PASS hooks bloqueiam e liberam (guard-git, guard-secrets, post-edit, stop-check, session-context); PASS todo hook do `settings.json` existe e é executável; PASS perfil sem nome vai para `~/.claude`, nome inválido rc 2; PASS `core.md` ≤ 4500 bytes.
- **Para a revisão:** `guard-git.sh` separa comandos por `;`, `&&`, `||`, `|` com regex (aspas com esses símbolos podem dar falso positivo; testado só o caso permitido); `post-edit-check.sh` roda pint com timeout de 20 s; `permissions.deny` de leitura não cobre `cat .env` via Bash; hooks exigem `jq`; testes que usam dois perfis passam `default terminal` explicitamente.
- **Não medido:** efeito dos hooks em latência e em tokens.

## Correção (2026-12-18, RVW-030)
- **REV-060:** `claude/hooks/guard-git.sh` reescrito: remove texto entre aspas, extrai o subcomando git (pula `-c x`, `-C dir`) e avalia só seus argumentos; histórico publicado só para `rebase`, `filter-branch`, `commit --amend`, `reset --keep/--merge`. Casos permitidos (`reset HEAD f`, `reset --soft HEAD~1`, `-m` citando `reset --hard`/`push -f`) e `rebase` bloqueado em repo temporário com upstream entram em `t_claude_hooks`. De quebra (REV-061 parcial): `push -fu`, `--delete`, `:ref`, `git -C x reset --hard`.
- **Regressão provada:** hook antigo (`git show HEAD:`) → `t_claude_hooks` FALHA; hook novo → PASS. `./tests/run.sh` → "OK: 7 suítes + shellcheck".
- **REV-063:** ADR-018 criada, ADR-003 marcada SUPERSEDED (parte settings), RISK-021 e RISK-022 com rollback na Emenda 8; auditoria de segurança registrada como PENDENTE.
- **Abertas (LOW):** REV-061 (`bash -c`, `git branch -D` no allow), REV-062, REV-064, REV-067, REV-068.

## Correção (2026-12-18, RVW-032: REV-069 e REV-070)
- **Arquivos:** `claude/hooks/guard-git.sh`, `tests/test_modules.sh` (`t_claude_hooks`), `docs/dev-workflow/DECISIONS.md` (ADR-018).
- **Mudança:** o comando inteiro passa por um segmentador `awk` (multilinha): aspas fechadas viram `""`, exceto token único iniciado por `-`, `+` ou `:` (`"--force"` é avaliado); corpo de heredoc descartado; `; & | ( )`, crase e quebra de linha separam (cobre `&`, `(git push -f)`, `$(git push -f)`). Aspa sem par: refaz sem esvaziar (o `echo it's; git push -f` volta a bloquear). Novos bloqueios: `git -c alias.*`, `push --mirror`, `push -d`.
- **Testes:** 10 bloqueios (lista da REV-070 + `-d`, alias, push em 2ª linha) e 4 liberações (commit multilinha, heredoc com `git push -f` no corpo, `-F - <<EOF` com apóstrofo, apóstrofo em aspas duplas) em `t_claude_hooks`. Regressão: hook de `HEAD` (via `git stash` do arquivo) → teste FALHA (primeiro caso: `push -fu`, anterior às duas REV); hook novo → PASS. O hook de `HEAD` é mais antigo que o da RVW-032, então a falha não isola só os casos novos.
- **Resultado:** `./tests/run.sh` → "OK: 7 suítes + shellcheck".
- **Limites conhecidos:** `echo "$(git push -f)"` (dentro de aspas duplas), `bash -c`, alias já definido no gitconfig e `git push` com ref dentro de variável não são vistos; ADR-018 registra a barreira como parcial. Não executado no Claude Code real.
- **Abertas:** REV-071 (MEDIUM, `permissions`), REV-072 (LOW), REV-061/062/064/067/073.

## Correção (2026-12-18, RVW-032: REV-071)
- **Arquivos:** `claude/settings.json`, `tests/test_modules.sh` (`t_claude_permissions_barreiras`), `docs/dev-workflow/DECISIONS.md` (ADR-018).
- **Mudança:** `ask` para Edit/Write de settings, hooks e `.git/hooks`; `grep:*` fora do `allow`; `deny` de `--output`/`--no-index` em git diff/log/show; limite do `allow` de PHP documentado na ADR-018.
- **Regressão provada:** settings antigo (via `git stash`) → teste FALHA; novo → PASS.
- **Limites:** `git diff` sem `--output` ainda lê `.env` rastreado; casamento dos padrões `ask`/`deny` no Claude Code real não verificado.

## Correção (2026-12-18, RVW-032/033: REV-072, 073, 061, 062, 064, 067, 068, 074)
- **Arquivos:** `claude/settings.json`, `claude/hooks/{guard-git,guard-secrets,post-edit-check,session-context,stop-check}.sh`, `README.md`, `tests/test_modules.sh`, `DECISIONS.md` (ADR-018).
- **REV-074:** `deny` ganhou `git push*--force*`, `git push* -f*`, `git reset --hard*`, `git clean*-f*`, `git branch -D*`; ADR e cabeçalho do hook dizem que o `deny` casa só o texto literal.
- **REV-072/061:** `guard-git` bloqueia `stash drop/clear`, `checkout -f`, `reflog expire/delete`, `gc --prune=now|all`, `branch -D`; `allow` de `git branch` restrito a `--list`, `--show-current`, `-v`. `guard-secrets`: symlink resolvido, `.npmrc`/`.netrc`/`.pgpass`/`*.env`, NotebookEdit (matcher e `notebook_path`), aviso sem `jq`. `session-context`: chaves de `scripts` filtradas. `timeout` 5 s nos guards, 30 s no `post-edit-check` (pint tem 20 s).
- **REV-062:** `post-edit-check` ignora `tsconfig*`, `jsconfig*`, `.eslintrc*` e `.vscode/`.
- **REV-067:** `stop-check` cobra o registro uma vez por sessão (marca em `$TMPDIR` com `session_id`).
- **REV-073:** ADR-018 registra o perfil `terminal`, as diferenças antigas e o override por `settings.local.json` (precedência não verificada). Decisão: manter `--only claude terminal` explícito.
- **REV-064:** `README.md` descreve a lista de permissão atual. **REV-068:** `./install.sh --only claude` criou o link de `guard-secrets.sh` em `~/.claude/hooks`; `--check` sem órfãos nem erros (`~/.claude-terminal` já estava correto).
- **Regressão provada:** com guard-secrets (`.npmrc`, `*.env`), stop-check (marca), post-edit-check (tsconfig) e guard-git (`stash`) revertidos, 3 testes FALHAM; restaurados, 26 PASS. Não provada: a parte de `permissions` (config lida, não exercitada no Claude Code real).
- **Resultado:** `./tests/run.sh` → "OK: 7 suítes + shellcheck".
- **Abertas:** REV-075, REV-076 (LOW, fora do pedido) - corrigidas na rodada seguinte, abaixo.

## Correção de REV-075 e REV-076 (2026-12-18)
- `guard-git.sh`: `\<nl>` vira espaço antes de segmentar (REV-075); `restore --staged/-S` sem `--worktree/-W`, `clean -n/--dry-run` e `commit ... -- <paths> --amend` (args após ` -- `) deixam de bloquear (REV-076). `restore --worktree --staged .` e `clean -f` em outro segmento continuam bloqueados.
- `tests/test_modules.sh` (`t_claude_hooks`): 7 casos bloqueados e 7 liberados novos.
- Regressão: antes da correção `t_claude_hooks` FALHOU em `git push \<nl> -f origin main`; depois, `./tests/run.sh` -> "OK: 7 suítes + shellcheck". Não reverti o hook de novo para os casos de REV-076 individualmente.
- Fora do escopo e ainda aberta: REV-077 (link `~/.claude-terminal/hooks/guard-secrets.sh`; a frase "já estava correto" acima é falsa).
