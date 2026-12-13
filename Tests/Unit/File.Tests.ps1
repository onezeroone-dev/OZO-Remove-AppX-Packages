# Static tests: the script file, its metadata and help, its fixed contract with callers, and the structure that keeps -WhatIf safe.

BeforeDiscovery {
    $script:HasAnalyzer = $null -ne (Get-Module -Name PSScriptAnalyzer -ListAvailable)
    $script:HasTestScriptFileInfo = $null -ne (Get-Command -Name Test-ScriptFileInfo -ErrorAction SilentlyContinue)
    $script:HasDism = $null -ne (Get-Command -Name Remove-AppxProvisionedPackage -CommandType Cmdlet -ErrorAction SilentlyContinue)
}

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestSupport.ps1")
    $script:Ast = Get-OZOScriptAst -Path $script:OZOScriptPath
    $script:Lines = @(Get-Content -LiteralPath $script:OZOScriptPath)
    $script:Help = $script:Ast.GetHelpContent()
    $script:Commands = @($script:Ast.FindAll({ Param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true))

    Function Test-OZOInsideShouldProcess {
        # True when the node is inside the body of an If whose condition calls $PSCmdlet.ShouldProcess
        Param ($Node)
        $Parent = $Node.Parent
        While ($null -ne $Parent) {
            If ($Parent -is [System.Management.Automation.Language.IfStatementAst]) {
                ForEach ($Clause in $Parent.Clauses) {
                    If ($Clause.Item1.Extent.Text -match '\$PSCmdlet\.ShouldProcess\(' -and $Node.Extent.StartOffset -ge $Clause.Item2.Extent.StartOffset -and $Node.Extent.EndOffset -le $Clause.Item2.Extent.EndOffset) { return $true }
                }
            }
            $Parent = $Parent.Parent
        }
        return $false
    }
}

Describe "The script file" {
    It "parses without errors" {
        { Get-OZOScriptAst -Path $script:OZOScriptPath } | Should -Not -Throw
    }

    It "is pure ASCII, so Windows PowerShell 5.1 reads it the same as PowerShell 7" {
        $Bytes = [System.IO.File]::ReadAllBytes($script:OZOScriptPath)
        @($Bytes | Where-Object { $_ -gt 127 }).Count | Should -Be 0
    }

    It "requires PowerShell 5.1 or later" {
        $script:Ast.ScriptRequirements.RequiredPSVersion | Should -Be ([Version]"5.1")
    }

    It "requires Administrator rights, OZO 1.5.0 and OZOLogger 1.1.0, on the exact line the tests remove" {
        $script:Lines | Should -Contain $script:OZORequiresLine
        $script:Ast.ScriptRequirements.IsElevationRequired | Should -BeTrue
        $Modules = @($script:Ast.ScriptRequirements.RequiredModules)
        ($Modules | Where-Object { $_.Name -eq "OZO" }).Version | Should -Be ([Version]"1.5.0")
        ($Modules | Where-Object { $_.Name -eq "OZOLogger" }).Version | Should -Be ([Version]"1.1.0")
    }

    It "sets strict mode" {
        @($script:Commands | Where-Object { $_.GetCommandName() -eq "Set-StrictMode" -and $_.Extent.Text -match "-Version Latest" }).Count | Should -Be 1
    }

    It "keeps the -Packages parameter mandatory, so existing callers keep working" {
        $Parameter = @($script:Ast.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq "Packages" })
        $Parameter.Count | Should -Be 1
        $Parameter[0].Attributes.Extent.Text -join " " | Should -Match "Mandatory=\`$true"
        @($script:Ast.ParamBlock.Parameters).Count | Should -Be 1
    }

    It "supports -WhatIf and -Confirm" {
        $script:Ast.ParamBlock.Attributes.Extent.Text -join " " | Should -Match "SupportsShouldProcess=\`$true"
    }

    It "calls every Remove- command only inside a ShouldProcess check (B2)" {
        $Removes = @($script:Commands | Where-Object { $_.GetCommandName() -like "Remove-*" })
        $Removes.Count | Should -BeGreaterThan 0
        ForEach ($Remove in $Removes) {
            Test-OZOInsideShouldProcess -Node $Remove | Should -BeTrue -Because ($Remove.Extent.Text + " changes the machine")
        }
    }

    It "never calls Invoke-Expression" {
        @($script:Commands | Where-Object { $_.GetCommandName() -in @("Invoke-Expression", "iex") }).Count | Should -Be 0
    }
}

