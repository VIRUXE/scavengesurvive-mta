# Construção

A construção faz itens maiores a partir de peças no chão: uma fogueira, mobiliário, uma bancada de trabalho, as máquinas e algumas defesas. Precisas da ferramenta certa nas mãos. Os outros tipos de fabrico são [Combinar](Combining) (dois itens do inventário) e a [Bancada de trabalho](Workbench).

## Como construir {#how-to-construct}
1. Larga todos os ingredientes no chão, juntos. Conta tudo o que estiver a cerca de 2,5 m de ti.
2. Equipa a ferramenta que a receita pede.
3. Prime a tecla de interação (`F`) junto ao monte, ou escreve `/craft`. Uma barra de progresso corre durante o tempo de construção e trabalhas com as mãos enquanto enche.
4. Os ingredientes são gastos e o novo item fica onde estavam as peças. A maioria das coisas pode depois ser ajustada com o painel descrito em *Ajustar a posição* na página das [Defesas](Defences); uma Fogueira, um Poste de terreno e uma cópia de chave não têm painel.

Se o monte não corresponder a nenhuma receita, és avisado: *Não é possível fabricar com estes itens*. Se for uma receita da [Bancada de trabalho](Workbench), és avisado de que precisas de uma bancada. Quando o monte pode fazer mais do que uma coisa, ganha a receita que usa mais itens, por isso quatro Troncos de madeira e um Metal refinado fazem uma Mesa, não uma Secretária. Construir treina a [competência](Skills) correspondente, o que encurta as construções seguintes.

Os ingredientes marcados com *mantido* ficam no chão. A construção falha se uma das peças usadas for apanhada enquanto trabalhas.

## Receitas {#recipes}
| Resultado | Ferramenta | Ingredientes | Tempo de construção | Desmontagem com Pé de cabra |
|:--|:--|:--|--:|--:|
| Fogueira | Isqueiro | 3x Tronco de madeira | 5 s | não se desmonta |
| Bancada de trabalho | Martelo | 2x Metal refinado, 4x Tronco de madeira | 30 s | 25 s |
| Cacifo | Marreta | 2x Painel metálico (fabricado), Metal refinado | 30 s | 25 s |
| Large Frame | Marreta | 4x Metal refinado | 30 s | 22 s |
| Secretária | Chave de fendas | Metal refinado, 3x Tronco de madeira | 26,5 s | 25 s |
| Mesa | Chave de fendas | Metal refinado, 4x Tronco de madeira | 28,5 s | 25 s |
| Banco de bar | Chave de fendas | Roupa, Metal refinado, 2x Tronco de madeira | 22,5 s | 22 s |
| Mesa pequena | Chave de fendas | 4x Tronco de madeira | 22,5 s | 22 s |
| Suporte de armas | Chave de fendas | 5x Tronco de madeira, 1x Metal refinado | 28,5 s | 25 s |
| Máquina de sucata | Chave de fendas | Cilindro de gás, Unidade flutuadora, Motor, Fonte de alimentação | 30 s | 25 s |
| Máquina de refinação | Chave de fendas | Cilindro de gás, Unidade flutuadora, Painel metálico, Motor, Fonte de alimentação | 30 s | 25 s |
| Purificador de água | Chave de fendas | Balde, Cilindro de gás, Motor, Fonte de alimentação | 30 s | 25 s |
| Poste de terreno | Chave de fendas | Cilindro de gás, Unidade flutuadora, Fonte de alimentação, Recetor | 20 s | 30 s |
| Chave (cópia) | Chave de fendas | Chave, Motor, Chave (mantida) | 18,5 s | não |

Notas:

- Dois itens diferentes chamam-se Painel metálico. O Cacifo leva o que se faz numa [Bancada de trabalho](Workbench) com 4 Metal refinado; a Máquina de refinação leva o painel grande que se encontra como loot (também usado como [defesa](Defences)).
- O Metal refinado faz-se a partir de sucata, vê [Sucata](Scrap) e [Máquinas](Machines); o Cilindro de gás, o Motor, a Fonte de alimentação e a Unidade flutuadora das máquinas são receitas da [Bancada de trabalho](Workbench).
- A Large Frame fica deitada como [defesa](Defences) quando é construída.
- **Cópia de chave**: põe no chão uma chave cortada, uma chave em branco e um Motor. A chave em branco e o Motor são gastos, a chave cortada fica, e a nova chave fica com o seu corte. Vê [Reparações e fechaduras](Repairing-and-Locks).
- Uma Fogueira está descrita em [Fogueira e grelhador](Campfire-and-BBQ), as máquinas em [Máquinas](Machines), o mobiliário em [Mobiliário](Furniture) e a Bancada de trabalho em [Bancada de trabalho](Workbench).
- Um Poste de terreno marca um território reclamado de 20 m à sua volta, vê [Defesas](Defences).

## Desmontar coisas {#taking-things-down}
Segura num Pé de cabra e prime `F` junto a um item construído (ou usa `/craft` com o Pé de cabra na mão). Passado o tempo de desmontagem indicado acima, o item é desmantelado e todas as peças que foram gastas a construí-lo caem por perto; as peças marcadas como *mantidas* nunca saíram do seu dono. Uma Fogueira e uma cópia de chave não se desmontam. O tempo de desmontagem também encurta com a competência. Uma Bancada de trabalho ou um Cacifo só se desmontam vazios: com alguma coisa lá dentro, o `F` do Pé de cabra abre-os, para tirares o que lá está ou guardares lá o Pé de cabra. As outras caixas e caixotes nunca se desmontam; o `F` do Pé de cabra abre-os como qualquer item na mão (e força o fecho de um caixote trancado).
