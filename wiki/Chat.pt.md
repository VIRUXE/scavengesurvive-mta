# Chat

Prime `T` (a tecla de chat do MTA) para escreveres. O modo em que estás decide quem lê cada linha que envias; os separadores por baixo da linha que estás a escrever mostram-no e mudam-no. O modo rádio precisa de um [rádio](Radio) ligado e com energia. Os comandos estão em [Comandos](Commands).

## A janela de chat {#the-chat-window}

O chat é uma pilha de tiras de papel no canto superior esquerdo, uma por linha, cada uma a dizer quem falou e como a linha te chegou.

- **Ler.** Uma linha nova traz a pilha de volta; ao fim de cerca de 14 segundos sem nada de novo é arrumada, e regressa com a linha seguinte ou quando prémes `T`.
- **Escrever.** `T` abre uma tira para escreveres, com tudo o que foi dito antes por cima (a roda do rato recua pelas últimas 120 linhas). `Enter` envia, `Escape` arruma. Enquanto está aberta nenhuma tecla chega ao jogo. As setas para cima e para baixo trazem de volta o que enviaste antes.
- **Para onde vai.** Os separadores por baixo da tira são os modos: Perto, Todos, a frequência do teu rádio (só com um rádio ligado, ou enquanto ainda estás no modo rádio) e, para a staff, Staff. `Tab` passa ao seguinte, um clique escolhe um.
- **Comandos.** Escreve `/` e os comandos que podes usar aparecem listados com o que cada um faz, e a lista aperta à medida que escreves; `Tab` ou `Enter` escolhe um. Um comando que precisa de alguma coisa mostra então uma caixa com nome para cada coisa que recebe (um jogador, uma frequência, um motivo), diz para que serve a caixa e oferece as escolhas que existem: os jogadores online pelo nome da conta, ou as palavras que o comando aceita numa fila de botões (clica num, ou percorre-os com as setas e escolhe com `Tab` ou `Enter`). `Espaço` ou `Tab` passa à caixa seguinte, `Backspace` numa caixa vazia volta atrás. A staff vê também os seus comandos, só os que o seu nível e o serviço permitem.
- **Outras línguas.** Uma linha escrita noutra língua recebe a tradução por baixo um instante depois, com o nome da língua de origem, escrito na tua língua.
- **Teclado.** Acentos, teclas mortas e outros alfabetos escrevem-se como em qualquer campo de texto, e `Ctrl+V` cola. Os métodos de introdução que compõem caracteres numa janela flutuante (chinês, japonês) não funcionam no navegador do MTA.
- **Sem o chat web.** Se o navegador do jogo não arrancar no teu computador, a caixa de chat do próprio MTA mantém-se e mostra as mesmas linhas em texto.

## Modos {#modes}
Escreve `@` e parte de um nome. No chat global, a lista inclui jogadores online e membros do Discord. Usa as setas e Tab para escolher uma linha. **MTA** insere `@nome` como texto simples. **Discord** insere `@discord:nome` e pode notificar esse membro quando enviares a mensagem. Nos outros canais só aparecem jogadores.

| Modo | Comandos | Quem lê | Aspeto |
|:--|:--|:--|:--|
| Local | `/l`, `/local` | jogadores a menos de 40 m de ti | papel iluminado, marcada `Perto` com a distância a que foi dita (`12 m`) |
| Global | `/g`, `/global` | todos no servidor que não desligaram o global, e o canal do Discord (mais abaixo) | papel simples, marcada `Todos` |
| Rádio | `/r` | todos ao alcance do teu rádio e sintonizados a menos de 0,05 MHz da sua frequência, e quem estiver perto de um rádio que a toque em voz alta; o texto fica truncado quando o sinal é fraco | uma fita de etiquetas escura em letra simples, marcada com a frequência do rádio (`98.12`) |
| Admin | só staff | a staff | carimbada `Staff` |

