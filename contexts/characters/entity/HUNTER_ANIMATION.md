# Notas da animacao do Hunter

O codigo do projeto nao tem comentarios. Estas explicacoes estavam nos arquivos e foram
guardadas aqui, cada uma ao lado da linha de codigo a que se refere.

## O andar pesado (23/12/2026)

Pedido do dono: "ele anda parece que ta marchando, tem que ser suave o caminhar dele porem pisando
fundo".

O que dava a cara de marcha:

- O quadril caia 5,6 cm num unico quadro a cada pisada: o pe da frente so passava a limitar a altura
  no instante em que pousava.
- A perna esticava (joelho a 1 grau) antes do contato, como passo de ganso.
- O calcanhar ficava erguido ate 30% do balanco e o tornozelo subia 43 cm.
- O tronco e os bracos ficavam presos em poses de 11 quadros por segundo.
- 2,65 passos por segundo, rapido demais para pernas de 1,5 m.

O que cada valor novo faz:

- `WEIGHT`: curva do peso em cada passo (0 = contato). `lowest` e `highest` dizem em que fracao do
  passo o quadril esta mais baixo e mais alto; cai mais rapido do que sobe. O filtro da altura do
  quadril atrasa a curva cerca de um decimo de passo, entao o fundo acontece depois do contato.
  `chest_delay` e o atraso do mergulho do tronco.
- `WALK.cycle` 3,2 m com `hip_drop` -0,19: a passada longa so cabe na perna com o quadril baixo. Com
  o quadril alto ela volta a quicar (era o problema dos 2,9 m antigos).
- `hunch`: curvado tambem andando; antes ele se endireitava ao sair do lugar.
- `pelvis_roll`, `chest_lag`, `chest_dip`: a bacia cede do lado da perna no ar, e o tronco compensa e
  mergulha atrasado.
- `arm_lag`, `forearm_lag`, `right_arm_share`: bracos pendurados que chegam depois da perna; o direito
  balanca menos, para nao ficar simetrico.
- `contact_pitch` .10 e `sink`: o pe assenta quase inteiro e afunda 3 cm quando recebe o peso.
- `pitch_release`, `landing_brake`, `lift_peak`: o calcanhar abaixa logo no inicio do balanco, o pe
  freia antes de pousar e passa rente ao chao.
- `RUN_STARTS_ABOVE_WALK`: ate 1,3 vez a velocidade de andar (3,9 m/s, o maximo da perseguicao
  andando na floresta) ele so anda; antes misturava um pouco da corrida.
- `RUSH_DROPS_FROM` e `RUSH_IS_DOWN_AT`: na investida (`AllFoursRush`) ele fica de quatro mesmo quando
  freia para desviar de um tronco. Com os limites da corrida comum ele levantava no meio do caminho.

O que mudou no calculo:

- `HunterFeet._slide_within_reach` mede o alcance pelo tornozelo ja erguido pelo calcanhar. Antes media
  pelo pe plano e arrastava o pe de apoio uns 15 cm por passo.
- `HunterFeet._lifted_slack`: o pe no ar tambem limita a altura do quadril, com uma folga que some
  perto do pouso. E isso que tira o tranco do contato. `LEG_MARGIN` guarda uma sobra de perna.
- `_trailing_distance`: pe de apoio muito para tras (curva) ergue o calcanhar e depois vai para a ponta,
  em vez de puxar o quadril para baixo.
- `HunterGait.turn_rate`: o pouso preve o giro do corpo ate o pe chegar ao chao.
- `HunterFootPhases.bring_body_into_step`: depois de um passo adiantado, o quadril, o tronco e os bracos
  voltam a acompanhar o pe de verdade.
- `HunterFootSlope`: em descida e subida o quadril anda mais baixo, para o pe do lado de baixo alcancar o
  chao. Na floresta ele caia ate 11 cm num quadro ao descer.
- `FALL`: velocidade maxima de queda do quadril (m/s), andando e correndo.
- `foot_in_the_air`: ao parar no meio de um passo, o pe termina de pousar em vez de saltar para o lugar.
- `HunterStutter`: as poses presas ficam so para parado; andando a pose e continua.

## Juntas (23/12/2026)

O dono viu os bracos "virados pros lados" depois do arremesso. Regra que vale para qualquer pose:
nenhuma junta depende do quadro anterior, e toda junta tem limite em `HunterJointLimits`.

- `HunterUpperBody` escreve a rotacao inteira do cotovelo. Antes escrevia so o eixo x, e o que o IK
  deixava nos outros eixos ficava para sempre.
