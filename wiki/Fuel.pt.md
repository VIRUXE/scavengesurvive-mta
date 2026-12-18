# Combustível

![Uma bomba de combustível: Jerricãs de gasolina junto à bomba e um Bobcat à espera](images/scenes/fuel.png)

![Jerricã de gasolina](images/items/1650_petrolcanm.png)

Todos os veículos motorizados têm um depósito de combustível. Com o motor a trabalhar gasta combustível o tempo todo, e mais quanto mais depressa fores; quando o depósito está vazio o motor pára e não volta a arrancar. Os barcos e as aeronaves também gastam combustível. O tamanho de cada depósito está na tabela de [Veículos](Vehicles).

Quase todos os veículos que encontras têm o depósito quase vazio, por isso precisas de gasolina: um **Jerricã de gasolina** enchido numa **bomba de combustível** e depois despejado no veículo.

## Jerricã de gasolina {#petrol-can}
Um Jerricã de gasolina leva até 20 litros. Os jerricãs encontram-se como saque, sobretudo em zonas industriais e em malas de veículos, e em [entregas de abastecimentos](Supply-Drops). É um item contentor normal (vê [Contentores e sacos](Containers-and-Bags)): a quantidade aparece com o nome, por exemplo *Gasolina 13.2/20.00*. Um jerricã com gasolina também serve para abastecer [máquinas](Machines), o Gerador e o [grelhador](Campfire-and-BBQ), e para encher um Molotov vazio ([Combinar](Combining)).

## Bombas de combustível {#fuel-outlets}
As bombas dos postos de gasolina espalhados pelo mapa são as bombas de combustível. Cada uma tem o seu próprio stock de combustível, que vai baixando à medida que as pessoas enchem jerricãs; começa com uma quantidade aleatória, e uma bomba vazia di-lo. Os stocks não são repostos enquanto o servidor corre.

![As bombas de um posto de combustível em San Fierro](images/places/fuel-station.png)

Para encheres um jerricã: fica a menos de 2 m de uma bomba, segura o jerricã nas mãos e usa a tecla de interação (`F`). Uma barra de progresso mostra o jerricã a encher até estar cheio (20 litros) ou a bomba secar.

## Abastecer um veículo {#refuelling-a-vehicle}
1. Segura um Jerricã de gasolina com combustível.
2. Fica junto ao tampão do depósito do veículo, de frente para ele e a olhar para ele, e prime `F` (a linha de teclas mostra *Abastecer* quando estás no sítio certo). A maioria dos carros tem o tampão do lado esquerdo, atrás da porta do condutor; alguns têm-no do lado direito, e as aeronaves têm um ponto de serviço à esquerda da fuselagem, atrás ou à frente da asa. O Voodoo, o Glendale, o Savanna, o Broadway, o Tornado e o Hustler tinham-no no meio da traseira e agora têm-no no painel traseiro esquerdo. O Monster B, cujo tampão ficava no alto, por cima da roda traseira direita, onde ninguém a pé lhe chegava, tem-no no canto traseiro esquerdo da caixa, atrás da roda. Noutro sítio qualquer uma dica diz para abastecer no tampão.
3. Corre uma barra de 3 segundos e até 10 litros passam do jerricã para o depósito.

Se o depósito já estiver cheio és avisado; um jerricã vazio é recusado. Um depósito cheio consegue-se com vários jerricãs, já que cada vez que manténs só passam no máximo 10 litros.

## Combustível de aviação {#jet-fuel}
As aeronaves a turbina usam combustível de aviação e não levam gasolina: o Leviathan, o Hunter, o Seasparrow, o Maverick, o News Chopper, o Police Maverick, o Raindance, o Shamal, o Hydra, o AT-400 e o Andromada. Um Jerricã de gasolina no bocal do depósito delas é recusado com *Esta aeronave usa combustível de aviação, não gasolina.* As aeronaves a pistão (Sparrow, Rustler, Skimmer, Beagle, Cropduster, Stuntplane, Nevada e Dodo) levam gasolina como qualquer outro veículo.

O combustível de aviação vem das **bombas de combustível de aviação** dos aeródromos, uma em cada:

| Aeródromo | Onde |
|:--|:--|
| Aeroporto de San Fierro | Ao lado dos três tanques de combustível com mangueiras, na placa junto ao hangar |
| Aeroporto de Los Santos | Na esquina da frente de um hangar da fila sul, virada para a pista de rolagem |
| Aeroporto de Las Venturas | Na esquina da frente do hangar oeste dos dois do norte, virada para a placa |
| Verdant Meadows | Na borda da placa, entre o parque de combustível vedado e o heliponto |

Uma bomba precisa de corrente. Nas costas tem uma caixa de eletricidade com uma alavanca: liga uma [Extensão elétrica](Extension-Cord) de um [Gerador](Generator) a trabalhar (a menos de 15 m) à tomada da caixa e puxa a alavanca. O motor da bomba carrega o Gerador, que gasta mais gasolina enquanto a alavanca está ligada.

De mãos vazias, tira a pistola da bomba no menu de interação. Uma mangueira desenrola-se atrás de ti até 15 m; se fores mais longe, a pistola volta para a bomba. No bocal do depósito de uma aeronave a turbina, mantém a tecla de interagir para bombear cerca de 20 litros por segundo. A bombagem para quando largas a tecla, quando o depósito enche, quando a bomba se esgota ou fica sem corrente (*A bomba não tem corrente*). Um veículo a gasolina recusa a pistola. Pendura a pistola no menu de interação junto à bomba; entrar num veículo ou pegar em alguma coisa também a devolve.

Cada bomba tem entre 1500 e 4000 litros quando o servidor arranca, tal como as bombas de gasolina, e só volta a encher no arranque seguinte. As aeronaves a turbina gastam o depósito como qualquer outro veículo.

## Quanto gasta {#how-fast-it-burns}
Um motor a trabalhar gasta o consumo do veículo pela distância percorrida (cerca de 12 a 16 litros por 100 km num carro, mais nos camiões e muito mais nas aeronaves), mais cerca de 3,6 litros por hora só por estar ligado, a andar ou parado. Desliga o motor quando estacionas.

## Dicas {#tips}
- Os veículos pequenos e as motas gastam pouco combustível; os camiões e as aeronaves têm depósitos grandes mas gastam muito. Vê a tabela de [Veículos](Vehicles) antes de escolheres um.
- Leva um jerricã sobresselente na mochila ou na mala.
- Um depósito vazio não é a única razão para um motor não arrancar: também precisa de uma bateria carregada, vê [Veículos](Vehicles).
- Tranca um veículo abastecido que deixes para trás, vê [Reparações e fechaduras](Repairing-and-Locks).

## Mapa {#map}
Postos de combustível (amarelo), com as bancadas de trabalho e as máquinas.

<a href="images/map/fixtures.png" target="_blank" rel="noopener noreferrer" title="Ver o mapa em tamanho total; Ctrl/Cmd-clique ou clique com o botão do meio para abrir num novo separador"><img src="images/map/fixtures.png" alt="Mapa"></a>
