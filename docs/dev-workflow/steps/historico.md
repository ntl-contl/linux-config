# historico — registro

## Cabeçalho do STATUS antes da migração

- **Planejamento:** `APPROVED` (aprovado pelo usuário em 2026-12-11)
- **Atualizado em:** 2026-12-16
- **Etapa atual:** nenhuma em aberto; STEP-001 a 018 aprovadas (RVW-023); STEP-019 aguardando TEST-034 (RVW-024).
- **Emenda 6 (tokens):** `APPROVED`; STEP-017 `APPROVED` (RVW-022; REV-048 LOW aberto), 018 `APPROVED` (RVW-023), 019 `BLOCKED` (RVW-024: sem achados; falta TEST-034 em sessão real), 020 `PENDING`.
- **Emenda 7 (leitura de artefatos):** `PENDING_APPROVAL`; STEP-021 e 022, antes do 020.

## Bloqueios conhecidos

- REV-023 (LOW): mostrar no resumo do `tests/run.sh` a quantidade de testes pulados (STEP-009 ou posterior).
- REV-025 (LOW): restringir `sessions/`, `projects/` etc. à raiz de `claude/` e dos perfis no TEST-012.
- REV-024 (INFO, opcional): falhar quando o grep da varredura não conseguir ler um arquivo.

- REV-021 (LOW): `install.sh` não deve repassar `PACKAGES_FILE`/`TPM_REPO` herdados ao script de pacotes (STEP-008). → **resolvido no STEP-008.**
- REV-022 (LOW): testar que os plugins não são instalados quando há erro nos links (STEP-008). → **resolvido no STEP-008.**

- REV-017, REV-018, REV-019: corrigidos e aprovados (RVW-011).
- REV-020 (INFO): guarda contra `sh` e teste corrigidos; falta o README instruir `./install.sh`/`bash install.sh` (STEP-009).

Nenhum. Pendências não bloqueantes:

- P-1: mover `LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN` do `.profile` para o `devenv`? Sem resposta; STEP-003 manteve o escopo (não movido). Pode ser aplicado depois. → **RESOLVIDA (pós-STEP-009, a pedido do usuário):** `export LIBMYSQL_ENABLE_CLEARTEXT_PLUGIN=1` movido para `bash/devenv` e removido do `~/.profile` (cópia em `~/.dotfiles-backup/profile-20261211-144243/`). Efeito: a variável vale só em shells interativos do bash, não em sessões gráficas/login não interativo. `tests/run.sh` rc 0. Alteração ainda não commitada.
- O-1 (STEP-003): sem TPM (antes do STEP-007), o `run` do TPM no `tmux.conf` falha (127) e o tmux mostra uma mensagem ao iniciar. Preexistente; melhoria opcional com `if-shell`. → **Resolvido no STEP-007** para quem usa `--packages`; sem ele, comportamento idêntico ao da config original.
- P-2: skills `dev-*` locais como fonte de verdade — assumido "sim" (sem objeção do usuário).
- P-3: **resolvida no STEP-005** (ADR-007): link preservado pelo CLI. Pendente apenas a confirmação pelo `/config` interativo na migração (STEP-009).
- Proposta ao `/dev-planning`: reduzir a probabilidade do RISK-001 para `settings.json` (3 → 1); registrar o desvio do TEST-016 (manual → automatizado). → **atendida pela Emenda 1 do ROADMAP (2026-12-11):** RISK-001a (settings) P=2, I=2, LOW; RISK-001b (demais linkados) P=3, I=2, MEDIUM. O desvio do TEST-016 (CLI em vez de `/config`) continua registrado no REV-016/ADR-007.
- P-4 (STEP-004): → **RESOLVIDA no STEP-009** (skill e agent via symlink lidos por sessão nova). Texto original: confirmar que o Claude Code descobre skills (diretório linkado) e agents (arquivo linkado) via symlink.** Validação segura proposta: uma skill de teste linkada em `~/.claude-terminal/skills/` e uma sessão nova do `claude-alt`. **Condição obrigatória para o STEP-009** (RVW-007); fazer com autorização do usuário. Se falhar, a ADR-002 volta ao `/dev-planning`.
- REV-015 (MEDIUM): corrigido e aprovado (RVW-009).
- `python3` declarado em `packages/apt.txt` (STEP-007).
- `--uninstall` deixa o perfil sem `settings.json`: aviso no uninstall feito (STEP-006); falta documentar no README (STEP-009).
- ~~REV-013 (LOW): limpeza de links órfãos (alvo dentro do repo e inexistente) em `<perfil>/skills/` e `<perfil>/agents/`, na instalação e no `--uninstall` (STEP-006).~~ → tratado no STEP-006 (aprovado, RVW-011)
- REV-014 (INFO, opcional): no TEST-010, remover só os diretórios esperados com `rmdir` (STEP-008). → **resolvido no STEP-008.**
- ~~REV-011 (LOW): destacar no `install.sh` (dry-run/resumo) destinos que deixaram de ser link (STEP-006); documentar no README (STEP-009); ampliar o RISK-001 para todos os arquivos linkados (`/dev-planning`).~~ → aviso no install.sh feito no STEP-006 (aprovado, RVW-011); README e RISK-001 ainda pendentes (STEP-009 e `/dev-planning`)
- REV-012 (LOW): derivar dos próprios arquivos as expectativas dos TEST-008b/c, em vez de aliases fixos (STEP-008). → **resolvido no STEP-008.**
- ~~REV-010 (INFO, opcional): dry-run avisar sobre falta de permissão (pode entrar no STEP-006).~~ → tratado no STEP-006 (aprovado, RVW-011)
- REV-004 (INFO): documentar exceções `!` do `.gitignore` em `claude/` (STEP-009) e avaliar teste no STEP-008. → teste feito no STEP-008; falta a documentação (STEP-009).
- N-1: a varredura de segredos do TEST-012 precisa usar padrões de valor real (ex.: `sk-ant-[A-Za-z0-9_-]{20,}`), pois os padrões genéricos casam com a própria descrição do teste no ROADMAP. Aplicar no STEP-008. → **resolvido no STEP-008.**

## Próxima ação recomendada

0. Release v0.2.1 commitada, tagueada e enviada a pedido do usuário; registrar `DEPLOYED` quando ele pedir.
1. Release v0.2.0 concluída. Este registro de `DEPLOYED` só entra no repositório num próximo commit, quando o usuário pedir.
2. **Manual (usuário):** confirmar o `/config` num `claude-alt` (RISK-001a); recarregar o tmux (`tmux source-file ~/.tmux.conf`).
3. Opcional: REV-030 e REV-032 (INFO) numa próxima etapa.
