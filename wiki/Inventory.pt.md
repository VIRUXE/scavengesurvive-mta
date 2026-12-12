# Inventário

Abre o inventário com `Tab` (reatribuível nas definições de teclas do MTA). É o ecrã onde geres tudo o que carregas. Só abre quando o pedes (a tecla, ou ao abrir um contentor): apanhar, guardar ou usar algo não o abre.

## Disposição {#layout}
O teu equipamento aparece disposto como o que se apanhou num dia de busca, em cima de uma bancada: cada item é o seu modelo 3D verdadeiro pousado numa superfície, com o nome numa etiqueta de papel. O jogo continua visível ao meio.

- **Em cima à esquerda, a ficha de saúde:** uma ficha de papel com o desenho de um corpo. Cada ferida aparece rodeada a vermelho no sítio onde está (cabeça, torso, cada braço, virilha, cada perna) com o número de feridas, e a hemorragia fica escrita a vermelho no fundo da ficha, com a sua taxa. Por baixo, `Fome`, `Sede` e a probabilidade de ficares inconsciente são tiras de dez quadrados, a verde, a âmbar abaixo de 50 e a vermelho abaixo de 20 no caso da fome e da sede. As [infeções](Infection), o veneno e as [drogas](Drugs) ativas aparecem como carimbos. Vê [Saúde](Health) e [Hemorragia e feridas](Bleeding-and-Wounds).
- **Ao lado da ficha, o que tens vestido:** um lugar para a cabeça, a cara, os olhos ([óculos](Goggles)), o torso, as costas e o coldre. Vê [Roupa e chapéus](Clothes-and-Hats), [Colete](Armour) e [Coldre](Holster).
- **Em baixo à esquerda, Chão:** os itens ao teu alcance (2 m, sem parede pelo meio). A superfície é o chão que pisas: relva, areia, alcatrão, betão e assim por diante.
- **Em baixo ao centro, Na tua mão:** o único item que seguras.
- **À direita:** os teus bolsos (ganga), o saco que levas vestido sobre o seu próprio forro e, por baixo, o que tiveres aberto: a mala de um veículo, um porta-luvas, uma caixa, um cacifo ou uma máquina, cada um com o seu fundo (uma carrinha de caixa aberta mostra a caixa de chapa canelada, uma carrinha fechada o chão de contraplacado, um caixote o cartão). Um rádio que leves tem *Definições do rádio* e *Ligar* / *Desligar* nas suas próprias ações (vê [Rádio](Radio)).

Os bolsos, o saco e o contentor aberto têm uma fita amarela ao lado do nome: um troço por item, tão comprido quanto o espaço que ocupa, e quanto espaço sobra.

<!-- shot:shot-inventory -->

## Como se usa {#using-it}

| Faz isto | Para |
|:--|:--|
| Arrastar um item para outro sítio | Movê-lo para lá: bolsos, saco, contentor aberto, mão, um lugar no corpo, ou o chão para o largar (largá-lo fora de todas as superfícies também o larga). O sítio fica com contorno branco se o item couber e vermelho se não couber |
| Duplo clique num item | Fazer a sua primeira ação (normalmente pegar nele) |
| Clique direito num item | Ver todas as suas ações |
| Passar o rato por cima de um item | Ler os seus detalhes |
| `Esc`, `Tab` ou o botão Fechar | Fechar o inventário |

Quando o servidor recusa um movimento, o motivo fica escrito a vermelho no próprio item.

Se o inventário novo não conseguir arrancar no teu computador, abre a lista antiga no lugar dele.

## Capacidade {#capacity}
O teu inventário tem **6 ranhuras**. Cada item ocupa tantas ranhuras como o seu tamanho (um item de tamanho 3 ocupa 3 ranhuras); vê [Tamanhos dos itens](Item-Sizes) e [Catálogo de itens](Item-Catalogue). Os itens demasiado grandes para guardar, como os caixotes grandes, só podem ser levados nas mãos, num veículo ou numa caixa.

Um saco vestido acrescenta as suas próprias ranhuras. Quando o inventário está cheio, os itens vão para o saco; vê [Contentores e sacos](Containers-and-Bags) para os tamanhos.

## Mãos {#hands}
Seguras um item de cada vez. Prime `F` para pegar nas mãos no item mais próximo a menos de 2 m; um item atrás de uma parede ou de uma porta fechada não conta. Depois:

| Tecla | Ação |
|:--|:--|
| `F` (manter 500 ms) | Apanha um saco ou uma caixa que esteja ali com tudo o que tem dentro (um toque abre-o), ou um Cartaz, um corpo ou um Vaso (um toque lê-o ou inspeciona-o) |
| `Y` | Guardar: no inventário, depois no saco se o inventário estiver cheio. Uma arma que possa ir ao coldre vai para o coldre, um saco é vestido, um paraquedas vai para as costas |
| `N` | Largar o item. Com outro jogador a menos de 1,5 m, o item é-lhe entregue |
| `N` (manter 300 ms) | Descarregar uma arma de fogo e largar a sua lata de munições |
| `N` com as mãos vazias | Tirar um paraquedas vestido, ou então o teu saco vestido, para as mãos |
| `Y` com as mãos vazias | Sacar a arma que tens no coldre |

