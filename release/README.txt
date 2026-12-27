VICE KNIGHT 1.2.0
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
- Bat-Signal: one signal over downtown, only at night, visible across the map.
- Sounds: grapple, glide wind and dive wind. Only one plays at a time.
- Batman suit: on Jason, with a cape that opens into wings.
- Wardrobe: Leonida Outfitters by SirReborn, with its own row in the pause menu. INSTALL.bat gets it
  from its official page.
- Walking cape sway: silent, and it follows how he really moves.


WHAT YOU NEED
=============

  Need  -  Version  -  Who brings it
  Grand Theft Auto VI  -  Xbox Series build 1.0.2.1  -  me
  LMB (LARP More Better)  -  0.9.1, game started once with it  -  me, from its page
      (https://github.com/larp-more-better/larp-more-better)
  Xbox controller or keyboard  -  me
  Internet, about 10 GB of free space  -  only for the install  -  me
  VISE  -  1.1.0, with vise-luau.asi from 0.9.10  -  INSTALL.bat, from its page
      (https://github.com/letilav0/VISE/releases)
  Leonida Outfitters, the wardrobe  -  2.3.3  -  INSTALL.bat, from its page
      (https://github.com/SirReborn/leonida-outfitters/releases/tag/v2.3.3)
  ViceHook, loads the wardrobe  -  0.33.0  -  INSTALL.bat, from its page, if there is none yet
      (https://github.com/0x000NULL/vicehook/releases/tag/v0.33.0)
  VicePeds Importer  -  1.0.6  -  INSTALL.bat, from its page
      (https://github.com/FrosttysBots/VicePeds/releases/tag/v1.0.6)
  Python with Pillow  -  3.10 or newer  -  INSTALL.bat asks, if it's missing

Not needed: Kerosene, a trainer or a mod menu.

Versions that work together: LMB 0.9.1, VISE 1.1.0 with vise-luau.asi from 0.9.10, VicePeds
Importer 1.0.6, Leonida Outfitters 2.3.3 and ViceHook 0.33.0. Kerosene 0.15.0 works beside it, but
isn't needed.


WHAT COMES WITH IT
==================

  File  -  What it does
  INSTALL.bat  -  puts in everything. Run it again to update
  CHECK.bat  -  only looks: is the download whole, and what is still missing on this PC?
  REMOVE-SUIT.bat  -  Jason's normal look again
  README.txt  -  this guide, for when there's no internet
  suit\BatmanClassic-v11.glb  -  the Batman suit for Jason: model, textures, skeleton and cape in
      one file
  suit\suit.json  -  tells the installer the suit's name and place
  suit\importer-1.0.6  -  three changed importer files, so the cape can open into wings
  mod\scripts\batman_grapple_glide.luau  -  the main script: grapple, glide, dive, batarang, cape
      and sounds
  mod\scripts\batman_signal.luau  -  the Bat-Signal
  mod\scripts\lib\batman_moves.luau  -  his moves for the throw and the grapple shot
  mod\scripts\batman_sounds  -  3 sounds: grapple, cape wind, dive wind
  mod\mods\stream\batman_gadgets  -  14 files: the batarang and Bat-Signal models
  setup  -  the installer, VISE's settings and the list of checksums
  setup\loader  -  a small loader I made, so LMB can read the suit's file. Its source is beside it

The release folder works on its own. It can be moved or copied anywhere, as long as it stays whole.


INSTALL
=======

1. Have the game and LMB on the PC. Start the game once with LMB, then close it.
2. Download Vice-Knight-1.2.0.zip.
3. Right-click the zip and choose Extract All.
4. Double-click INSTALL.bat. If it asks to download something, answer y.
5. When it says ALL DONE, start the game with LMB and load a story save as Jason.

The installer finds the game and LMB, puts in VISE and the mod, runs the wardrobe's own installer
and answers its questions, and builds the suit onto Jason. The wardrobe and the suit take a few
minutes each.

The game and LMB are never downloaded, and their files stay as they are. The mod goes into LMB's
scripts and mods folders, VISE goes beside larp.exe, and the suit is a separate copy in mods\rpf.
The wardrobe adds a folder of its own to the game, pack\wardrobe000. Files that get replaced are
saved in _vice-knight-backup in the LMB folder.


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

Bat-Signal
----------

It comes on by itself about half an hour of game time after sunset and goes out before sunrise. To
move it, put a blue pin on the map and press Page Down. Press Page Down without a pin to put it back
downtown.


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
  Glide without holding a button  -  Page Up
  Move the Bat-Signal to the blue pin  -  Page Down
  Batarang test display  -  End
  Grapple, glide and batarang off and on  -  F9


SETTINGS
========

There is no menu yet. Open batman_grapple_glide.luau or batman_signal.luau in Notepad: the settings
are at the top, each with a short explanation. Save the file and the change is live, even while the
game runs.

Want your own sounds? Replace the .wav files in scripts\batman_sounds. If your wind file has another
length, change WIND_SECONDS or SECONDS at the top of the script too.


IF SOMETHING DOESN'T WORK
=========================

  You see  -  Do this
  Windows says it doesn't know INSTALL.bat  -  It's my own file. Click More info, then Run anyway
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
  The suit is there, but no grapple or glide  -  Look for Vice Knight 1.2.0 loaded in vise.log in
      the LMB folder. If it isn't there, see below

If Windows removes a file
-------------------------

Windows Defender has been removing vise-luau.asi from VISE 1.1.0 (VISE issue 545
(https://github.com/letilav0/VISE/issues/545)). Without that file nothing in the mod works. The
installer uses the one from the official VISE 0.9.10 download, which is what my main PC runs. If
VISE was updated and the mod stopped working, run INSTALL.bat again. Don't turn the antivirus off.


KNOWN LIMITS
============

- Story mode only. Don't take it online.
- The grapple line is drawn by VISE, so its drawing is kept on. VISE says that this can turn frame
  generation off.
- The Bat-Signal only shows at night, about half an hour of game time after sunset.
- Other scripts that pose Jason or move him through the air can clash with this one.


UNINSTALL
=========

1. Run REMOVE-SUIT.bat for Jason's normal look.
2. In the LMB folder, delete scripts\batman_grapple_glide.luau, scripts\batman_signal.luau,
   scripts\lib\batman_moves.luau, scripts\batman_sounds, mods\stream\batman_gadgets and
   mods\vice_knight_files.dll.
3. For the wardrobe, press Win + R, paste %LOCALAPPDATA%\Vice Knight\leonida-outfitters-2.3.3,
   press Enter and run Uninstall.bat there.
