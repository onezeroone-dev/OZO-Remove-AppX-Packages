# Status: resume here

**v1.1.0 is released and on the PowerShell Gallery, signed and verified (2026-12-13):** the Gallery nupkg has the right ID and version, its signature is Valid with the recorded thumbprint `19427FB7...529D` and timestamped, and the script matches `git archive` of tag v1.1.0. This cycle is finished; nothing is waiting. The sections below describe the work before release.

Last handoff: 2026-12-13, third pass (consultant): the human approved every decision (D9). **Ready for merge-release**, which the human asked for right after this handoff; then the human signs and publishes 1.1.0.

Earlier pass: 2026-12-13 (consultant, with Pshelly, PaulBlart, Lawra, Commela and Contesta)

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

- Official re-run of 64 tests, unelevated: **green and sound**. 64 passed, 0 failed, 0 skipped, exit 0 on Windows PowerShell 5.1.26100.9818 and on PowerShell 7.6.11; Pester 6.2.0.
- The 5 new tests are not hollow. Mutants on temp copies outside the repo, run with `-ScriptPath`: M7, M8, M9 now killed (each by exactly its new test, on 5.1 and 7). M14 (provisioned `ShouldProcess` forced true) killed by 5 tests. M15 (both `ShouldProcess` calls replaced by `-not $WhatIfPreference`) killed only by the two `-Confirm` decline tests, so those aren't redundant. Unmutated control copy: 44/44 pass.
- Survivors from the whole audit: none. Earlier kills: M1-M6, M10-M13.
- Notes, no action needed: the `-Confirm` test counts answer echoes on standard output (console-host behaviour; if it changes, the test goes red, not falsely green). The M9 test discards the error stream with `2>$null`, but asserts on behaviour.

## Next steps

1. ~~Contesta's official re-run~~: done 2026-12-13, green and sound, 64 on 5.1 and 7 (above). The suite counts as audited for release.
2. ~~The human reviews~~: done 2026-12-13, all approved as recommended (DECISIONS D9), start year 2021, exit codes 1/3010.
3. **Merge-release when the human says so**, then the human signs and publishes 1.1.0 to the PowerShell Gallery. Ready: no code change since Contesta's run.

## Done but unverified

- No real removal run of 1.1.0 (by instruction). `RestartNeeded` handling is from the DISM type's properties, never seen true.
- PowerShell 7 support rests on a read-only `Get-AppxPackage` probe, not a real removal.
- Optional: a real removal on the lab client VM in 5.1 and 7 (integration set, not written).

## Open questions

- None. Optional: a real removal on PowerShell 7 (D4).
