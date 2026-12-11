# shellcheck shell=bash
#
# modules/tmux.sh — mapa de links do tmux (STEP-003).
#
# Contrato de módulo (ADR-006): define `tmux_items`, que declara cada par
# origem -> destino chamando `item <origem-no-repo> <destino-no-home>`.
# A função `item` é fornecida por quem chama (install.sh: link_item ou
# unlink_item; testes: coleta dos pares). Requer REPO_DIR e HOME definidos.
#
# Os plugins (TPM, tmux-wifi) não são versionados: o TPM é clonado pelo
# bootstrap de pacotes (STEP-007) e instala os plugins declarados no
# tmux.conf.

tmux_items() {
    item "${REPO_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf"
}
