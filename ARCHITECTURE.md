# Arquitetura

O codigo e organizado por **contexto**: cada assunto do jogo mora na sua pasta, com cenas, scripts e
efeitos juntos. Nao existe pasta global de scripts ou de cenas.

O codigo nao tem comentarios. Quem explica e o nome do arquivo, da funcao e da variavel. Este
documento explica o resto: onde cada coisa mora e por que.

## Mapa

```
app/            monta os contextos em cenas jogaveis
  forest_walk/    CENA PRINCIPAL: floresta de noite com fogueira, jogador com as armas guardadas e lanterna (F),
                  o Hunter cacando e, no fim da trilha, uma rua com postes de luz amarela
    opening/        cena sem controle do jogador: no fim da tarde o carro velho ferve e para no
                    acostamento; o motorista desce, olha a fumaca e vira noite (opening_drive orquestra)
      components/     opening_route (caminho ate o acostamento), opening_autopilot (dirige),
                      engine_trouble (fumaca, motor fraco e parada), opening_curtain (escurecer e avisos), opening_sounds
      sounds/         sons sinteticos feitos por tools/opening/build_car_sounds.py

contexts/
  scenery/
    sunlit_forest/  floresta de dia (250 x 350 m) com sol baixo entre as arvores e uma trilha
      sunlit_forest.gd        orquestra: chao, arvores, mato e limite do mapa
      sunlit_atmosphere.tscn  de dia: sol, ceu, nevoa, cores e vinheta
      dusk_atmosphere.tscn    fim de tarde: a luz da abertura do forest_walk
      moonlit_atmosphere.tscn de noite: lua, estrelas e nevoa azulada
      pitch_dark_atmosphere.tscn breu total, so a lanterna ilumina (a que o forest_walk usa,
                              com night_foliage: folhas mais cinzas e brilhantes)
      components/ground/      sunlit_trail (curva da trilha), forest_terrain (morros e clareira),
                              sunlit_terrain (soma a trilha, a rua e a borda), forest_road (aplaina o
                              chao da rua e tira as plantas de cima dela), road_shoulder (acostamento livre
                              antes da trilha, onde o carro para), forest_floor (malha e
                              colisao, um ponto por metro), sunlit_ground (material do chao)
      components/planting/    plant_catalog (o que plantar, quanto e ate onde se ve), plant_kind,
                              plant_scatter e forest_scatter (onde), sun_gaps (tira a arvore que taparia o sol da
                              trilha), plant_library e plant_materials (malhas e materiais),
                              tree_planter e planted_tree (3 niveis de detalhe por arvore; a sombra
                              usa a malha leve), undergrowth_planter (mato em celulas de 7 m), plant_cover
                              (diz se um ponto fica escondido no mato),
                              plant_streamer (so monta as arvores e celulas perto do jogador: cada uma ocupa
                              no minimo 64 KB na placa de video, entao milhares delas pesam muito),
                              road_blocks (arvore e troncos caidos que fecham as pontas da rua)
      models/, textures/      plantas escaneadas do Poly Haven (CC0), reduzidas pelos scripts de
                              tools/sunlit_forest/
    campfire/       fogueira pequena e realista, numa clareira ao lado da trilha da sunlit_forest
      campfire.gd     orquestra: pedras, bancos de tronco, chao queimado e luz que tremula
      components/     campfire_flames (folhas de fogo simulado, sempre viradas para a camera),
                      campfire_wood (lenha e brasas), campfire_particles (fagulhas e fumaca),
                      campfire_models, burned_ground_texture, fire_flicker (forca e
                      balanco da luz)
      materials/      campfire_flame.gdshader, burning_wood.gdshader (madeira queimada e brasa)
      textures/       fogo e fumaca da Unity Labs Paris, pedras e lenha do Poly Haven (tudo CC0)
                      a sombra do fogo so usa a camada 2 (troncos simples), para custar pouco
    street/         rua de asfalto gasto onde a trilha termina. Recebe da cena a curva e as alturas
      street.gd       orquestra: asfalto, postes de luz e rede eletrica; light_the_way poe postes na
                      trilha para guiar o jogador ate a rua
      components/     road_surface (malha e colisao do asfalto), street_lamp (poste; fica no grupo
                      postes e falha quando a entidade chama sentir_presenca), lamp_flicker (a
                      conta da falha), power_line (postes de madeira e fios), street_props
      models/, textures/  Poly Haven (CC0), reduzidos por tools/street/build_street.py
    water/          agua com ondas e respingos, onde o jogador nada (sem uso na cena atual)
      pool_water_volume.gd  o volume de agua (basin diz o tamanho); water_splash e water_textures
  characters/      quem anda pelo mapa
    player/         corpo do jogador: movimento, pulo, correr, agachar, deslizar
      components/     mouse_look, head_lean, player_captive (o jogador segurado, voando, caido e
                      levantando, sem controle)
      arms/           os bracos em primeira pessoa (player_arms). Cada fonte de pose (hand_pose_source) diz
                      onde fica a palma e como dobram os dedos; a ultima registrada vence
        core/           a pose pedida (hand_pose, finger_pose) e a conta que dobra braco e dedos
        weapon/         segue as maos que a arma publica no held_item_anchor
        captive/        agarra o braco do Hunter, protege a queda e apoia a palma no chao real
    (transport/vehicles/parked_car: Gol parado, so o modelo, colisao e farois)
    companion/      Leo e Bia: bonecos arredondados com nome, ainda parados e sem cena que os use
    entity/         Vulto e Hunter do Orion (observa, vem andando, ataca, aguenta tiros e some).
                    A floresta usa so o Hunter
      entity.tscn     cena independente da entidade. chase_speed diz se ela anda (floresta) ou corre;
                      rush_chance e rush_speed fazem o Hunter vir de quatro em parte das cacadas;
                      starts_as_hunter escolhe o Hunter
      entity.gd       orquestra cerebro, corpo, contato, medo, audio 3D e reacao a tiros
      materials/      entity_spectral.gdshader (refracao borrada + glitch)
      components/     separados por assunto
        behavior/       entity_state, entity_brain, entity_relocator, entity_health (vida: Vulto 200, Hunter
                        280; o dano vem da arma), entity_dread (o medo que ele causa,
                        publicado em PlayerRig.fear), weapon_search_truce (a arma caiu: ele some por ate
                        45 s para o jogador procurar; achou, volta em 5 s), all_fours_rush (quando ele
                        vem correndo de quatro: por ate 6 s, e nunca duas cacadas seguidas andando)
        contact/        o que acontece quando o Hunter toca no jogador. Cada contato e uma animacao:
                        entity_contact e a base (os canais do corpo dele), hunter_grab pega pelo
                        pescoco, ergue e arremessa, e entity_contact_runner escolhe. Contato novo:
                        uma classe nova na lista _kinds. hunter_throw_style guarda cada jeito de
                        jogar como um conjunto de valores (o jeito decide a queda e a levantada),
                        hunter_grab_moves e hunter_grab_body leem esses valores no tempo e
                        hunter_throw_path procura um lado livre
        visual/         entity_body seleciona vulto.glb ou models/hunter/hunter.glb com hunter_animation.gd, que
                        orquestra as partes em visual/hunter/ (passada, pes, bracos, cabeca,
                        golpe). O porque de cada valor esta em HUNTER_ANIMATION.md.
                        hunter_hide liga a pele (uma malha so, com esqueleto) aos pivos da animacao;
                        hunter_grip leva a mao direita ao pescoco do jogador (hunter_hinge_arm dobra
                        o braco), hunter_fingers cria ossos para fechar os dedos e
                        hunter_grip_light clareia a mao perto da camera
                        entity_skin (pele escura e rugosa), entity_eye_glow (olhos vermelhos que
                        aparecem de longe), entity_gaze (a cabeca do Vulto segue o jogador)
        effects/        entity_audio (rosnado, pisadas e o susto da aparicao, so gravacoes). Os sons de
                        passos, queda, floresta e fogueira (CC0, OpenGameArt) sao refeitos por
                        tools/sounds/build_game_sounds.py; a queda (folhagem no mato, pancada seca
                        no asfalto) e montada por tools/sounds/build_body_fall.py. O chao no grupo chao_duro soa como asfalto
  interface/bodycam/  filtro de bodycam (olho-de-peixe, granulado, vinheta, aberracao, reusa o
                    shared/camera/camcorder_look), HUD so com o que a camera mostra (REC, tempo,
                    data, bateria)
  interface/phone_camera/ filtro de filmagem de celular a noite: borra ao virar, lava o escuro
                    para preto, tira a cor das sombras e estoura o branco de perto
  interface/live_chat/ chat ao vivo pequeno no canto: as falas ficam em data/chat_lines.json;
                    live_audience decide quanta gente assiste (coisa bizarra traz gente, ficar
                    parado ou andando a toa faz o publico ir embora); chat_triggers transforma o
                    que acontece no jogo em eventos do chat
  equipment/       o que o jogador carrega
    (a lanterna gasta bateria so quando a cena liga uses_battery; ver flashlight_battery)
    weapons/        as quatro armas que o jogador carrega (1911, Boito Pump, carabina .22, rifle de caca)
      gun.gd          orquestra: le o teclado, junta a pose final e decide tiro, recarga e conferencia
      components/     separados por assunto
        arsenal/        stats e catalogo das armas, municao, troca de arma (1-4, roda, Q), teclas
        pose/           wall_avoid, cover_peek, aim, sway, recoil, sprint, holster (coldre/costas),
                        sight (mira pelas miras da arma), pose_builder, fear_tremble (treme com
                        PlayerRig.fear, tambem ao mirar, e o tiro
                        segue a mira tremida; na luneta treme a camera), captive_drop (a arma abaixa quando ele agarra)
        hands/          onde cada mao pega em cada arma (nos Pega* das cenas) e o que ela faz ao
                        recarregar, conferir e bombear; publica no held_item_anchor
        firing/         gatilho (semi e automatico), dispersao, dano por distancia, tiro (raio),
                        clarao, rastro, estojo ejetado, sons, e gun_firing (o disparo: quando pode atirar,
                        gatilho seco, interromper recarga ou conferencia para atirar)
        discard/        o que cai no chao, pente ou estojo: falling_prop acha o chao e deita o objeto,
                        tumbling_body faz a conta da queda e da quicada, discard_pile limita quantos
        reload/         recarga de pente: o velho e jogado fora e cai (magazine_thrower, no maximo
                        cinco no chao), a mao busca o novo fora da tela (magazine_path) e encaixa.
                        magazine_handling guarda os tempos de cada arma. A Boito busca cada cartucho
                        fora da tela. Com medo (reload_fumble) demora mais e erra o encaixe, sem gastar
                        municao. Interrompida depois de jogar o pente: para atirar, encaixa correndo;
                        ao guardar ou ser agarrado, o novo cai e a municao continua a mesma
        check/          conferencia da municao (V segurado: pente na mao, tubo ou acao; R com a arma
                        cheia: camara), furos do pente
        drop/           a arma que cai no chao quando o jogador e arremessado (dropped_weapon) e a
                        tecla E para pegar de volta (gun_drop). Sem luz nem aviso, de proposito: o
                        jogador tem que cacar a arma no escuro. Um brilho fraco nela
                        (effects/dropped_weapon_glow) so aparece a menos de 4,7 m: azulado no
                        escuro e quente dentro da lanterna, onde o cinza da arma sumia no meio
                        das folhas claras. Ela para perto dele e fora das plantas altas
                        (drop_landing pergunta ao grupo plant_cover)
        action/         pecas que se mexem: corredica e cao da 1911, telha da Boito, ferrolho da .22
                        e do rifle (recuam no tiro e na conferencia e ejetam o estojo)
        scope/          a lente da luneta do rifle (so abre depois que a arma chega ao olho)
      models/         cenas das armas e cartuchos (malhas OBJ, materiais, sons). Os nomes dos nos
                      ficam em portugues porque o codigo os acha pelo nome (ex.: Visual/Corpo)
                      gun_hand_inertia: a mao fica para tras quando o corpo vira, passa do ponto e
                      assenta (hand_inertia no Gun). Sem mirar, a bala sai para onde o cano aponta
                      Sons: tiros reais da The Free Firearm Sound Library (Still North Media) e recargas
                      do OpenGameArt, tudo CC0. Cada arma tem 3 tomadas do tiro, sorteadas. Para refazer:
                      tools/weapons/blender/build_weapon_sounds.py
      ui/             shader da mira da luneta
      effects/        impact (furo de bala, um Decal) e tracer (rastro)
    flashlight/     a lanterna (tecla F), independente: apagar o no Flashlight da cena tira ela do jogo
      flashlight.gd   orquestra: sobe de baixo como o saque da pistola, fica na mao esquerda; ao mirar vai
                      para baixo do cano; na luneta vai para o centro da mira; some com o jogador no carro
      components/     flashlight_pose (onde fica em cada situacao), flashlight_sway (balanco ao andar e
                      correr), flashlight_beam_texture (feixe amarelado com bola branca no centro),
                      led_beam_texture (circulo branco de borda dura), cheap_beam_texture (facho
                      azulado e irregular de lanterna barata, o que a floresta usa) e chest_mount (lanterna presa no
                      peito: mount = CHEST, sem modelo na mao), chest_glow (a luz da lanterna
                      do peito que bate na arma: lente com sombra, rebote do chao e preenchimento), beam_spill (luz fraca e larga em volta do circulo), flashlight_flicker (pisca mais quanto
                      mais perto a entidade) e beam_glare_guard (baixa a luz quando a superficie esta colada). O
                      feixe no ar vem da nevoa volumetrica da pitch_dark_atmosphere
      models/         flashlight_visual (corpo, cabeca e lente)
  interface/       telas por cima do jogo
    pause_menu/     menu de pausa (tecla Esc) e configuracoes salvas em user://settings.cfg
      pause_menu.tscn cena independente do menu de pausa; has_entity_options = false esconde
                      a aba Mundo (na floresta nao ha entidade)
      pause_menu.gd   orquestra abertura no Esc, pausa do SceneTree, abas e salvamento
      materials/      pause_backdrop.gdshader (gradiente escuro e desfoque sutil sobre a cena pausada)
      components/     game_language e game_language_texts (idioma: Portugues ou Ingles, aba Geral),
                      pause_menu_view, pause_settings_page, pause_settings_row, pause_menu_style,
                      window_mode_settings, entity_toggle, pause_settings_store
  transport/       o que o jogador dirige
    vehicles/       carro (corpo rigido com suspensao, tracao dianteira)
      car.gd          orquestra: forcas das rodas, entrar/sair, desvirar
      components/     separados por assunto
        driving/        input, engine (motor e cambio de 5 marchas, AUTO ou MANUAL), steering (volante),
                        tires (atrito do pneu), wheel_command, upright (desvirar com R ou A/D),
                        seat (entrar/sair)
        suspension/     suspension (raios e molas das 4 rodas), wheel_ground (o que cada roda ve)
        visual/         wheels (rodas na altura da mola), tire_fx (junta fumaca e marcas), skid_marks
                        (marcas de pneu no chao), camera
        smoke/          tire_slip_smoke (quanta fumaca cada situacao faz), smoke_puff_texture (nuvem
                        procedural), smoke_emitters, car_smoke (pneus e escapamento, com vento)
        lighting/       car_lights (tecla L), headlights (dois SpotLight3D, baixo e alto), taillights
                        (lanternas e luz de freio), beam_mode, light_meshes
        telemetry/      telemetry, telemetry_context, telemetry_frame, body_contact
                        (eventos e anomalias)
      old_car/        carro velho da abertura (OldCar estende Car), dirigido por dentro
        components/cabin/   volante, alavanca, freio de mao, pedais, relogios, bracos do motorista e camera
        components/exit/    saida animada: abre a porta, levanta e, na abertura, olha a fumaca do capo
        components/visual/  porta, capo, farois, lanternas, fumaca do motor e sombra simplificada
        models/             feito do zero no Blender pelos scripts de tools/old_car/
      ui/             speedometer (HUD), speed_readout (velocidade), gear_badge (caixa da marcha), rpm_bar (barra de rpm), italic_font

shared/         usado por mais de um contexto
  physics/ray_util.gd   distancia de um raio ate o primeiro obstaculo
  physics/box_edges.gd  cantos e arestas de uma caixa (usado pela telemetria)
  player/player_rig.gd  o que os outros contextos podem saber do jogador (corpo, camera, colisao, se
                        corre, inclinacao da cabeca, lentidao do mouse, medo); o player preenche, quem usa le
  player/player_captivity.gd  quem prende o jogador avisa por aqui (segurar, jogar, soltar); o player
                        obedece e a arma escuta o arremesso. Fica em PlayerRig.captivity
  held_item/held_item_anchor.gd  o item na mao (mira, luneta, boca do cano), e as duas maos (held_hand); a arma publica, a lanterna le
  telemetry/            console_wrap quebra evento longo em linhas curtas (um campo por linha) no output
                        do Godot; grava o que o carro e o jogador fazem (F3 mostra, F2 salva relatorio)
                        e imprime os eventos ao vivo na saida do Godot

tests/          testes que rodam sem abrir o jogo, nos mesmos grupos de contexts/
  run_tests.gd        roda todos os testes rapidos
  run_scenarios.gd    roda so os cenarios (pastas scenarios/), com --fixed-fps 60
  support/            base dos testes (TestCase) e small_game.tscn (jogador, arma, carro, lanterna,
                      entidade e menu num chao plano, para testar um contexto com os outros)
  shared/             testes do codigo de shared/
  scenery/            campfire, street, sunlit_forest, water
  characters/         entity (scenarios/ confere que ela alcanca o jogador na floresta real), player
  equipment/          flashlight, weapons
  interface/          pause_menu
  transport/          vehicles; scenarios/ dirige o carro nas rampas e confere a telemetria;
                      track/ e a pista plana com rampas que so os cenarios usam
  flashlight/         pose, balanco, feixe e remocao da lanterna
  entity/             cerebro da entidade, reposicionamento, reacao a tiros e golpe do Hunter
  pause_menu/         abertura no Esc, abas de configuracoes, modo de janela e salvamento
  shared/             testes do ray_util, do TelemetryLog, do PlayerRig e do HeldItemAnchor
  player/             testes da telemetria do jogador
  weapons/            municao, dano, gatilho, conferencia, troca e as quatro armas atirando

tools/           ferramentas fora do jogo, uma pasta por assunto (tem .gdignore: o Godot nao enxerga)
  sunlit_forest/    scripts do Blender que reduzem as plantas do Poly Haven e geram models/ e textures/
  campfire/         script do Blender que prepara os modelos e texturas da fogueira
  hunter/           esculpe o Hunter no Blender: distance_field (volumes que se fundem), hunter_shape
                    (corpo), hunter_skull (cranio e chifres), hunter_details (raizes e pelo) e
                    build_hunter (junta tudo, pesos do esqueleto e exporta)
  street/           script do Blender que prepara os postes e o asfalto da rua
  player_arms/      esculpe as maos e as mangas do jogador no Blender (build_player_arms)
  car/              gol_gti.blend e build_gol_gti.py, que monta o carro e exporta o gol_gti.glb
  weapons/
    blends/           <arma>.blend: as quatro armas, peca por peca, com os mesmos nomes dos nos
                      do Godot e um esqueleto com uma animacao (Action) para cada coisa que a arma faz
    animations/       <arma>_animations.json: as animacoes gravadas do jogo, quadro a quadro
    blender/          scripts que rodam dentro do Blender (montar os .blend, exportar as malhas)
    godot/            script que roda no Godot (gravar as animacoes)
```

