# Simulador da economia

- `sim_atual.py`: jogador simulado com os números do jogo em 17/12/2026 (antes do rebalanceamento).
- `sim_nova.py`: proposta nova (isca define o bicho; dados definem tamanho e mutação; escada de dados até 8; cercado 12 + 3 por nível).
- `autotune.py`: busca preços e rendas que batam a curva alvo `TARGET` (minutos até cada mundo, jogador perfeito). Resultado em `bestP.json`.

Rodar: `python sim_atual.py` ou `python autotune.py 300`.
O jogador simulado não para, pesca 10 bichos por mundo e treina o resto, e compra sempre o upgrade mais barato. Um jogador de verdade leva umas 1,5 a 2 vezes mais tempo.
