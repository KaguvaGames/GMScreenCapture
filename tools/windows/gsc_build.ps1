# Builds GMScreenCapture.dll with CMake (Visual Studio 2022 generator). Usage: gsc_build.ps1 -Root <repo folder> [-Test]
# -Test: the library with the test switches (GSC_TEST_DUPLICATION, GSC_TEST_FLOAT), only for this repo's own tests.
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [string]$Tools = 'C:\SDKs\tools', [switch]$Test)
$ErrorActionPreference = 'Continue'
$env:PATH = "$Tools\cmake-4.5.1-windows-x86_64\bin;$Tools\ninja;$env:PATH"
& "$PSScriptRoot\shaders.ps1" -Root $Root
Set-Location "$Root\source\GMScreenCapture_gml\extensions\GMScreenCapture\source"
$switch = if ($Test) { 'ON' } else { 'OFF' }
cmake --preset win-x64-release "-DGSC_TEST_BUILD=$switch" 2>&1 | Select-Object -Last 6
cmake --build --preset win-x64-release 2>&1 | Select-String -Pattern 'error|warning C|-> |Build succeeded|FAILED' | Select-Object -First 60
Get-ChildItem ..\*.dll | Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize | Out-String
