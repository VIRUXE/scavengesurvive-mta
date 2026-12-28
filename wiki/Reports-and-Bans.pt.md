# Denúncias e banimentos

O staff mantém o servidor jogável. Esta página trata de como os contactas, do que podem fazer-te e de como recorrer de um banimento. O que o servidor faz sozinho está em [Jogo limpo](Fair-Play).

## O staff {#the-staff}
`/admins` lista todas as contas de staff, o seu nível e quem está online neste momento. Níveis, do mais baixo ao mais alto: Game Master, Moderator, Administrator, Lead, Developer.

Um membro do staff **em serviço** usa uma skin de staff fixa, não sofre dano de jogadores, não pode disparar, dar socos nem golpes com uma arma (o que tem na mão fica lá e volta a funcionar fora de serviço) e vê uma etiqueta com nome, vida e distância sobre todos os jogadores. O céu dele fica sempre limpo e o relógio fixo nas 12:00, seja qual for o tempo e a hora do mundo. Fora de serviço joga como qualquer pessoa.

## Denunciar um jogador {#reporting-a-player}
`/report` sem nada a seguir abre um menu com quatro opções: um jogador que está online, o nome de um jogador (alguém offline), o jogador que te matou por último, ou o jogador mais próximo de ti. Escolhe uma, depois escreve o motivo (até 128 caracteres). Para saltar o menu:

| Comando | Denuncia |
|:--|:--|
| `/report <nome> [motivo]` | esse jogador, online ou não (um nome parcial chega para alguém online) |
| `/report near [motivo]` | o jogador mais próximo a menos de 100 m (staff em serviço não conta) |
| `/report killer [motivo]` | quem te matou por último |

Sem um motivo na linha de comando, uma janela pede-o. *Denúncia enviada. Obrigado.* confirma-a; o staff vê-a logo se houver algum online e na sua lista de denúncias caso contrário, juntamente com o sítio onde tu (ou o jogador denunciado) estavam. Não te podes denunciar a ti próprio.

## Comunicar um bug {#reporting-a-bug}
`/bug` abre a janela de bugs (`/bug <texto>` abre-a com a descrição já preenchida). Tem três separadores:

- **Comunicar um bug**: escolhe o tipo de bug, diz o que aconteceu, o que esperavas e como o fazer acontecer outra vez. Escreve na tua língua: cada relatório é traduzido para inglês para os programadores, e as respostas deles são traduzidas de volta para ti.
- **Os meus relatórios**: todos os relatórios que enviaste, o estado de cada um e uma conversa com o staff só sobre esse bug. Uma resposta ou uma mudança de estado mostra uma dica no ecrã (e outra vez quando voltares a entrar), nunca uma linha no chat. Responder a um relatório fechado volta a abri-lo.
- **Problemas conhecidos**: os bugs que o staff já conhece. Se um deles te acontecer, não o comuniques outra vez: vai até onde acontece e carrega em **Também me acontece**, que junta os teus dados a esse problema.

Um relatório leva mais do que as tuas palavras. O sítio onde estás, o veículo em que estás sentado ou ao lado do qual estás, o item que tens nas mãos, o teu ping, FPS e os erros de script que o teu jogo deu nos últimos minutos ficam registados, e é tirada uma captura de ecrã no momento em que escreves `/bug` (desmarca a caixa se não a quiseres anexar). É por isso que a primeira regra é comunicar um bug **onde ele acontece**.

### Escrever um bom relatório de bug {#writing-a-good-bug-report}

| | Exemplo |
|:--|:--|
| Difícil de corrigir | *carro estragado arranjem* |
| Fácil de corrigir | **O que aconteceu:** *Pus uma Bateria de Carro na Bobcat da bomba de gasolina de Dillimore e o motor continua sem pegar.* **Esperava:** *que o motor pegasse, a bateria mostra 80%.* **Passos:** *1. Abrir o capô. 2. Pôr a bateria. 3. Entrar e carregar na tecla do motor.* Enviado sentado nessa Bobcat. |

- Um bug por relatório.
- Diz o que fizeste, passo a passo.
- Fica no sítio, senta-te no veículo ou segura o item.
- Batoteiros vão para `/report`; ideias e recursos de banimentos vão para o Discord.

Podes enviar um relatório por minuto e cinco por dia.

### Estados {#statuses}

