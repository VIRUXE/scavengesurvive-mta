# Rádio

![Rádio](images/items/2966_mobile1993b.png)

O chat de rádio (`/r`), a voz de rádio e as estações de emissão precisam de um **rádio**: um aparelho que levas contigo, colocas ou usas num veículo, ligado e com energia. Já ninguém tem um rádio integrado de borla. A frequência fica definida no aparelho e acompanha-o, não a tua personagem. O chat local (`/l`) e o global (`/g`) não precisam de rádio.

Sem um rádio a funcionar, `/r`, o modo rádio e a voz de rádio são recusados com uma mensagem a dizê-lo. Quem lê cada modo de chat e o aspeto das linhas estão em [Chat](Chat); os comandos em [Comandos](Commands).

## Aparelhos {#devices}

| Aparelho | Emite | Alcance | Energia | Notas |
|:--|:--|--:|:--|:--|
| Rádio (portátil) | sim | 800 m | [Bateria de ferramenta](Tool-Battery), 120 minutos ligado | Toca estações; altifalante ou auricular. |
| Rádio de campanha | sim | 3 000 m | Bateria de ferramenta, 180 minutos | Toca estações; altifalante ou auricular. |
| Telefone satélite | sim | ilimitado, sem precisar de mastro | Bateria de ferramenta, 45 minutos | Só funciona ao ar livre, sob céu aberto. Muito raro: no máximo um no servidor a partir de saque. |
| Aparelhagem portátil (Boombox) | não, só recebe | ouve-se a 45 m à volta | Bateria de ferramenta, 90 minutos | Toca estações em voz alta para quem está perto. |
| Conjunto de rádio | sim | 5 000 m | Um [Gerador](Generator) com combustível a trabalhar a menos de 8 m, ou um edifício com a rede elétrica ligada | Colocado. Modo bidirecional ou de Emissão. |
| Mastro de antena | nenhum | nenhum | nenhuma | Colocado a menos de 6 m de um Conjunto de rádio: o conjunto chega uma vez e meia mais longe (x1,5). |

Os minutos são para uma Bateria de ferramenta cheia; um rádio desligado não gasta nada.

## Energia {#power}

Um rádio que levas contigo funciona com uma [Bateria de ferramenta](Tool-Battery) montada nele. Mete ou tira a bateria no painel do rádio (*Colocar bateria* / *Retirar bateria*) com uma bateria nas mãos ou no inventário. Um rádio ligado sem energia tem o visor apagado, e o painel diz o motivo a vermelho. O Conjunto de rádio não tem bateria: precisa de um Gerador com combustível a trabalhar a menos de 8 m, ou de um edifício com a rede elétrica ligada.

## Alcance e sinal {#reach-and-signal}

A qualidade do sinal desce com a distância, de 1 no emissor a 0 no limite do alcance. Abaixo de 0,3 o texto chega truncado (letras trocadas por pontos) e a voz fica mais baixa, com ruído. Dois rádios ouvem-se quando as frequências diferem menos de 0,05 MHz.

Um rádio ligado ouve-se a quem está perto dele, pelo altifalante, tanto as linhas como a voz. O modo auricular do Rádio portátil e do Rádio de campanha mantém-no privado.

### Mastros {#masts}

Oito mastros do mundo repetem qualquer transmissão que ouçam, cada um com 3 500 m de alcance, mas só enquanto o seu local de energia estiver aceso. Um local acende-se ligando um Gerador com combustível à sua caixa da rede.

| Mastro | Caixa da rede |
|:--|:--|
| Radar do aeroporto de Los Santos | Bomba de combustível do aeroporto de LS |
| Mastro de radar de Mulholland | Parque de estacionamento dos projetos de East Los Santos |
| Radar do aeroporto de San Fierro | Bomba de combustível do aeroporto de SF |
| Emissor de Missionary Hill | Bomba de combustível do aeroporto de SF |
| Mastro no telhado do centro de San Fierro | Bomba de combustível do aeroporto de SF |
| O Big Ear | Drive-in de Fort Carson |
| Radar da Área 69 | Bomba de combustível de Verdant Meadows |
| Radar do aeroporto de Las Venturas | Bomba de combustível do aeroporto de LV |

Sem nenhum aceso, um rádio só chega até ao seu próprio alcance.

