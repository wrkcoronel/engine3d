# Arquitetura

O codigo e organizado por **contexto**: cada assunto do jogo mora na sua pasta, com cenas, scripts e
efeitos juntos. Nao existe pasta global de scripts ou de cenas.

O codigo nao tem comentarios. Quem explica e o nome do arquivo, da funcao e da variavel. Este
documento explica o resto: onde cada coisa mora e por que.

## Mapa

```
app/            monta os contextos em cenas jogaveis
  main.tscn       mundo + motel + floresta + fogueira + entidade + jogador + carro (F5 recarrega);
                  o main.gd poe a fogueira na clareira da floresta

contexts/       um contexto por assunto, agrupados por tipo
  scenery/         cenario: o mapa e os lugares
    world/          mapa: chao de trigal, ceu escuro com estrelas e lua, predios em ruinas,
                    rampas e o muro
      props/          building (predio em ruinas montado por codigo), ramp (transicao de 9 graus na base)
      components/ruin/  ruin_layout (onde ficam paredes, colunas, lajes, ferragem e entulho),
                        ruin_piece, ruin_mesh_arrays (junta tudo numa malha so por predio)
      components/sky/   sky_preset(s) (o ceu escuro), sky_applier (aplica na lua, ceu, neblina e chao),
                        world_sky (aplica ao abrir o mapa)
      materials/      sky.gdshader (estrelas e lua), ruin_concrete.gdshader (janelas vazadas, fuligem, rachaduras),
                      field_ground.gdshader (terra perto, palha longe)
    motel/          prototipo simples de motel americano em L (2 andares, estacionamento, piscina,
                    recepcao aberta com marquise, letreiro, 4 quartos mobiliados e arvores ao redor)
      motel_environment.tscn  instancia o no Motel (posicionado no main.tscn)
      motel.gd        orquestra as pecas, malhas, colisoes, luzes internas/externas e placas
      components/     separados por assunto
        building/       motel_structure, motel_walkways, motel_facade, motel_reception, motel_signs
        interiors/      motel_room_interior, motel_west_room_interior, motel_reception_interior
        grounds/        motel_lot, motel_road, motel_foliage, motel_boundary, motel_pool (os degraus da
                        piscina so aparecem; quem segura o jogador e uma rampa invisivel, PoolStepsRamp,
                        para ele descer e subir sem pular)
        geometry/       motel_constants, motel_piece, motel_materials, motel_mesh_builder
    forest/         floresta de noite (120 x 120 m) no fim da estrada, a oeste do motel: chao com
                    morros e buracos, arvores finas sem folhas, arvores novas, moitas de galhos,
                    galhos no chao, tocos, troncos caidos e uma trilha (pausa > Teleporte > Floresta)
      forest.gd       orquestra: monta o chao, planta cada camada em celulas de 16 m e liga o filtro
      components/ground/ forest_terrain (altura do chao: morros, buracos e borda no nivel do campo),
                        forest_floor (malha e colisao do chao, um ponto por metro)
      components/trees/ forest_layers (o que plantar, quanto e ate onde se ve), forest_layer,
                        forest_cell (planta uma camada na celula, com colisao), forest_scatter (onde
                        plantar, deixando a trilha livre), bare_tree_mesh, twig_bush_mesh, tapered_branch
      components/deadwood/ deadwood_meshes (tronco caido, toco, galhos), forest_deadwood (deita os
                        troncos no chao, com colisao)
      components/darkness/ forest_darkness: filtro na frente da camera dentro da floresta. Depois de
                        ~24 m tudo fica preto, com granulado e cor lavada. Por isso o que esta longe
                        pode ser simples: arvore cheia ate 35 m, so o tronco ate 160 m
      materials/      forest_floor.gdshader, forest_darkness.gdshader
    bonfire/        fogueira acesa: pilha de lenha em pe, palha, fardos de feno, chamas, brasas,
                    fumaca e luz que tremula. Fica no centro da floresta (clareira sem arvores)
      bonfire.gd      orquestra as pecas e faz a luz tremular
      components/     bonfire_pile_mesh (lenha e palha), bonfire_materials, fire_particles (chamas,
                      brasas e fumaca), fire_textures, fire_flicker (forca e balanco da luz)
      materials/      charred_wood.gdshader (madeira queimada com rachaduras em brasa)
    grassland/      capim alto com espigas, plantado em volta da camera por todo o mapa
      grass_field.gd  orquestra: planta e apaga pedacos de 16 m (perto mais denso, ate 55 m) e leva o
                      carro para o shader (limpa o capim sob ele e deixa o rastro)
      components/grass/ grass_clump_mesh, grass_ribbon_arrays, grass_scatter, grass_streamer (quais
                        pedacos e em qual nivel), grass_chunk, grass_clearing
      components/trail/ grass_trail (mapa do rastro: janela de 320 m que acompanha a camera; apaga aos poucos, 30 s)
      materials/      grass.gdshader (vento, amassado), grass_material
  characters/      quem anda pelo mapa
    player/         corpo do jogador: movimento, pulo, correr, agachar, deslizar
      components/     mouse_look, head_lean
    entity/         entidade espectral humanoide, borrada e distorcida (observa, persegue, ataca e some)
      entity.tscn     cena independente da entidade (instanciada no main.tscn)
      entity.gd       orquestra cerebro, corpo espectral, efeitos de tela, audio 3D e reacao a tiros
      materials/      entity_spectral.gdshader (refracao borrada + glitch), entity_screen_fx.gdshader
      components/     separados por assunto
        behavior/       entity_state, entity_brain, entity_relocator
        visual/         entity_body (silhueta humanoide + eco fantasma + brilho sutil dos olhos)
        effects/        entity_screen_fx (vinheta/estatica), entity_audio (zumbido/chiado 3D procedural)
  equipment/       o que o jogador carrega
    weapons/        as quatro armas que o jogador carrega (1911, Boito Pump, carabina .22, rifle de caca)
      gun.gd          orquestra: le o teclado, junta a pose final e decide tiro, recarga e conferencia
      components/     separados por assunto
        arsenal/        stats e catalogo das armas, municao, troca de arma (1-4, roda, Q), teclas
        pose/           wall_avoid, cover_peek, aim, sway, recoil, sprint, holster (coldre/costas),
                        sight (mira pelas miras da arma), pose_builder
        firing/         gatilho (semi e automatico), dispersao, dano por distancia, tiro (raio),
                        clarao, rastro, estojo ejetado, sons, e gun_firing (o disparo: quando pode atirar,
                        gatilho seco, interromper recarga ou conferencia para atirar)
        reload/         recarga de pente e da Boito cartucho por cartucho
        check/          conferencia da municao (V segurado: pente na mao, tubo ou acao; R com a arma
                        cheia: camara), furos do pente
        action/         pecas que se mexem: corredica e cao da 1911, telha da Boito, ferrolho da .22
                        e do rifle (recuam no tiro e na conferencia e ejetam o estojo)
        scope/          a lente da luneta do rifle
      models/         cenas das armas e cartuchos (malhas OBJ, materiais, sons). Os nomes dos nos
                      ficam em portugues porque o codigo os acha pelo nome (ex.: Visual/Corpo)
      ui/             shader da mira da luneta
      effects/        impact (furo de bala, um Decal) e tracer (rastro)
    flashlight/     a lanterna (tecla F), independente: apagar o no Flashlight do main.tscn tira ela do jogo
      flashlight.gd   orquestra: sobe de baixo como o saque da pistola, fica na mao esquerda; ao mirar vai
                      para baixo do cano; na luneta vai para o centro da mira; some com o jogador no carro
      components/     flashlight_pose (onde fica em cada situacao), flashlight_sway (balanco ao andar e
                      correr), flashlight_beam_texture (feixe amarelado com bola branca no centro)
      models/         flashlight_visual (corpo, cabeca e lente)
  interface/       telas por cima do jogo
    pause_menu/     menu de pausa (tecla Esc) e configuracoes salvas em user://settings.cfg
      pause_menu.tscn cena independente do menu de pausa (instanciada no main.tscn)
      pause_menu.gd   orquestra abertura no Esc, pausa do SceneTree, abas, teleporte e salvamento
      materials/      pause_backdrop.gdshader (gradiente escuro e desfoque sutil sobre a cena pausada)
      components/     game_language e game_language_texts (idioma: Portugues ou Ingles, aba Geral),
                      pause_menu_view, pause_settings_page, pause_settings_row, pause_menu_style,
                      window_mode_settings, entity_toggle, world_teleporter, pause_settings_store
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
      ui/             speedometer (HUD), speed_readout (velocidade), gear_badge (caixa da marcha), rpm_bar (barra de rpm), italic_font

shared/         usado por mais de um contexto
  physics/ray_util.gd   distancia de um raio ate o primeiro obstaculo
  physics/box_edges.gd  cantos e arestas de uma caixa (usado pela telemetria)
  player/player_rig.gd  o que os outros contextos podem saber do jogador (corpo, camera, colisao, se
                        corre, inclinacao da cabeca, lentidao do mouse); o player preenche, quem usa le
  geometry/tapered_branch.gd  cilindro afinando (galho, tronco, lenha), usado por forest e bonfire
  held_item/held_item_anchor.gd  o item na mao (mira, luneta, boca do cano); a arma publica, a lanterna le
  telemetry/            console_wrap quebra evento longo em linhas curtas (um campo por linha) no output
                        do Godot; grava o que o carro e o jogador fazem (F3 mostra, F2 salva relatorio)
                        e imprime os eventos ao vivo na saida do Godot

tests/          testes que rodam sem abrir o jogo, nos mesmos grupos de contexts/
  run_tests.gd        roda todos os testes rapidos
  run_scenarios.gd    roda so os cenarios (pastas scenarios/), com --fixed-fps 60
  support/            base dos testes (TestCase)
  shared/             testes do codigo de shared/
  scenery/            bonfire, forest, grassland, house, motel, world
  characters/         entity, player
  equipment/          flashlight, weapons
  interface/          pause_menu
  transport/          vehicles; scenarios/ dirige o carro nas rampas e confere a telemetria
  grassland/          tufos, fitas, pedacos plantados e o rastro
  world/              rampa, predios em ruinas, climas e o ceu
  motel/              layout, materiais, colisoes, quarto aberto e carregamento da cena Ambiente
  flashlight/         pose, balanco, feixe e remocao da lanterna
  entity/             cerebro da entidade, reposicionamento, reacao a tiros e cena Ambiente
  pause_menu/         abertura no Esc, abas de configuracoes, modo de janela, teleporte e salvamento
  shared/             testes do ray_util, do TelemetryLog, do PlayerRig e do HeldItemAnchor
  player/             testes da telemetria do jogador
  weapons/            municao, dano, gatilho, conferencia, troca e as quatro armas atirando

tools/           ferramentas fora do jogo, uma pasta por assunto (tem .gdignore: o Godot nao enxerga)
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

```powershell
$blender = "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
godot_console --headless --path . --fixed-fps 30 --script res://tools/weapons/godot/record_weapon_animations.gd
& $blender -b --factory-startup --python tools/weapons/blender/build_weapon_blends.py -- .
& $blender -b tools/weapons/blends/pistol_1911.blend --python tools/weapons/blender/export_weapon_meshes.py -- .
```

As animacoes no Blender sao para ver e estudar. Quem anima no jogo e o codigo de
`contexts/equipment/weapons/components/action/`, `reload/` e `check/`: mudar a animacao no Blender nao muda o
jogo.

## Regras

- **A dependencia so desce:** `app` conhece `contexts`, `contexts` conhecem `shared`, e `shared`
  nao conhece ninguem.
- **Um contexto nao mexe nos detalhes de outro.** As ligacoes que existem hoje:
  - `weapons` chama `take_hit(hit, dir, damage)` em quem tiver esse metodo. Hoje nada tem.
  - `weapons` e `vehicles` falam com o jogador so pelo `PlayerRig` (`shared/player/`): inclinar a
    cabeca no cover, ler `is_sprinting`, deixar o mouse mais lento, entrar e sair do carro. Nenhum
    dos dois conhece `HeadLean`, `MouseLook` ou os nos do jogador.
  - `weapons` publica o item na mao no `HeldItemAnchor` e `flashlight` le de la. Sem arma, a
    lanterna fica na mao; sem lanterna, a arma nem percebe.
  - `grassland` acha o carro pelo grupo `vehicles` (sem carro, o capim nao amassa).
  - `vehicles`, `player` e `weapons` mandam eventos e amostras para `Telemetry.record` e
    `Telemetry.sample` (em `shared/telemetry/`). Sem o no `Telemetry` na cena, nada acontece.
- **Tirar uma coisa nao quebra o resto.** Cada contexto se acha pelos outros por grupo ou por um
  objeto de `shared/`, nunca por caminho de no (`get_node("../..")`) nem por classe de outro
  contexto. Os testes de `tests/equipment/flashlight/test_flashlight_removal.gd` apagam o carro, a arma e a
  lanterna do `main.tscn` um de cada vez e conferem que o jogo continua.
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
