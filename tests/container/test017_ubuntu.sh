#!/usr/bin/env bash
#
# tests/container/test017_ubuntu.sh — TEST-017: instalação real numa
# máquina limpa (container Ubuntu), com pacotes, TPM e plugins.
#
# Requer docker. Baixa a imagem, os pacotes apt e o TPM/plugins do GitHub.
# O repositório é montado SOMENTE LEITURA: nada no host é alterado.
#
# Uso: tests/container/test017_ubuntu.sh [imagem]   (padrão: ubuntu:24.04)
# Saída: 0 se todas as verificações passarem.

set -euo pipefail

IMAGE="${1:-ubuntu:24.04}"
REPO_DIR="$(cd -P "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/../.." && pwd)"

command -v docker >/dev/null || { echo "erro: docker não encontrado" >&2; exit 1; }

docker run --rm -v "${REPO_DIR}:/repo:ro" "${IMAGE}" bash -c '
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
falhas=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; falhas=$((falhas + 1)); fi; }
installed() { [ "$(dpkg-query -W -f="\${Status}" "$1" 2>/dev/null)" = "install ok installed" ]; }
check "sanidade: installed detecta pacote base (bash)" "installed bash"
check "sanidade: installed rejeita pacote inexistente" "! installed pacote-que-nao-existe"

/repo/install.sh --packages --dry-run > /tmp/dry.out 2>&1
check "dry-run não instala pacotes" "! installed tmux"
check "dry-run lista os ausentes" "grep -q \"pacotes ausentes:\" /tmp/dry.out"

/repo/install.sh --packages > /tmp/inst.out 2>&1; rc=$?
check "install.sh --packages rc=0" "[ $rc -eq 0 ]"
while read -r p; do
    check "pacote $p instalado" "installed $p"
done < <(sed "s/#.*//; s/[[:space:]]//g; /^$/d" /repo/packages/apt.txt)
check "TPM clonado" "[ -x /root/.tmux/plugins/tpm/bin/install_plugins ]"
check "TPM trouxe tmux-wifi" "[ -d /root/.tmux/plugins/tmux-wifi ]"
check "~/.tmux.conf linkado" "[ \"\$(readlink /root/.tmux.conf)\" = /repo/tmux/tmux.conf ]"
check "tmux carrega a config" "tmux -S /tmp/t.sock -f /dev/null start-server \\; source-file /root/.tmux.conf"
check "bash interativo carrega o devenv" "bash -ic \"alias gs\" 2>/dev/null | grep -q \"git status\""

/repo/install.sh --packages > /tmp/inst2.out 2>&1
check "2ª execução: nada a instalar" "grep -q \"todos os pacotes já estão instalados\" /tmp/inst2.out && grep -qE \"links criados: +0\" /tmp/inst2.out"

cp -r /repo /tmp/r && git -C /tmp/r init -q
check "tests/run.sh (suítes + shellcheck)" "/tmp/r/tests/run.sh > /tmp/run.out 2>&1 && grep -q \"shellcheck\$\" /tmp/run.out"

echo; echo "$falhas falha(s)"
[ "$falhas" -eq 0 ]
'
