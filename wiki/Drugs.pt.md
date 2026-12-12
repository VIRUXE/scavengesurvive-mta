# Drogas

As drogas vêm dos [Comprimidos](Medical), dos [Injetores](Medical) e da Mala de médico. Cada uma dura 5 minutos. Tomar a mesma droga outra vez soma mais 5 minutos em vez de reiniciar o temporizador, por isso as doses acumulam-se. As drogas ativas aparecem a amarelo no painel de Estado de saúde (abre o inventário com `Tab`), são guardadas quando sais do jogo e continuam a contagem decrescente quando voltas, e és avisado quando uma deixa de fazer efeito. Morrer limpa-as.

![Comprimidos](images/items/20283_pills.png) ![Injetor](images/items/2711_tatoo_needle.png) ![Mala de médico](images/items/20297_doctor_bag.png)

## Tomá-las {#taking-them}
Mantém premida a tecla de interação (`F`) com o item nas mãos.

- Os **Comprimidos** demoram 1 segundo e atuam sempre em ti. O tipo aparece no nome: `Comprimidos (Antibióticos)`, `Comprimidos (Analgésico)` ou `Comprimidos (LSD)`.
- Os **Injetores** demoram 1 segundo e podem ser usados em ti ou num jogador ao teu lado. O tipo aparece no nome: `Injetor (Morfina)`, `Injetor (Adrenalina)`, `Injetor (Heroína)` ou `Injetor (Vazio)`. Depois de usado, o injetor fica nas tuas mãos, agora vazio.
- A **Mala de médico** dá a droga indicada na sua etiqueta, por exemplo `Mala de médico (2/3, Morfina)`: restam duas cargas, e cada utilização gasta uma.

Os comprimidos e injetores encontrados como saque são aleatórios; os dados pela equipa ou fabricados são de Antibióticos e Vazios.

## Efeitos {#effects}
Duas drogas ao mesmo tempo partilham uma imagem. Em cada parte dela ganha a mais forte: o Ar no desfoque e na câmara, o LSD no céu.

| Droga | Origem | Efeito |
|:--|:--|:--|
| Antibiótico | Comprimidos de Antibióticos, Mala de médico | cura uma [infeção](Infection) alimentar de imediato (os comprimidos, e uma mala de antibiótico). Os comprimidos também curam uma infeção de ferida metade das vezes. Durante os cinco minutos a oscilação da febre fica suspensa, o ecrã ganha um tom frio ténue, e de 30 em 30 segundos a droga tenta outra vez: uma infeção alimentar em metade dessas tentativas, uma infeção de ferida num quarto |
| Analgésico | Comprimidos de Analgésico, Mala de médico | os comprimidos restauram 10 de vida. Esconde o ecrã escuro da vida baixa, a imagem da fome e da sede, a oscilação da sede e a oscilação da febre. O coxear, o limite de corrida com fome e a mira a vaguear mantêm-se |
| Morfina | Injetor de Morfina, Mala de médico | restaura 0,5 de vida na maior parte dos segundos. Não podes correr. Um tom quente, um desfoque e a câmara a oscilar. Suspende a oscilação da febre |
| Adrenalina | Injetor de Adrenalina, Mala de médico | restaura um pouco de vida a cada segundo. Esconde o ecrã escuro e a imagem da fome, e corres, saltas e deixas de coxear como se estivesses bem. O mundo fica luminoso. Injetada num jogador inconsciente, acorda-o (usada em ti, ele continua inconsciente). Quando passa, cerca de 20 segundos ao contrário: sem corrida, uma oscilação, o mundo a fechar-se. Sair do jogo acaba com isso mais cedo |
| Heroína | Injetor de Heroína | a hemorragia tira metade da vida, e um golpe tem metade da probabilidade de te deixar inconsciente. Não podes correr, e custa cerca de 12 de vida nos cinco minutos. O nevoeiro fecha-se perto e a imagem rasga-se em faixas lentas e largas |
| LSD | Comprimidos de LSD | a fome e a sede descem a metade da velocidade, e o dano de estar esfomeado ou sedento também. A oscilação da febre fica suspensa. O céu e a cor do mundo pulsam, e enquanto apontas a mira vagueia. Um analgésico deixa esse vaguear no sítio |
| Ar | Injetor vazio | custa 1 de vida em metade dos segundos, e pode matar-te. A câmara dá um solavanco, a imagem parte-se em blocos, e o mundo fica granuloso e frio. Um corpo que ele deixe diz que injetaram ar |

Quando o último efeito de LSD ou Heroína passa, o céu volta à hora e ao tempo do servidor.

Um injetor vazio injeta ar. Confirma o nome antes de usares um noutra pessoa.
