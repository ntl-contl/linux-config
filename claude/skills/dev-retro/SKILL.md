---
name: dev-retro
description: "Retrospectiva do dev-workflow: mede as execuções, reúne lições e propõe melhorias nas skills, aplicadas só com aprovação."
argument-hint: "[período, projetos ou problema observado]"
disable-model-invocation: true
allowed-tools: Bash(python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py retro)
---

Pedido: $ARGUMENTS

!`python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/context.py retro`

# dev-retro — evolui o workflow com evidência

Único ponto em que o workflow muda a si mesmo, e nunca sem aprovação. Fonte das skills: o repositório real onde está `${CLAUDE_SKILL_DIR}` (resolva o link com `readlink -f`). Edite só a fonte, nunca cópia sincronizada ou pacote gerado.

## Processo
1. Medir: `python3 ${CLAUDE_SKILL_DIR}/../shared/scripts/metrics.py --compare <snapshot de data mais recente em docs/dev-workflow/metrics/>` (sem snapshot, rode sem `--compare`). O "depois" só conta execuções posteriores ao snapshot. Menos de 5 execuções não sustenta conclusão.
2. Coletar as linhas `[workflow]` de `LESSONS.md` deste projeto e dos que o usuário indicar.
3. Só propor o que tem recorrência (2+ ocorrências) ou um defeito demonstrável.
4. Para cada proposta: evidência, mudança exata (diff), métrica que deve melhorar, risco e como reverter. Prefira remover ou automatizar a acrescentar texto.
5. **Parar e pedir aprovação**, item a item.
6. Aplicar o aprovado, rodar os testes do repositório (orçamento de tamanho incluído), registrar ADR e salvar novo snapshot: `metrics.py --compare <snapshot do passo 1> --json > docs/dev-workflow/metrics/AAAA-MM-DD.json` (sem snapshot anterior, só `--json`). Ele cobre apenas o período desde o anterior, que é o "antes" do próximo retro. Use arquivo novo: `>` apagaria o que está sendo lido.
7. Proposta anterior que não melhorou a métrica: propor reversão.

## Saída
Tabela de métricas antes/depois, propostas com decisão do usuário e o que foi aplicado.