## Armas no Blender

As armas existem nos dois lugares: as cenas `.tscn` (o jogo usa) e os `.blend` (para editar). O
caminho de ida e volta:

1. `build_weapon_blends.py` le as cenas das armas e monta um `.blend` por arma: importa cada malha
   OBJ, recria os cartuchos e o clarao, copia os materiais e guarda em cada objeto o caminho do no
   no Godot (`godot_path`) e o arquivo da malha (`godot_mesh`). Se existir
   `animations/<arma>_animations.json`, cria o objeto `Esqueleto`: um osso para cada peca que se mexe
   (a peca fica presa no osso) e uma Action separada para cada animacao: `tiro`, `recarga` (falta
   uma bala), `recarga_vazia`, `conferir_camara`, `conferir_pente`, `guardar` e `sacar`. Para ver
   uma, selecione o `Esqueleto`, abra o Action Editor e escolha a Action. Peca que some (cartucho na
   camara, arma guardada) tem a escala do osso zerada naquele quadro.
2. `record_weapon_animations.gd` roda o jogo sem janela, faz cada arma atirar, recarregar e conferir
   e grava a pose de cada peca quadro a quadro nesse `.json`. A animacao no Blender e a mesma do
   jogo, porque vem do proprio codigo.
3. Depois de editar uma peca no Blender, `export_weapon_meshes.py` grava a malha de volta no OBJ que
   a cena usa (so a malha; posicao e animacao continuam no Godot).
