# Vice Knight

**A Batman-inspired gadget mod for GTA VI**

**Made by [Christfitness](https://github.com/Christfitness)**

Grapple across Vice City, glide on your cape, dive off skyscrapers, throw batarangs, and light up the Bat-Signal at night. Story mode only.

**Version 1.0.0**

## [⬇ Download Vice Knight 1.0.0](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.0.0.zip)

[Install](#install) · [Controls](#controls) · [Settings](#settings) · [Fixes](#if-something-doesnt-work) · [Permissions](#permissions)

All versions are on the [Releases page](https://github.com/Christfitness/vice-knight/releases).

Read [what you need](#what-you-need) first.

## What it does

- **Grapple:** fires a hook at the building or street you look at and pulls you there. Hold the boost to get launched off the end of the line, straight into a glide.
- **Glide:** real lift, steering, diving and pulling up. The cape opens into wings and flaps with your speed.
- **Dive:** let go of the cape and Jason falls head first, with wind and speed streaks. He comes round and lands on his feet.
- **Batarang:** works on foot, gliding or falling. It curves toward people, knocks them down and sticks in walls. Blue trail included.
- **Bat-Signal:** one signal over downtown, only at night, visible across the map.
- **Sounds:** grapple, glide wind and dive wind. Only one plays at a time.
- **Walking cape sway:** silent, and it follows how he really moves.

**About the cape:** the mod works with any outfit, but the wings only show on a suit rigged for them. The download doesn't include a suit.

## What you need

You need all of these. The mod does nothing without them.

| Need | Version | Where |
| --- | --- | --- |
| Grand Theft Auto VI | Xbox Series build **1.0.2.1**, your own legal copy | not included, please don't ask |
| A PC runner | Tested on **LMB (LARP More Better) 0.9.1** | https://github.com/larp-more-better/larp-more-better |
| **VISE** mod loader | **0.9.10 or newer**, with `vise-luau.asi` and `vise-vfs.asi` | https://github.com/letilav0/VISE/releases |
| An Xbox controller or a keyboard | | |

**You don't need** Kerosene, ViceHook, a trainer or a mod menu.

### Read this if your antivirus reacts

This mod contains no programs, only scripts, sounds and models. But VISE has one file, `vise-luau.asi`, that runs all scripts, and Windows Defender has been removing the one from **VISE 1.1.0** (see [VISE issue 545](https://github.com/letilav0/VISE/issues/545)). If that happens, nothing in this mod works.

What I use: VISE 1.1.0, with only `vise-luau.asi` taken from the official [VISE 0.9.10](https://github.com/letilav0/VISE/releases/tag/v0.9.10) download. Using VISE 0.9.10 completely should work too. Please don't turn your antivirus off for a mod.

## Install

1. Close the game.
2. Find the folder that has `vise_core.dll` in it. On LMB 0.9.1 that is `%LOCALAPPDATA%\larp-more-better` (paste it into the Explorer address bar).
3. Download [Vice-Knight-1.0.0.zip](https://github.com/Christfitness/vice-knight/releases/latest/download/Vice-Knight-1.0.0.zip), open it and drag the `scripts` and `mods` folders into that folder. Say yes to merging folders.
4. Start the game and load a **story mode** save as Jason.
5. Tap **D-pad left twice** while looking at a building.

The result should look like this:

```
larp-more-better\
  vise_core.dll
  plugins\vise-luau.asi
  plugins\vise-vfs.asi
  scripts\batman_grapple_glide.luau
  scripts\batman_signal.luau
  scripts\lib\batman_moves.luau
  scripts\batman_sounds\   (3 sounds)
  mods\stream\batman_gadgets\addon\   (14 files)
```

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

## Known limits

- Story mode only. Don't take it online.
- Tested on one PC, with LMB 0.9.1 and an Xbox controller. Other runners may work but are untested.
- Made and tested with a Batman suit on Jason. Other outfits are less tested.
- Other scripts that pose Jason or move him through the air can clash with this one.
- The Bat-Signal only shows at night, about half an hour of game time after sunset.

## If something doesn't work

Open `vise.log` in the same folder as `vise_core.dll` and search for:

| You see | It means |
| --- | --- |
| `Vice Knight 1.0.0 loaded` | the mod is running |
| nothing about `bat-grapple` | the scripts are in the wrong folder, or `vise-luau.asi` is missing |
| `vise-luau.asi` with `error 225` | your antivirus removed that file, see above |
| `moves: ...` or `moves NOT FOUND` | `scripts\lib\batman_moves.luau` is missing |
| `batarang: the game doesn't know the model` | the `mods\stream\batman_gadgets` folder is missing |
| `the game doesn't know this model yet` | the Bat-Signal files are new: close the game and start it once more |

When you report a bug, please add your `vise.log`, your runner and its version.

## Uninstall

Close the game and delete these. Nothing in the game itself is changed.

- `scripts\batman_grapple_glide.luau`
- `scripts\batman_signal.luau`
- `scripts\lib\batman_moves.luau`
- `scripts\batman_sounds`
- `mods\stream\batman_gadgets`

## Credits

**Vice Knight is made by Christfitness.**

**Batman suit modeled by Christfitness.** Do not re-upload without permission. See [the suit's license](suit/fan%20recreation%20of%20batman%20suit-LICENSE.txt). The model is in the [`suit`](suit) folder and is not part of the mod download.

Thanks to the projects it builds on:

- **VISE** by letilav0: the mod loader and script engine this runs on.
- **LMB (LARP More Better)**: the runner it was made on.
- **Throw animation:** "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Glide wind:** made from "Flag in the wind 2" by Joseph Sardin, [BigSoundBank.com](https://bigsoundbank.com) (CC0).
- **Dive wind:** made from "Wind Blowing SFX 01" by Dragon Studio on [Pixabay](https://pixabay.com), reworked and mixed with other sounds.
- **Grapple sound, batarang, Bat-Signal and the other animations** were made for this mod.
- The way the rope pulls and swings was inspired by the "Grapple Swing" mod for Arkham Knight. All code here is new.

## Permissions

You may download it, play with it and change it for yourself. Please don't re-upload it, sell it or put it in a mod pack without asking me first. Link to this page instead. Videos and screenshots are welcome, also monetized ones. The full text is in [LICENSE.txt](LICENSE.txt).

## Legal

This is a free fan mod. It is not made, approved or supported by DC, Warner Bros., Rocksteady, Rockstar Games or Take-Two. Batman and GTA belong to their owners. It contains no part of the game's program, and the scripts, sounds and gadgets contain nothing taken from the Arkham games. The Batman suit in the `suit` folder is a fan recreation that Christfitness modeled from scratch, using the Batman: Arkham suit as reference.
