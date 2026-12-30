# At most three game runs at once on this laptop, counting ChatGPT's and the developer's: it switches off under load.
# Same use as godot_queue.ps1: -Project <folder> with -GodotArgs "...", -Suite "a,b" or -Changed.
param(
    [Parameter(Mandatory)] [string] $Project,
    [string] $GodotArgs,
    [string] $Suite,
    [switch] $Changed,
    [int] $TimeoutSec = 1800
)
$ErrorActionPreference = 'Stop'
$most = 3

function Enter-Turn($mutex, [int] $wait) {
    try { return $mutex.WaitOne($wait) }
    catch [System.Threading.AbandonedMutexException] { return $true }
}

# Games that were not started through this script.
function Get-OtherGames {
    $all = @{}
    Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, Name, CommandLine | ForEach-Object { $all[[int]$_.ProcessId] = $_ }
    $others = 0
    foreach ($game in @($all.Values | Where-Object { $_.Name -like 'Godot*' -and $_.Name -notlike '*console*' })) {
        $ours = $false
        $up = $game
        for ($i = 0; $i -lt 12 -and $up; $i++) {
            if ($up.CommandLine -match 'one_run\.ps1') { $ours = $true; break }
            $up = $all[[int]$up.ParentProcessId]
        }
        if (-not $ours) { $others++ }
    }
    return $others
}

$gate = New-Object System.Threading.Mutex($false, 'Local\ScrapTownGate')
$oldLane = New-Object System.Threading.Mutex($false, 'Local\ScrapTownClaudeLane')
$turns = @(1..$most | ForEach-Object { New-Object System.Threading.Mutex($false, "Local\ScrapTownTurn$_") })
$mine = $null
$until = (Get-Date).AddMinutes(90)
while (-not $mine) {
    if ((Get-Date) -gt $until) { Write-Output 'BUSY: no turn within 90 minutes'; exit 75 }
    [void](Enter-Turn $gate -1)
    try {
        $free = @($turns | Where-Object { Enter-Turn $_ 0 })
        $busy = $most - $free.Count
        # Runs that were queued by the older version of this script take turns in one lane.
        if (Enter-Turn $oldLane 0) { $oldLane.ReleaseMutex() } else { $busy++ }
        if ($free.Count -and $busy + (Get-OtherGames) -lt $most) { $mine = $free[0] }
        $free | Where-Object { $_ -ne $mine } | ForEach-Object { $_.ReleaseMutex() }
    }
    finally { $gate.ReleaseMutex() }
    if (-not $mine) { Start-Sleep -Seconds 5 }
}
Write-Output "Turn taken, at most $most games at once"
$code = 1
try {
    $pass = @{ Project = $Project; TimeoutSec = $TimeoutSec }
    if ($GodotArgs) { $pass.GodotArgs = $GodotArgs }
    if ($Suite) { $pass.Suite = $Suite }
    if ($Changed) { $pass.Changed = $true }
    & (Join-Path 'C:\OLD_D\Alone\.claude\scripts' 'godot_queue.ps1') @pass
    $code = $LASTEXITCODE
}
finally { $mine.ReleaseMutex() }
exit $code
