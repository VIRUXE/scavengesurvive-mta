# Esconderijos de armas

Um esconderijo de armas é um caixote de material militar que o servidor esconde algures no mapa enquanto corre. É anunciado apenas por três sinais de rádio que dão um rumo e uma distância, nunca um nome ou um lugar, por isso encontrá-lo é um quebra-cabeças de navegação antes de ser um combate. As [Lançamentos de provisões](Supply-Drops) são o outro tipo de ponto quente feito pelo servidor; as duas partilham uma secção nessa página, e esta página trata só do esconderijo.

## Quando aparece um {#when-one-appears}
- Um novo esconderijo é criado a cada 25 a 35 minutos, enquanto houver pelo menos 4 jogadores online e nenhum outro esconderijo ativo.
- É colocado numa de 186 posições fixas, todas dentro e à volta de San Fierro, e nunca a menos de 500 m de um jogador.
- A mesma posição não volta a ser usada durante 24 horas.
- Um esconderijo fica até o seguinte o substituir, juntamente com o que ainda tiver dentro, e sobrevive a um reinício do servidor: um esconderijo criado ontem à noite ainda lá está de manhã se ninguém o tiver encontrado.

O caixote aparece de imediato no chão. Nada cai do céu, não há fumo e o chat não nomeia nenhum lugar.

## Os sinais {#the-signals}
O servidor envia três linhas a toda a gente, com 200 segundos de intervalo:

> [RÁDIO DE EMERGÊNCIA]: SINAL DE ESCONDERIJO DE ARMAS: RUMO: 142.0DEG DISTÂNCIA: 612.3M A PARTIR DE: DOHERTY

O rumo é em graus no sentido dos ponteiros do relógio a partir do norte, a distância em metros, ambos medidos a partir de um **ponto de referência** que não é o esconderijo: uma das outras posições de esconderijo, escolhida ao acaso a menos de um quilómetro do esconderijo. A linha termina com a zona onde esse ponto fica, o mesmo nome que o [HUD](HUD) pousa na margem direita do ecrã quando lá entras. Cada um dos três sinais usa o seu próprio ponto de referência. Uma zona tem várias ruas de largura, por isso um único sinal dá uma direção aproximada; três rumos a partir de três zonas com nome cruzam-se perto do esconderijo, e o mapa das posições de esconderijo no fim de [Lançamentos de provisões](Supply-Drops) mostra quais são as candidatas. O [HUD](HUD) já não mostra o teu próprio rumo, por isso tira-o do sol, da costa e dos pontos de referência.

## O que contém {#what-it-holds}
O caixote tem uma etiqueta flutuante *Esconderijo de armas*. Fica a menos de 3 m e prime `F` para o abrir: um contentor de 32 espaços que funciona como uma bagageira ou uma caixa ([Contentores e sacos](Containers-and-Bags)), sem nada para apanhar atrás dele. É enchido com 22 a 32 itens sorteados da tabela de Armas Militares (pistolas, caçadeiras, MP5, M16, AK-47, espingardas, a espingarda de precisão, RPG, lança-chamas, metralhadora rotativa e munições pesadas, vê [Armas de fogo](Firearms) e [Munições](Ammunition)). Os itens contam-se em [tamanhos](Item-Sizes), por isso os 32 espaços enchem-se ao fim de cerca de nove armas e latas de munições; o que for sorteado e já não couber fica de fora, e não há nada no chão à volta do caixote.

## Esconderijo ou largada de abastecimento {#cache-or-supply-drop}
| | Esconderijo de armas | Largada de abastecimento |
|:--|:--|:--|
| Anunciado por | três sinais de rumo e distância | uma linha que nomeia o local de aterragem |
| Chega | ao chão de imediato | cai durante 2,5 a 5 minutos, a deitar fumo |
| Onde | 186 posições escondidas, todas à volta de San Fierro | 36 locais com nome pelo mapa |
| Jogadores necessários | 4 | 3 a 8, consoante o tipo |
| Contém | 22 a 32 itens militares | 4 a 19 itens de um de cinco tipos |
| Descanso | um de cada vez, com 25 a 35 minutos de intervalo | um por tipo no seu próprio temporizador, com pelo menos 10 minutos de intervalo |

Ambos abrem com `F`, ambos têm 32 espaços, ambos são substituídos pelo seguinte do seu tipo e ambos funcionam fora do orçamento de escassez que governa o loot normal ([Saque e reaparecimento](Loot-and-Respawn)). Um esconderijo vale mais e atrai todos os que sabem ler uma bússola, por isso espera companhia no fim do terceiro sinal.

Vê também [Lançamentos de provisões](Supply-Drops), [Mundo e zonas](World-and-Zones) e [Armas de fogo](Firearms).
