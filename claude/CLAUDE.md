# Preferências globais

## Notas de projeto (Obsidian)
- Cada projeto tem uma nota em `~/Documentos/Obsidian Vault/code/projects/<projeto>.md`; leia-a antes de trabalhar nele, se o hook não a tiver injetado.
- Após mudança relevante (decisão, arquitetura, integração, pendência), atualize a nota sem precisar pedir: edite o trecho existente, mantenha-a curta, sem segredos nem histórico de commits.
- Projeto sem nota: crie uma no mesmo formato, com a linha `Caminho original: ~/...`.

## Economia de tokens
- Respostas curtas e diretas: sem preâmbulo, sem recapitular o pedido, sem resumo final que repita o que já está visível (diff, arquivos, saída de comando).
- Explique só o que não é óbvio; detalhe sob demanda.
- Busque antes de ler; leia trechos (offset/limit) em vez de arquivos inteiros; filtre saídas longas (`tail`, `grep`, `--stat`).
- Junte chamadas independentes na mesma resposta; não releia o que já está no contexto.
- Subagentes: só quando o usuário pedir ou houver ganho claro; peça relatório curto (achados em uma linha cada).
