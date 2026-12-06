# BLACK SOULS Randomizer

A randomizer for BLACK SOULS. Works with the Steam release and the English 2019 release.

## Install

Download BlackSouls_Randomizer.exe from [Releases](../../releases) and run it. Pick your BLACK SOULS folder and where to install, then press Install. The game is copied to that folder, your normal game and saves are left alone. To move an install to a newer version, pick it under Update and press Update, its saves and any edits stay. If you have Python you can run install.py instead.

Controller support and window resizing are optional, tick them under Optional features in the installer.

Start Game.exe in the new folder and open Randomizer Options on the title screen to set the seed and options. Every New Game rolls its world from those settings and writes a spoiler log to the Randomizer folder. An option that only matters with another one on, like Scale shuffled areas under Shuffle area entrances, sits indented under it and is grayed out while that one is off.

![The Randomizer Options screen on the title screen](screenshots/options.png)

## What it shuffles

- Loot, with the Invitation to Atlantica always placed where you can reach it
- Alice's starting present. Her four choices become four random items from the world's loot, named in the choice
- Quest items like Jeanne's Ashes, the Desert Rose and the Kraken's Tentacle, never on a spot you can miss. On by default, turn off Quest items in chests to keep them in place
- Quest items and the Invitation stay out of the DLC areas (the Ending D dungeon and the forest past the Kraken) unless they are there normally. On by default, turn off Key items outside DLC areas to allow them there
- The four princess Favor rings, off by default. Each princess covenant gives one of them at random
- The rooms of the four demonic princesses (Princess Frog can be found at Atlantica for example)
- Area entrances
- Scale shuffled areas. With area entrances shuffled, areas get harder the farther they are from the Holy Forest, like in the normal game
- Bosses, including story fights like the prologue dragon and Behemoth, scaled to the fight they replace.
- Enemy groups, including the prologue, scaled the same way unless you turn enemy scaling off. White Rabbits keep their souls, drops and music wherever they go
- Shop stock and what the Candy crow behind Red Hood's House makes, off by default. The Master Key and Candy stay where they are
- Companions (Leaf, Dorothy, Elma, Victoria, Goose, Jeanne, Miranda, Red Hood, Catherine and Elisabeth). Where you would meet one companion you get another instead. Their walking sprites gets replaced in their recruitment events but keep the vanilla dialogue sprites.

## What stays put, and why

- The gift you pick when you make your character (Master Key, Life Ring, Candy or Divine Blessing), since you choose it
- The Dungeon Key in the prologue cell, it is how you get out
- Spots that hand out their item more than once, like the Tyrant Ring at the difficulty choice in the Holy Forest, the Candy behind Red Hood's House and the Tasty Milk at Behemoth Ranch. A shuffled spot only pays once
- The Winter Gift from the mirror in the Garden of Snow, it is counted over several visits rather than picked up once
- Items from the endings and the Ending C route, like Black Ash and Alice's Ribbon, since they come after the world you play through
- The fairytale books companions give in their love scenes, they are handed out in a scene rather than found in the world
- The drops of mimics, the Behemoth Ranch centaurs (a Master Key), Mary Sue, Baphomet and the Black Goat, their fights are kept out of the drop shuffle
- The two centaur groups at Behemoth Ranch stay out of the enemy shuffle, their battle script shares a switch with the Pied Piper's rat call
- Story progress stays with the arena, so beating whatever boss sits in Rapunzel's arena counts as clearing Gothel's Tower
- The Master Key and Candy stay in the item shop when shops are shuffled. The Master Key opens locked doors and Candy pays the crow

## Quality of life

### Controller support

Optional, tick it in the installer. Xbox controllers work directly. A confirms, B cancels, X runs and Start opens the menu.

### Window sizing

Optional, tick it in the installer. Drag the window bigger or press F6 to step through sizes.

### Stream overlay

Add `BLACK SOULS Randomizer/Randomizer/overlay/run_panel.html` to OBS as a browser source with Local file ticked, 504 tall and about 420 wide. It shows the in-game timer, the area, your level, souls, deaths, sin and bosses beaten, then fills in the princess rooms, companions and fairytale books as you find them. Nothing still hidden is shown, so it is safe to stream.

![The stream overlay](screenshots/overlay.png)
