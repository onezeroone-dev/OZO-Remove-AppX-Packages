# Status: resume here

Last handoff: 2026-12-13 (consultant, with Pshelly, PaulBlart, Lawra, Commela and Contesta)

Version 1.1.0 is on `development`, brought to the house standard on 2026-12-13 while the human slept; the human approved the onboarding plan the same day (DECISIONS D8). Pshelly reviewed and fixed B1-B9 and wrote the Pester unit suite; PaulBlart's security review found nothing critical, high or medium, and both lows are fixed; Lawra set the copyright and licence wording; Commela did the docs pass; Contesta audited the suite. Open questions were answered with the safe, backwards-compatible choice in [DECISIONS.md](DECISIONS.md) D2-D7, each marked **For the human to review**. Nothing is published.

## Fixed in 1.1.0 (each has a test that fails on 1.0.1)

- B1 `Remove-AppxProvisionedPackage` failure reported as "Removed" (no `-ErrorAction Stop`).
- B2 `-WhatIf` really removed provisioned packages (the DISM cmdlet has no `-WhatIf`) and claimed installed ones were removed; `-Confirm` didn't ask. Now `ShouldProcess` around both removals.
- B3 several installed packages sharing a name: none removed. Now each is.
- B4 non-interactive session exited 0. Now 1 (still removes nothing).
- B5/B6 missing space in both error messages.
- B7 StrictMode-safe matching on an empty system (StrictMode is new in 1.1.0).
- B8 a failure to read the packages wasn't handled. Now reported, exit 1.
- B9 exit 3010 when DISM reports `RestartNeeded`.
- Also: `#Requires -Version 5.1`, `Set-StrictMode -Version Latest`, `[Array]` to `[String[]]` (same call syntax), help, PSScriptInfo author typo, PSScriptAnalyzerSettings.psd1, SECURITY.md, README (description, usage, exit codes, tests, License, Trademarks), CHANGELOG row.
- PaulBlart lows: L1 README now shows the AllUsers install; L2 Tests/Support/OZOTestSupport.ps1 refuses an elevated session, so a direct `Invoke-Pester .\Tests\Unit` is guarded too.

## Test command

`powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1` and `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`, unelevated (see [KNOWLEDGE.md](KNOWLEDGE.md)). 2026-12-13: 64 passed, 0 failed on each (Pshelly's run). Against 1.0.1 (`-ScriptPath`): 24 of 44 whole-script and exit-code tests fail, as expected.

## Contesta audit, 2026-12-13

- Verdict on 59 tests: **green and sound**. Pester 6.2.0, PSSA 1.25.0 (0 findings on 5.1.26100 and 7.6.11).
- Mutants killed: M1, M2, M3, M4, M5, M6, M10, M11, M12, M13. Survived: M7 (first provisioned match only), M8 (case-sensitive DisplayName), M9 (no `-ErrorAction Stop` on `Get-AppxProvisionedPackage`).
- Pshelly then added 5 tests (59 to 64): provisioned multi-match, provisioned case, provisioned-only non-terminating read failure, `-Confirm` decline on 5.1 and 7. Each kills its mutant on a temp copy. No script change. **Not yet re-audited.**

## Next steps

1. **Contesta:** official re-run of the 64-test suite on 5.1 and 7, unelevated, with the commands above; confirm M7-M9 are now killed. Green means the suite counts as audited for release.
2. **The human reviews:** DECISIONS D2-D7; the copyright start year 2021 (Lawra: the original public commit is 2021-02-25); the new exit codes 1 and 3010 (1.0.1 always exited 0, so a caller that checks the exit code may now see a failure it never saw before). Also the "For the human" list in [LOG.md](LOG.md) (2026-12-13).
3. **The human:** merge-release, then publish to the PowerShell Gallery (the human publishes).

## Done but unverified

- No real removal run of 1.1.0 (by instruction). `RestartNeeded` handling is from the DISM type's properties, never seen true.
- PowerShell 7 support rests on a read-only `Get-AppxPackage` probe, not a real removal.
- Optional: a real removal on the lab client VM in 5.1 and 7 (integration set, not written).

## Open questions

- D2-D7, start year 2021, exit codes 1/3010 (step 2).