- `HunterArmSolver` (patas da frente na corrida): o cotovelo e uma dobradica, de 5 a 135 graus, so para
  a frente. A mao cede quando o alvo fica perto demais. Entre as posicoes possiveis do cotovelo ele
  escolhe a que torce menos o ombro em relacao ao peito, e gira ate ela aos poucos (`FASTEST_SWIVEL`).
- A "asa" que saia das costas era o cotovelo dobrado a 170 graus, com o antebraco dentro do braco. Nao
  era peso de pele: o modelo nao mudou.
- `HunterFrontPaws`: o balanco da pata e feito no espaco do corpo. No mundo o ponto de partida ficava 2 m
  para tras e a mao saltava ate 99 cm num quadro. A fase propria alcanca a das patas de tras aos poucos.
- `HunterFeet._is_supporting`: um pe que ja saiu do chao so pousa no fim do ciclo. Ao frear da corrida o
  tempo de apoio cresce, e o pe "pousava" de volta no quadro seguinte, 2 m a frente.
- `HunterFoot.turn_within_reach`: o pe de apoio gira sobre a sola quando o corpo vira mais de 40 graus.
- `_step_clear_of_other_leg`, `_step_near_the_body` e `legs_crossed`: evitam pernas em X e abertas demais
  ao desviar de arvore.
- `TURN`: o corpo visivel gira no maximo 2,5 rad/s, mesmo que a IA mude de rumo na hora (com 1,8 ele andava de lado e arrastava o pe); no contato gira
  mais rapido, para a mao chegar ao alvo.
- `HunterHead`: o pescoco gira no maximo 60 graus em relacao ao peito, e o rosto nao troca de lado de
  uma vez quando o jogador passa por tras.
- `_needs_footing`: ao surgir, os pes sao plantados ja na direcao certa.

## hunter_animation.gd (antes de ser dividido)

