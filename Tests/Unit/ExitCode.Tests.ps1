# Exit-code tests: run a stubbed copy of the script with a real "-File", in Windows PowerShell 5.1 and (when installed) PowerShell 7,
# as operators and deployment tools do. Pester runs every test inside a try, so exit codes are checked from a child process.
# The stubs, inserted just before "# MAIN", replace every AppX, provisioning and OZO command; they are script functions, so they win over the real cmdlets,
# and every package name they report starts with "OZO.Test.", so nothing real could be matched.
# ScriptPath lets the same tests run against another version of the script, for example version 1.0.1.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSReviewUnusedParameter", "ScriptPath", Justification = "Pester container data; read in BeforeAll.")]
Param (
    [Parameter(Mandatory = $false)][String] $ScriptPath = ""
)

BeforeDiscovery {
    $script:Hosts = @(@{ HostName = "Windows PowerShell 5.1"; Exe = (Join-Path -Path ([Environment]::GetFolderPath([Environment+SpecialFolder]::System)) -ChildPath "WindowsPowerShell\v1.0\powershell.exe") })
    $Pwsh = Get-Command -Name pwsh -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    If ($null -ne $Pwsh) { $script:Hosts += @{ HostName = "PowerShell 7"; Exe = $Pwsh.Source } }
}

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestSupport.ps1")
    $script:Target = $script:OZOScriptPath
    If ([String]::IsNullOrEmpty($ScriptPath) -eq $false) { $script:Target = $ScriptPath }
    $script:Stub = @'
# --- TEST STUBS (Tests\Unit\ExitCode.Tests.ps1): every AppX, provisioning and OZO command is replaced ---
Function Get-OZOUserInteractive { $env:OZO_INTERACTIVE -eq "1" }
Function Write-OZOProvider { Param ($Message, $Level) [Console]::Out.WriteLine("EVENT " + $Level + " " + $Message) }
Function Get-AppxPackage { Param ($ErrorAction) If ($env:OZO_READ_FAIL -eq "1") { throw "Fake read failure." }; [PSCustomObject]@{ Name = "OZO.Test.Weather"; PackageFullName = "OZO.Test.Weather_1.0.0.0_x64__8wekyb3d8bbwe" } }
Function Get-AppxProvisionedPackage { Param ([Switch] $Online, $ErrorAction) [PSCustomObject]@{ DisplayName = "OZO.Test.Weather"; PackageName = "OZO.Test.Weather_1.0.0.0_neutral_~_8wekyb3d8bbwe" } }
Function Remove-AppxPackage { [CmdletBinding(SupportsShouldProcess = $true)] Param ([String] $Package) If ($PSCmdlet.ShouldProcess($Package)) { [Console]::Out.WriteLine("REMOVE " + $Package) } }
Function Remove-AppxProvisionedPackage { [CmdletBinding()] Param ([String] $PackageName, [Switch] $Online) If ($env:OZO_PROV_FAIL -eq "1") { throw "Fake DISM failure." }; [Console]::Out.WriteLine("REMOVEPROV " + $PackageName); [PSCustomObject]@{ RestartNeeded = ($env:OZO_RESTART -eq "1") } }
# --- END TEST STUBS ---
'@
    $script:Copy = New-OZOSandboxCopy -Path $script:Target -Stub $script:Stub

    Function Invoke-OZOChild {
        # Runs the stubbed copy with "<exe> -NoProfile -ExecutionPolicy Bypass -File" and the given fake machine; sets $script:Out and $script:Code.
        # PSModulePath is removed from the child's environment, so Windows PowerShell 5.1 doesn't load PowerShell 7's module paths (powershell-pitfalls.md).
        # With -InputText, the child runs without -NonInteractive and reads its prompt answers from the text, written to its redirected standard input.
        Param ([String] $Exe, [String[]] $Argument = @(), [Hashtable] $Machine = @{}, [String] $InputText = "")
        $Switches = @("-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass")
        If ($InputText -ne "") { $Switches = @("-NoProfile", "-ExecutionPolicy", "Bypass") }
        $Info = New-Object -TypeName System.Diagnostics.ProcessStartInfo
        $Info.FileName = $Exe
        $Info.Arguments = (($Switches + @("-File", ('"' + $script:Copy + '"')) + $Argument) -join " ")
        $Info.UseShellExecute = $false
        $Info.RedirectStandardOutput = $true
        $Info.RedirectStandardError = $true
        $Info.RedirectStandardInput = $true
        $Info.CreateNoWindow = $true
        $null = $Info.EnvironmentVariables.Remove("PSModulePath")
        ForEach ($Name in @("OZO_INTERACTIVE", "OZO_READ_FAIL", "OZO_PROV_FAIL", "OZO_RESTART")) { $null = $Info.EnvironmentVariables.Remove($Name) }
        $Info.EnvironmentVariables["OZO_INTERACTIVE"] = "1"
        ForEach ($Key in $Machine.Keys) { $Info.EnvironmentVariables[$Key] = [String]$Machine[$Key] }
        $Process = [System.Diagnostics.Process]::Start($Info)
        $Process.StandardInput.Write($InputText)
        $Process.StandardInput.Close()
        $ErrorTask = $Process.StandardError.ReadToEndAsync()
        $script:Out = $Process.StandardOutput.ReadToEnd()
        $Process.WaitForExit()
        $script:Err = $ErrorTask.Result
        $script:Code = $Process.ExitCode
        $Process.Dispose()
    }
}

