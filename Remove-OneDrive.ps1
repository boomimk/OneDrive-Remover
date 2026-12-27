#requires -Version 5.1
<#
.SYNOPSIS
    Removes Microsoft OneDrive from Windows 10/11 and blocks it from coming back.
.DESCRIPTION
    - Moves files out of OneDrive folders back to local Documents / Pictures / Desktop / Music / Videos
    - Stops and removes the OneDrive app, setup stub, tasks, startup entries, shell hooks and config
    - Sets the official policy that blocks OneDrive setup and sync
    - Restarts Explorer
    Cloud data at onedrive.live.com is NOT deleted.
.PARAMETER Yes
    Skip the confirmation prompt and the final "press Enter" pause (unattended use).
.PARAMETER OriginalUserSid
    Internal. Passed automatically when the script re-launches itself elevated, so it can
    verify that UAC was approved by the same user account.
.EXAMPLE
    .\Remove-OneDrive.bat
    Normal use: double-click, click Yes on the UAC prompt, press Enter to start.
.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Remove-OneDrive.ps1 -Yes
    Unattended run from an already elevated prompt (no prompts, no pause).
.NOTES
    Version : 1.0.0
    License : PolyForm Noncommercial 1.0.0 (see LICENSE) - free for noncommercial use, no resale
    Cloud data at onedrive.live.com is never touched.
#>
[CmdletBinding()]
param(
    [switch]$Yes,
    [string]$OriginalUserSid
)

$ErrorActionPreference = 'Continue'
$script:Version = '1.0.0'
$script:LogFile = Join-Path $env:TEMP ('Remove-OneDrive-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
$script:StepNo = 0

function Write-Log {
    param([string]$Message, [string]$Color = 'Gray')
    $line = '[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $Message
    Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8
    Write-Host $line -ForegroundColor $Color
}

function Write-Step {
    param([string]$Text)
    $script:StepNo++
    Write-Host ''
    Write-Log ('Step {0}: {1}' -f $script:StepNo, $Text) 'Cyan'
}

function Show-Check {
    param([string]$Label, [bool]$Ok, [string]$Detail = '')
    $mark = if ($Ok) { '[OK]' } else { '[!!]' }
    $color = if ($Ok) { 'Green' } else { 'Yellow' }
    $line = '  {0} {1} {2}' -f $mark, $Label, $Detail
    Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8
    Write-Host $line -ForegroundColor $color
}

function Remove-RegKeyIfExists {
    param([string]$Path)
    if (Test-Path -LiteralPath $Path) {
        try { Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop; Write-Log "Removed key: $Path" }
        catch { Write-Log "Could not remove key: $Path ($($_.Exception.Message))" 'Yellow' }
    }
}

function Remove-RegValueIfExists {
    param([string]$Path, [string]$Name)
    if (Test-Path -LiteralPath $Path) {
        $props = Get-ItemProperty -LiteralPath $Path -ErrorAction SilentlyContinue
        if ($props -and $props.PSObject.Properties[$Name]) {
            Remove-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
            Write-Log "Removed value: $Path -> $Name"
        }
    }
}

function Close-WhenDone {
    if (-not $Yes) {
        Write-Host ''
        Read-Host 'Press Enter to close this window' | Out-Null
    }
}

# ---------------------------------------------------------------- environment guards
$baseArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
if ($Yes) { $baseArgs += '-Yes' }
$winPs = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'

# PowerShell 7+ and 32-bit processes lack some Appx/DISM cmdlets or get registry redirection: use 64-bit Windows PowerShell 5.1
$isWow64Proc = ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess)
$switchExe = $winPs
$needSwitch = $false
if ($PSVersionTable.PSEdition -eq 'Core') {
    $needSwitch = $true
    if ($isWow64Proc) { $switchExe = Join-Path $env:WINDIR 'Sysnative\WindowsPowerShell\v1.0\powershell.exe' }
} elseif ($isWow64Proc) {
    $needSwitch = $true
    $switchExe = Join-Path $env:WINDIR 'Sysnative\WindowsPowerShell\v1.0\powershell.exe'
}
if ($needSwitch) {
    if (Test-Path -LiteralPath $switchExe) {
        Write-Host 'Switching to 64-bit Windows PowerShell 5.1...'
        try {
            $proc = Start-Process -FilePath $switchExe -ArgumentList $baseArgs -Wait -PassThru
            exit $proc.ExitCode
        } catch {
            Write-Host 'Could not start Windows PowerShell 5.1. Please run Remove-OneDrive.bat instead.'
            Read-Host 'Press Enter to close this window' | Out-Null
            exit 1
        }
    } else {
        Write-Host 'Windows PowerShell 5.1 was not found. This script needs stock Windows 10 or 11.'
        Read-Host 'Press Enter to close this window' | Out-Null
        exit 1
    }
}

