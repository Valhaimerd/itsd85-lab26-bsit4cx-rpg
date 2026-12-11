[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Manifest,
    [Parameter(Mandatory)] [string] $ResourcePath,
    [string] $Project = (Split-Path -Parent $PSScriptRoot),
    [switch] $Apply
)

$ErrorActionPreference = 'Stop'
if (-not $ResourcePath.StartsWith('res://assets/', [StringComparison]::Ordinal)) {
    throw 'Expected an exact res://assets/ path.'
}

function Find-Asset($Value) {
    if ($Value -is [System.Collections.IDictionary]) {
        if ($Value.path -ceq $ResourcePath) { $Value }
        foreach ($child in $Value.Values) { Find-Asset $child }
    } elseif ($Value -is [array]) {
        foreach ($child in $Value) { Find-Asset $child }
    }
}

$data = Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json -AsHashtable
$records = @(Find-Asset $data | Group-Object { "$($_.workspace_source)|$($_.sha256)" })
if ($records.Count -ne 1) { throw "$ResourcePath must have exactly one selected source in $Manifest." }
$record = $records[0].Group[0]
if (-not $record.workspace_source -or $record.sha256 -notmatch '^[a-f0-9]{64}$') {
    throw "$ResourcePath needs a recorded source path and SHA-256."
}

$source = Get-Item -LiteralPath $record.workspace_source
if ((Get-FileHash -LiteralPath $source.FullName).Hash -ine $record.sha256) {
    throw "Selected source revision does not match the manifest for $ResourcePath."
}
$projectRoot = (Resolve-Path -LiteralPath $Project).Path
$assetsRoot = (Join-Path $projectRoot 'assets') + [IO.Path]::DirectorySeparatorChar
$destination = [IO.Path]::GetFullPath((Join-Path $projectRoot $ResourcePath.Substring(6)))
if (-not $destination.StartsWith($assetsRoot, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Destination resolves outside the project assets folder.'
}
if ($Apply) {
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
    $staged = "$destination.$([guid]::NewGuid()).tmp"
    try {
        Copy-Item -LiteralPath $source.FullName -Destination $staged
        if ((Get-FileHash -LiteralPath $staged).Hash -ine $record.sha256) {
            throw "The source changed during the copy for $ResourcePath."
        }
        [IO.File]::Move($staged, $destination, $true)
    } finally {
        if (Test-Path -LiteralPath $staged) { Remove-Item -LiteralPath $staged }
    }
}
[pscustomobject]@{ Source = $source.FullName; Destination = $destination; SHA256 = $record.sha256; Copied = $Apply.IsPresent }
