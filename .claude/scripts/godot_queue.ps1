# One Godot run at a time on this computer. It lost power twice on 26 December with up to three allowed.
# To allow more, add names to $slots. Only one may have a window: all screenshots go to the same folder.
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
$slots = @('Local\ScrapTownGodotQueue' |
    ForEach-Object { New-Object System.Threading.Mutex($false, $_) }) # Stays a list with one name too.
$gate = New-Object System.Threading.Mutex($false, 'Local\ScrapTownGodotStart')
$window = New-Object System.Threading.Mutex($false, 'Local\ScrapTownGodotWindow')
$first = $false
$slot = -1
$windowed = $GodotArgs -and $GodotArgs -notmatch '--headless'

function Enter-Mutex($mutex, [int] $ms) {
    try { return $mutex.WaitOne($ms) }
    catch [System.Threading.AbandonedMutexException] { return $true }
}

# Every run is one of these. The console launcher beside it is not counted.
function Get-Game { @(Get-Process -Name 'Godot*' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*_console' }) }

function Test-Room {
    $games = Get-Game
    if ($games.Count -ge $slots.Count) { return $false }
    return -not ($windowed -and ($games | Where-Object { $_.MainWindowHandle -ne 0 }))
}

$out = [IO.Path]::GetTempFileName()
$err = [IO.Path]::GetTempFileName()
$code = 1
try {
    # Runs with a window line up here first, so the one that came first goes first.
    if ($windowed) {
        $first = Enter-Mutex $window ($WaitSec * 1000)
        if (-not $first) { Write-Host 'BUSY: another run still has the window. Nothing was run.'; exit 75 }
    }
    # Take a free place, then start only while there is room. The gate lets one run start at a time.
    $ready = $false
    while (-not $ready) {
        for ($i = 0; $slot -lt 0 -and $i -lt $slots.Count; $i++) { if (Enter-Mutex $slots[$i] 0) { $slot = $i } }
        if ($slot -ge 0 -and (Enter-Mutex $gate 0)) {
            $ready = Test-Room
            if (-not $ready) { $gate.ReleaseMutex() }
        }
        if ($ready) { break }
        # Leave the place to a run that can use it.
        if ($slot -ge 0) { $slots[$slot].ReleaseMutex(); $slot = -1 }
        if ((Get-Date) -gt $until) { Write-Host 'BUSY: no free place for another Godot. Nothing was run.'; exit 75 }
        Start-Sleep -Seconds 3
    }

    # Child processes inherit both: low priority, and all places together get half of the processor.
    $self = Get-Process -Id $PID
    $self.PriorityClass = 'BelowNormal'
    $cores = [Environment]::ProcessorCount
    $use = [Math]::Max(1, [Math]::Floor($cores / 2 / $slots.Count))
    $self.ProcessorAffinity = [IntPtr][int64](([Math]::Pow(2, $use) - 1) * [Math]::Pow(2, $use * $slot))

    if ($GodotArgs) {
        $file = $env:GODOT4
        if (-not $file) { $file = Join-Path $HOME 'Downloads\Godot_v4.6.3-stable_win64.exe\Godot_v4.6.3-stable_win64_console.exe' }
        $line = $GodotArgs
        # The screen runs at 144 Hz. Drawing that fast in a window is what cut the power.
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
    # Until its game, and its window, can be seen by the next in line.
    Start-Sleep -Seconds 6
    $gate.ReleaseMutex()
    $ready = $false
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
    Start-Sleep -Seconds 5 # Let the computer cool down before the next turn.
} finally {
    Remove-Item -LiteralPath $out, $err -ErrorAction SilentlyContinue
    if ($ready) { $gate.ReleaseMutex() }
    if ($slot -ge 0) { $slots[$slot].ReleaseMutex() }
    if ($first) { $window.ReleaseMutex() }
    $slots + $gate + $window | ForEach-Object { $_.Dispose() }
}
exit $code
