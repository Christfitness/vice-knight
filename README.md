<p align="center"><img src="pictures/banner.png" alt="Vice Knight" width="100%"></p>

<h1 align="center">Vice Knight</h1>

<p align="center"><b>A Batman-inspired mod for GTA VI, with the suit</b><br>
Made by <a href="https://github.com/Christfitness">Christfitness</a></p>

<p align="center">
<img src="https://img.shields.io/badge/version-1.3.0-ec6e60" alt="Version 1.3.0">
<img src="https://img.shields.io/badge/game-GTA%20VI%201.0.2.1-7a2a68" alt="GTA VI 1.0.2.1">
<img src="https://img.shields.io/badge/runner-LMB%200.9.1-26164a" alt="LMB 0.9.1">
<img src="https://img.shields.io/badge/mode-story%20only-444" alt="Story mode only">
<img src="https://img.shields.io/badge/status-private%20preview-888" alt="Private preview">
</p>

Grapple across Vice City, glide on your cape, dive off skyscrapers, throw batarangs, fight your way through a crowd, and light up the Bat-Signal at night. Story mode only.

## [⬇ Download Vice Knight 1.3.0](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.3.0.zip)

Everything is in this one zip, about 175 MB. The install needs no internet. All versions and their notes are on the [Releases page](https://github.com/Christfitness/vice-knight/releases).


[Clips](#clips) · [Pictures](#pictures) · [What it does](#what-it-does) · [What you need](#what-you-need) · [What comes with it](#what-comes-with-it) · [Install](#install) · [How to use it](#how-to-use-it) · [Controls](#controls) · [Settings](#settings) · [Fixes](#if-something-doesnt-work) · [Questions](#questions) · [Older versions](#going-back-to-an-older-version) · [Uninstall](#uninstall) · [Report a bug](#report-a-bug) · [Permissions](#permissions) · [Credits](#credits) · [License](#license)

## Clips

My own edits, recorded in the game. They start muted, so turn the sound on.

<table><tr>
<td width="50%"><video src="https://github.com/user-attachments/assets/d0946240-80b5-4d91-bc8c-34c3ddce4671" controls></video></td>
<td width="50%"><video src="https://github.com/user-attachments/assets/25beac69-a2e9-4980-b08d-d8df993b8335" controls></video></td>
</tr></table>

## Pictures

![Gliding past the Bat-Signal](pictures/glide.jpg)

<p align="center"><i>Gliding past the Bat-Signal</i></p>

| | |
| --- | --- |
| ![The suit](pictures/suit.jpg) | ![The Bat-Signal over downtown](pictures/signal.jpg) |
| **The suit** | **The Bat-Signal over downtown** |
| ![Grappling up a building](pictures/grapple.jpg) | ![The cape, high above Vice City](pictures/city.jpg) |
| **Grappling up a building** | **The cape, high above Vice City** |

## What it does

- **Grapple:** fires a hook at the building or street you look at and pulls you there. Hold the boost to get launched off the end of the line, straight into a glide.
- **Glide:** real lift, steering, diving and pulling up. The cape opens into wings and flaps with your speed.
- **Dive:** let go of the cape and Jason falls head first, with wind and speed streaks. He comes round and lands on his feet.
- **Batarang:** works on foot, gliding or falling. It curves toward people, knocks them down and sticks in walls. Blue trail included.
- **Fight:** punches, kicks and long leaps from one person to the next, one button. Everybody reacts to every hit, a thin bar shows what they have left, and the last hit knocks them out. Nobody is killed.
- **Bat-Signal:** one signal over downtown, only at night, visible across the map. It gets weaker in rain and fog, and goes out in the worst storms.
- **Sounds:** grapple, glide wind, dive wind, and the hits in a fight.
- **Batman suit:** on Jason, with a cape that opens into wings.
- **Wardrobe:** Leonida Outfitters by SirReborn, with its own row in the pause menu. It comes with this download, and INSTALL.bat puts it in.
- **Walking cape:** it folds, swings with his steps and settles when he stops. It makes no sound.

## What you need

| Need | Version | Who brings it |
| --- | --- | --- |
| Grand Theft Auto VI | Xbox Series build **1.0.2.1** | **you** |
| LMB (LARP More Better) | **0.9.1**, game started once with it | **you**, from [its page](https://github.com/larp-more-better/larp-more-better) |
| Xbox controller or keyboard | | **you** |
| About 10 GB of free space | for the install | **you** |
| VISE | 1.1.0, with `vise-luau.asi` from 0.9.10 | in the download, the official files from [its page](https://github.com/letilav0/VISE/releases) |
| Leonida Outfitters, the wardrobe | 2.3.3 | in the download, the official file from [its page](https://github.com/SirReborn/leonida-outfitters/releases/tag/v2.3.3) |
| ViceHook, loads the wardrobe | 0.33.0 | in the download, the official file from [its page](https://github.com/0x000NULL/vicehook/releases/tag/v0.33.0). It only goes in if there is none yet |
| VicePeds Importer, puts the suit on Jason | 1.0.6, only its building tools | in the download, unchanged from [its page](https://github.com/FrosttysBots/VicePeds/releases/tag/v1.0.6) |
| Python with Pillow, runs the installer | 3.12 with 13.0.0 | in the download. It runs from its folder and isn't installed on the PC |

**Not needed:** internet for the install, Python on the PC, Kerosene, a trainer or a mod menu.

### Versions that work together

This is the set on my main PC. If something acts up, compare with this first.

| | Version |
| --- | --- |
| LMB | 0.9.1 |
| VISE | 1.1.0, with `vise-luau.asi` from 0.9.10 |
| VicePeds Importer | 1.0.6 |
| Leonida Outfitters | 2.3.3 |
| ViceHook | 0.33.0 |
| Kerosene | 0.15.0. Not needed, but it works together |
| Suit | v11 |

## What comes with it

| File, in `release` or in the unzipped download | What it does |
| --- | --- |
| `INSTALL.bat` | puts in everything, without internet. Run it again to update |
| `CHECK.bat` | only looks: is the download whole, and what is still missing on this PC? |
| `REMOVE-SUIT.bat` | Jason's normal look again |
| `README.txt` | this guide, for when there's no internet |
| `suit\BatmanClassic-v11.glb` | the Batman suit for Jason: model, textures, skeleton and cape in one file |
| `suit\suit.json` | tells the installer the suit's name and place |
| `suit\importer-1.0.6` | three changed importer files, so the cape can open into wings |
| `mod\scripts\batman_grapple_glide.luau` | the main script: grapple, glide, dive, batarang, cape and sounds. It also starts the fight |
| `mod\scripts\batman_signal.luau` | the Bat-Signal |
| `mod\scripts\lib\batman_moves.luau` | his moves for the throw and the grapple shot |
| `mod\scripts\lib\batman_fight*.luau` | the fight: 4 files, and `batman_fight_credits.txt` |
| `mod\scripts\batman_fight` | 8 small pictures for the hits: burst, glow, ring, dust |
| `mod\scripts\batman_sounds` | 13 sounds: grapple, cape wind, dive wind, and 10 spare ones for the fight |
| `mod\scripts\batman_sounds\knight` | 56 hit sounds for the fight, the ones I play with |
| `mod\mods\stream\batman_gadgets` | 14 files: the batarang and Bat-Signal models |
| `setup` | the installer, VISE's settings and the list of checksums |
| `setup\loader` | a small loader I made, so LMB can read the suit's file. Its source is beside it |
| `setup\downloads` | 5 zips, the official files unchanged: VISE 1.1.0, VISE 0.9.10 (for `vise-luau.asi`), ViceHook 0.33.0, Leonida Outfitters 2.3.3 and the building tools of VicePeds Importer 1.0.6. INSTALL.bat opens them by itself |
| `setup\python` | a small Python 3.12 with Pillow 13.0.0, only for the installer |

The `release` folder works on its own. It can be moved or copied anywhere, as long as it stays whole. Only the game and LMB are not in it.

## Install

1. Have the game and LMB on the PC. Start the game once with LMB, then close it.
2. Download [Vice-Knight-1.3.0.zip](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.3.0.zip). (**Code**, then **Download ZIP** works too. Everything is in its `release` folder.)
3. Right-click the zip and choose **Extract All**.
4. Double-click **INSTALL.bat**. It needs no internet and no Python on the PC.
5. When it says **ALL DONE**, start the game with LMB and load a **story** save as Jason.

The installer finds the game and LMB, puts in VISE and the mod, runs the wardrobe's own installer and answers its questions, and builds the suit onto Jason. The wardrobe and the suit take a few minutes each.

Everything it puts in comes from the unzipped folder. The game and LMB are not in it, and their files stay as they are. The mod goes into LMB's `scripts` and `mods` folders, VISE goes beside `larp.exe`, and the suit is a separate copy in `mods\rpf`. The wardrobe adds a folder of its own to the game, `pack\wardrobe000`. Files that get replaced are saved in `_vice-knight-backup` in the LMB folder.

## Checklist for a new setup

- [ ] The game starts with LMB, without the mod
- [ ] CHECK.bat says **OK: every file is there and whole**
- [ ] INSTALL.bat ends with **ALL DONE**
- [ ] CHECK.bat says **OK** on every line
- [ ] In the game: Jason wears the suit. If not, change his pants
- [ ] D-pad left twice at a building: the grapple pulls him there, on a line you can see
- [ ] Hold X in the air: the cape opens and he glides, with wind sound
- [ ] D-pad right twice: he throws a batarang
- [ ] X beside somebody: he strikes, they stagger, and the third or fourth hit knocks them out
- [ ] At night: one Bat-Signal over downtown
- [ ] Pause menu: there is a Wardrobe Studio row

## Quick start

1. Install it (see above) and load a story save as Jason.
2. Look at a tall building and press **D-pad left twice**.
3. **Hold X** on the way up. He's thrown off the top and glides.
4. Fly with the **left stick**. Grapple again before you get low.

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

### Fighting

1. Walk up to somebody, until they are about 3 meters (10 feet) in front of you.
2. Press **X** (keyboard: **R**). He strikes. With nobody that close, X is the jump as always.
3. Keep pressing X. Point the **left stick** at the next person, and he leaps over to them, up to 7 meters (23 feet) away. Without the stick he takes the closest one.

You can press X again while a strike is still running: it comes right after it. Three or four hits knock somebody out. They stay down for up to 10 minutes. The fight ends by itself when nobody is near.

### Bat-Signal

It comes on by itself about half an hour of game time after sunset and goes out before sunrise. To move it, put a blue pin on the map and press **Page Down**. Press Page Down without a pin to put it back downtown.

In rain and fog it is weaker. In a tropical storm or a hurricane it goes out, and comes back when it clears.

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
| Strike | X, close to somebody | R |
| Choose who is next | left stick | W A S D |
| Glide without holding a button | | Page Up |
| Move the Bat-Signal to the blue pin | | Page Down |
| Batarang test display | | End |
| Grapple, glide and batarang off and on | | F9 |

## Settings

There is no menu yet. Open `batman_grapple_glide.luau` or `batman_signal.luau` in Notepad: the settings are at the top, each with a short explanation. Save the file and the change is live, even while the game runs.

| What | Where |
| --- | --- |
| How fast the fight is, how much a hit does, the bar | `lib\batman_fight.luau`: `SPEED`, `PUNCHES`, `KICKS`, `FLIGHT`, `DAMAGE`, `BAR` |
| Sparks, light, dust and the volume of the hits | `lib\batman_fight_impact.luau`: `BURST`, `SPARKS`, `LIGHT`, `DUST`, `VOLUME`, `SWOOSH` |
| How much the cape moves on foot | `batman_grapple_glide.luau`: `CAPE_WALK`, `CAPE_FOLDS` |
| The Bat-Signal in bad weather | `batman_signal.luau`: `RAIN_DIM` and the list `WEATHER` |

Want your own sounds? Replace the `.wav` files in `scripts\batman_sounds`. If your wind file has another length, change `WIND_SECONDS` or `SECONDS` at the top of the script too.

## If something doesn't work

| You see | Do this |
| --- | --- |
| Windows says it doesn't know INSTALL.bat | The file isn't signed. If you got it from this page, click **More info**, then **Run anyway** |
| "This download isn't whole" | Download the zip again and extract all of it into a new folder. If the same file is missing again, look in the protection history of Windows Security |
| "The Python that comes with this is missing or damaged" | Answer **n**, download the zip again and extract all of it into a new folder. If it says so again, answer **y**: then it installs a normal Python, and that needs internet |
| "LMB isn't in the usual place" | Drag the folder with `larp.exe` onto the window and press Enter |
| Anything is missing | Run CHECK.bat. It says what |
| Jason isn't in the suit after ALL DONE | Change his **pants**. The suit sits on them, and 73 of the game's 613 pants and shorts hide it, because other people in the city wear them too. One or two other pairs is enough of a test |
| The mod is there, but Jason isn't in the suit | Run INSTALL.bat again and read the line after **Suit** |
| No Bat-Signal at night the first time | Its files are new to the game: close the game and start it once more |
| The grapple works, but there is no line | Run INSTALL.bat again. In `vise.ini`, in the LMB folder, it has to say `frame_gen_compat = off` |
| "everything is in except the wardrobe" | You can play. Run INSTALL.bat again to try the wardrobe once more. The reason is in the line that starts with **Wardrobe** |
| INSTALL.bat shows a question from the wardrobe's installer | Another mod changed the same files. Read what it says and answer, or answer **n** to leave the wardrobe out |
| X makes him jump, not strike | Get closer: somebody has to be about 3 meters in front of him |
| The hits sound thin, or `vise.log` says "can't play batman_sounds/knight" | The folder `knight` is missing in `scripts\batman_sounds`. Run INSTALL.bat again |
| The suit is there, but no grapple or glide | Look for `Vice Knight 1.3.0 loaded` in `vise.log` in the LMB folder. If it isn't there, see below |

### If Windows removes a file

Windows Defender has been removing `vise-luau.asi` from **VISE 1.1.0** ([VISE issue 545](https://github.com/letilav0/VISE/issues/545)). Without that file nothing in the mod works. My own `vice_knight_files.dll` isn't signed either, so if Windows ever removes that one, the suit won't show. For `vise-luau.asi` the installer uses the one from the official VISE 0.9.10, which comes with this download. It's the one I test with. If VISE was updated and the mod stopped working, run INSTALL.bat again. Don't turn the antivirus off.

## Questions

**Does the install need internet or Python?** No. Everything it puts in is in the download, and so is a small Python for the installer. You only bring the game and LMB.

**Does it change my game files?** No. The game's own files stay as they are. The suit is a separate copy in LMB's `mods` folder, and the wardrobe adds one new folder, `pack\wardrobe000`.

**Does it touch my saves?** My scripts don't write to them. Clothes you take in the wardrobe are saved like any other clothes. Making a backup of your saves before adding any mod is still a good habit.

**Can I use it online?** No. Story mode only.

**Can I use the gadgets without the suit?** Yes. Open a command window in the unzipped folder and run `INSTALL.bat mod`. You only see the cape open into wings with a suit that is made for it. `INSTALL.bat wardrobe` and `INSTALL.bat suit` do only that part.

**Does anybody die in a fight?** No. They are knocked out, and what a hit takes away stops before that.

**Can I change the sounds or how fast he flies?** Yes, see [Settings](#settings).

**Does it work with other runners?** I only test on LMB 0.9.1.

**Does it work with Kerosene?** Yes, I play with both.

## Known limits

- Story mode only. Don't take it online.
- The suit doesn't show with every pair of pants. See [Fixes](#if-something-doesnt-work).
- The grapple line is drawn by VISE, so its drawing is kept on. VISE says that this can turn frame generation off.
- The Bat-Signal only shows at night, about half an hour of game time after sunset, and not in the worst storms.
- There is no counter and no dodge yet. While he strikes, nobody can hurt him.
- Other scripts that pose Jason or move him through the air can clash with this one.

## Going back to an older version

Every version stays on the [Releases page](https://github.com/Christfitness/vice-knight/releases).

1. Close the game.
2. Download the zip of the version you want, and choose **Extract All**.
3. Run its **INSTALL.bat**. It puts that version's files in, and saves the ones it replaces in `_vice-knight-backup` in the LMB folder.

Going back to 1.2.0 leaves the fight's files where they are. That version doesn't use them. The install of 1.2.0 and older needs Python on the PC, and internet for what is missing.

## Uninstall

1. Run **REMOVE-SUIT.bat** for Jason's normal look.
2. In the LMB folder, delete `scripts\batman_grapple_glide.luau`, `scripts\batman_signal.luau`, `scripts\lib\batman_moves.luau`, everything in `scripts\lib` that starts with `batman_fight`, `scripts\batman_fight`, `scripts\batman_sounds`, `mods\stream\batman_gadgets` and `mods\vice_knight_files.dll`.
3. For the wardrobe, press **Win + R**, paste `%LOCALAPPDATA%\Vice Knight\leonida-outfitters-2.3.3`, press Enter and run **Uninstall.bat** there.

## Planned

- The rest of the fight: counter, dodge, a hit counter on the screen, slow motion on the last hit
- A menu in the game for buttons and volumes
- Voice lines

What changed in each version is in the [changelog](CHANGELOG.md).

## Report a bug

1. Run **CHECK.bat**. It finds most problems by itself.
2. Look at [Fixes](#if-something-doesnt-work) and at the [bugs that are already reported](https://github.com/Christfitness/vice-knight/issues).
3. Still broken? [Open a bug report](https://github.com/Christfitness/vice-knight/issues/new?template=bug_report.yml). The form asks for:
   - what you did, and what happened instead
   - what CHECK.bat says
   - your versions of Vice Knight, LMB and VISE, and your other mods
   - `vise.log` from the LMB folder. It shows your Windows user name, so take that out if you want

Ideas are welcome there too.

## Permissions

| | |
| --- | --- |
| Play with it | Yes |
| Change it for yourself | YES |
| Videos, streams and screenshots, also monetized | Yes |
| Upload it again somewhere else, changed or not | No, link to this page |
| Put it in a mod pack or in another mod | Ask me first |
| Sell it, or put it behind a paywall | No |
| Say you made it | No |

## Credits

**Vice Knight is made by Christfitness.**

Thanks to the projects it builds on:

- **MinHook** by Tsuda Kageyu: used in my loader ([BSD license](release/setup/loader/source/MinHook-LICENSE.txt)).
- **VISE** by letilav0: the mod loader and script engine this runs on.
- **Leonida Outfitters** by SirReborn: the wardrobe. It is in this private copy, unchanged, from [its Releases page](https://github.com/SirReborn/leonida-outfitters/releases/tag/v2.3.3). SirReborn asks not to re-upload it, so this copy is never shared or made public.
- **ViceHook** by Ethan Aldrich (0x000NULL): loads the wardrobe.
- **LMB (LARP More Better)**: the runner it was made on.
- **Batman-Arkham-Combat** by Mix and Jam (André Cardoso): the fight moves, and how the fight plays ([project](https://github.com/mixandjam/Batman-Arkham-Combat), [MIT license](release/mod/scripts/lib/batman_fight_credits.txt)). Its animations are from Mixamo (Adobe). Here they are turned into moves for this game.
- **Throw animation:** "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Glide wind:** made from "Flag in the wind 2" by Joseph Sardin, [BigSoundBank.com](https://bigsoundbank.com) (CC0).
- **Dive wind:** uses "Wind Blowing SFX 01" by Dragon Studio on [Pixabay](https://pixabay.com).
- **Grapple and dive wind sounds:** my own picks, for this private preview only. The 1.0.0 release has the versions for sharing.
- **Hit sounds** in the folder `knight`: from the mod "Knight Sounds AO" on Nexus Mods. They are from Batman: Arkham Knight (Rocksteady Studios / WB Games). For this private copy only.
- **The batarang, the Bat-Signal, the spare hit sounds, the pictures of the hits and the other animations** were made for this mod.
- The way the rope pulls and swings was inspired by the "Grapple Swing" mod for Arkham Knight. All code here is new.
- **VicePeds** by FrosttysBots: the importer that puts the suit on Jason. The three changed files in `release/suit/importer-1.0.6` are under its [MIT license](release/suit/importer-1.0.6/LICENSE).
- **Python** by the Python Software Foundation, and **Pillow** by Jeffrey 'Alex' Clark and contributors: they run the installer.

## License

- **My scripts, my sounds, my gadget models and the installer:** Copyright (c) 2026 Christfitness. The full text is in [LICENSE.txt](LICENSE.txt).
- **The three importer files** in `release/suit/importer-1.0.6`: [MIT license](release/suit/importer-1.0.6/LICENSE), by FrosttysBots, with my changes.
- **The fight moves** in `batman_fight_moves.luau` and `batman_fight_air.luau`: from Mix and Jam's project, [MIT license](release/mod/scripts/lib/batman_fight_credits.txt).
- **The Batman suit** and the private sounds, also the folder `knight`: not covered, and not for sharing. The wardrobe isn't for sharing either.
- **The official files** in `release/setup/downloads` keep the licenses of their makers. VISE, ViceHook and VicePeds: MIT. Leonida Outfitters: free to use, not to upload again. The texts are inside the zips, also for the parts they use from others.
- **The small Python** in `release/setup/python`: [PSF license](release/setup/python/LICENSE.txt). **Pillow** in it: [MIT-CMU license](release/setup/python/Lib/site-packages/pillow-13.0.0.dist-info/licenses/LICENSE).

## Legal

This is a free fan mod. It is not made, approved or supported by DC, Warner Bros., Rocksteady, Rockstar Games or Take-Two. Batman, the suit's design and GTA belong to their owners. Use it at your own risk.
