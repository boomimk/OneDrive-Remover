# Contributing

Thanks for wanting to improve OneDrive Remover.

## Reporting a bug

Open an issue using the bug report template and include:

- Windows version and build (`winver`)
- Console output or the relevant part of `%TEMP%\Remove-OneDrive-*.log`
  (remove any personal paths you do not want public)
- Whether Files On-Demand was enabled

## Sending a change

1. Fork the repo and create a branch.
2. Edit `Remove-OneDrive.ps1` (and docs if behaviour changes).
3. Keep these invariants:
   - **Pure ASCII** in every file. Windows PowerShell 5.1 reads UTF-8 without BOM as ANSI,
     so non-ASCII characters can break parsing.
   - **Single-file, zero dependencies.** Only built-in Windows tools and PowerShell 5.1.
   - **Never delete user files.** Only move them; only delete empty folders and OneDrive's
     own binaries/config.
   - **Never touch cloud data or other sync clients.**
   - **Idempotent** - the script must be safe to run repeatedly.
4. Run the static checks before opening a PR:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-Script.ps1
   ```

5. Update `CHANGELOG.md` under an `Unreleased` heading.
6. Open a pull request describing what changed and how you tested it (Windows version,
   OneDrive present or absent, any warnings).

## Coding style

- PowerShell 5.1 compatible (no `??`, no ternary, no `ForEach-Object -Parallel`).
- Functions in `Verb-Noun` form; helpers at the top of the script.
- Log through `Write-Log` / `Write-Step` / `Show-Check` so the log file stays complete.
- Wrap risky operations in `try/catch` and continue with a yellow log line rather than aborting.
