# Vice Knight

**A Batman-inspired gadget mod for GTA VI, with the suit**

**Made by [Christfitness](https://github.com/Christfitness)**

Private copy for my own PCs. Please don't share it.

## Install on a PC

You need two things on that PC first: the game (Xbox Series build **1.0.2.1**) and **LMB 0.9.1**. Start the game once with LMB, then close it.

1. On this page, click the green **Code** button, then **Download ZIP**.
2. Right-click the zip and choose **Extract All**.
3. Double-click **INSTALL.bat** and answer **y**.
4. When it says **ALL DONE**, start the game and load a **story** save as Jason.

That's all. The installer finds the game and LMB, puts in the mod, and builds the suit onto Jason. That last part takes a few minutes and needs about 7 GB of free space.

If something is missing, it lists it and asks before it downloads: Python with Pillow, [VISE](https://github.com/letilav0/VISE/releases) and the [VicePeds Importer 1.0.6](https://github.com/FrosttysBots/VicePeds/releases/tag/v1.0.6). They come from their official pages, and VISE and the importer are checked before they're used. Zips that are already in your Downloads folder are used from there.

**Update:** download the zip again and run INSTALL.bat again. Files it replaces are saved in `_vice-knight-backup` in the LMB folder.

**Normal Jason again:** run **REMOVE-SUIT.bat**.

**Only the mod, without the suit:** run `INSTALL.bat mod`.

## What it does

- **Grapple:** fires a hook at the building or street you look at and pulls you there. Hold the boost to get launched off the end of the line, straight into a glide.
- **Glide:** real lift, steering, diving and pulling up. The cape opens into wings and flaps with your speed.
- **Dive:** let go of the cape and Jason falls head first, with wind and speed streaks. He comes round and lands on his feet.
- **Batarang:** works on foot, gliding or falling. It curves toward people, knocks them down and sticks in walls. Blue trail included.
- **Bat-Signal:** one signal over downtown, only at night, visible across the map.
- **Sounds:** grapple, glide wind and dive wind. Only one plays at a time.
- **Walking cape sway:** silent, and it follows how he really moves.

## Controls

| Action | Controller | Keyboard |
| --- | --- | --- |
| Grapple | D-pad left twice | G |
| Boost on the line | hold X | hold Space |
| Let go of the line | D-pad left once | G |
| Swing instead of being pulled | let the stick go after firing, then pull it back | S |
| Glide | hold X in the air | hold Space in the air |
| Steer, dive, pull up | left stick | W A S D |
| Free-fall dive | let go of X in the air | let go of Space |
| Batarang | D-pad right twice | B |
| Glide without holding a button | | Page Up |
| Move the Bat-Signal to your map pin (no pin: back downtown) | | Page Down |
| Batarang test display | | End |
| Grapple, glide and batarang off and on (not the Bat-Signal) | | F9 |

## Settings

There is no menu yet. Open `batman_grapple_glide.luau` or `batman_signal.luau` in Notepad: the settings are at the top, each with a short explanation. Save the file and the change is live, even while the game runs.

Want your own sounds? Replace the `.wav` files in `scripts\batman_sounds`. If your wind file has another length, change `WIND_SECONDS` or `SECONDS` at the top of the script too.

## If something doesn't work

| You see | Do this |
| --- | --- |
| Windows says it doesn't know INSTALL.bat | It's my own file. Click **More info**, then **Run anyway** |
| "LMB isn't in the usual place" | Drag the folder with `larp.exe` onto the window and press Enter |
| The mod is there, but Jason isn't in the suit | Run INSTALL.bat again and read the line after **Suit** |
| No Bat-Signal at night the first time | Its files are new to the game: close the game and start it once more |
| The suit is there, but no grapple or glide | Look for `Vice Knight 1.0.0 loaded` in `vise.log` in the LMB folder. If it isn't there, see below |

### If Windows removes a file

Windows Defender has been removing `vise-luau.asi` from **VISE 1.1.0** ([VISE issue 545](https://github.com/letilav0/VISE/issues/545)). Without that file nothing in the mod works. The installer uses the one from the official VISE 0.9.10 download, which is what my main PC runs. If VISE was updated and the mod stopped working, run INSTALL.bat again. Don't turn the antivirus off.

## Known limits

- Story mode only. Don't take it online.
- The Bat-Signal only shows at night, about half an hour of game time after sunset.
- Other scripts that pose Jason or move him through the air can clash with this one.

## What's in here

| | |
| --- | --- |
| `INSTALL.bat`, `REMOVE-SUIT.bat`, `tools` | the installer |
| `mod` | the scripts, sounds and gadget models |
| `suit` | the converted suit, and three changed importer files for the winged cape |

## Credits

**Vice Knight is made by Christfitness.**

Thanks to the projects it builds on:

- **VISE** by letilav0: the mod loader and script engine this runs on.
- **LMB (LARP More Better)**: the runner it was made on.
- **Throw animation:** "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Glide wind:** made from "Flag in the wind 2" by Joseph Sardin, [BigSoundBank.com](https://bigsoundbank.com) (CC0).
- **Dive wind:** made from "Wind Blowing SFX 01" by Dragon Studio on [Pixabay](https://pixabay.com), reworked and mixed with other sounds.
- **Grapple sound, batarang, Bat-Signal and the other animations** were made for this mod.
- The way the rope pulls and swings was inspired by the "Grapple Swing" mod for Arkham Knight. All code here is new.

- **VicePeds** by FrosttysBots: the importer that puts the suit on Jason. The three changed files in `suit/importer-1.0.6` are under its [MIT license](suit/importer-1.0.6/LICENSE).

## Legal

A free fan mod for my own use. It is not made, approved or supported by DC, Warner Bros., Rocksteady, Rockstar Games or Take-Two. Batman, the suit's design and GTA belong to their owners. The suit is for my own PCs only and is not covered by [LICENSE.txt](LICENSE.txt), which is about my scripts, sounds and gadgets.
