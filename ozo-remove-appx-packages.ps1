#Requires -Version 5.1
#Requires -Modules @{ModuleName="OZO";ModuleVersion="1.5.0"},@{ModuleName="OZOLogger";ModuleVersion="1.1.0"} -RunAsAdministrator

<#PSScriptInfo
    .VERSION 1.1.0
    .GUID 26313204-248b-4816-89de-4c605134b2ca
    .AUTHOR Andy Lievertz <alievertz@onezeroone.dev>
    .COMPANYNAME One Zero One
    .COPYRIGHT Copyright (C) 2021-2026 Andy Lievertz. Released under the GNU General Public License, version 2 only (GPL-2.0-only).
    .TAGS
    .LICENSEURI https://github.com/onezeroone-dev/OZO-Remove-AppX-Packages/blob/main/LICENSE
    .PROJECTURI https://github.com/onezeroone-dev/OZO-Remove-AppX-Packages
    .ICONURI
    .EXTERNALMODULEDEPENDENCIES
    .REQUIREDSCRIPTS
    .EXTERNALSCRIPTDEPENDENCIES
    .RELEASENOTES https://github.com/onezeroone-dev/OZO-Remove-AppX-Packages/blob/main/CHANGELOG.md
#>

<#
    .SYNOPSIS
    Removes the named AppX packages from the running system.
    .DESCRIPTION
    The ozo-remove-appx-packages script removes each named AppX package from the running Windows system in two places: the packages installed for the current user (as listed by Get-AppxPackage), and the provisioned packages that Windows installs for each new user profile (as listed by Get-AppxProvisionedPackage -Online). Names must match exactly, without wildcards; case doesn't matter. When several installed packages share a name (for example, the x64 and x86 builds), each one is removed. Copies installed for other users aren't removed. The current user is the account the elevated session runs as; under over-the-shoulder elevation, that's the administrator's account, not the account signed in to Windows.

    The script runs only in a user-interactive session. In any other session, it logs an error to the Windows Event Log and exits with code 1 without removing anything.
    .PARAMETER Packages
    Specifies the names of the AppX packages to remove, as a comma-separated list.
    .PARAMETER WhatIf
    Shows what would happen if the script runs; no package is removed.
    .PARAMETER Confirm
    Prompts you for confirmation before removing each package.
    .EXAMPLE
    ozo-remove-appx-packages -Packages "Microsoft.BingWeather","Microsoft.SkypeApp","Microsoft.ZuneMusic"
    This command removes the three packages for the current user and from the provisioned packages.
    .EXAMPLE
    ozo-remove-appx-packages -Packages "Microsoft.BingWeather" -WhatIf
    This command shows which installed and provisioned packages would be removed, without removing anything.
    .INPUTS
    None. You can't pipe objects to this script.
    .OUTPUTS
    None. The script writes its progress to the console and doesn't write objects to the pipeline. It exits with code 0 on success (including when a package isn't found), 1 when the session isn't user-interactive, the packages couldn't be read or a package couldn't be removed, and 3010 when everything succeeded but Windows needs a restart to finish removing a provisioned package.
    .LINK
    https://github.com/onezeroone-dev/OZO-Remove-AppX-Packages/blob/main/README.md
    .NOTES
    Run this script in an Administrator PowerShell. Requires Windows PowerShell 5.1 or PowerShell 7, and the OZO (1.5.0 or later) and OZOLogger (1.1.0 or later) modules.

    Copyright (C) 2021-2026 Andy Lievertz. SPDX-License-Identifier: GPL-2.0-only. This program is free software; you can redistribute it and/or modify it under the terms of the GNU General Public License version 2 as published by the Free Software Foundation. It is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See https://www.gnu.org/licenses/old-licenses/gpl-2.0.html for details.
#>

# Parameters
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Console progress messages are the script''s published output since 1.0.0; moving them to another stream would change what operators see.')]
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact="Medium")]
Param(
    [Parameter(Mandatory=$true,HelpMessage="Specifies the names of the AppX packages to remove, as a comma-separated list.")][String[]] $Packages
)

# Set strict mode to catch uninitialized variables and missing properties
Set-StrictMode -Version Latest

