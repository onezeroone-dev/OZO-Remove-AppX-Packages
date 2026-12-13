# Agent documentation: OZO Remove AppX Packages

A single PowerShell script, published to the PowerShell Gallery as
`ozo-remove-appx-packages`, that removes named AppX packages from the running
Windows system: both the installed packages and the provisioned packages (the
ones Windows installs for new user profiles).

These files carry project state between sessions. They're written for an
agent, but they're readable by the operator. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans are kept in [plans/](plans/), named
`<project>-<subject>-plan-<variant>.md`.

## Other project docs

- [../README.md](../README.md): installation, usage, parameters and example.
- [../CHANGELOG.md](../CHANGELOG.md): release history (1.0.0 and 1.0.1 on 2025-Feb-15; 1.1.0 in progress).
- [../ozo-remove-appx-packages.ps1](../ozo-remove-appx-packages.ps1): the script, including its PSScriptInfo block (Gallery metadata) and comment-based help.
- [../LICENSE](../LICENSE): GNU General Public License, version 2 only (GPL-2.0-only).

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): onboarding setup and coordination
- Pshelly: PowerShell expert; onboarding plan, code review, fixes and unit tests (1.1.0)
- PaulBlart: security review (1.1.0)
- Lawra: licensing review; copyright, licence and trademark wording (1.1.0)
- Commela: comments, help and documentation (1.1.0)
- Contesta: test audit and independent test runs
