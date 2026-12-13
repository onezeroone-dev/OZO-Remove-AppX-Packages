# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Work on branch development for onboarding (2026-12-04)

- **Decision:** Onboarding work (agents-documentation and the CLAUDE.md
  pointer) is done on the existing `development` branch. Decided by the
  human, 2026-12-04.
- **Alternatives:** working on `main`; a new dedicated onboarding branch.
- **Why:** the human squash-merges feature work into `main`, and
  `development` is the project's existing working branch.
- **Revisit if:** the human merges `development` or asks for a different
  branch for the review and test work.

## D2: Make the script testable with a sandbox copy, not a restructure (2026-12-13)

- **Decision:** The script keeps its single-file, top-level shape. The tests copy it into TestDrive without its `#Requires -Modules ... -RunAsAdministrator` line and run it with Pester mocks (in process) or with stub functions inserted before `# MAIN` (child `-File` runs), as OZO Windows Event Log Provider Setup does. Decided by Pshelly; the human was asleep and asked for best reasoning. **For the human to review.**
- **Alternatives:** moving the logic into functions behind a dot-source guard (onboarding plan (d) option 1); AST-loading functions (option 2).
- **Why:** no structural change to a published script, and the same tests can run against 1.0.1 (`-ScriptPath`) to prove which bugs they catch.
- **Revisit if:** the script grows enough logic that per-function tests would be clearer.

## D3: Keep the user-interactive-only restriction (2026-12-13)

- **Decision:** Kept as in 1.0.1 (onboarding question 1). A session that isn't user-interactive still removes nothing and logs the same error; the only change is that it now exits with 1. **For the human to review.**
- **Alternatives:** drop the check, or put non-interactive use behind an opt-in switch (for Intune and task sequences).
- **Why:** changing who can run the script is an operator-facing flow change; Backwards compatibility forbids doing it unasked. Note that a non-interactive Intune run through `powershell.exe -File` would also pass `-Packages a,b` as one string (see D6).
- **Revisit if:** the human wants deployment-tool use; then add an opt-in switch.

## D4: Support Windows PowerShell 5.1 and PowerShell 7 (2026-12-13)

- **Decision:** Declared `#Requires -Version 5.1`; the help and README say 5.1 or 7; the suite runs on both (onboarding question 2). **For the human to review.**
- **Why:** the Appx and DISM cmdlets load natively in PowerShell 7.6.11 on this workstation (Verified 2026-12-13: `Get-AppxPackage -Name Microsoft.WindowsCalculator` returned 1 package), and 1.0.1 declared no edition, so callers may already use 7. Not yet run for real on 7 (no lab use in this session).
- **Revisit if:** a real run on 7 fails; then add `#Requires -PSEdition Desktop` and say so in the change log.

## D5: Current user only; no all-users removal (2026-12-13)

- **Decision:** Removal stays the current user's installed packages plus the provisioned packages (onboarding question 3). No `-AllUsers` added. **For the human to review.**
- **Why:** which packages the script removes is an operator-facing behaviour; an all-users option would need an opt-in switch and Linny's view on fleets.
- **Revisit if:** the human asks for it.

## D6: Exit codes, and what counts as failure (2026-12-13)

- **Decision:** 0 success (a package that isn't found counts as success, as 1.0.1 reported it only as a message); 1 when the session isn't user-interactive, the packages can't be read, or any removal fails; 3010 when every removal succeeded and `Remove-AppxProvisionedPackage` returned `RestartNeeded = True`. A failure beats a restart (exit 1). Required by the task brief and the house exit-code rule; 1.0.1 always exited 0, so the change log says so. **For the human to review.**
- **Not done:** splitting `-Packages "a,b"` on commas. Under `powershell.exe -File`, `-Packages a,b` arrives as one string and matches nothing; splitting would fix that but would start removing packages for callers whose runs did nothing before. Left for the human.

## D7: Keep Write-Host output (2026-12-13)

- **Decision:** The console messages stay `Write-Host` with their 1.0.1 text (only the missing spaces in the two error messages fixed), and `PSAvoidUsingWriteHost` is suppressed at script level with a justification. No pipeline objects added. **For the human to review.**
- **Why:** output is part of the published contract; result objects would be additive but are a design change for the human to choose (see STATUS "For the human").

## D8: The human approved the onboarding plan (2026-12-13)

- **Decision:** 2026-12-13: the human approved the onboarding plan (all unapproved plans approved, said 2026-12-13); the consultant decided open questions on the human's behalf, entries marked 'For the human to review'.
- **Why:** the human asked for the work to go ahead on best reasoning; D2-D7 record each choice so the human can reverse any of them.

## D9: The human approved D2-D7 and the copyright start year (2026-12-13)

- **Decision:** The human approved every decision marked **For the human to review** (D2-D7) as recommended, including the new exit codes 1 and 3010 and the copyright start year 2021. Those entries stand as written; the "For the human to review" marks in them are now settled by this entry.
- **Why:** The human's review, 2026-12-13.
- **Still open (optional):** a real removal on PowerShell 7 on the lab client (D4).
