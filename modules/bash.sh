# shellcheck shell=bash
#
# modules/bash.sh — mapa de links do bash (STEP-003).
#
# Contrato de módulo (ADR-006): define `bash_items`, que declara cada par
# origem -> destino chamando `item <origem-no-repo> <destino-no-home>`.
# A função `item` é fornecida por quem chama. Requer REPO_DIR e HOME.
#
# O bashrc carrega o devenv (`source ~/.devenv`), por isso os dois são
# instalados juntos. ~/.profile está fora do escopo (ROADMAP, seção 4).

bash_items() {
    item "${REPO_DIR}/bash/bashrc" "${HOME}/.bashrc"
    item "${REPO_DIR}/bash/devenv" "${HOME}/.devenv"
}
