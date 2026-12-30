# At most two of our game runs at once (the laptop dies under load), then the project's own queue.
# Same use as godot_queue.ps1: -Project <folder> with -GodotArgs "...", -Suite "a,b" or -Changed.
param(
    [Parameter(Mandatory)] [string] $Project,
    [string] $GodotArgs,
    [string] $Suite,
    [switch] $Changed,
    [int] $TimeoutSec = 1800
)
$ErrorActionPreference = 'Stop'
$turns = @(1, 2 | ForEach-Object { New-Object System.Threading.Mutex($false, "Local\ScrapTownRun$_") })
$mine = -1
while ($mine -lt 0) {
    foreach ($i in 0, 1) {
        try { $got = $turns[$i].WaitOne(0) }
        catch [System.Threading.AbandonedMutexException] { $got = $true }
        if ($got) { $mine = $i; break }
    }
    if ($mine -lt 0) { Start-Sleep -Seconds 2 }
}
Write-Output "Turn $($mine + 1) of 2"
$code = 1
try {
    $pass = @{ Project = $Project; TimeoutSec = $TimeoutSec }
    if ($GodotArgs) { $pass.GodotArgs = $GodotArgs }
    if ($Suite) { $pass.Suite = $Suite }
    if ($Changed) { $pass.Changed = $true }
    & (Join-Path $PSScriptRoot 'godot_queue.ps1') @pass
    $code = $LASTEXITCODE
}
finally { $turns[$mine].ReleaseMutex() }
exit $code