Escrever só o comando muda o teu modo (`You turn your radio on to the global frequency.`); escrevê-lo com texto envia essa linha nesse modo sem mudares. Sem um rádio ligado e com energia, `/r` e o modo rádio são recusados com uma mensagem; o chat global e o local não mudam. Todos os logins começam em global; a frequência vive no rádio, não na tua personagem. Quando entras no servidor vês as últimas 6 linhas globais enviadas antes de chegares (do jogo e do Discord) sob o cabeçalho *Chat global recente*; as linhas locais, de rádio, de admin e de `/me` nunca são repetidas.

<!-- shot:shot-chat-radio -->

- Uma linha local ou `/me` que ninguém está perto o suficiente para ler leva a nota *Ninguém por perto viu a tua mensagem. /g &lt;mensagem&gt; fala para todos.*
- `/me <texto>` envia uma linha de ação, `Nome texto`, aos jogadores a menos de 40 m.
- `/quiet` desliga e liga o teu recetor global. Desligado esconde todas as linhas globais, incluindo as do Discord; continuas a poder enviar linhas globais.
- `/freq <87.5-108.0>` sintoniza o rádio ativo (um que levas contigo tem de estar na tua mão), `/radio` abre o seu painel, `/chatinfo` mostra isto no jogo.
- Uma linha comprida quebra dentro da sua tira (na caixa de chat do próprio MTA, uma linha com mais de 128 caracteres continua numa segunda linha).
- Enviar três linhas num segundo silencia-te durante 30 segundos (*Muted from global chat for 30 seconds for chat flooding*). Um silêncio bloqueia todos os modos e a tua voz; ver [Denúncias e banimentos](Reports-and-Bans).

## Voz {#voice}
A voz com carregar-para-falar (a tecla de voz do MTA, definida nas definições do MTA) segue as mesmas regras: os jogadores a menos de 40 m ouvem-te sempre, e em modo global ou rádio os jogadores que leriam o teu texto também te ouvem. Enquanto estás silenciado, ninguém te ouve e o jogo diz-to uma vez.

## Linhas do servidor {#lines-from-the-server}
- Quando entras, lês a linha laranja de direitos de autor e, se a staff definiu uma, a mensagem do dia num cartão próprio no topo do chat, carimbado `Mensagem do dia` (`/motd` mostra-a de novo); todos leem `Name has joined`.
- De 5 em 5 minutos uma dica ` >  ` a azul ensina uma coisa sobre o jogo, na tua língua e com as teclas que tens atribuídas; 32 dicas vão alternando. `/tooltips` desliga-as junto com as dicas de ajuda ([HUD](HUD)).
- As tiras de margem pontilhada, em letra simples, são o servidor a falar contigo: avisos, mensagens da staff, respostas a comandos. Âmbar é um aviso, vermelho uma recusa ou um dano.
- As linhas do próprio MTA (a ligação, uma mudança de nick) ficam só na consola `F8`.
- As linhas `[Admin]` existem só para a staff; nunca as vês.

## Discord {#discord}
O servidor está ligado a um servidor de Discord.

- As tuas linhas de chat **global** são reencaminhadas para o canal `#in-game-chat` do Discord com o teu nome. O chat local, o chat de rádio e `/me` nunca saem do jogo.
- As mensagens escritas nesse canal do Discord aparecem no jogo como uma linha global carimbada `Discord`, para todos com o recetor global ligado.
- Entrar, sair, ser expulso ou banido e mudanças de alcunha são publicadas num canal `#join-part`.
- Quando o mundo recebe um veículo novo, o canal geral é informado de qual é e em que cidade.

## Discord Rich Presence {#discord-rich-presence}
Com o Discord aberto e o Rich Presence permitido nas definições do MTA, o teu estado no Discord mostra o nome do servidor, *Surviving*, quantos jogadores estão online e há quanto tempo jogas, com um botão **Join server** para os teus amigos. Nada sobre a tua personagem ou posição é partilhado.

Ver também [Rádio](Radio), [Comandos](Commands) e [Denúncias e banimentos](Reports-and-Bans).
