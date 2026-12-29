# Preferências globais

## Notas de projeto (Obsidian)
- Cada projeto tem uma nota em `~/Documentos/Obsidian Vault/code/projects/<projeto>.md`; leia-a antes de trabalhar nele, se o hook não a tiver injetado.
- Após mudança relevante (decisão, arquitetura, integração, pendência), atualize a nota sem precisar pedir: edite o trecho existente, mantenha-a curta, sem segredos nem histórico de commits.
- Projeto sem nota: crie uma no mesmo formato, com a linha `Caminho original: ~/...`.
- Registre em `## Aprendizados` (crie a seção se faltar) o que descobrir e não for óbvio pelo código: armadilhas, como rodar e testar, convenções e correções do usuário. Uma linha por item; corrija ou remova o que estiver errado em vez de duplicar.
- Tasks: uma por arquivo em `code/projects/tasks/<id-ou-nome>.md`, curta, com `Status`, objetivo, decisões, pendências, aprendizados e links `[[projeto]]`. Leia só a task citada pelo usuário e as notas ligadas a ela, e mantenha-a atualizada.
- Ao concluir uma task, leve o que vale para o projeto ao `## Aprendizados` da nota dele e marque o `Status`; a task fica como histórico.

## Economia de tokens
- Respostas curtas e diretas: sem preâmbulo, sem recapitular o pedido, sem resumo final que repita o que já está visível (diff, arquivos, saída de comando).
- Explique só o que não é óbvio; detalhe sob demanda.
- Busque antes de ler; leia trechos (offset/limit) em vez de arquivos inteiros; filtre saídas longas (`tail`, `grep`, `--stat`).
- Junte chamadas independentes na mesma resposta; não releia o que já está no contexto.
- Subagentes: só quando o usuário pedir ou houver ganho claro; peça relatório curto (achados em uma linha cada).