## Estações {#stations}

Seis frequências fixas têm estações de emissão. Uma estação só está no ar enquanto o local de energia do seu emissor estiver aceso, exceto o circuito de emergência. As estações tocam nos aparelhos marcados "toca estações" acima. As frequências são reservadas: ninguém pode emitir nelas.

| Frequência | Estação | No ar enquanto aceso |
|--:|:--|:--|
| 88,3 | Emissão de Emergência (filmes de defesa civil) | sempre |
| 91,7 | Capitol Wire | aeroporto de LS |
| 95,2 | Static Orbit | Área 69 (bomba de Verdant Meadows) |
| 101,4 | Salão da Era do Jazz | aeroporto de LV |
| 104,6 | Blue Parlor Radio | Missionary Hill (bomba do aeroporto de SF) |
| 107,2 | Leituras da Meia-Noite | o Big Ear (drive-in de Fort Carson) |

Todo o áudio é de domínio público ou CC0. Os ficheiros de áudio ainda não estão no servidor, por isso as estações estão silenciosas por agora; os emissores, a sintonia e a procura já funcionam.

## Rádios de veículos {#vehicle-radios}

Os veículos têm um rádio integrado, sem item. Funciona com a chave em ACC ou o motor a trabalhar e uma bateria no compartimento, e aumenta o consumo da bateria enquanto está ligado. O tipo depende do desenho do painel de instrumentos (ver [Veículos](Vehicles)):

| Veículos | Rádio | Alcance |
|:--|:--|--:|
| Carros clássicos, normais e desportivos | Rádio de carro, só recebe (estações e escuta numa frequência) | nenhum |
| Todo-o-terreno, camiões, máquinas | Rádio CB, bidirecional, também toca estações | 2 500 m |
| Barcos, hovercraft | Rádio marítimo, bidirecional, também toca estações | 2 500 m |
| Helicópteros, aviões, jatos, tanque | Comunicações, bidirecional, sem estações | 4 000 m, e mais com a altitude |
| Veículos de polícia, ambulância, bombeiros e exército | Rádio de despacho, bidirecional, sem estações | 3 000 m |
| Motas, scooters, quads | nenhum: leva um portátil | nenhum |

O rádio de despacho está nos Police 1 a 3, Ranger, Enforcer, FBI Truck, FBI Rancher, HPV1000, Ambulance, Firetruck, Barracks, Patriot, SWAT, Coastguard, Predator e Police Maverick. O condutor vê o rádio no painel de instrumentos.

## Conjunto de rádio e Emissão {#radio-set-and-broadcast}

O Conjunto de rádio é colocado no mundo. No modo bidirecional funciona como qualquer rádio, com grande alcance. No modo de **Emissão** a tua voz e as linhas de rádio seguem num só sentido para todos os sintonizados na sua frequência; só um emissor pode usar uma frequência, e as frequências das estações são recusadas. Põe um **Mastro de antena** a menos de 6 m para lhe esticar o alcance em metade.

## Abrir o painel {#opening-the-panel}

Prime `R` ou escreve `/radio` para abrir o painel do teu rádio **ativo** (com uma arma de fogo recarregável na mão, mantém `R` durante um momento; um toque recarrega). Fecha-o com Escape ou com o botão Fechar.

Com vários rádios ligados, o ativo é **o que ligaste primeiro**: é por ele que falas e é ele que aparece no HUD, onde quer que o leves (mão, bolso ou saco). Os outros só ouvem, cada um na sua frequência, e o painel deles diz isso mesmo. Desliga o primeiro e o seguinte que ligaste passa a ser o ativo; se esse não puder emitir (uma Aparelhagem portátil, uma bateria gasta) é usado o seguinte que possa. Uma mensagem que chegue a dois dos teus rádios ouve-se uma só vez, com o melhor sinal. Sem nenhum rádio ligado, `R` abre o rádio do veículo quando estás sentado num que o tenha, senão o que abriste por último.

Os teus rádios são qualquer rádio que tragas contigo (mãos, bolsos, saco), o do veículo, e um conjunto ou rádio colocado ao alcance do braço. Com vários, esquerda e direita alternam entre eles no painel. Podes ainda usar um rádio que seguras, escolher *Definições do rádio* ou *Ligar* / *Desligar* na sua linha do [inventário](Inventory), ou *Usar rádio* no menu de interação de um colocado.

