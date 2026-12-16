# releases — registro

## Release v0.1.0 (proposta)

- **Estado:** `READY` (não autorizada). Commit `6d9521d` == `origin/master`. Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md`.
- **Validação:** `tests/run.sh` num clone limpo rc 0 (86 testes + shellcheck); TEST-017 em container Ubuntu 24.04: 0 falhas.
- **Condições recomendadas:** confirmar o `/config` (manual); `/dev-review` do commit `6d9521d` (opcional); decidir sobre a tag `v0.1.0` (só com autorização do usuário).

## Release v0.2.0 — preparação (2026-12-11)

- **Estado:** `DEPLOYED` (publicada). Autorizada pelo usuário; commit `722fe7b` e tag `v0.2.0` enviados e confirmados no remoto. Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md`.
- **Histórico reescrito** (autorizado pelo usuário): linha de coautoria removida de 5 commits, árvores idênticas; tag `v0.1.0` recriada em `af930ce`; `force push` feito (`origin/master` == `6e8ce19`). Tabela de hashes antigos e novos na seção 9 do `RELEASE.md`. Os hashes citados mais acima neste arquivo (por exemplo `6d9521d`, agora `3b5017c`) são os anteriores.
- **Validação:** clone limpo de `6e8ce19`: `tests/run.sh` rc 0 (98 testes), container Ubuntu 24.04 com 0 falhas.

## Release v0.2.1 — preparação (2026-12-11)

- **Estado:** `READY` (não autorizada). Detalhes em `RELEASE.md`; changelog em `CHANGELOG.md` (`0.2.1`, proposta).
- **Escopo:** STEP-011 (REV-030, REV-032) e REV-033. Fora: REV-034 (INFO).
- **Validação:** `tests/run.sh` rc 0 (104 testes); cópia limpa sem `.git`; container Ubuntu 24.04 sem falhas; `--check` no HOME real 29 `OK`.
- **Commit de referência:** o apontado pela tag `v0.2.1`.

## Release v0.3.0 (2026-12-14)

- **Estado:** `DEPLOYED` (tag `v0.3.0` em `9447665`, publicada em `origin`). Validação e procedimento em `RELEASE.md`.
