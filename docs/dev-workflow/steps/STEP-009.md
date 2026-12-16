# STEP-009 — registro

## STEP-009 — registro de execução

- **Feito:** `README.md`. REV-023 (o resumo do `run.sh` mostra os testes pulados) e REV-025 (pastas de estado proibidas só na raiz de `claude/` e dos perfis), com teste. `tests/run.sh` rc 0.
- **P-4 resolvida** (com autorização do usuário): skill e agent de teste linkados em `~/.claude-terminal` foram lidos por uma sessão nova (códigos aleatórios devolvidos). Atalhos de teste removidos em seguida.
- **Migração aplicada:** `./install.sh` → 29 links, 28 backups, 0 erros, rc 0; 2ª execução com 29 já corretos. Backup em `~/.dotfiles-backup/20261211-110706-982743`, idêntico ao repo nos 28 itens (`*~` preservados no backup).
- **TEST-018 (parcial):** bash -i carrega o devenv (`claude-alt`, PS1); tmux carrega `~/.tmux.conf` num servidor isolado (o `default` não foi tocado); `claude` (perfil default) executa os 7 comandos `/dev-*`, e um trecho não adivinhável confirma a leitura. `/dev-inexistente` é rejeitado. Agents nos dois perfis.
- **Observação:** as skills `dev-*` têm `disable-model-invocation: true`, então só aparecem como comandos, não na lista de skills do modelo.
- **TEST-018 concluído:** `claude-alt` (perfil terminal) executa os 7 comandos `/dev-*`, cada um verificado por um trecho literal não adivinhável da seção "1. Objetivo".
- **Pendente (manual, do usuário):** mudar uma opção pelo `/config` interativo e confirmar que `~/.claude-terminal/settings.json` continua link e que a mudança aparece no `git diff` (complemento do TEST-016, que já foi aceito via CLI, REV-016). Não feito por mim para não alterar as configurações reais sem autorização.
- **Revisão:** RVW-014 — APPROVED. REV-026 (INFO): `README.md` do commit inicial sobrescrito sem leitura prévia (sem perda). REV-027 (INFO): evidência por título é fraca em 10/14 casos; mecanismo provado pela P-4.
- **Commit:** não realizado.
