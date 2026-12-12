# Anime Wave Heroes 3D · Plano de melhorias

O objetivo é deixar claro o que o jogador pode fazer, quanto custa e quando a escolha passa a valer. No celular, o jogador deve conseguir começar uma partida, evoluir e voltar ao combate sem que um toque acione duas funções.

## 1. O que mudou nesta versão

| Prioridade | Problema observado | Mudança | Critério de aceitação |
| --- | --- | --- | --- |
| P0 | O selo da hospedagem cobria o rodapé | A página mede o iframe e reserva uma faixa fora do jogo. O canvas respeita também os recortes do aparelho. | O selo recolhido fica fora da área de toque em retrato e paisagem. Se ele desaparecer, o jogo recupera o espaço. |
| P0 | O joystick ou a pausa podiam disparar o ataque | A interface recebe os eventos antes do ataque de mouse. A pausa limpa gestos e exige confirmação para sair. | Arrastar o joystick permite mover e atacar com dedos independentes. Voltar à partida não mantém ataques presos. |
| P0 | Ficava difícil comparar o que cada carta fazia | Uma única interface atende à subida de nível e ao intervalo entre ondas. Cada carta exibe ícone, tipo, efeito e ganho. A aplicação exige uma segunda ação. | Trocar a prévia mantém o estado da partida. Confirmar consome uma escolha. Níveis pendentes continuam disponíveis. |
| P0 | Era fácil gastar moedas sem perceber | Trajes, auras e impactos ficam em abas. A confirmação da loja exibe o preço e o saldo restante. Cura e novo sorteio usam apenas o saldo da partida. | Cancelar mantém o saldo, o item e a seleção. O sorteio pago mostra pelo menos uma opção diferente ou fica indisponível. |
| P1 | Só parte do elenco aparecia no celular | Cinco retratos sempre disponíveis, requisitos de desbloqueio, atributos e lista de habilidades com ícones distintos. | Um herói bloqueado pode ser examinado. Só os liberados podem iniciar a partida. A lista pode rolar sem deslocar o rodapé. |
| P1 | Faltava contexto antes da batalha | O menu mostra progresso e herói. A dificuldade detalha os multiplicadores e a preparação separa a escolha da arena do início. | O jogador consegue conferir a arena, os poderes iniciais e a dificuldade antes de entrar. |
| P1 | O cenário e os projéteis faziam trabalho repetido | O modo leve agrupa decoração por setores, reduz partículas e luzes. O combate reutiliza listas de colisão e evita redesenhos desnecessários. | A simulação de horda progride. A geometria de colisão e os itens continuam acessíveis. O ganho em FPS precisa ser medido em hardware real. |

## 2. Novas opções de jogo

- **Passo do Vento** entra nos sorteios desde o início. Cada nível diminui a recarga da esquiva em 0,07 s. No nível 5 ela cai de 1,15 s para 0,80 s.
- **Eco Glacial** entra nos sorteios após alcançar a onda 3. No começo da esquiva, um pulso fere inimigos próximos e os atordoa por até 0,35 s. Os níveis aumentam o dano e o alcance. Um perfil que já chegou à onda 3 recebe acesso automaticamente.
- **Meus poderes** permite conferir níveis e recargas entre ondas antes de escolher uma carta. Selecionar outra carta substitui a prévia. No teclado, use 1, 2 ou 3 e confirme a escolha. No controle, use o direcional e A.
- **Visuais** permite conferir a aparência em repouso, na corrida e no ataque. Comprar um traje não desbloqueia o personagem. Há um aviso específico antes de pagar por um traje de herói bloqueado.

## 3. Como validar uma publicação

1. Abra o jogo no domínio usado para jogar habitualmente. Confira o saldo e os heróis disponíveis. O progresso web é local ao navegador e ao domínio.
2. Entre em **Jogar**, examine um herói bloqueado, volte a um disponível e gire a tela. Toque no centro e nas extremidades do botão **Continuar**. Confira se o menu de dificuldade abre uma única vez.
3. Em **Visuais**, selecione um item que caiba no saldo. Confira o preço, cancele e compare as moedas. Repita com saldo insuficiente. A compra só pode ser confirmada com saldo suficiente.
4. Troque de dificuldade e arena. Na batalha, mova com um dedo, ataque com o outro, pause e retome. Alterne de aplicativo e verifique se a partida pausa.
5. Ao subir de nível, compare três cartas e confirme uma. Entre ondas, abra **Meus poderes**, volte e teste uma cura ou um sorteio. Confira que uma prévia não gasta moedas.
6. Para atualizar a hospedagem, publique todos os arquivos de `build/web` juntos. Se for preciso reverter a versão, reverta o commit do jogo e publique de novo. Preserve os dados locais dos jogadores.

## 4. Próximos ciclos sugeridos

Estas são metas para avaliação posterior. Elas não representam medições já obtidas.

| Ordem | Trabalho | Como decidir se está pronto |
| --- | --- | --- |
| 1 · Desempenho real | Repetir três partidas de 60 s nas ondas 1, 5 e 10, na mesma arena, em um Android de entrada, um intermediário e um iPhone. Comparar a versão anterior com esta usando a mesma qualidade. | Registrar tempo de carregamento, média de quadros por segundo e tempo de quadro no percentil 95. Meta inicial de 30 FPS no modo leve. Investigar quadros acima de 50 ms antes de ampliar a horda. |
| 2 · Facilidade de uso | Observar cinco jogadores sem instruções. Pedir para iniciar uma partida, trocar a prévia de uma carta e cancelar uma compra. | Pelo menos quatro completam cada tarefa sem ajuda. A meta é zero gastos involuntários. Revisar primeiro a etapa com mais erros. |
| 3 · Equilíbrio | Comparar os cinco heróis com e sem os dois novos poderes, usando as mesmas ondas e dificuldade. | Verificar frequência de uso da esquiva, dano recebido e tempo para vencer o chefe. Ajustar a recarga e o alcance se uma combinação dominar as demais. |
| 4 · Acessibilidade | Oferecer controle de tamanho e posição dos botões, modo canhoto e opção para reduzir efeitos visuais. | A configuração deve sobreviver ao recarregamento e à rotação, com ação para restaurar o padrão e sem áreas de toque sobrepostas. |
| 5 · Conteúdo | Prototipar uma arena de treino com reinício rápido e um desafio semanal baseado nas ondas existentes. | O treino deve permitir experimentar os poderes sem gastar moedas ou alterar o recorde. Liberar novos desafios após aprovar desempenho e equilíbrio. |

## 5. Manutenção e limites

- **Testes automatizados** ficam em `tools/dev/check_scripts.gd`, `check_menus.gd` e `check_combat.gd`. Os comandos estão no README. Use um perfil temporário.
- **Layout web** fica em `tools/web-shell.html`. A reserva de espaço atende ao selo recolhido e mantém a página utilizável se o provedor ampliar temporariamente o painel. Se a hospedagem mudar o iframe, revise os seletores e teste novamente.
- **Progresso** continua no arquivo original. A validação de compatibilidade usa um perfil de teste com o formato anterior. Jogar em outro domínio ou limpar os dados do navegador pode criar um perfil novo.
- **Desempenho** foi trabalhado no código e verificado em simulação. Um navegador de computador com toque emulado não reproduz a GPU, a bateria ou o aquecimento de um celular.
