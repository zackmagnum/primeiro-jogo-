# Anime Wave Heroes 3D

RPG de ação **3D** offline em estilo anime com modo de ondas (**Horde Mode**), desenvolvido em **Godot 4.5** com **GDScript** e o renderizador **Compatibility** (roda no desktop e no navegador via WebGL 2).

Todos os personagens, monstros, chefes, itens e cenários são **modelos 3D chibi gerados por código** (sem arquivos de modelo externos): cada peça é mesclada em malhas com sombreamento toon, contorno estilo anime e brilho emissivo, e animada proceduralmente (corrida, ataques, golpes, esquiva, morte).

## Menus e evoluções

[Plano de melhorias e roteiro de validação](PLANO_DE_MELHORIAS.md)

- Em **Jogar**, examine os cinco heróis, compare a dificuldade, escolha uma arena e confira os poderes iniciais. Em **Visuais**, experimente trajes, auras e impactos antes de confirmar uma compra.
- Na evolução, toque na carta e em **Aplicar**. Também é possível selecionar com 1, 2 ou 3 e confirmar com Enter, ou usar o direcional e A. Entre ondas, abra **Meus poderes** para consultar níveis e recargas. Cura e sorteio utilizam moedas da partida.
- **Passo do Vento** reduz a recarga da esquiva. **Eco Glacial** cria um pulso ao esquivar e entra nos sorteios depois que o jogador alcança a onda 3.
- O modelo HTML em `tools/web-shell.html` ajusta a área jogável ao selo da Netlify, aos recortes da tela e à rotação do aparelho. O preset Web precisa manter `html/canvas_resize_policy=0` para o HTML controlar o tamanho do canvas.

## Como Abrir e Jogar

1. Abra o **Godot 4.5** (ou superior).
2. Clique em **Importar** e selecione o arquivo `project.godot` desta pasta.
3. Aguarde o Godot importar as texturas e áudios.
4. Pressione **F5** (Executar Projeto) para abrir a tela inicial!

## Controles

| Ação | Teclado / Mouse | Controle (Gamepad) | Toque |
| --- | --- | --- | --- |
| Mover | `WASD` / Setas | Analógico esq. / D-Pad | Joystick virtual |
| Mirar | Mouse (cursor projetado no chão) ou mira automática | Analógico dir. | Mira automática |
| Ataque básico | Mouse esq. / `Espaço` / `J` | `X` | Botão ATACAR |
| Habilidades 1, 2, 3 | `1/Q`, `2/E`, `3/R` | `Y`, `B`, `RB` | Botões de habilidade |
| **Esquiva (rolamento com invencibilidade)** | `Shift` / `K` / Mouse dir. | `A` / `LB` | Botão ESQUIVA |
| Zoom da câmera | Roda do mouse | — | — |
| Pausar | `Esc` / `P` | `Start` | Botão Pausa |

As teclas podem ser remapeadas em **Opções**, onde também ficam volume, tremor de câmera, mira automática, modo de toque e **Qualidade Gráfica 3D** (Automática / Alta com sombras e contornos / Leve para celulares).

## Jogar no navegador e publicar no Netlify

O preset **Web** usa Godot 4.5.1 e o renderizador Compatibility (WebGL 2). Para gerar a build em Linux:

```sh
bash tools/build-web.sh
python3 -m http.server 8000 --directory build/web
```

