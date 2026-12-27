# OneDrive Remover

[![Platform](https://img.shields.io/badge/platform-Windows%2010%20%7C%2011-0078D6?logo=windows&logoColor=white)](#requirements)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20built--in-5391FE?logo=powershell&logoColor=white)](#requirements)
[![License](https://img.shields.io/badge/license-PolyForm%20Noncommercial%201.0.0-orange.svg)](LICENSE)
[![No dependencies](https://img.shields.io/badge/dependencies-none-success.svg)](#requirements)

A safe, no-install Windows script that **completely removes Microsoft OneDrive** from a
Windows 10/11 PC - moves your files back to normal local folders, uninstalls the app,
clears every hook and startup entry, and blocks Windows from putting OneDrive back.

No PowerShell knowledge needed: double-click one file, click **Yes** on the Windows prompt,
press **Enter**.

> **Your cloud data is never deleted.** Files stay in your Microsoft account at
> [onedrive.live.com](https://onedrive.live.com) until you remove them there yourself.

---

## Quick start

1. **Download** this repo (green *Code* button -> *Download ZIP*, or `git clone`) and extract it.
2. Close any document or photo you have open from OneDrive.
3. Double-click **`Remove-OneDrive.bat`**.
4. Click **Yes** on the Windows security prompt (*"Do you want to allow this app to make changes?"*).
   The cleanup continues in the new window that opens.
5. Read the summary and press **Enter** to start (or type `N` + Enter to cancel).
   If the script warns about *online-only files*, read that section below first.
6. Wait about a minute. The script finishes with a checklist, prints **ALL DONE**,
   and waits for you to press Enter.

That's it. OneDrive is gone and blocked from coming back.

```
==============================================================
  OneDrive Remover v1.0.0
  Removes OneDrive from this PC and stops it coming back
==============================================================

Signed in as: you
...
[17:42:01] Step 1: Closing OneDrive
[17:42:03] Step 2: Moving your files back to your normal folders
[17:42:14] Step 3: Fixing your folder shortcuts (Documents, Pictures, Desktop)
...
==============================================================
  ALL DONE
==============================================================

  [OK] OneDrive blocked from returning (machine=1, user=1)
  [OK] OneDrive app uninstalled (still installed: 0)
  [OK] Built-in OneDrive copy removed (still present: 0)
  [OK] OneDrive tasks removed (still present: 0)
  [OK] Windows OneDrive installer removed
  [OK] OneDrive not running (running: 0)
  [OK] OneDrive settings removed
  [OK] Documents folder points to C:\Users\you\Documents
```

## What it does

| Area | Action |
|---|---|
| **Your files** | Moves `OneDrive\Documents`, `Pictures`, `Desktop`, `Music`, `Videos` into your real local folders. Anything custom at the OneDrive root goes to `OneDrive-Recovered` in your user folder. Nothing is deleted. |
| **Folder shortcuts** | Repoints shell folder redirections (`Documents`, `Pictures`, `Desktop` + their GUID entries) back to `%USERPROFILE%` if OneDrive had hijacked them. |
| **App** | Uninstalls the OneDrive app package for all users (and removes the provisioned copy). |
| **Startup & tasks** | Deletes every OneDrive scheduled task, `Run`/`StartupApproved` entries, startup-folder shortcuts and Explorer icon-badge overlay handlers. |
| **Shell integration** | Removes OneDrive context-menu handlers, CLSIDs and `HKCU\Software\Microsoft\OneDrive` account configuration. |
| **Program files** | Deletes `%LOCALAPPDATA%\Microsoft\OneDrive`, Program Files copies, and the TrustedInstaller-owned `System32\OneDriveSetup.exe` (and `SysWOW64`) installer stub (takes ownership, then removes). |
| **Permanent block** | Sets `DisableFileSyncNGSC = 1` and `DisableFileSync = 1` in both `HKLM` and `HKCU` under `Policies\Microsoft\Windows\OneDrive` - Windows refuses to set up or sync OneDrive again. |
| **Cleanup** | Restarts Explorer, deletes empty OneDrive folders, queues a locked folder in `RunOnce` for deletion at next sign-in. |
| **Report** | Final green `[OK]` / yellow `[!!]` checklist and a full log in `%TEMP%\Remove-OneDrive-<date>.log`. |

## What it does NOT do

- It does **not** delete anything in your Microsoft cloud account. Remove online data at
  [onedrive.live.com](https://onedrive.live.com) yourself.
- It does **not** touch Google Drive, Dropbox, Proton Drive or any other sync tool.
- It does **not** delete your files. If something cannot be moved it is left in place and reported.

## Safety: online-only files (Files On-Demand)

If OneDrive keeps some files only in the cloud, those files have no local copy. The script
counts them before doing anything and shows a red warning. In that case:

1. Press **Enter** to cancel (nothing is changed).
2. Open OneDrive from the taskbar -> **Settings -> Sync and backup -> Advanced settings ->
   Download all files** (or right-click your OneDrive folder -> *Always keep on this device*).
3. Wait until everything is downloaded, then run `Remove-OneDrive.bat` again.

If you choose to continue anyway (type `YES`), those files remain safe in the cloud but
cannot be opened on this PC once OneDrive is removed.

## Command line

```powershell
# Normal interactive use
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Remove-OneDrive.ps1

# Unattended (already elevated): no confirmation, no final pause
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Remove-OneDrive.ps1 -Yes

# Or simply double-click
.\Remove-OneDrive.bat
```

The script self-elevates through UAC. If it is launched from PowerShell 7 (`pwsh`) or a
32-bit process, it automatically relaunches itself in 64-bit Windows PowerShell 5.1.
If UAC is approved with a **different** administrator account, it stops (per-user changes
would hit the wrong profile) and tells you to sign in with the right account.

## Requirements

- Windows 10 or Windows 11 (64-bit recommended)
- Built-in **Windows PowerShell 5.1** - nothing to install
- Built-in tools used: `robocopy`, `takeown`, `icacls`, Appx cmdlets, DISM, ScheduledTasks
- A user account that is a member of Administrators (standard home accounts are)

Known limits: corporate Constrained Language Mode or policy-blocked scripts cannot be
bypassed; Windows PowerShell older than 5.1 is refused with a clear message.

## FAQ

**Will Windows Update bring OneDrive back?**
Monthly updates do not reinstall it. The block policy plus the removed installer stub stop
the usual auto-reinstall paths found in feature upgrades. If a major upgrade ever brings
it back, run the script again - it is idempotent and safe to repeat.

**Is it safe to run twice?**
Yes. A second run reports no-op checks and keeps everything blocked.

**The window disappeared instantly when I double-clicked.**
Right-click `Remove-OneDrive.bat` -> *Run as administrator*.

**I clicked No on the security prompt / closed the window - did anything change?**
No. Nothing happens until UAC is accepted and you press Enter.

**The screen blinks near the end.**
Expected - Explorer restarts so the OneDrive icon badges disappear.

**How do I get OneDrive back?**
1. Delete the two `Policies\Microsoft\Windows\OneDrive` keys (HKLM and HKCU).
2. Install OneDrive from [microsoft.com/onedrive](https://www.microsoft.com/microsoft-365/onedrive/download)
   and sign in. Your online files are still there.

**How do I verify the script before running it?**
Read `Remove-OneDrive.ps1` - it is a single readable PowerShell file. Run the repo checks
with `powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Script.ps1`.

## Repository layout

```
.
|-- Remove-OneDrive.bat          Double-click launcher (calls Windows PowerShell 5.1)
|-- Remove-OneDrive.ps1          The whole tool: one self-contained PowerShell script
|-- README.md                    This page
|-- README.txt                   Plain-text guide for non-technical users (lives next to the .bat)
|-- LICENSE                      PolyForm Noncommercial 1.0.0
|-- CHANGELOG.md                 Version history
|-- CONTRIBUTING.md              How to report bugs and send changes
|-- SECURITY.md                  Trust model and reporting
|-- .gitattributes / .gitignore
|-- tests/
|   \-- Test-Script.ps1          Static checks (parse, ASCII, required features, ASCII-only)
\-- .github/
    |-- workflows/validate.yml   Runs the checks on every push / PR
    \-- ISSUE_TEMPLATE/bug_report.md
```

## Contributing

Issues and pull requests are welcome. Please keep the script ASCII-only (Windows
PowerShell 5.1 reads BOM-less files as ANSI), single-file and dependency-free, and run
`tests\Test-Script.ps1` before opening a PR. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[PolyForm Noncommercial 1.0.0](LICENSE) - source-available, free to use.

- **You may**: download, run, copy, share and modify the script for any
  noncommercial purpose (personal use, hobby projects, study, research, and
  use by charities, schools and government bodies).
- **You may not**: sell the script or any modified version, or use it for
  commercial purposes (for example inside a business for its work). No
  sublicensing or relicensing either - keep the `Required Notice:` line and
  this license with every copy.
- This is a source-available license, not an OSI-approved open source license,
  because it forbids commercial use.
- The software comes as is, with no warranty.

Not affiliated with or endorsed by Microsoft. OneDrive is a trademark of
Microsoft Corporation.
