# Security & Trust

OneDrive Remover runs with administrator rights because removing OneDrive requires it
(provisioned app packages, HKLM policy keys and the TrustedInstaller-owned installer stub
cannot be touched otherwise).

## What the script touches

- User files: moved only, never deleted. Only empty OneDrive folders are removed.
- Registry: OneDrive keys/handlers and the two OneDrive policy keys.
- Services: none installed. No network access. No downloads. No telemetry.
- It does not call home, fetch code, or bundle binaries.

## Verify before you run

- The whole tool is one readable file: `Remove-OneDrive.ps1`.
- Run the repository checks:

  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Script.ps1
  ```

- Compare the hash of your download with the hash published in the GitHub release notes:

  ```powershell
  Get-FileHash .\Remove-OneDrive.ps1 -Algorithm SHA256
  ```

## Reporting a vulnerability

Please open a private security advisory on GitHub (Security tab -> *Report a vulnerability*)
rather than a public issue.
