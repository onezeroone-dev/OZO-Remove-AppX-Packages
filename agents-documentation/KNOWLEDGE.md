# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **No automated test suite exists.** There is no `tests/` folder and no
  Pester file. Once one exists, the planned command is
  `Invoke-Pester -Path ./tests -Output Detailed` from the repo root.
  **Verified** (2026-12-04): repo file listing.
- Lint: `Invoke-ScriptAnalyzer -Path . -Recurse` from the repo root. There is
  no `PSScriptAnalyzerSettings.psd1`, so default rules apply. Baseline on
  2026-12-04 (PSScriptAnalyzer 1.25.0, PowerShell 7.6.10): 8 Warning
  `PSAvoidUsingWriteHost` (lines 42-68) and 7 Information
  `PSAvoidTrailingWhitespace` (PSScriptInfo/help block). **Verified** (2026-12-04)
- Tooling on the human's workstation on 2026-12-04: PowerShell 7.6.10 and
  Windows PowerShell 5.1, PSScriptAnalyzer 1.25.0, Pester 6.2.0 (plus the
  inbox Pester 3.4.0 for 5.1), OZO 1.7.0, OZOLogger 1.1.0. **Verified** (2026-12-04): `Get-Module -ListAvailable`

## Architecture and key facts

- One script, `ozo-remove-appx-packages.ps1`, version 1.0.1, published to the
  PowerShell Gallery. Backwards compatibility applies: keep the script name
  and the `-Packages` parameter. **Verified**: PSScriptInfo and README
- `#Requires` the `OZO` module (>= 1.5.0) and `OZOLogger` (>= 1.1.0), and
  `-RunAsAdministrator`. `Get-OZOUserInteractive` comes from OZO;
  `Write-OZOProvider` comes from OZOLogger. **Verified**: `#Requires` line 1
  and `Get-Command -Module OZO, OZOLogger` on 2026-12-04
- Flow: reads `Get-AppxPackage` (current user only) and
  `Get-AppxProvisionedPackage -Online` once, then for each requested name
  removes the matching installed package by `PackageFullName` and the
  matching provisioned package by `PackageName`. Matching is exact on `Name`
  / `DisplayName`, no wildcards. **Verified**: code lines 36-70
- If the session is not user-interactive, the script logs an error via
  `Write-OZOProvider` and does nothing. **Verified**: lines 39, 71-73
- Results go to the host with `Write-Host`; nothing is written to the
  pipeline or event log on success. **Verified**: code
- No PowerShell version or edition is declared (no `#Requires -Version`,
  no `CompatiblePSEditions`). **Verified**: code

## Pitfalls and fixes

- `Remove-AppxProvisionedPackage` (line 62) has no `-ErrorAction Stop`, so
  non-terminating failures skip the `Catch` and the script still prints
  "Removed". **Inferred**: standard PowerShell error semantics; confirm with
  a mocked test
- `SupportsShouldProcess` is declared but `$PSCmdlet.ShouldProcess` is never
  called. Whether `-WhatIf` still prevents removal depends on the Appx/DISM
  cmdlets honouring the inherited `$WhatIfPreference`. **Hypothesis**: test
  with mocks and on the lab client VM
- If several installed packages share a `Name` (several versions or
  architectures), an array of full names is passed to `-Package`.
  **Hypothesis**: test with a mock returning two matches
- The README and help describe provisioned packages as "for the current
  user"; provisioned packages are machine-wide and apply to new profiles,
  while `Get-AppxPackage` without `-AllUsers` covers only the current user.
  **Inferred**: Appx cmdlet documentation semantics

## Developed expertise

- The script runs its main body at load and has `#Requires
  -RunAsAdministrator`, so Pester can't simply dot-source it in a normal
  session. Tests need either a small structural change (main body behind a
  guard, or logic moved into functions) or AST-based loading. **Inferred**:
  `#Requires` is enforced on dot-sourcing too

## Hypotheses to test

- The Appx module works under PowerShell 7 on current Windows 11 without
  `-UseWindowsPowerShell`. **Hypothesis**: run `Get-AppxPackage` in pwsh on the
  lab client VM and the workstation
