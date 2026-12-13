# Plan

## Goal

The script removes the requested AppX packages reliably, reports honestly
what it did, honours `-WhatIf`, passes PSScriptAnalyzer cleanly, has accurate
help and README, and is covered by an automated Pester suite that runs on a
development machine without changing it. Existing callers (script name,
`-Packages` parameter, Gallery install) keep working.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Understand the project** (2026-12-13: the human approved the plan, DECISIONS D8; open questions decided in D2-D7 for the human to review): purpose, behaviour, dependencies and
  constraints documented in KNOWLEDGE.md. Onboarding read done 2026-12-04. Plan: [plans/ozo-remove-appx-packages-onboarding-plan-1.md](plans/ozo-remove-appx-packages-onboarding-plan-1.md), section (a)
- [x] **M2: Initial code review** (2026-12-13, Pshelly; findings B1-B9 fixed, see STATUS.md): Pshelly's review, grouped must fix / should
  fix / consider, with PSScriptAnalyzer results. Plan section (b)
- [x] **M3: Comments and documentation pass with Commela** (2026-12-13, Commela, with Lawra's licence wording and PaulBlart's L1 README fix): OZO house comment
  style, comment-based help and README accuracy. Plan section (c)
- [~] **M4: Automated test suite** (unit suite done 2026-12-13, 64 tests on 5.1 and 7; Contesta audited 59 green and sound, official re-run of 64 pending; integration set not written): Pester unit tests with
  mocks, plus an isolated integration set for the lab client VM. Plan section (d)

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-remove-appx-packages-onboarding-plan-1.md` | Approved 2026-12-13 | Written by Pshelly 2026-12-04; approved by the human 2026-12-13 (DECISIONS D8); M2-M4 carried out 2026-12-13 |
