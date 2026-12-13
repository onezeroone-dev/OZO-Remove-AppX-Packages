# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Unit tests** (Pester 5.5+, unelevated; the runner refuses an elevated session), from the repo root, on both editions:
  `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1` and
  `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`. From an agent's Bash tool, run 5.1 as
  `env -u PSModulePath powershell.exe -NoProfile -ExecutionPolicy Bypass -File '.\Tests\Invoke-UnitTests.ps1'`
  (powershell-pitfalls.md). Exit 0 only when all pass. `-ScriptPath <old copy>` runs the whole-script
  and exit-code tests against another version (expect failures). **Verified** 2026-12-13: 64 passed on 5.1 and on 7.
- Lint: `Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1` (Error and
  Warning). The suite runs it too. On 5.1, PSSA also reports `PSAvoidOverwritingBuiltInCmdlets` for the
  test stubs (suppressed in `Tests/Support/OZOTestSupport.ps1`); PowerShell 7's PSSA doesn't. **Verified** 2026-12-13: 0 findings.
- Test layout: `Tests/Unit/File.Tests.ps1` (static: parse, ASCII, `#Requires`, StrictMode, ShouldProcess
  around every `Remove-*`, PSScriptInfo, help, PSSA), `Script.Tests.ps1` (sandbox copy run in process with
  Pester mocks), `ExitCode.Tests.ps1` (stubbed copy run with real `-File` in 5.1 and 7),
  `Tests/Support/OZOTestSupport.ps1` (stubs that throw unless mocked, sandbox copy, mocks). Fake package
  names all start `OZO.Test.`. No integration tests yet.
- Tooling on the workstation on 2026-12-13: PowerShell 7.6.11 and 5.1.26100, PSScriptAnalyzer 1.25.0,
  Pester 6.2.0, OZO 1.9.1, OZOLogger 1.2.1. **Verified**: `Get-Module -ListAvailable`

## Architecture and key facts

- One script, `ozo-remove-appx-packages.ps1`, version 1.1.0 on `development` (1.0.1 on the Gallery), published to the
  PowerShell Gallery. Backwards compatibility applies: keep the script name
  and the `-Packages` parameter. **Verified**: PSScriptInfo and README
- `#Requires` the `OZO` module (>= 1.5.0) and `OZOLogger` (>= 1.1.0), and
  `-RunAsAdministrator`. `Get-OZOUserInteractive` comes from OZO;
  `Write-OZOProvider` comes from OZOLogger. **Verified**: `#Requires` line 2
  and `Get-Command -Module OZO, OZOLogger` on 2026-12-04
- Flow: reads `Get-AppxPackage` (current user only) and
  `Get-AppxProvisionedPackage -Online` once, then for each requested name
  removes the matching installed package by `PackageFullName` and the
  matching provisioned package by `PackageName`. Matching is exact on `Name`
  / `DisplayName`, case-insensitive, no wildcards; 1.1.0 removes every match
  and wraps each removal in `ShouldProcess`. **Verified**: code and Script.Tests.ps1
- If the session is not user-interactive, the script logs an error via
  `Write-OZOProvider` and does nothing; 1.1.0 then exits 1 and no longer reads
  the packages first. **Verified**: code and tests B4
- Results go to the host with `Write-Host`; nothing is written to the
  pipeline or event log on success. **Verified**: code
- 1.1.0 declares `#Requires -Version 5.1` and supports 5.1 and 7 (D4). **Verified**: code

## Pitfalls and fixes

- 1.0.1: `Remove-AppxProvisionedPackage` had no `-ErrorAction Stop`, so a
  non-terminating failure printed "Removed". **Verified** 2026-12-13 by test B1
  against 1.0.1; fixed in 1.1.0.
- `Remove-AppxProvisionedPackage` (DISM) has **no `-WhatIf`** (no
  SupportsShouldProcess), on 5.1 and 7; `Remove-AppxPackage` has. So 1.0.1
  under `-WhatIf` really removed provisioned packages and printed "Removed"
  for installed ones. **Verified** 2026-12-13 from cmdlet metadata; fixed in
  1.1.0 with `$PSCmdlet.ShouldProcess` around both removals.
- 1.0.1: several installed packages sharing a `Name` passed an array to the
  `[String] -Package`, so none was removed. **Verified** 2026-12-13 by test B3
  against 1.0.1 (with a stub of the same signature); fixed in 1.1.0.
- `Remove-AppxProvisionedPackage` returns a `Microsoft.Dism.Commands.ImageObject`
  with `RestartNeeded`; 1.1.0 exits 3010 when it's true. **Verified** 2026-12-13
  from the type's properties; never seen true for real.
- Under `Set-StrictMode -Version Latest`, `@().Name` throws, so 1.1.0 filters
  with `Where-Object` instead of `($AppxPackages).Name -Contains`. **Inferred**;
  test B7 covers the empty system.
- Exit codes 1 and 3010 survive `-File` with this script's `#Requires -Modules OZO, OZOLogger`
  on 5.1 and 7 (unlike `#Requires -Modules PowerShellGet`). **Verified** 2026-12-13 with a probe script.
- The README and help describe provisioned packages as "for the current
  user"; provisioned packages are machine-wide and apply to new profiles,
  while `Get-AppxPackage` without `-AllUsers` covers only the current user.
  **Inferred**: Appx cmdlet documentation semantics

## Developed expertise

- The script runs its main body at load and has `#Requires
  -RunAsAdministrator`, so the tests run a TestDrive copy without that line
  (D2). `New-OZOSandboxCopy` throws if the exact line changes, and
  File.Tests.ps1 pins it, so edit both together. **Verified** 2026-12-13
- Mocks inject a non-terminating failure with `Write-Error -ErrorAction <the caller's -ErrorAction>`,
  because a mock body otherwise ignores it (powershell-pitfalls.md). That is
  what lets test B1 tell 1.0.1's missing `-ErrorAction Stop` from the fix. **Verified** 2026-12-13

## Hypotheses to test

- The Appx module works under PowerShell 7 without `-UseWindowsPowerShell`:
  **Verified** on the workstation 2026-12-13 (pwsh 7.6.11, read-only
  `Get-AppxPackage`). A real removal on 7 is still untested (lab client VM).
