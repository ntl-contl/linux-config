#!/usr/bin/env bash
# SessionStart: injeta a nota do Obsidian cujo "Caminho original" contém o diretório atual.
dir="$HOME/Documentos/Obsidian Vault/code/projects"
cwd=$(jq -r '.cwd // empty' 2>/dev/null)
cwd=${cwd:-$PWD}
best="" len=0
for note in "$dir"/*.md; do
  [ -f "$note" ] || continue
  path=$(sed -n 's/^Caminho original:[[:space:]]*//p' "$note" | head -n1 | tr -d '`\r')
  path=${path/#\~/$HOME}
  path=${path%/}
  [ -n "$path" ] || continue
  # o caminho mais longo vence (subprojetos)
  if [[ "$cwd/" == "$path/"* ]] && ((${#path} > len)); then
    best=$note len=${#path}
  fi
done
[ -n "$best" ] && printf 'Nota do projeto (%s):\n\n%s\n' "$best" "$(cat "$best")"
exit 0
