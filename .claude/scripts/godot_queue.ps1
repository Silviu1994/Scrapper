# One Godot run at a time on this computer. It shuts down under heavy load.
# Godot:         godot_queue.ps1 -Project <folder> -GodotArgs "--headless --path . --import"
# Changed files: godot_queue.ps1 -Project <folder> -Changed
# Some suites:   godot_queue.ps1 -Project <folder> -Suite "bench,furniture"
# Every suite:   godot_queue.ps1 -Project <folder> -All
# Exit 75: still busy after WaitSec, nothing was run. Exit 124: timed out, and only this run was stopped.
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
$until = (Get-Date).AddSeconds($WaitSec)
$mutex = New-Object System.Threading.Mutex($false, 'Local\ScrapTownGodotQueue')
$mine = $false
$out = [IO.Path]::GetTempFileName()
$err = [IO.Path]::GetTempFileName()
$code = 1
try {
    try { $mine = $mutex.WaitOne([TimeSpan]::FromSeconds($WaitSec)) }
    catch [System.Threading.AbandonedMutexException] { $mine = $true }
    # The turn is ours. Also wait for any Godot that did not come through this queue.
    while ($mine -and (Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue)) {
        if ((Get-Date) -gt $until) { $mutex.ReleaseMutex(); $mine = $false; break }
        Start-Sleep -Seconds 3
    }
    if (-not $mine) { Write-Host 'BUSY: another Godot is still running. Nothing was run.'; exit 75 }

    # Child processes inherit both: low priority, half of the processor.
    $self = Get-Process -Id $PID
    $self.PriorityClass = 'BelowNormal'
    $cores = [Environment]::ProcessorCount
    $use = [Math]::Max(1, [Math]::Floor($cores / 2))
    $self.ProcessorAffinity = [IntPtr][int64]([Math]::Pow(2, $use) - 1)

    if ($GodotArgs) {
        $file = $env:GODOT4
        if (-not $file) { $file = Join-Path $HOME 'Downloads\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe' }
        $line = $GodotArgs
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
    Start-Sleep -Seconds 5 # Let the computer cool down before the next turn.
} finally {
    Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
    if ($mine) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
exit $code
