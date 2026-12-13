# Helpers for the ozo-remove-appx-packages unit tests. Dot-source this file in a BeforeAll block.
# Nothing here changes the machine: every AppX and provisioning command is replaced by a stub that throws unless a Pester mock answers it,
# and every fake package name starts with "OZO.Test.", so even a call that escaped the fakes would name a package that can't exist.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The fake machine lives in one global so that mock bodies can reach it; inside a mock, $script: can mean the script under test (powershell-pitfalls.md).')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Stubs that only throw, and helpers that build fake state in memory and in TestDrive.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Stub parameters mirror the real cmdlets so that Pester mocks get the same signatures; the stub bodies only throw.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidOverwritingBuiltInCmdlets', '', Justification = 'The stubs deliberately shadow the Appx and DISM cmdlets so that no test can reach the real ones.')]
Param ()

Function Test-OZOElevated {
    # True when this session runs as Administrator
    return (New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

Function Assert-OZONotElevated {
    # Throws in an elevated session, so that a call that slipped past the fakes couldn't remove a real provisioned package.
    # Tests\Invoke-UnitTests.ps1 has a friendlier check; this one also guards "Invoke-Pester .\Tests\Unit" run directly.
    Param ([Parameter(Mandatory = $false)][Boolean] $IsElevated = (Test-OZOElevated))
    If ($IsElevated -eq $true) { throw "Run the unit tests in a session that isn't elevated. They use fakes and never need Administrator rights." }
}
Assert-OZONotElevated

# Paths
$script:OZORepoRoot   = [System.IO.Path]::GetFullPath((Join-Path -Path $PSScriptRoot -ChildPath "..\.."))
$script:OZOScriptName = "ozo-remove-appx-packages.ps1"
$script:OZOScriptPath = Join-Path -Path $script:OZORepoRoot -ChildPath $script:OZOScriptName
# The #Requires line that the sandbox copy removes, so the tests run unelevated and without the OZO and OZOLogger modules
$script:OZORequiresLine = '#Requires -Modules @{ModuleName="OZO";ModuleVersion="1.5.0"},@{ModuleName="OZOLogger";ModuleVersion="1.1.0"} -RunAsAdministrator'

# Stubs for every command the script calls that reads or changes the machine. They mirror the real parameters that matter
# (Remove-AppxPackage supports -WhatIf; Remove-AppxProvisionedPackage, like the real DISM cmdlet, doesn't) and throw unless mocked.
# Script functions win over cmdlets, so even without a mock the real cmdlets are never reached.
Function Get-AppxPackage {
    [CmdletBinding()]
    Param ([Parameter(Position = 0)][String] $Name, [Switch] $AllUsers)
    throw "Test stub of Get-AppxPackage called without a mock."
}
Function Remove-AppxPackage {
    [CmdletBinding(SupportsShouldProcess = $true)]
    Param ([Parameter(Position = 0)][String] $Package, [Switch] $AllUsers)
    throw "Test stub of Remove-AppxPackage called without a mock."
}
Function Get-AppxProvisionedPackage {
    [CmdletBinding()]
    Param ([Switch] $Online)
    throw "Test stub of Get-AppxProvisionedPackage called without a mock."
}
Function Remove-AppxProvisionedPackage {
    [CmdletBinding()]
    Param ([String] $PackageName, [Switch] $Online, [Switch] $AllUsers)
    throw "Test stub of Remove-AppxProvisionedPackage called without a mock."
}
Function Get-OZOUserInteractive {
    [CmdletBinding()]
    Param ()
    throw "Test stub of Get-OZOUserInteractive called without a mock."
}
Function Write-OZOProvider {
    [CmdletBinding()]
    Param ([Parameter(Position = 0)][String] $Message, [Parameter(Position = 1)][String] $Level = "Information", [Switch] $WriteToConsole)
    throw "Test stub of Write-OZOProvider called without a mock."
}

Function Get-OZOScriptAst {
    # Parses a script file and returns its AST; throws on parse errors
    Param ([Parameter(Mandatory = $true)][String] $Path)
    $Tokens = $null
    $Errors = $null
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$Tokens, [ref]$Errors)
    If (@($Errors).Count -gt 0) { throw ("Parse errors in " + $Path + ": " + (($Errors | ForEach-Object { $_.Message }) -join "; ")) }
    return $Ast
}

Function New-OZOSandboxCopy {
    # Copies the script into a new TestDrive folder under its own name, without the #Requires -Modules ... -RunAsAdministrator line.
    # With -Stub, inserts the given text just before the line "# MAIN".
    Param (
        [Parameter(Mandatory = $true)][String] $Path,
        [Parameter(Mandatory = $false)][String] $Stub = ""
    )
    $Lines = @(Get-Content -LiteralPath $Path)
    $Kept = @($Lines | Where-Object { $_ -cne $script:OZORequiresLine })
    If (($Lines.Count - $Kept.Count) -ne 1) { throw "The script doesn't have exactly one line '$script:OZORequiresLine'; the sandbox copy would drift." }
    If ($Stub -ne "") {
        $Index = [Array]::IndexOf($Kept, "# MAIN")
        If ($Index -lt 0) { throw "No '# MAIN' line to insert the stubs before." }
        $Kept = @($Kept[0..($Index - 1)]) + @($Stub) + @($Kept[$Index..($Kept.Count - 1)])
    }
    $Folder = Join-Path -Path (Get-PSDrive -Name TestDrive).Root -ChildPath ("sut-" + [Guid]::NewGuid().ToString("N"))
    $null = New-Item -ItemType Directory -Path $Folder
    $Copy = Join-Path -Path $Folder -ChildPath $script:OZOScriptName
    [System.IO.File]::WriteAllText($Copy, (($Kept -join "`r`n") + "`r`n"), [System.Text.Encoding]::ASCII)
    return $Copy
}

Function New-OZOFakeInstalled {
    # A fake installed package, as Get-AppxPackage returns it
    Param ([String] $Name, [String] $Architecture = "x64")
    [PSCustomObject]@{ Name = $Name; PackageFullName = ($Name + "_1.0.0.0_" + $Architecture + "__8wekyb3d8bbwe") }
}

Function New-OZOFakeProvisioned {
    # A fake provisioned package, as Get-AppxProvisionedPackage -Online returns it; Version tells apart several that share a DisplayName
    Param ([String] $Name, [String] $Version = "1.0.0.0")
    [PSCustomObject]@{ DisplayName = $Name; PackageName = ($Name + "_" + $Version + "_neutral_~_8wekyb3d8bbwe") }
}

Function Reset-OZOFakeMachine {
    # A fresh fake machine: an interactive session with no packages
    $global:OZOFake = @{
        Interactive        = $true
        Installed          = @()
        Provisioned        = @()
        ReadFails          = $false
        ProvisionedReadFails = ""
        RemoveFails        = @{}
        ProvisionedFails   = @{}
        RestartNeeded      = @()
        Removed            = [System.Collections.Generic.List[String]]::new()
        RemovedProvisioned = [System.Collections.Generic.List[String]]::new()
        HostLines          = [System.Collections.Generic.List[String]]::new()
        Events             = [System.Collections.Generic.List[String]]::new()
    }
}

# The mocks, as one script block; dot-source it in a BeforeEach (". $script:OZOMocks") so each test gets them.
# A failure injected as "NonTerminating" is written with Write-Error at the caller's -ErrorAction, as a real cmdlet's error is:
# a mock body otherwise runs at 'Continue' whatever the caller asked for (powershell-pitfalls.md).
$script:OZOMocks = {
    Mock Get-OZOUserInteractive { $global:OZOFake.Interactive }
    Mock Write-OZOProvider { $global:OZOFake.Events.Add($Level + ": " + $Message) }
    Mock Write-Host { $global:OZOFake.HostLines.Add((@($Object) -join " ")) }
    Mock Get-AppxPackage {
        If ($global:OZOFake.ReadFails) { throw [System.Exception]::new("Fake: unable to read the Appx packages.") }
        $global:OZOFake.Installed
    }
    Mock Get-AppxProvisionedPackage {
        If ($global:OZOFake.ReadFails) { throw [System.Exception]::new("Fake: unable to read the provisioned packages.") }
        If ($global:OZOFake.ProvisionedReadFails -eq "NonTerminating") {
            $Action = "Continue"
            If ($PesterBoundParameters.ContainsKey("ErrorAction")) { $Action = $PesterBoundParameters["ErrorAction"] }
            Write-Error -Message "Fake: unable to read the provisioned packages." -ErrorAction $Action
            return
        }
        $global:OZOFake.Provisioned
    }
    Mock Remove-AppxPackage {
        $Mode = $global:OZOFake.RemoveFails[$Package]
        If ($Mode -eq "Terminating") { throw [System.Exception]::new("Fake: removal failed.") }
        If ($Mode -eq "NonTerminating") {
            $Action = "Continue"
            If ($PesterBoundParameters.ContainsKey("ErrorAction")) { $Action = $PesterBoundParameters["ErrorAction"] }
            Write-Error -Message "Fake: removal failed." -ErrorAction $Action
            return
        }
        $global:OZOFake.Removed.Add($Package)
    }
    Mock Remove-AppxProvisionedPackage {
        $Mode = $global:OZOFake.ProvisionedFails[$PackageName]
        If ($Mode -eq "Terminating") { throw [System.Exception]::new("Fake: DISM failed.") }
        If ($Mode -eq "NonTerminating") {
            $Action = "Continue"
            If ($PesterBoundParameters.ContainsKey("ErrorAction")) { $Action = $PesterBoundParameters["ErrorAction"] }
            Write-Error -Message "Fake: DISM failed." -ErrorAction $Action
            return
        }
        $global:OZOFake.RemovedProvisioned.Add($PackageName)
        # Like the real cmdlet, return an ImageObject-like result with RestartNeeded
        [PSCustomObject]@{ Online = $true; RestartNeeded = ($global:OZOFake.RestartNeeded -contains $PackageName) }
    }
}
