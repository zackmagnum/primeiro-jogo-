# Anime Wave Heroes

Jogo 2D offline no estilo RPG de Ação com modo de ondas (**Horde Mode**), desenvolvido para **Godot 4 (4.2+ / 4.3+)** usando **GDScript**.

## Como Abrir e Jogar

1. Abra o **Godot 4** (4.2 ou superior).
2. Clique em **Importar** e selecione o arquivo `project.godot` desta pasta.
3. Aguarde alguns segundos para o Godot importar as sprites e áudios.
4. Pressione **F5** (Executar Projeto) para abrir a tela inicial!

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
│   ├── Characters/              # 15 folhas de sprites 32x32 (5 heróis x 3 skins, idle/run/attack/hit/death)
│   ├── Enemies/                 # 5 arquétipos de monstros 32x32
│   ├── Bosses/                  # 3 chefes 48x48 (Kuro Oni, Mecha Valkyrie, Void Shogun)
│   ├── Effects/                 # Projéteis e pickups (XP, moedas, onigiri)
│   ├── Tiles/                   # Texturas das 4 arenas (Floresta, Nuvens, Vale em Chamas, Cidadela Astral) e props
│   └── UI/                      # Logo e ícone do jogo
└── Audio/
    ├── Music/                   # Trilhas de Menu, Batalha e Chefe
    └── SFX/                     # Efeitos sonoros completos em WAV
```

## Sistemas Implementados

- **5 Heróis Originais**:
  - **Blaze Kun**: Fogo, explosões em área e dash flamejante (*Desbloqueado no início*).
  - **Shadow Blade**: Ninja veloz, shurikens perfurantes e cortes críticos (*Onda 3*).
  - **Mystic Girl**: Maga estelar com santuário de cura, chuva estelar e escudo (*Chefe Onda 5*).
  - **Iron Fist**: Lutador de combos marciais (3º golpe com onda de choque) e impacto sísmico (*Onda 8*).
  - **Cyber Cat**: Neko hacker com Holo-Drones, minas neon e pulso EMP (*Chefe Onda 10*).
- **Evolução de Poderes (Lv 1 → Lv 5 Despertar)**: Evolua habilidades ativas, passivas únicas e poderes universais durante Level-Ups e na tela entre ondas.
- **Skins e Cosméticos**: 3 skins por herói + auras de movimento e efeitos de impacto compráveis com Moedas Anime (100% cosmético).
- **Dificuldades**: Fácil, Normal, Difícil e **Modo Escola** (muito difícil).
- **Save Offline**: Progresso salvo em `user://anime_wave_heroes_save.json` (heróis, skins, cosméticos, mapas, poderes, recordes e opções).
- **Controles**: `WASD`/Setas para mover, `Mouse Esq` ou `Espaço`/`J` para atacar, `1/Q`, `2/E`, `3/R` para habilidades, `Esc`/`P` para pausar, além de suporte completo a **Controle (Gamepad)**.