- `signal footstep`: Animacao procedural do Hunter, separada da IA de hunter.gd, na mesma pasta.  O modelo nao tem esqueleto: sao pecas rigidas presas a pivos. Este script le a velocidade e o estado do corpo e posiciona os pivos a cada quadro. Para mudar a aparencia de um movimento, altere os valores do bloco correspondente (IDLE, WALK, RUN, ATTACK); o codigo abaixo so mistura esses valores.
- `const IDLE := {`: Parado: respiracao funda, o peso passando de uma perna para a outra e o corpo curvado, espreitando. Antes os valores eram tao pequenos que parado ele parecia uma estatua (25/10/2026).
- `"breath_rate": 1.0,`: tronco indo e voltando (rad, rad/s)
- `"hip_rate": 1.0,`: quadril subindo e descendo com a respiracao (m, rad/s)
- `"arm_sway": .05,`: bracos oscilando com a respiracao (rad)
- `"head_rate": .7,`: cabeca inclinando devagar (rad, rad/s)
- `"shift_rate": .45,`: quadril passando de um lado ao outro, pes plantados (m, rad/s)
- `"shift_roll": .04,`: ombros compensando a troca de peso (rad)
- `"hunch": .10,`: curva extra para a frente so parado (rad)
- `const TWITCH := {`: Espasmos: parado, a cabeca da trancos e tomba num angulo errado por um instante.
- `"chance": .5,`: espasmos por segundo, em media, enquanto parado
- `"pitch": .25,`: amplitude maxima (rad)
- `"hold_max": .9,`: quanto tempo a cabeca fica torta (s)
- `"speed": 30.0,`: rapidez do tranco (1/s)
- `const STUTTER := {`: Movimento travado so parado. Andando, correndo e golpeando as poses sao continuas.
- `"step": 1.0 / 11.0,`: intervalo entre poses parado (s)
- `"attack_step": 1.0 / 22.0,`: no golpe os trancos sao mais rapidos (s)
- `const SLOW := {"cycle": 1.6, "support": .64, "step_width": .29}`: Passo curto ao arrancar e ao frear, antes de chegar na caminhada plena.
- `const WALK := {`: Caminhada pesada e ameacadora (velocidade chase_speed).
- `"cycle": 3.2,`: metros percorridos por ciclo completo (dois passos)
- `"support": .57,`: fracao do ciclo com o pe no chao
- `"lean": -.03,`: inclinacao do corpo para a frente (rad, negativo = frente)
- `"pelvis_twist": .08,`: giro do quadril com a perna que avanca (rad)
- `"chest_twist": .05,`: giro dos ombros contra o quadril (rad)
- `"chest_roll": .06,`: ombros balancando de um lado ao outro (rad)
- `"sway": .09,`: peso indo para cima da perna de apoio (m)
- `"hip_drop": -.19,`: altura media do quadril (m)
- `"bob": .06,`: amplitude da subida e da queda do quadril em cada passo (m)
- `"arm_center": .05,`: posicao media do braco (rad, positivo = frente)
- `"arm_swing": .17,`: amplitude do balanco do braco (rad)
- `"elbow_bend": .14,`: dobra extra do cotovelo (rad)
- `"elbow_swing": .12,`: quanto o cotovelo fecha na frente (rad)
- `"contact_pitch": .10,`: dedos erguidos no contato do calcanhar (rad)
- `"push_pitch": .60,`: calcanhar erguido na saida pelos dedos (rad)
- `"heel_off": .5,`: fracao do apoio em que o calcanhar comeca a subir
- `"step_width": .22,`: distancia lateral do pe ao centro (m)
- `"landing": .385,`: fracao do apoio que fica a frente do quadril
- `"foot_lift": .06,`: folga dos dedos sobre o chao no balanco (m)
- `"lift_peak": 1.2,`: menor = pe sobe mais cedo no balanco
- `const RUN := {`: Corrida de perseguicao (velocidade run_speed): apoio curto e fase aerea.
- `const ATTACK := {`: Golpe: cada canal tem o valor no inicio, com o braco armado, ao atravessar e ao recuperar.
- `"cocked_lead": .18,`: duracao da aceleracao entre armar e o contato (s)
- `"strike_time": .20,`: do braco armado ate atravessar o corpo (s)
- `"recover_time": .60,`: volta a pose normal (s)
- `"arm": [0.0, -.5, 1.1, .1],`: braco direito para frente/tras (rad)
- `"elbow": [.6, 1.5, .5, .25],`: cotovelo direito (rad)
- `"spread": [.3, 1.9, -.5, .1],`: braco direito para fora/dentro (rad)
- `"off_arm": [0.0, .35, -.55, 0.0],`: braco esquerdo, de contrapeso (rad)
- `"off_elbow": [.4, .6, .9, .2],`: cotovelo esquerdo (rad)
- `"yaw": [0.0, -.6, .6, 0.0],`: giro do tronco (rad)
- `"pitch": [0.0, .12, -.28, 0.0],`: tronco para tras/frente (rad)
- `"roll": [0.0, .10, -.14, 0.0],`: ombro direito sobe/desce (rad)
- `"drop": [0.0, -.03, -.14, 0.0],`: quadril abaixa (m)
- `const OVERHEAD := {`: Descendente: prepara com o cotovelo alto, flexiona o tronco e termina abaixo do peito.
- `const BODY := {`: Medidas do corpo e reacoes comuns a todos os estados.
- `"arm_rest_spread": -.14,`: fecha os bracos, que no modelo ficam abertos (rad)
- `"arm_cross": .03,`: mao cruza para dentro na frente (rad)
- `"elbow_rest": .16,`: dobra do cotovelo parado (rad)
- `"flinch_pitch": .20,`: tronco recua ao levar dano (rad)
- `"flinch_drop": .05,`: quadril cede ao levar dano (m)
- `"acceleration_lean": .012,`: inclinacao extra ao arrancar ou frear (rad por m/s2)
- `"ankle_height": .135,`: altura do tornozelo sobre o chao (m)
- `"heel_length": .16,`: tornozelo ao calcanhar (m)
- `"ball_length": .32,`: tornozelo a planta do pe (m)
- `"head_down": .95,`: limites do pescoco (rad)
- `"hunch": .14,`: sempre um pouco curvado para a frente (rad)
- `"head_tilt": .22,`: cabeca tombada de lado, como pescoco quebrado (rad)
- `const QUAD := {`: Corrida de quatro, como um cervo (25/10/2026, pedido do usuario): embalado na corrida o tronco deita, os bracos viram patas da frente apoiadas na ponta das garras (como o cervo no casco) e as quatro patas galopam: as traseiras quase juntas, as da frente meio ciclo depois, com fase no ar. Parado, andando e no golpe ele fica em pe. A cabeca gira separada do tronco e continua erguida.
- `"pitch": 1.3,`: tronco deitado para a frente (rad)
- `"hip_drop": .30,`: quadril mais baixo, patas traseiras dobradas (m)
- `"cycle": 4.2,`: metros por ciclo do galope
- `"support": .32,`: fracao do ciclo com cada pata no chao
- `"hind_lag": .08,`: a pata traseira direita pisa este tanto do ciclo depois da esquerda
- `"front_lead": .5,`: as patas da frente pisam meio ciclo depois das traseiras
- `"front_lag": .08,`: a pata da frente direita pisa este tanto depois da esquerda
- `"wrist_height": .20,`: folga para almofada e garras com o cotovelo contornando o torax (m)
- `"hand_lift": .50,`: recolhe a pata da frente antes de estender para o proximo apoio (m)
- `"reach": .45,`: a pata da frente pousa este tanto a frente do ombro (m)
- `"paw_pitch": PI * .5,`: pata dianteira aponta para a frente, com garras curvadas para baixo
- `"spine_flex": .10,`: coluna dobrando e esticando a cada passada (rad)
- `"blend_rate": 5.0,`: rapidez para cair de quatro e levantar (1/s)
- `const WRIST_FROM_ELBOW := Vector3(.11, -.76, .09)`: Pulso em relacao ao cotovelo, no espaco do cotovelo, em repouso (direito; o esquerdo e espelhado).
- `var facing := 0.0`: Entradas que a IA atualiza antes de cada update().
- `var state := State.IDLE`: Estado calculado, para leitura.
- `var quad := 0.0`: 0 em pe, 1 de quatro (QUAD).
- `for wrist: Node3D in [`: Recupera a pose continua antes de calcular o proximo quadro.
- `var quad_target := smoothstep(.35, .8, run_blend) if attack_time < 0.0 else 0.0`: Embalado cai de quatro; para golpear (e ao frear) volta a ficar em pe.
- `quad = lerpf(`: No golpe ele se ergue de uma vez (a armada ja precisa do braco livre e do cotovelo no alto).
- `var cycle_distance := lerpf(`: A passada cresce do passo curto ate a caminhada; na corrida o apoio encurta e surge a fase aerea.
- `var step_wave := cos(gait_phase)`: +1 no contato do calcanhar esquerdo; positivo enquanto a perna esquerda apoia.
- `var lean := (`: O corpo inclina a partir dos tornozelos, mais ainda ao arrancar; o quadril gira com a perna que avanca.
- `model.rotation = Vector3(`: O quadril inicia o golpe; os ombros completam o giro acima dele.
- `var idle := 1.0 - movement_blend`: O peso cai sobre a perna de apoio a cada passo.
- `var support_height := _support_height(support_ratio)`: O quadril nunca sobe alem do alcance da perna de apoio: evita deslizamento.
- `model.position.y = maxf(`: Limite do agachamento: antes ia ate -0,45 m para alcancar um pe de apoio que ficou longe numa virada; agora o pe escorrega um pouco em direcao ao corpo (_slide_within_reach). O quadril tambem nao cai mais rapido que `FALL`.
- `var breath := sin(time * IDLE.breath_rate) * IDLE.breath * (1.0 - movement_blend)`: Ombros giram contra o quadril e balancam de um lado ao outro; o tronco recua ao levar dano.
- `for index in range(2):`: Bracos soltos e rentes ao corpo, contrarios a perna que avanca: o ombro puxa, o antebraco chega atrasado, o cotovelo fecha na frente e a mao cruza um pouco para dentro.
- `var continuous := ...` (HunterStutter): A transicao acompanha a velocidade, sem saltar entre a pose presa e a continua. Andar, correr e golpear evoluem continuamente; so o repouso preserva os trancos.
- `var point := (`: Direcao no espaco do corpo: a cabeca compensa curvas e a inclinacao da corrida.
- `arm_ik_previous.clear()`: Volta a pose de repouso, de pe e virado para facing; usado quando o Hunter reaparece.
- `return lerpf(WALK[key], RUN[key], run_blend)`: Valor da caminhada misturado com o da corrida conforme a velocidade.
- `var pose := {`: Armar, contato e recuperacao usam o mesmo relogio do combate.
- `for index in range(2, keys.size(), 2):`: Pares [tempo, valor] com transicao suave; a velocidade maxima fica no meio de cada trecho.
- `var pose := Transform3D(chest, CHEST_PIVOT - chest * CHEST_PIVOT)`: Tronco, pescoco, cabeca e ombros giram em torno da cintura; as pernas ficam com o quadril.
- `var lead := (`: Compensa a distancia percorrida enquanto o pe volta ao chao, para nao pousar atras.
- `if (`: Andando em curva, o pe de apoio ficava longe do quadril (mais de ~0,8 m a perna nao alcanca) e o quadril afundava ate 45 cm para chegar nele, como um agachamento. Com o outro pe no chao, ele ja comeca a passada com esse pe, um pouco antes da hora, como uma pessoa faria.
- `if (`: Um apoio nao pode prender a perna atras do corpo numa meia-volta. Reposiciona um pe de cada vez, levantando-o, em vez de arrastar a sola ou teleportar. So parado ou quase: andando e correndo a propria passada recoloca o pe no rumo novo, e cada reposicionamento quebrava a alternancia das pernas (46 em 40 s correndo, os "pulinhos"). E so com o outro pe no chao: com o outro no ar, os dois saiam do chao juntos (pulinho no giro).
- `var base := gait_phase / TAU + index * .5`: Pousa ja alternado com o outro pe (meio ciclo) quando isso cai no apoio; senao recomeca o apoio do zero e _realinhar() corrige aos poucos. Antes recomecava sempre do zero e as pernas podiam ficar juntas.
- `var contact_pitch := ...`: Andando o pe assenta quase inteiro, com o calcanhar um pouco antes; saida sempre pelos dedos.
- `if turn < .25:`: Ajuste pequeno pelo tornozelo; uma rotacao maior exige o passo acima.
- `if state_of_foot.swing:`: Enquanto o outro pe e reposicionado, este fica plantado (nao comeca a passada).
- `var hip: Vector3 = (`: Fora do alcance da perna com o quadril no limite (virada, freada), o pe de apoio escorrega em direcao ao corpo, como quem gira sobre a sola, em vez de o quadril afundar.
- `var prediction := body.global_position + yaw_basis * Vector3(side, BODY.ankle_height, 0)`: O pe pousa a frente do quadril e a maior parte do apoio fica atras.
- `target = (state_of_foot.from as Vector3).lerp(`: Correndo, desacelera o pe antes de pousar e acelera ao sair, sem travar a perna.
- `var lift := sin(pow(progress, _gait.value(&"lift_peak")) * PI)`: Andando o pe passa rente ao chao; correndo o tornozelo sobe cedo, dobrando o joelho. O quadrado arredonda o arco.
- `target.y += lerpf(lift, lift * lift, run_blend) * _gait(&"foot_lift") * movement_blend`: O arco arredondado devolve o pe ao apoio sem uma pancada vertical na IK.
- `if foot_pitch > 0.0:`: Rolamento do pe: gira sobre o calcanhar no contato e sobre a planta na impulsao.
- `func _realinhar(index: int, phase: float, support: float, delta: float) -> void:`: Depois de reposicionar um pe numa virada, os dois podiam ficar com a mesma fase e ele andava com as pernas juntas, aos pulos. Com o pe apoiado (parado no chao, entao nao aparece), a fase dele vai voltando aos poucos a meio ciclo da do outro pe; longe das bordas do apoio, para nao virar balanco.
- `func _foot_lead(index: int) -> float:`: Quanto a fase deste pe fica a frente da do outro: meio ciclo andando e correndo em pe (pernas alternadas); no galope as traseiras quase juntas, a esquerda QUAD.hind_lag antes da direita.
- `func _quad_arms(delta: float, speed: float, support: float, cycle_distance: float) -> void:`: Patas da frente no galope: cada mao tem apoio e balanco como um pe, meio ciclo depois das traseiras, e o braco e posto por IK de dois segmentos (ombro, cotovelo, pulso) com o cotovelo para tras, misturado a pose normal do braco conforme quad.
- `contact = (hand.from as Vector3).lerp(hand.to, smoothstep(.1, .9, progress))`: Primeiro recolhe a pata sob o peito, depois estende para o pouso. O apoio continua fixo no mundo; nao arrasta a mao aberta como um corredor humano.
- `var wrist := contact + Vector3.UP * (QUAD.wrist_height - BODY.ankle_height)`: _foot_ground ja soma a altura do tornozelo; o pulso fica wrist_height acima do chao.
- `var fold := 0.0`: O pulso articula separado do antebraco: sola para baixo no apoio, ponta recolhida ao tirar a pata do chao, antes de estender outra vez.
- `var torso: Node3D = model.get_node("Torso")`: O torax acompanha a pose do peito. A pata deve permanecer fora desse volume, e o cotovelo precisa contorna-lo, mesmo quando o alvo cruza o centro do corpo.
- `custo = (`: Entre solucoes livres, conserva o lado e a continuidade do cotovelo.
- `var inversa := peito.affine_inverse()`: Intersecao analitica do segmento com uma elipsoide envolvendo costelas e esterno, com folga para a espessura do braco. Nao muda os comprimentos dos ossos.
- `var target := model.to_local(world_target) - leg.position`: IK analitica de dois segmentos: joelho aponta para a frente, sola permanece plana.
