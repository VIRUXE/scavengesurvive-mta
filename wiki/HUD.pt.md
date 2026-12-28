# HUD

O ecrã mostra apenas o que a tua personagem saberia: não há mapa, nem dinheiro, nem nível de procurado, nem relógio do GTA. O HUD aparece depois de a tua personagem nascer e fica escondido no ecrã de morte.

**É preciso o navegador integrado do MTA.** O HUD é desenhado por duas pequenas páginas web dentro do jogo, por isso o jogo precisa do navegador do MTA ligado (o separador Web Browser das Definições do MTA). Um cliente cujo navegador não arranca não joga: o servidor regista-o e, quando passar a aplicar a verificação, retira o jogador com uma mensagem a dizer que ligue o navegador.

<!-- shot:shot-hero-gameplay -->

<!-- shot:shot-hud-strip -->

## A faixa do lado direito {#the-strip-on-the-right-edge}

Tudo o que o HUD te diz sobre ti está numa faixa ao longo da margem direita do ecrã, em fichas de papel, etiquetas e retalhos de pano pousados sobre o mundo. Nada pisca: um valor baixo vê-se pela cor, âmbar quando está a ficar baixo e vermelho quando é preciso agir já. De cima para baixo:

- **Relógio**: a hora do jogo, de 24 horas, como `HH:MM`, numa ficha de papel. Um círculo a lápis vermelho é desenhado à volta dele enquanto a tua janela de combate está aberta depois de outro jogador te ferir; ver [Desligar em combate](Combat-Log). O rumo da bússola que o antigo [relógio](Watch) mostrava já não existe.
- **Nome da área**: uma ficha pousada durante alguns segundos quando entras num bairro novo e depois levantada. Não aparece dentro de edifícios.
- **Item na mão**: o modelo do que seguras, pousado num retalho de lona, com o nome por baixo. Uma arma de fogo carregada mostra também `carregador / reserva` (por exemplo `10 / 0`); vê [Armas de fogo](Firearms).
- **Medidores**: fichas pequenas com dez quadrados sombreados. Quantos menos quadrados, menos tens. Cada um é sombreado a verde quando está bem, âmbar quando está baixo e vermelho quando é crítico:
  - **Vida**, âmbar abaixo de 60 e vermelho abaixo de 40, onde o ecrã começa a escurecer ([Saúde](Health)).
  - **Colete**, só enquanto vestes um. Segue os pontos do colete (cheia a partir de 100) e desce a cada tiro no peito; o número exato continua no mosaico `TORSO` do inventário. Vê [Colete](Armour).
  - **Comida** e **Água**, âmbar abaixo de 30 e vermelho abaixo de 20, onde custa vida ([Comida e bebida](Food-and-Drink)).
  - **Fôlego**, só enquanto os pulmões não estão cheios (a nadar ou a mergulhar), âmbar abaixo de 50 e vermelho abaixo de 25.
  - **Proteção** e **Veneno**, para a [Nuvem tóxica](Toxic-Cloud): o quanto estás protegido (máscara e abrigo) enquanto tiveres uma máscara posta ou houver uma nuvem no mapa, vermelho enquanto o gás entra, e o teu nível de veneno enquanto tiveres algum.
- **Carimbos**: um carimbo de borracha para uma condição em vigor: `A respirar gás` enquanto o gás passa pela tua proteção, `A sangrar` enquanto sangras ([Hemorragias e feridas](Bleeding-and-Wounds)).
- **Lista de teclas**: etiquetas de papel, a tecla em letra simples e a ação à mão; vê abaixo.
- **Voz**: os nomes dos jogadores que ouves a falar e, enquanto falas, um carimbo com o teu canal; vê [Voz](Voice).
- **Competências**: uma ficha `+Reparação` durante 5 segundos depois de uma ação treinar uma [competência](Skills) e, por baixo, uma ficha pequena por competência com a sua barra (as dez mais altas, quando tens mais). Ficam guardadas enquanto uma janela com o rato está aberta, uma dica de ajuda cobre o canto, ou estás a colocar uma defesa.
- **Nome do veículo**: enquanto conduzes, o nome do veículo numa ficha de título. As portas, o motor, o combustível e a velocidade estão no [Painel do condutor](Drivers-Dashboard), em baixo ao centro; os danos vêem-se no próprio veículo, como fumo do motor e danos na carroçaria. Vê [Veículos](Vehicles), [Combustível](Fuel) e [Reparações e fechaduras](Repairing-and-Locks).
- O endereço do **site** `scavengesurvive-reborn.com` aparece ao lado do emblema SS, no canto inferior direito.

O radar, o dinheiro, o relógio, as estrelas de procurado, as barras de vida e de colete, o ícone da arma, o nome da área e o medidor de fôlego do próprio GTA estão escondidos; só a **mira** fica enquanto apontas. Os outros jogadores não têm etiqueta de nome nem barra de vida por cima da cabeça: só sabes quem alguém é pelo que te disser. (A equipa de serviço vê etiquetas próprias, vê [Denúncias e banimentos](Reports-and-Bans).) A equipa de serviço não vê medidores seus; ao observar um jogador vê os dele.

## Lista de teclas {#key-list-right-side}

As etiquetas da faixa listam o que as tuas teclas fazem neste momento: a tecla em letra simples, a ação à mão. Segue as teclas que atribuíste (vê [Controlos](Controls)) e muda com o que seguras e o que tens perto, por exemplo:

