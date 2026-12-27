# Vice Knight

**A Batman-inspired gadget mod for GTA VI, with the suit**

**Made by [Christfitness](https://github.com/Christfitness)**

Grapple across Vice City, glide on your cape, dive off skyscrapers, throw batarangs, and light up the Bat-Signal at night. Story mode only.

**Version 1.1.0** · private copy for my own PCs, please don't share it

## [⬇ Download Vice Knight 1.1.0](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.1.0.zip)

[Install](#install) · [How to use it](#how-to-use-it) · [Controls](#controls) · [What you need](#what-you-need) · [What comes with it](#what-comes-with-it) · [Settings](#settings) · [Fixes](#if-something-doesnt-work) · [Changelog](CHANGELOG.md)

## What it does

- **Grapple:** fires a hook at the building or street you look at and pulls you there. Hold the boost to get launched off the end of the line, straight into a glide.
- **Glide:** real lift, steering, diving and pulling up. The cape opens into wings and flaps with your speed.
- **Dive:** let go of the cape and Jason falls head first, with wind and speed streaks. He comes round and lands on his feet.
- **Batarang:** works on foot, gliding or falling. It curves toward people, knocks them down and sticks in walls. Blue trail included.
- **Bat-Signal:** one signal over downtown, only at night, visible across the map.
- **Sounds:** grapple, glide wind and dive wind. Only one plays at a time.
- **Batman suit:** on Jason, with a cape that opens into wings.
- **Walking cape sway:** silent, and it follows how he really moves.

## What you need

| Need | Version | Who brings it |
| --- | --- | --- |
| Grand Theft Auto VI | Xbox Series build **1.0.2.1** | **me** |
| LMB (LARP More Better) | **0.9.1**, game started once with it | **me**, from [its page](https://github.com/larp-more-better/larp-more-better) |
| Xbox controller or keyboard | | **me** |
| Internet, about 7 GB of free space | only for the install | **me** |
| VISE | 1.1.0, with `vise-luau.asi` from 0.9.10 | INSTALL.bat, from [its page](https://github.com/letilav0/VISE/releases) |
| VicePeds Importer | 1.0.6 | INSTALL.bat, from [its page](https://github.com/FrosttysBots/VicePeds/releases/tag/v1.0.6) |
| Python with Pillow | 3.10 or newer | INSTALL.bat asks, if it's missing |

**Not needed:** Kerosene, ViceHook, a trainer or a mod menu.

## What comes with it

| File, in `release` or in the unzipped download | What it does |
| --- | --- |
| `INSTALL.bat` | puts in everything. Run it again to update |
| `CHECK.bat` | only looks: is the download whole, and what is still missing on this PC? |
| `REMOVE-SUIT.bat` | Jason's normal look again |
| `README.txt` | this guide, for when there's no internet |
| `suit\BatmanClassic-v11.glb` | the Batman suit for Jason: model, textures, skeleton and cape in one file |
| `suit\suit.json` | tells the installer the suit's name and place |
| `suit\importer-1.0.6` | three changed importer files, so the cape can open into wings |
| `mod\scripts\batman_grapple_glide.luau` | the main script: grapple, glide, dive, batarang, cape and sounds |
| `mod\scripts\batman_signal.luau` | the Bat-Signal |
| `mod\scripts\lib\batman_moves.luau` | his moves for the throw and the grapple shot |
| `mod\scripts\batman_sounds` | 3 sounds: grapple, cape wind, dive wind |
| `mod\mods\stream\batman_gadgets` | 14 files: the batarang and Bat-Signal models |
| `setup` | the installer, VISE's settings and the list of checksums |

The `release` folder works on its own. It can be moved or copied anywhere, as long as it stays whole.

## Install

1. Have the game and LMB on the PC. Start the game once with LMB, then close it.
2. Download [Vice-Knight-1.1.0.zip](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.1.0.zip). (**Code**, then **Download ZIP** works too. Everything is in its `release` folder.)
3. Right-click the zip and choose **Extract All**.
4. Double-click **INSTALL.bat**. If it asks to download something, answer **y**.
5. When it says **ALL DONE**, start the game with LMB and load a **story** save as Jason.

The installer finds the game and LMB, puts in VISE and the mod, and builds the suit onto Jason. That last part takes a few minutes.

The game and LMB are never downloaded or changed. The mod goes into LMB's `scripts` and `mods` folders, VISE goes beside `larp.exe`, and the suit is a separate copy in `mods\rpf`. Files that get replaced are saved in `_vice-knight-backup` in the LMB folder.

## Checklist for a new PC

- [ ] The game starts with LMB, without the mod
- [ ] CHECK.bat says **OK: every file is there and whole**
- [ ] INSTALL.bat ends with **ALL DONE**
- [ ] CHECK.bat says **OK** on every line
- [ ] In the game: Jason wears the suit
- [ ] D-pad left twice at a building: the grapple pulls him there
- [ ] Hold X in the air: the cape opens and he glides, with wind sound
- [ ] D-pad right twice: he throws a batarang
- [ ] At night: one Bat-Signal over downtown

## How to use it

Everything works in story mode as Jason, on foot or in the air. Not in cars and not in the water.

### Grappling hook

1. Look at a building or a street, so it's in the middle of the screen. It reaches about 110 meters (360 feet).
2. Press **D-pad left twice**, quickly (keyboard: **G**). The hook fires and pulls him in. On a building he climbs onto the roof.

While he's on the line:

- **Fly off the end:** hold **X** (Space). It pulls harder, throws him up and forward at the top, and goes straight into a glide while you keep holding.
- **Let go early:** press **D-pad left once** (G). He keeps his speed.
- **Swing:** let go of the left stick after firing, then pull it **back** (S). He swings and isn't pulled in. Press **X** (Space) to throw him off the swing.
- **Swing out to the side:** left stick left or right (A, D).

If it says **Nothing in range**, get closer or aim at a wall.

### Flying (gliding)

1. Get high: grapple onto a roof, then jump or walk off.
2. In the air, **hold X** (Space). The cape opens into wings.
3. Steer with the **left stick** (W A S D): left and right to turn, **forward** to go down and get faster, **back** to pull up and climb.
4. Let go of X near the ground, or just fly low. He slows down and lands on his feet.

**To stay up longer:** go down to get speed, then pull back to climb. When he's too slow, he can't climb.

**The best way to cross the city:** grapple a building, hold X the whole time, glide, and grapple the next one before you get low.

### Diving

Let go of **X** in the air. He falls head first with the cape behind him, and comes round onto his feet just above the ground. Hold X again to open the cape, or grapple out of the fall. The left stick steers.

### Batarang

Press **D-pad right twice**, quickly (keyboard: **B**), on foot, gliding or falling. It goes to the middle of the screen, or to a person close to it. It knocks people down and sticks in walls for a while. It reaches about 80 meters.

### Bat-Signal

It comes on by itself about half an hour of game time after sunset and goes out before sunrise. To move it, put a blue pin on the map and press **Page Down**. Press Page Down without a pin to put it back downtown.

## Controls

| Action | Controller | Keyboard |
| --- | --- | --- |
| Grapple | D-pad left twice | G |
| Get thrown into a glide at the end of the line | hold X | hold Space |
| Let go of the line | D-pad left once | G |
| Swing | left stick back, after letting it go | S |
| Glide | hold X in the air | hold Space in the air |
| Steer, go down, pull up | left stick | W A S D |
| Dive | let go of X in the air | let go of Space |
| Batarang | D-pad right twice | B |
| Glide without holding a button | | Page Up |
| Move the Bat-Signal to the blue pin | | Page Down |
| Batarang test display | | End |
| Grapple, glide and batarang off and on | | F9 |

## Settings

There is no menu yet. Open `batman_grapple_glide.luau` or `batman_signal.luau` in Notepad: the settings are at the top, each with a short explanation. Save the file and the change is live, even while the game runs.

Want your own sounds? Replace the `.wav` files in `scripts\batman_sounds`. If your wind file has another length, change `WIND_SECONDS` or `SECONDS` at the top of the script too.

## If something doesn't work

| You see | Do this |
| --- | --- |
| Windows says it doesn't know INSTALL.bat | It's my own file. Click **More info**, then **Run anyway** |
| "LMB isn't in the usual place" | Drag the folder with `larp.exe` onto the window and press Enter |
| Anything is missing | Run CHECK.bat. It says what |
| The mod is there, but Jason isn't in the suit | Run INSTALL.bat again and read the line after **Suit** |
| No Bat-Signal at night the first time | Its files are new to the game: close the game and start it once more |
| The suit is there, but no grapple or glide | Look for `Vice Knight 1.1.0 loaded` in `vise.log` in the LMB folder. If it isn't there, see below |

### If Windows removes a file

Windows Defender has been removing `vise-luau.asi` from **VISE 1.1.0** ([VISE issue 545](https://github.com/letilav0/VISE/issues/545)). Without that file nothing in the mod works. The installer uses the one from the official VISE 0.9.10 download, which is what my main PC runs. If VISE was updated and the mod stopped working, run INSTALL.bat again. Don't turn the antivirus off.

## Known limits

- Story mode only. Don't take it online.
- The Bat-Signal only shows at night, about half an hour of game time after sunset.
- Other scripts that pose Jason or move him through the air can clash with this one.

## Uninstall

1. Run **REMOVE-SUIT.bat** for Jason's normal look.
2. In the LMB folder, delete `scripts\batman_grapple_glide.luau`, `scripts\batman_signal.luau`, `scripts\lib\batman_moves.luau`, `scripts\batman_sounds` and `mods\stream\batman_gadgets`.

## Credits

**Vice Knight is made by Christfitness.**

Thanks to the projects it builds on:

- **VISE** by letilav0: the mod loader and script engine this runs on.
- **LMB (LARP More Better)**: the runner it was made on.
- **Throw animation:** "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Glide wind:** made from "Flag in the wind 2" by Joseph Sardin, [BigSoundBank.com](https://bigsoundbank.com) (CC0).
- **Dive wind:** uses "Wind Blowing SFX 01" by Dragon Studio on [Pixabay](https://pixabay.com).
- **Grapple and dive wind sounds:** my own picks, for this private copy only. The 1.0.0 release has the versions for sharing.
- **The batarang, Bat-Signal and the other animations** were made for this mod.
- The way the rope pulls and swings was inspired by the "Grapple Swing" mod for Arkham Knight. All code here is new.
- **VicePeds** by FrosttysBots: the importer that puts the suit on Jason. The three changed files in `release/suit/importer-1.0.6` are under its [MIT license](release/suit/importer-1.0.6/LICENSE).

## Legal

A free fan mod for my own use. It is not made, approved or supported by DC, Warner Bros., Rocksteady, Rockstar Games or Take-Two. Batman, the suit's design and GTA belong to their owners. The suit is for my own PCs only and is not covered by [LICENSE.txt](LICENSE.txt), which is about my scripts, sounds and gadgets.