<!-- shot:shot-radio-panel -->

O painel define:

- **Energia**: ligado ou desligado.
- **Frequência** de 87,5 a 108,0: o botão avança 0,5, a roda do rato por cima faz o ajuste fino de 0,01, ou clica na frequência para escrever uma.
- Três botões de **memória**: mantém um premido para guardar a frequência, prime-o para a recuperar.
- **Procurar** a próxima estação no ar.
- **Volume** de 0 a 10.
- **Altifalante ou auricular** (Rádio portátil e Rádio de campanha).
- **Bidirecional ou Emissão** (Conjunto de rádio).
- **Bateria** dentro ou fora.

As definições ficam guardadas no aparelho. Um rádio que levas contigo só se sintoniza enquanto o **seguras na mão**: num bolso, num saco, vestido, ou no chão ao alcance, continua a poder ser ligado e desligado, e ter o volume, o auricular, a bateria e a gravação de memória alterados, mas o botão, o ajuste fino, a escrita, a procura, a recuperação de memória e `/freq` são recusados com *Segura o rádio na mão para o sintonizar*. Um Conjunto de rádio e os rádios de veículos sintonizam-se como antes.

Enquanto um dos teus rádios está ligado, o HUD mostra a face dele em baixo à esquerda do ecrã, e cada tipo de rádio tem a sua: o portátil é um walkie-talkie de borracha com visor verde, o Rádio de campanha um aparelho militar verde-azeitona com contador de tambor e um medidor de agulha, o Telefone satélite um telefone tijolo com visor âmbar e teclado, a Aparelhagem portátil tem os dois altifalantes e a porta da cassete, o Conjunto de rádio uma caixa de madeira com mostrador iluminado, e um passageiro vê o rádio do painel do veículo. Todas as faces mostram a frequência, o nome da estação ou BIDIR., o sinal, a bateria nos aparelhos a bateria e uma luz de transmissão.

## Comandos {#commands}

| Comando | O que faz |
|:--|:--|
| `/radio` | Abre o painel do teu rádio ativo. |
| `/radio on`, `/radio off` | Liga ou desliga o rádio ativo. |
| `/freq <87.5-108.0>` | Sintoniza o rádio ativo; um rádio que levas contigo tem de estar na tua mão. |
| `/r [texto]` | Chat de rádio; ver [Chat](Chat). |

## Fazer o Conjunto de rádio e o Mastro de antena {#crafting}

Ambos se fazem no chão: segura a ferramenta, larga os ingredientes juntos, fica ao lado deles e mantém `F` durante cerca de 25 segundos. A janela `/recipes` do jogo lista-os.

| Item | Ferramenta | Ingredientes |
|:--|:--|:--|
| Conjunto de rádio | [Chave de fendas](Screwdriver) | [Amplificador pequeno](Small-Amp), [Recetor](Receiver), [Fonte de alimentação](Power-Supply), [Caixa de fusíveis](Fuse-Box) |
| Mastro de antena | [Martelo](Hammer) | [Estrutura metálica](Metal-Frame), 2 [Metal refinado](Refined-Metal), 2 [Sucata](Scrap-Metal) |

## Onde encontrar {#where-to-find}

Cada número é a probabilidade, em percentagem, de uma tirada de saque nessa tabela.

| Item | Encontra-se em |
|:--|:--|
| Rádio | polícia 12, civil 4, industrial 3, sobrevivente 3 (saque do mundo) |
| Rádio de campanha | militar 3 (mundo) e 2 (veículos), polícia 2 (mundo) |
| Aparelhagem portátil | civil 3 e sobrevivente 2 (mundo), civil 1,5 (veículos) |
| Telefone satélite | militar 0,1 (mundo e veículos), polícia 0,05 (mundo); nunca mais de um no servidor |
| Amplificador pequeno | civil 3 e industrial 3 (mundo), civil 1 (veículos) |
| Recetor | também civil 1 no mundo |
| Bateria de ferramenta | também civil 2, polícia 3 no mundo |

Ver também [Chat](Chat), [Voz](Voice), [Comandos](Commands) e [Controlos](Controls).
