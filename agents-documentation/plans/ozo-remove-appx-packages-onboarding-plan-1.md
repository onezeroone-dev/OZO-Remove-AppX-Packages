# OZO Remove AppX Packages: onboarding plan (variant 1)

Status: Draft, written by Pshelly on 2026-12-04, awaiting the human's approval.

## Scope

The whole repo: `ozo-remove-appx-packages.ps1` (74 lines, v1.0.1), README.md,
CHANGELOG.md. The script is published to the PowerShell Gallery, so every
change must keep the script name, the `-Packages` parameter and the default
behaviour working for existing callers (global "Backwards compatibility"
rule). Anything that can't be done compatibly goes to the human first.

## (a) Read and understand

Done on 2026-12-04 at onboarding depth; results are in
[../KNOWLEDGE.md](../KNOWLEDGE.md). Still to settle with the human:

1. Is the user-interactive-only restriction deliberate, or an inherited
   pattern? It blocks Intune, task sequences and scheduled use.
2. Which PowerShell targets are supported: 5.1 only, or 5.1 and 7? Nothing is
   declared today. The answer decides the test matrix.
3. Should removal cover all users (`Get-AppxPackage -AllUsers`) or only the
   current user, as now? The README wording suggests the author's intent is
   unclear; this is a behaviour change and would need an opt-in switch.

## (b) Initial code review (Pshelly)

**Scope:** the script and its help, against the quality bar in Pshelly's
agent definition (error handling, ShouldProcess, pipeline output, parameter
validation, StrictMode, 5.1/7 compatibility).

**Tooling:**
- `Invoke-ScriptAnalyzer -Path . -Recurse` (default rules, no settings file).
  Baseline 2026-12-04: 8 Warning `PSAvoidUsingWriteHost`, 7 Information
  `PSAvoidTrailingWhitespace`. Propose adding a `PSScriptAnalyzerSettings.psd1`
  so the rule set is explicit and shared with CI later.
- Parse check under both `pwsh` and `powershell.exe`.

**What I'll check:**
- Error handling: every system-changing call inside `Try` has
  `-ErrorAction Stop`; no failure is reported as success.
- `-WhatIf`/`-Confirm`: `SupportsShouldProcess` is declared but
  `$PSCmdlet.ShouldProcess` is never called; decide `ConfirmImpact` (High is
  defensible for package removal, but that would prompt existing callers, so
  Medium plus real `ShouldProcess` calls is the compatible choice).
- Matching: exact names only; several installed versions or architectures
  sharing one `Name`; names not present at all.
- Output: `Write-Host` only today. Propose emitting one result object per
  package (Name, Scope = Installed/Provisioned, Action, Error) to the
  pipeline, keeping the host messages behind `-Verbose`/`Information`, so
  callers can log and test it. Opt-in or additive to stay compatible.
- Parameter design: `[Array]` to `[String[]]` with `[ValidateNotNullOrEmpty()]`
  (compatible: same call syntax).
- `Set-StrictMode -Version Latest`, and declaring the supported editions.
- Help: missing `.SYNOPSIS` and `.EXAMPLE`; inaccurate description of
  provisioned packages; PSScriptInfo `AUTHOR` typo ("Lievetz").

**Preliminary observations from the onboarding read** (to be verified in M2):

| Severity | Location | Observation |
|---|---|---|
| Must fix | `ozo-remove-appx-packages.ps1:62` | `Remove-AppxProvisionedPackage` lacks `-ErrorAction Stop`; failures can be reported as "Removed". |
| Must fix | `:29`, whole script | `-WhatIf` is advertised but not implemented with `ShouldProcess`; whether it is honoured depends on preference inheritance (Hypothesis). |
| Must fix | `:47`, `:62` | Several matches for one name pass an array to a single-value parameter (Hypothesis). |
| Should fix | `:42-68` | `Write-Host` only; no objects, nothing testable or loggable. |
| Should fix | `:52`, `:65` | Missing space before "available"/"provisioned" in error text. |
| Should fix | `:42`, `:57` | "Processing ..." lines print once per package inside the loop. |
| Consider | `:39` | Interactive-only restriction (see question 1). |

**Output:** a review grouped **must fix / should fix / consider**, each item
with `path:line`, what, why and the fix as code, delivered to the consultant
and summarised into KNOWLEDGE.md and STATUS.md. No code changes until the
human picks which findings to act on.

## (c) Comments and documentation pass (with Commela)

After M2, so the two passes don't rework the same lines:
- Commela checks comments against the OZO house style (from
  OZOTaskScheduler-PowerShell-Module: `# Determine if ...` above every `If`,
  one-line comments joined with semicolons). The script already largely
  follows it.
- Comment-based help: add `.SYNOPSIS` and a runnable `.EXAMPLE`, correct the
  description of provisioned packages, document `-WhatIf` once it works.
- README: fix "Admininstrator", align the description with the help, and
  add a credits section from the Contributors list.
- Documentation-only changes need a parse check, not a test run.

## (d) Automated tests (CRITICAL: none exist)

Under the global testing standard a missing suite is a critical finding.
Proposed Pester 5+ suite (Pester 6.2.0 is installed locally):

**Making it testable (needs the human's agreement):** the script runs its
main body on load and `#Requires -RunAsAdministrator`, which also blocks
dot-sourcing in an unelevated test session. Options:
1. Move the per-package logic into internal functions in the same file and
   run the main body only when the script is invoked, not dot-sourced. Keeps
   the single-file Gallery shape. Preferred.
2. Leave the script as is and have tests load function definitions through
   the PowerShell AST. No code change, but brittle.

Either way the public behaviour and parameters stay the same.

**Unit tests (`tests/Unit/*.Tests.ps1`, run anywhere, no admin):** mock
`Get-AppxPackage`, `Get-AppxProvisionedPackage`, `Remove-AppxPackage`,
`Remove-AppxProvisionedPackage`, `Get-OZOUserInteractive` and
`Write-OZOProvider`. Cases: package found in both, one or neither; removal
throws (terminating and non-terminating); two installed matches for one name;
non-interactive session does nothing and logs an error; `-WhatIf` calls no
remove cmdlet; empty or null `-Packages` rejected.

**Integration tests (`tests/Integration/`, only when asked):** real removal
changes machine state, so it runs on the lab **client VM** from
`~/Git/Orchestrator/claude/labs/ozo-ad-lab.md` (Windows 11 Enterprise
Evaluation, expires 2026-12-27), never on the human's workstation. Remove a
harmless inbox app, verify, and note that the lab is rebuildable. Tagged
`Integration` and excluded by default. Not started for this task.

**Command:** `Invoke-Pester -Path ./tests -Output Detailed` (integration:
`-TagFilter Integration`). Record it in the README and KNOWLEDGE.md. Run on
both 5.1 and 7 if both are supported. Contesta audits once the suite is
meant to be complete.

## Teammates

- **Linny:** whether removing provisioned apps this way is sound on managed
  fleets (feature updates can reinstall some; some packages are dependencies
  of others), and the all-users question.
- **PaulBlart:** light touch only; the script runs elevated but takes no
  secrets or remote input. Worth a look if it gains all-users removal.

## Done when

M2 to M4 are marked done in PLAN.md with evidence: review delivered, chosen
fixes made with failing-then-passing tests, PSScriptAnalyzer clean at
Warning and above, Commela's pass merged, and Contesta's run recorded.
