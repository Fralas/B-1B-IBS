# B-1B IBS for DCS World

A free, four-seat B-1B Lancer mod for DCS World: pilot, copilot, DSO and OSO.

This is an unofficial, fan-made mod. It is not made, approved or supported by Eagle Dynamics, Boeing or the U.S. Air Force.

![B-1B](models/exterior.jpg)

## What you need

- Windows 10 or 11, 64 bit
- DCS World
- About 12 GB of free disk space during the installation

## Automatic installation (recommended)

1. Download `B-1B_Setup.exe` from the [Releases page](../../releases/latest). It downloads the other files by itself. To install without a connection, also download all the `B-1B_IBS.data*` files and keep them in the same folder.
2. Close DCS.
3. Run the program, check that the DCS folder is correct and press **Install**.

The same program also repairs and removes the mod. To update, open **B-1B Crew**, go to **Install** and press **Check for updates**: only the files that changed are downloaded. Version 0.2 does not have this button, so the first time download and run the new `B-1B_Setup.exe` by itself.

The program is not digitally signed, so Windows may show "Windows protected your PC". Before running it, you can compare the file with the values in `SHA256SUMS.txt` on the Releases page:

```powershell
Get-FileHash .\B-1B_Setup.exe
```

## Manual installation

1. Download all the `B-1B_IBS_manual_*.zip` files from the [Releases page](../../releases/latest).
2. Close DCS.
3. If you have an older version, delete the folder `Saved Games\DCS\Mods\aircraft\B-1B_IBS`.
4. Extract every zip into `Saved Games\DCS\Mods\aircraft`. If Windows asks, merge the folders.
5. Check that this file exists: `Saved Games\DCS\Mods\aircraft\B-1B_IBS\entry.lua`.

To remove the mod, delete the `B-1B_IBS` folder.

The moving-map charts are not included, because they belong to Eagle Dynamics. The automatic installer creates them on your PC from your own DCS maps (Caucasus and Syria). With the manual installation the map shows the live terrain relief: to get the charts too, run `B-1B_Setup.exe` once.

## Flying with a crew (2 to 4 players)

Everybody needs the same release. Each player uses the **B-1B Crew** program, which the automatic installer adds to the Start menu. No VPN is normally needed.

1. One player presses **Create crew** and sends the code to the others in a private message.
2. The others paste the code and press **Join crew**.
3. If the program shows a reply code, send it back. The first player pastes it and presses **Add**.
4. When it says **Connected**, start the mission and take your seats in the same B-1B.
5. Keep the program open while you fly.

The code contains your IP address and lets people in. Send it only to your crew.

If it does not connect, put all the PCs on the same VPN (for example Tailscale, ZeroTier or Radmin VPN), then create a new code.

## Known limits

- The crew link has been tested with simulated cockpits and networks, not yet with four real PCs.
- On servers with integrity check, the flight model library may not be accepted.

## What is in this repository

| Folder | Content |
|---|---|
| `mod/B-1B_IBS` | The mod: avionics, cockpit, controls, sounds (Lua) |
| `fm` | Flight model (C++) |
| `installer` | Installer and crew link program (C#) |
| `models` | Blender models: pictures and how to open them |

Large files (Blender models, textures, DCS models) are on the [Releases page](../../releases). Code comments are in Italian.

## Credits and licences

- Source code: GPL-3.0, see [LICENSE](LICENSE). Models, textures and sounds are not covered by it.
- Third-party credits: see [CREDITS.txt](mod/B-1B_IBS/CREDITS.txt).
- Crew bodies: based on MakeHuman, CC0.
- AI tools were used for the code and for parts of the 3D model.