# ---------------------------------------------------------------- self-elevate
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host ''
    Write-Host 'OneDrive Remover needs administrator permission to clean the system.' -ForegroundColor White
    Write-Host 'A Windows security prompt is opening now - click YES on it.' -ForegroundColor White
    Write-Host 'The cleanup will continue in a new window that opens.' -ForegroundColor White
    $elevArgs = $baseArgs + @('-OriginalUserSid', $identity.User.Value)
    try {
        $proc = Start-Process -FilePath $winPs -Verb RunAs -ArgumentList $elevArgs -Wait -PassThru
        exit $proc.ExitCode
    } catch {
        Write-Host ''
        Write-Host 'The security prompt was cancelled or closed. Nothing was changed.' -ForegroundColor Yellow
        Read-Host 'Press Enter to close this window' | Out-Null
        exit 1
    }
}

# If UAC was approved with a different administrator account, HKCU edits would hit the wrong profile
if ($OriginalUserSid -and ([Security.Principal.WindowsIdentity]::GetCurrent().User.Value -ne $OriginalUserSid)) {
    Write-Host ''
    Write-Host 'The Windows security prompt was approved with a DIFFERENT administrator account.' -ForegroundColor Yellow
    Write-Host 'The per-user cleanup would target that account instead of yours, so the script stopped.' -ForegroundColor Yellow
    Write-Host 'Fix: sign in to the account that owns the OneDrive folder (it needs to be an administrator),' -ForegroundColor Yellow
    Write-Host 'then run Remove-OneDrive.bat again. Nothing was changed.' -ForegroundColor Yellow
    Close-WhenDone
    exit 2
}

Write-Log ("OneDrive Remover v{0} started." -f $script:Version) 'Cyan'
Write-Log "Detailed log: $script:LogFile"

$userProfile = $env:USERPROFILE

# ---------------------------------------------------------------- find OneDrive folders
$candidateDirs = New-Object System.Collections.Generic.List[string]
$candidateDirs.Add((Join-Path $userProfile 'OneDrive'))

$odKey = 'HKCU:\Software\Microsoft\OneDrive'
if (Test-Path $odKey) {
    Get-ChildItem -LiteralPath $odKey -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
        $props = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
        if ($props -and $props.PSObject.Properties['UserFolder'] -and $props.UserFolder) {
            $candidateDirs.Add([string]$props.UserFolder)
        }
    }
}
Get-ChildItem -LiteralPath $userProfile -Directory -Force -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like 'OneDrive*' -and $_.Name -notlike 'OneDrive-Recovered*' } |
    ForEach-Object { $candidateDirs.Add($_.FullName) }

