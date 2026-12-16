# STEP-019 — registro

## STEP-019 — registro de execução (2026-12-16)

- **Alterados:** `autoCompactWindow: 183000` em `claude/profiles/{default,terminal}/settings.json`; `core.md` sugere `/clear` entre etapas.
- **Valor:** a documentação mostra disparo ~33 mil abaixo da janela (só nos casos 400k e 1M); ~150 mil é inferência.
- **Evidência:** `claude -p "/autocompact"` nos dois perfis → `183k tokens (from settings)` (CLI 2.1.348); `./tests/run.sh` rc 0 (TEST-029 e TEST-016 PASS; `core.md` 3605 bytes); `install.sh --check` 31 OK.
- **Critérios:** `core.md` ≤ 4500: PASS. Sessão real compacta no limite: BLOCKED (TEST-034, manual).
- **TEST-034:** numa sessão longa, observar em `/context` o ponto da compactação (~150 mil). Se divergir, ajustar a janela.
- **Atenção:** `CLAUDE_CODE_AUTO_COMPACT_WINDOW` ou `/autocompact` (por modelo) sobrepõem a chave.
- **Commit:** não realizado.
