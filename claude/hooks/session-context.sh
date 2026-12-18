#!/usr/bin/env bash
# SessionStart: informa os comandos de teste/lint/build detectados, para não
# redescobri-los a cada sessão. Saída curta; nada se nada for detectado.
root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$root" || exit 0
out=()
if [[ -f composer.json ]]; then
    scripts="$(jq -r '.scripts // {} | keys | map(select(test("^[A-Za-z0-9:_-]+$"))) | join(", ")' composer.json 2>/dev/null)"
    [[ -n "$scripts" ]] && out+=("composer scripts: $scripts")
    [[ -x vendor/bin/phpunit ]] && out+=("testes: vendor/bin/phpunit <arquivo>")
    [[ -x vendor/bin/pint ]] && out+=("estilo: vendor/bin/pint --test")
    [[ -x vendor/bin/phpstan ]] && out+=("análise: vendor/bin/phpstan analyse")
    [[ -f artisan ]] && out+=("laravel: php artisan test")
    [[ -f vendor/composer/autoload_classmap.php ]] && git ls-files --error-unmatch vendor/composer/autoload_classmap.php >/dev/null 2>&1 \
        && out+=("autoload versionado: após criar classe PHP, rodar composer dump-autoload -o e commitar")
fi
if [[ -f package.json ]]; then
    scripts="$(jq -r '.scripts // {} | keys | map(select(test("^[A-Za-z0-9:_-]+$"))) | join(", ")' package.json 2>/dev/null)"
    [[ -n "$scripts" ]] && out+=("npm scripts: $scripts")
fi
[[ -f Makefile ]] && out+=("make: $(grep -oE '^[a-zA-Z0-9_-]+:' Makefile | tr -d ':' | head -12 | paste -sd, -)")
[[ -f pyproject.toml || -f pytest.ini ]] && out+=("python: pytest")
[[ -f go.mod ]] && out+=("go: go test ./...")
# Container de aplicação (testes sem TTY): docker exec, nunca wrappers interativos.
if command -v docker >/dev/null && [[ -f docker-compose.yml || -f compose.yaml || -f docker-compose.yaml ]]; then
    out+=("projeto usa docker compose; wrappers com TTY não funcionam aqui: use docker exec/compose exec -T")
fi
[[ ${#out[@]} -gt 0 ]] || exit 0
printf 'Comandos detectados neste projeto:\n'
printf -- '- %s\n' "${out[@]}"
