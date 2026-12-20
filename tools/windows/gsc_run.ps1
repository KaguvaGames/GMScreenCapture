# Builds the GMScreenCapture demo with Igor and runs its autotest (GMSCREENCAPTURE_AUTOTEST=1). Must run in the desktop session
# (see gsc_task.ps1). Usage: gsc_run.ps1 -Root <repo folder> -Work <scratch folder>
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [string]$Work = 'C:\gmscreencapture_build\work', [string]$Env = '', [switch]$NoBuild, [string]$Stacks = '')
$ErrorActionPreference = 'Continue'
$proj = "$Root\source\GMScreenCapture_gml\GMScreenCapture.yyp"
$out = "$Work\out"
New-Item -ItemType Directory -Force $Work, $out | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
$rtRoot = 'C:\ProgramData\GameMakerStudio2\Cache\runtimes'
$rt = (Get-ChildItem $rtRoot -Directory -Filter 'runtime-*' | Sort-Object { [version]($_.Name -replace 'runtime-', '') } -Descending | Select-Object -First 1).FullName
$igor = Join-Path $rt 'bin\igor\windows\x64\Igor.exe'
$runner = Join-Path $rt 'windows\x64\Runner.exe'
$uf = Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'licence.plist') } | Select-Object -First 1
"runtime: $rt"
if (-not $NoBuild) {
# a stale Igor cache runs old GML: always start clean
Remove-Item -Recurse -Force "$Work\cache", "$Work\temp", "$Work\game.zip" -ErrorAction SilentlyContinue
$bin = "$Work\bin"
Remove-Item -Recurse -Force $bin -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $bin | Out-Null
Push-Location $Work
& $igor -j=8 "--project=$proj" "--rp=$rt" "--uf=$($uf.FullName)" "--cache=$Work\cache" "--temp=$Work\temp" "--of=$bin\game.win" "--tf=$Work\game.zip" -r=VM -- windows PackageZip *> "$out\igor.log"
Pop-Location
if (-not (Test-Path "$Work\game.zip")) {
    'COMPILE FAILED'
    Select-String -Path "$out\igor.log" -Pattern 'error|Error' | ForEach-Object { $_.Line } | Select-Object -Unique -First 40
    Get-Content "$out\igor.log" -Tail 25
    exit 1
}
'build ok'
if (Select-String -Path "$out\igor.log" -Pattern '^Error :|Final Compile\.\.\.Error' -Quiet) { 'GML ERRORS'; Select-String -Path "$out\igor.log" -Pattern 'Error :' | ForEach-Object { $_.Line }; exit 1 }
Expand-Archive "$Work\game.zip" -DestinationPath $bin -Force
Get-ChildItem $bin -Filter *.dll | ForEach-Object { "  bin: $($_.Name) $($_.Length)" }
}
$bin = "$Work\bin"
$save = Join-Path $env:LOCALAPPDATA 'GMScreenCapture'
Get-ChildItem $save -Filter 'gmscreencapture_autotest_*' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -Confirm:$false
$env:GMSCREENCAPTURE_AUTOTEST = '1'
# -Env 'A=1;B=2': switches for this run
foreach ($v in $Env -split ';') { if ($v) { $k = $v -split '=', 2; Set-Item "env:$($k[0])" $k[1]; "with $v" } }
$helper = Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSScriptRoot\gsc_helper.ps1`" -Log `"$out\helper.log`" -Minutes 8" -WindowStyle Hidden -PassThru
$p = Start-Process -FilePath $runner -ArgumentList "-game `"$bin\data.win`" -debugoutput `"$out\runner.log`"" -WorkingDirectory $bin -PassThru
$progress = "$save\gmscreencapture_autotest_progress.txt"
$null = $p.WaitForExit(60000)
if ($p.HasExited -or -not (Test-Path $progress) -or -not $p.WaitForExit(300000)) {
    if (-not $p.HasExited) {
        'TIMEOUT. The game''s own windows (an error box waits for a click and is in no log):'
        Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public static class GscWindows {
    delegate bool Each(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each e, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr p, Each e, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, StringBuilder l, uint f, uint ms, out IntPtr r);
    static StringBuilder all = new StringBuilder();
    static void Say(IntPtr h, string before) { var c = new StringBuilder(100); GetClassName(h, c, 100); var t = new StringBuilder(2000); IntPtr r; SendMessageTimeout(h, 13, (IntPtr)2000, t, 2, 500, out r); all.AppendLine(before + c + ": " + t); }
    public static string Show(uint of) { EnumWindows((h, l) => { uint pid; GetWindowThreadProcessId(h, out pid); if (pid == of) { Say(h, "  "); EnumChildWindows(h, (k, m) => { Say(k, "    "); return true; }, IntPtr.Zero); } return true; }, IntPtr.Zero); return all.ToString(); }
}
"@
        [GscWindows]::Show($p.Id)
        $p.Refresh(); $p.Threads | Where-Object { $_.ThreadState -eq 'Wait' } | Group-Object WaitReason | ForEach-Object { "  threads waiting for $($_.Name): $($_.Count)" }
        # -Stacks: the program tests\run_windows.ps1 built
        if ($Stacks -and (Test-Path $Stacks)) { & $Stacks stacks $p.Id (Split-Path $Stacks) | Where-Object { $_ -notmatch 'ntdll!(Ldr|RtlUser|ZwWaitForWork)' } }
        $p.Kill()
    }
}
if (-not $helper.WaitForExit(5000)) { $helper.Kill() }
"exit code: $($p.ExitCode)"
Get-ChildItem $save -Filter 'gmscreencapture_autotest_*' -File -ErrorAction SilentlyContinue | Copy-Item -Destination $out
if (Test-Path "$out\gmscreencapture_autotest_log.txt") { Get-Content "$out\gmscreencapture_autotest_log.txt" } else { 'NO gmscreencapture_autotest_log.txt'; '== it came as far as'; Get-Content "$out\gmscreencapture_autotest_progress.txt" -ErrorAction SilentlyContinue }
Select-String -Path "$out\runner.log" -Pattern 'ERROR|exception|Exception|not found|failed to load' | ForEach-Object { $_.Line } | Select-Object -First 30
if (Test-Path "$out\helper.log") { '== helper'; Get-Content "$out\helper.log" }