4. `refine_weapon_meshes.py` arredonda as pecas que vieram em bloco: chanfra as quinas do metal (e
   pinta na cor do vertice onde o aco aparece gasto), esculpe as coronhas e grava os OBJ e o
   `.blend`. Peca ja refinada e pulada, entao rodar de novo nao estraga.
5. `build_weapon_textures.py` gera as texturas de madeira e metal de `models/materials/textures/`.
   As malhas nao tem UV: os shaders de `models/materials/` projetam a textura pela posicao na peca.

```powershell
$blender = "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
godot_console --headless --path . --fixed-fps 30 --script res://tools/weapons/godot/record_weapon_animations.gd
& $blender -b --factory-startup --python tools/weapons/blender/build_weapon_blends.py -- .
& $blender -b tools/weapons/blends/pistol_1911.blend --python tools/weapons/blender/export_weapon_meshes.py -- .
& $blender -b tools/weapons/blends/pistol_1911.blend --python tools/weapons/blender/refine_weapon_meshes.py -- .
& $blender -b --factory-startup --python tools/weapons/blender/build_weapon_textures.py -- .
```

As animacoes no Blender sao para ver e estudar. Quem anima no jogo e o codigo de
`contexts/equipment/weapons/components/action/`, `reload/` e `check/`: mudar a animacao no Blender nao muda o
jogo.