Describe "The test support's elevation guard" {
    It "throws in an elevated session" {
        { Assert-OZONotElevated -IsElevated $true } | Should -Throw "*isn't elevated*"
    }

    It "lets an unelevated session through" {
        { Assert-OZONotElevated -IsElevated $false } | Should -Not -Throw
    }

    It "is called when the support file loads, not only defined" {
        $Support = Get-OZOScriptAst -Path (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\OZOTestSupport.ps1")
        @($Support.EndBlock.Statements | Where-Object { $_.Extent.Text -eq "Assert-OZONotElevated" }).Count | Should -Be 1
    }
}

Describe "The real DISM cmdlet" {
    It "has no -WhatIf of its own, so the script's ShouldProcess check is the only guard" -Skip:(-not $script:HasDism) {
        (Get-Command -Name Remove-AppxProvisionedPackage -CommandType Cmdlet).Parameters.ContainsKey("WhatIf") | Should -BeFalse
    }
}

Describe "Metadata and help" {
    It "has valid PSScriptInfo" -Skip:(-not $script:HasTestScriptFileInfo) {
        $Info = Test-ScriptFileInfo -Path $script:OZOScriptPath -ErrorAction Stop
        $Info.Name | Should -Be "ozo-remove-appx-packages"
        $Info.Guid | Should -Be ([Guid]"26313204-248b-4816-89de-4c605134b2ca")
        $Info.Author | Should -Be "Andy Lievertz <alievertz@onezeroone.dev>"
    }

    It "has a version that matches the newest change log row" {
        $Version = ([Regex]::Match(($script:Lines -join "`n"), '(?m)^\s*\.VERSION\s+(\S+)')).Groups[1].Value
        $Version | Should -Not -BeNullOrEmpty
        $Row = @(Get-Content -LiteralPath (Join-Path -Path $script:OZORepoRoot -ChildPath "CHANGELOG.md") | Where-Object { $_ -match '^\|\d{4}-' })[0]
        ($Row -split '\|')[2] | Should -Be $Version
    }

    It "has a synopsis, a description, examples, inputs and outputs" {
        $script:Help.Synopsis | Should -Not -BeNullOrEmpty
        $script:Help.Description | Should -Not -BeNullOrEmpty
        @($script:Help.Examples).Count | Should -BeGreaterThan 0
        $script:Help.Inputs | Should -Not -BeNullOrEmpty
        $script:Help.Outputs | Should -Not -BeNullOrEmpty
    }

    It "documents the exit codes 0, 1 and 3010" {
        ($script:Help.Outputs -join " ") | Should -Match "\b0\b.*\b1\b.*\b3010\b"
    }

    It "keeps the Gallery description under 4000 characters" {
        $script:Help.Description.Length | Should -BeLessThan 4000
    }

    It "has help for every parameter that matches its HelpMessage" {
        ForEach ($Parameter in @($script:Ast.ParamBlock.Parameters)) {
            $Name = $Parameter.Name.VariablePath.UserPath
            $Text = $script:Help.Parameters[$Name.ToUpperInvariant()]
            $Text | Should -Not -BeNullOrEmpty -Because ("-" + $Name + " needs a .PARAMETER entry")
            $Message = ([Regex]::Match($Parameter.Extent.Text, 'HelpMessage="([^"]*)"')).Groups[1].Value
            $Message | Should -Be $Text.Trim()
        }
    }
}

Describe "Code analysis" {
    It "reports nothing at Warning or Error with the repository's settings" -Skip:(-not $script:HasAnalyzer) {
        Import-Module -Name PSScriptAnalyzer -ErrorAction Stop
        $Findings = @(Invoke-ScriptAnalyzer -Path $script:OZORepoRoot -Recurse -Settings (Join-Path -Path $script:OZORepoRoot -ChildPath "PSScriptAnalyzerSettings.psd1"))
        ($Findings | ForEach-Object { $_.ScriptName + ":" + $_.Line + " " + $_.RuleName }) -join "; " | Should -BeNullOrEmpty
    }
}
