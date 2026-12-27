#requires -Version 5.1
<#
.SYNOPSIS
    Static checks for the OneDrive Remover repository.
.DESCRIPTION
    Verifies required files exist, the PowerShell script parses under Windows PowerShell 5.1,
    every command resolves, required safety features are present, and all text files are ASCII.
    Run: powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Script.ps1
#>
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$script:Checks = 0
$script:Failures = 0

function Test-Case {
    param([string]$Name, [bool]$Condition, [string]$Detail = '')
    $script:Checks++
    if ($Condition) {
        Write-Host ('  [PASS] {0}' -f $Name) -ForegroundColor Green
    } else {
        $script:Failures++
        Write-Host ('  [FAIL] {0} {1}' -f $Name, $Detail) -ForegroundColor Red
    }
}

Write-Host ''
Write-Host 'OneDrive Remover - repository checks' -ForegroundColor Cyan

# ---------------------------------------------------------------- required files
$requiredFiles = @(
    'Remove-OneDrive.ps1', 'Remove-OneDrive.bat', 'README.md', 'README.txt', 'LICENSE',
    'CHANGELOG.md', 'CONTRIBUTING.md', 'SECURITY.md', '.gitignore', '.gitattributes',
    '.github\workflows\validate.yml', 'tests\Test-Script.ps1'
)
foreach ($f in $requiredFiles) {
    Test-Case ('file exists: ' + $f) (Test-Path -LiteralPath (Join-Path $repoRoot $f))
}

# ---------------------------------------------------------------- parse under 5.1
$ps1Path = Join-Path $repoRoot 'Remove-OneDrive.ps1'
$tokens = $null
$errs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($ps1Path, [ref]$tokens, [ref]$errs)
Test-Case 'Remove-OneDrive.ps1 parses without errors' ($errs.Count -eq 0) (($errs | ForEach-Object { $_.Message }) -join '; ')
Test-Case 'No PowerShell 7-only null-coalescing operators' (@($tokens | Where-Object { $_.Kind -in @('QuestionQuestion', 'QuestionQuestionEquals') }).Count -eq 0)

$src = [IO.File]::ReadAllText($ps1Path)

# ---------------------------------------------------------------- structure and features
$functions = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true) | ForEach-Object { $_.Name })
foreach ($fn in @('Write-Log', 'Write-Step', 'Show-Check', 'Remove-RegKeyIfExists', 'Remove-RegValueIfExists', 'Close-WhenDone')) {
    Test-Case ('defines helper: ' + $fn) ($functions -contains $fn)
}

$paramNames = @()
$paramBlock = $ast.ParamBlock
if ($paramBlock) { $paramNames = @($paramBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath }) }
Test-Case 'supports -Yes switch' (($paramNames -contains 'Yes') -and ($src -match '\[switch\]\$Yes'))
Test-Case 'supports -OriginalUserSid guard' ($paramNames -contains 'OriginalUserSid')

$needles = @(
    @{ Name = 'requires PowerShell 5.1'; Needle = '#requires -Version 5.1' },
    @{ Name = 'blocks OneDrive with DisableFileSyncNGSC'; Needle = 'DisableFileSyncNGSC' },
    @{ Name = 'blocks OneDrive with DisableFileSync'; Needle = 'DisableFileSync' },
    @{ Name = 'detects online-only placeholders'; Needle = '0x400000' },
    @{ Name = 'moves custom files to OneDrive-Recovered'; Needle = 'OneDrive-Recovered' },
    @{ Name = 'uses robocopy to move files'; Needle = 'robocopy.exe' },
    @{ Name = 'takes ownership of installer stub'; Needle = 'takeown.exe' },
    @{ Name = 'grants access with icacls'; Needle = 'icacls.exe' },
    @{ Name = 'removes scheduled tasks'; Needle = 'Unregister-ScheduledTask' },
    @{ Name = 'removes Appx package'; Needle = 'Remove-AppxPackage' },
    @{ Name = 'removes provisioned package'; Needle = 'Remove-AppxProvisionedPackage' },
    @{ Name = 'removes overlay handlers'; Needle = 'ShellIconOverlayIdentifiers' },
    @{ Name = 'queues locked folders via RunOnce'; Needle = 'CleanupOneDriveRemnant' },
    @{ Name = 'guards PowerShell 7 / 32-bit hosts'; Needle = 'PSEdition' },
    @{ Name = 'has friendly final checklist'; Needle = 'ALL DONE' }
)
foreach ($n in $needles) {
    Test-Case ('feature: ' + $n.Name) ($src.Contains($n.Needle))
}

