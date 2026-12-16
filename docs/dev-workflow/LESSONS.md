# Lições

- 2026-12-14 [projeto] Transcripts têm timestamps fora de ordem (`queue-operation`); em `metrics.py`, mudança de duração se confere contra o baseline real, não só com transcript sintético.
- 2026-12-14 [projeto] `tests/test_workflow.sh` contém heredocs `PY`; ao editá-lo por script, usar outro delimitador ou um arquivo no scratchpad.
- 2026-12-16 [projeto] Em `metrics.py`, 4 chars/token erra neste uso (~2,1 medido em chamadas sem `thinking`) → calibrar estimativa nos transcripts reais antes de usá-la para decidir.
- 2026-12-16 [projeto] O transcript traz `usage.output_tokens_details.thinking_tokens` → antes de estimar em `metrics.py`, listar as chaves reais de `usage`.
- 2026-12-16 [projeto] `py_compile` em `claude/skills` deixa `__pycache__` e quebra `test_modules` → validar sintaxe sem gravar bytecode (ou apagar o cache).
