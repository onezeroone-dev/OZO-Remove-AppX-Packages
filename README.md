# OZO Remove AppX Packages
Removes the named AppX packages from the running system.

## Description
The `ozo-remove-appx-packages` script removes each named AppX package from the running Windows system in two places: the packages installed for the current user, and the provisioned packages that Windows installs for each new user profile. It's for administrators who want to remove built-in apps from a computer, including for users who haven't signed in yet.

Names must match exactly, without wildcards; case doesn't matter. When several installed packages share a name (for example, the x64 and x86 builds), each one is removed. Copies installed for other users aren't removed. The script runs only in a user-interactive session; in any other session, it logs an error to the Windows Event Log and exits with code `1` without removing anything.

To list the names you can pass, run these in an Administrator PowerShell session: the first lists the packages installed for the current user, and the second lists the provisioned packages.

```powershell
(Get-AppxPackage).Name
(Get-AppxProvisionedPackage -Online).DisplayName
```

## Prerequisites
- Windows, with Windows PowerShell 5.1 or PowerShell 7, run as Administrator.
- The [OZO](https://github.com/onezeroone-dev/OZO-PowerShell-Module) module, version 1.5.0 or later, and the [OZOLogger](https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module) module, version 1.1.0 or later.

## Installation
This script is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). The commands below install the modules and the script for all users, in the Program Files folder, so run them in an Administrator PowerShell session.

With PowerShellGet 2.x, the version included with Windows PowerShell 5.1:

```powershell
Install-Module -Name OZO, OZOLogger -Scope AllUsers
Install-Script -Name ozo-remove-appx-packages -Scope AllUsers
```

With PSResourceGet, included with PowerShell 7.4 and later:

```powershell
Install-PSResource -Name OZO, OZOLogger -Scope AllUsers
Install-PSResource -Name ozo-remove-appx-packages -Scope AllUsers
```

## Syntax
```powershell
ozo-remove-appx-packages
    -Packages <String[]>
    [-WhatIf]
    [-Confirm]
    [<CommonParameters>]
```

## Parameters
|Parameter|Description|Required|
|---------|-----------|--------|
|`Packages`|Specifies the names of the AppX packages to remove, as a comma-separated list.|Yes|
|`WhatIf`|Shows what would happen if the script runs; no package is removed.|No|
|`Confirm`|Prompts you for confirmation before removing each package.|No|

## Examples
### Example 1: Remove three packages
```powershell
ozo-remove-appx-packages -Packages "Microsoft.BingWeather","Microsoft.SkypeApp","Microsoft.ZuneMusic"
```

This command removes the three packages for the current user and from the provisioned packages.

### Example 2: See what would be removed
```powershell
ozo-remove-appx-packages -Packages "Microsoft.BingWeather" -WhatIf
```

This command shows which installed and provisioned packages would be removed, without removing anything.

## Outputs
The script writes its progress to the console and doesn't write objects to the pipeline. It sets these exit codes:

|Code|Meaning|
|----|-------|
|`0`|Success, including when a named package isn't found.|
|`1`|Failure: the session isn't user-interactive, the packages couldn't be read, or a package couldn't be removed. Version 1.0.1 always exited with `0`.|
|`3010`|Success, but Windows needs a restart to finish removing a provisioned package.|

## Notes
- Run the script in an Administrator PowerShell session. It declares `#Requires -RunAsAdministrator`, so it won't start in a session that isn't elevated.
- "The current user" means the account the elevated session runs as. When an administrator enters a different account's credentials at the elevation prompt (over-the-shoulder elevation), that's the administrator's account, not the account signed in to Windows.
- Provisioned packages are removed for the whole computer. Run the script with `-WhatIf` first to check the names you pass.

## Running the tests
The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. Every AppX, provisioning and OZO command is faked, so the tests never remove a real package, and they refuse to run in an elevated session. From the repository root, in a session that isn't elevated, run them in both Windows PowerShell 5.1 and PowerShell 7:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
```

The test script exits with `0` only when the whole run passed. To check the code with [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview), run:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

## Changelog
See [the OZO Remove AppX Packages change log](CHANGELOG.md). To report a security problem, see [the security policy](SECURITY.md).

## License
Copyright (C) 2021-2026 Andy Lievertz.

This script is free software, released under the [GNU General Public License, version 2 only (GPL-2.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 11 and 12 of the licence.

## Trademarks
Microsoft, PowerShell and Windows are trademarks of the Microsoft group of companies. Claude and Claude Code are trademarks of Anthropic. This project isn't affiliated with, sponsored by or endorsed by any of these organisations; their names are used only to identify the software that the script works with or was built with.

## Acknowledgements
Special thanks to my employer, [Sonic Healthcare USA](https://sonichealthcareusa.com), who has supported the growth of my PowerShell skillset and enabled me to contribute portions of my work product to the PowerShell community.

This project was developed with Claude (Anthropic) through Claude Code, working as a consultant alongside the agents Pshelly (PowerShell code and tests), PaulBlart (security review), Commela (comments and documentation), Contesta (test audits and independent test runs) and Lawra (licensing review). The consultant and the agents are all Claude, run through Claude Code with different instructions. The maintainer, Andy Lievertz, directed and reviewed all of this work and remains responsible for it.
