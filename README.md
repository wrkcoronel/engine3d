# Engine

Jogo 3D em primeira pessoa feito no **Godot 4.8** com GDScript: uma floresta fotorrealista de noite, com
fogueira, lanterna no peito, quatro armas, uma criatura que te caca e uma rua com postes no fim da trilha.

O projeto tambem guarda contextos prontos que a floresta ainda nao usa: o carro (Gol GTI com fisica propria,
testado numa pista em `tests/transport/vehicles/track/`), a entidade Vulto e o filtro de bodycam.

## Como jogar

Abra o projeto no Godot 4.8. A cena principal é `app/forest_walk/forest_walk.tscn`: uma floresta de noite com fogueira, armas e lanterna (F).

O jogo abre com uma cena no fim da tarde: um carro velho ferve na estrada, encosta, e o motorista desce para olhar a fumaça. Enter pula a cena. No menu de pausa (Esc), "Reiniciar o jogo" começa tudo de novo.

| No carro | O que faz |
|---|---|
| W / S | acelerar / frear |
| A / D | virar o volante |
| Shift / Ctrl | subir / descer a marcha |
| Espaco | freio de mao |
| L | farois |
| E | descer do carro |

A pé:

| Tecla | O que faz |
|---|---|
| W A S D | andar |
| Mouse | olhar |
| Botao esquerdo | atirar |
| Botao direito | mirar (o rifle usa a luneta) |
| 1 2 3 4 / roda do mouse | pistola 1911, espingarda Boito, carabina .22, rifle de caca |
| Q | guardar a arma (maos livres) |
| R | recarregar; com a arma cheia, conferir a camara (na 1911, segure) |
| V (segurado) | conferir o pente, o tubo ou a acao |
| Shift | correr |
| Ctrl ou C | agachar |
| Espaco | pular |
| F | acender e apagar a lanterna |
| E | pegar do chao a arma que caiu |
| F2 | tentar de novo depois de morrer |
| Esc | pausar e abrir as configuracoes |

## Como o codigo e organizado

Cada assunto do jogo mora numa pasta em `contexts/<grupo>/` (`characters/player`,
`equipment/weapons`, `transport/vehicles`, `scenery/sunlit_forest`). O
arquivo `.gd` principal orquestra e as partes ficam em `components/`. O que mais de um contexto
usa fica em `shared/`. O mapa completo, com o motivo de cada decisao, esta em
[ARCHITECTURE.md](ARCHITECTURE.md).

## Qualidade

Precisa do [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit) (`gdformat` e `gdlint`) e do
Godot no PATH. No Windows o Godot e `godot_console.exe`.

```bash
gdformat .
gdlint .
godot --headless --path . --quit-after 60
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --fixed-fps 60 --script res://tests/run_scenarios.gd
```

- Os testes rapidos rodam sem abrir o jogo. Os cenarios dirigem o carro por codigo nas rampas e
  conferem a telemetria.
- Para rodar um teste so, acrescente `-- --cenario parte_do_nome` ao comando.
- Se criar um `class_name` novo, rode antes `godot --headless --path . --import`.
- O CI repete esses passos em todo pull request.

## Contribuindo

As regras de codigo, de commits e de pull requests estao em [CLAUDE.md](CLAUDE.md). Resumo:
titulo no formato `tipo(escopo): descricao`, em minusculo e no imperativo.
