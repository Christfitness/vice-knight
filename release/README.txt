VICE KNIGHT 1.3.0
A Batman-inspired gadget mod for GTA VI, with the suit
Made by Christfitness

Private copy for my own PCs, please don't share it. Story mode only.


WHAT IT DOES
============

- Grapple: fires a hook at the building or street you look at and pulls you there. Hold the boost to
  get launched off the end of the line, straight into a glide.
- Glide: real lift, steering, diving and pulling up. The cape opens into wings and flaps with your
  speed.
- Dive: let go of the cape and Jason falls head first, with wind and speed streaks. He comes round
  and lands on his feet.
- Batarang: works on foot, gliding or falling. It curves toward people, knocks them down and sticks
  in walls. Blue trail included.
- Fight: punches, kicks and long leaps from one person to the next, one button. Everybody reacts to
  every hit, a thin bar shows what they have left, and the last hit knocks them out. Nobody is
  killed.
- Bat-Signal: one signal over downtown, only at night, visible across the map. It gets weaker in
  rain and fog, and goes out in the worst storms.
- Sounds: grapple, glide wind, dive wind, and the hits in a fight.
- Batman suit: on Jason, with a cape that opens into wings.
- Wardrobe: Leonida Outfitters by SirReborn, with its own row in the pause menu. It comes with this
  download, and INSTALL.bat puts it in.
- Walking cape: it folds, swings with his steps and settles when he stops. It makes no sound.