## Regras

- **A dependencia so desce:** `app` conhece `contexts`, `contexts` conhecem `shared`, e `shared`
  nao conhece ninguem.
- **Um contexto nao mexe nos detalhes de outro.** As ligacoes que existem hoje:
  - `weapons` chama `take_hit(hit, dir, damage)` em quem tiver esse metodo. Hoje so a `entity` tem.
  - `weapons` e `vehicles` falam com o jogador so pelo `PlayerRig` (`shared/player/`): inclinar a
    cabeca no cover, ler `is_sprinting`, deixar o mouse mais lento, entrar e sair do carro. Nenhum
    dos dois conhece `HeadLean`, `MouseLook` ou os nos do jogador.
  - `entity` prende e joga o jogador pelo `PlayerRig.captivity`; `player` move o corpo e a camera e
    `weapons` derruba a arma quando ouve `thrown`. Nenhum dos tres conhece o outro.
  - `weapons` publica o item na mao no `HeldItemAnchor` e `flashlight` le de la. Sem arma, a
    lanterna fica na mao; sem lanterna, a arma nem percebe.
  - `vehicles`, `player` e `weapons` mandam eventos e amostras para `Telemetry.record` e
    `Telemetry.sample` (em `shared/telemetry/`). Sem o no `Telemetry` na cena, nada acontece.