# MAIN
# Control variables; together they set the exit code
[Boolean] $Failed        = $false
[Boolean] $RestartNeeded = $false
# Determine if the session is not user-interactive
If ((Get-OZOUserInteractive) -ne $true) {
    # Session is not user-interactive; log an error and exit with a failure code
    Write-OZOProvider -Message "Please run this script in a user-interactive session." -Level "Error"
    # Exit
    exit 1
}
# Try to read the installed and provisioned packages once
Try {
    [Array] $AppxPackages            = @(Get-AppxPackage -ErrorAction Stop)
    [Array] $AppxProvisionedPackages = @(Get-AppxProvisionedPackage -Online -ErrorAction Stop)
    # Success
} Catch {
    # Failure; report the error and exit with a failure code
    Write-Host ("Error reading the Appx packages. Error message is: " + $_)
    # Exit
    exit 1
}
# Iterate over Packages; remove each from the installed and the provisioned packages
ForEach ($Package in $Packages) {
    # Report that the installed packages are being processed
    Write-Host ("Processing available Appx packages.")
    # Find every installed package with this name; several architectures or versions can share a name
    [Array] $InstalledMatches = @($AppxPackages | Where-Object { $_.Name -eq $Package })
    # Determine if any installed package matches
    If ($InstalledMatches.Count -gt 0) {
        # Installed packages match; iterate over the matches
        ForEach ($InstalledMatch in $InstalledMatches) {
            # Determine if the removal should go ahead; ShouldProcess honours -WhatIf and -Confirm
            If ($PSCmdlet.ShouldProcess($InstalledMatch.PackageFullName, "Remove Appx package")) {
                # Removal should go ahead; try to remove the package, with -Confirm:$false because ShouldProcess has already asked
                Try {
                    Remove-AppxPackage -Package $InstalledMatch.PackageFullName -Confirm:$false -ErrorAction Stop
                    # Success; report the removal
                    Write-Host ("Removed the " + $Package + " available package.")
                } Catch {
                    # Failure; report the error and set Failed
                    Write-Host ("Error removing the " + $Package + " available package. Error message is: " + $_)
                    $Failed = $true
                }
            }
        }
    } Else {
        # No installed package matches; report it
        Write-Host ("Did not find " + $Package + " among the available Appx packages.")
    }
    # Report that the provisioned packages are being processed
    Write-Host ("Processing provisioned Appx packages.")
    # Find every provisioned package with this name
    [Array] $ProvisionedMatches = @($AppxProvisionedPackages | Where-Object { $_.DisplayName -eq $Package })
    # Determine if any provisioned package matches
    If ($ProvisionedMatches.Count -gt 0) {
        # Provisioned packages match; iterate over the matches
        ForEach ($ProvisionedMatch in $ProvisionedMatches) {
            # Determine if the removal should go ahead; Remove-AppxProvisionedPackage has no -WhatIf of its own, so this check is the only guard
            If ($PSCmdlet.ShouldProcess($ProvisionedMatch.PackageName, "Remove provisioned Appx package")) {
                # Removal should go ahead; try to remove the provisioned package
                Try {
                    [Array] $Results = @(Remove-AppxProvisionedPackage -Online -PackageName $ProvisionedMatch.PackageName -ErrorAction Stop)
                    # Success; report the removal
                    Write-Host ("Removed the " + $Package + " provisioned package.")
                    # Determine if Windows reports that a restart is needed to finish the removal
                    If (@($Results | Where-Object { $null -ne $_ -and $null -ne $_.PSObject.Properties["RestartNeeded"] -and $_.RestartNeeded -eq $true }).Count -gt 0) {
                        # Restart is needed; report it and set RestartNeeded
                        Write-Host ("Windows needs a restart to finish removing the " + $Package + " provisioned package.")
                        $RestartNeeded = $true
                    }
                } Catch {
                    # Failure; report the error and set Failed
                    Write-Host ("Error removing the " + $Package + " provisioned package. Error message is: " + $_)
                    $Failed = $true
                }
            }
        }
    } Else {
        # No provisioned package matches; report it
        Write-Host ("Did not find " + $Package + " among the provisioned Appx packages.")
    }
}
# Determine if any removal failed
If ($Failed -eq $true) {
    # A removal failed; exit with a failure code
    exit 1
}
# Determine if a restart is needed
If ($RestartNeeded -eq $true) {
    # Every removal succeeded and a restart is needed; exit with code 3010
    exit 3010
}
# Every removal succeeded; exit with a success code
exit 0
