<#
    .SYNOPSIS
    Runs the ozo-remove-appx-packages unit tests.
    .DESCRIPTION
    Imports Pester 5.5 or later explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, then runs every test in the Tests\Unit folder. Every AppX, provisioning, OZO and console command is mocked or stubbed, so the tests never remove a real package. Run it in Windows PowerShell 5.1 and in PowerShell 7; the exit-code tests start child processes in both whichever one runs this script.

    The script exits with 0 only when the whole run passed. Otherwise it exits with the number of failed tests, containers and blocks (at least 1), so a test file that fails to load also fails the run. It writes a warning naming each skipped test, with its reason. It refuses to run in an elevated session, exiting with 1, so that a call that slipped past the fakes couldn't remove a provisioned package.
    .PARAMETER Output
    Specifies the Pester output verbosity: None, Normal, Detailed or Diagnostic. The default is Normal.
    .PARAMETER ScriptPath
    Runs only the whole-script and exit-code tests against another copy of the script, for example version 1.0.1, to show which bugs the tests catch. Expect failures.
    .EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in Windows PowerShell 5.1.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in PowerShell 7.
#>
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $false)][ValidateSet("None", "Normal", "Detailed", "Diagnostic")][String]$Output = "Normal",
    [Parameter(Mandatory = $false)][String]$ScriptPath = ""
)
# Determine if the session is elevated
If ((New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) -eq $true) {
    # Elevated; refuse, so that a test that slips past its fakes can't remove a real provisioned package
    Write-Error -Message "Run the unit tests in a session that isn't elevated. They use fakes and never need Administrator rights." -ErrorAction Continue
    exit 1
}
# Import Pester 5.5 or later; Windows PowerShell 5.1 ships with Pester 3.4
Import-Module -Name Pester -MinimumVersion 5.5.0 -ErrorAction Stop
# Configure Pester
$Configuration = New-PesterConfiguration
$Unit = Join-Path -Path $PSScriptRoot -ChildPath "Unit"
# Determine if another copy of the script was named
If ([String]::IsNullOrEmpty($ScriptPath) -eq $false) {
    # Only the tests that run the whole script can run against another version
    $Full = (Resolve-Path -LiteralPath $ScriptPath -ErrorAction Stop).ProviderPath
    $Configuration.Run.Container = @(
        (New-PesterContainer -Path (Join-Path -Path $Unit -ChildPath "Script.Tests.ps1") -Data @{ ScriptPath = $Full }),
        (New-PesterContainer -Path (Join-Path -Path $Unit -ChildPath "ExitCode.Tests.ps1") -Data @{ ScriptPath = $Full })
    )
} Else {
    $Configuration.Run.Path = $Unit
}
$Configuration.Run.PassThru = $true
$Configuration.Filter.ExcludeTag = @("Integration")
$Configuration.Output.Verbosity = $Output
# Run the tests
$Result = Invoke-Pester -Configuration $Configuration
# Iterate over the skipped tests; warn about each one, so a skip is never silent, without changing the exit code
ForEach ($Test in @($Result.Skipped | Where-Object { $null -ne $_ })) {
    $Reason = (@($Test.ErrorRecord | Where-Object { $null -ne $_ } | ForEach-Object { $_.Exception.Message -replace '^is skipped(, because |$)', '' } | Where-Object { [String]::IsNullOrWhiteSpace($_) -eq $false }) -join "; ")
    # Determine if no reason was recorded
    If ([String]::IsNullOrEmpty($Reason) -eq $true) {
        $Reason = "no reason given"
    }
    Write-Warning -Message ("Skipped: " + $Test.ExpandedPath + " (" + $Reason + ")")
}
# Report the PowerShell and Pester versions in the verbose stream
Write-Verbose -Message ("PowerShell " + $PSVersionTable.PSVersion + ", Pester " + (Get-Module -Name Pester).Version)
# Determine if the run did not pass; a container that fails to load leaves its tests uncounted, so FailedCount alone can be 0
If ($Result.Result -ne "Passed") {
    exit ([Math]::Max(1, ($Result.FailedCount + $Result.FailedContainersCount + $Result.FailedBlocksCount)))
}
exit 0