- **Tirar uma coisa nao quebra o resto.** Cada contexto se acha pelos outros por grupo ou por um
  objeto de `shared/`, nunca por caminho de no (`get_node("../..")`) nem por classe de outro
  contexto. Os testes de `tests/equipment/flashlight/test_flashlight_removal.gd` apagam o carro, a arma e a
  lanterna do `small_game.tscn` um de cada vez e conferem que o jogo continua.
- **Orquestrador e componente.** O `.gd` principal (`gun.gd`, `car.gd`) decide a ordem e chama cada
  parte. Cada componente faz uma coisa so e **nao le o estado do dono**: recebe tudo por argumento
  tipado em `update(...)`.
- **Um arquivo nao passa de 300 linhas** (`max-file-lines` do `gdlintrc`). Passou: dividir em componente novo; so o dono muda o limite.
- **Tudo tipado.** Os avisos `untyped_declaration` e `unsafe_property_access` do Godot sao erro.
  Eventos de input sao convertidos antes de ler propriedades (`event as InputEventKey`).

## Como o carro funciona (o maior contexto)

O carro e um `RigidBody3D` de 1000 kg: o motor de fisica (Jolt) move e gira o corpo nos 3 eixos.
O `car.gd` so calcula forcas. A caixa de colisao e a carroceria e fica 0.3 m acima do chao; quem
segura o carro sao 4 molas, uma por roda. Por isso ele tomba de verdade quando o centro de massa
passa da borda de uma rampa, inclina nas curvas e mergulha na freada.