$oneDriveDirs = @(
    $candidateDirs |
    Where-Object { $_ -and (Test-Path -LiteralPath $_) } |
    ForEach-Object { (Get-Item -LiteralPath $_).FullName.TrimEnd('\') } |
    Sort-Object -Unique
)

# ---------------------------------------------------------------- online-only check
$placeholderCount = 0
foreach ($d in $oneDriveDirs) {
    $placeholderCount += @(
        Get-ChildItem -LiteralPath $d -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { (([int]$_.Attributes) -band 0x400000) -ne 0 -or (([int]$_.Attributes) -band 0x40000) -ne 0 }
    ).Count
}

# ---------------------------------------------------------------- welcome and confirmation
Write-Host ''
Write-Host '==============================================================' -ForegroundColor Cyan
Write-Host ("  OneDrive Remover v{0}" -f $script:Version) -ForegroundColor Cyan
Write-Host '  Removes OneDrive from this PC and stops it coming back' -ForegroundColor Cyan
Write-Host '==============================================================' -ForegroundColor Cyan
Write-Host ''
Write-Host ("Signed in as: {0}" -f $env:USERNAME)
Write-Host 'It takes about a minute. Please close any files you have open from OneDrive first.'
Write-Host ''
Write-Host 'Here is what will happen:' -ForegroundColor White
Write-Host '  - Your OneDrive files (Documents, Pictures, Desktop, Music, Videos) are MOVED back'
Write-Host '    into your normal folders on this PC. Nothing is deleted.'
Write-Host '  - Any other folders or files in OneDrive are moved to a new folder called'
Write-Host '    "OneDrive-Recovered" in your user folder.'
Write-Host '  - The OneDrive app, its startup entry, icon badges and settings are removed.'
Write-Host '  - Windows is blocked from installing or starting OneDrive again.'
Write-Host '  - Explorer restarts once, so your screen may blink for a second.'
Write-Host ''
Write-Host 'Your online copy at onedrive.live.com is NOT deleted.' -ForegroundColor Yellow
Write-Host ''
if ($oneDriveDirs.Count -eq 0) {
    Write-Host 'No OneDrive folder was found on this account - the app and its settings will still be cleaned.' -ForegroundColor Yellow
    Write-Host ''
}
if ($placeholderCount -gt 0) {
    Write-Host '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!' -ForegroundColor Red
    Write-Host ("  WARNING: {0} files in OneDrive are ONLINE ONLY (not saved on this PC)." -f $placeholderCount) -ForegroundColor Red
    Write-Host '  They stay safe online, but they will NOT open on this PC after OneDrive is removed.' -ForegroundColor Red
    Write-Host '  To keep a local copy: press Enter to cancel now, open OneDrive from the taskbar,' -ForegroundColor Red
    Write-Host '  go to Settings > Sync and backup > Advanced settings > Download all files,' -ForegroundColor Red
    Write-Host '  wait for it to finish, then run this again.' -ForegroundColor Red
    Write-Host '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!' -ForegroundColor Red
    Write-Host ''
}

if (-not $Yes) {
    if ($placeholderCount -gt 0) {
        $answer = Read-Host 'Type YES and press Enter to continue anyway, or just press Enter to cancel'
        if ($answer -eq $null -or $answer.Trim() -ine 'YES') {
            Write-Host ''
            Write-Host 'Cancelled - nothing was changed.' -ForegroundColor Yellow
            Close-WhenDone
            exit 0
        }
    } else {
        $answer = Read-Host 'Press Enter to start, or type N and press Enter to cancel'
        if ($answer -ne $null -and ($answer.Trim() -ieq 'N' -or $answer.Trim() -ieq 'NO')) {
            Write-Host ''
            Write-Host 'Cancelled - nothing was changed.' -ForegroundColor Yellow
            Close-WhenDone
            exit 0
        }
    }
}

# ---------------------------------------------------------------- 1. stop OneDrive
Write-Step 'Closing OneDrive'
Get-Process OneDrive, OneDriveSetup, FileCoAuth -ErrorAction SilentlyContinue | ForEach-Object {
    try { Stop-Process -Id $_.Id -Force -ErrorAction Stop; Write-Log "Closed OneDrive process: $($_.ProcessName)" }
    catch { }
}
Start-Sleep -Seconds 1
Write-Log 'OneDrive is no longer running.'

# ---------------------------------------------------------------- 2. move files back
Write-Step 'Moving your files back to your normal folders'
$destMap = [ordered]@{
    'Documents' = (Join-Path $userProfile 'Documents')
    'Pictures'  = (Join-Path $userProfile 'Pictures')
    'Desktop'   = (Join-Path $userProfile 'Desktop')
    'Music'     = (Join-Path $userProfile 'Music')
    'Videos'    = (Join-Path $userProfile 'Videos')
}
$movedAny = $false
foreach ($d in $oneDriveDirs) {
    foreach ($name in $destMap.Keys) {
        $src = Join-Path $d $name
        if (-not (Test-Path -LiteralPath $src -PathType Container)) { continue }
        $hasItems = @(Get-ChildItem -LiteralPath $src -Force -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0
        if (-not $hasItems) { continue }
        $dst = $destMap[$name]
        if (-not (Test-Path -LiteralPath $dst)) { New-Item -ItemType Directory -Path $dst -Force | Out-Null }
        Write-Log "Moving $src -> $dst (this can take a moment)..."
        & robocopy.exe $src $dst /E /MOVE /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
        $rc = $LASTEXITCODE
        if ($rc -lt 8) {
            Write-Log "Moved $name files to $dst"
            $movedAny = $true
        } else {
            Write-Log "Some files could not be moved from $src (code $rc) - they were left safely in place." 'Yellow'
        }
    }
}

# anything else sitting at the OneDrive root (custom folders, stray files) goes to OneDrive-Recovered
$recoverRoot = Join-Path $userProfile 'OneDrive-Recovered'
foreach ($d in $oneDriveDirs) {
    if (-not (Test-Path -LiteralPath $d)) { continue }
    Get-ChildItem -LiteralPath $d -Force -ErrorAction SilentlyContinue | ForEach-Object {
        if ($destMap.Contains($_.Name)) { return }
        if (-not (Test-Path -LiteralPath $recoverRoot)) { New-Item -ItemType Directory -Path $recoverRoot -Force | Out-Null }
        $dst = Join-Path $recoverRoot $_.Name
        if ($_.PSIsContainer) {
            Write-Log "Moving extra folder $($_.Name) to OneDrive-Recovered..."
            & robocopy.exe $_.FullName $dst /E /MOVE /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
            if ($LASTEXITCODE -lt 8) { Write-Log "Moved extra folder $($_.Name) to $dst"; $movedAny = $true }
            else { Write-Log "Some files could not be moved from $($_.Name) (code $LASTEXITCODE)" 'Yellow' }
        } else {
            try { Move-Item -LiteralPath $_.FullName -Destination $dst -Force -ErrorAction Stop; Write-Log "Moved extra file $($_.Name) to $dst"; $movedAny = $true }
            catch { Write-Log "Could not move file $($_.Name): $($_.Exception.Message)" 'Yellow' }
        }
    }
}
if (-not $movedAny) { Write-Log 'No files needed moving.' }

# ---------------------------------------------------------------- 3. repair shell folders
Write-Step 'Fixing your folder shortcuts (Documents, Pictures, Desktop)'
$usfKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders'
$sfKey  = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders'
$shellMap = @(
    @{ Names = @('Personal', '{F42EE2D3-909F-4907-8871-4C22FC0BF756}'); Folder = 'Documents'; Raw = '%USERPROFILE%\Documents' },
    @{ Names = @('My Pictures', '{0DDD015D-B06C-45D5-8C4C-F59713854639}'); Folder = 'Pictures'; Raw = '%USERPROFILE%\Pictures' },
    @{ Names = @('Desktop', '{B4BFCC3A-DB2C-424C-B029-7FE99A87C641}'); Folder = 'Desktop'; Raw = '%USERPROFILE%\Desktop' }
)
foreach ($m in $shellMap) {
    $expanded = [Environment]::ExpandEnvironmentVariables($m.Raw)
    foreach ($n in $m.Names) {
        foreach ($k in @($usfKey, $sfKey)) {
            $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
            if (-not $p) { continue }
            $cur = $p.PSObject.Properties[$n]
            if ($cur -and $cur.Value -is [string] -and $cur.Value -like '*OneDrive*') {
                if ($k -eq $usfKey) {
                    Set-ItemProperty -LiteralPath $k -Name $n -Value $m.Raw -Type ExpandString
                } else {
                    Set-ItemProperty -LiteralPath $k -Name $n -Value $expanded -Type String
                }
                Write-Log "Fixed folder shortcut $n -> $($m.Raw)"
            }
        }
    }
}
Write-Log 'Folder shortcuts checked.'

# ---------------------------------------------------------------- 4. remove Appx package
Write-Step 'Uninstalling the OneDrive app'
try {
    $pkgs = Get-AppxPackage -AllUsers -Name '*OneDrive*' -ErrorAction SilentlyContinue
    foreach ($pkg in $pkgs) {
        try { Remove-AppxPackage -Package $pkg.PackageFullName -AllUsers -ErrorAction Stop; Write-Log "Uninstalled app package: $($pkg.PackageFullName)" }
        catch { Write-Log "Could not uninstall app package $($pkg.PackageFullName): $($_.Exception.Message)" 'Yellow' }
    }
    if (-not $pkgs) { Write-Log 'The OneDrive app was not installed - nothing to uninstall.' }
} catch { Write-Log "Could not check installed apps: $($_.Exception.Message)" 'Yellow' }

try {
    $prov = Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'OneDrive' }
    foreach ($p in $prov) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null; Write-Log "Removed built-in copy: $($p.PackageName)" }
        catch { Write-Log "Could not remove built-in copy: $($_.Exception.Message)" 'Yellow' }
    }
    if (-not $prov) { Write-Log 'No built-in OneDrive copy found.' }
} catch { Write-Log "Could not check built-in apps: $($_.Exception.Message)" 'Yellow' }

