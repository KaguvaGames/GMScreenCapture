# Tests GMScreenCapture.dll without GameMaker, in the desktop session (start it there: over SSH through a scheduled task with /IT).
#   powershell -ExecutionPolicy Bypass -File tests\run_windows.ps1 [-Dll <file>] [-Work <folder>] [-What 'picker cost'] [-Env 'A=1;B=2']
# Needs the Visual Studio C++ tools.
param([string]$Dll = "$PSScriptRoot\..\source\GMScreenCapture_gml\extensions\GMScreenCapture\GMScreenCapture.dll", [string]$Work = "$env:TEMP\gsc_lib_test", [string]$What = '', [string]$Env = '', [string]$Out = '')
$Dll = (Resolve-Path $Dll).Path
New-Item -ItemType Directory -Force $Work | Out-Null
if ($Out) { Start-Transcript -Path $Out -Force | Out-Null }
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath
cmd /c "`"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul && cl /nologo /std:c++17 /EHsc /O2 `"$PSScriptRoot\lib_test.cpp`" /Fe`"$Work\lib_test.exe`" /Fo`"$Work\lib_test.obj`" /link d3d11.lib user32.lib ole32.lib dbghelp.lib" | Out-Host
foreach ($p in $Env -split ';') { if ($p) { $k, $v = $p -split '=', 2; Set-Item "env:$k" $v } }
Remove-Item "$Work\gmscreencapture_autotest_*", "$Work\helper.log" -ErrorAction SilentlyContinue
$h = Start-Process powershell -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSScriptRoot\..\tools\windows\gsc_helper.ps1`"", '-Save', "`"$Work`"", '-Log', "`"$Work\helper.log`"", '-Minutes', '6'
Start-Sleep 4
$t = Start-Process "$Work\lib_test.exe" -PassThru -NoNewWindow -RedirectStandardOutput "$Work\out.txt" -ArgumentList "`"$Dll`" `"$Work`" $What"
if (-not $t.WaitForExit(240000)) { Stop-Process -Id $t.Id -Force; 'TIMED OUT' }
Get-Content "$Work\out.txt" | Out-Host
if (-not $h.HasExited) { Stop-Process -Id $h.Id }
'== helper'; Get-Content "$Work\helper.log" -Tail 14 -ErrorAction SilentlyContinue
if ($Out) { Stop-Transcript | Out-Null }
