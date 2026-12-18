# Laravel — o que verificar (quando se aplicar à mudança)

**Estrutura:** Models e relacionamentos; Controllers magros; Form Requests; Services/Actions com responsabilidade clara; Policies/Gates; Middleware; Events, Listeners, Observers; API Resources. Não crie camada nova sem necessidade.

**Dados:** eager loading (N+1), índices, transações, locks; migrations reversíveis e compatíveis com a versão anterior (expand-contract); raw SQL parametrizado; mass assignment.

**Filas:** idempotência, retry/backoff/timeout, serialização de jobs sem dados sensíveis, compatibilidade de payload entre versões, reinício controlado dos workers, scheduler sem execução concorrente.

**Segurança:** autorização por recurso (IDOR/BOLA), Sanctum/Passport, CSRF, CORS, rate limiting, webhooks assinados, `APP_DEBUG`, `.env`, exposição de atributos em Resources e logs.

**Integrações:** HTTP Client com timeout, retry só quando idempotente, falha parcial tratada.

**Verificação (confirme que a ferramenta existe antes):** `php artisan test`, `./vendor/bin/pint --test`, `./vendor/bin/phpstan analyse`, `composer audit`.

**Testes sem TTY:** wrappers interativos (ex.: `core test`, `docker exec -it`) não funcionam aqui. Rode o PHPUnit direto: no host (`vendor/bin/phpunit <arquivo>`) ou no container (`cid=$(docker ps --format '{{.ID}} {{.Names}}' | grep <app> | awk '{print $1}'); docker exec -u "$(id -u):www-data" "$cid" php vendor/bin/phpunit <arquivo>`). Rode só o arquivo afetado primeiro, a suíte no fim.

**Autoload:** se `vendor/composer/autoload_classmap.php` for versionado, ao criar classe/teste PHP rode `composer dump-autoload -o` e inclua os arquivos regenerados no commit.

**Diagnóstico (somente leitura):** `storage/logs/laravel.log`, `php artisan about`, `route:list`, `queue:failed`, `migrate:status`, `DB::listen()`.

**Release:** `composer.lock`, extensões PHP, `composer install --no-dev --optimize-autoloader`, caches de config/rota/view.