# ---------------------------------------------------------------- 5. scheduled tasks
Write-Step 'Removing OneDrive scheduled tasks and startup items'
$tasksRemoved = 0
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'OneDrive' -or $_.TaskPath -match 'OneDrive' } | ForEach-Object {
    try { Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false -ErrorAction Stop; Write-Log "Removed task: $($_.TaskPath)$($_.TaskName)"; $tasksRemoved++ }
    catch { Write-Log "Could not remove task $($_.TaskName): $($_.Exception.Message)" 'Yellow' }
}
if ($tasksRemoved -eq 0) { Write-Log 'No OneDrive tasks found.' }

# ---------------------------------------------------------------- 6. registry
Write-Step 'Cleaning OneDrive settings, icons and menu entries'
Remove-RegKeyIfExists 'HKCU:\Software\Microsoft\OneDrive'
Remove-RegKeyIfExists 'HKLM:\SOFTWARE\Microsoft\OneDrive'
Remove-RegKeyIfExists 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\OneDrive'

foreach ($run in @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run',
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
)) {
    Remove-RegValueIfExists -Path $run -Name 'OneDrive'
    Remove-RegValueIfExists -Path $run -Name 'OneDriveSetup'
}

foreach ($ovr in @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'
)) {
    if (Test-Path -LiteralPath $ovr) {
        Get-ChildItem -LiteralPath $ovr -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match 'OneDrive' } | ForEach-Object {
            try { Remove-Item -LiteralPath $_.PSPath -Recurse -Force -ErrorAction Stop; Write-Log "Removed icon badge handler: $($_.PSChildName)" }
            catch { Write-Log "Could not remove icon badge handler: $($_.PSChildName)" 'Yellow' }
        }
    }
}