| Estado | Significado |
|:--|:--|
| **Novo** | Ainda ninguém olhou para ele. |
| **Confirmado** | O staff reproduziu-o; é um bug a sério. |
| **Precisa de mais informação** | O staff perguntou-te algo: responde em Os meus relatórios. |
| **A ser corrigido** | Um programador está a trabalhar nele. |
| **Corrigido, testa outra vez** | A correção já está no servidor. Experimenta e diz no relatório se funciona. |
| **Corrigido** | Feito. |
| **Não vai ser corrigido**, **Duplicado**, **Não é um bug** | Fechado, com o motivo na conversa. |

### O fórum do Discord {#the-discord-forum}

Um bug confirmado ganha também uma publicação no fórum `#issues` do nosso Discord (a descrição em inglês e o teu nome, nunca a tua posição nem a captura de ecrã), com a etiqueta Open, Fixed - please retest ou Fixed conforme o estado muda. As mensagens que escreves no jogo aparecem nesse tópico, e o que o staff lá responde chega-te no jogo. Uma publicação que abras tu em `#issues` também se torna um relatório, mas sem os dados que o jogo regista, por isso comunicar no jogo é melhor.

## O que o staff pode fazer {#what-the-staff-can-do}
| Ação | O que vês |
|:--|:--|
| **Mensagem** | Linhas ` >  texto` no chat: uma mensagem para ti, ou um anúncio para todos. |
| **Silenciar** | *Silenciado do chat global durante N segundos, Motivo: ...* (ou para sempre). Enquanto estás silenciado não podes enviar nenhuma linha de chat nem usar voz; tentar diz-te o tempo que falta. Os silenciamentos ficam guardados na tua conta, por isso sair não os levanta. |
| **Avisar** | *Foste avisado (n/5) por: motivo.* O quinto aviso é um banimento de 24 horas. |
| **Expulsar** | *Expulso, motivo: ...* e és desligado. Manténs a tua personagem. |
| **Congelar** | *Congelado por um admin* (ou *durante N segundos*): não te podes mexer nem agir até *Já não estás congelado.* |
| **Teletransportar** | O staff pode levar-te até eles ou ir ao local onde foi feita uma denúncia. |
| **Curar** | *Foste curado pelo staff.* |
| **Observar** | Nada: um membro do staff invisível pode estar a ver-te. Se falar no chat local ou por voz local, só tu o ouves. |
| **Tirar uma captura de ecrã** | Nada: o staff pode pedir uma imagem do que o teu jogo mostra, a partir do canal do staff no Discord. Contém só o jogo, nunca o teu ambiente de trabalho nem outras janelas, e cada pedido fica registado. |
| **Mostrar-te uma repetição** | Uma repetição da tua própria personagem num intervalo de tempo (por exemplo, para te mostrar como um carro saiu da pista): uma janela com reproduzir, pausa, velocidade, uma linha do tempo, a lista do que fizeste, o que levavas contigo, as teclas que carregaste e a janela que tinhas aberta a cada momento, na tua língua. Só te vês a ti e às tuas próprias ações, nenhum outro jogador. Entretanto, a tua personagem e o veículo onde estás ficam parados onde estão, ficam transparentes para todos e ninguém os pode ferir nem mexer neles. **Backspace** ou **Parar** termina-a quando quiseres. Depois ficas protegido durante 15 segundos para te afastares; atacar alguém ou entrar num veículo termina isso mais cedo. |
| **Banir** | *Estás banido! Motivo: ...*, depois és desligado. |

## Banimentos {#bans}
Um banimento fica registado contra o teu nome, o teu endereço e o teu computador, por um tempo definido ou para sempre. Entrar enquanto está em vigor mostra `Estás banido (desde <data> por <staff>).`, o motivo e `Desbanimento: <data>` ou `Nunca`, e desliga-te; ver [Conta e início de sessão](Account-and-Login).

- Um banimento por avisos (*Getting 5 warnings*) termina sozinho passadas 24 horas.
- Um banimento dirigido a alguém que partilhava o teu endereço ou computador pode apanhar-te por engano; a mensagem ao entrar indica a conta banida, por isso toma nota.

### Recorrer {#appealing}
Contacta um Moderator ou acima (ver `/admins`, ou o Discord da comunidade) com o nome sob o qual foste banido, a data e o motivo mostrado. O staff verifica o historial por trás do banimento antes de decidir: uma coincidência por endereço partilhado é levantada e reemitida contra a pessoa certa, um banimento temporário é explicado com a sua data de fim. O membro do staff que aplicou o banimento não decide sozinho.
