# How I pack a release

These rules count for every release from now on, starting with 1.3.0. Renewed for 1.4.0.

## 1. It is private

The repo is private and stays private. The releases are for my own PCs.

## 2. Every release holds everything

One zip, ready to install and play. Nothing is downloaded during the install, and nothing is left for later. In it:

- **The mod as it is on my main PC:** every script and `scripts\lib`, the pictures, the gadget models, both Batmobiles with their data files, and all sounds: `batman_sounds` with `knight`, `batman_voice`, `batmobile`, `batmobile_booster`
- **Both suits:** the models, `suits.json` and the changed importer files, in `suits`
- **My menu settings,** in `settings`, and the older suit files, in `extras`
- **INSTALL.bat**, **CHECK.bat**, **REMOVE-SUIT.bat**, **REMOVE-MOD.bat**, **SUIT-BACK.bat**, **SUIT-SMALLER-PICTURES.bat** and **README.txt**
- **The wardrobe:** Leonida Outfitters, in `setup\downloads`
- **VISE** and **ViceHook**, in `setup\downloads`
- **The suit builder:** the building tools of VicePeds Importer, in `setup\downloads`, and my loader in `setup\loader`
- **Python with Pillow**, in `setup\python`

The files in `setup\downloads` are the official ones, unchanged.

**Not in it:** the game and LMB. Those are already on the PC.

## 3. Before a release

- [ ] Copy the mod fresh from my main PC and compare it file by file. Nothing missing, nothing old. Not in it: emptied test files, `lib\batman_suits_installed.luau` (the suit setup writes it), and `mods\vice_knight_files.dll` (it lies in `setup\loader`)
- [ ] Update the version, the guide (`README.md` and `release/README.txt`) and the changelog
- [ ] Renew `release/setup/checksums.txt`, as the last change. It lists every file in `release` except itself, also `README.txt`. One wrong line and INSTALL.bat stops
- [ ] Make the zip from the `release` folder
- [ ] Install from the zip on a clean PC, without internet and without Python: INSTALL.bat ends with **ALL DONE**, and CHECK.bat says **OK** on every line
- [ ] Install it over the version before
- [ ] Go back to the version before: REMOVE-MOD.bat, then that version's zip
- [ ] Put the zip on the release page, with its SHA-256 in the notes
- [ ] Download the zip from the release page again and compare its SHA-256

If one of these fails, the release isn't done.

## 4. Never public, never shared

- **The Classic suit** is from Batman: Arkham City, and so is the face of the 1970s suit. Not mine to share. The rest of the 1970s suit is my own model
- **His voice** in `batman_voice` is from Batman: Arkham Knight, recorded by TheLegend27
- **Both Batmobiles** are converted from GTA V mods by esrohraw and kazuki. The first model is Rocksteady's, the second Sersorroza's
- **`lights_and_vehicleinfo.zmt` and `vehiclehandling.zmt`** are the game's own lists with my entries
- **The hit sounds** in `knight` are from Batman: Arkham Knight, by way of a mod on Nexus Mods
- **The wardrobe** is by SirReborn, who asks not to re-upload it

That counts for the repo, the zip and every single file of these.