WHAT YOU NEED
=============

  Need  -  Version  -  Who brings it
  Grand Theft Auto VI  -  Xbox Series build 1.0.2.1  -  me
  LMB (LARP More Better)  -  0.9.1, game started once with it  -  me, from its page
      (https://github.com/larp-more-better/larp-more-better)
  Xbox controller or keyboard  -  me
  About 10 GB of free space  -  for the install  -  me
  VISE  -  1.1.0, with vise-luau.asi from 0.9.10  -  in the download, the official files
      from its page (https://github.com/letilav0/VISE/releases)
  Leonida Outfitters, the wardrobe  -  2.3.3  -  in the download, the official file from its page
      (https://github.com/SirReborn/leonida-outfitters/releases/tag/v2.3.3)
  ViceHook, loads the wardrobe  -  0.33.0  -  in the download, the official file from its page
      (https://github.com/0x000NULL/vicehook/releases/tag/v0.33.0). It only goes in if there is none
      yet
  VicePeds Importer, puts the suit on Jason  -  1.0.6, only its building tools  -  in the download,
      unchanged from its page (https://github.com/FrosttysBots/VicePeds/releases/tag/v1.0.6)
  Python with Pillow, runs the installer  -  3.12 with 13.0.0  -  in the download. It runs from its
      folder and isn't installed on the PC

Not needed: internet for the install, Python on the PC, Kerosene, a trainer or a mod menu.

Versions that work together: LMB 0.9.1, VISE 1.1.0 with vise-luau.asi from 0.9.10, VicePeds
Importer 1.0.6, Leonida Outfitters 2.3.3 and ViceHook 0.33.0. Kerosene 0.15.0 works beside it, but
isn't needed.


WHAT COMES WITH IT
==================

  File  -  What it does
  INSTALL.bat  -  puts in everything, without internet. Run it again to update
  CHECK.bat  -  only looks: is the download whole, and what is still missing on this PC?
  REMOVE-SUIT.bat  -  Jason's normal look again
  README.txt  -  this guide, for when there's no internet
  suit\BatmanClassic-v11.glb  -  the Batman suit for Jason: model, textures, skeleton and cape in
      one file
  suit\suit.json  -  tells the installer the suit's name and place
  suit\importer-1.0.6  -  three changed importer files, so the cape can open into wings
  mod\scripts\batman_grapple_glide.luau  -  the main script: grapple, glide, dive, batarang, cape
      and sounds. It also starts the fight
  mod\scripts\batman_signal.luau  -  the Bat-Signal
  mod\scripts\lib\batman_moves.luau  -  his moves for the throw and the grapple shot
  mod\scripts\lib\batman_fight*.luau  -  the fight: 4 files, and batman_fight_credits.txt
  mod\scripts\batman_fight  -  8 small pictures for the hits: burst, glow, ring, dust
  mod\scripts\batman_sounds  -  13 sounds: grapple, cape wind, dive wind, and 10 spare ones
      for the fight
  mod\scripts\batman_sounds\knight  -  56 hit sounds for the fight, the ones I play with
  mod\mods\stream\batman_gadgets  -  14 files: the batarang and Bat-Signal models
  setup  -  the installer, VISE's settings and the list of checksums
  setup\loader  -  a small loader I made, so LMB can read the suit's file. Its source is beside it
  setup\downloads  -  5 zips, the official files unchanged: VISE 1.1.0, VISE 0.9.10 (for
      vise-luau.asi), ViceHook 0.33.0, Leonida Outfitters 2.3.3 and the building tools of VicePeds
      Importer 1.0.6. INSTALL.bat opens them by itself
  setup\python  -  a small Python 3.12 with Pillow 13.0.0, only for the installer

The release folder works on its own. It can be moved or copied anywhere, as long as it stays whole.
Only the game and LMB are not in it.

These parts keep the licenses of their makers, and the texts are in the files: VISE, ViceHook and
VicePeds MIT, Python PSF, Pillow MIT-CMU. SirReborn asks not to re-upload Leonida Outfitters, so
this copy is never shared or made public.


INSTALL
=======

1. Have the game and LMB on the PC. Start the game once with LMB, then close it.
2. Download Vice-Knight-1.3.0.zip, about 175 MB. Everything is in it.
3. Right-click the zip and choose Extract All.
4. Double-click INSTALL.bat. It needs no internet and no Python on the PC.
5. When it says ALL DONE, start the game with LMB and load a story save as Jason.

The installer finds the game and LMB, puts in VISE and the mod, runs the wardrobe's own installer
and answers its questions, and builds the suit onto Jason. The wardrobe and the suit take a few
minutes each.

Everything it puts in comes from the unzipped folder. The game and LMB are not in it, and their
files stay as they are. The mod goes into LMB's scripts and mods folders, VISE goes beside larp.exe,
and the suit is a separate copy in mods\rpf. The wardrobe adds a folder of its own to the game,
pack\wardrobe000. Files that get replaced are saved in _vice-knight-backup in the LMB folder.


CHECKLIST FOR A NEW PC
======================

[ ] The game starts with LMB, without the mod
[ ] CHECK.bat says OK: every file is there and whole
[ ] INSTALL.bat ends with ALL DONE
[ ] CHECK.bat says OK on every line
[ ] In the game: Jason wears the suit. If not, change his pants: some pairs hide it
[ ] D-pad left twice at a building: the grapple pulls him there, on a line you can see
[ ] Hold X in the air: the cape opens and he glides, with wind sound
[ ] D-pad right twice: he throws a batarang
[ ] X beside somebody: he strikes, they stagger, and the third or fourth hit knocks them out
[ ] At night: one Bat-Signal over downtown
[ ] Pause menu: there is a Wardrobe Studio row


HOW TO USE IT
=============

Everything works in story mode as Jason, on foot or in the air. Not in cars and not in the water.

Grappling hook
--------------

1. Look at a building or a street, so it's in the middle of the screen. It reaches about 110 meters
   (360 feet).
2. Press D-pad left twice, quickly (keyboard: G). The hook fires and pulls him in. On a building he
   climbs onto the roof.

While he's on the line:

- Fly off the end: hold X (Space). It pulls harder, throws him up and forward at the top, and goes
  straight into a glide while you keep holding.
- Let go early: press D-pad left once (G). He keeps his speed.
- Swing: let go of the left stick after firing, then pull it back (S). He swings and isn't pulled
  in. Press X (Space) to throw him off the swing.
- Swing out to the side: left stick left or right (A, D).

If it says Nothing in range, get closer or aim at a wall.

Flying (gliding)
----------------

1. Get high: grapple onto a roof, then jump or walk off.
2. In the air, hold X (Space). The cape opens into wings.
3. Steer with the left stick (W A S D): left and right to turn, forward to go down and get faster,
   back to pull up and climb.
4. Let go of X near the ground, or just fly low. He slows down and lands on his feet.

To stay up longer: go down to get speed, then pull back to climb. When he's too slow, he can't
climb.

The best way to cross the city: grapple a building, hold X the whole time, glide, and grapple the
next one before you get low.

Diving
------

Let go of X in the air. He falls head first with the cape behind him, and comes round onto his feet
just above the ground. Hold X again to open the cape, or grapple out of the fall. The left stick
steers.

Batarang
--------

Press D-pad right twice, quickly (keyboard: B), on foot, gliding or falling. It goes to the middle
of the screen, or to a person close to it. It knocks people down and sticks in walls for a while. It
reaches about 80 meters.

Fighting
--------

1. Walk up to somebody, until they are about 3 meters (10 feet) in front of you.
2. Press X (keyboard: R). He strikes. With nobody that close, X is the jump as always.
3. Keep pressing X. Point the left stick at the next person, and he leaps over to them, up to 7
   meters (23 feet) away. Without the stick he takes the closest one.

You can press X again while a strike is still running: it comes right after it. Three or four hits
knock somebody out. They stay down for up to 10 minutes. The fight ends by itself when nobody is
near.

Bat-Signal
----------

It comes on by itself about half an hour of game time after sunset and goes out before sunrise. To
move it, put a blue pin on the map and press Page Down. Press Page Down without a pin to put it back
downtown.

In rain and fog it is weaker. In a tropical storm or a hurricane it goes out, and comes back when it
clears.


CONTROLS
========

  Action  -  Controller  -  Keyboard
  Grapple  -  D-pad left twice  -  G
  Get thrown into a glide at the end of the line  -  hold X  -  hold Space
  Let go of the line  -  D-pad left once  -  G
  Swing  -  left stick back, after letting it go  -  S
  Glide  -  hold X in the air  -  hold Space in the air
  Steer, go down, pull up  -  left stick  -  W A S D
  Dive  -  let go of X in the air  -  let go of Space
  Batarang  -  D-pad right twice  -  B
  Strike  -  X, close to somebody  -  R
  Choose who is next  -  left stick  -  W A S D
  Glide without holding a button  -  Page Up
  Move the Bat-Signal to the blue pin  -  Page Down
  Batarang test display  -  End
  Grapple, glide and batarang off and on  -  F9


SETTINGS
========

There is no menu yet. Open batman_grapple_glide.luau or batman_signal.luau in Notepad: the settings
are at the top, each with a short explanation. Save the file and the change is live, even while the
game runs.

- How fast the fight is, how much a hit does, the bar: lib\batman_fight.luau (SPEED, PUNCHES, KICKS,
  FLIGHT, DAMAGE, BAR)
- Sparks, light, dust and the volume of the hits: lib\batman_fight_impact.luau (BURST, SPARKS,
  LIGHT, DUST, VOLUME, SWOOSH)
- How much the cape moves on foot: batman_grapple_glide.luau (CAPE_WALK, CAPE_FOLDS)
- The Bat-Signal in bad weather: batman_signal.luau (RAIN_DIM and the list WEATHER)

Want your own sounds? Replace the .wav files in scripts\batman_sounds. If your wind file has another
length, change WIND_SECONDS or SECONDS at the top of the script too.


IF SOMETHING DOESN'T WORK
=========================

  You see  -  Do this
  Windows says it doesn't know INSTALL.bat  -  It's my own file. Click More info, then Run anyway
  "This download isn't whole"  -  Download the zip again and extract all of it into a new folder. If
      the same file is missing again, look in the protection history of Windows Security
  "The Python that comes with this is missing or damaged"  -  Answer n, download the zip again and
      extract all of it into a new folder. If it says so again, answer y: then it installs a normal
      Python, and that needs internet
  "LMB isn't in the usual place"  -  Drag the folder with larp.exe onto the window and press Enter
  Anything is missing  -  Run CHECK.bat. It says what
  The mod is there, but Jason isn't in the suit  -  Run INSTALL.bat again and read the line after
      Suit
  Jason isn't in the suit after ALL DONE  -  Change his pants. Some pairs hide the suit
  The grapple works, but there is no line  -  In vise.ini, in the LMB folder, it has to say
      frame_gen_compat = off
  "everything is in except the wardrobe"  -  You can play. Run INSTALL.bat again to try the
      wardrobe once more. The reason is in the line that starts with Wardrobe
  INSTALL.bat shows a question from the wardrobe's installer  -  Another mod changed the same
      files. Read what it says and answer, or answer n to leave the wardrobe out
  No Bat-Signal at night the first time  -  Its files are new to the game: close the game and
      start it once more
  X makes him jump, not strike  -  Get closer: somebody has to be about 3 meters in front of him
  The hits sound thin, or vise.log says "can't play batman_sounds/knight"  -  The folder knight is
      missing in scripts\batman_sounds. Run INSTALL.bat again
  The suit is there, but no grapple or glide  -  Look for Vice Knight 1.3.0 loaded in vise.log in
      the LMB folder. If it isn't there, see below

If Windows removes a file
-------------------------

Windows Defender has been removing vise-luau.asi from VISE 1.1.0 (VISE issue 545
(https://github.com/letilav0/VISE/issues/545)). Without that file nothing in the mod works. The
installer uses the one from the official VISE 0.9.10, which comes with this download and is what my
main PC runs. If VISE was updated and the mod stopped working, run INSTALL.bat again. Don't turn the
antivirus off.


KNOWN LIMITS
============

- Story mode only. Don't take it online.
- The grapple line is drawn by VISE, so its drawing is kept on. VISE says that this can turn frame
  generation off.
- The Bat-Signal only shows at night, about half an hour of game time after sunset, and not in the
  worst storms.
- There is no counter and no dodge yet. While he strikes, nobody can hurt him.
- Other scripts that pose Jason or move him through the air can clash with this one.


GOING BACK TO AN OLDER VERSION
==============================

Every version stays on the Releases page
(https://github.com/Christfitness/vice-knight/releases).

1. Close the game.
2. Download the zip of the version you want, and choose Extract All.
3. Run its INSTALL.bat. It puts that version's files in, and saves the ones it replaces in
   _vice-knight-backup in the LMB folder.

Going back to 1.2.0 leaves the fight's files where they are. That version doesn't use them.
The install of 1.2.0 and older needs Python on the PC, and internet for what is missing.


UNINSTALL
=========

1. Run REMOVE-SUIT.bat for Jason's normal look.
2. In the LMB folder, delete scripts\batman_grapple_glide.luau, scripts\batman_signal.luau,
   scripts\lib\batman_moves.luau, everything in scripts\lib that starts with batman_fight,
   scripts\batman_fight, scripts\batman_sounds, mods\stream\batman_gadgets and
   mods\vice_knight_files.dll.
3. For the wardrobe, press Win + R, paste %LOCALAPPDATA%\Vice Knight\leonida-outfitters-2.3.3,
   press Enter and run Uninstall.bat there.
