# Whole-script tests: run a sandbox copy of the script (its #Requires -Modules ... -RunAsAdministrator line removed) against a fake machine.
# Every AppX, provisioning, OZO and console command is mocked; nothing is ever removed.
# ScriptPath lets the same tests run against another version of the script, for example version 1.0.1, to show which bugs they catch.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '', Justification = 'The fake machine lives in one global so that mock bodies can reach it; inside a mock, $script: can mean the script under test (powershell-pitfalls.md).')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "ScriptPath", Justification = "Pester container data; read in BeforeAll.")]
Param (
    [Parameter(Mandatory = $false)][String] $ScriptPath = ""
)

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestSupport.ps1")
    $script:Target = $script:OZOScriptPath
    If ([String]::IsNullOrEmpty($ScriptPath) -eq $false) { $script:Target = $ScriptPath }

    Function Invoke-OZOSut {
        # Runs a fresh sandbox copy with the given packages; records the exit code and anything thrown
        Param ([String[]] $Packages, [Switch] $PassWhatIf)
        $Sut = New-OZOSandboxCopy -Path $script:Target
        # A sentinel: a script that never calls exit leaves $LASTEXITCODE unchanged, and powershell.exe -File reports that as 0
        $global:LASTEXITCODE = -999
        $script:Threw = $null
        Try {
            $null = & $Sut -Packages $Packages -WhatIf:$PassWhatIf
        } Catch {
            $script:Threw = $_
        }
        $script:ExitCode = $global:LASTEXITCODE
        If ($script:ExitCode -eq -999 -and $null -eq $script:Threw) { $script:ExitCode = 0 }
        $script:HostText = ($global:OZOFake.HostLines -join "`n")
    }
}

AfterAll {
    Remove-Variable -Name OZOFake -Scope Global -ErrorAction SilentlyContinue
}

