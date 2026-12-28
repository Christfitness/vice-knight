# How I pack a release

These rules count for every release from now on, starting with 1.3.0.

## 1. It is private

The repo is private and stays private. The releases are for my own PCs.

## 2. Every release holds everything

One zip, ready to install and play. Nothing is downloaded during the install, and nothing is left for later. In it:

- **The mod as it is on my main PC:** the scripts, `scripts\lib`, the pictures of the hits, the gadget models, and all sounds, also the folder `batman_sounds\knight`
- **The suit:** the model, `suit.json` and the changed importer files
- **INSTALL.bat**, **CHECK.bat**, **REMOVE-SUIT.bat** and **README.txt**
- **The wardrobe:** Leonida Outfitters, in `setup\downloads`
- **VISE** and **ViceHook**, in `setup\downloads`
- **The suit builder:** the building tools of VicePeds Importer, in `setup\downloads`, and my loader in `setup\loader`
- **Python with Pillow**, in `setup\python`

The files in `setup\downloads` are the official ones, unchanged.

**Not in it:** the game and LMB. Those are already on the PC.

## 3. Before a release

- [ ] Compare the `release` folder with my main PC, file by file. Nothing missing, nothing old
- [ ] Update the version, the guide (`README.md` and `release/README.txt`) and the changelog
- [ ] Renew `release/setup/checksums.txt`, as the last change. It lists every file in `release` except itself, also `README.txt`. One wrong line and INSTALL.bat stops
- [ ] Make the zip from the `release` folder
- [ ] Install from the zip on a clean PC, without internet and without Python: INSTALL.bat ends with **ALL DONE**, and CHECK.bat says **OK** on every line
- [ ] Install it over the version before
- [ ] Go back to the version before, with that version's zip
- [ ] Put the zip on the release page, with its SHA-256 in the notes
- [ ] Download the zip from the release page again and compare its SHA-256

If one of these fails, the release isn't done.

## 4. Never public, never shared

- **The suit** is Batman's, and not mine to share
- **The hit sounds** in `knight` are from Batman: Arkham Knight, by way of a mod on Nexus Mods
- **The wardrobe** is by SirReborn, who asks not to re-upload it

That counts for the repo, the zip and every single file of these three.