Describe "Exit codes from a real -File run in <HostName>" -ForEach $script:Hosts {
    It "exits with 0 after removing both copies" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather")
        $script:Out | Should -Match "REMOVE OZO\.Test\.Weather_1\.0\.0\.0_x64__8wekyb3d8bbwe"
        $script:Out | Should -Match "REMOVEPROV OZO\.Test\.Weather_1\.0\.0\.0_neutral"
        $script:Code | Should -Be 0
    }

    It "exits with 0 when the package isn't found" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Missing")
        $script:Out | Should -Not -Match "REMOVE"
        $script:Code | Should -Be 0
    }

    It "exits with 1 when the session isn't user-interactive (B4)" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather") -Machine @{ OZO_INTERACTIVE = "0" }
        $script:Out | Should -Match "EVENT Error Please run this script in a user-interactive session\."
        $script:Out | Should -Not -Match "REMOVE"
        $script:Code | Should -Be 1
    }

    It "exits with 1 when a removal fails (B1)" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather") -Machine @{ OZO_PROV_FAIL = "1" }
        $script:Out | Should -Match "Error removing the OZO\.Test\.Weather provisioned package"
        $script:Code | Should -Be 1
    }

    It "exits with 1 when the packages can't be read (B8)" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather") -Machine @{ OZO_READ_FAIL = "1" }
        $script:Out | Should -Not -Match "REMOVE"
        $script:Code | Should -Be 1
    }

    It "exits with 3010 when a restart is needed (B9)" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather") -Machine @{ OZO_RESTART = "1" }
        $script:Code | Should -Be 3010
    }

    It "removes nothing with -WhatIf, provisioned packages included, and exits with 0 (B2)" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather", "-WhatIf")
        $script:Out | Should -Not -Match "REMOVEPROV"
        $script:Out | Should -Not -Match "Removed the"
        $script:Code | Should -Be 0
    }

    It "removes nothing when the operator answers No at each -Confirm prompt, and exits with 0" {
        Invoke-OZOChild -Exe $Exe -Argument @("-Packages", "OZO.Test.Weather", "-Confirm") -InputText "N`r`nN`r`n"
        # The console host writes each prompt straight to the console, not to standard output, but echoes there each answer it reads: two echoes, two prompts
        @($script:Out -split "`r?`n" | Where-Object { $_ -ceq "N" }).Count | Should -Be 2
        $script:Out | Should -Not -Match "REMOVE"
        $script:Out | Should -Not -Match "Removed the"
        $script:Code | Should -Be 0
    }
}
