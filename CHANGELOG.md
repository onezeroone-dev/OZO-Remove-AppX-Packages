# OZO Remove AppX Packages

|Date|Version|Comment|
|----|-------|-------|
|2026-Dec-13|1.1.0|Fixed: `-WhatIf` no longer removes provisioned packages (it did in 1.0.1, because `Remove-AppxProvisionedPackage` has no `-WhatIf` of its own), and the script no longer reports packages as removed under `-WhatIf`; `-Confirm` now asks before each removal. Fixed: a provisioned package that failed to be removed could be reported as removed. Fixed: when several installed packages share a name (for example the x64 and x86 builds), each is removed; before, none was. Fixed: a missing space in the two error messages. Changed: the script now exits with 1 when the session isn't user-interactive, when the packages can't be read or when any removal fails, and with 3010 when Windows needs a restart to finish removing a provisioned package; 1.0.1 always exited with 0, so check the exit code if you call the script from a deployment tool. Added: a declared requirement for Windows PowerShell 5.1 or PowerShell 7, strict mode, fuller help (synopsis, examples, exit codes) and a Pester unit test suite.|
|2025-Feb-15|1.0.1|Updated to use Get-OZOUserInteractive from the OZO PowerShell Module.|
|2025-Feb-15|1.0.0|Initial release.|