Todo frame de fisica, o `car.gd` segue estes passos, cada um numa funcao com nome:

1. le o teclado (W/S, A/D, espaco, R, Shift/Ctrl/M do cambio) e suaviza o volante (`CarSteering`);
2. o `CarSuspension` lanca um raio para baixo em cada roda e mede quanto a mola encolheu;
3. o `CarEngine` escolhe a marcha e calcula a forca do motor pela rotacao (torque x relacao);
4. para cada roda no chao (`_apply_wheel_force`): forca da mola para cima (com batente no fim do
   curso e barra estabilizadora) e forca do pneu (`CarTires`): motor so nas rodas da frente,
   freio, deslize lateral e o limite do atrito (circulo de atrito). Freio de mao trava as de tras;
5. arrasto do ar (`_apply_air_drag`); o amortecimento padrao do Godot fica desligado no
   `car.tscn` (`linear_damp_mode`), senao ele freia o carro como um paraquedas;
6. capotado: R desvira no proximo `_integrate_forces`, A/D balancam o carro (`_rock_when_flipped`);
7. coloca cada roda desenhada na altura da mola e manda os numeros para a fumaca dos pneus e a
   telemetria.

Os numeros do carro ficam como `@export` em `car.gd` (freio, volante, arrasto), no no `Engine`
(torque, rotacoes, marchas; hoje perto de um Gol GTI 16v: 0-100 em ~7 s, ~200 km/h), no no `Suspension`
(molas) e no no `Tires` (atrito). O centro de massa (baixo e mais para a frente, como o motor do
Gol) fica no `car.tscn`.

