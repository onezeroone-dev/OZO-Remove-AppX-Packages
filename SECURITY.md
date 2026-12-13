# Security policy

## Supported versions
Only the latest release of OZO Remove AppX Packages on the PowerShell Gallery gets security fixes. A fix comes as a new release there; to get it, run `Update-Script -Name ozo-remove-appx-packages` in an Administrator PowerShell session.

## Reporting a vulnerability
Please report security problems privately, not in a public issue:

- **Preferred:** use GitHub's private vulnerability reporting: on this repository's **Security** tab, select **Report a vulnerability**.
- **Or by email:** alievertz@onezeroone.dev.

Say which release you used, what you found and how to reproduce it. Remove user names, computer names and anything else that identifies people or computers from the logs and screenshots you send. This is a one-person project maintained in spare time: reports are read and answered as soon as possible, but there's no guaranteed response time, and fixes come with no warranty (see [LICENSE](LICENSE)).

## Risks accepted by design
Reports about these alone aren't treated as vulnerabilities.

- **The script runs as Administrator and removes whatever packages it's given.** It removes provisioned packages for the whole computer, so check the names you pass; use `-WhatIf` first to see what would be removed.

A way to make the script remove a package it wasn't given, or remove or change any package with `-WhatIf`, is still worth reporting.