$hklmClasses = 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Classes'
$handlerRoots = @(
    "$hklmClasses\Directory\shellex\ContextMenuHandlers",
    "$hklmClasses\*\shellex\ContextMenuHandlers",
    "$hklmClasses\Folder\shellex\ContextMenuHandlers",
    "$hklmClasses\AllFilesystemObjects\shellex\ContextMenuHandlers",
    "$hklmClasses\Drive\shellex\ContextMenuHandlers",
    "$hklmClasses\WOW6432Node\Directory\shellex\ContextMenuHandlers"
)
foreach ($h in $handlerRoots) {
    if (Test-Path -LiteralPath $h) {
        Get-ChildItem -LiteralPath $h -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -match 'OneDrive|FileSyncShell' } | ForEach-Object {
            try { Remove-Item -LiteralPath $_.PSPath -Recurse -Force -ErrorAction Stop; Write-Log "Removed right-click menu entry: $($_.PSChildName)" }
            catch { Write-Log "Could not remove right-click menu entry: $($_.PSChildName)" 'Yellow' }
        }
    }
}

foreach ($clsid in @('{018D5C66-4533-4307-9B53-224DE2ED1FE6}', '{CB3D0F55-BC2C-4C1A-85ED-23ED75B5106B}')) {
    Remove-RegKeyIfExists "$hklmClasses\CLSID\$clsid"
    Remove-RegKeyIfExists "$hklmClasses\WOW6432Node\CLSID\$clsid"
}