Describe "ozo-remove-appx-packages" {
    BeforeEach {
        Reset-OZOFakeMachine
        . $script:OZOMocks
    }

    Context "Packages found" {
        It "removes a package that is both installed and provisioned, and exits with 0" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            $script:Threw | Should -BeNullOrEmpty
            @($global:OZOFake.Removed) | Should -Be @("OZO.Test.Weather_1.0.0.0_x64__8wekyb3d8bbwe")
            @($global:OZOFake.RemovedProvisioned) | Should -Be @("OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe")
            $script:HostText | Should -Match "Removed the OZO\.Test\.Weather available package\."
            $script:HostText | Should -Match "Removed the OZO\.Test\.Weather provisioned package\."
            $script:ExitCode | Should -Be 0
        }

        It "keeps the 1.0.1 console messages in order for one package" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            @($global:OZOFake.HostLines) | Should -Be @(
                "Processing available Appx packages.",
                "Removed the OZO.Test.Weather available package.",
                "Processing provisioned Appx packages.",
                "Removed the OZO.Test.Weather provisioned package."
            )
        }

        It "removes only the installed copy when the package isn't provisioned" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Music")
            Invoke-OZOSut -Packages "OZO.Test.Music"
            $global:OZOFake.Removed.Count | Should -Be 1
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            $script:HostText | Should -Match "Did not find OZO\.Test\.Music among the provisioned Appx packages\."
            $script:ExitCode | Should -Be 0
        }

        It "removes only the provisioned copy when the package isn't installed" {
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Music")
            Invoke-OZOSut -Packages "OZO.Test.Music"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            $global:OZOFake.RemovedProvisioned.Count | Should -Be 1
            $script:HostText | Should -Match "Did not find OZO\.Test\.Music among the available Appx packages\."
            $script:ExitCode | Should -Be 0
        }

        It "removes each of several installed packages that share one name (B3)" {
            $global:OZOFake.Installed = @((New-OZOFakeInstalled -Name "OZO.Test.Xaml" -Architecture "x64"), (New-OZOFakeInstalled -Name "OZO.Test.Xaml" -Architecture "x86"))
            Invoke-OZOSut -Packages "OZO.Test.Xaml"
            @($global:OZOFake.Removed | Sort-Object) | Should -Be @("OZO.Test.Xaml_1.0.0.0_x64__8wekyb3d8bbwe", "OZO.Test.Xaml_1.0.0.0_x86__8wekyb3d8bbwe")
            Should -Invoke Remove-AppxPackage -Times 2 -Exactly
            $script:ExitCode | Should -Be 0
        }

        It "removes each of several provisioned packages that share one DisplayName" {
            $global:OZOFake.Provisioned = @((New-OZOFakeProvisioned -Name "OZO.Test.Xaml" -Version "1.0.0.0"), (New-OZOFakeProvisioned -Name "OZO.Test.Xaml" -Version "2.0.0.0"))
            Invoke-OZOSut -Packages "OZO.Test.Xaml"
            @($global:OZOFake.RemovedProvisioned | Sort-Object) | Should -Be @("OZO.Test.Xaml_1.0.0.0_neutral_~_8wekyb3d8bbwe", "OZO.Test.Xaml_2.0.0.0_neutral_~_8wekyb3d8bbwe")
            Should -Invoke Remove-AppxProvisionedPackage -Times 2 -Exactly
            $script:ExitCode | Should -Be 0
        }

        It "processes every package in the list, in order" {
            $global:OZOFake.Installed = @((New-OZOFakeInstalled -Name "OZO.Test.A"), (New-OZOFakeInstalled -Name "OZO.Test.B"), (New-OZOFakeInstalled -Name "OZO.Test.C"))
            Invoke-OZOSut -Packages "OZO.Test.B", "OZO.Test.A"
            @($global:OZOFake.Removed) | Should -Be @("OZO.Test.B_1.0.0.0_x64__8wekyb3d8bbwe", "OZO.Test.A_1.0.0.0_x64__8wekyb3d8bbwe")
        }

        It "matches names without regard to case, as 1.0.1 did" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "ozo.test.weather"
            $global:OZOFake.Removed.Count | Should -Be 1
        }

        It "matches provisioned DisplayNames without regard to case, as 1.0.1 did" {
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "ozo.test.weather"
            @($global:OZOFake.RemovedProvisioned) | Should -Be @("OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe")
        }

        It "doesn't treat a name as a wildcard, as 1.0.1 didn't" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.*"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
        }

        It "removes only the named package and leaves the others" {
            $global:OZOFake.Installed = @((New-OZOFakeInstalled -Name "OZO.Test.Keep"), (New-OZOFakeInstalled -Name "OZO.Test.Remove"))
            $global:OZOFake.Provisioned = @((New-OZOFakeProvisioned -Name "OZO.Test.Keep"), (New-OZOFakeProvisioned -Name "OZO.Test.Remove"))
            Invoke-OZOSut -Packages "OZO.Test.Remove"
            @($global:OZOFake.Removed) | Should -Be @("OZO.Test.Remove_1.0.0.0_x64__8wekyb3d8bbwe")
            @($global:OZOFake.RemovedProvisioned) | Should -Be @("OZO.Test.Remove_1.0.0.0_neutral_~_8wekyb3d8bbwe")
        }
    }

    Context "Packages not found" {
        It "reports both misses and exits with 0 when nothing matches" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Other")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Other")
            Invoke-OZOSut -Packages "OZO.Test.Missing"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            $script:HostText | Should -Match "Did not find OZO\.Test\.Missing among the available Appx packages\."
            $script:HostText | Should -Match "Did not find OZO\.Test\.Missing among the provisioned Appx packages\."
            $script:ExitCode | Should -Be 0
        }

        It "copes with a system that has no installed or provisioned packages at all (B7)" {
            Invoke-OZOSut -Packages "OZO.Test.Missing"
            $script:Threw | Should -BeNullOrEmpty
            $script:HostText | Should -Match "Did not find OZO\.Test\.Missing among the available Appx packages\."
            $script:ExitCode | Should -Be 0
        }
    }

    Context "Failures" {
        It "reports a provisioned removal that fails without stopping as an error, not as removed, and exits with 1 (B1)" {
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            $global:OZOFake.ProvisionedFails["OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe"] = "NonTerminating"
            Invoke-OZOSut -Packages "OZO.Test.Weather" 2>$null
            $script:HostText | Should -Match "Error removing the OZO\.Test\.Weather provisioned package\. Error message is: Fake: DISM failed\."
            $script:HostText | Should -Not -Match "Removed the OZO\.Test\.Weather provisioned package"
            $script:ExitCode | Should -Be 1
        }

        It "reports a provisioned removal that throws, and exits with 1" {
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            $global:OZOFake.ProvisionedFails["OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe"] = "Terminating"
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            $script:HostText | Should -Match "Error removing the OZO\.Test\.Weather provisioned package\."
            $script:ExitCode | Should -Be 1
        }

        It "reports an installed removal that throws, with a space before 'available', and exits with 1 (B5, B6)" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.RemoveFails["OZO.Test.Weather_1.0.0.0_x64__8wekyb3d8bbwe"] = "Terminating"
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            $script:HostText | Should -Match "Error removing the OZO\.Test\.Weather available package\. Error message is: Fake: removal failed\."
            $script:ExitCode | Should -Be 1
        }

        It "reports an installed removal that fails without stopping as an error, and exits with 1" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.RemoveFails["OZO.Test.Weather_1.0.0.0_x64__8wekyb3d8bbwe"] = "NonTerminating"
            Invoke-OZOSut -Packages "OZO.Test.Weather" 2>$null
            $script:HostText | Should -Match "Error removing the OZO\.Test\.Weather available package\."
            $script:HostText | Should -Not -Match "Removed the OZO\.Test\.Weather available package"
            $script:ExitCode | Should -Be 1
        }

        It "goes on to the next package after a failure" {
            $global:OZOFake.Installed = @((New-OZOFakeInstalled -Name "OZO.Test.A"), (New-OZOFakeInstalled -Name "OZO.Test.B"))
            $global:OZOFake.RemoveFails["OZO.Test.A_1.0.0.0_x64__8wekyb3d8bbwe"] = "Terminating"
            Invoke-OZOSut -Packages "OZO.Test.A", "OZO.Test.B"
            @($global:OZOFake.Removed) | Should -Be @("OZO.Test.B_1.0.0.0_x64__8wekyb3d8bbwe")
            $script:ExitCode | Should -Be 1
        }

        It "reports a failure to read the packages, removes nothing and exits with 1 (B8)" {
            $global:OZOFake.ReadFails = $true
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            $script:Threw | Should -BeNullOrEmpty
            $script:HostText | Should -Match "Error reading the Appx packages\. Error message is: Fake: unable to read"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            $script:ExitCode | Should -Be 1
        }

        It "reports a provisioned read failure that doesn't stop, removes nothing, installed packages included, and exits with 1" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.ProvisionedReadFails = "NonTerminating"
            Invoke-OZOSut -Packages "OZO.Test.Weather" 2>$null
            $script:Threw | Should -BeNullOrEmpty
            $script:HostText | Should -Match "Error reading the Appx packages\. Error message is: Fake: unable to read the provisioned packages\."
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            $script:ExitCode | Should -Be 1
        }
    }

    Context "Restart needed" {
        It "exits with 3010 when Windows needs a restart to finish removing a provisioned package (B9)" {
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            $global:OZOFake.RestartNeeded = @("OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            $script:HostText | Should -Match "Windows needs a restart to finish removing the OZO\.Test\.Weather provisioned package\."
            $script:ExitCode | Should -Be 3010
        }

        It "exits with 1, not 3010, when a restart is needed but another removal failed" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Broken")
            $global:OZOFake.RemoveFails["OZO.Test.Broken_1.0.0.0_x64__8wekyb3d8bbwe"] = "Terminating"
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            $global:OZOFake.RestartNeeded = @("OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe")
            Invoke-OZOSut -Packages "OZO.Test.Broken", "OZO.Test.Weather"
            $script:ExitCode | Should -Be 1
        }
    }

    Context "-WhatIf and -Confirm" {
        It "removes nothing, provisioned packages included, and claims nothing was removed (B2)" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather" -PassWhatIf
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            $script:HostText | Should -Not -Match "Removed the"
            $script:ExitCode | Should -Be 0
        }

        It "passes -Confirm:`$false to the inner Remove-AppxPackage, so -Confirm can't prompt twice" {
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            Should -Invoke Remove-AppxPackage -Times 1 -Exactly -ParameterFilter { $PesterBoundParameters.ContainsKey("Confirm") -and $PesterBoundParameters["Confirm"] -eq $false }
        }
    }

    Context "Session that isn't user-interactive" {
        It "logs an error, reads and removes nothing, and exits with 1 (B4)" {
            $global:OZOFake.Interactive = $false
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            $global:OZOFake.Provisioned = @(New-OZOFakeProvisioned -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            @($global:OZOFake.Events) | Should -Be @("Error: Please run this script in a user-interactive session.")
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            Should -Invoke Remove-AppxProvisionedPackage -Times 0 -Exactly
            $script:ExitCode | Should -Be 1
        }

        It "treats an answer other than `$true from Get-OZOUserInteractive as not interactive, as 1.0.1 did" {
            $global:OZOFake.Interactive = $null
            $global:OZOFake.Installed = @(New-OZOFakeInstalled -Name "OZO.Test.Weather")
            Invoke-OZOSut -Packages "OZO.Test.Weather"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
            $global:OZOFake.Events.Count | Should -Be 1
        }
    }

    Context "Parameters" {
        It "rejects an empty list" {
            $Sut = New-OZOSandboxCopy -Path $script:Target
            { & $Sut -Packages @() } | Should -Throw -ErrorId "ParameterArgumentValidationErrorEmpty*NotAllowed,*"
            Should -Invoke Remove-AppxPackage -Times 0 -Exactly
        }

        It "rejects `$null" {
            $Sut = New-OZOSandboxCopy -Path $script:Target
            { & $Sut -Packages $null } | Should -Throw -ErrorId "ParameterArgumentValidationErrorNullNotAllowed,*"
        }
    }
}
