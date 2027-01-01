B-1B IBS for DCS World - installer and crew link
================================================
Unofficial, fan-made, free. Not made, approved or supported by Eagle Dynamics, Boeing or the U.S. Air Force.

WHAT YOU NEED
  Windows 10 or 11 (64 bit), DCS World, about 12 GB free during the installation.

INSTALL
  1. Download B-1B_Setup.exe. It downloads the rest (B-1B_IBS.data1, .data2 ...) from GitHub by itself.
     Without a connection: put the .data files in the same folder as the program.
  2. Close DCS and run B-1B_Setup.exe.
  3. Check the DCS folder and press Install.
  The mod goes in Saved Games\DCS\Mods\aircraft\B-1B_IBS. The DCS program folder, your key
  bindings and your other mods are not touched. After that "B-1B Crew" is in the Start menu.
  To update: open "B-1B Crew", page Install, and press "Check for updates". It gets the new program
  from GitHub and downloads only the files that changed. Version 0.2 and older do not have this
  button: download and run the new B-1B_Setup.exe once.
  To repair: press "Check and repair" on the same page.
  MAP and CHART pages: the program makes the charts on your PC from your own Caucasus and Syria
  terrains. If it says it found no terrain, press "Choose the DCS program folder", then "Check and
  repair". If you installed from the zip files by hand, run B-1B_Setup.exe once to get the charts.
  On the other terrains only ELEV (live relief) is available.
  To remove: "Uninstall" in the program, or Windows Settings > Apps.

WINDOWS WARNING
  The program is not signed yet, so Windows may show "Windows protected your PC" (unknown publisher).
  Check that your files are the original ones before you decide to run it. In PowerShell:
      Get-FileHash .\B-1B_Setup.exe
  and compare with SHA256SUMS.txt on the page where you found the download.
  If the numbers differ, do not run it. If Smart App Control is on, Windows can block unsigned
  programs completely. Do not turn off your antivirus for this program.

FLY WITH A CREW (up to 4 players, everybody needs the same release)
  1. One player opens B-1B Crew, presses "Create crew" and sends the code in a private message.
  2. The others paste it and press "Join crew".
  3. If the program shows a reply code, send it back; the first player pastes it and presses Add.
     This happens when the router cannot open a port, for example with Starlink.
  4. When it says Connected, start the mission and take your seats in the same B-1B.
     If the mission was already running, restart it. Keep the window open while you fly.
  The code contains your IP address and lets people in: send it only to your crew.

IF IT DOES NOT CONNECT
  - Same release on every PC? Reply code pasted? Windows Firewall option enabled on the Install page?
  - Some networks block every direct link. Then use a VPN that puts the PCs on one network
    (turn it on first, then create a new code), or a relay.

RELAY (only for experts)
  relay.py is a small forwarder you can run on your own server with a public address:
      RELAY_PASS='a-long-password' python3 relay.py --port 4000
  The first player writes address and password under "Advanced: relay". The relay cannot read the
  data: it is encrypted between the players' PCs.

CHARTS
  The moving-map charts belong to Eagle Dynamics, so they are not in this download. The installer
  makes them on your PC from the Caucasus and Syria terrains you own. Without them, and on the
  other terrains, the mod draws live relief.

PRIVACY
  No accounts and no statistics. The mod files are downloaded from GitHub, and
  the program looks for a new version there only when you press the button. To find your public address the program asks two public servers
  (Google and Cloudflare STUN); they see your IP address and nothing else.

Credits and licences: CREDITS.txt