Fora da fisica, a cada frame: `CarCamera` segue o carro e o `Speedometer` mostra os dados.

## Qualidade automatica

- `gdformat .` e `gdlint .` (regras em `gdlintrc`).
- Godot carregando o projeto: `godot_console.exe --headless --path . --quit-after 60`.
- Testes: `godot_console.exe --headless --path . --script res://tests/run_tests.gd`.
- Cenarios do carro: `godot_console.exe --headless --path . --fixed-fps 60 --script res://tests/run_scenarios.gd`.
  - So alguns: `... run_scenarios.gd -- --cenario ramp5` (roda os testes cujo nome contem `ramp5`).
  - Com detalhe: acrescente `--telemetria-detalhada` (0.5 s antes e depois de cada anomalia).
  - Os cenarios de `test_car_ramp_telemetry.gd` falham se aparecer SOLAVANCO, PERDEU O CHAO
    RAPIDO ou FREOU DE REPENTE sem predio ate o carro decolar do topo, ou se ele nao chegar na
    rampa. O pouso depois do salto nao conta: cair de ~10 m bate o fundo de qualquer carro.
  - `test_car_ramp_edges.gd` confere as bordas: centro fora tomba e cai, carroceria fora com as
    rodas em cima anda normal, nada fica preso na quina nem flutua.
- Dentro do Claude Code, os hooks de `.claude/` rodam isso sozinhos. O `CLAUDE.md` tem as regras
  que a IA segue.

- No GitHub, `.github/workflows/ci.yml` roda tudo isso (mais a checagem de comentarios) em todo
  pull request. O job se chama `qualidade` e pode ser exigido antes de aprovar.

`gdlintrc`, os avisos em `project.godot` e `.claude/` definem o que conta como erro e sao
protegidos: so o dono muda.