# license consistency
$licenseText = [IO.File]::ReadAllText((Join-Path $repoRoot 'LICENSE'))
Test-Case 'LICENSE is PolyForm Noncommercial 1.0.0' ($licenseText.Contains('PolyForm Noncommercial License 1.0.0'))
Test-Case 'LICENSE carries a Required Notice line' ($licenseText.Contains('Required Notice: Copyright'))
Test-Case 'script notes name the license' ($src.Contains('PolyForm Noncommercial 1.0.0'))
Test-Case 'README states noncommercial terms' ([IO.File]::ReadAllText((Join-Path $repoRoot 'README.md')).Contains('PolyForm Noncommercial 1.0.0'))

# version consistency
$verMatch = [regex]::Match($src, "Version = '([0-9]+\.[0-9]+\.[0-9]+)'")
$scriptVersion = if ($verMatch.Success) { $verMatch.Groups[1].Value } else { '' }
Test-Case 'script declares a semantic version' ($scriptVersion -ne '')
$changelog = [IO.File]::ReadAllText((Join-Path $repoRoot 'CHANGELOG.md'))
Test-Case ("CHANGELOG mentions version $scriptVersion") ($changelog.Contains('## [' + $scriptVersion + ']'))

# every command resolves
$localNames = $functions
$cmdNames = @($ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
    ForEach-Object { $_.GetCommandName() } | Where-Object { $_ } | Sort-Object -Unique)
$missing = @($cmdNames | Where-Object { ($localNames -notcontains $_) -and -not (Get-Command $_ -ErrorAction SilentlyContinue) })
Test-Case 'every command in the script resolves' ($missing.Count -eq 0) ('missing: ' + ($missing -join ', '))

# ---------------------------------------------------------------- launcher bat
$batPath = Join-Path $repoRoot 'Remove-OneDrive.bat'
$batBytes = [IO.File]::ReadAllBytes($batPath)
$batText = [Text.Encoding]::ASCII.GetString($batBytes)
Test-Case 'bat calls Windows PowerShell 5.1 by full path' ($batText.Contains('%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe') -and $batText.Contains('Remove-OneDrive.ps1'))
Test-Case 'bat uses CRLF line endings' ($batText.Contains("`r`n") -and -not ([regex]::IsMatch($batText, "(?<!`r)`n")))
Test-Case 'bat passes -ExecutionPolicy Bypass' ($batText.Contains('-ExecutionPolicy Bypass'))

# ---------------------------------------------------------------- ASCII-only everywhere
$allFiles = @(Get-ChildItem -LiteralPath $repoRoot -Recurse -File -Force | Where-Object { $_.FullName -notmatch '\\\.git\\' })
$nonAsciiFiles = @()
foreach ($f in $allFiles) {
    $bytes = [IO.File]::ReadAllBytes($f.FullName)
    $bad = @($bytes | Where-Object { $_ -gt 127 }).Count
    if ($bad -gt 0) { $nonAsciiFiles += ('{0} ({1} bytes)' -f $f.Name, $bad) }
}
Test-Case ("all {0} repository files are pure ASCII" -f $allFiles.Count) ($nonAsciiFiles.Count -eq 0) ('non-ASCII: ' + ($nonAsciiFiles -join ', '))

# ---------------------------------------------------------------- summary
Write-Host ''
if ($script:Failures -eq 0) {
    Write-Host ('All {0} checks passed.' -f $script:Checks) -ForegroundColor Green
    exit 0
} else {
    Write-Host ('{0} of {1} checks FAILED.' -f $script:Failures, $script:Checks) -ForegroundColor Red
    exit 1
}