| Situação | Linhas |
|:--|:--|
| Mãos vazias | `Tab Abrir inventário`; `Y Sacar arma` com uma arma no coldre; `N Retirar saco` com um saco vestido; `F Retirar algemas` junto a um jogador algemado |
| A segurar uma arma de fogo | `Y Guardar arma` (ou `Guardado`), `R Recarregar`, `N (Manter) Descarregar`, `N Largar item` ou `N Dar item` (um jogador a menos de 1,5 m), `Tab Abrir inventário` |
| A segurar outra coisa | `Y Guardado`, `N Largar item` / `N Dar item`, `Tab Abrir inventário`, mais o uso do item: `F Comer`, `F Cozinhar` (junto a uma fogueira), `F Beber`, `F Abrir bolsa a tiracolo`, `Y Vestir`, `F Vestir roupa`, `F Vestir colete`, `F Tomar comprimidos`, `F Ler bilhete`, `F Localizar telemóvel`, `F Lançar a linha`, `F Colocar escudo`, `F Desconstruir` (Pé de cabra; `F Abrir · <caixa>` junto a uma caixa) |
| Perto de coisas | `F Abrir` / `F (Manter) Apanhar` num saco ou caixa no chão; `F Aceder à máquina` / `F (Manter) Menu da máquina`; `E Abrir porta`, `Fechar porta` ou `Porta trancada` numa porta de veículo habitável; `F Subir a escada`, `Agarrar a tirolesa`, `Largar`; `F Abrir caixote de provisões` / `Abrir esconderijo de armas`; a etiqueta de um botão (`E` num que mexe uma porta ou portão); as linhas da [blindagem](Vehicle-Armour) (`Prender ao reboque`, `Pegar no maçarico`, `Soldar painel`, `Rebarbar painel`...) |
| A conduzir | `R Abrir rádio` (`(Manter) Abrir rádio` com uma arma de fogo na mão) e `Engatar reboque` / `Desengatar reboque` na tecla de engate quando um reboque está ao alcance ou rebocado |

A lista fica escondida enquanto uma janela está aberta e enquanto estás inconsciente.

## Em baixo ao centro: notas {#bottom-centre-notes}

Uma segunda pequena página web fica em baixo ao centro do ecrã, acima do [Painel do condutor](Drivers-Dashboard) enquanto conduzes. Tem três tipos de nota de papel:

- **Texto de ação**: uma nota de papel, substituída por cada nova mensagem e desaparecida ao fim de 3 segundos: `Equipado`, `Mala trancada`, `São precisas mais 2 ranhuras`, `Motor cortou`, `Ferido: cabeça  -12 PV  (a sangrar)`, `2 feridas curadas`... Uma recusa é escrita a vermelho. Os avisos que duram enquanto algo está a acontecer (a `Bateria 40%` dos óculos, a colocação de blindagem de veículo, a contagem das porcas das rodas, as chaves do cadeado) usam a mesma nota.
- **Faixa de progresso**: uma faixa impressa de quadrados que o sombreado a lápis vai enchendo enquanto decorre uma ação mantida (reparar, reabastecer, um tratamento, soldar, lançar uma linha...), com uma etiqueta quando há. É cancelada quando te mexes ou largas a tecla. A mesma faixa mostra um desmaio enquanto estás inconsciente.
- **Dicas de ajuda**: uma nota maior com uma dica para o que estás a fazer, por vezes com uma linha em tinta suave por baixo. A dica ao entrar num veículo danificado fica 20 segundos. `/tooltips` liga e desliga-as, junto com as dicas no chat ([Chat](Chat)); a escolha fica guardada na tua conta.

## Noutros pontos do ecrã {#elsewhere-on-the-screen}

- **Indicador do rádio**: enquanto um dos teus rádios está ligado, um pequeno indicador mostra a frequência, o sinal e a bateria em baixo à esquerda ([Rádio](Radio)). Ele, o painel do condutor e a escuridão abaixo são desenhados diretamente no ecrã, não na faixa.
- **Temperatura das armas**: não tem barra própria; um veículo armado mostra-a como um indicador e uma legenda de aviso no [painel do condutor](Drivers-Dashboard#weapon-temperature).
- **Escuridão**: o ecrã escurece cada vez mais abaixo de 40 de vida. Os analgésicos e a Adrenalina escondem-na, vê [Drogas](Drugs).
- **Contagem da lista branca**: `Não está na lista branca / Tempo restante mm:ss` no topo do ecrã quando a lista branca do servidor é ligada e não estás nela, vê [Conta e início de sessão](Account-and-Login).
- **Ecrã de morte**: vê [Morte](Death).

## Janelas {#windows}
- **Janelas de lista** (o inventário, sacos, malas, o menu de denúncias...): um título com `(usado/tamanho)` para os contentores, linhas com a selecionada a vermelho, uma barra de deslocamento e dois botões. `Enter` prime o botão da esquerda, `Escape` o da direita. Vê [Inventário](Inventory).
- **Caixas de mensagem e de entrada** (início de sessão, o texto de boas-vindas, bilhetes, a introdução da frequência, a linha do legista de um corpo): `Enter` e `Escape` são os dois botões; `Ctrl+V` cola num campo.
- **Janelas de informação** (`/help`, `/rules`, `/admins`, `/credits`, `/chatinfo`, `/mstats`): fecham com o botão Fechar, `Escape` ou `Enter`.
- O **painel de rádio** ([Rádio](Radio)), o **teclado numérico** ([Teclados numéricos](Keypads)) e o **painel de ajuste** dos itens colocados ([Construção](Constructing)) têm páginas próprias.
- A **caixa de chat** no canto superior esquerdo é a do MTA; vê [Chat](Chat).
