# Laravel — o que verificar (quando se aplicar à mudança)

**Estrutura:** Models e relacionamentos; Controllers magros; Form Requests; Services/Actions com responsabilidade clara; Policies/Gates; Middleware; Events, Listeners, Observers; API Resources. Não crie camada nova sem necessidade.

**Dados:** eager loading (N+1), índices, transações, locks; migrations reversíveis e compatíveis com a versão anterior (expand-contract); raw SQL parametrizado; mass assignment.

**Filas:** idempotência, retry/backoff/timeout, serialização de jobs sem dados sensíveis, compatibilidade de payload entre versões, reinício controlado dos workers, scheduler sem execução concorrente.

**Segurança:** autorização por recurso (IDOR/BOLA), Sanctum/Passport, CSRF, CORS, rate limiting, webhooks assinados, `APP_DEBUG`, `.env`, exposição de atributos em Resources e logs.

**Integrações:** HTTP Client com timeout, retry só quando idempotente, falha parcial tratada.

**Verificação (confirme que a ferramenta existe antes):** `php artisan test`, `./vendor/bin/pint --test`, `./vendor/bin/phpstan analyse`, `composer audit`.

**Diagnóstico (somente leitura):** `storage/logs/laravel.log`, `php artisan about`, `route:list`, `queue:failed`, `migrate:status`, `DB::listen()`.

**Release:** `composer.lock`, extensões PHP, `composer install --no-dev --optimize-autoloader`, caches de config/rota/view.