Abra [localhost:8000](http://localhost:8000) em um navegador com WebGL 2. A primeira build baixa o editor e o pacote oficial de templates do Godot (aprox. 1,4 GB no total); o script guarda ambos em cache para as próximas builds.

O `netlify.toml` define o comando de build e a pasta `build/web` para publicação (uma exportação Web pronta também fica em `build/web/`). Com o site configurado para usar `main` como branch de produção, o Netlify publica essa versão após o merge.

## Estrutura do Projeto

```text
AnimeWaveHeroes/
├── project.godot                # Configuração principal e Autoloads
├── default_bus_layout.tres      # Barramentos de áudio: Master, Music e SFX
├── Scenes/
│   ├── Gameplay/                # BattleArena (Node3D), Player, Enemy, Boss, Projectile, Pickup, HazardZone, HoloDrone, VfxBurst
│   └── UI/                      # TitleScreen, CharacterSelect, SkinSelect, DifficultySelect, PrepScreen, HUD, WaveUpgradeScreen, ResultScreen, OptionsScreen, CreditsScreen
├── Scripts/
│   ├── Autoload/                # GameData, SaveManager, AudioManager, RunState, Portraits (retratos 3D)
│   ├── Systems/
│   │   ├── GameConst.gd         # Escala do mundo (40 px do equilíbrio original = 1 m) e utilidades de direção
│   │   ├── ModelBuilder.gd      # API de montagem de modelos por primitivas
│   │   ├── ModelDefs.gd         # Definição de todos os heróis/skins, monstros, chefes, itens e cenário
│   │   ├── ModelFactory.gd      # Malhas mescladas, materiais toon/contorno/brilho e caches
│   │   ├── Fx.gd                # Anéis no chão, rajadas de partículas e emissores
│   │   ├── SkillExecutor.gd     # Ataques, habilidades e poderes automáticos em 3D
│   │   ├── WaveSpawner.gd       # Ondas, surtos de horda, elites e chefes
│   │   └── UITheme.gd, UpgradeGenerator.gd, SpriteFactory.gd (ícones 2D da interface)
│   ├── Entities/                # CharacterRig (animação procedural) e controladores de combate
│   ├── Gameplay/                # BattleArena.gd (câmera, grade espacial, colisão, combo, hit-stop) e ArenaBuilder.gd (biomas 3D)
│   └── UI/                      # Telas, HUD, minimapa, números de dano (CombatOverlay) e vitrine 3D (HeroPreview3D)
├── Shaders/                     # toon, contorno, anéis de efeito, chão das arenas e sombra suave
├── Sprites/
│   ├── Effects/                 # Ícones de projéteis e itens usados na interface
│   ├── Tiles/                   # Texturas seamless das arenas
│   └── UI/                      # Logo e ícone do jogo
├── Artwork/Brand/               # Originais editáveis do logo e do ícone em SVG
├── Audio/                       # Trilhas (Menu, Batalha, Chefe) e efeitos sonoros
└── tools/
    ├── build-web.sh             # Build Web reprodutível (Netlify)
    └── dev/                     # Ferramentas de teste: galeria de modelos, bot de autoplay, capturas de menus, checagem de scripts
```

## Sistemas Implementados

- **Mundo 3D**: câmera isométrica dinâmica com tremor e zoom, iluminação por bioma, sombras em tempo real, neblina, bloom, clima com partículas e cenário com colisão.
- **5 Biomas 3D**: Floresta Espiritual, Reino nas Nuvens (ilha flutuante), Vale em Chamas, Santuário das Sakuras e Cidadela Astral.
- **5 Heróis** (3 skins cada, com paletas próprias):
  - **Zack**: Fogo, explosões em área e dash flamejante (*Desbloqueado no início*).
  - **Black**: Lâmina veloz, shurikens perfurantes e cortes críticos (*Onda 3*).
  - **AnaDark**: Feiticeira estelar com santuário de cura, chuva estelar e escudo (*Onda 5*).
  - **Jiraiu**: Lutador de combos marciais (3º golpe com onda de choque) e impacto sísmico (*Onda 8*).
  - **Kakazi**: Guardião cibernético com Holo-Drones, minas neon e pulso EMP (*Onda 10*).
- **Esquiva**: rolamento rápido com invencibilidade e recarga curta, para atravessar projéteis e investidas.
- **14 tipos de monstros** com IA própria (atiradores, investidas, bombas, francos-atiradores com mira laser, invocadores, ceifadores que teleportam, colossos com ataque em área telegrafado), surgindo do chão, e **Campeões Elite** com aura dourada.
- **4 Chefes 3D** com entrada cinematográfica, telegráficos no chão, rajadas radiais, investidas, ondas de choque e **Modo Fúria**.
- **HUD**: retrato 3D do herói, recargas, barra do chefe, **minimapa**, combo, números de dano flutuantes e flash de dano.
- **Evolução de Poderes (Nv 1 a Nv 5 Despertar)**: habilidades ativas, passivas únicas e poderes universais durante Level-Ups e entre ondas.
- **Skins e Cosméticos**: vitrine 3D giratória (arraste para girar) com prévia de idle, corrida e ataque, auras de movimento e efeitos de impacto (100% cosmético).
- **Dificuldades**: Fácil, Normal, Difícil e **Modo Escola** (muito difícil).
- **Save Offline**: progresso salvo em `user://anime_wave_heroes_save.json`.

## Ferramentas de desenvolvimento

```sh
# Checa se todos os scripts e cenas carregam
godot --headless --path . --script tools/dev/check_scripts.gd
# Bot que joga sozinho e salva capturas: <prefixo> <herói> <mapa> <onda> <segundos> [god] [touch]
godot --path . --script tools/dev/autoplay.gd -- /tmp/teste blaze_kun forest 5 30 god
# Galeria de modelos 3D: heroes | enemies | bosses | props
godot --path . --script tools/dev/model_gallery.gd -- /tmp/galeria.png heroes
```

### Regressão dos menus e do combate

Execute com Godot 4.5.1 na raiz do projeto. Use um perfil temporário para manter os testes separados do progresso pessoal.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --editor --import --path .
godot --headless --path . --script tools/dev/check_scripts.gd
godot --headless --fixed-fps 60 --path . --script tools/dev/check_menus.gd
godot --headless --fixed-fps 60 --path . --script tools/dev/check_combat.gd
```

No PowerShell, use uma janela de testes e substitua o comando `export` por `$env:APPDATA = Join-Path $env:TEMP ([guid]::NewGuid().ToString())`. O teste de menus inclui 400 ofertas com os cinco heróis, confirmação, saldo, desbloqueios e os efeitos das novas passivas. O teste de combate cobre dois dedos, pausa, evolução, rotação e a horda da onda 10. O modo de simulação fixa não mede FPS.
