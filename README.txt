ONEDRIVE REMOVER
================
Removes Microsoft OneDrive from a Windows 10 or 11 PC and stops Windows
from bringing it back. No technical knowledge needed.

QUICK START
-----------
1. Close any files you opened from OneDrive (Word, Excel, photos, etc.).
2. Double-click:  Remove-OneDrive.bat
3. A Windows security prompt appears ("Do you want to allow this app to
   make changes?"). Click YES. A new window opens and the rest happens there.
4. Read the short summary in that window.
   - Normally: press ENTER to start (or type N then ENTER to cancel).
   - If it warns about "online-only files": read the tip below first.
5. Wait about a minute. It finishes with a checklist and "ALL DONE".
6. Press ENTER to close. Restart your PC whenever convenient (this also
   finishes any last folder cleanup).

That is all. OneDrive is removed and blocked on this PC.

IS MY STUFF SAFE?
-----------------
Yes.
- Files in OneDrive\Documents, Pictures, Desktop, Music and Videos are
  MOVED back into your normal local folders. Nothing is deleted.
- Any other folders or files in OneDrive are moved to a new folder in your
  user folder called "OneDrive-Recovered" so you can sort them out later.
- The copy in Microsoft's cloud (onedrive.live.com) is NOT touched. It
  stays in your Microsoft account until you delete it there yourself.
  Removing OneDrive from this PC stops syncing; it does not erase online data.
- OneDrive replacing your Desktop/Documents/Pictures shortcuts is undone.

BEFORE YOU START: ONLINE-ONLY FILES
-----------------------------------
If OneDrive uses "Files On-Demand", some files are kept only in the cloud
and are not saved on the PC. The script counts these and warns you.
If you see that warning and want those files available offline:
  1. Press ENTER to cancel the script.
  2. Click the OneDrive cloud icon in the taskbar > Settings >
     Sync and backup > Advanced settings > Download all files.
     (Or right-click your OneDrive folder > "Always keep on this device".)
  3. Wait until everything is downloaded, then run the script again.
If you continue anyway, those files stay safe in the cloud but cannot be
opened on this PC after OneDrive is removed.

WHAT THE SCRIPT DOES
--------------------
- Closes OneDrive and moves your files to local folders (see above).
- Fixes the Documents / Pictures / Desktop folder shortcuts.
- Uninstalls the OneDrive app and the built-in copy Windows keeps.
- Deletes OneDrive scheduled tasks, startup entries and startup shortcuts.
- Removes OneDrive icon badges, right-click menu entries and settings from
  the registry.
- Deletes the leftover OneDrive program folder and the hidden Windows
  OneDrive installer file, so Windows Update cannot silently reinstall it.
- Sets the official Windows policies that block OneDrive setup and sync:
  DisableFileSyncNGSC = 1 and DisableFileSync = 1 (machine and user).
- Restarts Explorer once and deletes empty OneDrive folders. A folder in
  use is queued to be deleted at your next sign-in.
- Shows a final checklist marked [OK] (green) or [!!] (yellow), and writes
  a full log to %TEMP%\Remove-OneDrive-<date>.log

IF SOMETHING SHOWS [!!] AFTERWARDS
----------------------------------
Restart the PC, then run Remove-OneDrive.bat again. Safe to run repeatedly.

IF YOU WANT ONEDRIVE BACK LATER
-------------------------------
1. Delete these two registry keys (regedit):
   HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\OneDrive
   HKEY_CURRENT_USER\Software\Policies\Microsoft\Windows\OneDrive
2. Download and install OneDrive from microsoft.com/onedrive
3. Sign in again. Your online files are still there.

REQUIREMENTS AND COMPATIBILITY
------------------------------
- Windows 10 or Windows 11 (64-bit recommended). Uses tools already built
  into Windows: Windows PowerShell 5.1, robocopy, takeown, icacls, Appx,
  DISM and ScheduledTasks. No downloads or installation needed.
- If launched from PowerShell 7 (pwsh) or a 32-bit process, it restarts
  itself automatically in 64-bit Windows PowerShell 5.1.
- Click YES on the UAC prompt using the SAME account that is signed in and
  owns the OneDrive folder. If a different administrator account is used,
  the script stops with a message (per-user settings would hit the wrong
  profile). Sign in to an administrator account on this PC and run again.
- If an organisation's policy forbids scripts (Constrained Language Mode),
  it cannot run there; use it on a personal PC.

FREQUENTLY ASKED QUESTIONS
--------------------------
Q: I clicked No / closed the security prompt. Did anything change?
A: No. Nothing happens until you click Yes and then press Enter.

Q: Will Windows Update bring OneDrive back?
A: Usually no. Monthly updates do not reinstall it, and the block policy plus
   the deleted installer file stop the usual auto-reinstall paths found in
   feature upgrades. If a major upgrade ever brings it back, just run this
   script again.

Q: The window closed instantly when I double-clicked. What now?
A: Right-click Remove-OneDrive.bat and choose "Run as administrator".

Q: Does this delete anything in the cloud?
A: No. Delete your data at onedrive.live.com if you want it gone.

Q: Is my screen supposed to blink near the end?
A: Yes, Explorer restarts so the OneDrive icon badges disappear.

LICENSE
-------
PolyForm Noncommercial 1.0.0 (see LICENSE).
Free to download, use, share and modify for noncommercial purposes only.
You may not sell it or use it commercially.
Not affiliated with or endorsed by Microsoft. OneDrive is a trademark of
Microsoft Corporation.