Ao largar ou plantar um item, o jogo verifica o espaço à volta do modelo contra paredes, o chão e veículos. Os outros itens não são obstáculo: um painel pode ser pousado a tocar ou a atravessar outro já construído, para ser construído mesmo ao lado dele, desde que vejas o local. Um item comprido (um painel, um portão) vai primeiro para 1 m à frente, e só mais longe quando esse local está ocupado. Se não houver um local livre por perto, o item fica nas tuas mãos. Ao saíres do servidor, o item também fica nas tuas mãos se o servidor não conseguir verificar um local livre.

Se o item não couber nem no inventário nem no saco, manténs-o nas mãos e és avisado de que são precisas mais ranhuras.

## Itens grandes {#big-items}
Alguns itens levam-se com as duas mãos, com uma animação de levantar e uma pose de transporte: rodas, as caixas, caixotes, cartões e sacos do lixo espalhados pelo mapa, painéis metálicos e portas, o BBQ, a Máquina de soldar, o Gerador, o Cilindro de gás, o Vaso, os Dados, uma Fogueira, um corpo e mais alguns. Nunca entram no teu inventário nem num saco (*Demasiado grande para guardar, vai num veículo ou numa caixa*), e não consegues entrar num veículo enquanto seguras um. Larga-o, entrega-o, ou mete-o numa mala ou numa caixa arrastando-o para lá, ou com `Y` enquanto esse contentor estiver aberto.

## Entregar itens {#handing-items-over}
Com um item na mão e outro jogador a menos de 1,5 m, `N` entrega-lho em vez de o largar. As mãos dele têm de estar vazias, e nenhum de vós pode estar algemado, inconsciente, com as mãos no ar ou em serviço de staff. Vês *Entregaste* e ele vê *Entregaram-te um item*. Um saco ou uma caixa passa com o seu conteúdo.

## Ações do inventário {#inventory-actions}
Clica com o botão direito num item para veres as suas ações:

- **Equipar** pega no item com as mãos (têm de estar vazias).
- **Usar** usa-o onde está, por exemplo para comer comida ou ler um bilhete.
- **Vestir** põe um chapéu, uma máscara, um colete, uma arma de coldre ou roupa; **Tirar** tira o que tens vestido.
- **Combinar** aparece quando seguras alguma coisa: vê [Combinar](Combining).
- **Mover para ...** envia o item para o saco, a mala ou o contentor abertos, ou de volta para os bolsos. Arrastá-lo para lá faz o mesmo.
- O item que tens na mão tem **Guardar**, **Guardar em ...** e **Largar**; um item no chão tem **Apanhar**, e uma caixa ou um saco no chão tem **Abrir**.

## Nomes dos itens {#item-names}
Alguns nomes trazem o seu estado: a comida lê-se `(Cozinhado)` ou `(Cru)`; uma bebida `Garrafa (Água 0.4/0.50)` ou `(Vazia)`; uma arma de fogo as suas balas e munições, `M9 (10/7, 9mm, Ponta oca)`; um Bilhete as suas primeiras palavras ou `(Em branco)`; uma Pistola de choques `(Carregada)` ou `(Descarregada)`; as Sementes a sua quantidade e tipo; uma Botija de gás os seus quilogramas; uma Bateria de carro a sua carga, `Bateria de carro (82%)`; uma Chave o tipo de veículo para que foi cortada, `Chave de carro`, `Chave de barco`, `Chave de reboque`; um Cadeado e corrente `(Cortado)` ou `(Intacto)`; um Código o seu dígito; a Roupa o conjunto que contém; os Comprimidos e os Injetores a sua droga.

## Itens no chão {#items-on-the-ground}
![Um cachorro-quente no chão com a sua etiqueta](images/world-item-hotdog.jpg)

Os itens que estão no mundo são mostrados a menos de 150 m de ti. A menos de 4 m cada um mostra o seu nome numa etiqueta amarela (maior a menos de 3 m), escondida enquanto houver uma parede entre ti e ele; uma defesa construída mostra os seus pontos de vida a partir dos 10 m, e o texto de um Cartaz lê-se a 25 m. Apanhar um item mostra uma dica sobre ele durante 20 segundos; `/tooltips` liga e desliga as dicas.

## Largar tudo {#dropping-everything}
`/dropall` larga tudo o que carregas, vestes e seguras num anel à tua volta e levanta-te as mãos, sem te matar; uma morte larga tudo da mesma maneira, mais um item de Roupa e um corpo. Vê [Morte](Death) e [Render-se e desarmar](Surrender-and-Disarm).

Vê também [Tamanhos dos itens](Item-Sizes), [Contentores e sacos](Containers-and-Bags) e [Coldre](Holster).
