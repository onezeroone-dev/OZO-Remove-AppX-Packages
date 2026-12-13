# Sources

| Source | Accessed | What it established | Status |
|---|---|---|---|
| [../ozo-remove-appx-packages.ps1](../ozo-remove-appx-packages.ps1) | 2026-12-04 | Behaviour, dependencies, `#Requires`, PSScriptInfo (v1.0.1) | Current |
| [../README.md](../README.md), [../CHANGELOG.md](../CHANGELOG.md), [../LICENSE](../LICENSE) | 2026-12-04 | Usage, release history, GPL-2.0 | Current |
| `Invoke-ScriptAnalyzer` 1.25.0 output | 2026-12-04 | Lint baseline recorded in KNOWLEDGE.md | Current |
| `Get-Command -Module OZO` / `OZOLogger` | 2026-12-04 | Where `Get-OZOUserInteractive` and `Write-OZOProvider` come from | Current |
| `~/Git/Orchestrator/claude/CLAUDE.md` (Testing standard, Backwards compatibility, Test labs) | 2026-12-04 | Missing tests are critical; Gallery callers must keep working | Current |
| `~/Git/Orchestrator/claude/labs/ozo-ad-lab.md` | 2026-12-04 | Lab client VM (Windows 11 Enterprise Evaluation, expires 2026-12-27) for machine-changing tests | Current |
| [PSScriptAnalyzer rules](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/) | not fetched | Reference for the M2 review | To read in M2 |
| [Pester docs](https://pester.dev/docs/) | not fetched | Reference for the M4 suite | To read in M4 |
| `Get-Command Remove-AppxProvisionedPackage` / `Remove-AppxPackage` metadata on 5.1.26100 and 7.6.11 | 2026-12-13 | DISM removal has no `-WhatIf`; Appx removal has; `[String]` package parameters; `ImageObject.RestartNeeded` | Current |
| Probe script with this repo's `#Requires -Modules` run under `-File` | 2026-12-13 | Exit codes 1 and 3010 survive on 5.1 and 7 | Current |
