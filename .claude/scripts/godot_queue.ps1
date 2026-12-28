# Runs Godot for agents, as many side by side as they start. Only runs in the same project folder wait for
# each other, because they share its import files. All screenshots go to one folder, whatever the project.
# Godot:         godot_queue.ps1 -Project <folder> -GodotArgs "--headless --path . --import"
# Changed files: godot_queue.ps1 -Project <folder> -Changed
# Some suites:   godot_queue.ps1 -Project <folder> -Suite "bench,furniture"
# Every suite:   godot_queue.ps1 -Project <folder> -All
# Exit 75: that folder still busy after WaitSec, nothing was run. Exit 124: timed out, and only this run was stopped.
param(
    [Parameter(Mandatory)] [string] $Project,
    [string] $GodotArgs,
    [string] $Suite,
    [switch] $Changed,
    [switch] $All,
    [int] $TimeoutSec = 1800,
    [int] $WaitSec = 3600
)
$ErrorActionPreference = 'Stop'
if (@($GodotArgs, $Suite, $Changed, $All | Where-Object { $_ }).Count -ne 1) {
    throw 'Use one of -GodotArgs, -Suite, -Changed or -All.'
}
if ($Suite -and $Suite -notmatch '^[a-z_]+(,[a-z_]+)*$') { throw 'Write suites as "bench,furniture".' }
$Project = (Resolve-Path -LiteralPath $Project).Path
$folder = New-Object System.Threading.Mutex($false, ('Local\ScrapTownGodot_' + ($Project.ToLowerInvariant() -replace '[^a-z0-9]', '_')))
$mine = $false
$windowed = $GodotArgs -and $GodotArgs -notmatch '--headless'

$out = [IO.Path]::GetTempFileName()
$err = [IO.Path]::GetTempFileName()
$code = 1
try {
    try { $mine = $folder.WaitOne($WaitSec * 1000) }
    catch [System.Threading.AbandonedMutexException] { $mine = $true }
    if (-not $mine) { Write-Host 'BUSY: another run still uses this folder. Nothing was run.'; exit 75 }
    # The developer's own programs go first. Godot inherits this.
    (Get-Process -Id $PID).PriorityClass = 'BelowNormal'

    if ($GodotArgs) {
        $file = $env:GODOT4
        if (-not $file) { $file = Join-Path $HOME 'Downloads\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe' }
        $line = $GodotArgs
        # The screen runs at 144 Hz, far more than a screenshot needs.
        if ($windowed -and $line -notmatch '--max-fps') { $line = "--max-fps 30 $line" }
    } else {
        # -Command, because -File would pass a list of suites as one name.
        $file = 'powershell.exe'
        $verify = "& '$($Project.Replace("'", "''"))\tests\verify.ps1'"
        if ($Changed) { $verify += ' -Changed' } elseif ($Suite) { $verify += " -Suite $Suite" }
        $line = "-NoProfile -ExecutionPolicy Bypass -Command `"$verify`""
    }
    Write-Host "RUN $(Get-Date -Format HH:mm:ss) in $Project : $line"
    $run = Start-Process -FilePath $file -ArgumentList $line -WorkingDirectory $Project -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $run.Handle # Without this, ExitCode stays empty.
    if ($run.WaitForExit($TimeoutSec * 1000)) {
        $run.WaitForExit()
        $code = $run.ExitCode
    } else {
        & taskkill.exe /PID $run.Id /T /F | Out-Null
        Write-Host "TIMEOUT after $TimeoutSec s"
        $code = 124
    }
    Get-Content -LiteralPath $out | Write-Host
    Get-Content -LiteralPath $err | Write-Host
    Write-Host "EXIT $code at $(Get-Date -Format HH:mm:ss)"
    # One line per run, for the progress page. A run never fails because of it.
    try {
        $seen = @(Get-Content -LiteralPath $out, $err | Where-Object { $_ -match '\d+/\d+ passed|^\s*FAIL|failed' } | Select-Object -Last 25 | ForEach-Object { "$_" })
        $entry = @{ time = (Get-Date).ToString('s'); project = $Project; line = $line; exit = $code; seen = $seen } | ConvertTo-Json -Compress
        [IO.File]::AppendAllText((Join-Path ([IO.Path]::GetTempPath()) 'ScrapTownQueue.jsonl'), "$entry`n")
    } catch { Write-Host "Result not logged: $_" }
} finally {
    Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
    if ($mine) { $folder.ReleaseMutex() }
    $folder.Dispose()
}
exit $code
