# Anime Wave Heroes

Jogo 2D offline no estilo RPG de Ação com modo de ondas (**Horde Mode**), desenvolvido para **Godot 4 (4.2+ / 4.3+)** usando **GDScript**.

## Como Abrir e Jogar

1. Abra o **Godot 4** (4.2 ou superior).
2. Clique em **Importar** e selecione o arquivo `project.godot` desta pasta.
3. Aguarde alguns segundos para o Godot importar as sprites e áudios.
4. Pressione **F5** (Executar Projeto) para abrir a tela inicial!

## Jogar no navegador e publicar no Netlify

O preset **Web** usa Godot 4.5.1 e o renderizador Compatibility (WebGL 2). Para testar a exportação em Linux, execute:

```sh
bash tools/build-web.sh
python3 -m http.server 8000 --directory build/web
```

Abra [localhost:8000](http://localhost:8000) em um navegador com WebGL 2 e use as mesmas teclas da versão desktop. A primeira build baixa o editor e o pacote oficial de templates do Godot, de aproximadamente 1,4 GB no total. O script guarda em cache o editor e o template Web usados nas próximas builds.

O `netlify.toml` já define o comando de build e a pasta `build/web` para publicação (e uma exportação Web funcional também já está organizada em `build/web/` para uso direto no navegador ou deploy estático). Com o site configurado para usar `main` como branch de produção, o Netlify publica essa versão após o merge.

## Estrutura do Projeto

```text
AnimeWaveHeroes/
├── project.godot                # Configuração principal, Autoloads, Filtro Pixel Art (Nearest)
├── default_bus_layout.tres      # Barramentos de áudio: Master, Music e SFX
├── Scenes/
│   ├── Gameplay/                # BattleArena, Player, Enemy, Boss, Projectile, Pickup, HazardZone, HoloDrone, VfxBurst, FloatingText
│   └── UI/                      # TitleScreen, CharacterSelect, SkinSelect, DifficultySelect, PrepScreen, HUD, WaveUpgradeScreen, ResultScreen, OptionsScreen, CreditsScreen
├── Scripts/
│   ├── Autoload/                # GameData, SaveManager, AudioManager, RunState
│   ├── Systems/                 # SpriteFactory, UITheme, UpgradeGenerator, SkillExecutor, WaveSpawner
│   ├── Entities/                # Controladores das entidades de combate
│   ├── Gameplay/                # BattleArena.gd
│   └── UI/                      # Scripts de todas as telas e HUD
├── Sprites/
│   ├── Characters/              # 15 folhas de sprites HD 64x64 (5 heróis x 3 skins, idle/run/attack/hit/death)
│   ├── Enemies/                 # 14 arquétipos de monstros HD 64x64 com IA única e variantes Elite
│   ├── Bosses/                  # 4 chefes HD 96x96 (Kuro Oni, Mecha Valkyrie, Void Shogun, Imperador Dragão Astral)
│   ├── Effects/                 # Projéteis e pickups HD 32x32 (XP, moedas, onigiri)
│   ├── Tiles/                   # Texturas seamless 256x256 das arenas (Floresta, Nuvens, Vale em Chamas, Santuário das Sakuras, Cidadela Astral) e props HD 64x64
│   └── UI/                      # Logo e ícone do jogo
├── Artwork/Brand/               # Originais editáveis do logo e do ícone em SVG
└── Audio/
    ├── Music/                   # Trilhas de Menu, Batalha e Chefe
    └── SFX/                     # Efeitos sonoros completos em WAV
```

## Sistemas Implementados

- **5 Heróis**:
  - **Zack**: Fogo, explosões em área e dash flamejante (*Desbloqueado no início*).
  - **Black**: Lâmina veloz, shurikens perfurantes e cortes críticos (*Onda 3*).
  - **AnaDark**: Feiticeira estelar com santuário de cura, chuva estelar e escudo (*Chefe Onda 5*).
  - **Jiraiu**: Lutador de combos marciais (3º golpe com onda de choque) e impacto sísmico (*Onda 8*).
  - **Kakazi**: Guardião cibernético com Holo-Drones, minas neon e pulso EMP (*Chefe Onda 10*).
- **Evolução de Poderes (Lv 1 → Lv 5 Despertar)**: Evolua habilidades ativas, passivas únicas e poderes universais durante Level-Ups e na tela entre ondas.
- **Skins e Cosméticos**: 3 skins por herói + auras de movimento e efeitos de impacto compráveis com Moedas Anime (100% cosmético).
- **Dificuldades**: Fácil, Normal, Difícil e **Modo Escola** (muito difícil).
- **Save Offline**: Progresso salvo em `user://anime_wave_heroes_save.json` (heróis, skins, cosméticos, mapas, poderes, recordes e opções).
- **Controles**: `WASD`/Setas para mover, `Mouse Esq` ou `Espaço`/`J` para atacar, `1/Q`, `2/E`, `3/R` para habilidades, `Esc`/`P` para pausar, além de suporte completo a **Controle (Gamepad)**.