# startup folder shortcuts
$startupDirs = @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup')
)
foreach ($sd in $startupDirs) {
    if (Test-Path -LiteralPath $sd) {
        Get-ChildItem -LiteralPath $sd -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'OneDrive' } | ForEach-Object {
            try { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop; Write-Log "Removed startup shortcut: $($_.Name)" } catch { }
        }
    }
}
Write-Log 'Settings cleaned.'

# ---------------------------------------------------------------- 7. files and folders
Write-Step 'Removing leftover OneDrive program files'
$dirsToRemove = @(
    (Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive'),
    (Join-Path $env:ProgramData 'Microsoft OneDrive'),
    (Join-Path $env:ProgramData 'Microsoft\OneDrive'),
    (Join-Path $env:ProgramFiles 'Microsoft OneDrive')
)
if (${env:ProgramFiles(x86)}) {
    $dirsToRemove += (Join-Path ${env:ProgramFiles(x86)} 'Microsoft OneDrive')
}
foreach ($dir in $dirsToRemove) {
    if ($dir -and (Test-Path -LiteralPath $dir)) {
        try { Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction Stop; Write-Log "Removed program folder: $dir" }
        catch { Write-Log "Could not remove program folder $dir : $($_.Exception.Message)" 'Yellow' }
    }
}

$stubPaths = @(
    (Join-Path $env:WINDIR 'System32\OneDriveSetup.exe'),
    (Join-Path $env:WINDIR 'SysWOW64\OneDriveSetup.exe')
)
foreach ($stub in $stubPaths) {
    if (Test-Path -LiteralPath $stub) {
        try {
            & takeown.exe /f $stub 2>&1 | Out-Null
            & icacls.exe $stub /grant '*S-1-5-32-544:F' /c 2>&1 | Out-Null
            Remove-Item -LiteralPath $stub -Force -ErrorAction Stop
            Write-Log "Removed Windows OneDrive installer: $stub"
        } catch {
            Write-Log "Could not remove Windows OneDrive installer $stub : $($_.Exception.Message)" 'Yellow'
        }
    }
}
Write-Log 'Program files cleaned.'

# ---------------------------------------------------------------- 8. block OneDrive
Write-Step 'Blocking Windows from bringing OneDrive back'
foreach ($pol in @(
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive',
    'HKCU:\Software\Policies\Microsoft\Windows\OneDrive'
)) {
    try {
        New-Item -Path $pol -Force | Out-Null
        Set-ItemProperty -Path $pol -Name 'DisableFileSyncNGSC' -Type DWord -Value 1
        Set-ItemProperty -Path $pol -Name 'DisableFileSync' -Type DWord -Value 1
        Write-Log "OneDrive block enabled: $pol"
    } catch {
        Write-Log "Could not set block policy $pol : $($_.Exception.Message)" 'Yellow'
    }
}

# ---------------------------------------------------------------- 9. remove leftover folders
Write-Step 'Cleaning up empty OneDrive folders'
foreach ($d in $oneDriveDirs) {
    if (-not (Test-Path -LiteralPath $d)) { continue }
    $filesLeft = @(Get-ChildItem -LiteralPath $d -Recurse -File -Force -ErrorAction SilentlyContinue)
    if ($filesLeft.Count -gt 0) {
        Write-Log ("{0} files are still in {1} - left in place for you to check (not deleted)." -f $filesLeft.Count, $d) 'Yellow'
        continue
    }
    try {
        Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction Stop
        Write-Log "Deleted empty folder: $d"
    } catch {
        $ro = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
        $cmd = 'cmd /c rmdir /s /q "' + $d + '"'
        Set-ItemProperty -Path $ro -Name 'CleanupOneDriveRemnant' -Value $cmd
        Write-Log "Folder is busy right now - it will be deleted automatically the next time you sign in: $d" 'Yellow'
    }
}

# ---------------------------------------------------------------- 10. restart Explorer
Write-Step 'Restarting Explorer (your screen may blink for a second)'
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process 'explorer.exe' }
Write-Log 'Explorer restarted.'

