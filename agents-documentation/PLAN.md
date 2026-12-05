# Plan

## Goal

The script removes the requested AppX packages reliably, reports honestly
what it did, honours `-WhatIf`, passes PSScriptAnalyzer cleanly, has accurate
help and README, and is covered by an automated Pester suite that runs on a
development machine without changing it. Existing callers (script name,
`-Packages` parameter, Gallery install) keep working.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [ ] **M1: Understand the project**: purpose, behaviour, dependencies and
  constraints documented in KNOWLEDGE.md. Onboarding read done 2026-12-04;
  the human confirms the open questions in STATUS.md. Plan: [plans/ozo-remove-appx-packages-onboarding-plan-1.md](plans/ozo-remove-appx-packages-onboarding-plan-1.md), section (a)
- [ ] **M2: Initial code review**: Pshelly's review, grouped must fix / should
  fix / consider, with PSScriptAnalyzer results. Plan section (b)
- [ ] **M3: Comments and documentation pass with Commela**: OZO house comment
  style, comment-based help and README accuracy. Plan section (c)
- [ ] **M4: Automated test suite (CRITICAL, missing)**: Pester unit tests with
  mocks, plus an isolated integration set for the lab client VM. Plan section (d)

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-remove-appx-packages-onboarding-plan-1.md` | Draft | Written by Pshelly 2026-12-04; awaiting the human's approval |
