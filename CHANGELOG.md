# Changelog

All notable changes to this project are documented in this file.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- CI uses `actions/checkout@v7`, which supports SHA-256 repositories and Node 24.

## [1.0.0] - 2026-12-27

### Added
- `Remove-OneDrive.ps1`: single-file, dependency-free remover for Windows 10/11.
- `Remove-OneDrive.bat`: double-click launcher that always uses Windows PowerShell 5.1.
- Moves files from `OneDrive\Documents`, `Pictures`, `Desktop`, `Music`, `Videos` back to
  local folders; custom OneDrive content goes to `OneDrive-Recovered`.
- Detection and red warning for online-only (Files On-Demand) placeholders before making
  any change.
- Repairs shell folder redirections (Documents / Pictures / Desktop and their GUIDs).
- Uninstalls the OneDrive Appx package for all users and removes the provisioned copy.
- Removes OneDrive scheduled tasks, Run / StartupApproved entries, startup shortcuts,
  Explorer overlay handlers, context-menu handlers and CLSIDs.
- Deletes OneDrive program folders and the TrustedInstaller-owned
  `System32\OneDriveSetup.exe` (and SysWOW64) installer stub.
- Sets `DisableFileSyncNGSC = 1` and `DisableFileSync = 1` in HKLM and HKCU.
- Restarts Explorer; deletes empty OneDrive folders; queues locked folders in RunOnce.
- Final `[OK]` / `[!!]` verification checklist, friendly step-by-step console output and
  detailed `%TEMP%\Remove-OneDrive-<date>.log`.
- Compatibility guards: self-elevation via UAC, SID check for wrong-admin elevation,
  automatic relaunch in 64-bit Windows PowerShell 5.1 from PowerShell 7 or 32-bit hosts.
- `-Yes` switch for unattended runs.
- Repository docs, PolyForm Noncommercial 1.0.0 license (free for noncommercial
  use, no resale), validation test script and GitHub Actions workflow.
