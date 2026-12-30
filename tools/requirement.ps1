[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('List', 'Claim', 'Update', 'Release')]
    [string]$Action = 'List',

    [ValidatePattern('\A[A-Za-z][A-Za-z0-9]*(?:[-._][A-Za-z0-9]+)*\z')]
    [ValidateLength(1, 64)]
    [string]$Id,

    [string]$Owner,
    [string]$Task,
    [string]$Token,

    [ValidateSet('Working', 'Implemented', 'Testing', 'Blocked', 'Verified')]
    [string]$State,

    [AllowEmptyString()]
    [string]$Note
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Get-GitPath([string[]]$Arguments) {
    $result = & git rev-parse @Arguments
    if ($LASTEXITCODE -ne 0 -or @($result).Count -ne 1 -or -not [IO.Path]::IsPathRooted($result)) {
        throw 'Run this helper from a Git working tree.'
    }
    return [IO.Path]::GetFullPath($result)
}

function Enter-ClaimLock([string]$Path) {
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    do {
        try {
            return [IO.File]::Open($Path, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
        } catch [IO.IOException] {
            # Retry a sharing violation. Disk, permission and other errors must stop the operation.
            if (($_.Exception.HResult -band 0xffff) -notin 32, 33) { throw }
            Start-Sleep -Milliseconds 50
        }
    } while ($deadline.Elapsed.TotalSeconds -lt 5)
    throw 'The requirement claim store is busy. Retry the command.'
}

function Read-Claim([string]$Path) {
    $record = [IO.File]::ReadAllText($Path) | ConvertFrom-Json
    $expectedName = "claim-$($record.Id).json"
    if ($record.Id -cnotmatch '\A[A-Z][A-Z0-9]*(?:[-._][A-Z0-9]+)*\z' -or
            [IO.Path]::GetFileName($Path) -cne $expectedName -or
            $record.Token -cnotmatch '\A[0-9a-f]{32}\z' -or
            [string]::IsNullOrWhiteSpace($record.Worktree) -or
            [string]::IsNullOrWhiteSpace($record.Owner) -or
            [string]::IsNullOrWhiteSpace($record.Task) -or
            $record.State -cnotin 'Working', 'Implemented', 'Testing', 'Blocked', 'Verified' -or
            [string]::IsNullOrWhiteSpace($record.UpdatedUtc)) {
        throw "Invalid requirement claim in $Path."
    }
    return $record
}

function Write-Claim([string]$Path, [psobject]$Record, [switch]$Replace) {
    $temporary = Join-Path ([IO.Path]::GetDirectoryName($Path)) ("pending-" + [Guid]::NewGuid().ToString('N'))
    try {
        [IO.File]::WriteAllText($temporary, ($Record | ConvertTo-Json -Compress))
        if ($Replace) {
            [IO.File]::Replace($temporary, $Path, [NullString]::Value)
        } else {
            [IO.File]::Move($temporary, $Path)
        }
    } finally {
        [IO.File]::Delete($temporary)
    }
}

function Show-Claim([psobject]$Record, [switch]$IncludeToken) {
    $fields = 'Id', 'Worktree', 'Owner', 'Task', 'State', 'Note', 'UpdatedUtc'
    if ($IncludeToken) { $fields += 'Token' }
    $Record | Select-Object -Property $fields
}

$allowed = switch ($Action) {
    'List' { @() }
    'Claim' { 'Id', 'Owner', 'Task' }
    'Update' { 'Id', 'Token', 'State', 'Note' }
    'Release' { 'Id', 'Token' }
}
foreach ($argument in 'Id', 'Owner', 'Task', 'Token', 'State', 'Note') {
    if ($PSBoundParameters.ContainsKey($argument) -and $argument -notin $allowed) {
        throw "-$argument cannot be used with $Action."
    }
    if ($argument -in $allowed -and $argument -ne 'Note' -and
            [string]::IsNullOrWhiteSpace($PSBoundParameters[$argument])) {
        throw "$Action requires -$argument."
    }
}

$worktree = Get-GitPath @('--show-toplevel')
$common = Get-GitPath @('--path-format=absolute', '--git-common-dir')
$directory = Join-Path $common 'scrapper-requirement-claims'
if ($Action -eq 'List' -and -not (Test-Path -LiteralPath $directory -ErrorAction Stop)) { return }
if ($Action -eq 'Claim') { [void][IO.Directory]::CreateDirectory($directory) }
if (-not [IO.Directory]::Exists($directory)) { throw "No live claim for $Id." }

$lock = Enter-ClaimLock (Join-Path $directory 'store.lock')
try {
    if ($Action -eq 'List') {
        Get-ChildItem -LiteralPath $directory -Filter 'claim-*.json' -File -Force |
            Sort-Object Name |
            ForEach-Object { Show-Claim (Read-Claim $_.FullName) }
        return
    }

    $idKey = $Id.ToUpperInvariant()
    $path = Join-Path $directory "claim-$idKey.json"
    $updated = [DateTime]::UtcNow.ToString('o', [Globalization.CultureInfo]::InvariantCulture)
    if ($Action -eq 'Claim') {
        if (Test-Path -LiteralPath $path) {
            $active = Read-Claim $path
            throw "$idKey is already claimed by $($active.Owner) in $($active.Worktree) ($($active.State))."
        }

        $claim = [pscustomobject][ordered]@{
            Id = $idKey
            Worktree = $worktree
            Owner = $Owner
            Task = $Task
            State = 'Working'
            Note = ''
            UpdatedUtc = $updated
            Token = [Guid]::NewGuid().ToString('N')
        }
        Write-Claim $path $claim
        Show-Claim $claim -IncludeToken
        return
    }

    if (-not (Test-Path -LiteralPath $path)) { throw "No live claim for $idKey." }
    $claim = Read-Claim $path
    if ($claim.Token -cne $Token) { throw "The claim token does not match $idKey." }

    if ($Action -eq 'Update') {
        $claim.State = [Globalization.CultureInfo]::InvariantCulture.TextInfo.ToTitleCase($State.ToLowerInvariant())
        if ($PSBoundParameters.ContainsKey('Note')) { $claim.Note = $Note }
        $claim.UpdatedUtc = $updated
        Write-Claim $path $claim -Replace
        Show-Claim $claim
    } else {
        [IO.File]::Delete($path)
        Write-Output "Released $idKey."
    }
} finally {
    $lock.Dispose()
}