# ---------------------------------------------------------------- summary
Write-Host ''
Write-Host '==============================================================' -ForegroundColor Green
Write-Host '  ALL DONE' -ForegroundColor Green
Write-Host '==============================================================' -ForegroundColor Green
Write-Host ''

$hklmPol = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' -ErrorAction SilentlyContinue).DisableFileSyncNGSC
$hkcuPol = (Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\OneDrive' -ErrorAction SilentlyContinue).DisableFileSyncNGSC
$appxLeft = @(Get-AppxPackage -AllUsers -Name '*OneDrive*' -ErrorAction SilentlyContinue).Count
$provLeft = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match 'OneDrive' }).Count
$taskLeft = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'OneDrive' -or $_.TaskPath -match 'OneDrive' }).Count
$stubLeft = (Test-Path (Join-Path $env:WINDIR 'System32\OneDriveSetup.exe')) -or (Test-Path (Join-Path $env:WINDIR 'SysWOW64\OneDriveSetup.exe'))
$procLeft = @(Get-Process OneDrive, OneDriveSetup -ErrorAction SilentlyContinue).Count
$keyLeft = Test-Path 'HKCU:\Software\Microsoft\OneDrive'
$docsPath = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction SilentlyContinue).Personal

$allOk = $true
if (-not ($hklmPol -eq 1 -and $hkcuPol -eq 1)) { $allOk = $false }
if ($appxLeft -gt 0 -or $provLeft -gt 0 -or $taskLeft -gt 0 -or $stubLeft -or $procLeft -gt 0 -or $keyLeft) { $allOk = $false }

Show-Check 'OneDrive blocked from returning' ($hklmPol -eq 1 -and $hkcuPol -eq 1) "(machine=$hklmPol, user=$hkcuPol)"
Show-Check 'OneDrive app uninstalled' ($appxLeft -eq 0) "(still installed: $appxLeft)"
Show-Check 'Built-in OneDrive copy removed' ($provLeft -eq 0) "(still present: $provLeft)"
Show-Check 'OneDrive tasks removed' ($taskLeft -eq 0) "(still present: $taskLeft)"
Show-Check 'Windows OneDrive installer removed' (-not $stubLeft)
Show-Check 'OneDrive not running' ($procLeft -eq 0) "(running: $procLeft)"
Show-Check 'OneDrive settings removed' (-not $keyLeft)
Show-Check 'Documents folder points to' $true $docsPath

Write-Host ''
Write-Host 'What now:' -ForegroundColor White
Write-Host '  - Your files are in your normal folders (Documents, Pictures, Desktop, Music, Videos).'
Write-Host '  - Anything unusual was moved to your user folder -> OneDrive-Recovered.'
Write-Host '  - Your online copy at onedrive.live.com was NOT deleted - remove it there if you want.'
Write-Host ("  - Detailed log saved to: {0}" -f $script:LogFile)
if (-not $allOk) {
    Write-Host ''
    Write-Host '  Some checks above show [!!]. OneDrive may need a restart to finish:' -ForegroundColor Yellow
    Write-Host '  restart your PC, then run Remove-OneDrive.bat again. (Details are in the log.)' -ForegroundColor Yellow
} else {
    Write-Host ''
    Write-Host '  OneDrive is gone. You can close this window.' -ForegroundColor Green
}

if (-not $Yes) {
    Write-Host ''
    Read-Host 'Press Enter to close this window' | Out-Null
}
